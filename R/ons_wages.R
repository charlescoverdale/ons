#' Download average weekly earnings
#'
#' Downloads average weekly earnings (AWE) for the whole economy in Great
#' Britain from the ONS. All measures are seasonally adjusted. Available from
#' January 2000 (growth from March 2001).
#'
#' The level and the growth rate are for total pay, which includes bonuses.
#' The real index is for regular pay, which does not, so its growth is not
#' the growth rate less inflation.
#'
#' @param measure Character. One of `"level"` (default, total pay in GBP per
#'   week), `"growth"` (total pay, average of three months on the same three
#'   a year earlier, percent), or `"real"` (index of regular pay after
#'   inflation, 2015 = 100).
#' @param from Date or character (YYYY-MM-DD). Start date. Defaults to
#'   `NULL` (all available data).
#' @param to Date or character (YYYY-MM-DD). End date. Defaults to `NULL`.
#' @param cache Logical. Use cached data if available (default `TRUE`).
#'
#' @return A data frame with columns:
#'   \describe{
#'     \item{date}{Date. First day of the month. For growth, the last month
#'       of the three.}
#'     \item{value}{Numeric. Earnings level (GBP), growth rate (percent),
#'       or real index.}
#'   }
#'   `attr(x, "series")` is a one-row data frame with the ONS title, dataset,
#'   unit, frequency and release date.
#'
#' @source
#' <https://www.ons.gov.uk>
#'
#' @examples
#' \donttest{
#' op <- options(ons.cache_dir = tempdir())
#' try(ons_wages(from = "2020-01-01"))
#' options(op)
#' }
#'
#' @family labour market
#' @export
ons_wages <- function(measure = c("level", "growth", "real"),
                      from    = NULL,
                      to      = NULL,
                      cache   = TRUE) {

  measure <- match.arg(measure)

  cdid <- switch(measure,
    level  = "KAB9",
    growth = "KAC3",
    real   = "A2F8"
  )

  topic_path   <- "/employmentandlabourmarket/peopleinwork/earningsandworkinghours"
  dataset_code <- if (measure == "real") "emp" else "lms"

  cli::cli_progress_step("Fetching average weekly earnings ({measure})")
  out <- ons_fetch(cdid, topic_path, dataset_code,
                   from = from, to = to, cache = cache)

  cli::cli_progress_done()
  out
}
