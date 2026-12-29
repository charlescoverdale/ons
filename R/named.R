# The functions for the best known series, and the one table of their codes.
#
# If the ONS gives a series a new code or moves it to another dataset, change its
# row here. Then run roxygen2::roxygenise(), which copies the table into the help
# pages, and the live tests (LIVE_CHECKS=true). Every row was checked against the
# ONS's own page for the series on 28 December 2026:
#   https://www.ons.gov.uk/<topic>/timeseries/<code>/<dataset>
#
#   option    what the user chose, "" if there is no choice
#   dataset   one ONS dataset, or several: then the latest release is used
#   adjusted  seasonally adjusted: SA is yes, NSA is no
#   title     how the ONS's title starts, with GBP for the pound sign
ONS_SERIES <- utils::read.table(sep = "|", header = TRUE, quote = "", strip.white = TRUE,
                                colClasses = "character", na.strings = character(), text = "
name             | option     | code | dataset | frequency | unit        | adjusted | title
ons_cpi          | cpi rate   | D7G7 | MM23    | monthly   | %           | NSA | CPI ANNUAL RATE 00: ALL ITEMS
ons_cpi          | cpi index  | D7BT | MM23    | monthly   | index       | NSA | CPI INDEX 00: ALL ITEMS
ons_cpi          | cpih rate  | L55O | MM23    | monthly   | %           | NSA | CPIH ANNUAL RATE 00: ALL ITEMS
ons_cpi          | cpih index | L522 | MM23    | monthly   | index       | NSA | CPIH INDEX 00: ALL ITEMS
ons_cpi          | rpi rate   | CZBH | MM23    | monthly   | %           | NSA | RPI All Items: Percentage change over 12 months
ons_cpi          | rpi index  | CHAW | MM23    | monthly   | index       | NSA | RPI All Items Index
ons_gdp          | growth     | IHYQ | PN2 QNA | quarterly | %           | SA  | Gross Domestic Product: Quarter on Quarter growth: CVM SA
ons_gdp          | yoy        | IHYR | PN2 QNA | quarterly | %           | SA  | Gross Domestic Product: q-on-q4 growth rate CVM SA
ons_gdp          | level      | ABMI | PN2 QNA | quarterly | GBP million | SA  | Gross Domestic Product: chained volume measures: Seasonally adjusted
ons_gdp          | nominal    | YBHA | PN2 QNA | quarterly | GBP million | SA  | Gross Domestic Product at market prices: Current price: Seasonally adjusted
ons_monthly_gdp  |            | ECY2 | MGDP    | monthly   | index       | SA  | Gross Value Added - Monthly
ons_unemployment |            | MGSX | LMS     | monthly   | %           | SA  | Unemployment rate (aged 16 and over, seasonally adjusted)
ons_employment   | total      | LF24 | LMS     | monthly   | %           | SA  | Employment rate (aged 16 to 64, seasonally adjusted)
ons_employment   | male       | MGSV | LMS     | monthly   | %           | SA  | Male employment rate (aged 16 to 64, seasonally adjusted)
ons_employment   | female     | LF25 | LMS     | monthly   | %           | SA  | Female employment rate (aged 16 to 64, seasonally adjusted)
ons_wages        | level      | KAB9 | LMS     | monthly   | GBP         | SA  | AWE: Whole Economy Level (GBP): Seasonally Adjusted Total Pay
ons_wages        | growth     | KAC3 | LMS     | monthly   | %           | SA  | AWE: Whole Economy Year on Year Three Month Average Growth (%): Seasonally Adjusted Total Pay
ons_wages        | real       | A2F8 | EMP     | monthly   | index       | SA  | AWE: Whole Economy Real Terms Index: Seasonally Adjusted Regular Pay
ons_retail_sales | volume     | J5EK | DRSI    | monthly   | index       | SA  | RSI:Volume Seasonally Adjusted:All Retailers inc fuel
ons_retail_sales | value      | J5AH | DRSI    | monthly   | index       | NSA | RSI:Value Not seasonally Adjusted:All Retailers inc fuel
ons_trade        | balance    | IKBJ | MRET    | monthly   | GBP million | SA  | Total Trade (TT): WW: Balance: BOP: CP: SA
ons_trade        | exports    | IKBH | MRET    | monthly   | GBP million | SA  | Total Trade (TT): WW: Exports: BOP: CP: SA
ons_trade        | imports    | IKBI | MRET    | monthly   | GBP million | SA  | Total Trade (TT): WW: Imports: BOP: CP: SA
")

# Where each function's series are on the ONS website.
ONS_TOPICS <- c(
  ons_cpi          = "/economy/inflationandpriceindices",
  ons_gdp          = "/economy/grossdomesticproductgdp",
  ons_monthly_gdp  = "/economy/grossdomesticproductgdp",
  ons_unemployment = "/employmentandlabourmarket/peoplenotinwork/unemployment",
  ons_employment   = "/employmentandlabourmarket/peopleinwork/employmentandemployeetypes",
  ons_wages        = "/employmentandlabourmarket/peopleinwork/earningsandworkinghours",
  ons_retail_sales = "/businessindustryandtrade/retailindustry",
  ons_trade        = "/economy/nationalaccounts/balanceofpayments"
)

# Fetch the series in one row of the table.
ons_named <- function(name, option, from, to, cache) {
  dates <- check_dates(from, to)
  row   <- ONS_SERIES[ONS_SERIES$name == name & ONS_SERIES$option == option, ]
  uris  <- paste0(ONS_TOPICS[[name]], "/timeseries/", tolower(row$code), "/",
                  tolower(strsplit(row$dataset, " ")[[1L]]))
  copies <- ons_copies(row$code, uris, cache)
  if (length(copies) == 0L) {
    cli::cli_abort(c(
      "The ONS no longer has series {.val {row$code}} where {.fn {name}} looks for it.",
      "i" = "{.code ons_get(\"{row$code}\")} looks in every ONS dataset, and may find it.",
      "i" = "Please report it at {.url {ONS_ISSUES}}."
    ), call = NULL)
  }
  chosen   <- choose_copy(copies, row$frequency)
  warn_if_old(chosen$info)
  out <- filter_dates(chosen$data, dates, row$code)
  attr(out, "series") <- chosen$info
  out
}

# The part of a help page that lists the series, written from the table. Used
# only by roxygen2, through the @eval tags below.
series_help <- function(name) {
  rows <- ONS_SERIES[ONS_SERIES$name == name, ]
  said <- vapply(strsplit(rows$option, " "), function(x) paste0("`\"", x, "\"`", collapse = ", "), "")
  c("@section Series used:",
    sprintf("- %s%s, from dataset %s, %s. The ONS calls it \"%s\".",
            ifelse(rows$option == "", "", paste0(said, ": ")), rows$code, sub(" ", " or ", rows$dataset),
            ifelse(rows$adjusted == "SA", "seasonally adjusted", "not seasonally adjusted"),
            rows$title))
}


#' Consumer price inflation: CPI, CPIH and RPI
#'
#' The annual rate of inflation, or the price index behind it, for every month.
#' The CPI is the measure the Bank of England's target is set in. CPIH adds the
#' costs of living in your own home and Council Tax. The RPI is older, and the
#' ONS never revises it.
#'
#' The CPI and CPIH indices start in January 1988 and their rates a year later.
#' The ONS estimated the first years afterwards. The official CPI starts in January
#' 1996 and its rate in January 1997. For CPIH it is January 2005 and January 2006.
#' The RPI index starts in January 1987 and its rate in June 1948.
#'
#' @param measure `"cpi"`, `"cpih"` or `"rpi"`.
#' @param type `"rate"` for the change in prices over twelve months, in per cent,
#'   or `"index"` for the level of prices: 2015 = 100 for the CPI and CPIH,
#'   January 1987 = 100 for the RPI.
#' @param from,to First and last date to keep, as a `Date` or as text such as
#'   `"2020-01-31"`. A period is kept if its first day is between them. The
#'   default, `NULL`, keeps everything.
#' @param cache `TRUE` uses a saved copy that is under a day old, if there is one,
#'   unless new figures were due since. `FALSE` downloads again.
#'
#' @return A data frame with one row for each month and the columns
#'   \describe{
#'     \item{date}{Date. The first day of the month.}
#'     \item{value}{Number. Per cent, or the index.}
#'   }
#'   `attr(x, "series")` is a data frame with the ONS's code, title, dataset,
#'   unit, release date, next release and frequency.
#' @eval series_help("ons_cpi")
#' @source <https://www.ons.gov.uk/economy/inflationandpriceindices>
#' @examples
#' \donttest{
#' op <- options(ons.cache_dir = tempdir())
#' try(ons_cpi(from = "2026-01-01"))
#' options(op)
#' }
#' @family prices, output and trade
#' @export
ons_cpi <- function(measure = c("cpi", "cpih", "rpi"), type = c("rate", "index"),
                    from = NULL, to = NULL, cache = TRUE) {
  measure <- check_choice(measure, c("cpi", "cpih", "rpi"), "measure")
  type    <- check_choice(type, c("rate", "index"), "type")
  ons_named("ons_cpi", paste(measure, type), from, to, cache)
}


#' Gross domestic product, by quarter
#'
#' Growth and the level of UK GDP. The ONS publishes a first estimate, and then
#' the quarterly national accounts, which revise it. This reads both datasets and
#' returns the one released last.
#'
#' Levels start in the first quarter of 1955. For annual GDP from 1948 use
#' `ons_get("ABMI", frequency = "annual")`, or `"YBHA"` for current prices.
#'
#' @param measure `"growth"` on the quarter before, `"yoy"` for growth on the same
#'   quarter a year before, `"level"` for GDP after inflation (the ONS calls it a
#'   chained volume measure), or `"nominal"` for GDP in the prices of the time.
#' @inheritParams ons_cpi
#'
#' @return A data frame with one row for each quarter and the columns
#'   \describe{
#'     \item{date}{Date. The first day of the quarter.}
#'     \item{value}{Number. Per cent for growth, GBP million for levels.}
#'   }
#'   `attr(x, "series")` describes the series, as in [ons_cpi()].
#' @eval series_help("ons_gdp")
#' @source <https://www.ons.gov.uk/economy/grossdomesticproductgdp>
#' @examples
#' \donttest{
#' op <- options(ons.cache_dir = tempdir())
#' try(ons_gdp(from = "2025-01-01"))
#' options(op)
#' }
#' @family prices, output and trade
#' @export
ons_gdp <- function(measure = c("growth", "yoy", "level", "nominal"),
                    from = NULL, to = NULL, cache = TRUE) {
  measure <- check_choice(measure, c("growth", "yoy", "level", "nominal"), "measure")
  ons_named("ons_gdp", measure, from, to, cache)
}


#' Monthly estimate of GDP
#'
#' An index of the output of the whole economy after inflation, from January 1997.
#' It comes out sooner than the quarterly figures and moves around more.
#'
#' For growth, use `ons_get("ECYX")` for one month, or `ons_get("ED3H")` for three
#' months on the three before. The ONS works these out before it rounds. The index is
#' rounded to one decimal place, so growth worked out from it is often 0.1 out.
#'
#' @inheritParams ons_cpi
#'
#' @return A data frame with one row for each month and the columns
#'   \describe{
#'     \item{date}{Date. The first day of the month.}
#'     \item{value}{Number. An index, with 2024 = 100 in December 2026. The ONS
#'       changes the base year from time to time.}
#'   }
#'   `attr(x, "series")` describes the series, as in [ons_cpi()].
#' @eval series_help("ons_monthly_gdp")
#' @source <https://www.ons.gov.uk/economy/grossdomesticproductgdp>
#' @examples
#' \donttest{
#' op <- options(ons.cache_dir = tempdir())
#' try(ons_monthly_gdp(from = "2026-01-01"))
#' options(op)
#' }
#' @family prices, output and trade
#' @export
ons_monthly_gdp <- function(from = NULL, to = NULL, cache = TRUE) {
  ons_named("ons_monthly_gdp", "", from, to, cache)
}


#' Unemployment rate
#'
#' The share of people aged 16 and over in the labour force who are out of work
#' and looking for it, from February 1971.
#'
#' Each figure is an average of three months, and the ONS files it under the
#' middle one: the rate for August to October 2026 is dated 2026-09-01. Growth in
#' pay from [ons_wages()] covers three months too, but is dated by the last one.
#'
#' @inheritParams ons_cpi
#'
#' @return A data frame with one row for each month and the columns
#'   \describe{
#'     \item{date}{Date. The first day of the middle month of the three.}
#'     \item{value}{Number. Per cent.}
#'   }
#'   `attr(x, "series")` describes the series, as in [ons_cpi()].
#' @eval series_help("ons_unemployment")
#' @source <https://www.ons.gov.uk/employmentandlabourmarket/peoplenotinwork/unemployment>
#' @examples
#' \donttest{
#' op <- options(ons.cache_dir = tempdir())
#' try(ons_unemployment(from = "2026-01-01"))
#' options(op)
#' }
#' @family work and pay
#' @export
ons_unemployment <- function(from = NULL, to = NULL, cache = TRUE) {
  ons_named("ons_unemployment", "", from, to, cache)
}


#' Employment rate
#'
#' The share of people aged 16 to 64 who are in work, from February 1971.
#'
#' @param group `"total"`, `"male"` or `"female"`.
#' @inheritParams ons_cpi
#' @inherit ons_unemployment details return
#' @eval series_help("ons_employment")
#' @source <https://www.ons.gov.uk/employmentandlabourmarket/peopleinwork/employmentandemployeetypes>
#' @examples
#' \donttest{
#' op <- options(ons.cache_dir = tempdir())
#' try(ons_employment("female", from = "2026-01-01"))
#' options(op)
#' }
#' @family work and pay
#' @export
ons_employment <- function(group = c("total", "male", "female"),
                           from = NULL, to = NULL, cache = TRUE) {
  group <- check_choice(group, c("total", "male", "female"), "group")
  ons_named("ons_employment", group, from, to, cache)
}


#' Average weekly earnings
#'
#' Average pay before tax for employees in Great Britain, from January 2000 (growth
#' from March 2001).
#'
#' The level and its growth are for total pay, which includes bonuses but not
#' backdated pay. The real index is for regular pay, without bonuses, and takes out
#' inflation as measured by CPIH. So its growth is not the growth of total pay less
#' the CPI. For real total pay, use `ons_get("A2FD")`.
#'
#' On 15 December 2026 the ONS said that a fault in the tax data behind its register
#' of businesses may have made growth in pay about 0.2 percentage points too low
#' during 2026.
#'
#' @param measure `"level"` for total pay in GBP a week, `"growth"` for total pay
#'   over three months compared with the same three a year before, in per cent, or
#'   `"real"` for an index of regular pay after inflation, with 2015 = 100.
#' @inheritParams ons_cpi
#'
#' @return A data frame with one row for each month and the columns
#'   \describe{
#'     \item{date}{Date. The first day of the month. For growth, that is the last
#'       month of the three.}
#'     \item{value}{Number. GBP a week, per cent, or the index.}
#'   }
#'   `attr(x, "series")` describes the series, as in [ons_cpi()].
#' @eval series_help("ons_wages")
#' @source <https://www.ons.gov.uk/employmentandlabourmarket/peopleinwork/earningsandworkinghours>
#' @examples
#' \donttest{
#' op <- options(ons.cache_dir = tempdir())
#' try(ons_wages("real", from = "2026-01-01"))
#' options(op)
#' }
#' @family work and pay
#' @export
ons_wages <- function(measure = c("level", "growth", "real"),
                      from = NULL, to = NULL, cache = TRUE) {
  measure <- check_choice(measure, c("level", "growth", "real"), "measure")
  ons_named("ons_wages", measure, from, to, cache)
}


#' Retail sales
#'
#' What shops in Great Britain sell, fuel included, as an index from January 1996.
#'
#' The volume index is seasonally adjusted and the value index is not, so the
#' value jumps every December. To compare the two, use `ons_get("J5C4")`: the
#' value index, seasonally adjusted.
#'
#' @param type `"volume"` for the quantity bought, or `"value"` for the money
#'   spent.
#' @inheritParams ons_cpi
#'
#' @return A data frame with one row for each month and the columns
#'   \describe{
#'     \item{date}{Date. The first day of the month.}
#'     \item{value}{Number. An index, with 2024 = 100 in December 2026. The ONS
#'       changes the base year from time to time.}
#'   }
#'   `attr(x, "series")` describes the series, as in [ons_cpi()].
#' @eval series_help("ons_retail_sales")
#' @source <https://www.ons.gov.uk/businessindustryandtrade/retailindustry>
#' @examples
#' \donttest{
#' op <- options(ons.cache_dir = tempdir())
#' try(ons_retail_sales(from = "2026-01-01"))
#' options(op)
#' }
#' @family prices, output and trade
#' @export
ons_retail_sales <- function(type = c("volume", "value"),
                             from = NULL, to = NULL, cache = TRUE) {
  type <- check_choice(type, c("volume", "value"), "type")
  ons_named("ons_retail_sales", type, from, to, cache)
}


#' Trade with the rest of the world
#'
#' Exports and imports of goods and services together, for every month from January
#' 1997, in the prices of the time.
#'
#' These figures include gold and other precious metals. The headline balance in the
#' ONS's bulletin leaves them out, because they swing a lot: for that one, use
#' `ons_get("FSID")`.
#'
#' Quarterly figures go back to 1955 and annual ones to 1948: use [ons_get()] with
#' the codes below and `frequency`.
#'
#' @param measure `"balance"` for exports less imports, which is negative when the
#'   UK buys more than it sells, or `"exports"` or `"imports"`.
#' @inheritParams ons_cpi
#'
#' @return A data frame with one row for each month and the columns
#'   \describe{
#'     \item{date}{Date. The first day of the month.}
#'     \item{value}{Number. GBP million.}
#'   }
#'   `attr(x, "series")` describes the series, as in [ons_cpi()].
#' @eval series_help("ons_trade")
#' @source <https://www.ons.gov.uk/economy/nationalaccounts/balanceofpayments>
#' @examples
#' \donttest{
#' op <- options(ons.cache_dir = tempdir())
#' try(ons_trade(from = "2026-01-01"))
#' options(op)
#' }
#' @family prices, output and trade
#' @export
ons_trade <- function(measure = c("balance", "exports", "imports"),
                      from = NULL, to = NULL, cache = TRUE) {
  measure <- check_choice(measure, c("balance", "exports", "imports"), "measure")
  ons_named("ons_trade", measure, from, to, cache)
}
