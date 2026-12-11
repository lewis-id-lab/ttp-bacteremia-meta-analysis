-- joi-pre.lua  (runs before Quarto's own filters)
-- Restructures a Quarto manuscript to the Journal of Infection Guide for Authors and writes a
-- compliance report. It never invents content: missing items are reported.

local stringify = pandoc.utils.stringify
local profile  = dofile(quarto.utils.resolve_path("joi-profile.lua"))
local journals = dofile(quarto.utils.resolve_path("journal-abbreviations.lua"))

local floats, float_by_id = {}, {}

-- ---------------------------------------------------------------- helpers
local function pagebreak()
  return pandoc.RawBlock("openxml", '<w:p><w:r><w:br w:type="page"/></w:r></w:p>')
end

local function opt(meta, key, default)
  local c = meta.joi
  if type(c) == "table" and c[key] ~= nil then return stringify(c[key]) end
  return default
end

local function lower(s) return pandoc.text.lower(s) end
local function trim(s) return (s:gsub("^%s+", ""):gsub("%s+$", "")) end

local function count_words(blocks)
  local n = 0
  pandoc.Div(blocks):walk {
    Cite = function() return pandoc.Str("") end,
    Note = function() return pandoc.Str("") end,
    Math = function() n = n + 1 end,
    Code = function() n = n + 1 end,
    Str = function(s) if s.text:match("[%w\195-\201]") then n = n + 1 end end,
  }
  return n
end

local function float_ids(b)
  local ids = {}
  if b.t ~= "Div" then return ids end
  if b.classes:includes("jfmt-float") then ids[#ids + 1] = b.attributes["jfmt-id"] end
  b:walk { Div = function(d)
    if d.classes:includes("jfmt-float") then ids[#ids + 1] = d.attributes["jfmt-id"] end
  end }
  return ids
end

local function unwrap(blocks)
  return pandoc.Blocks(blocks):walk { Div = function(d)
    if d.classes:includes("jfmt-float") then return {} end
  end }
end

local crossref_prefixes = { "fig", "tbl", "sec", "eq", "lst", "thm", "lem", "cor", "prp", "cnj", "def", "exm", "exr", "sol", "rem", "apx", "suppfig", "supptbl" }
local function is_crossref(id)
  if float_by_id[id] then return true end
  for _, p in ipairs(crossref_prefixes) do
    if id:sub(1, #p + 1) == p .. "-" then return true end
  end
  return false
end

local function collect_cites(blocks, set, order)
  pandoc.Div(blocks):walk { Cite = function(c)
    for _, ci in ipairs(c.citations) do
      if not is_crossref(ci.id) and not set[ci.id] then set[ci.id] = true; order[#order + 1] = ci.id end
    end
  end }
end

local function file_copy(from, to)
  local i = io.open(from, "rb"); if not i then return false end
  local data = i:read("a"); i:close()
  local o = io.open(to, "wb"); if not o then return false end
  o:write(data); o:close(); return true
end

-- ---------------------------------------------------------------- spelling
local us_exact = {
  color = "colour", colors = "colours", colored = "coloured", center = "centre", centers = "centres",
  tumor = "tumour", tumors = "tumours", favor = "favour", favorable = "favourable", unfavorable = "unfavourable",
  behavior = "behaviour", behaviors = "behaviours", labor = "labour", harbor = "harbour", harbored = "harboured",
  diarrhea = "diarrhoea", edema = "oedema", fecal = "faecal", feces = "faeces", pediatric = "paediatric",
  pediatrics = "paediatrics", orthopedic = "orthopaedic", estrogen = "oestrogen", cecum = "caecum",
  celiac = "coeliac", cesarean = "caesarean", dyspnea = "dyspnoea", apnea = "apnoea", maneuver = "manoeuvre",
  program = "programme (unless computer program)", programs = "programmes (unless computer programs)",
  labeled = "labelled", labeling = "labelling", modeled = "modelled", modeling = "modelling",
  traveled = "travelled", traveling = "travelling", traveler = "traveller", travelers = "travellers",
  canceled = "cancelled", counseling = "counselling", enroll = "enrol", enrollment = "enrolment",
  fulfill = "fulfil", acknowledgment = "acknowledgement", acknowledgments = "acknowledgements",
  aging = "ageing", artifact = "artefact", artifacts = "artefacts", gray = "grey", defense = "defence",
  liter = "litre", liters = "litres", fiber = "fibre", fibers = "fibres", aluminum = "aluminium",
  mold = "mould", molds = "moulds", skeptical = "sceptical", catalog = "catalogue", gynecology = "gynaecology",
  gynecologic = "gynaecological", leukemia = "leukaemia", anemia = "anaemia", ischemia = "ischaemia",
  ischemic = "ischaemic", anemic = "anaemic", leukemic = "leukaemic", bacteremic = "bacteraemic",
  candidemic = "candidaemic", septicemic = "septicaemic", hyperglycemic = "hyperglycaemic",
  hypoglycemic = "hypoglycaemic", glycemic = "glycaemic", viremic = "viraemic",
}
local emia_ok = { academia = true }
local function us_spelling(word)
  local w = word:lower()
  if us_exact[w] then return us_exact[w] end
  if w:match("yze[sd]?$") or w:match("yzing$") then return (w:gsub("yz", "ys")) end
  if (w:match("emia$") or w:match("emias$")) and not w:match("aemias?$") and not emia_ok[w] then
    return (w:gsub("emia", "aemia"))
  end
  if w:match("^hem[ao]") and #w > 5 then return "hae" .. w:sub(3) end
  if w:match("^anesthe") then return "anaesthe" .. w:sub(8) end
  if w:match("^esophag") then return "o" .. w end
  if w:match("^etiolog") then return "a" .. w end
  return nil
end

local function spelling_scan(text)
  local hits, order = {}, {}
  for word in text:gmatch("%a+") do
    local s = us_spelling(word)
    if s then
      local k = word:lower()
      if not hits[k] then hits[k] = { n = 0, to = s }; order[#order + 1] = k end
      hits[k].n = hits[k].n + 1
    end
  end
  return hits, order
end

-- ---------------------------------------------------------------- floats
local stamp = { FloatRefTarget = function(float)
  local id = float.identifier or ""
  local src
  local content = float.content
  if content and content.walk then
    content:walk { Image = function(im) src = src or im.src end }
  end
  local rec = { id = id, type = float.type, caption = float.caption_long, src = src }
  floats[#floats + 1] = rec; float_by_id[id] = rec
  -- leave a marker inside the float so that the document-level pass can see
  -- which top-level blocks hold which float; markers are removed afterwards
  local marker = pandoc.Div({}, pandoc.Attr("", { "jfmt-float" }, { ["jfmt-id"] = id }))
  if pandoc.utils.type(content) == "Blocks" then
    content:insert(marker)
    float.content = content
  else
    float.content = pandoc.Blocks { content, marker }
  end
  return float
end }

-- ---------------------------------------------------------------- main
local function match_any(text, patterns)
  for _, p in ipairs(patterns) do if text:match(p) then return true end end
  return false
end

local function classify_h1(text)
  local t = lower(text)
  if t:match("^references?$") or t:match("^bibliography$") then return "refs" end
  if t:match("transparency declaration") then return "transparency" end
  for _, item in ipairs(profile.back_matter) do
    if item.group then
      for _, child in ipairs(item.group) do if match_any(t, child.match) then return child.key end end
    elseif match_any(t, item.match) then return item.key end
  end
  return nil
end

local function process(doc)
  if not FORMAT:match("docx") then return doc end
  local meta = doc.meta
  local type_key = opt(meta, "article-type", profile.default_article_type)
  local atype = profile.article_types[type_key]
  local issues, applied, passed = {}, {}, {}
  local function issue(s) issues[#issues + 1] = s end
  local function did(s) applied[#applied + 1] = s end
  local function ok(s) passed[#passed + 1] = s end
  if not atype then
    issue("Unknown `joi: article-type: " .. type_key .. "`; using original-article limits.")
    type_key = "original-article"; atype = profile.article_types[type_key]
  end
  local tables_mode = opt(meta, "tables", profile.default_tables or "end")
  local figures_mode = opt(meta, "figures", profile.default_figures or "end")
  local supp_mode = opt(meta, "supplement", "separate")
  local restructure = opt(meta, "restructure", "true") ~= "false"
  local link_mode = opt(meta, "notebook-links", "strip")

  -- 1. split off the supplement (first level-1 header with class .appendix or titled Supplement...)
  local main, supp, tail = pandoc.Blocks {}, pandoc.Blocks {}, pandoc.Blocks {}
  local in_supp = false
  for _, b in ipairs(doc.blocks) do
    if b.t == "Header" and b.level == 1 then
      local t = lower(stringify(b.content))
      if b.classes:includes("appendix") or t:match("^supplement") or t:match("^online supplement") or t:match("^appendix") then
        in_supp = true
      end
    end
    if in_supp and b.t == "Div" and b.classes:includes("hidden") and #b.content == 0 then tail:insert(b)
    elseif in_supp then supp:insert(b) else main:insert(b) end
  end

  -- 2. sections of the main document
  local sections, cur = {}, { blocks = pandoc.Blocks {} }
  sections[1] = cur
  for _, b in ipairs(main) do
    if b.t == "Header" and b.level == 1 then
      cur = { header = b, title = stringify(b.content), blocks = pandoc.Blocks {} }
      cur.key = classify_h1(cur.title)
      sections[#sections + 1] = cur
    else
      cur.blocks:insert(b)
    end
  end

  -- 3. body: pull floats, count words
  local body, back, refs_div = {}, {}, nil
  local tables_end, figures_end = pandoc.Blocks {}, {}
  local n_tables, n_figures, words = 0, 0, 0
  local body_titles = {}
  local fig_order = {}
  for _, s in ipairs(sections) do
    if s.key == "refs" then
      for _, b in ipairs(s.blocks) do if b.t == "Div" and b.identifier == "refs" then refs_div = b end end
    elseif s.key then
      back[s.key] = s
    else
      local kept, text_blocks = pandoc.Blocks {}, pandoc.Blocks {}
      for _, b in ipairs(s.blocks) do
        local ids = float_ids(b)
        if #ids > 0 then
          local rec = float_by_id[ids[1]]
          if rec and rec.type == "Table" then
            n_tables = n_tables + 1
            if tables_mode == "end" then tables_end:insert(pagebreak()); tables_end:insert(b) else kept:insert(b) end
          else
            n_figures = n_figures + 1
            fig_order[#fig_order + 1] = rec
            if figures_mode == "inline" then kept:insert(b) else figures_end[#figures_end + 1] = b end
          end
        else
          kept:insert(b)
          if not (b.t == "Div" and (b.classes:includes("hidden") or b.classes:includes("cell"))) then text_blocks:insert(b) end
        end
      end
      s.blocks = kept
      if s.header then
        words = words + count_words(text_blocks)
        body_titles[#body_titles + 1] = s.title
      end
      body[#body + 1] = s
    end
  end

  -- 4. back matter in journal order
  local back_blocks = pandoc.Blocks {}
  local function add_section(level, title, s)
    back_blocks:insert(pandoc.Header(level, title, pandoc.Attr("", { "unnumbered" })))
    back_blocks:extend(s.blocks)
    if lower(s.title) ~= lower(title) then did("Heading '" .. s.title .. "' renamed to '" .. title .. "'.") end
  end
  if restructure then
    for _, item in ipairs(profile.back_matter) do
      if item.group then
        if back.transparency then
          back_blocks:insert(back.transparency.header); back_blocks:extend(back.transparency.blocks)
          local sub = lower(stringify(pandoc.Div(back.transparency.blocks)))
          for _, child in ipairs(item.group) do
            if child.required and not match_any(sub, child.match) then
              issue("Transparency declaration has no '" .. child.title .. "' part. " .. (child.hint or ""))
            end
          end
        else
          local any = false
          for _, child in ipairs(item.group) do if back[child.key] then any = true end end
          if any then
            back_blocks:insert(pandoc.Header(1, item.title, pandoc.Attr("", { "unnumbered" })))
            did("Conflict of interest, funding, acknowledgement and data sections grouped under '" .. item.title .. "'.")
          end
          for _, child in ipairs(item.group) do
            if back[child.key] then add_section(2, child.title, back[child.key])
            elseif child.required then issue("Missing '" .. child.title .. "' in the Transparency declaration. " .. (child.hint or "")) end
          end
        end
      elseif back[item.key] then
        add_section(1, item.title, back[item.key])
      elseif item.required then
        issue("Missing section '" .. item.title .. "'. " .. (item.hint or ""))
      end
    end
  else
    for _, s in ipairs(sections) do
      if s.key and s.key ~= "refs" then back_blocks:insert(s.header); back_blocks:extend(s.blocks) end
    end
  end

  -- 5. figures at the end / as separate files
  local figure_blocks = pandoc.Blocks {}
  if figures_mode == "separate" and #fig_order > 0 then
    local out = quarto.doc.output_file or "manuscript.docx"
    local dir = pandoc.path.directory(out)
    local stem = pandoc.path.filename(out):gsub("%.docx$", "")
    local figdir = pandoc.path.join { dir, stem .. "-figures" }
    pcall(pandoc.system.make_directory, figdir, true)
    local indir = pandoc.path.directory(quarto.doc.input_file or ".")
    figure_blocks:insert(pagebreak())
    figure_blocks:insert(pandoc.Header(1, "Figure legends", pandoc.Attr("", { "unnumbered" })))
    local copied = 0
    for i, rec in ipairs(fig_order) do
      local cap = pandoc.utils.blocks_to_inlines(rec.caption and pandoc.Blocks(rec.caption) or {})
      local inl = pandoc.Inlines { pandoc.Strong { pandoc.Str("Figure " .. i .. ".") }, pandoc.Space() }
      inl:extend(cap)
      figure_blocks:insert(pandoc.Para(inl))
      if rec.src then
        local ext = rec.src:match("(%.[%w]+)$") or ".png"
        local from = pandoc.path.is_absolute(rec.src) and rec.src or pandoc.path.join { indir, rec.src }
        if file_copy(from, pandoc.path.join { figdir, "Figure_" .. i .. ext }) then copied = copied + 1 end
      end
    end
    did(copied .. " of " .. #fig_order .. " figure files copied to '" .. stem .. "-figures/' for separate upload; legends listed after the references.")
  elseif figures_mode ~= "inline" then
    for _, b in ipairs(figures_end) do figure_blocks:insert(pagebreak()); figure_blocks:insert(b) end
    if #figures_end > 0 then did(#figures_end .. " figures moved after the references, one per page (the journal wants each figure uploaded as a separate file; set `joi: figures: separate` to export them).") end
  end
  if tables_mode == "end" and n_tables > 0 then did(n_tables .. " tables moved after the references, one per page.") end

  -- 6. assemble
  local out = pandoc.Blocks {}
  for _, s in ipairs(body) do
    if s.header then out:insert(s.header) end
    out:extend(s.blocks)
  end
  out:extend(back_blocks)
  out:insert(pagebreak())
  out:insert(pandoc.Header(1, "References", pandoc.Attr("references", { "unnumbered" })))
  out:insert(refs_div or pandoc.Div({}, pandoc.Attr("refs")))
  out:extend(tables_end)
  out:extend(figure_blocks)
  local n_supp_floats = 0
  for _, b in ipairs(supp) do n_supp_floats = n_supp_floats + #float_ids(b) end
  if #supp > 0 then
    if supp_mode == "keep" then
      out:insert(pagebreak()); out:extend(supp)
      issue("Supplementary material kept in the main file (`joi: supplement: keep`); its tables and figures continue the main numbering. The journal publishes supplementary files exactly as received, so supply them as separate files.")
    else
      did("Supplementary material (" .. n_supp_floats .. " tables/figures) removed from the main file. Submit it as separate supplementary files, each with a concise caption and cited in the text; they are published exactly as received.")
    end
  end
  out:extend(tail)

  -- 7. links to notebooks cannot be followed from Word
  local n_links = 0
  out = out:walk { Link = function(l)
    if l.target:match("%.qmd") or l.target:match("%.ipynb") then
      n_links = n_links + 1
      if link_mode == "strip" then return l.content end
    end
  end }
  if n_links > 0 then
    if link_mode == "strip" then did(n_links .. " links to project notebooks converted to plain text (not reachable from Word; cite as supplementary material instead).")
    else issue(n_links .. " links point to project notebooks and will not work in Word.") end
  end

  -- 8. references: cited entries only, journal abbreviations, DOI check
  local cite_set, cite_order = {}, {}
  collect_cites(out, cite_set, cite_order)
  local n_refs = #cite_order
  local unmatched, no_doi, title_case = {}, {}, 0
  local okr, refs = pcall(pandoc.utils.references, pandoc.Pandoc(out, meta))
  if okr and refs and #refs > 0 then
    for _, r in ipairs(refs) do
      local ct = r["container-title"] and stringify(r["container-title"]) or nil
      if ct then
        local fixed = ct:gsub("\\?&amp;", "&")
        if fixed ~= ct then r["container-title"] = fixed; ct = fixed end
        if not r["container-title-short"] then
          local key = lower(ct):gsub("^the ", "")
          local abbr = journals[key] or journals[key:gsub(" & ", " and ")]
          if abbr then r["container-title-short"] = abbr
          elseif ct:match("%s") then unmatched[#unmatched + 1] = ct end
        end
      end
      local ti = r.title and stringify(r.title) or ""
      if ti:match("&amp;") then r.title = ti:gsub("\\?&amp;", "&") end
      local caps, long = 0, 0
      for w in ti:gmatch("%a%a%a%a+") do long = long + 1; if w:match("^%u%l") then caps = caps + 1 end end
      if long >= 5 and caps / long > 0.6 then title_case = title_case + 1 end
      if not (r.DOI or r.doi) then no_doi[#no_doi + 1] = r.id end
    end
    meta.references = refs
    meta.bibliography = nil
    n_refs = #refs
  end
  if opt(meta, "csl", "true") ~= "false" then meta.csl = quarto.utils.resolve_path("joi.csl") end

  -- 9. checks
  local rows = {}
  local function row(item, value, limit)
    local status = "–"
    if limit then status = (value <= limit) and "OK" or ("**over by " .. (value - limit) .. "**") end
    rows[#rows + 1] = "| " .. item .. " | " .. value .. " | " .. (limit or "none stated") .. " | " .. status .. " |"
    if limit and value > limit then issue(item .. ": " .. value .. " (limit " .. limit .. " for a " .. atype.label .. ").") end
  end
  row("Main text words", words, atype.words)

  local abstract_blocks = pandoc.Blocks {}
  if meta.abstract then
    if pandoc.utils.type(meta.abstract) == "Blocks" then abstract_blocks = meta.abstract
    else abstract_blocks = pandoc.Blocks { pandoc.Para(pandoc.Inlines(meta.abstract)) } end
  end
  if atype.no_abstract then
    if #abstract_blocks > 0 then
      did("Abstract left out of the manuscript file: a " .. atype.label .. " is published without one (paste 4-5 descriptive sentences into the submission system's abstract box).")
    end
  else
    if #abstract_blocks == 0 then issue("No abstract in the YAML header.")
    else
      row("Abstract words", count_words(abstract_blocks), atype.abstract_words)
      local found, found_list = {}, {}
      for _, b in ipairs(abstract_blocks) do
        local name
        if b.t == "Header" then name = stringify(b.content)
        elseif (b.t == "Para" or b.t == "Plain") and b.content[1] and b.content[1].t == "Strong" then name = stringify(b.content[1]) end
        if name then
          name = trim(name:gsub("[%.:]+%s*$", ""))
          found[lower(name)] = true; found_list[#found_list + 1] = name
        end
      end
      if atype.abstract_sections then
        local missing = {}
        for _, s in ipairs(atype.abstract_sections) do if not found[lower(s)] then missing[#missing + 1] = s end end
        local want = table.concat(atype.abstract_sections, "; ")
        if #missing > 0 then
          issue("Abstract sections should be: " .. want .. ". Found: " .. (#found_list > 0 and table.concat(found_list, "; ") or "none") .. ". Missing: " .. table.concat(missing, "; ") .. ".")
        else ok("Abstract has the required sections (" .. want .. ").") end
        if atype.abstract_subsections then
          local atext = lower(stringify(pandoc.Div(abstract_blocks)))
          local miss = {}
          for _, s in ipairs(atype.abstract_subsections) do if not atext:find(lower(s), 1, true) then miss[#miss + 1] = s end end
          if #miss > 0 then issue("Abstract Methods should carry the labelled sub-items: " .. table.concat(atype.abstract_subsections, ", ") .. ". Not found: " .. table.concat(miss, ", ") .. ".") end
        end
      end
    end
  end
  row("References", n_refs, atype.references)
  if atype.display_items then row("Tables + figures", n_tables + n_figures, atype.display_items)
  else rows[#rows + 1] = "| Tables / figures | " .. n_tables .. " / " .. n_figures .. " | none stated | – |" end

  if atype.body_sections then
    local have = {}
    for _, t in ipairs(body_titles) do have[lower(t)] = true end
    local miss = {}
    for _, s in ipairs(atype.body_sections) do
      local found_one = false
      for alt in s:gmatch("[^|]+") do if have[lower(alt)] then found_one = true end end
      if not found_one then miss[#miss + 1] = (s:gsub("|", " or ")) end
    end
    if #miss > 0 then issue("Main text should have the sections: " .. (table.concat(atype.body_sections, "; "):gsub("|", " or ")) .. ". Found: " .. table.concat(body_titles, "; ") .. ".")
    else ok("Main text has the required sections.") end
  end
  if atype.no_subheadings and #body_titles > 0 then issue("A " .. atype.label .. " should not contain subheadings.") end

  -- running title, keywords, highlights
  if profile.running_title_max then
    local rt = meta["running-title"] and stringify(meta["running-title"]) or ""
    if rt == "" then issue("No running title (`running-title:` in the YAML header; at most " .. profile.running_title_max .. " characters).")
    elseif #rt > profile.running_title_max then issue("Running title is " .. #rt .. " characters; the limit is " .. profile.running_title_max .. ".")
    else ok("Running title within " .. profile.running_title_max .. " characters (" .. #rt .. ").") end
  end
  if profile.keywords then
    local kws = {}
    if meta.keywords then
      if pandoc.utils.type(meta.keywords) == "List" then for _, k in ipairs(meta.keywords) do kws[#kws + 1] = stringify(k) end
      else kws[1] = stringify(meta.keywords) end
    end
    if #kws < profile.keywords.min or #kws > profile.keywords.max then
      issue("Keywords: " .. #kws .. " given; the journal requires " .. profile.keywords.min .. " to " .. profile.keywords.max .. ".")
    else ok(#kws .. " keywords.") end
    local multi = {}
    for _, k in ipairs(kws) do if k:match(" and ") or k:match(" of ") then multi[#multi + 1] = k end end
    if #multi > 0 then issue("Avoid keywords built with 'and' or 'of': " .. table.concat(multi, "; ") .. ".") end
  end
  local highlights = {}
  if profile.highlights then
    if meta.highlights and pandoc.utils.type(meta.highlights) == "List" then
      for _, h in ipairs(meta.highlights) do highlights[#highlights + 1] = stringify(h) end
    end
    local hp = profile.highlights
    if #highlights == 0 then
      issue("No highlights. The journal requires " .. hp.min .. " to " .. hp.max .. " bullet points of at most " .. hp.max_chars .. " characters each, as a separate file; add a `highlights:` list to the YAML header and the file is written for you.")
    else
      if #highlights < hp.min or #highlights > hp.max then issue("Highlights: " .. #highlights .. " given; the journal requires " .. hp.min .. " to " .. hp.max .. ".") end
      for i, h in ipairs(highlights) do
        local n = pandoc.text.len(h)
        if n > hp.max_chars then issue("Highlight " .. i .. " is " .. n .. " characters (limit " .. hp.max_chars .. "): '" .. h .. "'") end
      end
      local outfile = quarto.doc.output_file
      if outfile then
        local items = {}
        for _, h in ipairs(highlights) do items[#items + 1] = { pandoc.Plain { pandoc.Str(h) } } end
        local hdoc = pandoc.Pandoc({ pandoc.Header(1, "Highlights"), pandoc.BulletList(items) })
        local okw, bytes = pcall(pandoc.write, hdoc, "docx")
        local hpath = outfile:gsub("%.docx$", "") .. "-highlights.docx"
        if okw then
          local f = io.open(hpath, "wb"); if f then f:write(bytes); f:close(); did("Highlights written to '" .. pandoc.path.filename(hpath) .. "' for separate upload.") end
        else issue("Could not write the highlights file.") end
      end
    end
  end
  if atype.title_note then
    local title = meta.title and stringify(meta.title) or ""
    if not title:match(":") then issue(atype.title_note) end
  end

  -- title page
  local authors = meta["by-author"] or {}
  if #authors == 0 then issue("No authors in the YAML header.") end
  if atype.authors and #authors > atype.authors then issue("A " .. atype.label .. " may have at most " .. atype.authors .. " authors; found " .. #authors .. ".") end
  local corr
  for _, a in ipairs(authors) do
    local name = a.name and a.name.literal and stringify(a.name.literal) or "?"
    if not a.affiliations or #a.affiliations == 0 then issue("Author " .. name .. " has no affiliation.") end
    if a.attributes and a.attributes.corresponding and stringify(a.attributes.corresponding) == "true" then corr = corr or a end
    if a.attributes and a.attributes.corresponding == true then corr = corr or a end
  end
  if #authors > 0 and not corr then issue("No corresponding author (`corresponding: true`). The journal needs one, with full postal address, e-mail and telephone.")
  elseif corr then
    local need = {}
    if not corr.email then need[#need + 1] = "email" end
    if not corr.phone then need[#need + 1] = "phone" end
    local af = corr.affiliations and corr.affiliations[1] or {}
    local addr = (corr.metadata and corr.metadata.address) or corr.address
    if not (addr or af.address or af["postal-code"]) then need[#need + 1] = "postal address (author `address`, or affiliation `address` and `postal-code`)" end
    if #need > 0 then issue("Corresponding author is missing: " .. table.concat(need, ", ") .. ".") else ok("Corresponding author details complete.") end
  end

  -- captions with hard-coded numbers
  for _, rec in ipairs(floats) do
    local c = rec.caption and stringify(rec.caption) or ""
    if c:match("^Figure%s+%d") or c:match("^Table%s+%d") or c:match("^Fig%.%s*%d") then
      issue("Caption of `" .. rec.id .. "` starts with a hard-coded number ('" .. c:sub(1, 12) .. "...'); Quarto numbers it automatically, so the label will appear twice.")
    end
  end

  -- spelling and placeholders
  local all_text = stringify(pandoc.Div(out)) .. " " .. stringify(pandoc.Div(abstract_blocks)) .. " " .. (meta.title and stringify(meta.title) or "")
  local hits, horder = spelling_scan(all_text)
  local placeholders = {}
  for br in stringify(pandoc.Div(out)):gmatch("%b[]") do
    local l = lower(br)
    if l:match("confirm") or l:match("insert") or l:match("to be ") or l:match("^%[add ") or l:match("^%[state ") or l:match("to declare") or l:match("todo") or l:match("tbd") then
      placeholders[#placeholders + 1] = br
    end
  end
  for _, k in ipairs({ "prospero", "funding" }) do
    if meta[k] and stringify(meta[k]):match("to be inserted") then placeholders[#placeholders + 1] = stringify(meta[k]) end
  end

  -- 10. report
  local L = {}
  local function w(s) L[#L + 1] = s end
  w("# Journal of Infection compliance report"); w("")
  w("Journal: " .. profile.journal .. "  "); w("Article type: " .. atype.label .. " (`joi: article-type: " .. type_key .. "`)  ")
  w("Source: " .. pandoc.path.filename(quarto.doc.input_file or "")); w("")
  w("| Item | Count | Limit | Status |"); w("|---|---|---|---|")
  for _, r in ipairs(rows) do w(r) end
  w(""); w("Word count covers the main text from the first to the last body section, excluding abstract, tables, figures, captions, citations and back matter."); w("")
  local uk_list = {}
  if profile.spelling == "consistent" then
    local uk = {}
    for word in all_text:gmatch("%a+") do
      local l = word:lower()
      if l:match("aemi[ac]") or l:match("^haem") or l:match("^paediatric") or l:match("colour") or l:match("^centre") or l:match("tumour") or l == "analyse" or l == "analysed" or l == "analysing" or l:match("^randomi[s]ed$") or l:match("^standardi[s]ed$") or l:match("oedema") or l:match("faec") or l:match("diarrhoea") or l:match("behaviour") or l:match("favour") then uk[l] = (uk[l] or 0) + 1 end
    end
    for k, n in pairs(uk) do uk_list[#uk_list + 1] = k .. " (" .. n .. "×)" end
    table.sort(uk_list)
  end
  local spelling_flag = #horder > 0 and (profile.spelling ~= "consistent" or #uk_list > 0)
  local n_attention = #issues + (spelling_flag and 1 or 0) + (#placeholders > 0 and 1 or 0) + (#unmatched > 0 and 1 or 0) + (#no_doi > 0 and 1 or 0) + (title_case > 0 and 1 or 0)
  w("## Needs your attention (" .. n_attention .. ")"); w("")
  for _, s in ipairs(issues) do w("- " .. s) end
  if #placeholders > 0 then
    w("- " .. #placeholders .. " unresolved author notes/placeholders remain in the text:")
    for i, p in ipairs(placeholders) do if i <= 25 then w("    - " .. (#p > 110 and (p:sub(1, 107) .. "...]") or p)) end end
  end
  if #horder > 0 and profile.spelling == "consistent" then
    if #uk_list > 0 then
      w("- Spelling is mixed; the journal accepts American or British English but not both. American forms found:")
      table.sort(horder)
      for _, k in ipairs(horder) do w("    - " .. k .. " (" .. hits[k].n .. "×)") end
      w("    British forms found: " .. table.concat(uk_list, ", ") .. ".")
    end
  elseif #horder > 0 then
    w("- British spelling is required. Possible American spellings:")
    table.sort(horder)
    for _, k in ipairs(horder) do w("    - " .. k .. " → " .. hits[k].to .. " (" .. hits[k].n .. "×)") end
  end
  if #unmatched > 0 then
    w("- No journal abbreviation known for " .. #unmatched .. " cited journals (printed in full; add `shortjournal` to the .bib entry or a line to `journal-abbreviations.lua`):")
    for _, j in ipairs(unmatched) do w("    - " .. j) end
  end
  if #no_doi > 0 then w("- References without a DOI (include DOIs where available): " .. table.concat(no_doi, ", ") .. ".") end
  if title_case > 0 then w("- " .. title_case .. " reference titles look Title Cased; Vancouver style uses sentence case (remove the protecting braces in the .bib or fix by hand).") end
  w(""); w("## Applied automatically (" .. #applied .. ")"); w("")
  for _, s in ipairs(applied) do w("- " .. s) end
  w("- Title page built from the YAML header (title, authors, lettered affiliations, corresponding author with address, e-mail and telephone, running title); Summary and keywords on the next page.")
  w("- Single-column layout with double spacing, continuous line numbers and page numbers (the guide sets no spacing rule; this is for reviewers). Numbered references in square brackets with DOIs (first 6 authors, then et al.).")
  w(""); w("## Passed (" .. #passed .. ")"); w("")
  for _, s in ipairs(passed) do w("- " .. s) end
  w(""); w("## Not checked by this tool"); w("")
  w("- Declarations tool: complete Elsevier's competing-interest declarations tool and upload the Word file it produces.")
  w("- Ethics statement for studies with human participants (approval date and reference, or why exempt).")
  w("- Microbe names in full and italic at first mention, then genus abbreviated to its initial; SI units; generic drug names.")
  w("- Figure files: each as a separate file (Figure_1, Figure_2, ...); photographs at 300 dpi or more, line drawings at 1000 dpi or more, or vector EPS/PDF.")
  w("- Supplementary files, each with a concise caption and cited in the text.")
  w("- Optional graphical abstract (at least 1328 pixels wide, landscape).")
  w("")
  local outfile = quarto.doc.output_file
  if outfile then
    local path = outfile:gsub("%.docx$", "") .. "-joi-report.md"
    local f = io.open(path, "w")
    if f then f:write(table.concat(L, "\n")); f:close() end
    io.stderr:write("\n[joi-docx] " .. atype.label .. ": " .. words .. " words" .. (atype.words and (" (limit " .. atype.words .. ")") or "")
      .. ", " .. n_refs .. " references, " .. n_tables .. " tables, " .. n_figures .. " figures. "
      .. n_attention .. " items need attention; see " .. pandoc.path.filename(path) .. "\n")
  end

  meta["jfmt-article-label"] = atype.label
  if atype.no_abstract then meta["jfmt-no-abstract"] = true end
  -- figures supplied as separate files leave no float for Quarto to number, so
  -- resolve their cross-references here (order of first appearance = Figure_N file)
  if figures_mode == "separate" and #fig_order > 0 then
    local fig_no = {}
    for i, rec in ipairs(fig_order) do if rec.id and rec.id ~= "" then fig_no[rec.id] = i end end
    out = out:walk { Cite = function(c)
      local res, all = pandoc.Inlines {}, true
      for k, cit in ipairs(c.citations) do
        local n = fig_no[cit.id]
        if not n then all = false; break end
        if k > 1 then res:extend { pandoc.Str(","), pandoc.Space() } end
        if cit.mode == "SuppressAuthor" then res:insert(pandoc.Str(tostring(n)))
        else res:extend { pandoc.Str("Figure\u{a0}" .. tostring(n)) } end
      end
      if all and #c.citations > 0 then return res end
    end }
  end
  doc.blocks = unwrap(out)
  doc.meta = meta
  return doc
end

return { stamp, { Pandoc = process } }
