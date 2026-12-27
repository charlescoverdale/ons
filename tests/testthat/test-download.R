cpi <- ons_csv("D7G7", c("2026 OCT" = "3.5", "2026 NOV" = "3.6"))

test_that("each kind of failure is named for what it is", {
  fail <- function(what) {
    local_site(list("d7g7/mm23" = what))
    tryCatch(quiet(ons_cpi()), error = function(e) e)
  }
  e <- fail(simpleError("Could not resolve host: www.ons.gov.uk"))
  expect_s3_class(e, "ons_failed")
  expect_match(conditionMessage(e), "Could not connect to www.ons.gov.uk")
  expect_match(conditionMessage(e), "Could not resolve host")

  expect_match(conditionMessage(fail(500L)), "HTTP status 500")
  expect_match(conditionMessage(fail(429L)), "too many")
  expect_match(conditionMessage(fail("")), "an empty reply")
  expect_match(conditionMessage(fail("<!DOCTYPE html><title>Sorry</title>")), "a web page")
  expect_match(conditionMessage(fail("{}")), "something else")

  # Only a 404 means that the series is gone
  expect_match(conditionMessage(fail(404L)), "no longer has series")
})

test_that("nothing is stored when a download fails", {
  local_site(list("d7g7/mm23" = "<!DOCTYPE html>"))
  expect_error(quiet(ons_cpi()))
  expect_length(list.files(ons_cache_dir()), 0L)
})

test_that("a stored copy is used until it is too old", {
  asked <- local_site(list("d7g7/mm23" = cpi))
  first <- quiet(ons_cpi())
  expect_equal(quiet(ons_cpi()), first)
  expect_length(asked(), 1L)

  quiet(ons_cpi(cache = FALSE))
  expect_length(asked(), 2L)

  file <- list.files(ons_cache_dir(), full.names = TRUE)
  expect_length(file, 1L)
  Sys.setFileTime(file, Sys.time() - 25 * 3600)
  quiet(ons_cpi())
  expect_length(asked(), 3L)
})

test_that("a stored file that is damaged or for another address is replaced", {
  asked <- local_site(list("d7g7/mm23" = cpi))
  quiet(ons_cpi())
  file <- list.files(ons_cache_dir(), full.names = TRUE)
  writeLines("not an R file", file)
  expect_equal(quiet(ons_cpi())$value, c(3.5, 3.6))
  saveRDS(list(key = "https://example.org", value = "x"), file)
  expect_equal(quiet(ons_cpi())$value, c(3.5, 3.6))
  saveRDS(cpi, file)   # as versions up to 0.1.5 stored it
  expect_equal(quiet(ons_cpi())$value, c(3.5, 3.6))
  expect_length(asked(), 4L)
  expect_length(list.files(ons_cache_dir()), 1L)
})

test_that("a cache folder that cannot be written gives a warning and the data", {
  local_site(list("d7g7/mm23" = cpi))
  file <- tempfile()
  writeLines("a file, not a folder", file)
  op <- options(ons.cache_dir = file.path(file, "cache"))
  on.exit(options(op), add = TRUE)
  expect_warning(x <- quiet(ons_cpi()), "cache folder")
  expect_equal(x$value, c(3.5, 3.6))
})

test_that("options and cache are checked", {
  local_site(list("d7g7/mm23" = cpi))
  op <- options(ons.cache_ttl = -1)
  on.exit(options(op), add = TRUE)
  expect_error(ons_cache_ttl(), "non-negative")
  expect_error(quiet(ons_cpi(cache = NA)), "TRUE")
  options(ons.timeout = "soon")
  on.exit(options(ons.timeout = NULL), add = TRUE)
  expect_error(ons_request("https://example.org"), "ons.timeout")
})

test_that("requests give up on a connection that stalls", {
  req <- ons_request("https://www.ons.gov.uk/generator?format=csv")
  expect_equal(req$options$connecttimeout, 20L)
  expect_equal(req$options$low_speed_limit, 1L)
  expect_equal(req$options$low_speed_time, 60L)
  expect_null(req$options$timeout_ms)
  expect_match(req$options$useragent, "ons R package")
  op <- options(ons.timeout = 90)
  on.exit(options(op), add = TRUE)
  expect_equal(ons_request("https://www.ons.gov.uk")$options$timeout_ms, 90000)
})

test_that("a wait of an hour is reported, not slept through", {
  worth <- ons_request("https://www.ons.gov.uk/x")$policies$retry_is_transient
  busy <- function(...) httr2::response(503L, headers = list(...))
  expect_true(worth(busy()))
  expect_true(worth(busy(`Retry-After` = "5")))
  expect_false(worth(busy(`Retry-After` = "3600")))
})
