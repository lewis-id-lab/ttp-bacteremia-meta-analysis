suppressMessages({source("R/01_prepare_data.R")})
x <- "data/TTP_MetaAnalysis_Extraction_Complete_v4.xlsx"
es <- suppressMessages(suppressWarnings(prepare_effect_sizes(x)))
m <- es_for_outcome(es,"mortality")
ids <- unique(c(m$study_id, es_for_outcome(es,"persistent_bacteremia")$study_id, es_for_outcome(es,"microbiological_clearance")$study_id, attr(m,"stratum_only")$study_id))
keep <- unique(c(es$study_id, attr(es,"tbl_study")$study_id))
st <- attr(es,"tbl_study")
flag <- grepl("\\[(EXCLUDED|COMPANION_OF|INCLUSIVE_ONLY)", ifelse(is.na(st$notes),"",st$notes))
prim <- st$study_id[!flag]
writeLines(setdiff(prim, ids), "joi-submission/nopool_ids.txt")
cat(length(prim), length(setdiff(prim, ids)), "\n")
