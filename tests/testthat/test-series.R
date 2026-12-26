test_that("a file is read with its dates, frequencies and description", {
  raw <- ons_csv("ABCD", c("2024" = "10", "2025" = "11", "2025 Q3" = "2.5", "2025 Q4" = "-3",
                           "2025 DEC" = "1.5", "2026 JAN" = "", "2026 FEB" = "1.7"),
                 dataset = "mret", preunit = "\u00a3", unit = "m")
  x <- read_ons_csv(raw, "ABCD")
  expect_equal(x$data$date, as.Date(c("2024-01-01", "2025-01-01", "2025-07-01", "2025-10-01",
                                      "2025-12-01", "2026-02-01")))
  expect_equal(x$data$value, c(10, 11, 2.5, -3, 1.5, 1.7))
  expect_equal(x$data$frequency, rep(c("annual", "quarterly", "monthly"), each = 2))
  expect_equal(x$info$title, "A title, with a comma")
  expect_equal(x$info$dataset, "MRET")
  expect_equal(x$info$unit, "\u00a3 m")
  expect_equal(x$info$release_date, as.Date("2026-12-16"))
})

test_that("awkward files are read", {
  # A line break inside a unit, a byte order mark, Windows line ends, no release date
  raw <- ons_csv("LF25", c("2025" = "72.3", "2026 SEP" = "72.4"), unit = "%\n", released = "")
  for (text in c(raw, paste0("\ufeff", raw), gsub("\n", "\r\n", raw))) {
    x <- read_ons_csv(text, "LF25")
    expect_equal(x$data$value, c(72.3, 72.4))
    expect_equal(x$info$unit, "%")
    expect_true(is.na(x$info$release_date))
  }
  # A year in the header is not a period
  raw <- ons_csv("ABCD", c("2025" = "1"), title = "2015")
  expect_equal(nrow(read_ons_csv(raw, "ABCD")$data), 1L)
})

test_that("a value that cannot be read is reported", {
  raw <- ons_csv("ABCD", c("2024" = "1,234", "2025" = "5"))
  expect_warning(x <- read_ons_csv(raw, "ABCD"), "1,234")
  expect_equal(x$data$value, 5)
})

test_that("a file for another series is an error", {
  expect_error(read_ons_csv(ons_csv("WXYZ", c("2025" = "1")), "ABCD"), "WXYZ")
})

test_that("months are read whatever the language of the session", {
  old <- Sys.getlocale("LC_TIME")
  on.exit(Sys.setlocale("LC_TIME", old))
  suppressWarnings(Sys.setlocale("LC_TIME", "fr_FR.UTF-8"))
  period <- paste(2026, c("JAN", "FEB", "MAR", "APR", "MAY", "JUN", "JUL", "AUG", "SEP",
                          "OCT", "NOV", "DEC"))
  expect_equal(ons_frequency(period), rep("monthly", 12))
  expect_equal(ons_period_start(period), seq(as.Date("2026-01-01"), by = "month", length.out = 12))
})

test_that("periods end on the right day", {
  expect_equal(
    ons_period_end(as.Date(c("2024-02-01", "2026-10-01", "2026-01-01", "2026-12-01")),
                   c("monthly", "quarterly", "annual", "monthly")),
    as.Date(c("2024-02-29", "2026-12-31", "2026-12-31", "2026-12-31"))
  )
})

copy <- function(rows, dataset, released) {
  read_ons_csv(ons_csv("ABCD", rows, dataset = dataset, released = released), "ABCD")
}
monthly   <- c("2025" = "120", "2026 Q3" = "30", "2026 OCT" = "9", "2026 NOV" = "10")
quarterly <- c("2025" = "121", "2026 Q2" = "28", "2026 Q3" = "31")

test_that("the highest frequency wins, then the latest release", {
  a <- copy(quarterly, "QNA", "22-12-2026")
  b <- copy(monthly, "MRET", "11-12-2026")
  x <- choose_copy(list(a, b))
  expect_equal(x$info$dataset, "MRET")
  expect_equal(x$info$frequency, "monthly")
  expect_equal(x$data$value, c(9, 10))

  # Quarterly on request comes from the later release
  x <- choose_copy(list(b, a), "quarterly")
  expect_equal(x$info$dataset, "QNA")
  expect_equal(x$data$value, c(28, 31))
  expect_equal(choose_copy(list(b, a), "annual")$data$value, 121)

  # A copy without a release date comes last
  c <- copy(quarterly, "PN2", "")
  expect_equal(choose_copy(list(c, a))$info$dataset, "QNA")
})

test_that("a frequency that has stopped is not used, and is mentioned", {
  old <- copy(c("2025" = "1", "2018 Q1" = "5", "2018 Q2" = "6", "2024" = "2"), "UKEA", "22-12-2026")
  expect_message(x <- choose_copy(list(old)), "quarterly values stop in 2018")
  expect_equal(x$info$frequency, "annual")
  expect_equal(x$data$value, c(2, 1))
  expect_equal(choose_copy(list(old), "quarterly")$data$value, c(5, 6))
  # Annual figures that come out a year late do not hide monthly ones
  late <- copy(c("2026" = "1", "2025 DEC" = "5"), "LMS", "22-12-2026")
  expect_equal(choose_copy(list(late))$info$frequency, "monthly")
})

test_that("a frequency the series does not have is an error", {
  a <- copy(quarterly, "QNA", "22-12-2026")
  expect_error(choose_copy(list(a), "monthly"), "no monthly values, only quarterly or annual")
  expect_error(choose_copy(list(copy(c("2025" = ""), "QNA", ""))), "no values")
})

test_that("dates must be written YYYY-MM-DD", {
  # as.Date("01/02/2024") is a date in the year 1
  for (bad in list("01/02/2024", "31/12/2024", "2024/02/01", "2024-01", "2024", "2024-02-30",
                   "", NA, 2024, c("2024-01-01", "2025-01-01"), character(0), TRUE)) {
    expect_error(check_dates(bad, NULL), "`from` must be one date")
    expect_error(check_dates(NULL, bad), "`to` must be one date")
  }
  expect_equal(check_dates("2024-01-31", as.Date("2024-02-01")),
               list(from = as.Date("2024-01-31"), to = as.Date("2024-02-01")))
  late <- as.POSIXct("2024-07-01 00:30", tz = "Europe/London")   # 30 June in UTC
  expect_equal(check_dates(late, NULL)$from, as.Date("2024-07-01"))
  expect_error(check_dates("2024-02-01", "2024-01-01"), "later than")
  expect_equal(check_dates(NULL, NULL), list(from = NULL, to = NULL))
})

test_that("dates outside the series give a warning, not silence", {
  d <- data.frame(date = as.Date(c("2024-01-01", "2024-02-01")), value = 1:2)
  expect_warning(x <- filter_dates(d, check_dates("2030-01-01", NULL), "ABCD"),
                 "runs from 2024-01-01 to 2024-02-01")
  expect_equal(nrow(x), 0L)
  expect_equal(filter_dates(d, check_dates("2024-02-01", "2024-02-01"), "ABCD")$value, 2)
})
