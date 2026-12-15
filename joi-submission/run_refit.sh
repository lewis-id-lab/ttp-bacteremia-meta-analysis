#!/bin/zsh -l
# Re-execute everything after a change to the workbook or the R code, then rebuild the outputs.
cd /Users/russelllewis/ttp_meta_manuscript || exit 1
echo "START $(date)"

# freeze: auto re-executes a document only when its source text changes, so a change to the
# workbook or to R/*.R alone leaves stale frozen results (per output format). Stamp each document
# with a hash of the data and code so that such a change invalidates the freeze for all formats.
STAMP=$(cat data/TTP_MetaAnalysis_Extraction_Complete_v4.xlsx R/*.R | shasum | cut -c1-12)
for f in notebooks/mortality-analysis.qmd notebooks/subgroups.qmd notebooks/clinical_failure.qmd notebooks/rob.qmd notebooks/methods.qmd index.qmd; do
  if grep -q '^<!-- data-stamp: ' "$f"; then
    perl -pi -e "s/^<!-- data-stamp: .* -->\$/<!-- data-stamp: $STAMP -->/" "$f"
  else
    printf '\n<!-- data-stamp: %s -->\n' "$STAMP" >> "$f"
  fi
done
echo "data-stamp $STAMP"

echo "== PRISMA"; MAKE_PRISMA=1 Rscript R/04_prisma_flow.R || echo "PRISMA FAILED"
echo "== quarto render $(date)"; quarto render || { echo "RENDER FAILED $(date)"; exit 1; }
echo "== appendix $(date)"; Rscript -e 'source("R/build_appendix_docx.R")' || { echo "APPENDIX FAILED"; exit 1; }
echo "== submission $(date)"; ./submit_joi.sh || { echo "SUBMIT FAILED"; exit 1; }
echo "ALL DONE $(date)"
