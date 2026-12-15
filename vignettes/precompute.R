# Pre-render the pkgdown articles, which depend on ONS API access.
#
# Run from the package root:
#   Rscript vignettes/precompute.R
#
# This knits each .Rmd.orig into the .Rmd that pkgdown builds. The articles
# in vignettes/articles/ are .Rbuildignored, so they and their figures never
# reach CRAN; knitting them needs ggplot2, ragg and the Lato font.

library(knitr)

# Knit from each file's own folder so figures land beside it, in
# vignettes/articles/figures/.
orig_files <- list.files("vignettes", pattern = "\\.Rmd\\.orig$",
                         full.names = TRUE, recursive = TRUE)

for (orig in orig_files) {
  message("Rendering ", orig)
  withr::with_dir(dirname(orig), {
    dir.create("figures", showWarnings = FALSE)
    knit(basename(orig), output = sub("\\.orig$", "", basename(orig)))
  })
}

message("Done. Commit the .Rmd files and their figures/ directories.")
