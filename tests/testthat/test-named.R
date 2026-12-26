# Each named function against the series it should return. `title`, `dataset`
# and `from` are what the ONS file says. `value` is a published figure for
# `period`, and `within` allows for later revisions; the inflation rates and
# the RPI are not revised.
named <- list(
  list(function(...) ons_cpi(...),                  "D7G7",  "MM23", "CPI ANNUAL RATE 00: ALL ITEMS", "1989-01-01", "2022-10-01", 11.1, 0),
  list(function(...) ons_cpi("cpi", "index", ...),  "D7BT",  "MM23", "CPI INDEX 00: ALL ITEMS",       "1988-01-01", NA, NA, NA),
  list(function(...) ons_cpi("cpih", ...),          "L55O",  "MM23", "CPIH ANNUAL RATE 00: ALL ITEMS", "1989-01-01", "2022-10-01", 9.6, 0),
  list(function(...) ons_cpi("cpih", "index", ...), "L522",  "MM23", "CPIH INDEX 00: ALL ITEMS",      "1988-01-01", NA, NA, NA),
  list(function(...) ons_cpi("rpi", ...),           "CZBH",  "MM23", "RPI All Items: Percentage change over 12 months", "1948-06-01", "2022-10-01", 14.2, 0),
  list(function(...) ons_cpi("rpi", "index", ...),  "CHAW",  "MM23", "RPI All Items Index: Jan 1987=100", "1987-01-01", "2022-10-01", 356.2, 0),
  list(function(...) ons_employment(...),           "LF24",  "LMS",  "^Employment rate \\(aged 16 to 64, seasonally adjusted\\)", "1971-02-01", "2020-01-01", 76.3, 0.8),
  list(function(...) ons_employment("male", ...),   "MGSV",  "LMS",  "^Male employment rate \\(aged 16 to 64, seasonally adjusted\\)", "1971-02-01", NA, NA, NA),
  list(function(...) ons_employment("female", ...), "LF25",  "LMS",  "^Female employment rate \\(aged 16 to 64, seasonally adjusted\\)", "1971-02-01", NA, NA, NA),
  list(function(...) ons_unemployment(...),         "MGSX",  "LMS",  "^Unemployment rate \\(aged 16 and over, seasonally adjusted\\)", "1971-02-01", "1984-05-01", 11.9, 0.2),
  list(function(...) ons_inactivity(...),           "LF2M",  "LMS",  "Economically Inactive: UK: All: Aged 16-64: Thousands: SA", "1971-02-01", "2026-09-01", 9135, 400),
  list(function(...) ons_wages(...),                "KAB9",  "LMS",  "Whole Economy Level .*Seasonally Adjusted Total Pay", "2000-01-01", "2000-01-01", 305, 10),
  list(function(...) ons_wages("growth", ...),      "KAC3",  "LMS",  "Year on Year Three Month Average Growth .*Total Pay", "2001-03-01", NA, NA, NA),
  list(function(...) ons_wages("real", ...),        "A2F8",  "EMP",  "Real Terms Index: Seasonally Adjusted Regular Pay", "2000-01-01", NA, NA, NA),
  list(function(...) ons_gdp(...),                  "IHYQ",  "QNA",  "Quarter on Quarter growth: CVM SA", "1955-04-01", "2020-04-01", -19.9, 1),
  list(function(...) ons_gdp("yoy", ...),           "IHYR",  "QNA",  "q-on-q4 growth rate CVM SA", "1956-01-01", NA, NA, NA),
  list(function(...) ons_gdp("level", ...),         "ABMI",  "QNA",  "chained volume measures: Seasonally adjusted", "1955-01-01", NA, NA, NA),
  list(function(...) ons_gdp("nominal", ...),       "YBHA",  "QNA",  "market prices: Current price: Seasonally adjusted", "1955-01-01", "1955-01-01", 4645, 200),
  list(function(...) ons_monthly_gdp(...),          "ECY2",  "MGDP", "Gross Value Added - Monthly .*CVM SA", "1997-01-01", NA, NA, NA),
  list(function(...) ons_trade(...),                "IKBJ",  "MRET", "Total Trade \\(TT\\): WW: Balance", "1997-01-01", NA, NA, NA),
  list(function(...) ons_trade("exports", ...),     "IKBH",  "MRET", "Total Trade \\(TT\\): WW: Exports", "1997-01-01", NA, NA, NA),
  list(function(...) ons_trade("imports", ...),     "IKBI",  "MRET", "Total Trade \\(TT\\): WW: Imports", "1997-01-01", NA, NA, NA),
  list(function(...) ons_population(...),           "UKPOP", "POP",  "United Kingdom population mid-year estimate", "1971-01-01", "2011-01-01", 63285100, 50000),
  list(function(...) ons_productivity(...),         "LZVB",  "PRDY", "Whole Economy: Output per hour worked SA", "1997-01-01", NA, NA, NA),
  list(function(...) ons_productivity("per_worker", ...), "A4YM", "PRDY", "Output per Worker: Whole Economy SA", "1997-01-01", NA, NA, NA),
  list(function(...) ons_public_finances(...),      "DZLS",  "PUSF", "Public sector net borrowing, excluding public sector banks", "1997-04-01", "2020-04-01", 48982, 5000),
  list(function(...) ons_retail_sales(...),         "J5EK",  "DRSI", "Volume Seasonally Adjusted:All Retailers inc fuel", "1996-01-01", NA, NA, NA),
  list(function(...) ons_retail_sales("value", ...), "J5AH", "DRSI", "Value Not seasonally Adjusted:All Retailers inc fuel", "1996-01-01", NA, NA, NA)
)

test_that("each function asks for its own series and gives its dates", {
  for (n in named) {
    period <- if (n[[3]] %in% c("QNA", "PRDY")) {
      c("2025 Q4", "2026 Q1", "2026 Q2")
    } else if (n[[3]] == "POP") {
      c("2024", "2025", "2026")
    } else {
      c("2026 AUG", "2026 SEP", "2026 OCT")
    }
    rows <- c("2023" = "99", stats::setNames(c("1", "2.5", "-3"), period))
    if (n[[3]] == "POP") rows <- rows[-1]
    file <- paste0(tolower(n[[2]]), "/", tolower(n[[3]]))
    asked <- local_site(stats::setNames(list(ons_csv(n[[2]], rows, dataset = n[[3]])), file))
    x <- quiet(n[[1]]())
    expect_true(file %in% asked(), info = n[[2]])
    expect_named(x, c("date", "value"))
    expect_equal(x$value, c(1, 2.5, -3), info = n[[2]])
    expect_equal(attr(x, "series")$cdid, n[[2]])
    first <- x$date[2]
    expect_equal(quiet(n[[1]](from = first))$value, c(2.5, -3), info = n[[2]])
    expect_equal(quiet(n[[1]](to = first))$value, c(1, 2.5), info = n[[2]])
    expect_error(quiet(n[[1]](from = "01/02/2024")), "must be one date")
  }
})

test_that("measures are checked", {
  expect_error(ons_gdp("invalid"))
  expect_error(ons_cpi("ppi"))
  expect_error(ons_wages("hourly"))
  expect_error(ons_retail_sales("price"))
})

test_that("GDP comes from the dataset released last", {
  first <- ons_csv("ABMI", c("2026 Q2" = "744453", "2026 Q3" = "749999"), dataset = "PN2",
                   released = "12-11-2026")
  later <- ons_csv("ABMI", c("2026 Q2" = "744419", "2026 Q3" = "749041"), dataset = "QNA",
                   released = "22-12-2026")
  local_site(list("abmi/pn2" = first, "abmi/qna" = later))
  expect_equal(quiet(ons_gdp("level"))$value, c(744419, 749041))

  # 0.1.5 went back to the first estimate, without a word, if this failed
  local_site(list("abmi/pn2" = first, "abmi/qna" = 500L))
  expect_error(quiet(ons_gdp("level")), "HTTP status 500")
  # Before the quarterly national accounts of a new series exist
  local_site(list("abmi/pn2" = first))
  expect_equal(quiet(ons_gdp("level"))$value, c(744453, 749999))
})

test_that("the ONS files are what each function says they are", {
  skip_unless_live()
  op <- options(ons.cache_dir = tempfile("ons_live_"))
  on.exit(options(op))
  for (n in named) {
    x <- live(n[[1]]())
    info <- attr(x, "series")
    expect_match(info$title, n[[4]], info = n[[2]])
    expect_equal(min(x$date), as.Date(n[[5]]), info = n[[2]])
    expect_false(anyNA(x$value), info = n[[2]])
    # One row for each period, without gaps
    step <- c(monthly = "month", quarterly = "quarter", annual = "year")[[info$frequency]]
    expect_equal(x$date, seq(min(x$date), max(x$date), by = step), info = n[[2]])
    # Nothing that has stopped being updated
    expect_gt(as.numeric(max(x$date)), as.numeric(Sys.Date()) - 600)
    if (!is.na(n[[6]])) {
      expect_lte(abs(x$value[x$date == as.Date(n[[6]])] - n[[7]]), n[[8]] + 1e-9)
    }
  }
})

test_that("related series agree with each other", {
  skip_unless_live()
  op <- options(ons.cache_dir = tempfile("ons_live_"))
  on.exit(options(op))
  # The balance is exports less imports
  b <- live(ons_trade("balance"))
  x <- live(ons_trade("exports"))
  m <- live(ons_trade("imports"))
  expect_lte(max(abs(b$value - (x$value - m$value))), 2)

  # The growth rates are those of the level
  level <- live(ons_gdp("level"))
  growth <- live(ons_gdp("growth"))
  yoy <- live(ons_gdp("yoy"))
  n <- nrow(level)
  expect_lte(max(abs(growth$value - 100 * (level$value[-1] / level$value[-n] - 1))), 0.06)
  expect_lte(max(abs(yoy$value - 100 * (level$value[-(1:4)] / level$value[1:(n - 4)] - 1))), 0.06)

  # Quarters add up to the year
  annual <- live(ons_get("ABMI", frequency = "annual", dataset = attr(level, "series")$dataset))
  sums <- tapply(level$value, format(level$date, "%Y"), function(v) if (length(v) == 4L) sum(v) else NA)
  sums <- sums[!is.na(sums)]
  expect_lte(max(abs(sums - annual$value[match(names(sums), format(annual$date, "%Y"))])), 5)

  # The inflation rate is that of the index, which has one decimal place
  index <- live(ons_cpi("rpi", "index"))
  rate <- live(ons_cpi("rpi", "rate", from = "1988-01-01"))
  k <- nrow(index)
  expect_lte(max(abs(rate$value - 100 * (index$value[-(1:12)] / index$value[1:(k - 12)] - 1))), 0.06)
})

test_that("ons_get() finds the monthly trade balance", {
  skip_unless_live()
  op <- options(ons.cache_dir = tempfile("ons_live_"))
  on.exit(options(op))
  x <- live(ons_get("IKBJ"))
  expect_equal(attr(x, "series")$frequency, "monthly")
  expect_equal(x$value, live(ons_trade())$value)
  expect_true("IKBJ" %in% live(ons_search("IKBJ", 50))$cdid)
})
