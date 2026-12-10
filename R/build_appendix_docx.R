# Builds the supplementary appendix in both formats from appendix.qmd:
#   downloads/appendix.docx  - Word version (with table of contents)
#   appendix-preview.html    - HTML preview with a "Contents" table of contents,
#                              copied to the project root and into _manuscript/
#                              so the links in the article resolve.
#
# Inside this manuscript project Quarto does not reliably render appendix.qmd on
# its own, so both formats are rendered from a copy in a temporary folder with no
# _quarto.yml. appendix.qmd declares both `html` and `docx` formats, so a
# format-less `quarto render` produces both in one pass. Run from the project
# root after the models are fitted (it reads _brms_cache/), and again after any
# refit so the outputs do not go stale:
#   source("R/build_appendix_docx.R")

stopifnot(file.exists("appendix.qmd"), dir.exists("_brms_cache"))
root <- normalizePath(".")
work <- file.path(tempdir(), "appendix_build")
unlink(work, recursive = TRUE)
dir.create(work)

files <- c("appendix.qmd", "appendix-reference.docx", "references.bib",
           "packages.bib", "asm.csl", "renv.lock", ".Rprofile")
stopifnot(all(file.copy(file.path(root, files), work)))
file.copy(file.path(root, c("R", "data")), work, recursive = TRUE)
# Large directories are linked, not copied
file.symlink(file.path(root, c("_brms_cache", "renv")), file.path(work, c("_brms_cache", "renv")))

# No --to: render every format declared in appendix.qmd (html + docx).
status <- system(sprintf("cd %s && quarto render appendix.qmd", shQuote(work)))
docx <- file.path(work, "appendix.docx")
html <- file.path(work, "appendix.html")
html_files <- file.path(work, "appendix_files")
if (status != 0 || !file.exists(docx) || !file.exists(html))
  stop("quarto render failed; see output above")

# --- Word ---
dir.create(file.path(root, "downloads"), showWarnings = FALSE)
file.copy(docx, file.path(root, "downloads", "appendix.docx"), overwrite = TRUE)
message("Wrote downloads/appendix.docx")

# --- HTML preview (root + _manuscript, each with its figure files) ---
place_html <- function(dir) {
  if (!dir.exists(dir)) return(invisible(FALSE))
  file.copy(html, file.path(dir, "appendix-preview.html"), overwrite = TRUE)
  if (dir.exists(html_files)) {
    unlink(file.path(dir, "appendix_files"), recursive = TRUE)
    file.copy(html_files, dir, recursive = TRUE)
  }
  invisible(TRUE)
}
place_html(root)
placed_manuscript <- place_html(file.path(root, "_manuscript"))
message("Wrote appendix-preview.html to project root",
        if (placed_manuscript) " and _manuscript/" else
          " (_manuscript/ not present; run quarto render first for the published copy)")
