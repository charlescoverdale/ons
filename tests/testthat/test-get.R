# ons_get() and ons_search().

test_that("a code in several datasets comes back monthly, whichever came out last", {
  # On 28 December 2026 the quarterly national accounts were newer than the monthly
  # trade figures. 0.1.5 took the newest, so these four came back quarterly.
  for (code in c("boki", "ikbh", "ikbj", "lqct")) {
    asked <- local_site(real_files(code))
    expect_message(x <- ons_get(code), "monthly figures from dataset MRET, released 2026-12-11. Also in")
    info <- attr(x, "series")
    expect_equal(c(info$dataset, info$frequency), c("MRET", "monthly"))
    expect_equal(range(x$date), as.Date(c("1997-01-01", "2026-10-01")))
    # DIOP ended in 2021, and PN2 is older than MRET
    expect_false(any(c("/diop", "/pn2") %in% sub(".*/", "/", asked())))
    file <- strsplit(real_files(code)[[paste0(code, "/mret")]], "\n")[[1]]
    expect_equal(tail(x$value, 1), as.numeric(gsub("\"", "", sub(".*,", "", tail(file, 1)))))
  }
})

test_that("a quarterly code comes back quarterly, though the newest dataset is annual", {
  # As between the Blue Book of 30 October 2026, which is annual, and the next
  # quarterly figures
  site <- real_files("abmi")
  site[["abmi/ukea"]] <- NULL
  site[["search"]] <- gsub("2026-12-22", "2026-09-30", gsub("2026-11-12", "2026-08-13", site[["search"]]))
  site[["abmi/pn2"]]  <- sub("12-11-2026", "13-08-2026", site[["abmi/pn2"]])
  site[["abmi/qna"]]  <- sub("22-12-2026", "30-09-2026", site[["abmi/qna"]])
  local_site(site)
  x <- quiet(ons_get("ABMI"))
  expect_equal(attr(x, "series")$dataset, "QNA")
  expect_equal(tail(x$value, 1), 749041)
  x <- quiet(ons_get("ABMI", frequency = "annual"))
  expect_equal(attr(x, "series")$dataset, "BB")
  expect_equal(x$value[1], 468350)
})

test_that("datasets of the same day with different figures give a warning", {
  # Three datasets had GDP in current prices on 22 December 2026. EDP, the first in
  # the alphabet, still had the figures of November
  for (frequency in list(NULL, "quarterly")) {
    local_site(real_files("bktl"))
    expect_warning(x <- quiet(ons_get("BKTL", frequency = frequency)), "BKTL: EDP came out on the same day as QNA with different figures")
    expect_equal(tail(x$value, 1), 792734)
  }
  expect_warning(x <- quiet(ons_get("BKTL", frequency = "annual")), "EDP")
  expect_equal(x$value, c(11383, 909894, 3048107))
  expect_equal(expect_no_warning(quiet(ons_get("BKTL", dataset = "EDP")))$value, c(4574, 780518, 793225))

  # Monthly figures settle it, but copies of the same day are still compared
  site <- function(emp) list(search = search_reply("ABCD", c("LMS", "EMP", "MRET"), c("2026-12-15", "2026-12-15", "2026-12-11")),
                             "abcd/lms" = ons_csv("ABCD", c("2026 OCT" = "5"), "LMS", "15-12-2026"),
                             "abcd/emp" = ons_csv("ABCD", c("2026 SEP" = "4", "2026 OCT" = emp), "EMP", "15-12-2026"))
  asked <- local_site(site("5"))
  expect_equal(expect_no_warning(quiet(ons_get("ABCD")))$value, c(4, 5))
  expect_setequal(asked(), c("search", "abcd/emp", "abcd/lms"))
  local_site(site("6"))
  expect_warning(quiet(ons_get("ABCD")), "LMS came out on the same day as EMP")
})

test_that("frequency and dataset can be chosen, and a wrong choice is an error", {
  local_site(real_files("ikbj"))
  x <- quiet(ons_get("ikbj", frequency = "quarterly"))
  # Three datasets came out on the same day, with the same figures
  expect_equal(attr(x, "series")$dataset, "QNA")
  expect_equal(tail(x$value, 1), -13849)
  x <- quiet(ons_get("IKBJ", dataset = "qna"))
  expect_equal(attr(x, "series")[c("dataset", "frequency")], data.frame(dataset = "QNA", frequency = "quarterly"))
  expect_error(quiet(ons_get("IKBJ", dataset = "MM23")), "does not have \"IKBJ\"")
  expect_error(quiet(ons_get("IKBJ", dataset = "qna", frequency = "monthly")), "no monthly figures, only quarterly or annual")
})

test_that("a series that the ONS has stopped gives a warning", {
  # The RPIJ, last released on 15 May 2017
  local_site(list(search = search_reply("KVR8", "MM23", "2017-05-14T23:00:00.000Z"),
                  "kvr8/mm23" = ons_csv("KVR8", c("2016 DEC" = "244.0", "2017 JAN" = "242.5"), released = "15-05-2017")))
  expect_warning(x <- quiet(ons_get("KVR8")), "last updated series \"KVR8\" on 2017-05-15")
  expect_equal(x$value, c(244.0, 242.5))
  expect_no_warning(quiet(ons_get("KVR8", dataset = "MM23")))
})

test_that("a frequency that has stopped is not used, and is mentioned", {
  rows <- c("2025" = "2", "2026" = "1", "2018 Q1" = "5", "2018 Q2" = "6")
  local_site(list(search = search_reply("ABCD", "UKEA"), "abcd/ukea" = ons_csv("ABCD", rows, "UKEA")))
  expect_message(x <- ons_get("ABCD"), "quarterly figures stop in 2018, so these are annual")
  expect_equal(x$value, c(2, 1))
  expect_equal(quiet(ons_get("ABCD", frequency = "quarterly"))$value, c(5, 6))
  # Annual figures that come out late do not hide monthly ones
  local_site(list(search = search_reply("ABCD", "LMS"), "abcd/lms" = ons_csv("ABCD", c("2026" = "1", "2025 DEC" = "5"))))
  expect_equal(quiet(ons_get("ABCD"))$value, 5)
})

test_that("a copy that cannot be fetched is an error, and one that has gone is passed over", {
  site <- real_files("ikbj")
  site[["ikbj/mret"]] <- 502L
  local_site(site)
  expect_error(quiet(ons_get("IKBJ")), "HTTP 502")
  site[["ikbj/mret"]] <- NULL
  local_site(site)
  expect_equal(tail(quiet(ons_get("IKBJ"))$value, 1), -13849)
  local_site(site["search"])
  expect_error(quiet(ons_get("IKBJ")), "no file for it")
})

test_that("several codes are put together, once each", {
  local_site(list(
    search = function(req) search_reply(sub(".*cdids=([A-Z0-9]+).*", "\\1", req$url), "MM23"),
    "d7g7/mm23" = ons_csv("D7G7", c("2026 OCT" = "3.6", "2026 NOV" = "3.5")),
    "ihyq/mm23" = ons_csv("IHYQ", c("2026 Q2" = "0.5", "2026 Q3" = "0.6"))
  ))
  x <- quiet(ons_get(c("IHYQ", "d7g7 ", "ihyq"), from = "2026-07-01", to = "2026-10-31"))
  expect_equal(x, data.frame(date = as.Date(c("2026-07-01", "2026-10-01")), cdid = c("IHYQ", "D7G7"), value = c(0.6, 3.6)),
               ignore_attr = "series")
  expect_equal(attr(x, "series")$cdid, c("IHYQ", "D7G7"))
  # One without rows does not lose the other, and none has the same columns
  expect_warning(x <- quiet(ons_get(c("IHYQ", "D7G7"), from = "2026-11-01")), "IHYQ has no figures for those dates")
  expect_equal(x$cdid, "D7G7")
  none <- suppressWarnings(quiet(ons_get("D7G7", from = "2050-01-01")))
  expect_equal(vapply(none, class, ""), vapply(x, class, ""))
})

test_that("zeros before the figures start are pointed out", {
  # The ONS has zeros for GDP a head (IHXW) from 1946 to 1954
  rows <- c(stats::setNames(rep("0", 8), paste(rep(1953:1954, each = 4), c("Q1", "Q2", "Q3", "Q4"))), "1955 Q1" = "2936")
  local_site(list(search = search_reply("IHXW", "QNA"), "ihxw/qna" = ons_csv("IHXW", rows, "QNA", released = "")))
  expect_message(x <- ons_get("IHXW"), "starts with 8 zeros, up to 1954-10-01")
  expect_equal(nrow(x), 9L)
  expect_no_message(ons_get("IHXW", from = "1955-01-01"))
})

test_that("an unknown code and a search that failed are told apart", {
  local_site(list(search = '{"count":0,"items":[]}'))
  expect_error(quiet(ons_get("ZZZZ")), "no series with the code \"ZZZZ\"")
  local_site(list(search = search_reply("ZZZA", "MM23")))   # a near match
  expect_error(quiet(ons_get("ZZZZ")), "no series with the code \"ZZZZ\"")
  for (bad in list(500L, "<html>", "", '{"message":"moved"}', simpleError("Could not resolve host"))) {
    local_site(list(search = bad))
    expect_error(quiet(ons_get("ZZZZ")), "Could not get a list of series from the ONS")
  }
})

test_that("ons_search() returns a table, and says if there are more", {
  sent <- NULL
  local_site(list(search = function(req) {
    sent <<- httr2::url_parse(req$url)$query
    search_reply("IHYQ", c("QNA", "PN2"), c("2026-12-22T00:00:00.000Z", "2026-06-29T23:00:00.000Z"), count = 2817)
  }))
  expect_message(x <- ons_search("Food & drink: 5% {x} \u00a3", limit = 2), "first 2 of 2817")
  expect_equal(sent[c("q", "limit")], list(q = "Food & drink: 5% {x} \u00a3", limit = "2"))
  # 23:00 in UTC is midnight in a British summer
  expect_equal(x, data.frame(cdid = "IHYQ", dataset_id = c("QNA", "PN2"), title = "A title",
                             release_date = c("2026-12-22", "2026-06-30")))
  local_site(list(search = '{"count":0,"items":null}'))
  expect_message(none <- ons_search("zzzz"), "no time series")
  expect_equal(vapply(none, class, ""), vapply(x, class, ""))
})
