# cmi-docx

Quarto format that renders a manuscript as a Word file laid out to the
*Clinical Microbiology and Infection* Guide for Authors, and writes a
compliance report next to it.

## Use

In the project (or document) YAML, or in a profile such as `_quarto-cmi.yml`:

```yaml
format:
  cmi-docx:
    cmi:
      article-type: systematic-review  # original-article | research-note | systematic-review |
                                       # systematic-review-diagnostic | narrative-review |
                                       # commentary | letter | picture
      tables: end          # end | inline
      figures: end         # end | inline | separate (legends in text, files exported)
      supplement: separate # separate (removed from main file) | keep
      restructure: true    # group/rename back matter to CMI headings
      notebook-links: strip
```

```bash
quarto render --profile cmi --to cmi-docx
```

Output: `<name>.docx` and `<name>-cmi-report.md` in the output directory.

## What it does

- Title page from the YAML header: article type, title, authors, affiliations,
  corresponding author (`corresponding: true`, `email`, `phone`, `fax`, and a full
  postal `address` on the author, or affiliation `address` and `postal-code`), running title, keywords.
- Abstract on its own page; structure and length checked for the article type.
- Double spacing, 2.5 cm margins, continuous line numbers, page numbers, en-GB.
- Back matter regrouped as: Authors' contributions; Transparency declaration
  (Conflict of interest disclosure, Funding, Acknowledgements, Access to data);
  Declaration of generative AI; References. Existing sections are recognised by
  heading and renamed. Missing sections are reported, never invented.
- Vancouver numbered references: [n] in text, first 6 authors then et al., NLM
  journal abbreviations (`cmi-journals.lua`), shortened page ranges, DOI.
  Only cited entries are kept.
- Tables and figures after the references, one per page; or figure files exported.
- Report: word, abstract, reference and display-item counts against the limits,
  American spellings, leftover placeholders, missing DOIs or abbreviations.

## Files

| File | Purpose |
|---|---|
| `cmi-profile.lua` | All journal rules. A new journal is a new profile. |
| `cmi-pre.lua` | Restructuring, checks, report (runs before Quarto's filters). |
| `cmi-post.lua` | Title and abstract pages (runs after Quarto's filters). |
| `cmi.csl` | Reference style, matched to the guide's examples. |
| `cmi-journals.lua` | Journal abbreviations. |
| `cmi-reference.docx` | Word styles and page setup. Rebuild with `make_reference.py`. |

## Limits of this version

- The supplement is removed, not built. Render it separately as a PDF.
- Tables produced by gt keep gt's own Word formatting.
- Journal rules were taken from the guide as retrieved on 2026-12-10.
