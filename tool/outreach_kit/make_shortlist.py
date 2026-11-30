#!/usr/bin/env python3
"""Make tool/outreach/shortlist.csv: only the businesses whose emails are in tool/outreach/keep.txt.

1. Put the email addresses to keep in tool/outreach/keep.txt, one per line.
2. Run from the project folder:   python3 tool/outreach_kit/make_shortlist.py
3. Import tool/outreach/shortlist.csv into Google Sheets and send with mail_merge.gs.
Both files stay on your Mac (tool/outreach/ is gitignored).
"""
import csv
from pathlib import Path

OUT = Path(__file__).resolve().parent.parent / "outreach"
keep = {l.strip().lower() for l in (OUT / "keep.txt").read_text().splitlines() if "@" in l}
rows, seen = [], set()
with open(OUT / "businesses.csv", newline="", encoding="utf-8") as f:
    reader = csv.DictReader(f)
    fields = reader.fieldnames
    for r in reader:
        e = r["email"].strip().lower()
        if e in keep and e not in seen:
            seen.add(e)
            rows.append(r)
with open(OUT / "shortlist.csv", "w", newline="", encoding="utf-8") as f:
    w = csv.DictWriter(f, fieldnames=fields)
    w.writeheader()
    w.writerows(rows)
missing = sorted(keep - seen)
print(f"shortlist.csv: {len(rows)} businesses.")
if missing:
    print("Not found in businesses.csv (check spelling):", ", ".join(missing))
