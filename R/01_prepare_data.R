#' Prepare analysis-ready effect-size table from the v4 workbook.
#'
#' Reads TTP_MetaAnalysis_Extraction_Complete_v4.xlsx, joins the four extraction
#' tables, computes per-study log-OR + variance via metafor::escalc(), and
#' returns one tidy tibble per outcome family (mortality, persistent_bacteremia,
#' microbiological_clearance, relapse).
#'
#' Run from the project root:
#'   source("R/01_prepare_data.R")
#'   tbl_es_all <- prepare_effect_sizes(
#'     "data/TTP_MetaAnalysis_Extraction_Complete_v4.xlsx",
#'     include_inclusive_pool = FALSE
#'   )
#'
#' @param xlsx_path Path to v4 workbook.
#' @param include_inclusive_pool If FALSE (default), drops rows whose
#'   study.notes contain "[INCLUSIVE_ONLY]" — yielding the n=100 strict pool.
#'   If TRUE, keeps all 141 studies for sensitivity analysis.
#' @param drop_contaminated_ttp If TRUE, drops rows whose notes contain
#'   "[CONTAMINATED_TTP]" — TTP used as part of the CRBSI case definition
#'   rather than a freely measured prognostic variable.

suppressPackageStartupMessages({
  library(dplyr)
  library(tidyr)
  library(readxl)
  library(stringr)
  library(metafor)
  library(purrr)
})

# Read a sheet, forcing the named columns to logical and guessing the rest.
read_sheet_logical <- function(path, sheet, logical_cols) {
  nms <- names(readxl::read_excel(path, sheet = sheet, n_max = 0))
  stopifnot(all(logical_cols %in% nms))
  readxl::read_excel(path, sheet = sheet,
                     col_types = ifelse(nms %in% logical_cols, "logical", "guess"))
}

prepare_effect_sizes <- function(xlsx_path,
                                 include_inclusive_pool = FALSE,
                                 drop_contaminated_ttp = TRUE) {
  stopifnot(file.exists(xlsx_path))

  # single_center and adjusted hold TRUE/FALSE cells; reading them as logical avoids one
  # "Coercing boolean to numeric" warning per cell (readxl otherwise guesses numeric).
  tbl_study      <- read_sheet_logical(xlsx_path, "tbl_study", "single_center")
  tbl_population <- readxl::read_excel(xlsx_path, sheet = "tbl_population")
  tbl_ttp        <- readxl::read_excel(xlsx_path, sheet = "tbl_ttp")
  tbl_outcomes   <- read_sheet_logical(xlsx_path, "tbl_outcomes", "adjusted")

  # ---- Repair missing arm_id ----
  # Outcome (and TTP) rows with a blank arm_id cannot be joined to tbl_population / tbl_ttp, which
  # silently left their pathogen class and cutpoint missing. Where a study has exactly one
  # population arm, a blank arm_id can only mean that arm.
  single_arm <- tbl_population |>
    group_by(study_id) |>
    filter(n() == 1) |>
    ungroup() |>
    select(study_id, .only_arm = arm_id)
  fill_arm <- function(tbl) {
    tbl |>
      left_join(single_arm, by = "study_id") |>
      mutate(arm_id = coalesce(as.character(arm_id), as.character(.only_arm))) |>
      select(-.only_arm)
  }
  n_blank_arm <- sum(is.na(tbl_outcomes$arm_id))
  tbl_outcomes <- fill_arm(tbl_outcomes)
  tbl_ttp      <- fill_arm(tbl_ttp)
  message(sprintf("arm_id: %d blank outcome rows, %d still blank after repair",
                  n_blank_arm, sum(is.na(tbl_outcomes$arm_id))))

  # ---- Filter to chosen analysis pool ----
  inclusive_ids <- tbl_study |>
    filter(str_detect(coalesce(notes, ""), fixed("[INCLUSIVE_ONLY]"))) |>
    pull(study_id)

  contaminated_ids <- tbl_study |>
    filter(str_detect(coalesce(notes, ""), fixed("[CONTAMINATED_TTP]"))) |>
    pull(study_id)

  # Studies removed or reclassified after inclusion (2026-12-11, see DECISIONS.md).
  # Flags in tbl_study$notes:
  #   [EXCLUDED: reason]          not eligible; dropped from every pool
  #   [COMPANION_OF: study_id]    second report of a cohort that is already included and
  #                               contributes no effect size; dropped from the study count
  #   [STRATUM_ONLY_OF: study_id] subset of an included cohort; counted as a study, but its
  #                               effect sizes enter pathogen-stratified models only, so that
  #                               no patient is counted twice in a model (see es_for_outcome)
  flag_m  <- str_match(coalesce(tbl_study$notes, ""), "\\[(EXCLUDED|COMPANION_OF): *([^\\]]*)\\]")
  removed <- tibble(study_id = tbl_study$study_id, flag = flag_m[, 2], detail = flag_m[, 3]) |>
    filter(!is.na(flag))
  stratum_only_ids <- tbl_study$study_id[
    str_detect(coalesce(tbl_study$notes, ""), fixed("[STRATUM_ONLY_OF:"))]

  if (!include_inclusive_pool) {
    keep_ids <- setdiff(tbl_study$study_id, inclusive_ids)
  } else {
    keep_ids <- tbl_study$study_id
  }
  if (drop_contaminated_ttp) {
    keep_ids <- setdiff(keep_ids, contaminated_ids)
  }
  keep_ids <- setdiff(keep_ids, removed$study_id)

  tbl_study      <- tbl_study      |> filter(study_id %in% keep_ids)
  tbl_population <- tbl_population |> filter(study_id %in% keep_ids)
  tbl_ttp        <- tbl_ttp        |> filter(study_id %in% keep_ids)
  tbl_outcomes   <- tbl_outcomes   |> filter(study_id %in% keep_ids)

  message(sprintf("Pool: %d studies (inclusive_pool=%s, drop_contaminated=%s)",
                  length(keep_ids), include_inclusive_pool, drop_contaminated_ttp))

  # ---- Effect-size computation ----
  # Strategy by row, in order of preference:
  #   (a) If 2x2 counts available (events_short_ttp, n_short_ttp, events_long_ttp, n_long_ttp) → escalc OR
  #   (b) Else if effect_estimate + ci_lower + ci_upper reported → back-calculate log-OR/HR/RR and SE
  #   (c) Else if or_per_hour + CI reported (continuous) → per-hour log-OR; not pooled with (a)/(b) directly
  #   (d) Else if beta_per_hour + se_beta → continuous

  # Outcome rows flagged [NOT_POOLED: reason] in their notes stay in the workbook but give no
  # effect size (estimate is not for TTP, not for a review outcome, or duplicates another row).
  tbl_es <- tbl_outcomes |>
    filter(!str_detect(coalesce(as.character(notes), ""), fixed("[NOT_POOLED"))) |>
    # An outcome arm that has no row of its own in tbl_population (e.g. an arm named after the
    # outcome) takes the population and TTP data of the study's only arm, if it has just one.
    left_join(single_arm, by = "study_id") |>
    mutate(.arm_join = if_else(
      paste(study_id, arm_id) %in% paste(tbl_population$study_id, tbl_population$arm_id),
      as.character(arm_id), coalesce(as.character(.only_arm), as.character(arm_id)))) |>
    select(-.only_arm) |>
    left_join(select(tbl_population, study_id, .arm_join = arm_id, pathogen_class,
                     pathogen_species, infection_source, pct_appropriate_empiric,
                     blood_culture_system, source_control),
              by = c("study_id", ".arm_join")) |>
    left_join(select(tbl_ttp, study_id, .arm_join = arm_id, ttp_reporting, ttp_cutpoint_hours,
                     ttp_cutpoint_basis),
              by = c("study_id", ".arm_join")) |>
    select(-.arm_join) |>
    left_join(select(tbl_study, study_id, pub_year, study_design, rob_overall),
              by = "study_id")

  # ---- (a) 2x2 escalc -------------------------------------------------------
  es_2x2 <- tbl_es |>
    filter(!is.na(events_short_ttp), !is.na(n_short_ttp),
           !is.na(events_long_ttp), !is.na(n_long_ttp),
           n_short_ttp > 0, n_long_ttp > 0) |>
    mutate(
      ai = events_short_ttp, n1i = n_short_ttp,
      ci = events_long_ttp,  n2i = n_long_ttp
    ) |>
    {\(df) {
      e <- metafor::escalc(measure = "OR", ai = df$ai, bi = df$n1i - df$ai,
                            ci = df$ci, di = df$n2i - df$ci,
                            add = 0.5, to = "only0")
      df$yi  <- as.numeric(e$yi)
      df$vi  <- as.numeric(e$vi)
      df$sei <- sqrt(df$vi)
      df$es_source <- "two_by_two"
      df
    }}()

  # ---- (b) Reported OR/HR/RR with CI ---------------------------------------
  es_reported <- tbl_es |>
    anti_join(es_2x2, by = c("study_id", "arm_id", "outcome_type", "outcome_timepoint_days")) |>
    filter(!is.na(effect_estimate), !is.na(ci_lower), !is.na(ci_upper),
           effect_estimate > 0, ci_lower > 0, ci_upper > 0,
           effect_measure %in% c("OR", "HR", "RR", "IRR")) |>
    mutate(
      yi = log(effect_estimate),
      sei = (log(ci_upper) - log(ci_lower)) / (2 * qnorm(0.975)),
      vi = sei^2,
      es_source = if_else(adjusted == TRUE, "reported_adjusted", "reported_unadjusted")
    )

  # ---- (c) Continuous TTP: per-hour OR or beta -----------------------------
  es_continuous <- tbl_es |>
    anti_join(es_2x2,      by = c("study_id", "arm_id", "outcome_type", "outcome_timepoint_days")) |>
    anti_join(es_reported, by = c("study_id", "arm_id", "outcome_type", "outcome_timepoint_days")) |>
    filter((!is.na(beta_per_hour) & !is.na(se_beta)) |
           (!is.na(or_per_hour)  & !is.na(or_per_hour_ci_low) & !is.na(or_per_hour_ci_high))) |>
    mutate(
      yi = if_else(!is.na(beta_per_hour),
                   beta_per_hour,
                   log(or_per_hour)),
      sei = if_else(!is.na(se_beta),
                    se_beta,
                    (log(or_per_hour_ci_high) - log(or_per_hour_ci_low)) / (2 * qnorm(0.975))),
      vi = sei^2,
      es_source = "continuous_per_hour"
    )

  out <- bind_rows(es_2x2, es_reported, es_continuous) |>
    mutate(
      organism_saureus = str_detect(coalesce(pathogen_species, ""),
                                    regex("S\\. aureus|staphylococcus aureus", ignore_case = TRUE)),
      es_id = row_number()
    ) |>
    relocate(es_id, study_id, arm_id, outcome_type, outcome_timepoint_days,
             yi, vi, sei, es_source)

  out$stratum_only <- out$study_id %in% stratum_only_ids

  attr(out, "n_studies") <- length(keep_ids)
  attr(out, "removed") <- removed
  attr(out, "tbl_study") <- tbl_study
  attr(out, "tbl_population") <- tbl_population
  attr(out, "tbl_ttp") <- tbl_ttp
  attr(out, "tbl_outcomes") <- tbl_outcomes

  out
}

# Convenience: filter for one outcome family
# Outcome definitions extracted as persistent_bacteremia that are not persistent bacteremia.
# Decisions of 2026-12-10 (see DECISIONS.md): infective endocarditis is outside the review's
# outcome set, and so are imaging-confirmed vascular infection (Lin2018), failure of line
# retention (Thorburn2025; its duration-of-positivity row is kept) and the composite of
# 30-day mortality or secondary foci (Choi2012). These rows stay in the extraction workbook
# but are not pooled.
ENDOCARDITIS_DEF_REGEX <- "endocarditis|infective endo|\\bIE\\b|valve"
OTHER_NON_PB_DEF_REGEX <- "vascular infection|^failure of line retention|mortality_or_secondary_foci"
NON_PB_DEF_REGEX <- paste(ENDOCARDITIS_DEF_REGEX, OTHER_NON_PB_DEF_REGEX, sep = "|")

es_for_outcome <- function(es, outcome, drop_non_pb = TRUE) {
  out <- es |> dplyr::filter(outcome_type == outcome)
  if (drop_non_pb && outcome == "persistent_bacteremia" &&
      "outcome_definition" %in% names(out)) {
    not_pb <- grepl(NON_PB_DEF_REGEX, out$outcome_definition,
                    ignore.case = TRUE, perl = TRUE)
    out <- out |> dplyr::filter(!not_pb)
  }
  # Effect sizes from a subset of an included cohort are held back from the pooled set and
  # carried in an attribute; es_strata() adds them back for pathogen-stratified models.
  if (!"stratum_only" %in% names(out)) out$stratum_only <- FALSE
  # Estimates per hour (or other unit) of TTP are not on the scale of a short-versus-long
  # contrast and are not pooled with them; they are carried in the "per_unit" attribute.
  per_unit <- out |> dplyr::filter(es_source == "continuous_per_hour")
  out  <- out |> dplyr::filter(es_source != "continuous_per_hour")
  held <- out |> dplyr::filter(stratum_only)
  out  <- out |> dplyr::filter(!stratum_only)
  attr(out, "stratum_only") <- held
  attr(out, "per_unit") <- per_unit
  out
}

# Data for pathogen-stratified models: the pooled set plus the effect sizes held back as
# subsets of an included cohort (e.g. the S. aureus subset of a population-based cohort).
# Must be called on the direct result of es_for_outcome().
es_strata <- function(es) {
  held <- attr(es, "stratum_only")
  if (is.null(held)) stop("es_strata() needs the direct result of es_for_outcome()")
  dplyr::bind_rows(es, held)
}

# Posterior probability as text; a probability that rounds to 100% is reported as ">99.9%".
fmt_prob <- function(p) ifelse(p > 0.999, ">99.9%", sprintf("%.1f%%", p * 100))
