"""Write the agreed study selection into the extraction workbook.

    uv run --with openpyxl python R/apply_selection.py

data/study_selection.csv is the single list of which study is in which pool
(primary, inclusive, excluded). This script turns it into the flags that
R/01_prepare_data.R reads from tbl_study$notes:

    primary    no flag
    inclusive  [INCLUSIVE_ONLY]
    excluded   [EXCLUDED: reason]

To change the selection, edit the CSV and run R/rerun_analysis.sh. Flags that are
replaced are kept in the notes as plain text ("Earlier flag: ..."). Running the script
twice changes nothing. It stops without saving if the CSV and the workbook disagree
about which studies exist, or if a study in a pool has no extraction rows.
"""
import csv
import re
import sys

import openpyxl

XLSX = "data/TTP_MetaAnalysis_Extraction_Complete_v4.xlsx"
SELECTION = "data/study_selection.csv"
FLAG = re.compile(r"\[INCLUSIVE_ONLY\] *|\[EXCLUDED: *([^\]]*)\] *")


def current_pool(notes):
    if "[COMPANION_OF:" in notes:
        return "companion"
    m = re.search(r"\[EXCLUDED: *([^\]]*)\]", notes)
    if m:
        return "excluded"
    return "inclusive" if "[INCLUSIVE_ONLY]" in notes else "primary"


def main():
    with open(SELECTION, newline="", encoding="utf-8") as fh:
        rows = list(csv.DictReader(fh))
    selection = {r["study_id"]: r for r in rows}
    problems = []
    if len(selection) != len(rows):
        problems.append("a study_id is listed twice in " + SELECTION)
    problems += [f"{s}: unknown pool '{r['pool']}'" for s, r in selection.items()
                 if r["pool"] not in ("primary", "inclusive", "excluded")]
    problems += [f"{s}: excluded without a reason" for s, r in selection.items()
                 if r["pool"] == "excluded" and not r["reason"].strip()]
    problems += [f"{s}: ']' is not allowed in a reason" for s, r in selection.items() if "]" in r["reason"]]

    wb = openpyxl.load_workbook(XLSX)
    ws = wb["tbl_study"]
    col = {c.value: c.column for c in ws[1]}
    seen = {}
    changed = []
    for i in range(2, ws.max_row + 1):
        sid = ws.cell(i, col["study_id"]).value
        if not sid:
            continue
        cell = ws.cell(i, col["notes"])
        notes = cell.value or ""
        old = current_pool(notes)
        seen[sid] = old
        if sid not in selection:
            if old in ("primary", "inclusive"):
                problems.append(f"{sid}: in the {old} pool of the workbook but not in {SELECTION}")
            continue
        new = selection[sid]["pool"]
        reason = selection[sid]["reason"].strip()
        old_reason = re.search(r"\[EXCLUDED: *([^\]]*)\]", notes)
        if old == new and (new != "excluded" or old_reason.group(1) == reason):
            continue
        body = FLAG.sub("", notes).strip()
        earlier = {"inclusive": "INCLUSIVE_ONLY", "primary": "none (primary pool)"}.get(
            old, "EXCLUDED - " + (old_reason.group(1) if old_reason else ""))
        flag = {"primary": "", "inclusive": "[INCLUSIVE_ONLY] ", "excluded": f"[EXCLUDED: {reason}] "}[new]
        cell.value = f"{flag}Earlier flag: {earlier}. {body}".strip()
        changed.append((sid, old, new))
        seen[sid] = new

    problems += [f"{s}: in {SELECTION} but not in the workbook" for s in selection if s not in seen]
    for table in ("tbl_population", "tbl_ttp", "tbl_outcomes"):
        have = {r[0] for r in wb[table].iter_rows(min_row=2, max_col=1, values_only=True)}
        problems += [f"{s}: no row in {table}" for s, r in selection.items()
                     if r["pool"] != "excluded" and s in seen and s not in have]
    if problems:
        sys.exit("Nothing saved.\n  " + "\n  ".join(problems))

    if changed:
        wb.save(XLSX)
    for sid, old, new in changed:
        print(f"  {sid}: {old} -> {new}")
    n = {p: sum(v == p for v in seen.values()) for p in ("primary", "inclusive")}
    print(f"{len(changed)} changed. Primary {n['primary']}, inclusive only {n['inclusive']}, "
          f"total {n['primary'] + n['inclusive']}.")


if __name__ == "__main__":
    main()
