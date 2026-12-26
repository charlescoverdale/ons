# ONS time series: which copy of a series to use, and how to read it.

ONS_FREQUENCIES <- c("monthly", "quarterly", "annual")

# ---- Read one CSV ----

#' Is this the ONS's CSV layout?
#' @noRd
is_ons_csv <- function(text) {
  is.character(text) && length(text) == 1L && !is.na(text) &&
    grepl("^\ufeff?\\s*\"?Title\"?,", text) && grepl("\"?CDID\"?,", text)
}

#' Read an ONS time series CSV
#'
#' The file has a header of label and value pairs, then one row per period.
#' Annual, quarterly and monthly values follow each other in one column.
#' @param raw Character. The text of the file.
#' @param cdid The code asked for. A file for another series is an error.
#' @return A list: `info`, a one-row data frame on the series, and `data`, a
#'   data frame of `date`, `value` and `frequency`, without missing values.
#' @noRd
read_ons_csv <- function(raw, cdid) {
  # read.csv() copes with the line breaks inside quotes that some headers have
  cells <- utils::read.csv(
    text = sub("^\ufeff", "", raw), header = FALSE, col.names = c("label", "value"),
    colClasses = "character", fill = TRUE, strip.white = TRUE, encoding = "UTF-8",
    blank.lines.skip = TRUE, comment.char = "", na.strings = character()
  )
  frequency <- ons_frequency(cells$label)
  head_rows <- cells[seq_len(match(TRUE, !is.na(frequency), nrow(cells) + 1L) - 1L), ]
  field <- function(label) {
    v <- head_rows$value[head_rows$label == label]
    if (length(v)) trimws(v[1L]) else ""
  }

  if (!identical(toupper(field("CDID")), cdid)) {
    cli::cli_abort(
      "The ONS sent series {.val {field('CDID')}} when asked for {.val {cdid}}. Try again later.",
      class = "ons_failed", call = NULL
    )
  }

  value <- suppressWarnings(as.numeric(cells$value))
  keep  <- !is.na(frequency) & !is.na(value)
  # A number written some other way must not disappear
  odd <- unique(cells$value[!is.na(frequency) & is.na(value) &
                              grepl("[0-9]", cells$value)])
  if (length(odd)) {
    cli::cli_warn("Values of {.val {cdid}} that could not be read are left out: {.val {odd}}.")
  }
  data <- data.frame(
    date      = ons_period_start(cells$label[keep]),
    value     = value[keep],
    frequency = frequency[keep],
    stringsAsFactors = FALSE
  )

  released <- as.Date(field("Release date"), format = "%d-%m-%Y")
  info <- data.frame(
    cdid         = cdid,
    title        = field("Title"),
    dataset      = toupper(field("Source dataset ID")),
    unit         = trimws(paste(field("PreUnit"), field("Unit"))),
    release_date = released,
    next_release = field("Next release"),
    stringsAsFactors = FALSE
  )
  list(info = info, data = data)
}

#' Frequency of ONS period labels: "2024", "2024 Q1" or "2024 JAN"
#' @noRd
ons_frequency <- function(period) {
  out <- rep(NA_character_, length(period))
  out[grepl("^[0-9]{4}$", period)] <- "annual"
  out[grepl("^[0-9]{4} Q[1-4]$", period)] <- "quarterly"
  out[grepl(paste0("^[0-9]{4} (", paste(toupper(month.abb), collapse = "|"), ")$"),
            period)] <- "monthly"
  out
}

#' First day of an ONS period
#' @noRd
ons_period_start <- function(period) {
  part  <- substr(period, 6L, 8L)
  month <- match(part, toupper(month.abb))
  q     <- match(part, paste0("Q", 1:4))
  month <- ifelse(is.na(month), ifelse(is.na(q), 1L, 3L * q - 2L), month)
  as.Date(sprintf("%s-%02d-01", substr(period, 1L, 4L), month))
}

#' Last day of the period that starts on a date
#' @noRd
ons_period_end <- function(date, frequency) {
  months <- c(monthly = 1L, quarterly = 3L, annual = 12L)[frequency]
  lt <- as.POSIXlt(date)
  n  <- lt$year * 12L + lt$mon + months
  as.Date(sprintf("%04d-%02d-01", 1900L + n %/% 12L, n %% 12L + 1L)) - 1L
}

# ---- Choose the copy and the frequency ----

#' Choose among copies of a series
#'
#' The same code can sit in several datasets, at different frequencies and
#' with different revisions. The rule: the highest frequency that is still
#' being published, from the copy released last. "Still published" means that
#' its last period ends within 13 months of the newest one in any copy, which
#' allows for an annual figure that comes out a year after monthly ones.
#' @param copies List from [read_ons_csv()].
#' @param frequency A frequency, or `NULL` to follow the rule.
#' @return A list with `info` and `data` for the chosen copy.
#' @noRd
choose_copy <- function(copies, frequency = NULL, call = NULL) {
  spans <- do.call(rbind, lapply(seq_along(copies), function(i) {
    d <- copies[[i]]$data
    if (nrow(d) == 0L) return(NULL)
    last <- tapply(as.numeric(d$date), d$frequency, max)
    n    <- tapply(d$date, d$frequency, length)
    data.frame(copy = i, frequency = names(last), rows = as.vector(n),
               end = ons_period_end(as.Date(as.vector(last), origin = "1970-01-01"), names(last)),
               released = as.numeric(copies[[i]]$info$release_date),
               stringsAsFactors = FALSE)
  }))
  cdid <- copies[[1L]]$info$cdid
  if (is.null(spans)) {
    cli::cli_abort("The ONS's file for {.val {cdid}} has no values.", call = call)
  }

  if (is.null(frequency)) {
    current   <- spans$end >= max(spans$end) - 396
    frequency <- ONS_FREQUENCIES[ONS_FREQUENCIES %in% spans$frequency[current]][1L]
    faster    <- ONS_FREQUENCIES[seq_len(match(frequency, ONS_FREQUENCIES) - 1L)]
    old       <- spans[spans$frequency %in% faster, ]
    if (nrow(old)) {
      old <- old[which.max(old$end), ]
      cli::cli_inform(c(
        "i" = "{cdid}: {old$frequency} values stop in {format(old$end, '%Y')}, so {frequency} ones are used. Set {.arg frequency} to choose."
      ))
    }
    spans <- spans[current & spans$frequency == frequency, ]
  } else {
    if (!frequency %in% spans$frequency) {
      has <- ONS_FREQUENCIES[ONS_FREQUENCIES %in% spans$frequency]
      cli::cli_abort("{.val {cdid}} has no {frequency} values, only {.or {has}} ones.", call = call)
    }
    spans <- spans[spans$frequency == frequency, ]
  }

  # Newest release first, then the later end, then the longer run
  best <- spans[order(-replace(spans$released, is.na(spans$released), -Inf),
                      -as.numeric(spans$end), -spans$rows), ][1L, ]
  copy <- copies[[best$copy]]
  data <- copy$data[copy$data$frequency == best$frequency, c("date", "value")]
  data <- data[order(data$date), ]
  rownames(data) <- NULL
  copy$info$frequency <- best$frequency
  list(info = copy$info, data = data)
}

#' Does a copy hold values of one frequency up to about its release?
#' @noRd
has_current <- function(copy, frequency) {
  dates <- copy$data$date[copy$data$frequency == frequency]
  length(dates) > 0L && !is.na(copy$info$release_date) &&
    ons_period_end(max(dates), frequency) >= copy$info$release_date - 396
}

# ---- Download ----

#' Address of a series in one dataset
#' @noRd
ons_csv_url <- function(uri) {
  paste0("https://www.ons.gov.uk/generator?format=csv&uri=", uri)
}

#' Download and read the copies of a series
#'
#' A copy that the ONS says does not exist is left out. Any other failure is
#' an error: going on with the copies that did arrive could return figures
#' that have since been revised, without a word.
#' @param cdid One code, in capitals.
#' @param uris Character. Paths of the copies.
#' @param enough Function of a copy that returns `TRUE` if no later path can
#'   give a better one, which saves downloads.
#' @noRd
ons_copies <- function(cdid, uris, cache, enough = function(copy) FALSE) {
  copies <- list()
  for (uri in uris) {
    copy <- tryCatch(
      read_ons_csv(download_cached_ons(ons_csv_url(uri), cache = cache), cdid),
      ons_not_found = function(e) NULL
    )
    if (is.null(copy)) next
    copies <- c(copies, list(copy))
    if (enough(copy)) break
  }
  if (length(copies) == 0L) {
    cli::cli_abort(c(
      "The ONS no longer has series {.val {cdid}} where this package looks for it.",
      "i" = "It may have moved or been discontinued. {.code ons_search(\"{cdid}\")} may find it.",
      "i" = "Please report it at {.url https://github.com/charlescoverdale/ons/issues}."
    ), call = NULL)
  }
  copies
}

#' Fetch a series at a known place, for the named functions
#' @param cdid One code.
#' @param topic_path Path of the topic on the ONS website.
#' @param dataset_code One or more datasets that hold the series.
#' @noRd
ons_fetch <- function(cdid, topic_path, dataset_code,
                      from = NULL, to = NULL, cache = TRUE) {
  dates  <- check_dates(from, to)
  uris   <- paste0(topic_path, "/timeseries/", tolower(cdid), "/", tolower(dataset_code))
  chosen <- choose_copy(ons_copies(toupper(cdid), uris, cache))
  out <- filter_dates(chosen$data, dates, chosen$info$cdid)
  attr(out, "series") <- chosen$info
  out
}

# ---- Dates ----

#' Check from and to
#'
#' as.Date() reads "01/02/2024" as 20 February in the year 1, so only dates
#' written YYYY-MM-DD are accepted.
#' @return A list with `from` and `to`, each a Date or `NULL`.
#' @noRd
check_dates <- function(from, to) {
  dates <- list(from = parse_date_arg(from, "from"), to = parse_date_arg(to, "to"))
  if (!is.null(dates$from) && !is.null(dates$to) && dates$from > dates$to) {
    cli::cli_abort("{.arg from} ({dates$from}) is later than {.arg to} ({dates$to}).", call = NULL)
  }
  dates
}

#' @noRd
parse_date_arg <- function(x, arg_name = "date") {
  if (is.null(x)) return(NULL)
  d <- as.Date(NA)
  if (length(x) == 1L && !is.na(x)) {
    if (inherits(x, "Date")) {
      d <- x
    } else if (inherits(x, "POSIXt")) {
      d <- as.Date(format(x, "%Y-%m-%d"))
    } else if (is.character(x) && grepl("^[0-9]{4}-[0-9]{2}-[0-9]{2}$", x)) {
      d <- as.Date(x, format = "%Y-%m-%d")
    }
  }
  if (is.na(d)) {
    cli::cli_abort(
      "{.arg {arg_name}} must be one date, written like {.val 2024-01-31}.",
      call = NULL
    )
  }
  d
}

#' Rows between two dates, with a warning if there are none
#' @param dates From [check_dates()].
#' @param what Name of the series, for the warning.
#' @noRd
filter_dates <- function(data, dates, what) {
  keep <- rep(TRUE, nrow(data))
  if (!is.null(dates$from)) keep <- keep & data$date >= dates$from
  if (!is.null(dates$to))   keep <- keep & data$date <= dates$to
  if (nrow(data) && !any(keep)) {
    span <- format(range(data$date), "%Y-%m-%d")
    cli::cli_warn("{what} has no values for those dates. It runs from {span[1]} to {span[2]}.")
  }
  data <- data[keep, , drop = FALSE]
  rownames(data) <- NULL
  data
}
