#!/usr/bin/env bash
# Repeat the whole analysis after a change to the study selection or the extraction workbook.
#
#   1. Enter the extraction of any new study in data/TTP_MetaAnalysis_Extraction_Complete_v4.xlsx
#   2. Edit data/study_selection.csv (one row per study: primary, inclusive or excluded)
#   3. R/rerun_analysis.sh
#
# The committed workbook and the current fits are first archived under
# _brms_cache/_archive_<date-time>/ (not in the repository).
# Figure 1 is redrawn from data/prisma_counts.csv, which must agree with the selection.
# While the final counts are awaited, SKIP_FIGURE1=1 R/rerun_analysis.sh leaves the figure as it is.
# Not rebuilt here: the journal package (submit_joi.sh).
set -euo pipefail
cd "$(dirname "$0")/.."
WB=data/TTP_MetaAnalysis_Extraction_Complete_v4.xlsx

ID="$(date +%Y-%m-%d_%H%M%S)"
ARCHIVE="_brms_cache/_archive_$ID"
mkdir -p "$ARCHIVE"
cp -a _brms_cache/primary _brms_cache/sensitivity "$ARCHIVE/"
git show "HEAD:$WB" > "$ARCHIVE/$(basename "$WB")"

uv run --quiet --with openpyxl python R/apply_selection.py
if [ "${SKIP_FIGURE1:-0}" = 1 ]; then
  echo "Figure 1 not redrawn (SKIP_FIGURE1=1)."
else
  MAKE_PRISMA=1 Rscript R/04_prisma_flow.R
fi

# Quarto re-executes a document only when its source changes, so stamp each one with a hash of
# the data and code (same rule as joi-submission/run_refit.sh).
STAMP=$(cat "$WB" R/*.R | sha1sum | cut -c1-12)
for f in notebooks/{mortality-analysis,subgroups,clinical_failure,rob,methods}.qmd index.qmd; do
  sed -i "s/<!-- data-stamp: [0-9a-f]* -->/<!-- data-stamp: $STAMP -->/" "$f"
done

# The analysis notebooks create the fits that index.qmd reads.
quarto render notebooks/mortality-analysis.qmd --to html
quarto render
Rscript -e 'source("R/build_appendix_docx.R")'
Rscript R/compare_results.R "$ARCHIVE" "verification/results_before_after_$ID.csv"
