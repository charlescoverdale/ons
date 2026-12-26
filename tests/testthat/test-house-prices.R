hpi <- paste0(
  "Date,Region_Name,Area_Code,Average_Price,Monthly_Change,Annual_Change,Average_Price_SA\n",
  "2026-09-01,United Kingdom,K02000001,273367,-0.4,1.4,272000\n",
  "2026-10-01,United Kingdom,K02000001,272566,-0.3,1.1,271000\n",
  "2025-10-01,United Kingdom,K02000001,269600,,,268000\n",
  "2026-10-01,England,E92000001,290000,0.1,0.9,289000\n"
)

test_that("the UK rows are returned in order", {
  site <- stats::setNames(list(hpi), format(Sys.Date(), "%Y-%m"))
  asked <- local_site(site)
  x <- quiet(ons_house_prices())
  expect_equal(x$date, as.Date(c("2025-10-01", "2026-09-01", "2026-10-01")))
  expect_equal(x$average_price_gbp, c(269600, 273367, 272566))
  expect_equal(x$annual_change_pct, c(NA, 1.4, 1.1))
  # The search for the newest file is remembered with the file
  n <- length(asked())
  expect_equal(quiet(ons_house_prices(from = "2026-10-01"))$average_price_gbp, 272566)
  expect_length(asked(), n)
  expect_error(ons_house_prices(from = "01/02/2024"), "must be one date")
})

test_that("dates without a day are read", {
  short <- gsub("(2[0-9]{3}-[0-9]{2})-01", "\\1", hpi)
  local_site(stats::setNames(list(short), format(Sys.Date(), "%Y-%m")))
  expect_equal(max(quiet(ons_house_prices())$date), as.Date("2026-10-01"))
})

test_that("the newest file is found on every day of the year", {
  # One month back from 31 January is "31 November" for seq(), so 0.1.5 missed
  # the November file
  published <- format(seq(as.Date("2026-06-01"), as.Date("2028-12-01"), by = "month"), "%Y-%m")
  days <- seq(as.Date("2027-01-01"), as.Date("2028-02-29"), by = "day")
  days <- days[format(days, "%d") %in% c("01", "15", "28", "29", "30", "31")]
  now <- NULL
  local_site(stats::setNames(
    lapply(published, function(m) {
      force(m)
      # Each file appears two months after the month it covers
      function(req) {
        first <- as.Date(format(now, "%Y-%m-01"))
        if (m <= format(seq(first, by = "-1 month", length.out = 3)[3], "%Y-%m")) "x" else 404L
      }
    }), published))
  for (d in as.list(days)) {
    now <- d
    want <- format(seq(as.Date(format(d, "%Y-%m-01")), by = "-1 month", length.out = 3)[3], "%Y-%m")
    expect_match(find_hpi_url_by_probe("https://example.org/Average-prices-", today = d), want,
                 info = format(d))
  }
})

test_that("a failure is not taken for a missing file", {
  this <- format(Sys.Date(), "%Y-%m")
  local_site(stats::setNames(list(503L), this))
  expect_error(quiet(ons_house_prices()), "HM Land Registry could not answer")
  local_site(stats::setNames(list(simpleError("Could not resolve host")), this))
  expect_error(quiet(ons_house_prices()), "Could not connect")
  local_site()
  expect_error(quiet(ons_house_prices()), "Could not find a recent HPI file")
  local_site(stats::setNames(list("a,b\n1,2\n"), this))
  expect_error(quiet(ons_house_prices()), "instead of data")
  local_site(stats::setNames(list(gsub("United Kingdom", "UK", hpi)), this))
  expect_error(quiet(ons_house_prices()), "no rows for the United Kingdom")
})

test_that("the live file runs from 1968 without gaps", {
  skip_unless_live()
  skip_if_offline("publicdata.landregistry.gov.uk")
  op <- options(ons.cache_dir = tempfile("ons_live_"))
  on.exit(options(op))
  x <- live(ons_house_prices())
  expect_equal(min(x$date), as.Date("1968-04-01"))
  expect_equal(x$date, seq(min(x$date), max(x$date), by = "month"))
  expect_gt(as.numeric(max(x$date)), as.numeric(Sys.Date()) - 130)
  n <- nrow(x)
  change <- 100 * (x$average_price_gbp[-(1:12)] / x$average_price_gbp[1:(n - 12)] - 1)
  expect_lte(max(abs(change - x$annual_change_pct[-(1:12)])), 0.11)
})
