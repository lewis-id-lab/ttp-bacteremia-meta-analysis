#' Main results before and after a change to the study selection.
#'
#'   Rscript R/compare_results.R [archive folder] [output csv]
#'
#' The archive folder holds the earlier workbook and the earlier fits (primary/, sensitivity/),
#' as saved by R/rerun_analysis.sh.
args    <- commandArgs(trailingOnly = TRUE)
archive <- if (length(args) >= 1) args[1] else "_brms_cache/_archive_before_2026-12-23"
out     <- if (length(args) >= 2) args[2] else "verification/results_before_after_2026-12-23.csv"
source("R/01_prepare_data.R"); source("R/02_fit_models.R")
wb  <- "TTP_MetaAnalysis_Extraction_Complete_v4.xlsx"
quiet <- function(x) suppressWarnings(suppressMessages(x))

collect <- function(xlsx, cache) {
  es  <- quiet(prepare_effect_sizes(xlsx)); m <- es_for_outcome(es, "mortality")
  inc <- quiet(prepare_effect_sizes(xlsx, include_inclusive_pool = TRUE)); mi <- es_for_outcome(inc, "mortality")
  f3  <- function(x) sprintf("%.2f (%.2f to %.2f)", x[1], x[2], x[3])
  fit <- function(name, dir = "primary") readRDS(file.path(cache, dir, paste0(name, ".rds")))
  # A fit must rest on the data in the workbook beside it
  for (d in list(list("primary", m), list("sensitivity", mi)))
    stopifnot(isTRUE(all.equal(sort(as.numeric(fit("fit_base", d[[1]])$data$yi)), sort(d[[2]]$yi))))
  or    <- function(name, dir = "primary") { p <- pooled_summary(fit(name, dir)); f3(c(p$median_OR, p$ci_OR)) }
  slope <- function(name, par = "b_cutpoint_c", tr = identity, d = "%.3f") {
    q <- quantile(tr(as_draws_df(fit(name))[[par]]), c(.5, .025, .975))
    sprintf(gsub("%.3f", d, "%.3f (%.3f to %.3f)", fixed = TRUE), q[1], q[2], q[3]) }
  b  <- pooled_summary(fit("fit_base"))
  r  <- metafor::rma(yi = yi, sei = sei, data = m, method = "REML"); tf <- metafor::trimfill(r)
  eg <- metafor::regtest(r, model = "lm")
  rob <- table(factor(attr(es, "tbl_study")$rob_overall, c("low", "moderate", "high")))
  c("Studies, primary pool" = attr(es, "n_studies"),
    "Studies, sensitivity pool" = attr(inc, "n_studies"),
    "Mortality, primary: studies / effect sizes" = paste(dplyr::n_distinct(m$study_id), "/", nrow(m)),
    "Mortality, sensitivity: studies / effect sizes" = paste(dplyr::n_distinct(mi$study_id), "/", nrow(mi)),
    "Risk of bias, primary: low / moderate / high" = paste(rob, collapse = " / "),
    "Pooled OR, primary (95% CrI)" = or("fit_base"),
    "Prediction interval" = sprintf("%.2f to %.2f", b$pi_OR[1], b$pi_OR[2]),
    "I2, median" = sprintf("%.0f%%", b$median_i2),
    "P(OR > 1)" = fmt_prob(b$p_harm),
    "Pooled OR, sensitivity" = or("fit_base", "sensitivity"),
    "Gram-negative OR" = or("fit_gram_neg"), "Gram-positive OR" = or("fit_gram_pos"),
    "Gram-positive / Gram-negative ratio" = slope("fit_metareg", "b_pathogen_classgram_positive", exp, "%.2f"),
    "Fungal OR" = or("fit_fungal"),
    "2x2-derived only OR" = or("fit_2x2"), "Reported estimates only OR" = or("fit_reported"),
    "Cutpoint slope, log OR per hour" = slope("fit_cutpoint"),
    "Cutpoint slope, <= 24 h" = slope("fit_cutpoint_le24"),
    "Cutpoint slope, Gram-negative" = slope("fit_gneg_cutpoint"),
    "Cutpoint slope, Gram-positive" = slope("fit_gpos_cutpoint"),
    "Egger test p" = format.pval(eg$pval, digits = 2, eps = 1e-4),
    "Trim-and-fill: OR, imputed" = paste0(f3(exp(c(tf$beta[1], tf$ci.lb, tf$ci.ub))), ", ", tf$k0))
}
before <- collect(file.path(archive, wb), archive)
after  <- collect(file.path("data", wb), "_brms_cache")
res <- data.frame(Result = names(after), Before = unname(before), After = unname(after))
write.csv(res, out, row.names = FALSE)
print(res, right = FALSE)

# Convergence of the new fits
for (f in list.files(c("_brms_cache/primary", "_brms_cache/sensitivity"), "[.]rds$", full.names = TRUE)) {
  x <- readRDS(f); np <- brms::nuts_params(x)
  div <- sum(np$Value[np$Parameter == "divergent__"]); rh <- max(brms::rhat(x), na.rm = TRUE)
  if (div > 0 || rh > 1.01) cat(sprintf("CHECK %s: %d divergent, max Rhat %.3f\n", f, div, rh))
}
