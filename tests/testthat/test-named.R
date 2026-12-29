# The functions for one subject. Figures are the ONS's, on 28 December 2026.

calls <- list(
  ons_cpi = function(o, ...) ons_cpi(o[1], o[2], ...), ons_gdp = function(o, ...) ons_gdp(o, ...),
  ons_monthly_gdp = function(o, ...) ons_monthly_gdp(...), ons_unemployment = function(o, ...) ons_unemployment(...),
  ons_employment = function(o, ...) ons_employment(o, ...), ons_wages = function(o, ...) ons_wages(o, ...),
  ons_retail_sales = function(o, ...) ons_retail_sales(o, ...), ons_trade = function(o, ...) ons_trade(o, ...)
)
periods <- list(monthly = c("2026 AUG", "2026 SEP", "2026 OCT"), quarterly = c("2026 Q1", "2026 Q2", "2026 Q3"))

test_that("each function returns its own series, at its own frequency, between two dates", {
  expect_setequal(ONS_SERIES$name, names(calls))
  for (i in seq_len(nrow(ONS_SERIES))) {
    row  <- ONS_SERIES[i, ]
    call <- function(...) quiet(calls[[row$name]](strsplit(row$option, " ")[[1]], ...))
    rows <- c("2025" = "99", stats::setNames(c("1", "2.5", "-3"), periods[[row$frequency]]))
    site <- list(ons_csv(row$code, rows, released = format(Sys.Date(), "%d-%m-%Y")))
    names(site) <- tolower(paste0(row$code, "/", sub(" .*", "", row$dataset)))
    local_site(site)
    x <- call()
    expect_equal(x$value, c(1, 2.5, -3), info = row$code)
    expect_s3_class(x$date, "Date")
    expect_equal(attr(x, "series")$cdid, row$code)
    expect_equal(call(from = x$date[2], to = x$date[2])$value, 2.5, info = row$code)
    expect_error(call(from = "01/02/2024"), "`from` must be one date")
  }
})

test_that("GDP comes from the dataset released last", {
  # The first estimate of November had 749,999 for the third quarter
  site <- real_files("abmi")
  local_site(site)
  x <- quiet(ons_gdp("level"))
  expect_equal(tail(x$value, 2), c(744419, 749041))
  expect_equal(attr(x, "series")$dataset, "QNA")
  # 0.1.5 used the first estimate, without a word, if the later one failed
  site[["abmi/qna"]] <- 500L
  local_site(site)
  expect_error(quiet(ons_gdp("level")), "HTTP 500")
  # It is right to use it if the other is not there
  site[["abmi/qna"]] <- NULL
  local_site(site)
  expect_equal(tail(quiet(ons_gdp("level"))$value, 1), 749999)
})

test_that("a series that has moved, stopped or changed frequency is not passed over", {
  local_site()
  expect_error(quiet(ons_wages("real")), "no longer has series \"A2F8\".*ons_get\\(\"A2F8\"\\)")
  local_site(list("mgsx/lms" = ons_csv("MGSX", c("2021 MAR" = "4.9"), released = "11-06-2021")))
  expect_warning(x <- quiet(ons_unemployment()), "last updated series \"MGSX\" on 2021-06-11")
  expect_equal(x$value, 4.9)
  local_site(list("mgsx/lms" = ons_csv("MGSX", c("2025" = "4.9"))))
  expect_error(quiet(ons_unemployment()), "no monthly figures, only annual")
})
