# A stand-in for the ONS website, so that the tests need no network.

quiet <- function(x) suppressMessages(x)

# The text of an ONS file. `rows` is a named vector: the names are periods.
ons_csv <- function(cdid, rows, dataset = "MM23", released = "16-12-2026", title = "A title, with a comma",
                    preunit = "", unit = "%") {
  paste0(paste(c(
    sprintf('"Title","%s"', title), sprintf('"CDID","%s"', cdid), sprintf('"Source dataset ID","%s"', dataset),
    sprintf('"PreUnit","%s"', preunit), sprintf('"Unit","%s"', unit), sprintf('"Release date","%s"', released),
    '"Next release","20 January 2027"', '"Important notes",', sprintf('"%s","%s"', names(rows), rows)
  ), collapse = "\n"), "\n")
}

# The reply of the search service, for codes with the same title. `released` is
# one time for each dataset.
search_reply <- function(cdid, dataset, released = "2026-12-22T00:00:00.000Z", count = length(dataset)) {
  items <- data.frame(cdid = cdid, dataset_id = dataset, title = "A title", release_date = released,
                      uri = paste0("/topic/timeseries/", tolower(cdid), "/", tolower(dataset)))
  jsonlite::toJSON(list(count = jsonlite::unbox(count), items = items))
}

# Real files, cut down to a few lines each, for codes that are in several datasets.
# From https://www.ons.gov.uk on 28 December 2026, under the Open Government
# Licence v3.0. Returns a list as local_site() takes it, for one code.
real_files <- function(code) {
  x <- readLines(test_path("awkward-codes.txt"), encoding = "UTF-8")
  start <- grep("^### ", x)
  name  <- sub("^### ", "", x[start])
  text  <- Map(function(i, j) paste0(paste(x[i:j], collapse = "\n"), "\n"),
               start + 1L, c(start[-1L] - 1L, length(x)))
  names(text) <- replace(name, name == code, "search")
  text[startsWith(name, code)]
}

# Until the calling test ends, answer every request from `site`, a named list. The
# names are "code/dataset" for a file and "search" for the search service. The
# values are the text to send, an HTTP status, an error, a response, or a function
# of the request that returns one of these. Anything else is a 404. Returns a function
# that lists what has been asked for.
local_site <- function(site = list(), env = parent.frame()) {
  dir <- withr::local_tempdir(.local_envir = env)
  withr::local_options(ons.cache_dir = dir, ons.cache_ttl = NULL, .local_envir = env)
  # Or what a test sees would depend on the time of day it runs
  testthat::local_mocked_bindings(search_due = function(...) FALSE, .package = "ons", .env = env)
  asked <- character()
  httr2::local_mocked_responses(env = env, mock = function(req) {
    name  <- if (grepl("/v1/search", req$url)) "search" else sub(".*/timeseries/", "", req$url)
    asked <<- c(asked, name)
    what <- if (is.null(site[[name]])) 404L else site[[name]]
    if (is.function(what)) what <- what(req)
    if (inherits(what, "error")) stop(what)
    if (inherits(what, "httr2_response")) return(what)
    if (is.numeric(what)) return(httr2::response(what, url = req$url, body = charToRaw("<html>")))
    httr2::response(200L, url = req$url, body = charToRaw(enc2utf8(what)))
  })
  function() asked
}
