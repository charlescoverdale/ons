# Requests to the ONS and HM Land Registry, and the cache.

# ---- Requests ----

#' Build a request with the package user agent and stall protection
#'
#' httr2 sets no transfer timeout, so a server that accepts the connection
#' and then stops sending would hang the session indefinitely. These
#' options abort a connection that takes over 20 seconds to open, or a
#' transfer that moves under 1 byte per second for 60 seconds, while
#' letting a slow but progressing download finish. Set the `ons.timeout`
#' option to a number of seconds for a hard cap on the whole request as
#' well.
#' @param url Character. The full request URL.
#' @return An httr2 request.
#' @noRd
ons_request <- function(url) {
  req <- httr2::request(url)
  req <- httr2::req_user_agent(req, "ons R package (https://github.com/charlescoverdale/ons)")
  req <- httr2::req_options(
    req,
    connecttimeout = 20L,
    low_speed_limit = 1L,
    low_speed_time = 60L
  )
  timeout <- getOption("ons.timeout", default = NULL)
  if (!is.null(timeout)) {
    if (!is.numeric(timeout) || length(timeout) != 1L || is.na(timeout) ||
        timeout <= 0) {
      cli::cli_abort("Option {.code ons.timeout} must be a single positive number of seconds.")
    }
    req <- httr2::req_timeout(req, timeout)
  }
  # The ONS answers 429 to more than a few requests in quick succession
  # (`rate =` alone would let 30 go at once)
  req <- httr2::req_throttle(req, capacity = 5, fill_time_s = 10)
  req <- httr2::req_retry(
    req, max_tries = 6L, backoff = function(i) 8,
    # httr2 sleeps for as long as the server asks, which can be an hour. Report
    # a long wait instead.
    is_transient = function(resp) {
      wait <- httr2::resp_retry_after(resp)
      httr2::resp_status(resp) %in% c(429L, 503L) && (is.na(wait) || wait <= 20)
    }
  )
  httr2::req_error(req, is_error = function(resp) FALSE)
}

#' Perform a request, and say plainly what went wrong
#'
#' The error has class `ons_not_found` if the server says there is no such
#' page, and `ons_failed` for anything else. The two must not be confused: a
#' series that does not exist can be looked for elsewhere, but a request that
#' failed says nothing about the series.
#' @param req An httr2 request.
#' @param site Name of the site, for messages.
#' @return An httr2 response with a status below 400.
#' @noRd
ons_perform <- function(req, site = "The ONS website") {
  resp <- tryCatch(
    # File names with a pound sign break the parsing of the reply's headers.
    # Nothing here needs them.
    withCallingHandlers(
      httr2::req_perform(req),
      warning = function(w) {
        if (grepl("translate|input string", conditionMessage(w))) {
          invokeRestart("muffleWarning")
        }
      }
    ),
    error = function(e) {
      # httr2 wraps the reason that curl gives
      reason <- conditionMessage(if (inherits(e$parent, "error")) e$parent else e)
      cli::cli_abort(
        c("Could not connect to {httr2::url_parse(req$url)$hostname}.",
          "x" = "{reason}"),
        class = "ons_failed", call = NULL
      )
    }
  )
  status <- httr2::resp_status(resp)
  if (status %in% c(404L, 410L)) {
    cli::cli_abort("{site} has no page at {.url {req$url}}.",
                   class = "ons_not_found", call = NULL)
  }
  if (status == 429L) {
    cli::cli_abort(
      c("{site} is refusing requests because there were too many (HTTP status 429).",
        "i" = "Wait a minute and try again."),
      class = "ons_failed", call = NULL
    )
  }
  if (status >= 400L) {
    cli::cli_abort("{site} could not answer (HTTP status {status}). Try again later.",
                   class = "ons_failed", call = NULL)
  }
  resp
}

#' Text of a reply, which must pass a check
#' @param resp An httr2 response.
#' @param check Function of the text that returns `TRUE` if it is what was
#'   asked for.
#' @param site Name of the site, for messages.
#' @noRd
reply_text <- function(resp, check, site = "The ONS website") {
  text <- if (httr2::resp_has_body(resp)) {
    httr2::resp_body_string(resp, encoding = "UTF-8")
  } else {
    ""
  }
  if (!isTRUE(check(text))) {
    what <- if (!nzchar(trimws(text))) {
      "an empty reply"
    } else if (grepl("^\\s*<", text)) {
      "a web page"
    } else {
      "something else"
    }
    cli::cli_abort(
      c("{site} sent {what} instead of data. Try again later.",
        "i" = "The address was {.url {resp$url}}."),
      class = "ons_failed", call = NULL
    )
  }
  text
}

# ---- Cache ----

#' @noRd
ons_cache_dir <- function() {
  getOption("ons.cache_dir", default = tools::R_user_dir("ons", "cache"))
}

#' @noRd
digest_url_ons <- function(url) {
  chars <- utf8ToInt(url)
  hash <- 5381
  for (ch in chars) {
    hash <- ((hash * 33) + ch) %% 2147483647
  }
  sprintf("ons_%010.0f_%d.rds", hash, nchar(url))
}

#' Cache lifetime in hours, respecting the ons.cache_ttl option
#'
#' ONS series are revised and extended with every release, so a cached
#' copy older than this is fetched again. The default is 24 hours.
#' @noRd
ons_cache_ttl <- function() {
  ttl <- getOption("ons.cache_ttl", default = 24)
  if (!is.numeric(ttl) || length(ttl) != 1L || is.na(ttl) || ttl < 0) {
    cli::cli_abort("Option {.code ons.cache_ttl} must be a single non-negative number of hours.")
  }
  ttl
}

#' Return a cached value, or fetch and keep it
#'
#' The key is stored with the value and compared when it is read, because two
#' addresses can share a file name.
#' @param key Character that names the value, usually its address.
#' @param fetch Function of no arguments that gets the value. If it fails,
#'   nothing is stored and the error is passed on.
#' @param cache Logical. `FALSE` neither reads nor writes the cache.
#' @noRd
ons_cached <- function(key, fetch, cache = TRUE) {
  if (!is.logical(cache) || length(cache) != 1L || is.na(cache)) {
    cli::cli_abort("{.arg cache} must be {.code TRUE} or {.code FALSE}.", call = NULL)
  }
  file <- file.path(ons_cache_dir(), digest_url_ons(key))

  if (cache && file.exists(file)) {
    age <- difftime(Sys.time(), file.info(file)$mtime, units = "hours")
    if (as.numeric(age) < ons_cache_ttl()) {
      # A file that cannot be read is fetched again
      held <- tryCatch(suppressWarnings(readRDS(file)), error = function(e) NULL)
      if (is.list(held) && identical(held$key, key)) return(held$value)
    }
  }

  value <- fetch()

  if (cache) {
    dir.create(dirname(file), recursive = TRUE, showWarnings = FALSE)
    # Written elsewhere first, so an interrupted write leaves no broken file
    part <- tempfile("ons_part_", tmpdir = dirname(file))
    on.exit(unlink(part))
    saved <- tryCatch({
      saveRDS(list(key = key, value = value), part)
      file.rename(part, file)
    }, error = function(e) FALSE, warning = function(w) FALSE)
    if (!isTRUE(saved)) {
      cli::cli_warn("Could not write to the cache folder {.path {dirname(file)}}.")
    }
  }
  value
}

#' Text of a file from the ONS or HM Land Registry, through the cache
#' @inheritParams reply_text
#' @noRd
download_cached_ons <- function(url, cache = TRUE, check = is_ons_csv,
                                site = "The ONS website") {
  ons_cached(url, function() {
    reply_text(ons_perform(ons_request(url), site), check, site)
  }, cache)
}

# ---- ONS Search API ----

#' Items the ONS search returns for timeseries
#' @param query The query string, already encoded.
#' @return A list of items.
#' @noRd
ons_search_items <- function(query) {
  url <- paste0("https://api.beta.ons.gov.uk/v1/search?content_type=timeseries&", query)
  resp <- ons_perform(ons_request(url), "The ONS search service")
  body <- tryCatch(httr2::resp_body_json(resp, check_type = FALSE), error = function(e) NULL)
  if (!is.list(body) || !"items" %in% names(body)) {
    cli::cli_abort("The ONS search service sent a reply that could not be read. Try again later.",
                   class = "ons_failed", call = NULL)
  }
  body$items
}

#' Search results as a data frame
#' @noRd
search_table <- function(items) {
  field <- function(name) {
    vapply(items, function(x) {
      v <- x[[name]]
      if (is.character(v) && length(v) == 1L) v else NA_character_
    }, character(1L))
  }
  data.frame(
    cdid         = field("cdid"),
    dataset_id   = field("dataset_id"),
    title        = field("title"),
    release_date = london_date(field("release_date")),
    uri          = field("uri"),
    stringsAsFactors = FALSE
  )
}

#' The date in London of an ISO time in UTC, as "YYYY-MM-DD"
#'
#' Midnight in British Summer Time is 23:00 the day before in UTC, so the
#' first ten characters would give the wrong day for summer releases.
#' @noRd
london_date <- function(x) {
  time <- as.POSIXct(x, format = "%Y-%m-%dT%H:%M:%OS", tz = "UTC")
  out <- format(time, "%Y-%m-%d", tz = "Europe/London")
  ifelse(is.na(time), substr(x, 1L, 10L), out)
}
