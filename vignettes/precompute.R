# The articles and the README need the ONS website, which R CMD check must not
# depend on. So they are run here, by hand, and the results are committed.
# After changing a .orig file or README.Rmd, or for new data, run from the
# package root:
#
#   Rscript vignettes/precompute.R
#
# Then read the results: text about the numbers may need changing too. The
# articles need ggplot2, ragg and the Lato font. They and their figures are in
# .Rbuildignore, so they never reach CRAN.

pkgload::load_all(".", quiet = TRUE, helpers = FALSE)

for (orig in list.files("vignettes", pattern = "[.]Rmd[.]orig$", full.names = TRUE,
                        recursive = TRUE)) {
  message("Rendering ", orig)
  # From the file's own folder, so figures land beside it
  withr::with_dir(dirname(orig), {
    dir.create("figures", showWarnings = FALSE)
    knitr::knit(basename(orig), output = sub("[.]orig$", "", basename(orig)),
                quiet = TRUE, envir = new.env(parent = globalenv()))
  })
}
knitr::knit("README.Rmd", "README.md", quiet = TRUE, envir = new.env(parent = globalenv()))
