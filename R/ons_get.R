#' Download any ONS time series by CDID code
#'
#' Fetches time series from the ONS website by their CDID, the short code
#' the ONS gives every series. Codes can be found with [ons_search()] or in
#' the time series explorer at \url{https://www.ons.gov.uk/timeseriestool}.
#'
#' @details
#' Many codes are in several ONS datasets, which are released on different
#' days and hold different frequencies. The trade balance, `"IKBJ"`, is
#' monthly in the trade release (`"MRET"`) and quarterly in the national
#' accounts (`"QNA"`). `ons_get()` uses the highest frequency that is still
#' being published, from the dataset released last. A message says which
#' dataset that was when there is a choice. Use `frequency` or `dataset` to
#' choose for yourself. Datasets last released over a year before the newest
#' one are not looked at unless you name them.
#'
#' Different codes in one call can have different frequencies.
#'
#' @param cdid Character vector. One or more ONS CDID codes (e.g. `"IHYQ"`
#'   for quarterly GDP growth), in capitals or not. Maximum 50 codes per call.
#' @param from Date or character (YYYY-MM-DD). Drops periods that start
#'   before this date. Defaults to `NULL` (all available data).
#' @param to Date or character (YYYY-MM-DD). Drops periods that start after
#'   this date. Defaults to `NULL` (up to the latest observation).
#' @param cache Logical. Use cached data if available (default `TRUE`).
#' @param frequency `"monthly"`, `"quarterly"` or `"annual"`. The default,
#'   `NULL`, is described in Details. Some annual series go back further
#'   than the quarterly ones: GDP is annual from 1948, quarterly from 1955.
#' @param dataset Optional ONS dataset to read, such as `"QNA"`. See
#'   `dataset_id` in [ons_search()].
#'
#' @return A data frame with columns:
#'   \describe{
#'     \item{date}{Date. First day of the period. For series that are
#'       three-month averages, it is in the month the ONS files them under:
#'       the middle month for Labour Force Survey rates, the last for
#'       growth in average earnings.}
#'     \item{cdid}{Character. The CDID code.}
#'     \item{value}{Numeric. Observation value.}
#'   }
#'   `attr(x, "series")` is a data frame with the title, dataset, unit,
#'   frequency and release date of each series.
#'
#' @source
#' <https://www.ons.gov.uk>
#'
#' @examples
#' \donttest{
#' op <- options(ons.cache_dir = tempdir())
#' try({
#'   ons_get("IHYQ", from = "2020-01-01")
#'
#'   # Annual GDP before the quarterly figures start
#'   gdp <- ons_get("ABMI", frequency = "annual", to = "1954-12-31")
#'   gdp
#'   attr(gdp, "series")
#' })
#' options(op)
#' }
#'
#' @family data access
#' @export
ons_get <- function(cdid,
                    from      = NULL,
                    to        = NULL,
                    cache     = TRUE,
                    frequency = NULL,
                    dataset   = NULL) {

  if (!is.character(cdid) || length(cdid) == 0L) {
    cli::cli_abort("{.arg cdid} must be a character vector of ONS CDID codes.")
  }
  codes <- unique(toupper(trimws(cdid)))
  bad <- is.na(codes) | !grepl("^[A-Z0-9]+$", codes)
  if (any(bad)) {
    cli::cli_abort(c(
      "{.arg cdid} must hold codes made of letters and digits, such as {.val IHYQ}.",
      "x" = "Not a code: {.val {unique(cdid[is.na(cdid) | toupper(trimws(cdid)) %in% codes[bad]])}}."
    ))
  }
  if (length(codes) > 50L) {
    cli::cli_abort("Maximum 50 CDID codes per call.")
  }
  if (!is.null(frequency)) frequency <- match.arg(frequency, ONS_FREQUENCIES)
  if (!is.null(dataset) &&
      (!is.character(dataset) || length(dataset) != 1L || is.na(dataset))) {
    cli::cli_abort("{.arg dataset} must be one ONS dataset, such as {.val QNA}.")
  }
  dates <- check_dates(from, to)

  parts <- lapply(codes, function(code) {
    cli::cli_progress_step("Fetching {.val {code}}")
    held <- ons_find(code, dataset, cache)
    # Newest release first, so the first copy with up-to-date values at the
    # frequency wanted, or at the highest there is, settles it
    wanted <- if (is.null(frequency)) "monthly" else frequency
    copies <- ons_copies(code, held$uri, cache, function(x) has_current(x, wanted))
    chosen <- choose_copy(copies, frequency)
    cli::cli_progress_done()
    say_dataset(chosen$info, attr(held, "all"), dataset)

    out <- filter_dates(chosen$data, dates, code)
    list(info = chosen$info,
         data = data.frame(date = out$date, cdid = rep(code, nrow(out)),
                           value = out$value, stringsAsFactors = FALSE))
  })

  result <- do.call(rbind, lapply(parts, `[[`, "data"))
  rownames(result) <- NULL
  attr(result, "series") <- do.call(rbind, lapply(parts, `[[`, "info"))
  result
}

#' Datasets that hold a code
#' @param dataset One dataset, or `NULL` for all that are up to date.
#' @return Rows of [search_table()], newest release first, with all the
#'   datasets that hold the code as the attribute `all`.
#' @noRd
ons_find <- function(cdid, dataset = NULL, cache = TRUE) {
  query <- paste0("cdids=", cdid, "&limit=50")
  hits <- ons_cached(paste0("search:", query), function() {
    search_table(ons_search_items(query))
  }, cache)
  hits <- hits[toupper(hits$cdid) %in% cdid & !is.na(hits$uri) & nzchar(hits$uri), ]
  if (nrow(hits) == 0L) {
    cli::cli_abort(c(
      "The ONS has no series with the code {.val {cdid}}.",
      "i" = "{.fn ons_search} finds codes by keyword."
    ), call = NULL)
  }
  released <- as.Date(hits$release_date)
  hits <- hits[order(released, decreasing = TRUE), ]
  released <- sort(released, decreasing = TRUE, na.last = TRUE)
  every <- toupper(hits$dataset_id)

  if (is.null(dataset)) {
    hits <- hits[is.na(released) | released >= released[1L] - 366 | is.na(released[1L]), ]
  } else {
    hits <- hits[every %in% toupper(dataset), ]
    if (nrow(hits) == 0L) {
      cli::cli_abort("{.val {cdid}} is not in dataset {.val {toupper(dataset)}}. It is in {.val {every}}.",
                     call = NULL)
    }
  }
  attr(hits, "all") <- every
  hits
}

#' Name the dataset used, when there was a choice
#' @noRd
say_dataset <- function(info, every, dataset) {
  others <- setdiff(every, info$dataset)
  if (is.null(dataset) && length(others)) {
    when <- if (is.na(info$release_date)) "" else {
      paste0(", released ", format(info$release_date, "%Y-%m-%d"))
    }
    cli::cli_inform(c(
      "i" = "{info$cdid}: {info$frequency} values from dataset {info$dataset}{when}. Also in {others}."
    ))
  }
}
