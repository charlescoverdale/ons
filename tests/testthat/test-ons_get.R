ikbj_q <- ons_csv("IKBJ", c("2025" = "-39447", "2026 Q2" = "-9000", "2026 Q3" = "-13849"),
                  dataset = "QNA", released = "22-12-2026")
ikbj_m <- ons_csv("IKBJ", c("2025" = "-39447", "2026 Q3" = "-10503", "2026 SEP" = "-5134",
                            "2026 OCT" = "-5427"), dataset = "MRET", released = "11-12-2026")
trade_site <- list(
  search = list(hit("IKBJ", "QNA"), hit("IKBJ", "MRET", "2026-12-11T00:00:00.000Z"),
                hit("IKBJ", "DIOP", "2021-06-10T23:00:00.000Z")),
  "ikbj/qna" = ikbj_q, "ikbj/mret" = ikbj_m
)

test_that("a code in several datasets comes back at its highest frequency", {
  # 0.1.5 took the dataset released last, so the trade balance was quarterly
  # or monthly depending on the day
  asked <- local_site(trade_site)
  expect_message(x <- ons_get("IKBJ"), "monthly values from dataset MRET, released 2026-12-11")
  expect_equal(x, data.frame(date = as.Date(c("2026-09-01", "2026-10-01")), cdid = "IKBJ",
                             value = c(-5134, -5427)), ignore_attr = "series")
  expect_equal(attr(x, "series")$dataset, "MRET")
  expect_equal(attr(x, "series")$frequency, "monthly")
  # The dataset that ended in 2021 is not downloaded
  expect_equal(asked(), c("search", "ikbj/qna", "ikbj/mret"))
})

test_that("frequency and dataset can be chosen", {
  local_site(trade_site)
  x <- quiet(ons_get("ikbj", frequency = "quarterly"))
  expect_equal(x$value, c(-9000, -13849))
  expect_equal(attr(x, "series")$dataset, "QNA")
  expect_no_message(x <- ons_get("IKBJ", dataset = "mret", frequency = "annual"),
                    message = "values from dataset")
  expect_equal(attr(x, "series")$dataset, "MRET")
  expect_error(quiet(ons_get("IKBJ", dataset = "PNBP")), "not in dataset \"PNBP\"")
  expect_error(quiet(ons_get("IKBJ", dataset = "qna", frequency = "monthly")), "no monthly values")
  expect_error(ons_get("IKBJ", frequency = "weekly"))
  expect_error(ons_get("IKBJ", dataset = c("QNA", "MRET")), "one ONS dataset")
})

test_that("a failed download is an error, not another copy", {
  site <- trade_site
  site[["ikbj/mret"]] <- 503L
  local_site(site)
  expect_error(quiet(ons_get("IKBJ")), "HTTP status 503")
  # A copy that the ONS has removed is passed over
  site[["ikbj/mret"]] <- NULL
  local_site(site)
  expect_equal(quiet(ons_get("IKBJ"))$value, c(-9000, -13849))
})

test_that("several codes are put together, once each", {
  local_site(list(
    search = function(req) list(hit(sub(".*cdids=([A-Z0-9]+).*", "\\1", req$url), "MM23")),
    "d7g7/mm23" = ons_csv("D7G7", c("2026 OCT" = "3.5", "2026 NOV" = "3.6")),
    "ihyq/mm23" = ons_csv("IHYQ", c("2026 Q2" = "0.5", "2026 Q3" = "0.6"))
  ))
  x <- quiet(ons_get(c("IHYQ", "d7g7 ", "ihyq"), from = "2026-07-01", to = "2026-10-31"))
  expect_equal(x$cdid, c("IHYQ", "D7G7"))
  expect_equal(x$value, c(0.6, 3.5))
  expect_equal(attr(x, "series")$cdid, c("IHYQ", "D7G7"))
  # One without rows does not lose the other
  expect_warning(x <- quiet(ons_get(c("IHYQ", "D7G7"), from = "2026-11-01")), "IHYQ has no values")
  expect_equal(x$cdid, "D7G7")
})

test_that("codes are checked before anything is asked for", {
  asked <- local_site()
  expect_error(ons_get(123), "character vector")
  expect_error(ons_get(character(0)), "character vector")
  expect_error(ons_get(NA_character_), "Not a code: NA")
  expect_error(ons_get(c("ABMI", "a b", "")), "a b")
  expect_error(ons_get("ABMI&limit=1"), "Not a code")
  expect_error(ons_get(sprintf("A%03d", 1:51)), "Maximum 50")
  expect_error(ons_get("ABMI", from = "01/02/2024"), "must be one date")
  expect_length(asked(), 0L)
})

test_that("an unknown code and a failed search are told apart", {
  local_site(list(search = list()))
  expect_error(quiet(ons_get("ZZZZ")), "no series with the code")
  # The search also returns near matches
  local_site(list(search = list(hit("ZZZA", "MM23"))))
  expect_error(quiet(ons_get("ZZZZ")), "no series with the code")
  local_site(list(search = 500L))
  expect_error(quiet(ons_get("ZZZZ")), "HTTP status 500")
  local_site(list(search = "<html>"))
  expect_error(quiet(ons_get("ZZZZ")), "could not be read")
})

test_that("ons_search() returns a table", {
  local_site(list(search = list(hit("IHYQ", "QNA", title = "Growth"),
                                hit("IHYQ", "PN2", "2026-06-29T23:00:00.000Z"),
                                list(cdid = "ABCD"))))
  x <- ons_search("GDP growth")
  expect_named(x, c("cdid", "dataset_id", "title", "release_date"))
  expect_equal(x$cdid, c("IHYQ", "IHYQ", "ABCD"))
  # 23:00 in UTC is midnight in a British summer
  expect_equal(x$release_date, c("2026-12-22", "2026-06-30", NA))
})

test_that("ons_search() checks its arguments and copes with no results", {
  local_site(list(search = list()))
  expect_message(x <- ons_search("zzzz"), "No results")
  expect_equal(dim(x), c(0L, 4L))
  for (bad in list("", "  ", NA_character_, 5, c("a", "b"))) {
    expect_error(ons_search(bad), "non-empty string")
  }
  for (bad in list(0, -1, NA, "ten", c(1, 2))) expect_error(ons_search("GDP", bad), "limit")
})

test_that("the search text is sent as it was written", {
  sent <- NULL
  local_site(list(search = function(req) {
    sent <<- req$url
    list(hit("IHYQ", "QNA"))
  }))
  ons_search("Food & drink: 5% {x} \u00a3", limit = 100)
  expect_equal(httr2::url_parse(sent)$query$q, "Food & drink: 5% {x} \u00a3")
  expect_equal(httr2::url_parse(sent)$query$limit, "50")
})
