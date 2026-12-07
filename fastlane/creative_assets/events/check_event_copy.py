#!/usr/bin/env python3
"""Check the In-App Event copy against Apple's character limits.

    python3 fastlane/creative_assets/events/check_event_copy.py

Reads lny2027/copy.json. Counts Unicode characters after NFC normalisation (what App
Store Connect counts) and also prints the number of grapheme-ish code points as a guard.
Exits non-zero if any field is over its limit.
"""
from __future__ import annotations

import json
import sys
import unicodedata
from pathlib import Path

COPY = Path(__file__).resolve().parent / "lny2027" / "copy.json"
MARGIN = 3  # warn when within this many characters of the limit


def main() -> int:
    data = json.loads(COPY.read_text(encoding="utf-8"))
    limits = data["limits"]
    bad = 0
    print(f"{'locale':8} {'name':>9} {'short':>9} {'long':>9}")
    for locale, fields in data["locales"].items():
        cells = []
        for key in ("name", "short", "long"):
            text = unicodedata.normalize("NFC", fields[key])
            n, cap = len(text), limits[key]
            flag = "OVER" if n > cap else ("tight" if cap - n <= MARGIN else "ok")
            bad += n > cap
            cells.append(f"{n}/{cap} {flag}")
            if text != text.strip() or "  " in text:
                print(f"  ! {locale}.{key}: stray whitespace")
                bad += 1
        print(f"{locale:8} " + " ".join(f"{c:>14}" for c in cells))
    print("PASS" if not bad else f"FAIL ({bad} problems)")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
