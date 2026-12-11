"""Build cmi-reference.docx from Pandoc's default reference document.
Usage: python3 make_reference.py <pandoc-default-reference.docx> <out.docx>
CMI: double-spaced, wide margins, continuous line numbers. Font is not prescribed;
Times New Roman 12 pt is used. Tables: no vertical rules, no shading."""
import sys, copy
from docx import Document
from docx.shared import Pt, Cm, RGBColor
from docx.enum.text import WD_LINE_SPACING, WD_ALIGN_PARAGRAPH
from docx.enum.style import WD_STYLE_TYPE
from docx.oxml import OxmlElement
from docx.oxml.ns import qn

src, out = sys.argv[1], sys.argv[2]
doc = Document(src)
FONT = "Times New Roman"
BLACK = RGBColor(0, 0, 0)

def set_font(style, size=12, bold=None, italic=None, color=BLACK):
    f = style.font
    f.name = FONT; f.size = Pt(size)
    if bold is not None: f.bold = bold
    if italic is not None: f.italic = italic
    if color is not None: f.color.rgb = color
    rpr = style.element.get_or_add_rPr()
    rf = rpr.find(qn("w:rFonts"))
    if rf is None:
        rf = OxmlElement("w:rFonts"); rpr.insert(0, rf)
    for a in ("asciiTheme", "hAnsiTheme", "eastAsiaTheme", "cstheme"):
        if rf.get(qn("w:" + a)) is not None: del rf.attrib[qn("w:" + a)]
    for a in ("ascii", "hAnsi", "eastAsia", "cs"):
        rf.set(qn("w:" + a), FONT)

def para(style, spacing=2.0, before=0, after=0, align=None, keep=None, first_indent=None, left=None):
    pf = style.paragraph_format
    pf.line_spacing = spacing
    pf.space_before = Pt(before); pf.space_after = Pt(after)
    if align is not None: pf.alignment = align
    if keep is not None: pf.keep_with_next = keep
    if first_indent is not None: pf.first_line_indent = first_indent
    if left is not None: pf.left_indent = left

def get(name, kind=WD_STYLE_TYPE.PARAGRAPH, base="Normal"):
    try:
        return doc.styles[name]
    except KeyError:
        st = doc.styles.add_style(name, kind)
        if base and kind == WD_STYLE_TYPE.PARAGRAPH: st.base_style = doc.styles[base]
        return st

# document defaults: font + British English
rpr_default = doc.styles.element.find(qn("w:docDefaults")).find(qn("w:rPrDefault")).find(qn("w:rPr"))
rf = rpr_default.find(qn("w:rFonts"))
if rf is not None:
    for a in list(rf.attrib): del rf.attrib[a]
    for a in ("ascii", "hAnsi", "eastAsia", "cs"): rf.set(qn("w:" + a), FONT)
lang = rpr_default.find(qn("w:lang"))
if lang is None:
    lang = OxmlElement("w:lang"); rpr_default.append(lang)
lang.set(qn("w:val"), "en-GB")

body = ["Normal", "Body Text", "First Paragraph", "Block Text", "Bibliography", "Abstract", "Definition", "Footnote Text"]
for n in body:
    st = get(n); set_font(st); para(st, 2.0, 0, 0, align=WD_ALIGN_PARAGRAPH.LEFT)
para(get("Body Text"), 2.0, 0, 6); para(get("First Paragraph"), 2.0, 0, 6)
para(get("Abstract"), 2.0, 0, 6)
para(get("Bibliography"), 2.0, 0, 0)

st = get("Title"); set_font(st, 14, bold=True); para(st, 2.0, 0, 12, align=WD_ALIGN_PARAGRAPH.LEFT, keep=False)
st = get("Subtitle"); set_font(st, 12, bold=False); para(st, 2.0, 0, 6, align=WD_ALIGN_PARAGRAPH.LEFT)
st = get("Author"); set_font(st, 12); para(st, 2.0, 0, 6, align=WD_ALIGN_PARAGRAPH.LEFT)
st = get("Date"); set_font(st, 12); para(st, 2.0, 0, 6, align=WD_ALIGN_PARAGRAPH.LEFT)
st = get("Abstract Title"); set_font(st, 12, bold=True); para(st, 2.0, 0, 0, align=WD_ALIGN_PARAGRAPH.LEFT)

for n, b, i in (("Heading 1", True, False), ("Heading 2", True, True), ("Heading 3", False, True), ("Heading 4", False, True), ("Heading 5", False, True)):
    st = get(n); set_font(st, 12, bold=b, italic=i); para(st, 2.0, 12, 0, align=WD_ALIGN_PARAGRAPH.LEFT, keep=True)

# tables: compact single-spaced text, horizontal rules only
st = get("Compact"); set_font(st, 10); para(st, 1.0, 1, 1)
for n in ("Table Caption", "Image Caption", "Caption"):
    st = get(n); set_font(st, 12, italic=False, bold=False); para(st, 1.5, 6, 6, keep=(n == "Table Caption"))
st = get("Captioned Figure"); para(st, 1.0, 0, 0)
st = get("Figure"); para(st, 1.0, 0, 0)

tbl = doc.styles["Table"].element
tblPr = tbl.find(qn("w:tblPr"))
if tblPr is None:
    tblPr = OxmlElement("w:tblPr"); tbl.append(tblPr)
old = tblPr.find(qn("w:tblBorders"))
if old is not None: tblPr.remove(old)
borders = OxmlElement("w:tblBorders")
for side, val in (("top", "single"), ("left", "nil"), ("bottom", "single"), ("right", "nil"), ("insideH", "nil"), ("insideV", "nil")):
    e = OxmlElement("w:" + side); e.set(qn("w:val"), val)
    if val == "single":
        e.set(qn("w:sz"), "8"); e.set(qn("w:space"), "0"); e.set(qn("w:color"), "000000")
    borders.append(e)
tblPr.append(borders)

# links and line numbers
for n in ("Hyperlink",):
    try:
        st = doc.styles[n]; st.font.color.rgb = BLACK; st.font.underline = False
    except KeyError: pass
ln = get("Line Number", WD_STYLE_TYPE.CHARACTER, None); ln.font.name = FONT; ln.font.size = Pt(9); ln.font.color.rgb = RGBColor(0x59, 0x59, 0x59)
try:
    st = doc.styles["Verbatim Char"]; st.font.size = Pt(11)
except KeyError: pass

# page: A4, 2.5 cm margins, continuous line numbers, centred page number
sec = doc.sections[0]
sec.page_width = Cm(21.0); sec.page_height = Cm(29.7)
sec.left_margin = sec.right_margin = sec.top_margin = sec.bottom_margin = Cm(2.5)
sectPr = sec._sectPr
for e in sectPr.findall(qn("w:lnNumType")): sectPr.remove(e)
lnNum = OxmlElement("w:lnNumType")
lnNum.set(qn("w:countBy"), "1"); lnNum.set(qn("w:restart"), "continuous"); lnNum.set(qn("w:distance"), "360")
# schema order: ... pgMar, paperSrc, pgBorders, lnNumType, pgNumType, cols ...
anchor = sectPr.find(qn("w:pgMar"))
anchor.addnext(lnNum)

footer = sec.footer; footer.is_linked_to_previous = False
fp = footer.paragraphs[0] if footer.paragraphs else footer.add_paragraph()
fp.alignment = WD_ALIGN_PARAGRAPH.CENTER
for r in list(fp.runs): r._r.getparent().remove(r._r)
def fld(par, kind, text=None):
    r = par.add_run(); r.font.name = FONT; r.font.size = Pt(10)
    if kind == "text":
        it = OxmlElement("w:instrText"); it.set(qn("xml:space"), "preserve"); it.text = text; r._r.append(it)
    else:
        fc = OxmlElement("w:fldChar"); fc.set(qn("w:fldCharType"), kind); r._r.append(fc)
fld(fp, "begin"); fld(fp, "text", " PAGE "); fld(fp, "separate")
r = fp.add_run("1"); r.font.name = FONT; r.font.size = Pt(10)
fld(fp, "end")

doc.save(out)
print("wrote", out)
