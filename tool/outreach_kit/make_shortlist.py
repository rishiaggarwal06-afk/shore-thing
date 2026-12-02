#!/usr/bin/env python3
"""Make tool/outreach/shortlist.csv: only the businesses whose emails are in tool/outreach/keep.txt.

Picking the businesses:
  python3 tool/outreach_kit/make_shortlist.py --suggest 47
    writes a suggested keep.txt (small beach businesses: surf/dive/boat shops, cafés, bars,
    beach shops; no hotels, no chains; spread across the beaches) and prints the list.
    Open keep.txt, delete any you don't like (or add others from businesses.csv), save.

Making the shortlist:
  python3 tool/outreach_kit/make_shortlist.py
    reads keep.txt and writes shortlist.csv, ready to import into Google Sheets for mail_merge.gs.

Both files stay on your Mac (tool/outreach/ is gitignored).
"""
import csv
import sys
from pathlib import Path

OUT = Path(__file__).resolve().parent.parent / "outreach"

# Most wanted first. Anything not listed (hotels, attractions, car rental, fast food) is skipped.
PREFERRED = [
    {"shop=surf", "shop=water_sports", "shop=diving", "shop=scuba_diving", "shop=boat", "shop=fishing",
     "amenity=boat_rental", "amenity=surf_school", "amenity=dive_centre", "sport=surfing",
     "sport=scuba_diving", "sport=kitesurfing", "sport=windsurfing", "sport=canoe", "sport=sailing"},
    {"amenity=cafe", "amenity=ice_cream", "amenity=bar", "amenity=pub", "amenity=restaurant", "amenity=biergarten"},
    {"shop=beach", "amenity=bicycle_rental", "shop=bicycle", "shop=rental", "shop=souvenir", "shop=gift"},
]
CHAINS = ["starbucks", "mcdonald", "dunkin", "subway", "burger king", "wendy", "taco bell", "kfc", "domino",
          "pizza hut", "chipotle", "hilton", "marriott", "hyatt", "sheraton", "westin", "holiday inn",
          "best western", "wyndham", "ritz", "four seasons", "hard rock", "margaritaville", "cheesecake factory",
          "costa coffee", "pret a manger", "7-eleven", "walmart", "cvs", "walgreens"]


def read_businesses():
    with open(OUT / "businesses.csv", newline="", encoding="utf-8") as f:
        reader = csv.DictReader(f)
        return reader.fieldnames, list(reader)


def rank(r):
    for i, kinds in enumerate(PREFERRED):
        if r["type"] in kinds:
            return i
    return None


def suggest(n):
    _, rows = read_businesses()
    by_beach, seen = {}, set()
    for r in rows:
        e = r["email"].strip().lower()
        name = r["business"].lower()
        if not e or e in seen or rank(r) is None or any(c in name for c in CHAINS):
            continue
        seen.add(e)
        by_beach.setdefault(r["beach"], []).append(r)
    for group in by_beach.values():
        group.sort(key=lambda r: (rank(r), float(r.get("distance_m") or 0)))
    # Take one from each beach per round, so every beach gets a fair share.
    picks, round_ = [], 0
    while len(picks) < n and any(len(g) > round_ for g in by_beach.values()):
        for g in by_beach.values():
            if len(g) > round_ and len(picks) < n:
                picks.append(g[round_])
        round_ += 1
    keep = OUT / "keep.txt"
    if keep.exists():
        keep = OUT / "keep.suggested.txt"
        print(f"keep.txt already exists, so the suggestions went to {keep.name} instead.")
    keep.write_text("".join(r["email"].strip() + "\n" for r in picks))
    for i, r in enumerate(picks, 1):
        print(f"{i:>2}. {r['business']}  ({r['type'].split('=')[1].replace('_', ' ')}, {r['beach']})  {r['email']}")
    print(f"\n{len(picks)} suggested in tool/outreach/{keep.name}. Delete any you don't want, save, then run "
          "this script again without --suggest.")


def shortlist():
    fields, rows = read_businesses()
    keep_path = OUT / "keep.txt"
    if not keep_path.exists():
        sys.exit("No tool/outreach/keep.txt yet. Run with --suggest 47 first, or make it yourself (one email per line).")
    keep = {l.strip().lower() for l in keep_path.read_text().splitlines() if "@" in l}
    out, seen = [], set()
    for r in rows:
        e = r["email"].strip().lower()
        if e in keep and e not in seen:
            seen.add(e)
            out.append(r)
    with open(OUT / "shortlist.csv", "w", newline="", encoding="utf-8") as f:
        w = csv.DictWriter(f, fieldnames=fields)
        w.writeheader()
        w.writerows(out)
    print(f"shortlist.csv: {len(out)} businesses.")
    missing = sorted(keep - seen)
    if missing:
        print("Not found in businesses.csv (check spelling):", ", ".join(missing))


if __name__ == "__main__":
    if len(sys.argv) == 3 and sys.argv[1] == "--suggest":
        suggest(int(sys.argv[2]))
    else:
        shortlist()
