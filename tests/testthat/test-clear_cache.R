test_that("clear_cache() runs without error on empty cache", {
  op <- options(ons.cache_dir = tempfile("ons_cache_"))
  on.exit(options(op), add = TRUE)
  expect_no_error(clear_cache())
})
