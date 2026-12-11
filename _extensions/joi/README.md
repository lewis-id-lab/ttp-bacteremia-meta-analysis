# joi-docx: Journal of Infection Word manuscripts from Quarto

Renders a Quarto manuscript as a Word file laid out to the Journal of Infection
Guide for Authors, and writes a compliance report next to it.

## Use

    quarto render --profile joi --to joi-docx      # uses _quarto-joi.yml
    ./submit_joi.sh                                # render + collect upload files in joi-submission/

Options (under `format: joi-docx: joi:`):

| Option | Values | Default |
|---|---|---|
| `article-type` | `original-article`, `review`, `letter` | `original-article` |
| `tables` | `end`, `inline` | `end` |
| `figures` | `separate`, `end`, `inline` | `separate` |
| `supplement` | `separate`, `keep` | `separate` |

YAML header fields used: `title`, `running-title` (50 characters at most), `author`
(with `corresponding: true`, `email`, `phone`, `address`), `affiliations`, `abstract`
(250 words at most), `keywords` (1 to 7), `highlights` (3 to 5 items, 85 characters
at most each; written to `<name>-highlights.docx`).

## What it does

- Title page: title, authors with lowercase superscript affiliation letters, full
  affiliations, corresponding author (address, e-mail, telephone), running title.
- Second page: abstract under the heading "Summary", then keywords.
- Checks that Introduction, Methods (or Materials/Patients and Methods), Results and
  Discussion exist; body headings are not renamed.
- Back matter in this order: Funding, Declaration of competing interest, Author
  contributions, Data availability, Declaration of generative AI and AI-assisted
  technologies in the manuscript preparation process, Acknowledgements (directly
  before the references), References.
- Tables after the references, one per page. Figures exported as `Figure_1`, `Figure_2`,
  ... into `<name>-figures/`, with the legends on a separate page.
- References: numbers in square brackets, first six authors then et al., abbreviated
  journal titles, shortened page ranges, DOI as a URL (`joi.csl`).
- Double spacing, continuous line numbers, page numbers (`joi-reference.docx`).

All journal rules live in `joi-profile.lua`.

## Limits

- Supplementary material is removed from the main file, not built.
- Tables made with gt keep their own formatting.
- Spelling is only checked for a mixture of American and British forms.
- The guide asks for LTWA journal abbreviations; unknown journals are listed in the
  report (add them to `journal-abbreviations.lua`).
