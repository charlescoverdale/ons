#' Download monthly GDP estimate
#'
#' Downloads the monthly estimate of GDP from the ONS: an index of gross
#' value added in volume terms, seasonally adjusted. Available from January
#' 1997.
#'
#' @param from Date or character (YYYY-MM-DD). Start date. Defaults to
#'   `NULL` (all available data).
#' @param to Date or character (YYYY-MM-DD). End date. Defaults to `NULL`.
#' @param cache Logical. Use cached data if available (default `TRUE`).
#'
#' @return A data frame with columns:
#'   \describe{
#'     \item{date}{Date. First day of the month.}
#'     \item{value}{Numeric. Monthly GDP index (2024 = 100 at
#'       the end of 2026; the ONS moves the base year from time to time).}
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
#' try(ons_monthly_gdp(from = "2020-01-01"))
#' options(op)
#' }
#'
#' @family economic indicators
#' @export
ons_monthly_gdp <- function(from  = NULL,
                            to    = NULL,
                            cache = TRUE) {

  # ECY2: Gross Value Added, Monthly (Index 1dp), CVM SA
  topic_path   <- "/economy/grossdomesticproductgdp"
  dataset_code <- "mgdp"
  cdid         <- "ECY2"

  cli::cli_progress_step("Fetching monthly GDP")
  out <- ons_fetch(cdid, topic_path, dataset_code,
                   from = from, to = to, cache = cache)

  cli::cli_progress_done()
  out
}
