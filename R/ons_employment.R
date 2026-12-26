#' Download employment rate
#'
#' Downloads the UK employment rate (aged 16 to 64, seasonally adjusted)
#' from the ONS Labour Market Statistics. Available from
#' February 1971.
#'
#' The monthly figures are averages of three months. The ONS files each under
#' the middle month, so the rate for August to October 2026 is dated
#' 2026-09-01. Growth in average earnings from [ons_wages()] covers the same
#' three months but is dated by the last one.
#'
#' @param group Character. One of `"total"` (default), `"male"`, or
#'   `"female"`.
#' @param from Date or character (YYYY-MM-DD). Start date. Defaults to
#'   `NULL` (all available data).
#' @param to Date or character (YYYY-MM-DD). End date. Defaults to `NULL`.
#' @param cache Logical. Use cached data if available (default `TRUE`).
#'
#' @return A data frame with columns:
#'   \describe{
#'     \item{date}{Date. First day of the middle month of the three.}
#'     \item{value}{Numeric. Employment rate (percent).}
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
#' try(ons_employment(from = "2020-01-01"))
#' options(op)
#' }
#'
#' @family labour market
#' @export
ons_employment <- function(group = c("total", "male", "female"),
                           from  = NULL,
                           to    = NULL,
                           cache = TRUE) {

  group <- match.arg(group)

  cdid <- switch(group,
    total  = "LF24",
    male   = "MGSV",
    female = "LF25"
  )

  topic_path   <- "/employmentandlabourmarket/peopleinwork/employmentandemployeetypes"
  dataset_code <- "lms"

  cli::cli_progress_step("Fetching employment rate ({group})")
  out <- ons_fetch(cdid, topic_path, dataset_code,
                   from = from, to = to, cache = cache)

  cli::cli_progress_done()
  out
}
