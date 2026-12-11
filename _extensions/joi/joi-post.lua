-- joi-post.lua  (runs after Quarto's filters, before citeproc and the docx writer)
-- Builds the Journal of Infection title page and summary page from the YAML header.

local stringify = pandoc.utils.stringify
local profile = dofile(quarto.utils.resolve_path("joi-profile.lua"))

local function pagebreak()
  return pandoc.RawBlock("openxml", '<w:p><w:r><w:br w:type="page"/></w:r></w:p>')
end
local function styled(blocks, style)
  return pandoc.Div(blocks, pandoc.Attr("", {}, { ["custom-style"] = style }))
end
local function inlines(x)
  if x == nil then return pandoc.Inlines {} end
  local t = pandoc.utils.type(x)
  if t == "Inlines" then return x:clone() end
  if t == "Blocks" then return pandoc.utils.blocks_to_inlines(x:clone()) end
  return pandoc.Inlines { pandoc.Str(stringify(x)) }
end
local function join(parts, sep)
  local out = pandoc.Inlines {}
  for i, p in ipairs(parts) do
    if i > 1 then out:extend(pandoc.Inlines { pandoc.Str(sep), pandoc.Space() }) end
    out:extend(p)
  end
  return out
end
local function labelled(label, content)
  local inl = pandoc.Inlines { pandoc.Strong { pandoc.Str(label) }, pandoc.Space() }
  inl:extend(content)
  return pandoc.Para(inl)
end
local function affiliation_parts(af)
  local parts = {}
  for _, k in ipairs({ "department", "name", "address", "city", "region", "postal-code", "country" }) do
    if af[k] and stringify(af[k]) ~= "" then parts[#parts + 1] = inlines(af[k]) end
  end
  return parts
end
local function is_true(v) return v == true or (v ~= nil and stringify(v) == "true") end

function Pandoc(doc)
  if not FORMAT:match("docx") then return doc end
  local meta = doc.meta
  local front = pandoc.Blocks {}

  if profile.show_article_type then front:insert(labelled("Article type:", pandoc.Inlines { pandoc.Str(meta["jfmt-article-label"] and stringify(meta["jfmt-article-label"]) or "Original Article") })) end
  if meta.title then front:insert(styled({ pandoc.Para(inlines(meta.title)) }, "Title")) end

  local authors = meta["by-author"] or {}
  local affs = meta["by-affiliation"] or meta.affiliations or {}
  local single_aff = false
  local names, corr = {}, nil
  for _, a in ipairs(authors) do
    local n = inlines(a.name and a.name.literal)
    local marks = {}
    if not single_aff then
      for _, af in ipairs(a.affiliations or {}) do marks[#marks + 1] = stringify((profile.affiliation_marks == "letters" and af.letter) or af.number or "") end
    end
    if a.attributes and is_true(a.attributes.corresponding) then corr = corr or a; marks[#marks + 1] = "*" end
    if #marks > 0 then n:insert(pandoc.Superscript { pandoc.Str(table.concat(marks, ",")) }) end
    names[#names + 1] = n
  end
  if #names > 0 then front:insert(styled({ pandoc.Para(join(names, ",")) }, "Author")) end
  for _, af in ipairs(affs) do
    local line = pandoc.Inlines {}
    if not single_aff then line:insert(pandoc.Superscript { pandoc.Str(stringify((profile.affiliation_marks == "letters" and af.letter) or af.number or "")) }) end
    line:extend(join(affiliation_parts(af), ","))
    front:insert(pandoc.Para(line))
  end
  if corr then
    local parts = { inlines(corr.name and corr.name.literal) }
    -- an author-level `address:` (full postal address) takes precedence over the affiliation
    local addr = (corr.metadata and corr.metadata.address) or corr.address
    local af = corr.affiliations and corr.affiliations[1]
    if addr then parts[#parts + 1] = inlines(addr)
    elseif af then for _, p in ipairs(affiliation_parts(af)) do parts[#parts + 1] = p end end
    local line = join(parts, ",")
    for _, f in ipairs({ { "email", "E-mail:" }, { "phone", "Tel:" }, { "fax", "Fax:" } }) do
      if corr[f[1]] then
        line:extend(pandoc.Inlines { pandoc.Str("."), pandoc.Space(), pandoc.Str(f[2]), pandoc.Space(), pandoc.Str(stringify(corr[f[1]])) })
      end
    end
    front:insert(labelled("*Corresponding author:", line))
  end
  if meta["running-title"] then front:insert(labelled("Running title:", inlines(meta["running-title"]))) end
  front:insert(pagebreak())

  local keyword_block
  if meta.keywords then
    local ks = {}
    if pandoc.utils.type(meta.keywords) == "List" then for _, k in ipairs(meta.keywords) do ks[#ks + 1] = inlines(k) end
    else ks[1] = inlines(meta.keywords) end
    keyword_block = labelled("Keywords:", join(ks, ";"))
  end
  if meta.abstract and not meta["jfmt-no-abstract"] then
    front:insert(pandoc.Header(1, profile.abstract_title or "Abstract", pandoc.Attr("abstract", { "unnumbered" })))
    if pandoc.utils.type(meta.abstract) == "Blocks" then front:extend(meta.abstract)
    else front:insert(pandoc.Para(inlines(meta.abstract))) end
    if keyword_block then front:insert(keyword_block) end
    front:insert(pagebreak())
  end

  -- the docx writer must not print its own title block
  meta["pagetitle"] = meta.title
  for _, k in ipairs({ "title", "subtitle", "author", "authors", "date", "abstract", "abstract-title", "institute" }) do meta[k] = nil end

  front:extend(doc.blocks)
  doc.blocks = front
  doc.meta = meta
  return doc
end
