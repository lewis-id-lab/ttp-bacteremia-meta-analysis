#!/usr/bin/env bash
# Build the Journal of Infection submission package from this Quarto manuscript.
#   ./submit_joi.sh
# Output: joi-submission/ with the manuscript, highlights, figures, supplement and compliance report.
set -euo pipefail
cd "$(dirname "$0")"

OUT="joi-submission"
SRC="_manuscript"

quarto render --profile joi --to joi-docx

mkdir -p "$OUT"
cp "$SRC/index.docx" "$OUT/Manuscript.docx"
cp "$SRC/index-joi-report.md" "$OUT/Compliance_report.md"

if [ -f "$SRC/index-highlights.docx" ]; then
  cp "$SRC/index-highlights.docx" "$OUT/Highlights.docx"
else
  echo "WARNING: no highlights file (add a 'highlights:' list to the YAML header of index.qmd)." >&2
fi

if [ -d "$SRC/index-figures" ]; then
  cp "$SRC"/index-figures/* "$OUT"/
fi
# Replace the embedded copies of Figures 2 to 5 with 600 dpi versions
Rscript R/export_joi_figures.R "$OUT"

# Supplementary appendix: built separately by R/build_appendix_docx.R
if [ -f "downloads/appendix.docx" ]; then
  if [ "appendix.qmd" -nt "downloads/appendix.docx" ]; then
    echo "WARNING: appendix.qmd is newer than downloads/appendix.docx; rebuild it (Rscript R/build_appendix_docx.R) and run this script again." >&2
  fi
  cp "downloads/appendix.docx" "$OUT/Supplementary_material.docx"
  [ -f "downloads/appendix.pdf" ] && cp "downloads/appendix.pdf" "$OUT/Supplementary_material.pdf"
fi

echo
echo "Submission files in $OUT/:"
ls -1 "$OUT"
echo
sed -n '/^## Needs your attention/,/^## Applied/p' "$OUT/Compliance_report.md" | sed '$d'
