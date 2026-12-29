# Read the ONS's file for a series. It has a few lines that describe the series,
# then one line for each period. Annual, quarterly and monthly figures follow each
# other in the same column.

# Is this such a file, and all of it? It starts with the title and ends with a
# figure in quotes.
is_ons_csv <- function(text) {
  grepl("^\ufeff?\\s*\"Title\",", text) && grepl("\"CDID\",", text, fixed = TRUE) &&
    grepl("\"\\s*$", text)
}

# Returns `info`, a data frame of one row, and `data`: date, value and frequency.
read_ons_csv <- function(text, cdid) {
  # read.csv() copes with the line breaks inside quotes that some files have
  cells <- utils::read.csv(
    text = sub("^\ufeff", "", text), header = FALSE, col.names = c("label", "value"),
    colClasses = "character", fill = TRUE, strip.white = TRUE, encoding = "UTF-8",
    comment.char = "", na.strings = character()
  )
  frequency <- period_frequency(cells$label)
  top   <- cells[seq_len(match(FALSE, is.na(frequency), nrow(cells) + 1L) - 1L), ]
  field <- function(label) {
    if (!label %in% top$label) {
      cli::cli_abort(c(
        "The ONS has changed the layout of its files, and this package cannot read them.",
        "x" = "The file for {.val {cdid}} has no line {.val {label}}.",
        "i" = "Please report it at {.url {ONS_ISSUES}}."
      ), class = "ons_failed", call = NULL)
    }
    trimws(top$value[match(label, top$label)])
  }
  if (toupper(field("CDID")) != cdid) {
    cli::cli_abort("The ONS sent series {.val {field('CDID')}} when asked for {.val {cdid}}. Try again later.",
                   class = "ons_failed", call = NULL)
  }

  value <- suppressWarnings(as.numeric(cells$value))
  # A period with no figure is empty. A number written some other way must not
  # disappear without a word.
  odd <- unique(cells$value[!is.na(frequency) & is.na(value) & grepl("[0-9]", cells$value)])
  if (length(odd) > 0L) {
    cli::cli_warn("{cdid} has figures that could not be read and are left out: {.val {odd}}.")
  }
  keep <- !is.na(frequency) & !is.na(value)
  list(
    info = data.frame(
      cdid         = cdid,
      title        = field("Title"),
      dataset      = toupper(field("Source dataset ID")),
      unit         = trimws(paste(field("PreUnit"), field("Unit"))),
      release_date = as.Date(field("Release date"), format = "%d-%m-%Y"),
      next_release = field("Next release")
    ),
    data = data.frame(date = period_start(cells$label[keep]), value = value[keep],
                      frequency = frequency[keep])
  )
}

# The ONS writes a period as "2024", "2024 Q1" or "2024 JAN".
period_frequency <- function(period) {
  months <- paste(toupper(month.abb), collapse = "|")
  out <- rep(NA_character_, length(period))
  out[grepl("^[0-9]{4}$", period)] <- "annual"
  out[grepl("^[0-9]{4} Q[1-4]$", period)] <- "quarterly"
  out[grepl(paste0("^[0-9]{4} (", months, ")$"), period)] <- "monthly"
  out
}

period_start <- function(period) {
  part  <- substr(period, 6L, 8L)
  month <- match(part, toupper(month.abb))
  month <- ifelse(is.na(month), 3L * match(part, paste0("Q", 1:4)) - 2L, month)
  month[is.na(month)] <- 1L
  as.Date(sprintf("%s-%02d-01", substr(period, 1L, 4L), month))
}

# The last day of the period that starts on `date`.
period_end <- function(date, frequency) {
  start <- as.POSIXlt(date)
  n <- start$year * 12L + start$mon + c(monthly = 1L, quarterly = 3L, annual = 12L)[frequency]
  as.Date(sprintf("%04d-%02d-01", as.integer(1900L + n %/% 12L), as.integer(n %% 12L + 1L))) - 1L
}

# Rows between two dates, with a warning if there are none.
filter_dates <- function(data, dates, cdid) {
  keep <- rep(TRUE, nrow(data))
  if (!is.null(dates$from)) keep <- keep & data$date >= dates$from
  if (!is.null(dates$to))   keep <- keep & data$date <= dates$to
  if (!any(keep)) {
    cli::cli_warn("{cdid} has no figures for those dates. It runs from {min(data$date)} to {max(data$date)}.")
  }
  data <- data[keep, , drop = FALSE]
  rownames(data) <- NULL
  data
}
