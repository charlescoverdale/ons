# Everything that fetches or saves a file from the ONS.

ONS_ISSUES <- "https://github.com/charlescoverdale/ons/issues"

# The text at `url`. A saved copy under a day old is used again. Otherwise it is
# downloaded, and saved only if `check` says it is what was asked for: the ONS
# can send a web page in place of data. If there is no new copy, an old one is
# used with a warning that gives its date. `due` says if something new was due since
# the copy was saved.
#
# The error has the class "ons_not_there" if the ONS says that there is no such
# page, and "ons_failed" for anything else. The second says nothing about whether
# the series exists.
ons_download <- function(url, check, what, cache = TRUE, due = release_due) {
  check_flag(cache, "cache")
  file  <- file.path(ons_cache_dir(), cache_name(url))
  saved <- read_saved(file, url)
  day   <- if (!is.null(saved)) format(file.mtime(file), "%Y-%m-%d")
  if (cache && !is.null(saved) &&
      difftime(Sys.time(), file.mtime(file), units = "hours") < ons_cache_ttl() &&
      !due(saved, file.mtime(file))) {
    return(saved)
  }

  cli::cli_inform("Downloading {what} from the ONS.")
  problem <- tryCatch({
    text <- ons_request(url)
    if (!check(text)) {
      no_data(paste("the ONS sent", if (!nzchar(trimws(text))) "an empty reply" else if (grepl("^\\s*<", text))
                "a web page in place of the data" else "something else in place of the data"),
              paste("Try again later. If it goes on, please report it at", ONS_ISSUES))
    }
    if (cache) save_copy(text, file, url)
    return(text)
  }, ons_failed = identity, ons_not_there = identity)

  reason <- conditionMessage(problem)
  if (cache && !is.null(saved) && inherits(problem, "ons_failed")) {
    cli::cli_warn(c("No new copy of {what} from the ONS, so this is the one saved on {day}.",
                    "x" = "{reason}", "i" = "Address: {.url {url}}"))
    return(saved)
  }
  cli::cli_abort(c(
    "Could not get {what} from the ONS: {.url {url}}",
    "x" = "{reason}", "i" = "{problem$advice}",
    "i" = if (!is.null(saved)) "There is a copy saved on {day}: use it with {.code cache = TRUE}."
  ), class = intersect(class(problem), c("ons_failed", "ons_not_there")), call = NULL)
}

# Were new figures due between the day this copy was saved and today? Each file gives
# the date of its next release, but not the hour, so on the day itself the package
# asks again each time until the date moves on.
release_due <- function(text, saved_at, now = Sys.time()) {
  found <- regmatches(text, regexec("\"Next release\",\"([0-9]{1,2}) ([A-Za-z]+) ([0-9]{4})\"", text))[[1L]]
  if (length(found) == 0L) return(FALSE)
  due <- as.Date(sprintf("%s-%02d-%02d", found[[4L]], match(found[[3L]], month.name), as.integer(found[[2L]])),
                 optional = TRUE)
  day <- function(time) as.Date(format(time, "%Y-%m-%d", tz = "Europe/London"))
  isTRUE(due >= day(saved_at) && due <= day(now))
}

# The same for a reply of the search service, which says when each dataset last came
# out but not when it is next due. The ONS releases at 7:00 and 9:30. A copy from
# before 10:00 is not used after the 7:00 that comes before or after it.
search_due <- function(text, saved_at, now = Sys.time()) {
  today <- as.Date(format(now, "%Y-%m-%d", tz = "Europe/London"))
  at    <- function(day, time) as.numeric(as.POSIXct(paste(day, time), tz = "Europe/London"))
  any(vapply(0:1, function(back) {
    as.numeric(saved_at) < at(today - back, "10:00") && as.numeric(now) >= at(today - back, "07:00")
  }, NA))
}

# Stop inside ons_download(), with the reason and what to do about it.
no_data <- function(reason, advice, class = "ons_failed") {
  rlang::abort(reason, advice = advice, class = class, call = NULL)
}

# One request. The ONS allows 15 in ten seconds at its busiest, and asks users to
# wait as long as it says (https://developer.ons.gov.uk/bots/). This makes five at
# once and then one every two seconds, tries four times, and reports a wait of over 20 seconds,
# which can be an hour, instead of sleeping through it.
ons_request <- function(url) {
  version <- utils::packageDescription("ons", fields = "Version")
  resp <- tryCatch(
    httr2::request(url) |>
      httr2::req_user_agent(paste0("ons/", version, " (+https://CRAN.R-project.org/package=ons)")) |>
      httr2::req_throttle(capacity = 5, fill_time_s = 10) |>
      httr2::req_timeout(60) |>
      httr2::req_retry(max_tries = 4, retry_on_failure = TRUE, backoff = function(i) 2^(i - 1),
                       is_transient = worth_a_wait) |>
      httr2::req_error(is_error = function(resp) FALSE) |>
      httr2::req_perform() |>
      # A pound sign in the name of the file, which nothing here needs
      withCallingHandlers(warning = function(w) {
        if (grepl("translate|input string", conditionMessage(w))) invokeRestart("muffleWarning")
      }),
    error = function(e) {
      cause <- conditionMessage(if (inherits(e$parent, "error")) e$parent else e)
      no_data(paste0("the website could not be reached (", cause, ")"),
              "Check your internet connection, or try again later.")
    }
  )
  status <- httr2::resp_status(resp)
  if (status %in% c(404L, 410L)) {
    no_data(paste0("there is no such page (HTTP ", status, ")"),
            paste("It may have moved. Please report it at", ONS_ISSUES), class = "ons_not_there")
  }
  if (status == 429L) {
    wait <- httr2::resp_retry_after(resp)
    no_data("there were too many requests (HTTP 429)",
            if (isTRUE(wait > 60)) sprintf("The ONS asks you to wait %.0f minutes.", ceiling(wait / 60))
            else "Wait a few minutes and try again.")
  }
  if (status >= 400L) {
    no_data(paste0("the website answered with an error (HTTP ", status, ")"), "Try again later.")
  }
  if (httr2::resp_has_body(resp)) httr2::resp_body_string(resp, encoding = "UTF-8") else ""
}

worth_a_wait <- function(resp) {
  wait <- httr2::resp_retry_after(resp)
  httr2::resp_status(resp) %in% c(429L, 502L, 503L, 504L) && (is.na(wait) || wait <= 20)
}


# Saved copies ----------------------------------------------------------------

ons_cache_dir <- function() {
  getOption("ons.cache_dir", default = tools::R_user_dir("ons", "cache"))
}

ons_cache_ttl <- function() {
  hours <- getOption("ons.cache_ttl", default = 24)
  if (!is.numeric(hours) || length(hours) != 1L || is.na(hours) || hours < 0) {
    cli::cli_abort("The option {.code ons.cache_ttl} must be a number of hours, zero or more.", call = NULL)
  }
  hours
}

cache_name <- function(url) {
  hash <- 5381
  for (byte in utf8ToInt(url)) hash <- (hash * 33 + byte) %% 2147483647
  sprintf("ons_%010.0f_%d.rds", hash, nchar(url))
}

# The address is saved with the text and compared, because two addresses can share
# a file name. A file that cannot be read is as good as none.
read_saved <- function(file, url) {
  if (!file.exists(file)) return(NULL)
  held <- tryCatch(suppressWarnings(readRDS(file)), error = function(e) NULL)
  if (is.list(held) && identical(held$key, url)) held$value
}

# Written under another name first, so that nothing is left half written.
save_copy <- function(text, file, url) {
  dir.create(dirname(file), recursive = TRUE, showWarnings = FALSE)
  part <- tempfile("ons_part_", tmpdir = dirname(file))
  on.exit(unlink(part))
  saved <- tryCatch({
    saveRDS(list(key = url, value = text), part)
    file.rename(part, file)
  }, error = function(e) FALSE, warning = function(w) FALSE)
  if (!isTRUE(saved)) {
    cli::cli_warn(c("Could not save a copy in {.path {dirname(file)}}.",
                    "i" = "Choose another folder with {.code options(ons.cache_dir = )}."))
  }
}


#' Delete the saved copies of ONS files
#'
#' Every download is saved in `tools::R_user_dir("ons", "cache")`, or in the folder
#' set with `options(ons.cache_dir = )`, and used again for a day. For another
#' time, set `options(ons.cache_ttl = )` to a number of hours. New figures are fetched
#' on the day they are due all the same. In a folder of your
#' own, only files that ons saved are deleted.
#'
#' @param max_age_days Delete only copies older than this many days. The default,
#'   `NULL`, deletes them all.
#'
#' @return `NULL`, invisibly. A message says how many files were deleted.
#' @examples
#' op <- options(ons.cache_dir = file.path(tempdir(), "ons"))
#' clear_cache(max_age_days = 7)
#' options(op)
#' @export
clear_cache <- function(max_age_days = NULL) {
  if (!is.null(max_age_days) && (!is.numeric(max_age_days) || length(max_age_days) != 1L ||
                                 is.na(max_age_days) || max_age_days < 0)) {
    cli::cli_abort("{.arg max_age_days} must be a number of days, zero or more.", call = NULL)
  }
  dir   <- ons_cache_dir()
  files <- list.files(dir, full.names = TRUE)
  files <- files[!dir.exists(files)]
  if (!is.null(getOption("ons.cache_dir"))) {
    files <- files[grepl("^ons_([0-9]{10}_[0-9]+\\.rds|part_[0-9a-f]+)$", basename(files))]
  }
  if (!is.null(max_age_days)) {
    files <- files[difftime(Sys.time(), file.mtime(files), units = "days") > max_age_days]
  }
  unlink(files)
  cli::cli_inform("Deleted {length(files)} saved file{?s} from {.path {dir}}.")
  invisible(NULL)
}
