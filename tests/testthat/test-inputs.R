# Mistakes in what the user types stop at once, before anything is downloaded.

test_that("choices and other arguments are checked", {
  asked <- local_site()
  for (bad in list("ppi", NULL, NA, 1, c("cpi", "rpi"), list("cpi"), mean, "")) {
    expect_error(ons_cpi(bad), "`measure` must be one of \"cpi\", \"cpih\", or \"rpi\"")
  }
  expect_error(ons_cpi(type = "level"), "`type` must be one of")
  expect_error(ons_gdp("GDP"), "`measure` must be one of")
  expect_error(ons_wages("hourly"), "`measure` must be one of")
  expect_error(ons_trade("goods"), "`measure` must be one of")
  expect_error(ons_employment("all"), "`group` must be one of")
  expect_error(ons_retail_sales("price"), "`type` must be one of")
  expect_error(ons_cpi(cache = "yes"), "`cache` must be `TRUE` or `FALSE`")

  for (bad in list(123, character(), NULL, NA)) expect_error(ons_get(bad), "`cdid` must be one or more ONS codes")
  for (bad in list(NA_character_, "", "ABM", "ABMI12", c("ABMI", "a b"), "ABMI&limit=1")) expect_error(ons_get(bad), "Not a code")
  expect_error(ons_get(sprintf("A%03d", 1:51)), "50 codes at most, and has 51")
  expect_error(ons_get("ABMI", frequency = "weekly"), "`frequency` must be one of")
  for (bad in list(c("QNA", "MRET"), 3, NA, "")) expect_error(ons_get("ABMI", dataset = bad), "`dataset` must be one ONS dataset")

  for (bad in list("", "  ", NA_character_, NULL, 5, c("a", "b"))) expect_error(ons_search(bad), "`query` must be text")
  for (bad in list(0, 1001, NA, NULL, "ten", c(1, 2))) expect_error(ons_search("GDP", bad), "`limit` must be a number from 1 to 1000")
  for (bad in list("a", NA, -1, c(1, 2))) expect_error(clear_cache(bad), "`max_age_days` must be a number of days")
  expect_length(asked(), 0L)

  withr::local_options(ons.cache_ttl = -1)
  expect_error(ons_cache_ttl(), "ons.cache_ttl")
})

test_that("dates must be written year, month, day", {
  # as.Date("01/02/2024") is a day in the year 1
  for (bad in list("01/02/2024", "2024/02/01", "2024-01", "2024", "2024-02-30", "", NA, 2024,
                   c("2024-01-01", "2025-01-01"), character(), TRUE)) {
    expect_error(check_dates(bad, NULL), "`from` must be one date")
    expect_error(check_dates(NULL, bad), "`to` must be one date")
  }
  expect_equal(check_dates("2024-01-31", as.Date("2024-02-01")), list(from = as.Date("2024-01-31"), to = as.Date("2024-02-01")))
  late <- as.POSIXct("2024-07-01 00:30", tz = "Europe/London")   # 30 June in UTC
  expect_equal(check_dates(late, NULL)$from, as.Date("2024-07-01"))
  expect_error(check_dates("2024-02-01", "2024-01-01"), "must not be after")
})
