-- Journal profile: Clinical Microbiology and Infection (CMI)
-- Source: CMI Guide for Authors (retrieved 2026-12-10). All journal-specific
-- rules live in this file so that another journal needs a new profile, not new code.

local original_abstract = { "Objectives", "Methods", "Results", "Conclusions" }
local original_body = { "Introduction", "Methods", "Results", "Discussion" }

return {
  journal = "Clinical Microbiology and Infection",
  short = "CMI",
  spelling = "british",
  default_article_type = "original-article",

  article_types = {
    ["original-article"] = {
      label = "Original Article", words = 2500, abstract_words = 300, references = 30,
      abstract_sections = original_abstract, body_sections = original_body,
      title_note = "Title should be descriptive, not declarative, with the study design as its second part (e.g. '...: a prospective cohort study').",
    },
    ["research-note"] = {
      label = "Research Note", words = 1400, abstract_words = 300, references = 15, display_items = 2,
      abstract_sections = original_abstract, body_sections = original_body,
    },
    ["systematic-review"] = {
      label = "Systematic Review", words = 3500, abstract_words = 300,
      abstract_sections = { "Background", "Objectives", "Methods", "Results", "Conclusions" },
      abstract_subsections = { "Data sources", "Study eligibility criteria", "Participants", "Interventions",
        "Assessment of risk of bias", "Methods of data synthesis" },
    },
    ["systematic-review-diagnostic"] = {
      label = "Systematic Review", words = 3500, abstract_words = 300,
      abstract_sections = { "Background", "Objectives", "Methods", "Results", "Discussion" },
      abstract_subsections = { "Data sources", "Study eligibility criteria", "Participants", "Test/s",
        "Reference standard", "Assessment of risk of bias", "Methods of data synthesis" },
    },
    ["narrative-review"] = {
      label = "Narrative Review", words = 2500, abstract_words = 300, references = 60,
      abstract_sections = { "Background", "Objectives", "Sources", "Content", "Implications" },
    },
    ["commentary"] = { label = "Commentary", words = 1400, references = 12, no_abstract = true },
    ["letter"] = { label = "Letter", words = 800, references = 5, display_items = 1, authors = 6, no_abstract = true },
    ["picture"] = { label = "Picture of a Microorganism", words = 250, references = 1, no_abstract = true },
  },

  -- Back matter, in output order. `match` patterns are tested against the
  -- lower-cased heading text of level-1 sections in the source.
  back_matter = {
    { key = "contrib", title = "Authors' contributions", required = true,
      match = { "contribution", "credit" },
      hint = "Paragraph before the references using the CRediT taxonomy." },
    { key = "transparency", title = "Transparency declaration", required = true, group = {
        { key = "coi", title = "Conflict of interest disclosure", required = true,
          match = { "conflicts? of interest", "competing interest" },
          hint = "Must be identical to the content of the submitted COI forms." },
        { key = "funding", title = "Funding", required = true, match = { "^funding", "financial support" },
          hint = "State how the study was funded, or that no external funding was received." },
        { key = "ack", title = "Acknowledgements", required = false, match = { "acknowledge?ments?" } },
        { key = "data", title = "Access to data", required = false,
          match = { "data availability", "data and code", "access to data", "data sharing", "code availability" },
          hint = "Required for randomized controlled trials (who has full access and who is guarantor)." },
    } },
    { key = "ai", title = "Declaration of generative AI and AI-assisted technologies in the manuscript preparation process",
      required = true, match = { "artificial intelligence", "generative ai", "ai%-assisted", "use of ai" },
      hint = "Required in every submission, including a statement when no AI tools were used." },
  },

  references = { style = "Vancouver numbered", et_al_after = 6, doi = true },
}
