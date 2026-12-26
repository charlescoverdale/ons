#' Download UK house prices
#'
#' Downloads UK average house prices from the HM Land Registry UK House
#' Price Index. Available from 1968. Data is jointly produced by the ONS
#' and HM Land Registry.
#'
#' The function finds the latest monthly file from HM Land Registry, which is
#' about two months behind. Prices are averages for the UK, not adjusted for
#' the seasons. The annual change starts a year after the prices.
#'
#' @param from Date or character (YYYY-MM-DD). Start date. Defaults to
#'   `NULL` (all available data).
#' @param to Date or character (YYYY-MM-DD). End date. Defaults to `NULL`.
#' @param cache Logical. Use cached data if available (default `TRUE`).
#'
#' @return A data frame with columns:
#'   \describe{
#'     \item{date}{Date. First day of the month.}
#'     \item{average_price_gbp}{Numeric. Average house price (GBP).}
#'     \item{annual_change_pct}{Numeric. Annual percentage change.}
#'   }
#'
#' @source
#' <https://www.gov.uk/government/collections/uk-house-price-index-reports>
#'
#' @examples
#' \donttest{
#' op <- options(ons.cache_dir = tempdir())
#' try(ons_house_prices(from = "2020-01-01"))
#' options(op)
#' }
#'
#' @family trade and prices
#' @export
ons_house_prices <- function(from  = NULL,
                             to    = NULL,
                             cache = TRUE) {

  dates <- check_dates(from, to)
  cli::cli_progress_step("Fetching house prices")

  url  <- find_latest_hpi_url(cache = cache)
  text <- download_cached_ons(url, cache = cache, check = is_hpi_csv,
                              site = "HM Land Registry")
  df <- utils::read.csv(text = text, stringsAsFactors = FALSE)
  df <- df[df$Region_Name == "United Kingdom", , drop = FALSE]
  if (nrow(df) == 0L) {
    cli::cli_abort("The file from HM Land Registry has no rows for the United Kingdom.")
  }

  result <- data.frame(
    # "2026-10-01" in some files and "2026-10" in others
    date              = as.Date(paste0(substr(df$Date, 1L, 7L), "-01"), format = "%Y-%m-%d"),
    average_price_gbp = as.numeric(df$Average_Price),
    annual_change_pct = as.numeric(df$Annual_Change),
    stringsAsFactors  = FALSE
  )
  if (anyNA(result$date)) {
    cli::cli_abort("The file from HM Land Registry has dates that could not be read.")
  }
  result <- result[order(result$date), ]
  cli::cli_progress_done()
  filter_dates(result, dates, "The UK house price series")
}


#' Is this the average prices file of the UK House Price Index?
#' @noRd
is_hpi_csv <- function(text) {
  header <- sub("[\r\n].*", "", text)
  all(vapply(c("Date", "Region_Name", "Average_Price", "Annual_Change"),
             function(x) grepl(x, header, fixed = TRUE), logical(1L)))
}


#' Address of the newest UK House Price Index file
#'
#' HM Land Registry publishes a new file each month, about two months behind,
#' with the month in its name. This tries this month and then the six before.
#' The answer is cached with the data.
#'
#' @noRd
find_latest_hpi_url <- function(cache = TRUE, today = Sys.Date()) {
  base_url <- paste0(
    "https://publicdata.landregistry.gov.uk/market-trend-data/",
    "house-price-index-data/Average-prices-"
  )
  ons_cached("newest:hpi", function() find_hpi_url_by_probe(base_url, today), cache)
}


#' Probe for the latest HPI file by trying recent months
#'
#' @noRd
find_hpi_url_by_probe <- function(base_url, today = Sys.Date()) {
  # Step back from the first of the month: a month before the 31st is not
  # always a date
  first  <- as.Date(format(today, "%Y-%m-01"))
  months <- format(seq(first, by = "-1 month", length.out = 7L), "%Y-%m")

  for (url in paste0(base_url, months, ".csv")) {
    req <- httr2::req_method(ons_request(url), "HEAD")
    found <- tryCatch({
      ons_perform(req, "HM Land Registry")
      TRUE
    }, ons_not_found = function(e) FALSE)
    if (found) return(url)
  }

  cli::cli_abort(
    "Could not find a recent HPI file from HM Land Registry. Tried {months[7]} to {months[1]}."
  )
}
