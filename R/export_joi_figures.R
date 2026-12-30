#' Figures 2 to 5 for the journal, 7 inches wide at 600 dpi, from the same notebook chunks as the
#' manuscript. Called by submit_joi.sh, because the embedded copies are only screen resolution.
#' Usage: Rscript R/export_joi_figures.R joi-submission
out <- commandArgs(TRUE)[1]; kd <- file.path(tempdir(), "joi/"); dir.create(kd)
knitr::opts_knit$set(root.dir = getwd())
knitr::opts_chunk$set(dev = "png", dpi = 600, fig.width = 7, fig.height = 5, fig.path = kd,
                      echo = FALSE, message = FALSE, warning = FALSE)
knitr::knit("notebooks/mortality-analysis.qmd", output = file.path(kd, "k.md"), quiet = TRUE, envir = new.env())
figs <- c("fig-pathogen-posteriors", "fig-cutpoint", "fig-funnel", "fig-sens-inc")  # order in index.qmd
stopifnot(file.copy(file.path(kd, paste0(figs, "-1.png")), file.path(out, paste0("Figure_", 2:5, ".png")), overwrite = TRUE))
