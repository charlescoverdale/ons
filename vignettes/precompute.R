# The article and the README need the ONS website, which R CMD check must not
# depend on. So they are run here, by hand, and the results are committed. After
# changing README.Rmd or the .orig file, or for new data, run from the package root:
#
#   Rscript vignettes/precompute.R
#
# Then read the results: text about the numbers may need changing too. The article
# needs ggplot2, ragg and the Lato font. It is in .Rbuildignore, so it never
# reaches CRAN.

pkgload::load_all(".", quiet = TRUE, helpers = FALSE)
options(httr2_progress = FALSE)

withr::with_dir("vignettes/articles", {
  dir.create("figures", showWarnings = FALSE)
  knitr::knit("economy.Rmd.orig", "economy.Rmd", quiet = TRUE, envir = new.env(parent = globalenv()))
})
knitr::knit("README.Rmd", "README.md", quiet = TRUE, envir = new.env(parent = globalenv()))
