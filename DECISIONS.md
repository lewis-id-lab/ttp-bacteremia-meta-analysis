# Decision record

Dated entries, newest last. Earlier entries are not rewritten; corrections are added as new entries that point back.

## 2026-11-16: Full refit of brms models; RcppParallel pinned to 5.1.11

**What happened.** `index.qmd` stopped rendering: compiled rstan models failed to load (`symbol not found ... tbb::task_scheduler_init::initialize`). The R library had RcppParallel 6.2.1, whose bundled oneTBB removed that API, with rstan 2.32.7 and StanHeaders 2.39.1. `_brms_cache/` was empty, so every model had to be refitted.

**Decision.** Keep the rstan backend (as stated in the appendix) and downgrade RcppParallel to 5.1.11 instead of switching models to cmdstanr. Refit all models with unchanged code, priors, seeds and sampler settings.

**What had been seen when this was decided.** Only the render error and the empty cache; no refitted results had been inspected. After the refit, the hard-coded estimates in the abstract and the Figure 1 caption (`notebooks/mortality-analysis.qmd`, `fig-pathogen-posteriors`) no longer matched the inline-computed body text, and were updated to the refitted values:

| Estimate | Before | After refit |
|---|---|---|
| Pooled mortality OR (95% CrI) | 2.06 (1.66 to 2.54) | 2.05 (1.66 to 2.57) |
| 95% prediction interval | 0.51 to 8.40 | 0.51 to 8.50 |
| Gram-negative OR | 2.65 (1.77 to 4.07) | 2.67 (1.75 to 4.11) |
| Gram-positive OR | 1.47 (0.81 to 2.60) | 1.47 (0.83 to 2.50) |
| Persistent bacteremia OR | 1.72 (1.07 to 2.84) | 1.72 (1.09 to 2.79) |

Median I² (62%) and the frequentist trim-and-fill estimate (1.51; 1.23 to 1.86) were unchanged. No conclusion changed.

**Interpretation (assistant inference, not a human check; moderate confidence).** The differences are Monte Carlo variation: seeds are fixed, but the Stan toolchain differs from the one that produced the earlier fits, so draws are not reproduced exactly. Refitting under the earlier toolchain would settle this, but its versions were not recorded. Package versions should be pinned (for example with renv) so that future refits reproduce exactly.

## 2026-11-16: renv set up; xfun updated to 0.62 in the project library

**What happened.** After the refit above, renv was initialised so that future refits use the same package versions. The project library was populated from the system R library (`renv::hydrate()`), so it holds the versions that produced the current cached fits and frozen outputs, including RcppParallel 5.1.11, rstan 2.32.7, StanHeaders 2.39.1, brms 2.23.0 and cmdstanr 0.9.0 (CmdStan 2.40.0, installed outside renv).

**Decisions.**

- The first `renv::snapshot()` was aborted by renv's pre-flight check: litedown 1.0 (imported by gt and markdown) requires xfun >= 0.62, but the system library had xfun 0.61. xfun was updated to 0.62 in the project library only, so the lockfile can be restored. The system library is unchanged. This is the only version in `renv.lock` that differs from the library used for the refit. xfun is a knitr/rendering utility and is not in the Stan/brms fitting chain.
- cmdstanr (used only as `backend = "cmdstanr"`) and PRISMA2020 (used by `R/04_prisma_flow.R`) were not found by renv's dependency scan. They are declared in `_dependencies.R`.
- `R/04_prisma_flow.R` did not parse: line 60 was the `![PRISMA 2020 flow diagram ...](...){#fig-prisma}` markdown from `index.qmd`, pasted into the script in commit `ef20d03`. The line was removed.

**What had been seen when this was decided.** The refitted estimates recorded in the entry above. The renv setup changed no analysis code or model settings. After the xfun update, `notebooks/clinical_failure.qmd` rendered under renv; the frozen outputs changed only in the random gt table IDs. The other notebooks and `index.qmd` have not yet been re-rendered under renv.

## 2026-11-16: Stale subgroups freeze corrected; all documents re-executed under renv

**Correction to the first entry of 2026-11-16.** The frozen results committed in `3153cb6` ("Update frozen render results after model refit") did not cover `notebooks/subgroups.qmd`. The full render that produced them used `freeze: auto`, which reuses frozen results for documents whose source has not changed, so the subgroups notebook was not re-executed and kept pre-refit estimates (for example Gram-negative OR 2.66 [1.72, 4.06], Gram-positive OR 1.48 [0.85, 2.58]). The abstract and `index.qmd` were not affected: they compute from the refitted models.

**What was done.** After R was restarted on the renv project library, every document (`notebooks/mortality-analysis.qmd`, `subgroups.qmd`, `clinical_failure.qmd`, `rob.qmd`, `methods.qmd`, then `index.qmd`) was rendered individually, which forces execution. A full `quarto render` (HTML, docx, PDF) followed. All renders succeeded with no warnings, and no models were refitted. The subgroups outputs now match the refit (Gram-negative 2.67 [1.75, 4.11], Gram-positive 1.47 [0.83, 2.50]); committed in `084b122`. In the mortality-analysis notebook, only the `sessionInfo()` output changed, which now reflects the renv library. Freeze files for `clinical_failure` and `rob` changed only in gt-generated table IDs and cell `headers` attributes, and were reverted.

**Lesson.** After a refit, re-execute each document individually (or clear `_freeze/`) before the project render; a project render alone can leave stale frozen outputs.

## 2026-11-16: Appendix published as a manuscript notebook; extraction workbook confirmed study-level before republishing

**Appendix.** `appendix.qmd` was added to the manuscript notebooks in `_quarto.yml` (commit `3a84e8e`), so the site now has an HTML version (`appendix-preview.html`) that the article links to. Its Word output (`appendix.docx`) is unchanged. A new section 6 lists the R packages used, with versions taken from `renv.lock` (`c29ceda`). Citations for brms, rstan, metafor, posterior, loo, lme4, tidyverse and PRISMA2020 come from `citation()`. They are kept in `packages.bib`, because `R/03_build_references.R` regenerates `references.bib` in full.

**Extraction workbook on the public site.** `data/` is a manuscript resource, so `data/TTP_MetaAnalysis_Extraction_Complete_v4.xlsx` is published on GitHub Pages. Before the site was republished, the workbook was checked in two steps:

- *Assistant check (automated, not a human review).* Every sheet holds study-, arm- or outcome-level aggregates: counts, means, percentages and effect estimates. The smallest arm has n = 11. The 1,716 distinct free-text values summarise what published reports say. No reviewer names, initials or contact details were found; update rows record the extractor as "Cowork agent".
- *Human confirmation.* The project lead confirmed that the workbook contains only study-level data from published reports.

`data/` was therefore kept in the site resources. The site was published with `quarto publish gh-pages --no-render` (gh-pages `267ef38`), and the live appendix page was checked.

## 2026-11-16: Workaround for missing figures on the HTML article page

**What was seen.** After the site was republished (gh-pages `267ef38`), six of the seven figures on the live article page returned 404: all the figures embedded from notebooks under `index_files/figure-html/`. The PRISMA diagram, which is served from `data/`, loaded. The October site (gh-pages `6ded9aa`) had these files.

**Diagnosis.** When html, docx and pdf are rendered together, Quarto 1.9.35 writes the article's embedded figures to `_manuscript/_tex/index_files/` but not to `_manuscript/index_files/`, where `index.html` links to them. Rendering html alone puts them in the right place. The root cause inside Quarto was not established. quarto-cli issue #14613 shows the same symptom, but it was Windows-specific and fixed for 1.10, so this may be a different problem. Putting `html` last in the format list did not help and was reverted.

**Workaround.** `R/post_render_html_figures.R` runs as a project `post-render` script. It copies any `index_files/figure-html/` image that `index.html` links to but that is missing, taking it from `_manuscript/_tex/` or `_freeze/index/`. When nothing is missing it does nothing, so it can be removed once a Quarto release no longer needs it. Check by rendering, deleting the script, and confirming the figures are still present.

**Related changes.** While debugging, the appendix notebook page stopped being produced, and its package citations were unresolved when its frozen results were reused. Two changes fixed this:

- `packages.bib` was added to the project-level `bibliography` in `_quarto.yml`.
- Quarto's `.quarto/` cache was cleared; it had accumulated many stale session folders. This is an assistant inference with moderate confidence; it is not confirmed which of the two changes was needed.

After both, a full render produced all article figures and the appendix page with no warnings. Committed in `81c36f4`.

**Known leftover.** A small `_freeze/` folder of old PRISMA `.svg` copies, about 200 KB, is copied into the site output. It comes from the `../data/` image path in `notebooks/methods.qmd`; it is harmless and was not changed.

## 2026-11-20: Cache rebuilt on a restored renv library; persistent-bacteremia and clearance estimates differ slightly from the 2026-11-16 refit

**Points back to** the first entry of 2026-11-16 (full refit) and its table of refitted estimates.

**What happened.** `_brms_cache/` was empty again, so `index.qmd` did not render. `renv::restore()` was run for the project (183 packages). Compiling `systemfonts` and `textshaping` needed the Homebrew freetype library on the linker path; this was set for one R session only, through a temporary `R_MAKEVARS_USER` file outside the project. No project or home-directory settings were changed. cmdstanr 0.9.0 and CmdStan 2.40.0 were found. Following the order in `README.md`, `notebooks/mortality-analysis.qmd`, `notebooks/clinical_failure.qmd` and then `index.qmd` were rendered (the last also rendered the other notebook previews and the PDF). All three renders exited with code 0 and the logs showed no render warnings.

**What had been seen when this was decided.** The regenerated frozen outputs were compared with the committed ones.

| Estimate | 2026-11-16 refit (committed) | 2026-11-20 refit |
|---|---|---|
| Persistent bacteremia OR (95% CrI) | 1.72 (1.09 to 2.79) | 1.74 (1.09 to 2.78) |
| Microbiological clearance OR (95% CrI) | 1.66 (0.23 to 9.83) | 1.66 (0.24 to 9.41) |
| Persistent-bacteremia definition-group meta-regression: intercept; endocarditis versus duration | 0.356; 0.596 | 0.366; 0.587 |

- The mortality results were unchanged at the precision printed: pooled OR 2.05 (1.66 to 2.57), median I² 62%, 95% prediction interval 0.51 to 8.50, Gram-negative OR 2.67 (1.75 to 4.11), Gram-positive OR 1.47 (0.83 to 2.50), trim-and-fill 1.51 (1.23 to 1.86), Egger t = 6.19. In the mortality-analysis frozen output the only differences were the `sessionInfo()` package listing, random gt table IDs, and a dropped "package built under R version" warning. That file was reverted to its committed version.
- The `clinical_failure` output has two Stan warnings that the committed version does not: 3 of 12,000 post-warm-up transitions hit the maximum treedepth limit of 10, and 9 of 12,000 ended with a divergence. They have not been matched to individual fits.

**Decision.** The persistent-bacteremia figures in the abstract of `index.qmd` were changed from 1.72 (1.09 to 2.79) to 1.74 (1.09 to 2.78), to agree with the inline-computed Results and Discussion. No other hard-coded estimate in `index.qmd` needed changing. The new `clinical_failure` and `index` frozen outputs have not yet been committed.

**Interpretation (assistant inference, not a human check; low to moderate confidence).** The cause of the shift is not established. One observation bears on it. The mortality fits go through `R/02_fit_models.R`, which passes a fixed seed, and they reproduced exactly. The three `brm()` calls in `notebooks/clinical_failure.qmd` (`fit_pb`, `fit_pb_defgroup`, `fit_clr`) set no `seed`, so their draws would be expected to differ on every refit whatever the toolchain. If that is the cause, the statement above that "seeds are fixed" holds for the mortality fits only. This has not been tested. Adding a seed to those calls, refitting twice and checking that the estimates agree would settle it. It would also show whether the treedepth and divergence warnings persist. Until then, treat the persistent-bacteremia and clearance estimates as dependent on the run, and note that the abstract hard-codes the persistent-bacteremia figures, so they can fall out of step with the Results after any refit.

**Open, not decided.** The leftover PRISMA `.svg` copies noted above recurred: each render writes a new `_freeze/index/figure-{docx,html,ipynb}/<uuid>-1-../data/` folder. No frozen output or `index.html` refers to them. Whether to delete them and untrack the 10 already-committed ones is not yet decided.

## 2026-11-20: Stray PRISMA `.svg` copies under `_freeze/` untracked and ignored (reverses the "known leftover" note of 2026-11-16)

**Reverses** the "Known leftover" paragraph of the 2026-11-16 entry "Workaround for missing figures on the HTML article page", which left these copies in place as harmless. That entry is not rewritten, and the "Open, not decided" item in the entry above is now decided.

**What was seen.** Every render of `index.qmd` writes a new UUID-named folder `_freeze/index/figure-{docx,html,ipynb}/<uuid>-1-../data/` holding a copy of a PRISMA `.svg`. Ten such files were tracked in git (3 of `PRISMA_v4_prisma2020.svg`, 7 of `PRISMA_v4_update.svg`), and the render of 2026-11-20 added three untracked ones. No `_freeze` JSON file and no `_manuscript/index.html` refers to them. The three new copies are byte-identical to `data/PRISMA_v4_prisma2020.svg`. The tracked `PRISMA_v4_update.svg` copies were not compared with anything, because `data/` no longer holds that file. The cause is not established beyond the earlier attribution to the `../data/` image path in `notebooks/methods.qmd`.

**Decision.** The three untracked folders were deleted. The ten tracked files were removed from the git index with `git rm --cached` (they stay on disk, and git history keeps them). `_freeze/index/figure-*/*-1-..` was added to `.gitignore`. This affects git only: the site output still receives whichever copies exist on disk at render time. The staged removals have not been committed.

## 2026-11-20: Fixed seed added to the `clinical_failure` fits; supersedes the "untested" note above

**Supersedes** the interpretation in the first 2026-11-20 entry ("Cache rebuilt on a restored renv library…"), which called the missing-seed explanation untested, and the abstract figures of 1.74 (1.09 to 2.78) recorded there.

**What changed.** `seed = 6382` was added to the three `brm()` calls in `notebooks/clinical_failure.qmd` (`fit_pb`, `fit_pb_defgroup`, `fit_clr`). Their cached `.rds` files were deleted, and the notebook was then rendered twice, deleting the three files again before the second render.

**What was seen.** For all three fits the posterior draws were identical in the two runs (maximum absolute difference 0 across the shared parameters), with the same sampler diagnostics in both runs:

| Fit | Divergences | Treedepth hits (limit 10) | Max R-hat | Estimate (both runs) |
|---|---|---|---|---|
| `fit_pb` | 0 | 5 of 12,000 | 1.0019 | OR 1.72 (1.06 to 2.80) |
| `fit_pb_defgroup` | 0 | 0 | 1.0030 | intercept 0.357; endocarditis 0.598; other 0.254 |
| `fit_clr` | 2 of 12,000 | 0 | 1.0037 | OR 1.63 (0.24 to 9.55) |

The unseeded refit earlier the same day had given persistent bacteremia 1.74 (1.09 to 2.78), clearance 1.66 (0.24 to 9.41), definition-group coefficients 0.366 and 0.587 (intercept and endocarditis), and warnings of 3 treedepth hits and 9 divergences across the notebook's fits. The seeded fits do not reproduce those figures.

**Interpretation (assistant inference, not a human check; moderate confidence).** The missing seed is the most likely reason the `clinical_failure` estimates changed between refits while the mortality fits, which are seeded in `R/02_fit_models.R`, reproduced exactly. This is now supported by the exact reproduction under a fixed seed. It is not proven, because the unseeded fits were not rerun to confirm that they differ from each other. Reproduction across different machines or toolchains was not tested, so seeded draws may still differ there.

**Decision.** The persistent-bacteremia figures in the abstract of `index.qmd` were changed from 1.74 (1.09 to 2.78) to 1.72 (1.06 to 2.80). The Results text from the most recent partial render (persistent bacteremia 1.72 [1.06 to 2.80], clearance 1.63 [0.24 to 9.55]) was checked first and agrees with the seeded fits. The clearance figure appears only in the inline-computed text.

**Not yet done.** The complete `index.qmd` re-render did not finish. Two attempts stopped with `NotFound ... index-preview.html`, while a `quarto preview index.qmd` process (started 18:39 in a terminal) held `.quarto/preview/lock`. That link is an assistant inference with moderate confidence; the preview was not stopped. The rendered `_manuscript/index.html` and `index.docx` therefore contain the seeded Results text but the old abstract, and `index.pdf` pre-dates both. The frozen outputs and changes are not committed.

## 2026-11-23: Search, selection route and PRISMA flow rewritten after Covidence showed zero screening

**What was seen.** The Covidence PRISMA panel (author screenshot, 2026-11-21) shows 6,014 studies imported (Embase 2,877; Scopus 1,649; PubMed 1,250; Web of Science 237; ClinicalTrials.gov 1), 1,409 duplicates identified by Covidence and 0 manually, and **0 studies screened, 0 irrelevant, 0 full-text studies assessed**. Before that, `index.qmd`, `notebooks/methods.qmd`, `notebooks/abstract.qmd` and `R/04_prisma_flow.R` described a flow in which 4,605 database records led to 3,196 unique records, 2,841 excluded at title and abstract, and 355 reports sought. The author's search summary of 2026-11-21 listed Cochrane CENTRAL as not run and ClinicalTrials.gov as run, and gave 4,605 records "entering title/abstract screening" with 2,841 excluded, which is internally inconsistent (4,605 - 355 = 4,250).

**Where the 355 reports came from.** `TTP_Update_Screening_Pool.xlsx` (README and Source column, in `ttp_meta_new/new_ttp_metaanalysis`) shows the pool of 355 was made of 323 candidates from a new Elicit search (445 rows, 348 unique DOIs, after removing the 57 already extracted) and 32 from keyword tiering of the database records with PubMed abstract enrichment (19 Priority A and 13 Priority B). No title and abstract screening of the 4,605 records is recorded anywhere in the project.

**Numbers that changed or were withdrawn.**

| Item | Earlier text and figure | Now |
|---|---|---|
| Databases and registers | PubMed, Embase, Scopus, Cochrane Library, Web of Science | PubMed, Embase, Scopus, Web of Science, ClinicalTrials.gov |
| Records identified | 4,605 | 6,014 (4,605 after 1,409 duplicates) |
| Records screened | 3,196 (a short-lived assistant edit on 2026-11-21 said 4,605) | Not applicable: nothing was screened in Covidence. Both figures are withdrawn |
| Records excluded at title and abstract | 2,841 | Withdrawn (it was 3,196 - 355, not a count) |
| Trial registers | "not searched" | ClinicalTrials.gov searched (1 record, a duplicate) |
| Reference-list searching | "none" | None for the update; the two hand-searched studies (Alvarez 2012, Peri 2026) belong to the 57 baseline studies |

Unchanged: 355 sought, 53 not retrieved, 302 assessed, 259 excluded, 43 new strict inclusions, 57 baseline, 100 in the primary pool, 40 inclusive-only, 140 in the sensitivity pool.

**Decision.** The Methods, abstract, both notebooks, appendix section 1 and the figure caption were rewritten to describe the route as it happened. `R/04_prisma_flow.R` now draws the flow with Graphviz, because the PRISMA2020 template assumes screening of every database record; it checks that the counts add up. The new figure replaces `data/PRISMA_v4_prisma2020.{png,svg,pdf}`.

**Deviation from the protocol.** `PROSPERO_TTP_protocol.md` planned title/abstract screening and full-text review by two independent reviewers in Covidence with kappa reported, plus CINAHL, Cochrane CENTRAL, trial registers, preprint servers and citation tracking. The first was not done at the screening stage (candidates were selected by keyword tiering and Elicit ranking, and full texts were assessed by an LLM agent with a second agent verifying extractions), and the others were not carried out. The manuscript now says so. Whether the PROSPERO record needs an amendment, and how the deviation is worded in the Discussion, are not decided.

**Priority candidates (44 or 45).** `RESUME.md` and `TTP_Prioritized_Review_List.xlsx` count 45 (31 Priority A, 14 Priority B). The pool has 44 (30 A, 14 B). The one Priority A paper missing from the pool has DOI 10.1007/s40121-025-01274-4 (a *Pseudomonas aeruginosa* anaerobic-bottle TTP study, listed with year 2026), and the baseline database has a study `Marco2025`. *Assistant inference, moderate confidence:* it is that baseline study and was removed from the pool for that reason. It has not been checked against the DOI in the extraction workbook. The figure and text use 44.

**Still open.** The verbatim Scopus string (saved search in the author's Scopus account) and the Elicit search date and query were not available and remain bracketed in `index.qmd` and the appendix.

## 2026-11-23: Outcome block in the executed search strategies disclosed as a deviation (addendum to the entry above)

**What was seen.** An updated working copy of `search_strategies.md` (outside the repository) records that the PubMed, Embase, Web of Science and ClinicalTrials.gov strategies combined a time-to-positivity block with clinical-outcome and severity blocks, while `PROSPERO_TTP_protocol.md` and the PROSPERO draft specify two concept blocks and no outcome block, to preserve sensitivity. The same file records that the single ClinicalTrials.gov record was uploaded to Covidence as `Cochrane.xml`, and that Cochrane CENTRAL was not searched.

**Decision.** One sentence was added to the Methods in `index.qmd` and to the parameters table in appendix section 1 stating the deviation. Nothing else changed.

**Not adopted.** That file also says the Embase, Web of Science and ClinicalTrials.gov strings are parsed with unintended operator precedence, and that this explains the very different yields. This is an inference by the earlier assistant session and has not been tested on those platforms, so it was not put in the manuscript. The file's sections 4 and 5 still give 3,196 screened and 2,841 excluded, which are the withdrawn figures above.

**Scopus string added (2026-11-23).** The author supplied the verbatim Scopus query, which was added to appendix section 1.5. It has two TITLE-ABS-KEY blocks combined with AND (time to positivity terms; outcome, mortality and sepsis terms), so it also carries an outcome block.

## 2026-11-23: Correction: the single register record was Cochrane CENTRAL, not ClinicalTrials.gov

**Points back to** the first entry of 2026-11-23 and its addendum, and to the search summary of 2026-11-21.

**What was seen.** Covidence labels the one-record import `Cochrane.xml` as "ClinicalTrials.gov" (it infers the source from the file schema). The author confirmed on 2026-11-23 that the record came from Cochrane CENTRAL. The earlier search summary, and the edits made from it, had therefore stated the wrong source.

**What changed.** Sources searched are PubMed (1,250), Embase (2,877), Scopus (1,649), Web of Science (237) and Cochrane CENTRAL (1; a duplicate, so 0 retained), total 6,014. ClinicalTrials.gov was not searched; no trial register was. The string previously labelled ClinicalTrials.gov is the Cochrane CENTRAL string. `index.qmd` (abstract and Methods), `notebooks/methods.qmd`, `notebooks/abstract.qmd`, appendix section 1, `R/04_prisma_flow.R` and the figure were corrected. The first entry of 2026-11-23 still says Cochrane was dropped and ClinicalTrials.gov added; that statement is withdrawn here.

**Open.** A yield of 1 record from CENTRAL for this query is very low. *Assistant inference, low confidence:* the string may have been run in a narrow Cochrane subset or parsed differently. This has not been tested. Whether the executed string contained "bactermeia" (as in the author's source document) or "bacteraemia" is unresolved; the appendix currently shows "bacteraemia".

**Elicit query added (2026-11-23).** The author supplied the Elicit question and criteria ("Option #2: Does TTP predict the risk of antibiotic failure?"), now in appendix section 1.8. The search date was not supplied; the text says it was not recorded and that the export was in the project by May 22, 2026 (the date of the triage workbook built from it). The spelling of the Cochrane string ("bactermeia" or "bacteraemia") is still unresolved.

**Cochrane spelling resolved (2026-11-23).** The author confirmed the Cochrane CENTRAL string contained "persistent bacteremia". Appendix section 1.7 now shows that spelling. The "bactermeia" typo in the author's source documents and the "bacteraemia" in the search summary were both wrong. The unbalanced closing parenthesis in the string is kept as run.

**Elicit search date added (2026-11-23).** The author gave the Elicit search date as May 25, 2026. It replaces the earlier wording that the date was not recorded and that the export was in the project by May 22, which was an inference from a triage-workbook date and was wrong. May 25, 2026 agrees with `RESUME.md` (updated 2026-05-25), which lists the 445-row export as uploaded.

## 2026-11-23: Quarto render outputs untracked and ignored

**What was seen.** A manuscript-project render writes HTML previews, `.embed.ipynb`, `.out.ipynb`, `index.html`, `index.docx` and `site_libs/` into the project root and then moves them into `_manuscript/`, which is already git-ignored. Copies of these had been committed earlier, so every render showed them as deleted (19 files under `site_libs/` and 15 others), and restoring them with `git restore` only lasted until the next render.

**Decision.** The tracked copies were removed from the index with `git rm --cached` (they stay in git history) and the root-level patterns were added to `.gitignore`. The published site is built from `_manuscript/`, so nothing on GitHub Pages depends on them. `downloads/appendix.docx` and `_freeze/` remain tracked. This reverses no earlier decision, and it changes git only: renders are unaffected.


## 2026-12-10: Infective endocarditis ruled out of scope; endocarditis-defined effect sizes removed from the persistent-bacteremia pool

**What was seen.** The codebook's `outcome_type` has no endocarditis value, so endocarditis outcomes were extracted as `persistent_bacteremia`. Three strict-pool effect sizes with usable data were endocarditis diagnoses: Berge2023 (OR 8.10, 1.80 to 36.00), Comba2024 (OR 2.65, 1.26 to 5.63) and Stromdahl2025 (OR 3.59, 2.35 to 5.30). One inclusive-only row (Sivakumar2020, right-sided endocarditis) has 2x2 data. The manuscript pooled the three strict ones with duration-defined persistent bacteremia.

**Decision (R. E. Lewis, 2026-12-10).** Endocarditis is not one of the four protocol outcomes and is out of scope. `es_for_outcome()` in `R/01_prepare_data.R` now drops rows whose `outcome_definition` matches `ENDOCARDITIS_DEF_REGEX` when the outcome is `persistent_bacteremia`. The extraction workbook is unchanged. `notebooks/clinical_failure.qmd` (definition-group factor, caption, prose) and the persistent-bacteremia paragraph of `index.qmd` were edited to match. The change was made by an assistant session without R, so nothing was refitted or rendered.

**Not yet done.** `fit_pb` and `fit_pb_defgroup` must be refitted (both use `file_refit = "on_change"`), and the persistent-bacteremia figures in the abstract, Results and Discussion will change. The `index.qmd` sentence reads the coefficient `def_groupother`; if the refit names it differently the render will stop there. The remaining "other" definitions (Lin2018 vascular infection, Thorburn2025 failure of line retention, Choi2012 mortality or secondary foci) are also not persistent bacteremia in the protocol sense and were left in pending a decision.

**Related, same day.** Rescreening of deferred tier 1-2 records (`screening_deferred/TTP_deferred_records_to_screen.xlsx`): Huang 2014 (A. baumannii, J Infect 68:198) is to be added to the sensitivity pool only; Santos-Patarroyo 2025 (CID 81:e732, a letter) and Peuchant 2019 (EJCMID 38:1577, a letter describing TTP in endocarditis with no eligible outcome) were excluded after full-text reading.

## 2026-12-10: Remaining non-duration outcomes also removed from the persistent-bacteremia pool (addendum to the entry above)

**Decision (R. E. Lewis, 2026-12-10).** Lin2018 (imaging-confirmed vascular infection, OR 4.67), the Thorburn2025 row for failure of line retention (OR 0.65) and Choi2012 (30-day mortality or secondary foci, 2x2 only) are not persistent bacteremia and are no longer pooled. The Thorburn2025 row for prolonged blood culture positivity (>=2 days) is kept. `es_for_outcome()` now uses `NON_PB_DEF_REGEX`, which adds these three definitions to the endocarditis pattern.

**Consequences.** Every pooled persistent-bacteremia effect size is now duration-defined, so the definition-group meta-regression has a single group and is skipped by the notebook. The `def_fit` line and the meta-regression sentence were removed from `index.qmd`; the earlier note about the coefficient `def_groupother` no longer applies. `_brms_cache/primary/fit_pb_defgroup.rds` is now stale and unused. The statement in `index.qmd` that thresholds run from 2 to 7 days was taken from the extraction workbook and should be checked against the refitted data. Nothing was refitted or rendered in this session.

## 2026-12-10: Deferred tier 1-2 records rescreened; counts rebuilt; Huang2014 added to the sensitivity pool

**What was seen.** The manuscript, appendix and methods notebook said that of 814 unique records with a TTP signal, 144 reached full text and 670 were deferred, of which 142 reported a clinical outcome and 88 were adult, and that the 88 were listed in the data deposit. No such list exists in any project folder and the rules behind those counts are not recorded. Rebuilding from `Triage_NewSearch_2026-05-22_tiered_v4.xlsx` and `TTP_Update_Screening_Pool.xlsx` (records sharing a DOI or normalised title treated as one report) gives 780 unique reports, 154 in the pool and 626 deferred; a keyword filter (outcome term, no paediatric term; terms listed in appendix 1.8) leaves 132.

**What was done.** The 132 were screened on title and abstract by three language models: Claude Fable 5.2 in a chat session, and Claude Opus 4.8 and GPT 5.6 (sol) on separate structured forms supplied by the author (forms saved as `TTP_rescreen_form_*`; the completed forms were uploaded to the chat and are summarised in `screening_deferred/TTP_rescreen_merged.xlsx`). The two forms agree on 130 of 132 decisions (kappa 0.90) and on all 121 exclusions. Eleven reports went to full text: eight were read by Claude Fable 5.2, three were not retrieved (Kobayashi 2018, conference abstract; Sogaard 2006 and Shafer 1989, judged not relevant by the author without full text although both forms marked them unsure). Two letters on endocarditis found by a title scan were read and excluded. The author states that he and F. Pangallo confirmed the full-text decisions.

**Decisions (R. E. Lewis).** Huang 2014 (A. baumannii) enters the sensitivity pool only. Marco 2026 is not added (cohort overlaps Marco2025). Farmakiotis 2015, Lang 2026, Lu 2026, Boloko 2025, Cobo 2021 and Gurtler 2019 are excluded. The inclusive criterion as written (TTP and an outcome in the same cohort, even if not cross-tabulated) would arguably admit Gurtler 2019, Cobo 2021 and Boloko 2025; they were excluded because none yields an effect size. This was not applied retrospectively to the 40 existing inclusive-only studies.

**What changed.** `index.qmd` (new Methods paragraph, Discussion limitation, figure caption, AI declaration), `appendix.qmd` (stage 4 and @tbl-rescreen), `notebooks/methods.qmd`, `references.bib` (Huang2014), `R/04_prisma_flow.R` (sensitivity pool 141) and the extraction workbook (Huang2014 rows in four sheets, flagged `[INCLUSIVE_ONLY]`). Huang2014 contributes no effect size, so pooled sensitivity estimates should not change; the sensitivity pool study count becomes 141.

**Not verified.** Nothing was rendered or refitted in this session. The PRISMA figure was not redrawn and its boxes still show the May 2026 flow; the rescreen is described in the text and caption only. The QUIPS ratings entered for Huang2014 are an automated first rating. No human screened titles and abstracts. The 494 deferred reports outside the keyword filter were not screened. The AI declaration still needs the tool and version used for the May 2026 screening and extraction; the Methods currently name Claude Fable 5.2 for the May 2026 abstract adjudication, which should be checked against the tool actually used then.



## 2026-12-11 — Verification of included studies: removals and overlapping cohorts

Decided by R.E.L. after a pre-submission review of the Journal of Infection draft.

- **Hsieh2022 removed.** It is a systematic review and meta-analysis; its pooled OR (2.98) had been
  entered as a primary mortality effect size, double-counting its component studies.
- **Minejima2019 removed.** Checked against the PDF: patients are grouped by duration of bacteremia
  (short 1-2 d, n = 555; intermediate 3-6 d; prolonged >= 7 d), not by time to positivity. The "72 h
  cutpoint" row was a duration contrast. Removed from mortality and persistent-bacteremia pools;
  the Gram-positive cutpoint sensitivity analysis that excluded it was deleted as redundant.
- **Zhang2020 removed.** Research Square preprint (rs-42504) of Zhang2021; same 509 patients, same
  adjusted OR (2.64, 1.28-5.44).
- **Edwards2025 reclassified as a companion report of Laupland2024.** Same Queensland 2000-2019
  cohort (its Methods state the selection criteria are identical); no effect size. Not counted as a study.
- **Laupland2022 used in Gram-positive models only.** It is the S. aureus subset of the Laupland2024
  cohort. The overall model uses Laupland2024 only.
- **Blackberg2022 and Blackberg2023 kept.** Different organisms (S. pyogenes, S. dysgalactiae), so
  the cohorts do not overlap.

Implementation: flags `[EXCLUDED: ...]`, `[COMPANION_OF: ...]`, `[STRATUM_ONLY_OF: ...]` in
`tbl_study$notes`, handled in `R/01_prepare_data.R` (`prepare_effect_sizes()`, `es_for_outcome()`,
`es_strata()`). Primary pool 100 -> 96 studies; sensitivity pool 141 -> 137.


## 2026-12-11 — Methods statements settled (author answers)

Answers given by R.E.L. in the session of 2026-12-11:

- **PubMed strategy run on 2026-05-22:** the two-block strategy (population AND time to positivity,
  no outcome block, animal-only records excluded). The three-block MeSH strategy was removed from the appendix.
- **Full-text assessment of the 302 reports:** by a language model agent; two authors (R.E.L., F.P.)
  checked the 43 included reports and their extractions. The 259 exclusions were not checked by a human.
- **PROSPERO CRD420261398553:** registered 2026-05-18, before the searches of 2026-05-22.
- **Embase, Web of Science, CENTRAL strings:** each block was a separate search row combined with AND;
  the appendix now shows the blocks in brackets.
- **Model used in May 2026** (abstract adjudication, full-text assessment, extraction, verification): Claude Opus 4.7.
- Non-English reports were excluded at full-text retrieval; now stated in the Methods and appendix.
- Appendix Table 3 caption now gives 780 unique tier 1-2 reports (was 814); the note on earlier draft counts was removed.

Still inconsistent: the manuscript and appendix Table 5 give 144 tier 1-2 reports among the 355 sent to
full text; stage 4 of the appendix gives 154. The two counts use different de-duplication rules.

**Tier 1-2 reports in the full-text pool (R.E.L., 2026-12-11):** report 144, the count made when the
pool was assembled (manuscript, appendix Table 5). Stage 4 no longer states 154; it gives 780 unique
reports and 626 deferred, with a note that the two counts use different merging and do not sum exactly.
Also confirmed by R.E.L.: Claude Opus 4.7 for all May 2026 steps; the AI declaration as drafted;
"two authors (R.E.L., F.P.)" checked the 43 included reports.

**Source of the 57 baseline studies (R.E.L., 2026-12-11):** the preliminary screen combined the studies
in the previous meta-analysis (Hsieh2022) with a preliminary semantic search on elicit.com; two were
hand-searched (Alvarez2012, Peri2026). Now stated in the Methods and appendix Table 1.

## 2026-12-14 — Human verification samples returned

R.E.L. states that he and F.P. each completed their verification worksheet separately
(`verification/TTP_verification_Lewis.xlsx`, `_Pangallo.xlsx`; merged in `TTP_verification_merged.xlsx`).

- Full text: 60 sampled exclusions, 59 valid (FT033 void: worksheet showed the wrong title; Ben-Ami 2008
  still to be assessed). No exclusion overturned to strict inclusion by either reviewer. The 9 reports
  marked inclusive-only are already in the sensitivity pool. Both assessed 52; agreement 88.5%, kappa 0.45.
- Title/abstract: 250 sampled rejections (148 title only). Agreement 96.8%, kappa 0.62. Fifteen taken
  forward by either reviewer; two already read in the December rescreen. Of the other 13, ten were
  checked against their PubMed abstracts by the assistant (not a human check) and appear ineligible;
  TA245, TA225, TA032 and TA080 have no abstract available and remain to be read.

**Ben-Ami 2008 added to the sensitivity pool (R.E.L., 2026-12-14).** Full text read: mortality (35/64) and
duration of candidemia are compared by TTP (30 h cutoff) in the text, null, with no counts or estimate.
The May 2026 exclusion reason ("no clinical outcome") was wrong. Inclusive criterion only; no effect size;
sensitivity pool 137 -> 138. Chen 2011 (letter, differential TTP, outcome catheter removal) and Kahraman
2025 (culture positivity at any site within 48 h of ICU admission, not TTP; full text in Turkish) confirmed
ineligible. The remaining 22 "no outcome" full-text exclusions are to be checked by both investigators
(`verification/TTP_no_outcome_check_*.xlsx`), because that category was never rescreened for the inclusive pool.

**No-outcome check returned (2026-12-14).** R.E.L. and F.P. each excluded all 22 remaining "no clinical
outcome" full-text exclusions (22/22 agreement on the decision). Verification is described in the Methods,
the limitations and appendix section 1.8 (stage 6). Not done: TA225 (Barnes 1988) and TA080 (meeting
abstract) were not retrieved; the 494 deferred records remain unscreened. The eleven title/abstract
follow-ups were read by the assistant (PubMed abstracts; full text for Kahraman 2025 and Chen 2011) and
have not been separately confirmed by an author.

## 2026-12-14 — Zouggari2022 direction corrected; reported estimates need a direction and scale check

- **Zouggari2022** (R.E.L. confirmed against the PDF): the paper reports 0.24 (0.07-0.84) for TTP >= 30 h
  versus < 30 h. The workbook row now stores the reciprocal, 4.17 (1.19-14.29). Refit: pooled OR 2.13 -> 2.19
  (1.79-2.72); Gram-negative 2.93 -> 3.17 (2.33-4.38); sensitivity pool 1.97 -> 2.02.
- **Nunes2013** checked against the PDF: entered correctly (longer TTP associated with death in C. albicans).
- **Open, not yet fixed.** `verification/TTP_reported_estimates_direction_check.xlsx` lists all 32 pooled rows
  that come from a reported estimate. From the extraction notes: 8 studies (10 rows) are per-hour or per-day
  estimates entered as dichotomous, several for longer TTP (direction inverted): Tsai2025, Chavez2022,
  Recio2020, Taur2010, Willmann2013, Balaji2024, and probably Hamilton2021 and Paquette2021. Others are not
  a TTP exposure or not a review outcome (Cheng2022 septic shock; Thorburn2025 days of positive cultures;
  Wong2016_a/b treatment contrasts; Barr2022 ordinal bacillary load). Nine rows record no comparison.
  The Methods sentence "No estimates expressed per hour of TTP were pooled" is therefore false as it stands.
- **Render mechanics.** `freeze: auto` ignored the workbook change, so the first rebuild showed stale numbers.
  `joi-submission/run_refit.sh` now writes a data-stamp comment (hash of workbook and R code) at the end of each
  .qmd so that a data change forces re-execution in every output format.

**Reported estimates checked against the PDFs (assistant, 2026-12-14; awaiting author confirmation).**
`verification/TTP_reported_estimates_checked.xlsx` lists 26 studies. Proposed, not yet applied: remove Ji2020
(OR is for BSI vs no BSI; no TTP) and Cheng2022 (pediatric; septic shock); remove the Barr2022 effect size
(ordinal composite); Rolo2022 value was taken from the wrong table row (TTP <=16 h is aOR 2.27, 1.21-4.25;
2x2 80/195 vs 26/133); Willmann2013 entered as per-hour HR although a dichotomous result exists (TTP <=18 h,
2x2 22/53 vs 3/21); per-hour or per-day estimates in Hamilton2021, Recio2020, Chavez2022, Taur2010, Balaji2024,
Tsai2025 to be taken out of the dichotomous pool; Peri2026 out of the persistent-bacteremia pool; Hou2023 one
contrast entered twice; Bae2021 is an E. coli subgroup result. PDFs not found: Tsai2025, Paquette2021, Laupland2024.

**Reported estimates: author decisions applied (2026-12-14, evening).** R.E.L. returned
`TTP_reported_estimates_checked.xlsx` with "agree" on all rows except Paquette2021 and Laupland2024
(PDFs supplied instead) and Wong2016_b (left blank; treated like Wong2016_a, to be confirmed).
- Laupland2024 PDF: OR 1.43 is TTP <10 h (first quartile) versus quartiles 2-4, adjusted. Kept as entered.
  Crude counts exist (2606/17879 vs 7964/67062, OR 1.27) but were not substituted; open question.
- Paquette2021 PDF: OR 1.01 (0.93-1.09) is per hour of TTP (linear term). Not pooled.
- Excluded studies (tbl_study notes `[EXCLUDED: ...]`): Ji2020, Cheng2022, SantosPatarroyo2025.
- New outcome-row flag `[NOT_POOLED: reason]` (handled in R/01_prepare_data.R): Barr2022, Peri2026,
  Thorburn2025 (days-positive row), Hou2023 (adjusted duplicate), Balaji2024 (per day), Wong2016_a/b.
- Per-hour rows: values moved from effect_estimate to or_per_hour fields (Hamilton2021, Recio2020 x2,
  Chavez2022 x2, Taur2010, Tsai2025, Paquette2021, Willmann2013 per-hour row). es_for_outcome() now holds
  per-unit effect sizes out of every pooled set (they had been pooled in fit_base as "continuous_per_hour").
- Rolo2022: events 80/195 and 26/133 entered (derived from reported percentages); estimate corrected to 2.27.
- Result: primary pool 93 studies; mortality 56 effect sizes from 44 studies; sensitivity pool 135.
  Pooled OR 2.44 (1.98-3.04), I2 45%, PI 0.81-7.49; GN 3.36 (2.63-4.48); GP 1.89 (1.31-2.77);
  GP/GN ratio 0.58 (0.40-0.87); trim-and-fill 1.86; sensitivity 2.23 (1.83-2.77).
- Persistent bacteremia: only Ok2013 and Khatib2005 remain as short-vs-long contrasts; no pooled model.
  fit_pb caches moved to _brms_cache/_retired/. Figure 6 (PB forest) removed from the manuscript.
- Open: Ok2013 persistent-bacteremia row is internally inconsistent (2x2 9/31 vs 22/36 gives OR 0.26;
  reported OR 14.57). Not checked against the PDF. 2x2-derived rows have not been audited.

**2x2 rows checked against the PDFs (assistant, 2026-12-14, evening; awaiting author confirmation).**
`verification/TTP_2x2_rows_checked.xlsx`. Of the 47 2x2-derived mortality effect sizes in the primary pool:
26 match the paper; 10 are not a TTP contrast or not mortality (Ok2013, Turkeltaub2024, Kahn2021 x2, Rojas2013,
IrigoyenSierakowski2024, Fenoll2022, Chen2018 composite row, Jayabalakrishnan2022 septic-shock row,
PerezRodriguez2024); 4 have wrong counts (Zhang2021, Blackberg2022, Blackberg2023, Alvarez2012); Keighley2023
compares day 1 with day 5 only; 6 could not be checked (no PDF: Liao2009, Deguchi2024, Kim2010, Savithri2011,
Chen2023, Peralta2007). Also: Laupland2022 row is single vs multiple culture sets, not TTP; Ok2013 persistent
bacteremia 2x2 is entered by outcome group (should be 9/12 vs 22/55); the clearance rows (Melling2019,
Irigoyen, Mandolfo2020) do not support a pooled estimate; sensitivity-pool surrogate rows (Steuber2021, Xu2026,
Zhang2017, Zhang2024) are not TTP groups. Nothing applied yet.
Appendix layout: Supplementary_material.docx converted with LibreOffice; tables 5 and 6 fit the portrait page.

**2x2 audit applied (2026-12-15).** R.E.L. returned `TTP_2x2_rows_checked.xlsx` with "agree" on every row and
supplied PDFs for Kim2010, Deguchi2024, Peralta2007, Chen2023 and Tsai2025.
- Not pooled (`[NOT_POOLED]`): Ok2013 mortality, Turkeltaub2024, Kahn2021 x2, Rojas2013, IrigoyenSierakowski2024 x2,
  Fenoll2022, Chen2018 composite row, Jayabalakrishnan2022 septic-shock row, PerezRodriguez2024, Keighley2023
  (assistant's choice between the two options offered: per-day estimate, extremes only), Melling2019 x2,
  Steuber2021 x2, Xu2026, Zhang2017, Zhang2024.
- Counts corrected: Zhang2021 25/63 vs 48/252; Blackberg2022 17/93 vs 11/193; Blackberg2023 16/71 vs 14/216;
  Alvarez2012 23/98 vs 16/128; Peralta2007 19/144 vs 10/315; Deguchi2024 27/172 vs 13/49 (reported OR inverted to
  short vs long); Chen2023 7/24 vs 5/77 at 11 h, derived from Figure 2 (n and % per TTP group); Ok2013 persistent
  bacteremia 9/12 vs 22/55.
- Kim2010: counts correct for TTP <=12 h; arm_id "TTP>48h" changed to "all"; reported OR (for >48 h) removed.
- Laupland2022 row replaced by the S. aureus rows of Laupland 2024 Table 1 (834/3614 vs 1789/12015), cutpoint 11 h.
- Tsai2025 PDF: per-hour only; per-hour fields now hold TTP (0.97, 0.94-0.99) and not modified TTP.
- Liao2009 and Savithri2011 confirmed from PubMed abstracts only.
- R/01_prepare_data.R: outcome arms without their own population row now take the study's only arm for the
  population/TTP join (pathogen class and cutpoint had been missing for these).
- Clearance: only Mandolfo2020 remains; no pooled model (fit_clr cache moved to _brms_cache/_retired/).
- Result: mortality 45 effect sizes from 36 studies. Pooled OR 2.53 (2.03-3.22), I2 48%, PI 0.85-7.82;
  GN 3.21 (2.55-4.19); GP 1.98 (1.34-3.03); ratio 0.64 (0.44-0.94); trim-and-fill 1.99 (1.59-2.48);
  sensitivity 2.43 (1.96-3.04); cutpoint slope -0.049 (-0.083 to -0.015), similar at <=24 h.
- Open: studies that now contribute no effect size are still counted among the 93 (see reply of this date).

**Studies without a pooled effect size (assistant, 2026-12-15; awaiting author confirmation).**
53 of the 93 primary-pool studies contribute no effect size to any pooled model. Proposed grouping in
`verification/TTP_studies_without_effect_size.xlsx`: 9 probably extractable (Martinez2006 confirmed from PDF:
11/40 vs 9/145), 9 per-hour or per-day only, 10 association reported without an estimate, 25 with no review
outcome analysed against TTP or outside the population (would leave 68 primary studies). Based mostly on
extraction notes. Nothing applied. Status document: https://claude.ai/artifact/5vzAnKi6vaA9Rh2x3VqX81

**Studies without an effect size: decisions applied (2026-12-15).** R.E.L. returned
`TTP_studies_without_effect_size.xlsx` (agree on all rows marked; seven "read PDF" rows left blank) with PDFs for
Ljungquist2025, Michelson2021, MartinGutierrez2017, Maillart2012, Hsu2014 and Cubuk2026.
- Effect sizes added: Martinez2006 11/40 vs 9/145; Hsu2014 22/54 vs 13/33 (first TTP <12 h; persistent SAB cohort);
  Michelson2021 three arms (E. faecalis 6/18 vs 3/36 at 4.35 h; VSEfm 20/53 vs 16/82 at 10.05 h; VREfm 11/26 vs 10/29
  at 11.55 h; population and TTP rows added per arm); MartinGutierrez2017 HR 2.10 (1.01-4.36, CI from SE 0.373).
- Not extractable on reading: Ljungquist2025 (non-linear model only; kept in primary pool), Maillart2012 (ROC table
  internally inconsistent; mortality p-value only), Cubuk2026, Fenoll2022, Lambregts2017, Comba2024, Gavronski2020.
- `[EXCLUDED]` (24): Deas2025, Simos2022, Berge2023, Stromdahl2025, Tonizzo2026, Kahn2021, PerezRodriguez2024, Lin2018,
  Kassis2009, Osaki2020, Jerwood2012, Lambregts2019, Melling2019, Peri2026, Thorburn2025, IrigoyenSierakowski2024,
  Choi2012, Turkeltaub2024, Huang2013, Yang2024, Barr2022, Sossen2026, Thornley2024, MartinGutierrez2016.
- `[INCLUSIVE_ONLY]` (15): Maillart2012, Krus2021, Ishikawa2025, Oldberg2021, Aldemir2026, He2024, Sunnerhagen2026,
  Rojas2013, Peralta2006, and, without an explicit author decision, Fenoll2022, Lambregts2017, Comba2024,
  Gavronski2020, Cubuk2026, Ning2016 (Ning moved here from "not eligible": it reports ROC analysis for mortality).
- Result: primary pool 54 studies (44 with a pooled effect size, 10 per-hour/per-day/non-linear only); sensitivity
  pool 111. Mortality 51 effect sizes from 40 studies: OR 2.49 (2.03-3.13), I2 46%, PI 0.86-7.42; GN 3.27
  (2.59-4.24); GP 1.94 (1.40-2.79); ratio 0.62 (0.43-0.89); trim-and-fill 2.02 (1.65-2.48); sensitivity 2.41 (1.98-2.97).
- 2026-12-15 10:40: R.E.L. confirmed in chat the six studies moved to the sensitivity pool without a marked decision
  (Fenoll2022, Lambregts2017, Comba2024, Gavronski2020, Cubuk2026, Ning2016) and Hsu2014 in the mortality pool.
- 2026-12-15 10:42: R.E.L.: Laupland2024 uses the crude 2x2 (2606/17879 vs 7964/67062); cutpoint 10 h entered.
- 2026-12-15 10:52: R.E.L.: Savithri2011 removed (population criterion). Primary pool 53, sensitivity pool 110.
- 2026-12-15 11:01: R.E.L. agreed to revise the Methods sentence on author verification and to the limitations wording.
  index.qmd (Data extraction paragraph, limitations, AI declaration) and appendix.qmd (Full-text assessment paragraph,
  PRISMA checklist item 9) revised accordingly.

## 2026-12-15 — Figure 1 redrawn so that the flow closes; breakdown of the 4,250 records is partly by subtraction

**What was seen.** Four problems with Figure 1 as drawn from the PRISMA2020 template (raised by R.E.L.): (1) the flow did not close, showing 57 + 43 flowing into 53, with the 47 studies removed or reclassified at verification only in the legend; (2) the 57 baseline studies were labelled "previous version of review", which a feasibility screen is not; (3) "Records excluded (n = 4,250)" included the 1,351 undetected duplicates and the 626 records that never received a decision; (4) the December 2026 rescreen and Huang 2014 were absent and the legend did not show how 110 is reached.

**What was done.** `R/04_prisma_flow.R` now draws the figure with ggplot2 instead of the PRISMA2020 template, which has no slots for these steps. Verification is a drawn step (100 = 57 + 43; 32 removed; 15 moved; 53). The 4,250 box is "Records not taken to full text" with three parts (1,351 + 626 + 2,273). The rescreen (626 = 132 + 494; 13 reports sought; 1 added) and the sensitivity pool (110 = 53 + 15 + 42, where 42 = 40 + Huang 2014 + Ben-Ami 2008) are drawn. `check_counts()` enforces each of these sums. Captions in `index.qmd` and `notebooks/methods.qmd` were rewritten; PRISMA2020 was dropped from the appendix package table.

**Not verified (assistant inference; low to moderate confidence).** The 2,273 is 4,250 - 1,351 - 626, not a count. Its label ("no combined TTP and blood-culture signal, or matched to the preliminary screen") is what the remainder must be by construction, since every record was either tiered or matched to the preliminary screen. The 1,351 and the 3,254 unique records come from `screening_ledger_4605.csv`, which is not in this project or in `ttp_meta_new/new_ttp_metaanalysis`, and their de-duplication rule is not recorded. An independent rebuild from `Triage_NewSearch_2026-05-22.xlsx` and `TTP_Update_Screening_Pool.xlsx`, treating records that share a DOI or a normalised title as one report, gave 3,024 unique reports (not 3,254), 624 deferred with a TTP signal (not 626), 776 with a tier 1-2 signal (not 780) and 1,889 in tiers 3-5 not sought (the appendix gives 2,255). The differences are consistent with a stricter matching rule in the ledger but this was not confirmed. Also, 626 counts unique reports while 1,351 counts records, so the three parts are not on exactly the same basis. Finding the ledger, or recording the rule that produced 3,254, would settle it.

**Not done.** Nothing was rendered. `_dependencies.R` still loads PRISMA2020 and `packages.bib` still has its entry. The submission files under `joi-submission/` were not rebuilt.

## 2026-12-15 — Cabello2010 and Sabatier2015 appear to be the same trial (not yet decided)

**What was seen.** Three studies in appendix Table 2.1 had no reference number because `references.bib` had no entry for their `study_id`: Hamilton2021, Maillart2012 and Cabello2010 (shown as "Sabatier 2014"). Entries for the first two were added from the project's RIS exports (Hamilton: Clin Microbiol Infect 2022;28:136.e7; Maillart: J Med Microb Diagn 2012;1:114, author list confirmed from a citing paper). For the third, the workbook note says that "Cabello2010 actually corresponds to Sabatier et al. 2014 Med Intensiva", and `tbl_study` also has `Sabatier2015` (Med Intensiva 2015;39:135, published online 2014). Both rows are a single-centre RCT in the Sabadell ICU with 52 patients, stopped early, inclusive-only, with a mortality outcome and no effect size.

**Interpretation (assistant inference, not a human check; high confidence).** They are the same report entered twice. No pooled estimate is affected because neither row has an effect size, but the sensitivity pool would be 109 studies, not 110, and Figure 1, its caption, the Methods and appendix section 1.8 quote 110.

**Not done.** The workbook was not changed and no reference was assigned to the "Sabatier 2014" row. Checking the Cabello2010 source PDF against Sabatier 2015 would settle it. `R/03_build_references.R` overwrites `references.bib` when run, which would remove all hand-added entries, including these two.

## 2026-12-15 — Cabello2010 flagged as a duplicate of Sabatier2015; sensitivity pool 110 -> 109 (settles the entry above)

**Decision (R. E. Lewis, 2026-12-15).** `Cabello2010` is a duplicate entry of `Sabatier2015` and is removed from the sensitivity pool.

**What had been seen.** `PDF_Extraction_Inclusion_Exclusion_Report.md` (in `ttp_meta_new/new_ttp_metaanalysis`) records that "PDF file Cabello2010.txt actually contains Sabatier et al 2014 (Med Intensiva)", and `Inclusive_Rescreen_Addendum.md` lists both `Cabello2010` (first author Sabatier, 2014) and `Sabatier2015` among the 40 inclusive-only additions, each with 52 patients and the same mortality figures. The screening pool has one row for this report (DOI 10.1016/j.medin.2013.12.012).

**What changed.** In `tbl_study` of the extraction workbook the notes of `Cabello2010` now begin `[EXCLUDED: duplicate entry of Sabatier2015; ...]`; this is the only cell changed (checked sheet by sheet against the previous file). Table 2.1 has 109 rows. The primary pool (53 studies, 70 effect sizes) and the sensitivity-pool effect sizes (80; 42 studies reporting mortality) are unchanged, so no model was refitted. `R/04_prisma_flow.R` now has `inclusive_rescreen = 39` and `sensitivity_pool = 109` and Figure 1 was redrawn; the figure captions in `index.qmd` and `notebooks/methods.qmd` and appendix section 1.8 (stage 5 table and the closing count) were updated.

**Not verified / not done.** The extraction report gives the title filed under Cabello2010 as "Optimización en la técnica de medida de la presión ...", which is a different article from the PDF that was read; that report was therefore never assessed on its own text (assistant inference from the report, moderate confidence; the title suggests it is not about TTP). Nothing was rendered. `notebooks/mortality-analysis.qmd` still says "Including the 40 inclusive-pool studies" and "a previously-published meta-analysis that included 57 studies". The submission files under `joi-submission/` were not rebuilt.

## 2026-12-23 — Final study selection applied; Chen 2018 persistent bacteremia added; full refit

**Decisions (R. E. Lewis, 2026-12-23).** The adjudicated full-text selection defines the pools: 54 primary and 21 inclusive-only studies (75 in the sensitivity pool). Yang 2024 (Yong-Ye Yang, *Virulence*) enters the primary pool, Huang 2013 returns as inclusive only, Khatib 2006 stays out (overlaps Khatib 2005), Wang 2023 and Ratzinger 2016 enter as inclusive only, and 38 inclusive-only studies leave. The persistent bacteremia comparison in Chen 2018 (5/37 with TTP <10 h, 7/169 with TTP ≥10 h) is added. The selection is not final: Escudero 2022 is undecided.

**Correction to 2026-12-15.** The `Yang2024` excluded on that date is a different report (Eunmi Yang, *Sci Rep* 2024, 10.1038/s41598-024-66520-0). Its rows in all four tables and its reference are renamed `YangE2024`; it stays excluded. `Yang2024` now means the *Virulence* paper.

**What was done.** `data/study_selection.csv` is the list of pools; `R/apply_selection.py` writes it to the workbook flags; `R/rerun_analysis.sh` repeats the whole analysis after a change to either. New extractions are listed for checking in `verification/TTP_new_extractions_2026-12-23.xlsx`. The reference `Wong2016_b` had the title and DOI of `Wong2016_a` and was corrected; `Tonizzo2026` was added (both excluded studies).

| Result | Before | After |
|---|---|---|
| Primary / sensitivity pool | 53 / 109 | 54 / 75 |
| Mortality effect sizes (studies), primary | 50 (39) | 51 (40) |
| Pooled OR (95% CrI) | 2.48 (2.01 to 3.11) | 2.51 (2.03 to 3.16) |
| 95% prediction interval | 0.84 to 7.58 | 0.85 to 7.67 |
| Gram-negative OR | 3.27 (2.59 to 4.24) | 3.35 (2.67 to 4.29) |
| Gram-positive OR | 1.88 (1.33 to 2.73) | 1.88 (1.33 to 2.73) |
| Pooled OR, sensitivity pool | 2.38 (1.95 to 2.96) | 2.51 (2.03 to 3.16) |

Full table: `verification/results_before_after_2026-12-23.csv`. No model had divergent transitions or an Rhat above 1.01.

**Consequence.** The four effect sizes that came only from inclusive-only studies (Chen 2015, Ahn 2023, Deliberato 2012 ×2) all left. The sensitivity pool now has the same mortality data as the primary pool, so that sensitivity analysis is no longer an independent check. The text says so; whether to keep the analysis is for the authors.

**Persistent bacteremia stays unpooled (assistant's choice; to be confirmed).** Three effect sizes are now available, and `notebooks/clinical_failure.qmd` would have pooled them automatically. It no longer does: the definitions (≥7 days; ≥3 days; >3 days of appropriate antibiotics), organisms and effect measures (one risk ratio) differ.

**Outdated numbers found.** The dose-response captions and labels in `notebooks/mortality-analysis.qmd` were typed by hand and were already out of date before this change (Gram-negative 0.44 per doubling of TTP, 11 studies; the data before this change gave 0.43 and 15 studies). They are now computed: Gram-negative 0.42 (0.37 to 0.48), Gram-positive 0.67 (0.63 to 0.72).

**Not verified / not done.** The new values were entered by Claude and await checking by R.E.L.; those for Chen 2018 were supplied by the full-text review and its PDF was not opened. Figure 1 and its captions still show 53 and 109 and wait for the PRISMA counts. The Discussion still says that sample checks found no study wrongly excluded from the primary pool; Yang 2024 was added to the primary pool only at full-text adjudication, so the authors should check that sentence. `joi-submission/` was not rebuilt. The previous fits and workbook are kept locally in `_brms_cache/_archive_before_2026-12-23/`.

## 2026-12-23 (evening) — Escudero 2022 added; three studies reinstated as inclusive only; Figure 1 redrawn

**Decisions (R. E. Lewis, 2026-12-23, "Yes I agree with the recommendations for 1-4").** Escudero 2022 enters the primary pool. Both Lai 2011 letters stay out (they were never in the workbook). Strömdahl 2025, Kahn 2021 and Pérez-Rodríguez 2024 move from excluded to inclusive only. Turkeltaub 2024 stays excluded. Pools: 55 primary, 24 inclusive only, 79 in all, identical study by study to `TTP_PRISMA_2020_flow_v6.xlsx`.

**What was done.** Escudero 2022 was entered from the PDF: in-hospital deaths 71/297 (TTP ≤19.1 h) and 18/108 (>19.1 h); adjusted HR 1.81 (1.08 to 3.05) is in the notes, and the 2×2 counts are pooled, as for the other studies. The pathogens are not reported, so it does not enter the Gram-specific models. Chen 2018 persistent bacteremia (5/37, 7/169, p = 0.043) was confirmed against the PDF. Savithri 2011 is now recorded as not retrieved. The three reinstated studies add no poolable effect size: their estimates concern endocarditis or a composite outcome.

**Results, all models refitted.**

| Result | 53 / 109 studies (start of day) | 54 / 75 | 55 / 79 (now) |
|---|---|---|---|
| Mortality effect sizes (studies) | 50 (39) | 51 (40) | 52 (41) |
| Pooled OR (95% CrI) | 2.48 (2.01 to 3.11) | 2.51 (2.03 to 3.16) | 2.48 (2.02 to 3.10) |
| 95% prediction interval | 0.84 to 7.58 | 0.85 to 7.67 | 0.85 to 7.67 |
| Gram-negative OR | 3.27 (2.59 to 4.24) | 3.35 (2.67 to 4.29) | 3.35 (2.67 to 4.29) |
| Gram-positive OR | 1.88 (1.33 to 2.73) | 1.88 (1.33 to 2.73) | 1.88 (1.33 to 2.73) |

`verification/results_before_after_2026-12-23.csv` compares the start of the day with now; the file ending in `_escudero` compares the last two columns. No divergent transitions; no Rhat above 1.01.

**Figure 1.** `R/04_prisma_flow.R` was rewritten to draw the flow from `data/prisma_counts.csv` (the Counts sheet of the v6 workbook) and stops if the counts do not add up or disagree with `data/study_selection.csv`. Items still open are drawn in orange, including 64 reports with no full-text assessment on file.

**Not done.** The study-selection text in `index.qmd` (Methods, limitations), `notebooks/methods.qmd` and appendix section 1.8 still describes the earlier flow (4,605 records screened, 3,254 unique, 355 reports sought, no dual human screening) and does not match Figure 1. `joi-submission/` was not rebuilt.

## 2026-12-27 — Fenoll 2022 excluded (full text in Spanish)

**Decision (R. E. Lewis, 2026-12-27).** Fenoll 2022 moves from inclusive only to excluded, reason "Not English". Pools: 55 primary, 23 inclusive only, 78 in all.

**Effect on results.** None. Fenoll 2022 had no poolable effect size; the mortality data are still 52 effect sizes from 41 studies in both pools, so no model was refitted.

**What was done.** `data/study_selection.csv`, the workbook flag, the count in the Results of `index.qmd` and appendix section 1.8 (stage 9) were updated. "Twelve of these reported no association with mortality" stays: Fenoll 2022 (p = 0.07) was not one of the twelve.

**Not done.** Figure 1, its two captions and `data/prisma_counts.csv` still say 79 and 24. They wait for the final PRISMA counts, because 64 reports are under review; until then `R/04_prisma_flow.R` and `R/rerun_analysis.sh` stop at the count check. Nothing was rendered. The R library must be restored first: the system version changed, and renv now looks in an empty folder.

**Open: Takahashi 2022.** This primary-pool study (10.4058/jsei.37.48) is recorded as Japanese by its journal (J-STAGE), so the same rule would exclude it. It contributes 11/84 versus 1/161 deaths. Refitted without it, the pooled OR is 2.44 (1.99 to 3.02) instead of 2.48 (2.02 to 3.10), and the Gram-negative OR 3.26 (2.62 to 4.17) instead of 3.35 (2.67 to 4.29). It was not changed; the authors decide. Gavronski 2020 and Martín-Gutiérrez 2017 are listed in PubMed with an English version.

## 2026-12-27 (evening) — Takahashi 2022 excluded; Church 2022 added to the Discussion; full refit

**Decisions (R. E. Lewis, 2026-12-27).** Takahashi 2022 is excluded because it is published in Japanese. Church 2022 (10.2217/fmb-2021-0004) is excluded and, at the author's request, named in the Discussion with the reason.

**Results, all models refitted.** Pools: 54 primary, 23 inclusive only, 77 in all.

| Result | 55 / 78 studies | 54 / 77 (now) |
|---|---|---|
| Mortality effect sizes (studies) | 52 (41) | 51 (40) |
| Pooled OR (95% CrI) | 2.48 (2.02 to 3.10) | 2.43 (1.99 to 3.01) |
| 95% prediction interval | 0.85 to 7.67 | 0.86 to 7.22 |
| Gram-negative OR | 3.35 (2.67 to 4.29) | 3.26 (2.62 to 4.20) |
| Gram-positive OR | 1.88 (1.33 to 2.73) | 1.88 (1.33 to 2.73) |

Full table: `verification/results_before_after_2026-12-27_takahashi.csv`.

**Church 2022.** Excluded because TTP ran from culture start to a verified Gram stain report, not to the instrument's signal. The Discussion gives the null continuous result (adjusted HR 1.00 per hour), the crude 30-day mortality by TTP category and the adjusted categories, all checked against Tables 3 and 4 of the PDF. The non-linear explanation in that paragraph is the assistant's interpretation, for the authors to accept or change. No data were extracted to the workbook.

**Not done.** Figure 1 and its captions still say 79 and 24; they wait for the final PRISMA counts and for the age rule (several primary studies include patients under 18). `SKIP_FIGURE1=1 R/rerun_analysis.sh` repeats the analysis without redrawing it.

**R packages.** The user cache (`~/.cache`) was emptied at 18:34, after the build had finished, which removed the packages that renv links to. They are to be reinstalled inside the project library (`RENV_CONFIG_CACHE_ENABLED=FALSE`), so that this cannot recur.

## 2026-12-27 (night) — Registered analyses that had not been reported

**What was done.** `R/07_registered_analyses.R` runs the analyses registered in PROSPERO but absent from the manuscript, on the current primary pool (51 effect sizes, 40 studies; pooled OR 2.43, 1.99 to 3.01). Results: `verification/registered_*.csv`. Nothing in the manuscript, appendix or pools was changed.

- **Leave one study out:** pooled OR 2.35 to 2.51 over 40 refits; lowest lower limit 1.92.
- **Cumulative by year:** 4.47 (1.83 to 8.47) to 2007 (3 studies; 1 divergent transition), 2.38 to 2.64 from 2016 onwards.
- **Outliers:** the metafor influence diagnostics flag no effect size. Without the three with a studentized residual beyond 1.96 (Deguchi 2024, Prinsloo 2023, Puerta-Alcalde 2019): 2.44 (2.04 to 2.95).
- **Selection models:** 1.55 (1.13 to 2.13) with one cutpoint, 1.36 (0.81 to 2.29) with two, 1.62 (1.17 to 2.16) Bayesian with Uniform(0, 1), 1.61 (1.18 to 2.09) with Beta(2, 5).

**Choices made by the assistant, for the authors to confirm.** The record names no p-value cutpoints: one-sided 0.025, and 0.025 with 0.5, were used. The residual rule was added because no effect size met the influence rule. The selection models treat effect sizes as independent; with one effect size per study (the most precise) the estimates are 1.45, 1.22, 1.53 and 1.56.

**Not done.** GRADE (needs two reviewers).

## 2026-12-30 — Twelve studies excluded on the start of timing; approved manuscript changes; refit in the cloud

**Decision (R. E. Lewis, 2026-12-30).** The 12 primary studies that do not show that TTP was timed from the start of incubation are excluded from the primary and the sensitivity pool. Agreement of the second reviewer (F. P.) is not on record. Timing starts earlier: Hamilton 2021, Keighley 2023, Laupland 2022, Laupland 2024, Paquette 2021, Sowden 2008, Taur 2010. Start not stated: Blackberg 2023, Deguchi 2024, Mandolfo 2020, Papadimitriou-Olivgeris 2023, Zhang 2021. Pools: 42 primary, 23 inclusive only, 65 in the workbook.

**Results, all models refitted.** The 54-study models were first refitted in the same environment and reproduced the results of 27 December.

| Result | 54 primary | 42 primary (now) |
|---|---|---|
| Mortality effect sizes (studies) | 51 (40) | 45 (34) |
| Pooled OR (95% CrI) | 2.43 (1.99 to 3.01) | 2.54 (2.07 to 3.19) |
| 95% prediction interval | 0.86 to 7.23 | 0.96 to 6.97 |
| Gram-negative OR | 3.26 (2.62 to 4.20) | 3.31 (2.61 to 4.28) |
| Gram-positive OR | 1.88 (1.33 to 2.73) | 1.90 (1.27 to 2.84) |
| Trim-and-fill OR | 1.98 (1.62 to 2.41) | 2.03 (1.65 to 2.51) |
| Selection model, one cutpoint | 1.55 (1.13 to 2.13) | 1.73 (1.25 to 2.40) |
| Selection model, two cutpoints | 1.36 (0.81 to 2.29) | 1.56 (0.92 to 2.63) |

Full table: `verification/results_54_vs_42_2026-12-30.csv`. The 54-study pool and its registered analyses are in `verification/pool_54_2026-12-27/`; commit a3379a4 holds everything else. No primary study reports microbiological clearance any more (Mandolfo 2020 was the only one).

**Manuscript changes approved by R. E. Lewis (28 December).** Registration date June 5, 2026, after the searches and screening, with extraction already started; 624 reports screened separately by R. E. L. and F. P.; no study authors contacted; selection models in the abstract, Methods, Results and limitations, with the full table in appendix section 5.8; conclusion that the size of the association is probably overestimated; Laupland 2024 corrected to 88,314 patients and a median TTP of 14 h (checked against the PDF; 109,772 is the number of episodes).

**Proposed, to be confirmed.** The leave-one-out, cumulative and outlier analyses and the result with the 12 studies restored, in the Results and appendix section 5.8.

**Tsai 2025.** No change. The workbook already holds plain TTP (adjusted OR 0.97 per hour, 0.94 to 0.99); 0.95 is the modified TTP and stands only in the note. It is per hour and not pooled.

**Environment.** Cloud container, R 4.5.3, brms 2.23.0, cmdstanr 0.9.0, CmdStan 2.40.0, metafor 5.0-1, Quarto 1.9.35. `renv.lock` records other versions (R 4.6.2, metafor 5.2-1) and was not changed. Run with `LC_CTYPE=C.UTF-8 LC_COLLATE=C`: another sort order changes the order of the rows, refits the models and shifts the pooled OR in the second decimal (2.55, 2.06 to 3.18).

**Not done.** Figure 1, its captions and the flow counts still describe earlier numbers and wait for the final counts. The five studies accepted for the inclusive pool on 28 December (Arendrup 2011, Davies 2023, Ingram 2021, Bouza 2013, Gaifer 2022) are not in the pool yet. Corrected later the same day: only Ingram 2021 lacks extraction rows; the other four have them and only need their pool flag changed. GRADE is drafted outside the manuscript. The LaTeX version (`_freeze/index/execute-results/tex.json`) is out of date because no LaTeX was available. `joi-submission/` was not rebuilt.

**Appendix, stage 7 (30 December, evening).** The sentence saying that the source report of Tsai 2025 was not found was corrected: it was read on 15 December. Not rendered yet; the documents are rebuilt when the final study list is applied.

## 2026-12-30 (evening) — Final study list, GRADE, Figure 1 and flow counts

**Decisions (R. E. Lewis, 2026-12-30; F. Pangallo's agreement reported by R. E. Lewis).** The study decisions, including the 12 timing exclusions, are agreed by both. The timing rule also applies to the inclusive-only studies (13 leave). Savithri 2011 is excluded (start of TTP not defined). The proposals on the 61 May reports and the 12 age-rechecked reports are accepted. Pools: 42 primary, 15 inclusive only, 57 in all. Source: `TTP_PRISMA_2020_flow_v12.xlsx` (project files, `prisma_flow/`); `data/study_selection.csv` and `data/prisma_counts.csv` match it.

**Results.** No model was refitted. None of the changed studies has a poolable effect size, so every pooled estimate stands (mortality OR 2.54, 2.07 to 3.19).

**Ingram 2021** was added to the workbook. Its rows come from the 80% age-recheck sheet (PDF read on 28 December) and the PubMed abstract. Its risk of bias has not been rated.

**GRADE.** Ratings drafted by the assistant (Claude Opus 5.6) and accepted by both authors: low for mortality overall, Gram-negative and Gram-positive; very low for fungal mortality and persistent bacteremia. Summary of findings in the main text (`R/08_grade.R` computes it), reasons in appendix section 5.9. The fungal difference is 88 more (102 fewer to 242 more) and not 89 (103 fewer), as in the draft: the draft used rounded inputs.

**Appendix stage 4.** The 624 reports screened by both authors are the 626 deferred reports; the longer list holds one report twice (Mulholland 1997) and Huang 2014, already read in full.

**Approved text.** Leave-one-out result, result with the 12 studies restored, and the appendix table of registered analyses.

**Wording changed by the assistant, for the authors to check.** The eligibility sentence now states the 80% rule for adults and timing from the start of incubation; the paragraph on the 355 reports was replaced by the final flow (the detail stays in appendix section 1.8); the AI declaration names Claude Opus 5.6.

**Registered criteria.** `R/09_registered_criteria.R` repeats the primary analysis under the registered eligibility criteria: 2.68 (2.15 to 3.42). It is for the deviations text, which is not approved and not in the manuscript.

**Journal build.** Quarto 1.9 read the caption delimiter "." in the extension as a path and printed "_extensions/joi" in every table caption; it is now set in `_quarto-joi.yml`. Figures 2 to 5 are exported at 600 dpi by `R/export_joi_figures.R`.

**Open.** Start of timing in Huang 2014 (no PDF); risk of bias for Ingram 2021; 12 reports for which the reviewers gave different reasons; totals of the first Elicit search; repository DOI.

## 2026-12-31: deviations from the protocol added

R.E.L. approved the wording changed on December 30 and the protocol deviations text. The deviations are in Methods, the limitations and the new appendix section 1.11; the registered-criteria analysis is written to `verification/registered_criteria.csv` by `R/09_registered_criteria.R`.

Changed from the approved draft: the paper says the PROSPERO record "is being amended", because the amendment has no date or version yet; "35 studies and not 42" became "at least seven of the 42 would have been excluded", because Ljungquist 2025 may also include patients under 18.

**Open.** The sentence on who reviewed the full-text decisions is not in the paper: its scope (all reports, or exclusions only) is not confirmed.
