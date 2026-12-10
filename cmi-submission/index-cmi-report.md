# CMI compliance report

Journal: Clinical Microbiology and Infection  
Article type: Systematic Review (`cmi: article-type: systematic-review`)  
Source: index.qmd

| Item | Count | Limit | Status |
|---|---|---|---|
| Main text words | 2647 | 3500 | OK |
| Abstract words | 264 | 300 | OK |
| References | 8 | none stated | – |
| Tables / figures | 6 / 7 | none stated | – |

Word count covers the main text from the first to the last body section, excluding abstract, tables, figures, captions, citations and back matter.

## Needs your attention (8)

- Missing section 'Authors' contributions'. Paragraph before the references using the CRediT taxonomy.
- Abstract sections should be: Background; Objectives; Methods; Results; Conclusions. Found: Background; Methods; Results; Conclusions. Missing: Objectives.
- Abstract Methods should carry the labelled sub-items: Data sources, Study eligibility criteria, Participants, Interventions, Assessment of risk of bias, Methods of data synthesis. Not found: Data sources, Study eligibility criteria, Participants, Interventions, Assessment of risk of bias, Methods of data synthesis.
- Corresponding author is missing: email, phone, postal address (affiliation `address` and `postal-code`).
- Caption of `fig-pathogen-posteriors` starts with a hard-coded number ('Figure 1. Po...'); Quarto numbers it automatically, so the label will appear twice.
- 10 unresolved author notes/placeholders remain in the text:
    - [insert run dates and per-database record counts]
    - [confirm the role of the Elicit semantic search tool and PubMed enrichment in this step, and reconcile Alva...]
    - [confirm whether extraction was independently verified]
    - [confirm]
    - [Confirm with all co-authors.]
    - [Confirm.]
    - [None to declare / add acknowledgments.]
    - [Insert repository and DOI, for example an OSF project, once deposited.]
    - [State the model name and version, how authors reviewed outputs, and who is responsible for the final data....]
    - [PROSPERO registration number to be inserted]
- British spelling is required. Possible American spellings (-ize endings are accepted and not flagged):
    - acknowledgments → acknowledgements (1×)
    - analyzed → analysed (1×)
    - bacteremia → bacteraemia (27×)
    - candidemia → candidaemia (1×)
- 1 reference titles look Title Cased; Vancouver style uses sentence case (remove the protecting braces in the .bib or fix by hand).

## Applied automatically (9)

- Conflict of interest, funding, acknowledgement and data sections grouped under 'Transparency declaration'.
- Heading 'Conflicts of interest' renamed to 'Conflict of interest disclosure'.
- Heading 'Acknowledgments' renamed to 'Acknowledgements'.
- Heading 'Data and code availability' renamed to 'Access to data'.
- Heading 'Use of artificial intelligence' renamed to 'Declaration of generative AI and AI-assisted technologies in the manuscript preparation process'.
- 7 figures moved after the references, one per page (CMI wants each figure uploaded as a separate file as well; set `cmi: figures: separate` to export them).
- 6 tables moved after the references, one per page.
- Supplementary material (9 tables/figures) removed from the main file. CMI wants it as a separate PDF titled 'Online Supplement to: <title and authors>' with a table of contents, cited in the text as 'web-only Supplementary Table S1'.
- 5 links to project notebooks converted to plain text (not reachable from Word; cite as supplementary material instead).
- Title page built from the YAML header (article type, title, authors, affiliations, corresponding author).
- Double spacing, wide margins, continuous line numbers, page numbers, Vancouver numbered references with DOIs (first 6 authors, then et al.).

## Passed (0)


## Not checked by this tool

- Reporting guideline checklist (PRISMA, STROBE, CONSORT, ...) uploaded with the submission.
- ICMJE conflict of interest form for every author, matching the Conflict of interest disclosure.
- Numerators and denominators for every percentage; dispersion for means/medians; confidence intervals for effect estimates.
- Sex- and gender-based analysis reporting (SAGER); informed consent / ethics statement in Methods.
- Figure files: TIFF/JPEG at >=300 dpi (halftone), >=500 dpi (combination), >=1000 dpi (line art), or EPS/PDF vector.
- Optional graphical abstract (at least 531 x 1328 px) at revision.
