-- Journal profile: Journal of Infection
-- Source: Journal of Infection Guide for Authors (Elsevier), as supplied 2026-12-11.

local body = { "Introduction", "Materials and Methods|Patients and Methods|Methods", "Results", "Discussion" }

return {
  journal = "Journal of Infection",
  short = "J Infect",
  key = "joi",
  spelling = "consistent",          -- American or British, not a mixture
  default_article_type = "original-article",
  abstract_title = "Summary",
  affiliation_marks = "letters",    -- lowercase superscript letters
  show_article_type = false,
  running_title_max = 50,
  keywords = { min = 1, max = 7 },
  highlights = { required = true, min = 3, max = 5, max_chars = 85 },
  default_figures = "separate",     -- figures as separate files; legends on a separate sheet
  default_tables = "end",

  article_types = {
    ["original-article"] = { label = "Original Article", abstract_words = 250, body_sections = body },
    ["review"] = { label = "Review", abstract_words = 250, body_sections = body },
    ["letter"] = { label = "Letter to the Editor", words = 1000, references = 10, display_items = 2,
      no_abstract = true, no_subheadings = true },
  },

  -- Back matter, in output order. Acknowledgements must sit directly before the references.
  back_matter = {
    { key = "funding", title = "Funding", required = true, match = { "^funding", "financial support" },
      hint = "If there was none, use: 'This research did not receive any specific grant from funding agencies in the public, commercial, or not-for-profit sectors.'" },
    { key = "coi", title = "Declaration of competing interest", required = true,
      match = { "conflicts? of interest", "competing interest" },
      hint = "Also complete Elsevier's declarations tool and upload the Word file it produces." },
    { key = "contrib", title = "Author contributions", required = false, match = { "contribution", "credit" } },
    { key = "data", title = "Data availability", required = false,
      match = { "data availability", "data and code", "access to data", "data sharing", "code availability" } },
    { key = "ai", title = "Declaration of generative AI and AI-assisted technologies in the manuscript preparation process",
      required = false, match = { "artificial intelligence", "generative ai", "ai%-assisted", "use of ai" } },
    { key = "ack", title = "Acknowledgements", required = false, match = { "acknowledge?ments?" } },
  },

  references = { style = "Elsevier Vancouver (numbered, square brackets)", et_al_after = 6, doi = true },
}
