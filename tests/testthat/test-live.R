# Run once a week by GitHub, never by CRAN: does every download still work?

live <- function() skip_if(Sys.getenv("LIVE_CHECKS") != "true")
withr::local_options(ons.cache_dir = withr::local_tempdir(.local_envir = teardown_env()), .local_envir = teardown_env())
days_old <- function(date) as.numeric(Sys.Date() - max(date))
fetch <- function(row) quiet(ons_named(row$name, row$option, NULL, NULL, TRUE))

test_that("every series in the table is what the table says, complete and up to date", {
  live()
  first <- c(D7G7 = "1989-01-01", D7BT = "1988-01-01", L55O = "1989-01-01", L522 = "1988-01-01", CZBH = "1948-06-01",
             CHAW = "1987-01-01", IHYQ = "1955-04-01", IHYR = "1956-01-01", ABMI = "1955-01-01", YBHA = "1955-01-01",
             ECY2 = "1997-01-01", MGSX = "1971-02-01", LF24 = "1971-02-01", MGSV = "1971-02-01", LF25 = "1971-02-01",
             KAB9 = "2000-01-01", KAC3 = "2001-03-01", A2F8 = "2000-01-01", J5EK = "1996-01-01", J5AH = "1996-01-01",
             IKBJ = "1997-01-01", IKBH = "1997-01-01", IKBI = "1997-01-01")
  for (i in seq_len(nrow(ONS_SERIES))) {
    row  <- ONS_SERIES[i, ]
    x    <- fetch(row)
    info <- attr(x, "series")
    expect_true(startsWith(gsub("\u00a3", "GBP", info$title), row$title), info = paste(row$code, info$title))
    expect_equal(format(min(x$date)), first[[row$code]], info = row$code)
    # One row for each period, without gaps, and nothing that has stopped
    step <- if (row$frequency == "monthly") "month" else "quarter"
    expect_equal(x$date, seq(min(x$date), max(x$date), by = step), info = row$code)
    expect_lt(days_old(x$date), if (step == "month") 150 else 240)
  }
})

test_that("past figures are the published ones", {
  live()
  at <- function(x, date) x$value[x$date == as.Date(date)]
  # The CPI, CPIH and RPI are not revised
  expect_equal(at(quiet(ons_cpi()), "2022-10-01"), 11.1)
  expect_equal(at(quiet(ons_cpi("cpih")), "2022-10-01"), 9.6)
  expect_equal(at(quiet(ons_cpi("rpi")), "2022-10-01"), 14.2)
  expect_equal(at(quiet(ons_cpi("rpi", "index")), "2022-10-01"), 356.2)
  # These are, a little
  expect_equal(at(quiet(ons_unemployment()), "1984-05-01"), 11.9, tolerance = 0.02)
  expect_equal(at(quiet(ons_employment()), "2020-01-01"), 76.3, tolerance = 0.02)
  expect_equal(at(quiet(ons_wages()), "2000-01-01"), 305, tolerance = 0.03)
  expect_equal(at(quiet(ons_gdp()), "2020-04-01"), -19.9, tolerance = 0.05)
  expect_equal(at(quiet(ons_gdp("nominal")), "1955-01-01"), 4645, tolerance = 0.05)
})

test_that("series that should agree do", {
  live()
  # The balance is exports less imports
  expect_equal(quiet(ons_trade())$value, quiet(ons_trade("exports"))$value - quiet(ons_trade("imports"))$value, tolerance = 1e-3)
  # The growth rates are those of the level
  level <- quiet(ons_gdp("level"))$value
  change <- function(x, k) 100 * (x[-seq_len(k)] / x[seq_len(length(x) - k)] - 1)
  expect_lt(max(abs(quiet(ons_gdp())$value - change(level, 1))), 0.06)
  expect_lt(max(abs(quiet(ons_gdp("yoy"))$value - change(level, 4))), 0.06)
  expect_lt(max(abs(quiet(ons_cpi("rpi", from = "1988-01-01"))$value - change(quiet(ons_cpi("rpi", "index"))$value, 12))), 0.06)
  # Growth in monthly GDP over a year is close to that of quarterly GDP
  m <- quiet(ons_monthly_gdp(from = "2023-01-01", to = "2024-12-31"))$value
  q <- quiet(ons_gdp("level", from = "2023-01-01", to = "2024-12-31"))$value
  expect_lt(abs(sum(m[13:24]) / sum(m[1:12]) - sum(q[5:8]) / sum(q[1:4])), 0.005)
  # The volume and value of retail sales have the same base year
  base <- function(type) { x <- quiet(ons_retail_sales(type)); names(which.min(abs(tapply(x$value, format(x$date, "%Y"), mean) - 100))) }
  expect_equal(base("volume"), base("value"))
})

test_that("ons_get() finds the monthly trade balance, and ons_search() finds the code", {
  live()
  x <- quiet(ons_get("IKBJ"))
  expect_equal(attr(x, "series")$frequency, "monthly")
  expect_equal(x$value, quiet(ons_trade())$value)
  expect_equal(quiet(ons_get("ABMI", frequency = "annual"))$value[1], 468350, tolerance = 0.05)
  expect_true("QNA" %in% quiet(ons_search("IKBJ", 50))$dataset_id)
})
