#!/bin/zsh -l
cd /Users/russelllewis/ttp_meta_manuscript || exit 1
echo "START $(date)"
Rscript -e 'source("R/build_appendix_docx.R")' || { echo "APPENDIX FAILED"; exit 1; }
./submit_joi.sh || { echo "SUBMIT FAILED"; exit 1; }
echo "ALL DONE $(date)"
