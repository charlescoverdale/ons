# Files laid out like the ONS's, and a stand-in for its website, so most tests
# run without the network.

# Text of an ONS time series file. `rows` is a named vector: names are periods.
ons_csv <- function(cdid, rows, dataset = "MM23", released = "16-12-2026",
                    title = "A title, with a comma", preunit = "", unit = "%") {
  paste0(paste(c(
    sprintf('"Title","%s"', title), sprintf('"CDID","%s"', cdid),
    sprintf('"Source dataset ID","%s"', dataset), sprintf('"PreUnit","%s"', preunit),
    sprintf('"Unit","%s"', unit), sprintf('"Release date","%s"', released),
    '"Next release","20 January 2027"', '"Important notes",',
    sprintf('"%s","%s"', names(rows), rows)
  ), collapse = "\n"), "\n")
}

# One item of the search service's reply
hit <- function(cdid, dataset, released = "2026-12-22T00:00:00.000Z", title = "A title") {
  list(type = "timeseries", cdid = cdid, dataset_id = dataset, title = title,
       release_date = released,
       uri = paste0("/topic/timeseries/", tolower(cdid), "/", tolower(dataset)))
}

# Stand in for the websites until the calling test ends. `site` is a named
# list. Names are "code/dataset" for a series, "search" for the search service,
# "2026-10" for a house price file. Values are the text of a file, a list of
# hit()s, an HTTP status, or an error to throw. Anything else is a 404. Returns
# a function that lists what was asked for so far.
local_site <- function(site = list(), env = parent.frame()) {
  dir <- tempfile("ons_cache_")
  op <- options(ons.cache_dir = dir, ons.cache_ttl = NULL)
  asked <- character(0)
  answer <- function(req) {
    name <- if (grepl("/v1/search", req$url)) {
      "search"
    } else if (grepl("Average-prices", req$url)) {
      sub(".*Average-prices-(.*)\\.csv$", "\\1", req$url)
    } else {
      sub(".*/timeseries/", "", req$url)
    }
    asked <<- c(asked, name)
    what <- site[[name]]
    if (is.null(what)) what <- 404L
    if (is.function(what)) what <- what(req)
    if (inherits(what, "error")) stop(what)
    if (is.numeric(what)) return(httr2::response(what, url = req$url, body = charToRaw("<html>")))
    if (is.list(what)) return(httr2::response_json(url = req$url, body = list(items = what)))
    body <- charToRaw(enc2utf8(what))
    httr2::response(200L, url = req$url, headers = "Content-Type: application/octet-stream",
                    body = if (length(body)) body else raw())
  }
  httr2::local_mocked_responses(answer, env = env)
  tidy <- function() {
    options(op)
    unlink(dir, recursive = TRUE)
  }
  do.call(on.exit, list(as.call(list(tidy)), add = TRUE), envir = env)
  function() asked
}

quiet <- function(x) suppressMessages(x)

# Tests of the real websites: not on CRAN, not without a connection, and not
# when a site turns the test away. A page that has moved still fails.
skip_unless_live <- function() {
  skip_on_cran()
  skip_if_offline("www.ons.gov.uk")
}
live <- function(x) {
  tryCatch(quiet(x), ons_failed = function(e) skip(conditionMessage(e)))
}
