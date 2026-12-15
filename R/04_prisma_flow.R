#' Study flow diagram (Figure 1), drawn with ggplot2.
#'
#' Revised 2026-12-15. The PRISMA2020 package template was dropped because it
#' cannot show what happened after the May 2026 selection:
#'
#'  1. The flow did not close. The template drew 57 + 43 flowing into 53; the 47
#'     studies removed or moved at verification appeared only in the caption.
#'     Verification is now a drawn step (100 -> 32 removed, 15 moved -> 53).
#'  2. The 57 baseline studies are labelled as a preliminary feasibility screen,
#'     not as a "previous version of review".
#'  3. "Records excluded (n = 4,250)" is now "Records not taken to full text",
#'     split into residual duplicates, records with a TTP signal that were left
#'     without an eligibility decision, and the remainder.
#'  4. The December 2026 rescreen of the deferred records and the derivation of
#'     the sensitivity pool (109) are drawn.
#'
#' Counts that could NOT be re-derived on 2026-12-15 (see DECISIONS.md):
#' `duplicates_residual` (1,351) and `records_unique` (3,254) come from
#' screening_ledger_4605.csv, which is not in the project, and
#' `not_selected_other` is obtained by subtraction.
#'
#' Sources of the counts:
#'   Covidence Imports panel ...................... 6,014 identified; 1,409 duplicates
#'   screening_ledger_4605.csv (not in project) ... 1,351 residual duplicates; 3,254 unique
#'   TTP_Update_Screening_Pool.xlsx ............... 355 reports sought
#'   PDF_Extraction_Inclusion_Exclusion_Report.md . 302 assessed; 259 excluded; 43 included
#'   Inclusive_Rescreen_Addendum.md ............... 54 re-screened; 40 added to the sensitivity pool
#'   DECISIONS.md 2026-12-10 ...................... 626 deferred; 132 rescreened; 494 not screened
#'   appendix.qmd section 1.8, stages 5 to 8 ...... 32 removed; 15 moved; 53 and 109
#'
#' Usage, from the project root:
#'   source("R/04_prisma_flow.R")          # writes the figure to all three locations
#'   MAKE_PRISMA=1 Rscript R/04_prisma_flow.R

flow_counts <- list(
  # --- Previous review --------------------------------------------------
  previous_studies = 57,
  previous_reports = 57,

  # --- Identification ---------------------------------------------------
  database_results = 6014,
  embase           = 2877,
  scopus           = 1649,
  pubmed           = 1250,
  wos              = 237,
  fifth_source     = 1,
  # TODO(author): the one-record import is recorded as Cochrane CENTRAL in
  # DECISIONS.md (2026-11-23) and as ClinicalTrials.gov in search_strategies.md
  # (2026-11-21). Resolve before submission. If it was a trial register, move
  # the count from `fifth_source` to `register_results`, drop it from
  # `database_results` (6,013) and set `detail_registers = TRUE` below.
  fifth_source_label = "Cochrane CENTRAL",
  register_results   = 0,

  duplicates          = 1409,   # removed by Covidence before screening
  duplicates_residual = 1351,   # identified only after export; see caption, not drawn
  excluded_automatic  = 0,
  excluded_other      = 0,

  # --- Screening --------------------------------------------------------
  records_screened = 4605,      # as screened; 3,254 of these were unique
  records_unique   = 3254,
  records_excluded = 4250,      # 4,605 - 355: not taken to full text
  deferred_no_decision = 626,   # unique reports with a TTP signal, no eligibility decision (DECISIONS 2026-12-10)
  not_selected_other   = 2273,  # by subtraction: 4,250 - 1,351 - 626 (tiers 3-5, or matched to the preliminary screen)
  sought           = 355,
  triage_excluded  = 53,        # conference abstract only / non-English / methods-only

  # --- Eligibility ------------------------------------------------------
  assessed      = 302,
  excluded_ft   = 259,
  ex_design     = 104,
  ex_no_ttp     = 65,
  ex_no_assoc   = 54,
  ex_no_outcome = 29,
  ex_duplicate  = 5,
  ex_not_bsi    = 2,

  # --- Included ---------------------------------------------------------
  new_studies          = 43,
  entered_verification = 100,  # 57 + 43
  removed_verification = 32,   # 7 removed first (2026-12-11 and 2026-12-14) + 25 after every effect size was checked (2026-12-15, incl. Savithri2011)
  moved_sensitivity    = 15,   # TTP and outcome reported without an extractable effect estimate (2026-12-15)
  total_studies        = 53,

  # --- December 2026 rescreen of the deferred records --------------------
  rescreened        = 132,     # screened on title and abstract by three language models
  not_screened      = 494,     # not screened individually (titles of 292 scanned)
  rescreen_fulltext = 13,      # 11 from the rescreen + 2 from the title scan
  rescreen_added    = 1,       # Huang2014

  # --- Sensitivity pool ---------------------------------------------------
  inclusive_rescreen = 39,     # from the 54 reports excluded for no quantitative association: 40 entries, of which
                               # Cabello2010 duplicated Sabatier2015 and was removed on 2026-12-15
  verification_added = 1,      # BenAmi2008, from human verification of the full-text exclusions
  sensitivity_pool   = 109
)

# NOTE(author): the extraction workbook reconciles the primary pool as 58
# baseline + 42 new, because Barberan2010 appears among the 43 inclusions in
# PDF_Extraction_Inclusion_Exclusion_Report.md but is absent from tbl_study and
# from the Covidence export. The total of 100 is unaffected. Resolve which split
# is correct and adjust `new_studies` / `previous_studies` if needed.

check_counts <- function(n = flow_counts) {
  stopifnot(
    n$database_results == n$embase + n$scopus + n$pubmed + n$wos + n$fifth_source,
    n$records_screened == n$database_results + n$register_results - n$duplicates -
                          n$excluded_automatic - n$excluded_other,
    n$records_unique   == n$records_screened - n$duplicates_residual,
    n$sought           == n$records_screened - n$records_excluded,
    n$assessed         == n$sought - n$triage_excluded,
    n$new_studies      == n$assessed - n$excluded_ft,
    n$excluded_ft      == n$ex_design + n$ex_no_ttp + n$ex_no_assoc +
                          n$ex_no_outcome + n$ex_duplicate + n$ex_not_bsi,
    n$records_excluded == n$duplicates_residual + n$deferred_no_decision + n$not_selected_other,
    n$deferred_no_decision == n$rescreened + n$not_screened,
    n$entered_verification == n$new_studies + n$previous_studies,
    n$total_studies    == n$entered_verification - n$removed_verification - n$moved_sensitivity,
    n$sensitivity_pool == n$total_studies + n$moved_sensitivity + n$inclusive_rescreen +
                          n$rescreen_added + n$verification_added
  )
  invisible(TRUE)
}

fmt_n <- function(x) format(x, big.mark = ",", trim = TRUE)

#' Boxes of the flow diagram: centre (x, y), width, height, label and fill.
flow_boxes <- function(n = flow_counts) {
  check_counts(n)
  L <- 14; M <- 47; R <- 83          # column centres
  wL <- 26; wM <- 32; wR <- 32       # column widths
  box <- function(id, x, y, w, h, label, fill = "white")
    data.frame(id = id, x = x, y = y, w = w, h = h, label = label, fill = fill)
  rbind(
    box("prelim", L, 140, wL, 9, sprintf(
      "Studies identified in a\npreliminary feasibility screen\n(n = %d)", n$previous_studies), "grey88"),
    box("ident", M, 140, wM, 15, sprintf(
      "Records identified from databases\n(n = %s)\nEmbase, %s; Scopus, %s\nPubMed (MEDLINE), %s\nWeb of Science Core Collection, %d\n%s, %d",
      fmt_n(n$database_results), fmt_n(n$embase), fmt_n(n$scopus), fmt_n(n$pubmed), n$wos,
      n$fifth_source_label, n$fifth_source)),
    box("dups", R, 140, wR, 7, sprintf(
      "Duplicate records removed by Covidence\nbefore screening (n = %s)", fmt_n(n$duplicates))),
    box("screened", M, 120, wM, 9, sprintf(
      "Records screened by the staged\nautomated procedure\n(n = %s)", fmt_n(n$records_screened))),
    box("notft", R, 119, wR, 17, sprintf(
      "Records not taken to full text (n = %s)\nDuplicate records not detected by\nCovidence, %s\nTTP signal, left without an eligibility\ndecision, %d\nNo combined TTP and blood-culture signal,\nor matched to the preliminary screen, %s",
      fmt_n(n$records_excluded), fmt_n(n$duplicates_residual), n$deferred_no_decision,
      fmt_n(n$not_selected_other))),
    box("sought", M, 102, wM, 7, sprintf("Reports sought for full text\n(n = %d)", n$sought)),
    box("triage", R, 102, wR, 10, sprintf(
      "Reports excluded at retrieval triage\n(n = %d)\nConference abstract, non-English,\nor methods-only report", n$triage_excluded)),
    box("assessed", M, 88, wM, 7, sprintf("Reports assessed for eligibility\n(n = %d)", n$assessed)),
    box("exft", R, 85, wR, 17, sprintf(
      "Reports excluded (n = %d)\nIneligible study design, %d\nTTP not measured, %d\nNo quantitative TTP-outcome association, %d\nNo clinical outcome reported, %d\nDuplicate publication, %d\nPopulation not bloodstream infection, %d",
      n$excluded_ft, n$ex_design, n$ex_no_ttp, n$ex_no_assoc, n$ex_no_outcome, n$ex_duplicate, n$ex_not_bsi)),
    box("new", M, 73, wM, 7, sprintf("Reports meeting the strict criterion\n(n = %d)", n$new_studies)),
    box("rescreen", R, 64, wR, 15, sprintf(
      "December 2026 rescreen of the %d records\nleft without a decision\nScreened on title and abstract, %d\nNot screened individually, %d\nReports sought for full text, %d\nAdded to the sensitivity pool, %d",
      n$deferred_no_decision, n$rescreened, n$not_screened, n$rescreen_fulltext, n$rescreen_added)),
    box("entered", M, 58, wM, 11, sprintf(
      "Studies included before verification\n(n = %d)\n%d from the feasibility screen\n%d from the May 2026 search",
      n$entered_verification, n$previous_studies, n$new_studies), "grey88"),
    box("moved", L, 44, wL, 13, sprintf(
      "Moved to the sensitivity pool\n(n = %d)\nTTP and outcome reported\nwithout an extractable\neffect estimate", n$moved_sensitivity)),
    box("removed", R, 44, wR, 11, sprintf(
      "Removed at verification (n = %d)\nNo review outcome analyzed against TTP,\nineligible population or exposure,\nor duplicate report", n$removed_verification)),
    box("primary", M, 32, wM, 7, sprintf("Studies in the primary pool\n(n = %d)", n$total_studies), "grey88"),
    box("added", R, 14, wR, 15, sprintf(
      "Added under the inclusive criterion (n = %d)\nRe-screen of the %d reports excluded for\nno quantitative association, %d\nDecember 2026 rescreen (Huang 2014), %d\nHuman verification of full-text\nexclusions (Ben-Ami 2008), %d",
      n$inclusive_rescreen + n$rescreen_added + n$verification_added, n$ex_no_assoc,
      n$inclusive_rescreen, n$rescreen_added, n$verification_added)),
    box("sens", M, 14, wM, 13, sprintf(
      "Studies in the sensitivity pool\n(n = %d)\nPrimary pool, %d\nMoved at verification, %d\nAdded under the inclusive criterion, %d",
      n$sensitivity_pool, n$total_studies, n$moved_sensitivity,
      n$inclusive_rescreen + n$rescreen_added + n$verification_added), "grey88")
  )
}

#' Draw the flow diagram. Returns a ggplot object.
flow_plot <- function(n = flow_counts, text_size = 2.7) {
  b <- flow_boxes(n)
  e <- function(id) { r <- b[b$id == id, ]
    list(x = r$x, y = r$y, l = r$x - r$w / 2, r = r$x + r$w / 2, t = r$y + r$h / 2, b = r$y - r$h / 2) }
  seg <- function(x, y, xend, yend, arrow = TRUE, dashed = FALSE)
    data.frame(x = x, y = y, xend = xend, yend = yend, arrow = arrow, dashed = dashed)
  down  <- function(a, z) seg(e(a)$x, e(a)$b, e(z)$x, e(z)$t)
  right <- function(a, z, y = e(a)$y) seg(e(a)$r, y, e(z)$l, y)
  split_y <- e("moved")$y
  s <- rbind(
    down("ident", "screened"), down("screened", "sought"), down("sought", "assessed"),
    down("assessed", "new"), down("new", "entered"), down("entered", "primary"), down("primary", "sens"),
    right("ident", "dups"), right("screened", "notft"), right("sought", "triage"), right("assessed", "exft"),
    # verification: removed to the right, moved to the left
    seg(e("entered")$x, split_y, e("removed")$l, split_y),
    seg(e("entered")$x, split_y, e("moved")$r, split_y),
    # feasibility screen into the verification box
    seg(e("prelim")$x - 8, e("prelim")$b, e("prelim")$x - 8, e("entered")$y, arrow = FALSE),
    seg(e("prelim")$x - 8, e("entered")$y, e("entered")$l, e("entered")$y),
    # moved studies and inclusive additions into the sensitivity pool
    seg(e("moved")$x, e("moved")$b, e("moved")$x, e("sens")$y, arrow = FALSE),
    seg(e("moved")$x, e("sens")$y, e("sens")$l, e("sens")$y),
    seg(e("added")$l, e("added")$y, e("sens")$r, e("sens")$y),
    # deferred records to the December rescreen, and its one addition
    seg(e("notft")$r, e("notft")$y, 101.5, e("notft")$y, arrow = FALSE, dashed = TRUE),
    seg(101.5, e("notft")$y, 101.5, e("rescreen")$y, arrow = FALSE, dashed = TRUE),
    seg(101.5, e("rescreen")$y, e("rescreen")$r, e("rescreen")$y, dashed = TRUE),
    seg(e("rescreen")$r, e("rescreen")$y - 5, 101.5, e("rescreen")$y - 5, arrow = FALSE, dashed = TRUE),
    seg(101.5, e("rescreen")$y - 5, 101.5, e("added")$y, arrow = FALSE, dashed = TRUE),
    seg(101.5, e("added")$y, e("added")$r, e("added")$y, dashed = TRUE)
  )
  arw <- grid::arrow(length = grid::unit(1.8, "mm"), type = "closed")
  layer <- function(d, ...) if (nrow(d)) ggplot2::geom_segment(
    data = d, ggplot2::aes(x = x, y = y, xend = xend, yend = yend), linewidth = 0.35, ...)
  ggplot2::ggplot() +
    layer(s[!s$arrow & !s$dashed, ]) +
    layer(s[!s$arrow & s$dashed, ], linetype = "22") +
    layer(s[s$arrow & !s$dashed, ], arrow = arw, arrow.fill = "black") +
    layer(s[s$arrow & s$dashed, ], linetype = "22") +
    # solid arrowheads for the dashed connectors (they all end pointing left)
    layer(transform(s[s$arrow & s$dashed, ], x = xend + 0.1), arrow = arw, arrow.fill = "black") +
    ggplot2::geom_rect(data = b, ggplot2::aes(xmin = x - w / 2, xmax = x + w / 2, ymin = y - h / 2,
                                              ymax = y + h / 2, fill = fill),
                       colour = "black", linewidth = 0.35) +
    ggplot2::geom_text(data = b, ggplot2::aes(x = x, y = y, label = label), size = text_size,
                       lineheight = 0.95, family = "Helvetica") +
    ggplot2::scale_fill_identity() +
    ggplot2::coord_cartesian(xlim = c(0, 103), ylim = c(5, 149), expand = FALSE) +
    ggplot2::theme_void()
}

#' Render the flow diagram and write it everywhere the Quarto documents read it.
#'
#' `index.qmd` loads PRISMA_v4_prisma2020.png from the project root and
#' `notebooks/methods.qmd` loads PRISMA_v4_prisma2020.svg from notebooks/, so
#' both copies are written here. Writing them from one place avoids the stale
#' copies recorded in DECISIONS.md. Set `copy_png_to` and `copy_svg_to` to NULL
#' to write a preview into `out_dir` only.
make_prisma_flow <- function(stem = "PRISMA_v4_prisma2020",
                             out_dir = "data",
                             copy_png_to = ".",
                             copy_svg_to = "notebooks",
                             width = 8.5, height = 11.3,
                             png_width = 2600) {
  plot <- flow_plot()
  dir.create(out_dir, showWarnings = FALSE, recursive = TRUE)
  base <- file.path(out_dir, stem)
  # 2,600 px across the page is about 300 dpi at 8.5 in. SVG and PDF are vector.
  ggplot2::ggsave(paste0(base, ".png"), plot, width = width, height = height,
                  dpi = png_width / width, bg = "white")
  ggplot2::ggsave(paste0(base, ".pdf"), plot, width = width, height = height, device = grDevices::cairo_pdf)
  ggplot2::ggsave(paste0(base, ".svg"), plot, width = width, height = height, device = grDevices::svg)

  if (!is.null(copy_png_to))
    file.copy(paste0(base, ".png"), file.path(copy_png_to, paste0(stem, ".png")),
              overwrite = TRUE)
  if (!is.null(copy_svg_to) && dir.exists(copy_svg_to))
    file.copy(paste0(base, ".svg"), file.path(copy_svg_to, paste0(stem, ".svg")),
              overwrite = TRUE)

  invisible(plot)
}

if (sys.nframe() == 0 || identical(Sys.getenv("MAKE_PRISMA"), "1")) make_prisma_flow()
