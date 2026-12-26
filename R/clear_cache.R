# The files in the cache folder that this package wrote. The default folder
# is the package's own. A folder set with options(ons.cache_dir = ) may also
# hold the user's work, so there only files with the names this package
# gives them count.
.ons_cache_files <- function(dir) {
  files <- list.files(dir, full.names = TRUE)
  own <- tools::R_user_dir("ons", "cache")
  if (normalizePath(dir, mustWork = FALSE) == normalizePath(own, mustWork = FALSE)) {
    return(files)
  }
  pattern <- "^ons_([0-9]{10}_[0-9]+\\.rds|part_[0-9a-f]+)$"
  files[grepl(pattern, basename(files)) & !dir.exists(files)]
}

# How many other files and folders are in the cache folder.
.ons_cache_others <- function(dir) {
  length(setdiff(list.files(dir), basename(.ons_cache_files(dir))))
}

#' Clear the local download cache
#'
#' Removes cached data files stored by this package. By default all cached
#' files are deleted. Use `max_age_days` to remove only files older than a
#' given number of days.
#'
#' In a folder set with `options(ons.cache_dir = )`, only files that ons
#' downloaded are deleted. Anything else there is left alone.
#'
#' @param max_age_days Numeric. If supplied, only files older than this many
#'   days are removed. If `NULL` (the default), all cached files are removed.
#'
#' @return Invisibly returns `NULL`. Called for its side effect of deleting
#'   cached files.
#'
#' @examples
#' \donttest{
#' op <- options(ons.cache_dir = file.path(tempdir(), "ons"))
#' clear_cache()
#' options(op)
#' }
#'
#' @family data access
#' @export
clear_cache <- function(max_age_days = NULL) {

  cache_dir <- ons_cache_dir()

  if (!dir.exists(cache_dir)) {
    cli::cli_alert_info("No cache directory found.")
    return(invisible(NULL))
  }

  files <- .ons_cache_files(cache_dir)
  others <- .ons_cache_others(cache_dir)

  if (length(files) == 0L) {
    cli::cli_alert_info("Cache directory is empty.")
    return(invisible(NULL))
  }

  if (!is.null(max_age_days)) {
    info <- file.info(files)
    age_days <- as.numeric(difftime(Sys.time(), info$mtime, units = "days"))
    files <- files[age_days > max_age_days]
  }

  if (length(files) == 0L) {
    cli::cli_alert_info("No cached files match the criteria.")
    return(invisible(NULL))
  }

  file.remove(files)
  cli::cli_alert_success("Removed {length(files)} cached file{?s}.")
  if (others > 0L) {
    cli::cli_inform("Left {others} other file{?s} or folder{?s} there alone.")
  }
  invisible(NULL)
}
