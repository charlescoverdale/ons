#' Search for ONS time series
#'
#' Searches the ONS catalogue for time series matching a keyword or phrase.
#' Returns CDID codes, titles, and dataset information that can be used with
#' [ons_get()]. A series that is in several datasets has a row for each.
#'
#' @param query Character. Search term (e.g. `"GDP growth"`, `"unemployment"`).
#' @param limit Integer. Maximum number of results to return (default 10,
#'   maximum 50).
#'
#' @return A data frame with columns:
#'   \describe{
#'     \item{cdid}{Character. The CDID code.}
#'     \item{dataset_id}{Character. The ONS dataset that holds it. Pass it to
#'       [ons_get()] as `dataset` to read that copy.}
#'     \item{title}{Character. Description of the series.}
#'     \item{release_date}{Character. Date of the most recent release, as
#'       YYYY-MM-DD.}
#'   }
#'
#' @source
#' <https://www.ons.gov.uk>
#'
#' @examples
#' \donttest{
#' op <- options(ons.cache_dir = tempdir())
#' try(ons_search("GDP growth"))
#' options(op)
#' }
#'
#' @family data access
#' @export
ons_search <- function(query, limit = 10L) {

  if (!is.character(query) || length(query) != 1L || is.na(query) || !nzchar(trimws(query))) {
    cli::cli_abort("{.arg query} must be a non-empty string.")
  }
  if (!is.numeric(limit) || length(limit) != 1L || is.na(limit) || limit < 1) {
    cli::cli_abort("{.arg limit} must be a whole number from 1 to 50.")
  }
  limit <- min(floor(limit), 50)

  items <- ons_search_items(paste0(
    "q=", utils::URLencode(enc2utf8(query), reserved = TRUE), "&limit=", limit
  ))
  if (length(items) == 0L) {
    cli::cli_alert_info("No results found for {.val {query}}.")
  }
  search_table(items)[c("cdid", "dataset_id", "title", "release_date")]
}
