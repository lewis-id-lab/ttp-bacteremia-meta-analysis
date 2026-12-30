#' GRADE summary of findings (index.qmd, @tbl-grade; appendix section 5.9).
#'
#' The ratings were drafted by a language model and accepted by R.E.L. and F.P. on 2026-12-30;
#' they are fixed here. The numbers are computed from the workbook and the cached fits.
#' Needs R/01_prepare_data.R and R/02_fit_models.R.

grade_ratings <- c(all = "Low", gram_negative = "Low", gram_positive = "Low",
                   fungal = "Very low", persistent = "Very low")

#' Counts and absolute risks for one group. Each study arm counts once, with its largest 2x2 table.
#' The risk with long TTP is the median over those tables.
grade_row <- function(d, fit) {
  u <- d |> dplyr::filter(es_source == "two_by_two") |>
    dplyr::group_by(study_id, arm_id) |> dplyr::slice_max(n1i + n2i, n = 1, with_ties = FALSE) |> dplyr::ungroup()
  p <- pooled_summary(fit); base <- median(u$ci / u$n2i)
  diff <- function(or) round(1000 * (or * base / (1 - base + or * base) - base))
  list(studies = dplyr::n_distinct(d$study_id), k = nrow(d), n22 = dplyr::n_distinct(u$study_id),
       n = sum(u$n1i + u$n2i), deaths = sum(u$ai + u$ci), or = p$median_OR, ci = unname(p$ci_OR),
       base = round(1000 * base), diff = diff(p$median_OR), diff_ci = diff(unname(p$ci_OR)), base_risk = base)
}

grade_rows <- function(es_mort, dir = "_brms_cache/primary") {
  g <- function(cls, f) grade_row(if (is.null(cls)) es_mort else dplyr::filter(es_mort, pathogen_class %in% cls),
                                  readRDS(file.path(dir, paste0(f, ".rds"))))
  list(all = g(NULL, "fit_base"), gram_negative = g("gram_negative", "fit_gram_neg"),
       gram_positive = g("gram_positive", "fit_gram_pos"), fungal = g("fungal", "fit_fungal"))
}

grade_table <- function(rows, es_pb) {
  more <- function(x) paste(abs(x), ifelse(x < 0, "fewer", "more"))
  one <- function(label, r, rating) data.frame(
    Outcome = label, a = sprintf("%d (%d)", r$studies, r$k),
    b = sprintf("%s (%s)", format(r$n, big.mark = ","), format(r$deaths, big.mark = ",")),
    c = sprintf("%.2f (%.2f to %.2f)", r$or, r$ci[1], r$ci[2]), d = as.character(r$base),
    e = if (r$diff_ci[1] < 0) sprintf("%s (%s to %s)", more(r$diff), more(r$diff_ci[1]), more(r$diff_ci[2]))
        else sprintf("%d more (%d to %d more)", r$diff, r$diff_ci[1], r$diff_ci[2]), f = rating)
  pb <- es_pb[order(-es_pb$yi), ]
  pb <- pb[!is.na(pb$yi), ]
  out <- rbind(
    one("Mortality, all pathogens", rows$all, grade_ratings[["all"]]),
    one("Mortality, Gram-negative", rows$gram_negative, grade_ratings[["gram_negative"]]),
    one("Mortality, Gram-positive", rows$gram_positive, grade_ratings[["gram_positive"]]),
    one("Mortality, fungal", rows$fungal, grade_ratings[["fungal"]]),
    data.frame(Outcome = "Persistent bacteremia", a = sprintf("%d (%d)", length(unique(pb$study_id)), nrow(pb)),
               b = "Not pooled", c = paste(sprintf("%.2f", exp(pb$yi)), collapse = ", "), d = "\u2013", e = "\u2013",
               f = grade_ratings[["persistent"]]))
  names(out) <- c("Outcome", "Studies (effect sizes)", "Patients (deaths)", "OR (95% CrI)",
                  "Risk with long TTP, per 1,000", "Difference with short TTP, per 1,000", "Certainty")
  out
}
