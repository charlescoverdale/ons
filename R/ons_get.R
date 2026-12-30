# Any ONS series by its code: find the datasets that hold it, and choose one.

ONS_FREQUENCIES <- c("monthly", "quarterly", "annual")

#' Any ONS time series, by its code
#'
#' Every ONS time series has a short code, which the ONS calls a CDID. Give one or
#' more, and get the figures. [ons_search()] finds codes, and so does the
#' [ONS website](https://www.ons.gov.uk/timeseriestool).
#'
#' @section Which figures you get:
#' The same code can be in several ONS datasets, which come out on different days
#' and hold different frequencies. The trade balance, `"IKBJ"`, is monthly in the
#' trade release (`"MRET"`) and quarterly in the national accounts (`"QNA"`). When
#' there is a choice, `ons_get()` takes
#'
#' 1. the highest frequency that is still published: monthly before quarterly
#'    before annual. One that stopped over 13 months before the newest figures is
#'    not used, and a message says so.
#' 2. from the dataset released last, which should have the latest revisions. Of
#'    several released on the same day, it takes `"QNA"`, the quarterly national
#'    accounts, or else the first in the alphabet. A warning says so if their
#'    figures differ, as they do for some series on the government's finances.
#'
#' A message names the dataset it used and the others that have the code. To choose
#' yourself, set `frequency` or `dataset`. Datasets last released over a year before
#' the newest one are read only if you name them. A warning tells you if the ONS has
#' not updated a series for over a year.
#'
#' @section Signs and frequencies:
#' The figures are as the ONS publishes them. A few codes have the opposite sign to
#' their title: `"J5II"`, "Net Borrowing", is negative when the government borrows.
#' `"DZLS"` is the same with the usual sign.
#'
#' If you ask for codes of different frequencies at once, a quarter carries the date
#' of its first month, as that month does. `attr(x, "series")` has the frequency of
#' each code.
#'
#' @section If the ONS changes its search:
#' `ons_get()` and [ons_search()] ask the ONS search service, at
#' `api.beta.ons.gov.uk`, where a code is. The ONS says that this service "is
#' currently in Beta and still being developed" and that "there may occasionally be
#' breaking changes" (<https://developer.ons.gov.uk/>, read on 28 December 2026).
#' If that happens you get an error, not wrong figures. The functions for one
#' subject, such as [ons_cpi()], do not use the search.
#'
#' @param cdid One or more codes, up to 50, such as `"IHYQ"` for growth in GDP.
#'   Small letters work too.
#' @param from,to First and last date to keep, as a `Date` or as text such as
#'   `"2020-01-31"`. A period is kept if its first day is between them. The
#'   default, `NULL`, keeps everything.
#' @param cache `TRUE` uses a saved copy that is under a day old, if there is one,
#'   unless new figures were due since. `FALSE` downloads again.
#' @param frequency `"monthly"`, `"quarterly"` or `"annual"`. Annual figures can
#'   go back further: GDP is annual from 1948 and quarterly from 1955.
#' @param dataset One ONS dataset, such as `"QNA"`: see `dataset_id` in
#'   [ons_search()].
#'
#' @return A data frame with one row for each code and period, and the columns
#'   \describe{
#'     \item{date}{Date. The first day of the period. Rates from the Labour Force
#'       Survey are averages of three months and carry the middle one. Growth in
#'       average earnings carries the last of its three.}
#'     \item{cdid}{Text. The code.}
#'     \item{value}{Number.}
#'   }
#'   `attr(x, "series")` is a data frame with the ONS's title, dataset, unit,
#'   release date, next release and the frequency, one row for each code.
#' @source <https://www.ons.gov.uk>
#' @examples
#' \donttest{
#' op <- options(ons.cache_dir = tempdir())
#' try({
#'   # Growth in GDP a head, and inflation
#'   ons_get(c("N3Y7", "D7G7"), from = "2026-01-01")
#'
#'   # GDP before the quarterly figures start
#'   gdp <- ons_get("ABMI", frequency = "annual", to = "1954-12-31")
#'   gdp
#'   attr(gdp, "series")
#' })
#' options(op)
#' }
#' @family any series
#' @export
ons_get <- function(cdid, from = NULL, to = NULL, cache = TRUE,
                    frequency = NULL, dataset = NULL) {
  codes <- check_codes(cdid)
  if (!is.null(frequency)) frequency <- check_choice(frequency, ONS_FREQUENCIES, "frequency")
  if (!is.null(dataset)) dataset <- toupper(check_text(dataset, "dataset", "one ONS dataset, such as \"QNA\""))
  dates <- check_dates(from, to)

  parts <- lapply(codes, function(code) {
    found  <- ons_find(code, dataset, cache)
    # Newest release first, so the first copy with up to date figures at the
    # highest frequency there is settles it.
    wanted <- if (is.null(frequency)) ONS_FREQUENCIES[[1L]] else frequency
    copies <- ons_copies(code, found$uri, cache, function(x) has_current(x, wanted), found$released)
    if (length(copies) == 0L) {
      cli::cli_abort(c(
        "The ONS search lists {.val {code}}, but the ONS website has no file for it.",
        "i" = "It may have moved today. Try again later."
      ), call = NULL)
    }
    chosen <- choose_copy(copies, frequency)
    if (is.null(dataset)) {
      say_dataset(chosen$info, found$every)
      warn_if_old(chosen$info)
    }
    out <- filter_dates(chosen$data, dates, code)
    say_zeros(out, code)
    list(info = chosen$info, data = cbind(out["date"], cdid = rep(code, nrow(out)), out["value"]))
  })

  result <- do.call(rbind, lapply(parts, `[[`, "data"))
  rownames(result) <- NULL
  attr(result, "series") <- do.call(rbind, lapply(parts, `[[`, "info"))
  result
}


#' Search for ONS time series
#'
#' Finds time series by the words in their titles, and gives the codes to use in
#' [ons_get()]. A series that is in several datasets has a row for each.
#'
#' @param query What to look for, such as `"GDP growth"`, or a code.
#' @param limit The most rows to return, from 1 to 1000. A message says how many
#'   there are in all.
#'
#' @return A data frame with one row for each series and dataset, and the columns
#'   \describe{
#'     \item{cdid}{Text. The code, to give to [ons_get()].}
#'     \item{dataset_id}{Text. The dataset it is in, which [ons_get()] takes as
#'       `dataset`.}
#'     \item{title}{Text. What the ONS calls the series.}
#'     \item{release_date}{Text. The day the dataset last came out, as
#'       `"2026-12-31"`.}
#'   }
#' @inheritSection ons_get If the ONS changes its search
#' @source <https://developer.ons.gov.uk/search/>
#' @examples
#' \donttest{
#' op <- options(ons.cache_dir = tempdir())
#' try(ons_search("GDP per head", limit = 5))
#' options(op)
#' }
#' @family any series
#' @export
ons_search <- function(query, limit = 10L) {
  query <- check_text(query, "query", "text to look for, such as \"GDP growth\"")
  if (!is.numeric(limit) || length(limit) != 1L || !isTRUE(limit >= 1 && limit <= 1000)) {
    cli::cli_abort("{.arg limit} must be a number from 1 to 1000.", call = NULL)
  }
  limit <- floor(limit)
  found <- search_ons(paste0("q=", utils::URLencode(enc2utf8(query), reserved = TRUE), "&limit=", limit),
                      cache = FALSE)
  if (nrow(found$table) == 0L) {
    cli::cli_inform("The ONS has no time series for {.val {query}}.")
  } else if (found$count > nrow(found$table)) {
    cli::cli_inform("The first {nrow(found$table)} of {found$count}. Set {.arg limit} for more.")
  }
  found$table[c("cdid", "dataset_id", "title", "release_date")]
}

# Ask the search service. Returns the number of matches and a table of them.
search_ons <- function(query, cache) {
  url  <- paste0("https://api.beta.ons.gov.uk/v1/search?content_type=timeseries&", query)
  text <- ons_download(url, is_search_reply, "a list of series", cache, due = search_due)
  body <- jsonlite::fromJSON(text, simplifyVector = FALSE)
  field <- function(name) {
    vapply(body$items, function(x) {
      if (is.character(x[[name]]) && length(x[[name]]) == 1L) x[[name]] else NA_character_
    }, "")
  }
  table <- data.frame(cdid = field("cdid"), dataset_id = field("dataset_id"), title = field("title"),
                      release_date = london_date(field("release_date")), uri = field("uri"))
  count <- if (is.numeric(body$count)) body$count else nrow(table)
  list(count = count, table = table)
}

is_search_reply <- function(text) {
  body <- tryCatch(jsonlite::fromJSON(text, simplifyVector = FALSE), error = function(e) NULL)
  is.list(body) && "items" %in% names(body)
}

# The day in London of a time in UTC. Midnight in a British summer is 23:00 the
# day before in UTC.
london_date <- function(x) {
  time <- as.POSIXct(x, format = "%Y-%m-%dT%H:%M:%OS", tz = "UTC")
  day  <- format(time, "%Y-%m-%d", tz = "Europe/London")
  day[is.na(time)] <- substr(x[is.na(time)], 1L, 10L)
  day
}

# Where the copies of a code are, newest release first, and every dataset that
# has it. Without `dataset`, copies that are over a year behind are left out.
ons_find <- function(cdid, dataset, cache) {
  hits <- search_ons(paste0("cdids=", cdid, "&limit=50"), cache)$table
  # The search also returns near matches
  hits <- hits[toupper(hits$cdid) %in% cdid & !is.na(hits$uri) & nzchar(hits$uri), ]
  if (nrow(hits) == 0L) {
    cli::cli_abort(c("The ONS has no series with the code {.val {cdid}}.",
                     "i" = "{.fn ons_search} finds codes by keyword."), call = NULL)
  }
  hits$dataset_id <- toupper(hits$dataset_id)
  released <- as.numeric(as.Date(hits$release_date))
  released[is.na(released)] <- max(released, 0, na.rm = TRUE)
  in_order <- order(-released, hits$dataset_id, method = "radix")
  hits  <- hits[in_order, ]
  every <- hits$dataset_id
  hits$released <- released[in_order]
  if (is.null(dataset)) {
    hits <- hits[hits$released >= max(released) - 366, ]
  } else {
    hits <- hits[every %in% dataset, ]
    if (nrow(hits) == 0L) {
      cli::cli_abort(c("{.arg dataset} is {.val {dataset}}, which does not have {.val {cdid}}.",
                       "i" = "It is in {.val {every}}."), call = NULL)
    }
  }
  list(uri = hits$uri, released = hits$released, every = every)
}

# Download and read the copies of a series. A copy that is not there is left out.
# Any other failure is an error: going on with the rest could return figures that
# have since been revised. `enough` says if a copy settles it, to save downloads:
# after that, only copies `released` on the same day are read, to compare them.
ons_copies <- function(cdid, uris, cache, enough = function(copy) FALSE, released = seq_along(uris)) {
  copies  <- list()
  settled <- NULL
  for (i in seq_along(uris)) {
    if (!is.null(settled) && released[[i]] != settled) break
    uri  <- uris[[i]]
    what <- paste0(cdid, " (", toupper(basename(uri)), ")")
    text <- tryCatch(
      ons_download(paste0("https://www.ons.gov.uk/generator?format=csv&uri=", uri),
                   is_ons_csv, what, cache),
      ons_not_there = function(e) NULL
    )
    if (is.null(text)) next
    copy   <- read_ons_csv(text, cdid)
    copies <- c(copies, list(copy))
    if (is.null(settled) && enough(copy)) settled <- released[[i]]
  }
  copies
}

# Does a copy have figures of a frequency up to about its release?
has_current <- function(copy, frequency) {
  dates <- copy$data$date[copy$data$frequency == frequency]
  length(dates) > 0L && !is.na(copy$info$release_date) &&
    period_end(max(dates), frequency) >= copy$info$release_date - 396
}

# Choose a copy and a frequency, by the rule in the help of ons_get(). "Still
# published" means that the last period ends within 13 months of the newest one
# in any copy, because annual figures can come out a year after monthly ones.
choose_copy <- function(copies, frequency = NULL) {
  spans <- do.call(rbind, lapply(seq_along(copies), function(i) {
    x <- copies[[i]]
    has <- intersect(ONS_FREQUENCIES, x$data$frequency)
    last <- vapply(has, function(f) as.numeric(max(x$data$date[x$data$frequency == f])), 0)
    data.frame(copy = rep(i, length(has)), frequency = has,
               end = as.numeric(period_end(as.Date(last, origin = "1970-01-01"), has)),
               released = rep(as.numeric(x$info$release_date), length(has)),
               dataset = rep(x$info$dataset, length(has)))
  }))
  cdid <- copies[[1L]]$info$cdid
  if (nrow(spans) == 0L) {
    cli::cli_abort("The ONS's file for {.val {cdid}} has no figures in it.", call = NULL)
  }

  if (is.null(frequency)) {
    current   <- spans$end >= max(spans$end) - 396
    frequency <- intersect(ONS_FREQUENCIES, spans$frequency[current])[[1L]]
    stopped   <- spans[match(spans$frequency, ONS_FREQUENCIES) < match(frequency, ONS_FREQUENCIES), ]
    if (nrow(stopped) > 0L) {
      stopped <- stopped[which.max(stopped$end), ]
      year <- format(as.Date(stopped$end, origin = "1970-01-01"), "%Y")
      cli::cli_inform("{cdid}: {stopped$frequency} figures stop in {year}, so these are {frequency}. Set {.arg frequency} to choose.")
    }
    spans <- spans[current, ]
  } else if (!frequency %in% spans$frequency) {
    has <- intersect(ONS_FREQUENCIES, spans$frequency)
    cli::cli_abort("{.val {cdid}} has no {frequency} figures, only {.or {has}} ones.", call = NULL)
  }

  spans <- spans[spans$frequency == frequency, ]
  released <- replace(spans$released, is.na(spans$released), -Inf)
  # On 22 December 2026 the EDP dataset still had the GDP (BKTL) of November, when
  # QNA had the new figures
  spans <- spans[order(-released, -spans$end, spans$dataset != "QNA", spans$dataset, method = "radix"), ]
  best  <- copies[[spans$copy[[1L]]]]
  figures <- function(copy) {
    data <- copy$data[copy$data$frequency == frequency, c("date", "value")]
    data <- data[order(data$date), ]
    rownames(data) <- NULL
    data
  }
  data   <- figures(best)
  rivals <- spans$copy[-1L][which(spans$released[-1L] == spans$released[[1L]])]
  differ <- vapply(copies[rivals], function(copy) {
    both <- merge(data, figures(copy), by = "date")
    any(both$value.x != both$value.y)
  }, NA)
  if (any(differ)) {
    others <- vapply(copies[rivals][differ], function(copy) copy$info$dataset, "")
    cli::cli_warn(c(
      "{cdid}: {others} came out on the same day as {best$info$dataset} with different figures.",
      "i" = "These are from {best$info$dataset}. Set {.arg dataset} to choose."
    ))
  }
  best$info$frequency <- frequency
  list(info = best$info, data = data)
}

# Name the dataset used, if there was a choice.
say_dataset <- function(info, every) {
  others <- setdiff(every, info$dataset)
  if (length(others) > 0L) {
    when <- if (is.na(info$release_date)) "" else paste0(", released ", info$release_date)
    cli::cli_inform("{info$cdid}: {info$frequency} figures from dataset {info$dataset}{when}. Also in {others}.")
  }
}

# Everything the ONS still publishes comes out at least once a year.
warn_if_old <- function(info) {
  if (!is.na(info$release_date) && info$release_date < Sys.Date() - 400) {
    cli::cli_warn(c(
      "The ONS last updated series {.val {info$cdid}} on {info$release_date}.",
      "i" = "It may have been replaced. {.fn ons_search} finds others."
    ))
  }
}

# Some files have a zero for each period before the figures start, such as GDP a
# head (IHXW) from 1946 to 1954.
say_zeros <- function(data, cdid) {
  first <- match(TRUE, data$value != 0)
  if (!is.na(first) && first > 4L) {
    cli::cli_inform(c(
      "!" = "{cdid} starts with {first - 1L} zeros, up to {data$date[first - 1L]}.",
      "i" = "The ONS may mean that it has no figures. Set {.arg from} to leave them out."
    ))
  }
}
