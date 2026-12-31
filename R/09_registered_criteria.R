#' Primary mortality analysis under the originally registered eligibility criteria: without the studies
#' restricted to candidemia and the cohorts that may include patients under 18. Takahashi 2022 is not
#' added back (start of timing not checked). Results of 2026-12-30: 2.68 (2.15 to 3.42), 39 effect
#' sizes, 28 studies; Gram-negative 3.15 (2.50 to 4.04); Gram-positive 2.07 (1.26 to 3.16).
suppressPackageStartupMessages({library(tidyverse); library(brms); library(posterior)})
source("R/01_prepare_data.R"); source("R/02_fit_models.R")
es <- suppressMessages(prepare_effect_sizes("data/TTP_MetaAnalysis_Extraction_Complete_v4.xlsx",include_inclusive_pool=FALSE,drop_contaminated_ttp=TRUE)) |> es_for_outcome("mortality") |> ungroup()
refit <- function(d) do.call(brm, c(list(formula = bf(yi | se(sei) ~ 1 + (1 | study_id)), data = as.data.frame(d[c("yi","sei","study_id")]), prior = c(.prior_intercept,.prior_tau)), .brms_defaults(1)))
drop <- c("Balaji2024","Kim2013","Nunes2013","Sachu2024","MartinGutierrez2017","Prinsloo2023","Kim2010")
print(intersect(drop, es$study_id)); a <- filter(es, !study_id %in% drop)
out <- list()
for (g in c("all","gram_negative","gram_positive")) for (w in c("now","registered")) { d <- if (w=="now") es else a; if (g!="all") d <- filter(d, pathogen_class %in% g)
 f <- refit(d); x <- exp(as_draws_df(f)$b_Intercept); cat(sprintf("RES %s %s k=%d s=%d %.2f (%.2f to %.2f) rhat %.3f\n",g,w,nrow(d),n_distinct(d$study_id),median(x),quantile(x,.025),quantile(x,.975),max(rhat(f))))
 out[[length(out)+1]] <- data.frame(criteria=c(now="current",registered="registered")[[w]],group=g,k=nrow(d),studies=n_distinct(d$study_id),or=median(x),lo=quantile(x,.025),hi=quantile(x,.975),row.names=NULL) }
write.csv(do.call(rbind,out),"verification/registered_criteria.csv",row.names=FALSE)
