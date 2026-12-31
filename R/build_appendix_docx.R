# Builds the supplementary appendix in both formats from appendix.qmd:
#   downloads/appendix.docx  - Word version (portrait, Times New Roman, tables in
#                              7 pt; layout comes from appendix-reference.docx;
#                              table of contents filled in by fill_docx_toc())
#   downloads/appendix.pdf   - PDF version (the same contents, numbered eTable and eFigure)
#   appendix-preview.html    - HTML preview with a "Contents" table of contents,
#                              copied to the project root and into _manuscript/
#                              so the links in the article resolve.
#
# Inside this manuscript project Quarto does not reliably render appendix.qmd on
# its own, so both formats are rendered from a copy in a temporary folder with no
# _quarto.yml. appendix.qmd declares `html`, `docx` and `pdf` formats, so a
# format-less `quarto render` produces all three in one pass. Run from the project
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
file.copy(file.path(root, c("R", "data", "verification")), work, recursive = TRUE)
# Large directories are linked, not copied
file.symlink(file.path(root, c("_brms_cache", "renv")), file.path(work, c("_brms_cache", "renv")))

# No --to: render every format declared in appendix.qmd (html, docx and pdf).
status <- system(sprintf("cd %s && quarto render appendix.qmd", shQuote(work)))
docx <- file.path(work, "appendix.docx")
html <- file.path(work, "appendix.html")
pdf  <- file.path(work, "appendix.pdf")
html_files <- file.path(work, "appendix_files")
if (status != 0 || !file.exists(docx) || !file.exists(html) || !file.exists(pdf))
  stop("quarto render failed; see output above")

# --- Word: fill in the table of contents ---
# Pandoc writes the contents as an empty Word field that only fills in when Word
# updates it. Many viewers (and journal PDF converters) never do, and the contents
# then look empty. This writes one linked entry per level 1-2 heading into the
# field and asks Word to refresh fields (page numbers) when the file is opened.
fill_docx_toc <- function(docx) {
  tmp <- file.path(tempdir(), "appendix_docx_toc")
  unlink(tmp, recursive = TRUE); dir.create(tmp)
  utils::unzip(docx, exdir = tmp)
  read_xml <- function(f) { x <- readChar(f, file.info(f)$size, useBytes = TRUE); Encoding(x) <- "UTF-8"; x }
  write_xml <- function(x, f) writeBin(charToRaw(enc2utf8(x)), f)

  doc_xml <- file.path(tmp, "word", "document.xml")
  x <- read_xml(doc_xml)
  rx <- '(?s)<w:bookmarkStart w:id="[0-9]+" w:name="([^"]+)" />\\s*<w:p><w:pPr><w:pStyle w:val="Heading([12])" /></w:pPr>(.*?)</w:p>'
  m <- regmatches(x, gregexpr(rx, x, perl = TRUE))[[1]]
  field_rx <- '<w:p><w:r><w:fldChar w:fldCharType="begin" w:dirty="true" /><w:instrText xml:space="preserve">(TOC [^<]*)</w:instrText><w:fldChar w:fldCharType="separate" /><w:fldChar w:fldCharType="end" /></w:r></w:p>'
  field <- regmatches(x, regexpr(field_rx, x, perl = TRUE))
  if (length(m) == 0 || length(field) != 1) {
    warning("Table of contents not filled: headings or the contents field were not found in the Word file.")
    return(invisible(FALSE))
  }
  anchor <- sub(rx, "\\1", m, perl = TRUE)
  level  <- sub(rx, "\\2", m, perl = TRUE)
  text   <- gsub("<[^>]+>", "", sub(rx, "\\3", m, perl = TRUE))
  instr  <- sub(field_rx, "\\1", field, perl = TRUE)
  run <- function(inner) paste0("<w:r>", inner, "</w:r>")
  fld <- function(type, dirty = FALSE)
    run(sprintf('<w:fldChar w:fldCharType="%s"%s />', type, if (dirty) ' w:dirty="true"' else ""))
  open_field <- paste0(fld("begin", TRUE),
                       run(paste0('<w:instrText xml:space="preserve">', instr, "</w:instrText>")),
                       fld("separate"))
  entries <- paste0(
    '<w:p><w:pPr><w:pStyle w:val="TOC', level, '" /></w:pPr>',
    c(open_field, rep("", length(m) - 1)),
    '<w:hyperlink w:anchor="', anchor, '" w:history="1">',
    run(paste0('<w:t xml:space="preserve">', text, "</w:t>")),
    run("<w:tab />"),
    fld("begin", TRUE),
    run(paste0('<w:instrText xml:space="preserve"> PAGEREF ', anchor, " \\h </w:instrText>")),
    fld("separate"), run('<w:t xml:space="preserve"> </w:t>'), fld("end"),
    "</w:hyperlink></w:p>")
  regmatches(x, regexpr(field_rx, x, perl = TRUE)) <-
    paste0(paste(entries, collapse = ""), "<w:p>", fld("end"), "</w:p>")
  write_xml(x, doc_xml)

  settings_xml <- file.path(tmp, "word", "settings.xml")
  if (file.exists(settings_xml)) {
    s <- read_xml(settings_xml)
    if (!grepl("<w:updateFields", s, fixed = TRUE)) {
      s <- sub("(<w:settings[^>]*>)", '\\1<w:updateFields w:val="true" />', s, perl = TRUE)
      write_xml(s, settings_xml)
    }
  }

  out <- normalizePath(docx)
  old <- setwd(tmp); on.exit(setwd(old), add = TRUE)
  unlink(out)
  status <- system2("zip", c("-X", "-q", "-r", shQuote(out), "."))
  if (status != 0 || !file.exists(out)) stop("could not re-zip the Word file after filling the contents")
  message("Filled the table of contents with ", length(m), " headings")
  invisible(TRUE)
}
fill_docx_toc(docx)

# --- Word ---
dir.create(file.path(root, "downloads"), showWarnings = FALSE)
file.copy(docx, file.path(root, "downloads", "appendix.docx"), overwrite = TRUE)
message("Wrote downloads/appendix.docx")
file.copy(pdf, file.path(root, "downloads", "appendix.pdf"), overwrite = TRUE)
message("Wrote downloads/appendix.pdf")
message("Page numbers in the contents fill in when the file is opened in Word ",
        "(answer Yes to the prompt to update fields, then save).")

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
