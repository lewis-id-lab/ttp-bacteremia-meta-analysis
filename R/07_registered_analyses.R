#' Analyses registered in PROSPERO (CRD420261398553) that the manuscript did not report:
#' leave-one-study-out, cumulative by publication year, exclusion of influential effect sizes,
#' and step-function selection models (frequentist with one and two cutpoints; Bayesian with a
#' Uniform(0, 1) and a Beta(2, 5) prior on the relative publication probability delta).
#' The record does not give the p-value cutpoints. Those used here are one-sided p = 0.025, and
#' p = 0.025 and 0.5, in the direction OR > 1.
#' Primary pool, mortality. Same model and priors as fit_base.
#' Usage: Rscript R/07_registered_analyses.R   (writes verification/registered_*.csv)
suppressPackageStartupMessages({library(tidyverse); library(metafor); library(brms); library(posterior); library(cmdstanr)})
source("R/01_prepare_data.R"); source("R/02_fit_models.R")
es <- prepare_effect_sizes("data/TTP_MetaAnalysis_Extraction_Complete_v4.xlsx",
        include_inclusive_pool = FALSE, drop_contaminated_ttp = TRUE) |> es_for_outcome("mortality") |> ungroup()
stopifnot(all(is.finite(es$yi)), !anyNA(es$pub_year))
message(nrow(es), " effect sizes, ", n_distinct(es$study_id), " studies")

refit <- function(d) do.call(brm, c(list(formula = bf(yi | se(sei) ~ 1 + (1 | study_id)),
  data = as.data.frame(d[c("yi", "sei", "study_id")]), prior = c(.prior_intercept, .prior_tau)), .brms_defaults(1)))
sm <- function(f, d, analysis, label) {
  x <- exp(as_draws_df(f)$b_Intercept); np <- nuts_params(f)
  row <- tibble(analysis, label, k = nrow(d), studies = n_distinct(d$study_id), or = median(x),
    lo = quantile(x, .025), hi = quantile(x, .975), rhat = max(rhat(f), na.rm = TRUE),
    divergent = sum(np$Value[np$Parameter == "divergent__"]))
  cat(sprintf("RES %s | %s | k=%d s=%d | %.2f (%.2f to %.2f) | rhat %.4f div %d\n", analysis, label,
    row$k, row$studies, row$or, row$lo, row$hi, row$rhat, row$divergent)); row }

out <- list(sm(refit(es), es, "primary", "All"))

# Exclusion of influential effect sizes (metafor influence diagnostics, REML model)
rma0 <- metafor::rma(yi = yi, sei = sei, data = es, method = "REML")
inf  <- influence(rma0)
es$infl <- inf$is.infl; es$rstud <- rstudent(rma0)$z
flag <- es |> transmute(study_id, arm_id, or = exp(yi), sei, infl, rstudent = rstud) |> filter(infl | abs(rstudent) > 1.96)
print(as.data.frame(flag)); write_csv(flag, "verification/registered_influence_flags.csv")
d1 <- filter(es, !infl);                       if (nrow(d1) < nrow(es)) out <- c(out, list(sm(refit(d1), d1, "outliers", "Without influential effect sizes")))
d2 <- filter(es, !infl, abs(rstud) <= 1.96);   if (nrow(d2) < nrow(d1)) out <- c(out, list(sm(refit(d2), d2, "outliers", "Also without |studentized residual| > 1.96")))

# Step-function selection models. Effect sizes are treated as independent, as for trim-and-fill.
stan_code <- "
data { int<lower=1> K; vector[K] y; vector<lower=0>[K] se; int<lower=0,upper=1> sel; real<lower=0> a; real<lower=0> b; }
parameters { real mu; real<lower=0> tau; real<lower=0,upper=1> delta; }
model {
  mu ~ normal(0, 1); tau ~ cauchy(0, 0.5); delta ~ beta(a, b);
  for (i in 1:K) {
    real s = sqrt(square(tau) + square(se[i])); real c = 1.959964 * se[i];
    target += normal_lpdf(y[i] | mu, s);
    if (sel == 1) {
      if (y[i] < c) target += log(delta);
      target += -log_mix(delta, 0, normal_lccdf(c | mu, s));
    }
  }
}"
mod <- cmdstan_model(write_stan_file(stan_code))
bsel <- function(d, sel, a, b) {
  f <- mod$sample(list(K = nrow(d), y = d$yi, se = d$sei, sel = sel, a = a, b = b), seed = 1, chains = 4,
    parallel_chains = 4, iter_warmup = 1000, iter_sampling = 3000, adapt_delta = .99, refresh = 0, show_messages = FALSE)
  z <- f$draws(format = "df"); q <- quantile(exp(z$mu), c(.5, .025, .975)); dl <- quantile(z$delta, c(.5, .025, .975))
  tibble(or = q[1], lo = q[2], hi = q[3], delta = if (sel) sprintf("%.2f (%.2f to %.2f)", dl[1], dl[2], dl[3]) else "",
    rhat = max(f$summary()$rhat), divergent = sum(f$diagnostic_summary(quiet = TRUE)$num_divergent)) }
fsel <- function(d, steps) {
  m <- metafor::rma(yi = yi, sei = sei, data = d, method = "ML")
  s <- metafor::selmodel(m, type = "stepfun", alternative = "greater", steps = steps)
  print(s)
  tibble(or = exp(s$beta[1]), lo = exp(s$ci.lb), hi = exp(s$ci.ub),
    delta = paste(sprintf("%.2f (%.2f to %.2f)", s$delta[-1], s$ci.lb.delta[-1], s$ci.ub.delta[-1]), collapse = "; "), LRTp = s$LRTp) }
one <- es |> group_by(study_id) |> slice_min(sei, n = 1, with_ties = FALSE) |> ungroup()   # most precise per study
sel <- map_dfr(list("All effect sizes" = es, "One effect size per study" = one), \(d) {
  m <- metafor::rma(yi = yi, sei = sei, data = d, method = "ML")
  bind_rows(
    tibble(model = "Frequentist, no selection", or = exp(m$beta[1]), lo = exp(m$ci.lb), hi = exp(m$ci.ub)),
    bind_cols(model = "Frequentist, one cutpoint",  fsel(d, .025)),
    bind_cols(model = "Frequentist, two cutpoints", fsel(d, c(.025, .5))),
    bind_cols(model = "Bayesian, no selection", bsel(d, 0, 1, 1)),
    bind_cols(model = "Bayesian, delta Uniform(0, 1)", bsel(d, 1, 1, 1)),
    bind_cols(model = "Bayesian, delta Beta(2, 5)", bsel(d, 1, 2, 5))) |>
    mutate(k = nrow(d), significant = sum(d$yi / d$sei > 1.959964), negative = sum(d$yi < 0)) }, .id = "data")
write_csv(sel, "verification/registered_selection_models.csv"); print(as.data.frame(sel), digits = 3)

# Cumulative by publication year
for (y in sort(unique(es$pub_year))) { d <- filter(es, pub_year <= y)
  if (n_distinct(d$study_id) >= 3) out <- c(out, list(sm(refit(d), d, "cumulative", paste("Up to", y)))) }

# Leave one study out
for (s in sort(unique(es$study_id))) { d <- filter(es, study_id != s); out <- c(out, list(sm(refit(d), d, "leave_one_out", s))) }
write_csv(bind_rows(out), "verification/registered_refits.csv")
cat("DONE\n")
