# The website being down or different, and the saved copies.

cpi <- ons_csv("D7G7", c("2026 OCT" = "3.6", "2026 NOV" = "3.5"), released = format(Sys.Date(), "%d-%m-%Y"))
fail <- function(what) {
  local_site(list("d7g7/mm23" = what))
  tryCatch(quiet(ons_cpi()), error = function(e) paste(conditionMessage(e), collapse = " "))
}

test_that("each kind of failure is named for what it is, and nothing is saved", {
  down <- fail(simpleError("Could not resolve host: www.ons.gov.uk"))
  expect_match(down, "could not be reached (Could not resolve host", fixed = TRUE)
  expect_match(down, "internet connection")
  expect_match(down, "Could not get D7G7 \\(MM23\\) from the ONS: .*/economy/inflationandpriceindices/timeseries/d7g7/mm23")
  # Only a 404 means that the series has gone
  expect_no_match(down, "no longer|discontinued|moved")
  expect_match(fail(404L), "no longer has series")

  expect_match(fail(502L), "HTTP 502")
  expect_match(fail(429L), "too many requests \\(HTTP 429\\).*Wait a few minutes")
  expect_match(fail(function(req) httr2::response(429L, headers = list(`Retry-After` = "3600"))), "asks you to wait 60 minutes")
  expect_match(fail(""), "an empty reply")
  expect_match(fail("<!DOCTYPE html><title>Sorry</title>"), "a web page in place of the data")
  expect_match(fail("{}"), "something else in place of the data")
  local_site(list("d7g7/mm23" = "<html>"))
  expect_error(quiet(ons_cpi()))
  expect_length(list.files(ons_cache_dir()), 0L)
})

test_that("a saved copy is used for a day, and after that only with a warning", {
  site  <- list("d7g7/mm23" = cpi)
  asked <- local_site(list("d7g7/mm23" = function(req) site[["d7g7/mm23"]]))
  first <- quiet(ons_cpi())
  expect_equal(expect_no_message(ons_cpi()), first)
  expect_length(asked(), 1L)
  quiet(ons_cpi(cache = FALSE))
  expect_length(asked(), 2L)

  file <- list.files(ons_cache_dir(), full.names = TRUE)
  expect_length(file, 1L)
  Sys.setFileTime(file, as.POSIXct("2026-12-01 12:00:00"))
  site[["d7g7/mm23"]] <- simpleError("Connection refused")
  expect_warning(old <- quiet(ons_cpi()), "saved on 2026-12-01.*Connection refused")
  expect_equal(old, first)
  expect_error(quiet(ons_cpi(cache = FALSE)), "copy saved on 2026-12-01: use it with `cache = TRUE`")
  site[["d7g7/mm23"]] <- cpi
  expect_equal(expect_no_warning(quiet(ons_cpi())), first)
})

test_that("a saved copy is not used once new figures are due", {
  today <- function(plus = 0) sub("^0", "", format(as.Date(format(Sys.time(), tz = "Europe/London")) + plus, "%d %B %Y"))
  due   <- function(text) sub("20 January 2027", text, cpi, fixed = TRUE)
  # Due today: asked again, until the file says that the next release is later
  site  <- list("d7g7/mm23" = due(today()))
  asked <- local_site(list("d7g7/mm23" = function(req) site[["d7g7/mm23"]]))
  quiet(ons_cpi())
  site[["d7g7/mm23"]] <- sub('"3.5"', '"3.4"', due(today(30)), fixed = TRUE)
  expect_equal(quiet(ons_cpi())$value, c(3.6, 3.4))
  quiet(ons_cpi())
  expect_length(asked(), 2L)

  at <- function(x) as.POSIXct(x, tz = "Europe/London")
  text <- due("1 March 2027")
  expect_true(release_due(text, at("2027-02-28 22:00"), at("2027-03-01 08:00")))
  expect_false(release_due(text, at("2027-02-27 22:00"), at("2027-02-28 08:00")))
  # Series that have ended keep an old date, and must not be fetched each time
  expect_false(release_due(text, at("2027-05-01 09:00"), at("2027-05-01 10:00")))
  for (odd in c("", "to be announced", "Discontinued")) {
    expect_false(release_due(due(odd), at("2027-02-28 22:00"), at("2027-03-01 08:00")))
  }
})

test_that("a saved file that is damaged or for another address is replaced", {
  local_site(list("d7g7/mm23" = cpi))
  quiet(ons_cpi())
  file <- list.files(ons_cache_dir(), full.names = TRUE)
  writeLines("not an R file", file)
  expect_equal(quiet(ons_cpi())$value, c(3.6, 3.5))
  for (held in list(list(key = "https://example.org", value = "x"), "text, as versions up to 0.1.5 saved it")) {
    saveRDS(held, file)
    expect_equal(quiet(ons_cpi())$value, c(3.6, 3.5))
  }
  expect_length(list.files(ons_cache_dir()), 1L)
})

test_that("a folder that cannot be written gives the data and a warning", {
  local_site(list("d7g7/mm23" = cpi))
  file <- withr::local_tempfile(lines = "a file, not a folder")
  withr::local_options(ons.cache_dir = file.path(file, "cache"))
  expect_warning(x <- quiet(ons_cpi()), "Could not save a copy")
  expect_equal(x$value, c(3.6, 3.5))
})

test_that("a busy site is asked again, but a wait of an hour is reported", {
  busy <- function(status, ...) httr2::response(status, headers = list(...))
  for (status in c(429L, 502L, 503L, 504L)) expect_true(worth_a_wait(busy(status)))
  expect_true(worth_a_wait(busy(429L, `Retry-After` = "5")))
  expect_false(worth_a_wait(busy(429L, `Retry-After` = "3600")))
  expect_false(worth_a_wait(busy(404L)))
})

test_that("clear_cache() deletes only files that ons saved, in a folder of your own", {
  dir <- withr::local_tempdir()
  withr::local_options(ons.cache_dir = dir)
  own <- c("thesis.docx", "ons_gdp_2024.rds", "results/model.csv")
  dir.create(file.path(dir, "results"))
  for (f in c(own, "ons_0095000128_127.rds", "ons_0095000129_127.rds")) writeLines("x", file.path(dir, f))
  Sys.setFileTime(file.path(dir, "ons_0095000129_127.rds"), Sys.time() - 10 * 86400)
  expect_message(clear_cache(max_age_days = 7), "Deleted 1 saved file from")
  expect_length(list.files(dir, recursive = TRUE), 4L)
  quiet(clear_cache())
  expect_setequal(list.files(dir, recursive = TRUE), own)

  # The package's own folder is emptied, files of old versions included
  withr::local_options(ons.cache_dir = NULL)
  withr::local_envvar(R_USER_CACHE_DIR = withr::local_tempdir())
  dir.create(ons_cache_dir(), recursive = TRUE)
  writeLines("x", file.path(ons_cache_dir(), "from_an_old_version.rds"))
  quiet(clear_cache())
  expect_length(list.files(ons_cache_dir()), 0L)
})

test_that("a saved search reply is not used past the next release", {
  at <- function(x) as.POSIXct(x, tz = "Europe/London")
  due <- function(saved, now) search_due("", at(saved), at(now))
  expect_true(due("2027-02-11 15:00", "2027-02-12 07:01"))
  expect_true(due("2027-02-12 07:01", "2027-02-12 07:02"))
  expect_true(due("2027-02-12 09:00", "2027-02-12 15:00"))
  expect_true(due("2027-02-11 09:00", "2027-02-12 06:00"))
  expect_false(due("2027-02-12 10:01", "2027-02-12 23:00"))
  expect_false(due("2027-02-11 10:01", "2027-02-12 06:59"))
  # In summer London is an hour ahead of UTC
  expect_true(search_due("", as.POSIXct("2027-07-01 05:30", tz = "UTC"), as.POSIXct("2027-07-01 06:00", tz = "UTC")))
})

test_that("on the day of a release the newest dataset is read, also with a frequency", {
  real <- search_due
  day  <- function(back) format(Sys.time() - back * 86400, "%d-%m-%Y", tz = "Europe/London")
  time <- function(back) format(Sys.time() - back * 86400, "%Y-%m-%dT12:00:00.000Z", tz = "UTC")
  this <- as.POSIXlt(Sys.time() - 60 * 86400)
  q    <- function(back) { d <- seq(as.Date(this), by = "-3 months", length.out = back + 1)[back + 1]; paste(format(d, "%Y"), quarters(d)) }
  old  <- stats::setNames(c("1", "2"), c(q(2), q(1)))
  site <- list(search = search_reply("ABMI", c("QNA", "PN2"), c(time(50), time(90))),
               "abmi/qna" = ons_csv("ABMI", old, "QNA", day(50)), "abmi/pn2" = ons_csv("ABMI", old[1], "PN2", day(90)))
  local_site(site)
  expect_equal(quiet(ons_get("ABMI", frequency = "quarterly"))$value, c(1, 2))
  # The next day PN2 is out. The search reply is a day old, but under 24 hours
  saved <- list.files(getOption("ons.cache_dir"), full.names = TRUE)
  Sys.setFileTime(saved, Sys.time() - 23.9 * 3600)
  dir <- getOption("ons.cache_dir")
  site$search <- search_reply("ABMI", c("QNA", "PN2"), c(time(50), time(0)))
  site[["abmi/pn2"]] <- ons_csv("ABMI", c(old, stats::setNames("3", q(0))), "PN2", day(0))
  local_site(site)
  withr::local_options(ons.cache_dir = dir)
  local_mocked_bindings(search_due = real)
  unlink(grep("pn2", saved, value = TRUE, ignore.case = TRUE))
  expect_equal(quiet(ons_get("ABMI", frequency = "quarterly"))$value, c(1, 2, 3))
})
