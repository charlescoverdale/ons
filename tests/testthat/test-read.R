# Reading the ONS's files.

test_that("a file is read with its dates, frequencies and description", {
  text <- ons_csv("ABCD", c("2024" = "10", "2025" = "11", "2025 Q3" = "2.5", "2025 Q4" = "-3",
                            "2025 DEC" = "1.5", "2026 JAN" = "", "2026 FEB" = "1.7"),
                  dataset = "mret", preunit = "\u00a3", unit = "m")
  x <- read_ons_csv(text, "ABCD")
  expect_equal(x$data, data.frame(
    date = as.Date(c("2024-01-01", "2025-01-01", "2025-07-01", "2025-10-01", "2025-12-01", "2026-02-01")),
    value = c(10, 11, 2.5, -3, 1.5, 1.7), frequency = rep(c("annual", "quarterly", "monthly"), each = 2)
  ))
  expect_equal(x$info[-1], data.frame(title = "A title, with a comma", dataset = "MRET", unit = "\u00a3 m",
                                      release_date = as.Date("2026-12-16"), next_release = "20 January 2027"))
})

test_that("untidy files are read", {
  # A line break in the unit, no release date, a byte order mark, Windows line ends
  text <- ons_csv("LF25", c("2025" = "72.3", "2026 SEP" = "72.4"), unit = "%\n", released = "")
  for (t in c(text, paste0("\ufeff", text), gsub("\n", "\r\n", text))) {
    expect_true(is_ons_csv(t))
    x <- read_ons_csv(t, "LF25")
    expect_equal(x$data$value, c(72.3, 72.4))
    expect_equal(x$info$unit, "%")
    expect_true(is.na(x$info$release_date))
  }
  # A year in the title is not a period
  expect_equal(nrow(read_ons_csv(ons_csv("ABCD", c("2025" = "1"), title = "2015"), "ABCD")$data), 1L)
})

test_that("a file that is wrong, cut short or laid out differently is an error", {
  text <- ons_csv("ABCD", c("2025" = "1", "2026" = "22"))
  expect_error(read_ons_csv(text, "WXYZ"), "sent series \"ABCD\" when asked for \"WXYZ\"")
  expect_false(is_ons_csv(substr(text, 1, nchar(text) - 3)))
  expect_error(read_ons_csv(sub("\"Release date\"", "\"Published\"", text), "ABCD"), "no line \"Release date\"")
  expect_warning(x <- read_ons_csv(sub("22", "1,234", text), "ABCD"), "1,234")
  expect_equal(x$data$value, 1)
  expect_error(choose_copy(list(read_ons_csv(ons_csv("ABCD", c("2025" = "")), "ABCD"))), "no figures in it")
})

test_that("months are read in any language, and periods end on the right day", {
  withr::local_locale(LC_TIME = "C")
  suppressWarnings(Sys.setlocale("LC_TIME", "fr_FR.UTF-8"))
  period <- paste(2026, c("JAN", "FEB", "MAR", "APR", "MAY", "JUN", "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"))
  expect_equal(period_frequency(period), rep("monthly", 12))
  expect_equal(period_start(period), seq(as.Date("2026-01-01"), by = "month", length.out = 12))
  expect_equal(period_end(as.Date(c("2024-02-01", "2026-10-01", "2026-01-01")), c("monthly", "quarterly", "annual")),
               as.Date(c("2024-02-29", "2026-12-31", "2026-12-31")))
})
