# Checks of what the user typed. Each stops with a message that names the
# argument and says what is allowed.

# `choices` in full is the default of the argument, and means the first.
check_choice <- function(x, choices, arg) {
  if (identical(x, choices)) return(choices[[1L]])
  hit <- if (is.character(x) && length(x) == 1L) pmatch(x, choices) else NA
  if (is.na(hit)) {
    cli::cli_abort(c("{.arg {arg}} must be one of {.or {.val {choices}}}.",
                     "x" = if (is.atomic(x) && length(x) > 0L) "You gave {.val {x}}."), call = NULL)
  }
  choices[[hit]]
}

check_text <- function(x, arg, what) {
  if (!is.character(x) || length(x) != 1L || is.na(x) || !nzchar(trimws(x))) {
    cli::cli_abort("{.arg {arg}} must be {what}.", call = NULL)
  }
  trimws(x)
}

check_flag <- function(x, arg) {
  if (!isTRUE(x) && !isFALSE(x)) {
    cli::cli_abort("{.arg {arg}} must be {.code TRUE} or {.code FALSE}.", call = NULL)
  }
}

check_codes <- function(cdid) {
  if (!is.character(cdid) || length(cdid) == 0L) {
    cli::cli_abort("{.arg cdid} must be one or more ONS codes as text, such as {.val IHYQ}.", call = NULL)
  }
  codes <- toupper(trimws(cdid))
  bad   <- is.na(codes) | !grepl("^[A-Z0-9]{4,5}$", codes)
  if (any(bad)) {
    cli::cli_abort(c("{.arg cdid} must hold codes of four or five letters and digits, such as {.val IHYQ}.",
                     "x" = "Not a code: {.val {unique(cdid[bad])}}."), call = NULL)
  }
  codes <- unique(codes)
  if (length(codes) > 50L) {
    cli::cli_abort("{.arg cdid} can hold 50 codes at most, and has {length(codes)}.", call = NULL)
  }
  codes
}

# Text dates must be written year, month, day: as.Date("01/02/2024") is a day in
# the year 1.
check_date <- function(x, arg) {
  if (is.null(x)) return(NULL)
  day <- as.Date(NA)
  if (length(x) == 1L && inherits(x, "Date")) {
    day <- x
  } else if (length(x) == 1L && inherits(x, "POSIXt")) {
    day <- as.Date(format(x, "%Y-%m-%d"))
  } else if (length(x) == 1L && is.character(x) && grepl("^[0-9]{4}-[0-9]{2}-[0-9]{2}$", x)) {
    day <- as.Date(x, format = "%Y-%m-%d")
  }
  if (is.na(day)) {
    cli::cli_abort("{.arg {arg}} must be one date, written like {.val 2024-01-31}.", call = NULL)
  }
  day
}

check_dates <- function(from, to) {
  dates <- list(from = check_date(from, "from"), to = check_date(to, "to"))
  if (!is.null(dates$from) && !is.null(dates$to) && dates$from > dates$to) {
    cli::cli_abort("{.arg from} ({dates$from}) must not be after {.arg to} ({dates$to}).", call = NULL)
  }
  dates
}
