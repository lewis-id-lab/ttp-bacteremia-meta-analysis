suppressMessages({source("R/01_prepare_data.R"); source("R/02_fit_models.R")})
x <- "data/TTP_MetaAnalysis_Extraction_Complete_v4.xlsx"
es <- suppressMessages(prepare_effect_sizes(x)); m <- es_for_outcome(es, "mortality")
z <- m[m$study_id == "Zouggari2022", c("study_id","yi","sei","es_source")]; z$OR <- exp(z$yi); print(as.data.frame(z))
for (f in c("fit_base","fit_gram_neg","fit_gram_pos")) {
  fit <- readRDS(file.path("_brms_cache/primary", paste0(f, ".rds"))); p <- pooled_summary(fit)
  zz <- fit$data[fit$data$study_id == "Zouggari2022", ]
  cat(f, sprintf("OR %.2f (%.2f to %.2f)", p$median_OR, p$ci_OR[1], p$ci_OR[2]), " k=", nrow(fit$data), " Zouggari yi in fit:", if (nrow(zz)) round(zz$yi, 3) else NA, " file time:", format(file.mtime(file.path("_brms_cache/primary", paste0(f, ".rds")))), "\n")
}
