#' Download GDP data
#'
#' Downloads quarterly Gross Domestic Product data from the ONS. Levels start
#' in the first quarter of 1955, growth in the second, and growth on a year
#' earlier in the first quarter of 1956. Annual levels go back to 1948: use
#' `ons_get("ABMI", frequency = "annual")`, or `"YBHA"` for current prices.
#'
#' @param measure Character. One of `"growth"` (default, quarter-on-quarter
#'   percentage change), `"yoy"` (percentage change on the same quarter a
#'   year earlier), `"level"` (chained volume measure in GBP millions,
#'   seasonally adjusted), or `"nominal"` (current price GBP millions,
#'   seasonally adjusted). Each series is read from whichever of the
#'   first-estimate (PN2) and quarterly national accounts (QNA) datasets
#'   the ONS released most recently.
#' @param from Date or character (YYYY-MM-DD). Start date. Defaults to
#'   `NULL` (all available data).
#' @param to Date or character (YYYY-MM-DD). End date. Defaults to `NULL`.
#' @param cache Logical. Use cached data if available (default `TRUE`).
#'
#' @return A data frame with columns:
#'   \describe{
#'     \item{date}{Date. First day of the quarter.}
#'     \item{value}{Numeric. GDP value (percent for growth measures,
#'       GBP millions for level measures).}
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
#' try(ons_gdp(from = "2020-01-01"))
#' options(op)
#' }
#'
#' @family economic indicators
#' @export
ons_gdp <- function(measure = c("growth", "yoy", "level", "nominal"),
                    from    = NULL,
                    to      = NULL,
                    cache   = TRUE) {

  measure <- match.arg(measure)

  code <- switch(measure,
    growth  = "IHYQ",
    yoy     = "IHYR",
    level   = "ABMI",
    nominal = "YBHA"
  )

  topic_path   <- "/economy/grossdomesticproductgdp"
  dataset_code <- c("qna", "pn2")

  cli::cli_progress_step("Fetching GDP ({measure})")
  out <- ons_fetch(code, topic_path, dataset_code,
                   from = from, to = to, cache = cache)

  cli::cli_progress_done()
  out
}
