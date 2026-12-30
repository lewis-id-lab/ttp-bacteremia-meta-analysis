#' Study flow diagram (Figure 1), drawn with ggplot2 from data/prisma_counts.csv.
#'
#' Rewritten 2026-12-23 for the final study selection. The counts are the "Counts" sheet of
#' TTP_PRISMA_2020_flow_v12.xlsx (project files, prisma_flow/). To update the figure, replace
#' the numbers in data/prisma_counts.csv and run
#'
#'   MAKE_PRISMA=1 Rscript R/04_prisma_flow.R
#'
#' check_counts() stops if the numbers do not add up, or if the pools differ from
#' data/study_selection.csv. Lines with an asterisk are items with incomplete records.
#' The earlier flow (57 + 43 studies, verification step) is in the git history.

read_counts <- function(path = "data/prisma_counts.csv") {
  d <- utils::read.csv(path, stringsAsFactors = FALSE)
  stats::setNames(as.list(d$n), d$item)
}

#' Count of one exclusion reason, found by the start of its name.
reason_n <- function(n, start, group = "excluded_full_text: ") {
  k <- names(n)[startsWith(names(n), paste0(group, start))]
  if (length(k) != 1) stop("Not exactly one reason starts with '", start, "'")
  n[[k]]
}

ft_reasons <- c(
  "Ineligible design" = "Ineligible design", "TTP not measured" = "TTP not measured",
  "No review outcome" = "No review outcome", "Pediatric, or adults not separable" = "Paediatric",
  "Not bloodstream infection" = "Not bloodstream", "TTP not timed from incubation, or not stated" = "TTP not from",
  "Follow-up or differential TTP only" = "Follow-up",
  "TTP only defined cases or contamination" = "TTP used only", "Mycobacterial" = "Mycobacterial",
  "Laboratory or simulated cultures" = "Laboratory",
  "Overlapping cohort or duplicate report" = "Overlapping",
  "TTP and outcome in different cohorts" = "TTP and outcome", "Not in English" = "Not English",
  "Other, recorded individually" = "Other", "Two reviewers gave different reasons" = "Two reviewers")
other_reasons <- c("Overlapping or duplicate" = "Overlapping", "No review outcome" = "No review",
                   "TTP not measured" = "TTP not", "Not in English" = "Not English")

check_counts <- function(n, selection = "data/study_selection.csv") {
  sum_of <- function(prefix) sum(unlist(n[startsWith(names(n), prefix)]))
  pool <- utils::read.csv(selection, stringsAsFactors = FALSE)$pool
  stopifnot(
    n$identified_total == n$identified_Embase + n$identified_Scopus + n$identified_PubMed_MEDLINE_ +
      n$identified_Web_of_Science_Core_Collection + n$identified_register,
    n$unique_reports == n$identified_total - n$duplicates_covidence - n$duplicates_ledger,
    n$screened == n$unique_reports - n$excluded_automation,
    n$screened == n$screened_two_human + n$screened_elicit_llm + n$screened_earlier_lists + n$screened_116 +
      n$screened_conference_restored,
    n$sought == n$screened - n$excluded_title_abstract,
    n$decision_pending == 0,
    n$assessed == n$sought - n$not_retrieved_download_failed - n$not_retrieved_no_assessment,
    n$included_reports_databases == n$assessed - n$excluded_full_text,
    n$excluded_full_text == sum_of("excluded_full_text: "),
    n$excluded_full_text == sum(vapply(ft_reasons, reason_n, numeric(1), n = n)),
    n$other_included == n$other_assessed - n$other_excluded,
    n$other_excluded == sum_of("other_excluded: "),
    n$studies_total == n$included_reports_databases + n$other_included,
    n$studies_total == n$studies_strict + n$studies_inclusive,
    n$studies_strict == sum(pool == "primary"),
    n$studies_inclusive == sum(pool == "inclusive")
  )
  invisible(TRUE)
}

fmt_n <- function(x) format(x, big.mark = ",", trim = TRUE)

#' Draw the flow diagram. Returns a ggplot object. Coordinates are inches, y downwards.
flow_plot <- function(n = read_counts(), font = "Helvetica") {
  check_counts(n)
  f <- function(k) fmt_n(n[[k]])
  lh <- 0.135; pad <- 0.07; open <- "black"
  A <- c(0.38, 2.05); B <- c(2.62, 2.5); D <- c(5.36, 1.76)   # left edge, width
  rects <- texts <- segs <- NULL

  # Lines starting "b:" are bold and "o:" are open items.
  box <- function(col, top, lines) {
    h <- lh * length(lines) + 2 * pad
    rects <<- rbind(rects, data.frame(x0 = col[1], x1 = col[1] + col[2], y0 = top, y1 = top + h, fill = "white"))
    kind <- ifelse(grepl("^[bo]:", lines), substr(lines, 1, 1), "")
    texts <<- rbind(texts, data.frame(
      x = col[1] + 0.07, y = top + pad + lh * (seq_along(lines) - 0.5), label = sub("^[bo]:", "", lines),
      face = ifelse(kind == "b", "bold", "plain"), col = ifelse(kind == "o", open, "black"), hjust = 0, angle = 0))
    list(l = col[1], r = col[1] + col[2], t = top, b = top + h)
  }
  label_box <- function(x0, x1, y0, y1, label, fill, angle = 0) {
    rects <<- rbind(rects, data.frame(x0 = x0, x1 = x1, y0 = y0, y1 = y1, fill = fill))
    texts <<- rbind(texts, data.frame(x = (x0 + x1) / 2, y = (y0 + y1) / 2, label = label, face = "bold",
                                      col = "black", hjust = 0.5, angle = angle))
  }
  seg <- function(x, y, xend, yend, arrow = TRUE)
    segs <<- rbind(segs, data.frame(x = x, y = y, xend = xend, yend = yend, arrow = arrow))

  label_box(0.38, 5.12, 0.08, 0.36, "Studies identified through databases and registers", "grey90")
  label_box(D[1], sum(D), 0.08, 0.36, "Other methods", "grey90")
  a1 <- box(A, 0.55, c(paste0("b:Records identified (n = ", f("identified_total"), ")"),
    paste("Embase", f("identified_Embase")), paste("Scopus", f("identified_Scopus")),
    paste("PubMed", f("identified_PubMed_MEDLINE_")),
    paste("Web of Science", f("identified_Web_of_Science_Core_Collection")),
    paste("Cochrane CENTRAL", f("identified_register"))))
  b1 <- box(B, 0.55, c("b:Removed before screening",
    paste0("Duplicates (n = ", fmt_n(n$duplicates_covidence + n$duplicates_ledger), "):"),
    paste0("   ", f("duplicates_covidence"), " by Covidence"),
    paste0("   ", f("duplicates_ledger"), " by matching DOI or title"),
    paste0("Keyword rule, automated (n = ", f("excluded_automation"), ")")))
  a2 <- box(A, 1.9, c(paste0("b:Reports screened (n = ", f("screened"), ")"),
    paste(f("screened_two_human"), "by two human reviewers"),
    paste(f("screened_elicit_llm"), "by Elicit and LLM triage"),
    paste(f("screened_earlier_lists"), "from earlier study lists"),
    paste(f("screened_116"), "by one human reviewer (RL)"),
    paste(f("screened_conference_restored"), "conference abstracts, by design")))
  b2 <- box(B, 1.9, paste0("b:Excluded on title or abstract (n = ", f("excluded_title_abstract"), ")"))
  a3 <- box(A, 3.18, paste0("b:Reports sought for retrieval (n = ", f("sought"), ")"))
  b3 <- box(B, 3.18, c(paste0(if (n$not_retrieved_no_assessment > 0) "b:Not retrieved or not assessed (n = " else "b:Not retrieved (n = ",
      fmt_n(n$not_retrieved_download_failed + n$not_retrieved_no_assessment), ")"),
    if (n$not_retrieved_no_assessment > 0) paste("Could not be retrieved", f("not_retrieved_download_failed")),
    if (n$not_retrieved_no_assessment > 0)
      paste0("o:No full-text assessment on file ", f("not_retrieved_no_assessment"), " *")))
  a4 <- box(A, 4.05, paste0("b:Reports assessed at full text (n = ", f("assessed"), ")"))
  is_open <- names(ft_reasons) == "Two reviewers gave different reasons"
  b4 <- box(B, 4.05, c(paste0("b:Excluded at full text (n = ", f("excluded_full_text"), ")"),
    paste0(ifelse(is_open, "o:", ""), names(ft_reasons), " ",
           vapply(ft_reasons, reason_n, numeric(1), n = n), ifelse(is_open, " *", ""))))
  inc <- box(c(0.38, 4.74), b4$b + 0.35, c(
    paste0("b:Included in review: ", f("studies_total"), " studies, one report each"),
    paste0("Primary pool: ", f("studies_strict"), " studies"),
    paste0("Inclusive only (added in the sensitivity pool): ", f("studies_inclusive"), " studies"),
    paste0("From databases ", f("included_reports_databases"), "; from other methods ", f("other_included"))))
  d1 <- box(D, 0.55, c("b:Earlier Elicit search", "o:Records identified and", "o:reports sought: totals", "o:not recorded *"))
  d2 <- box(D, 4.05, c(paste0("b:Reports assessed (n = ", f("other_assessed"), ")"),
    paste("From Elicit", f("other_from_elicit")),
    paste0("o:Source not on file ", f("other_source_unknown"), " *")))
  d3 <- box(D, 4.95, c(paste0("b:Excluded (n = ", f("other_excluded"), ")"),
    paste(names(other_reasons), vapply(other_reasons, reason_n, numeric(1), n = n, group = "other_excluded: "))))

  cx <- A[1] + A[2] / 2; dx <- D[1] + D[2] / 2
  seg(cx, a1$b, cx, a2$t); seg(cx, a2$b, cx, a3$t); seg(cx, a3$b, cx, a4$t); seg(cx, a4$b, cx, inc$t)
  seg(a1$r, 0.95, b1$l, 0.95)
  for (p in list(list(a2, b2), list(a3, b3), list(a4, b4))) {
    y <- p[[1]]$t + pad + lh / 2; seg(p[[1]]$r, y, p[[2]]$l, y)
  }
  seg(dx, d1$b, dx, d2$t); seg(dx, d2$b, dx, d3$t)
  my <- d2$t + 0.27; iy <- (inc$t + inc$b) / 2
  seg(d2$l, my, 5.24, my, FALSE); seg(5.24, my, 5.24, iy, FALSE); seg(5.24, iy, inc$r, iy)
  label_box(0.08, 0.28, a1$t, a1$b, "Identification", "#D6E4F0", 90)
  label_box(0.08, 0.28, a2$t, b4$b, "Screening", "#D6E4F0", 90)
  label_box(0.08, 0.28, inc$t, inc$b, "Included", "#D6E4F0", 90)
  texts <- rbind(texts, data.frame(x = 0.38, y = inc$b + c(0.16, 0.31),
    label = c("* The project records are incomplete or the two reviewers' reasons differ.",
              "LLM, large language model; TTP, time to positivity. After removal of duplicates, each report is counted once."),
    face = "plain", col = c(open, "black"), hjust = 0, angle = 0))

  arw <- grid::arrow(length = grid::unit(1.7, "mm"), type = "closed")
  aes <- ggplot2::aes
  ggplot2::ggplot() +
    ggplot2::geom_rect(data = rects, aes(xmin = x0, xmax = x1, ymin = y0, ymax = y1, fill = fill),
                       colour = "black", linewidth = 0.3) +
    ggplot2::geom_segment(data = segs[!segs$arrow, ], aes(x = x, y = y, xend = xend, yend = yend), linewidth = 0.3) +
    ggplot2::geom_segment(data = segs[segs$arrow, ], aes(x = x, y = y, xend = xend, yend = yend),
                          linewidth = 0.3, arrow = arw, arrow.fill = "black") +
    ggplot2::geom_text(data = texts, aes(x = x, y = y, label = label, fontface = face, colour = col,
                                         hjust = hjust, angle = angle), size = 2.45, family = font) +
    ggplot2::scale_fill_identity() + ggplot2::scale_colour_identity() +
    ggplot2::scale_y_reverse() +
    ggplot2::coord_cartesian(xlim = c(0, 7.2), ylim = c(inc$b + 0.42, 0), expand = FALSE) +
    ggplot2::theme_void()
}

#' Write the figure everywhere the Quarto documents read it: PRISMA_v4_prisma2020.png in the
#' project root (index.qmd) and PRISMA_v4_prisma2020.svg in notebooks/ (methods.qmd). Set
#' `copy_png_to` and `copy_svg_to` to NULL to write a preview into `out_dir` only.
make_prisma_flow <- function(stem = "PRISMA_v4_prisma2020", out_dir = "data",
                             copy_png_to = ".", copy_svg_to = "notebooks",
                             width = 7.2, height = 7.95, dpi = 360) {
  plot <- flow_plot()
  dir.create(out_dir, showWarnings = FALSE, recursive = TRUE)
  base <- file.path(out_dir, stem)
  ggplot2::ggsave(paste0(base, ".png"), plot, width = width, height = height, dpi = dpi, bg = "white")
  ggplot2::ggsave(paste0(base, ".pdf"), plot, width = width, height = height, device = grDevices::cairo_pdf)
  ggplot2::ggsave(paste0(base, ".svg"), plot, width = width, height = height, device = grDevices::svg)
  if (!is.null(copy_png_to))
    file.copy(paste0(base, ".png"), file.path(copy_png_to, paste0(stem, ".png")), overwrite = TRUE)
  if (!is.null(copy_svg_to) && dir.exists(copy_svg_to))
    file.copy(paste0(base, ".svg"), file.path(copy_svg_to, paste0(stem, ".svg")), overwrite = TRUE)
  invisible(plot)
}

if (sys.nframe() == 0 || identical(Sys.getenv("MAKE_PRISMA"), "1")) make_prisma_flow()
