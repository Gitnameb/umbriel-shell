#!/usr/bin/env python3
"""The icon that the browser shows in the tab of some pages, for the notifications that come without one.

site-icons.py ADDRESS...   {"example.com": "/run/user/1000/umbriel-edit-sites/example.com.png"}

Browsers based on Chromium keep them in a database of their profile. Only the icons of those addresses are read, nothing is asked to the
internet, and the copies are gone with the session.
"""
import json
import os
import re
import sqlite3
import sys
from pathlib import Path

QUERY = """
    SELECT image_data FROM icon_mapping JOIN favicon_bitmaps USING (icon_id)
    WHERE page_url >= ? AND page_url < ? AND image_data IS NOT NULL ORDER BY width DESC LIMIT 1
"""


def databases():
    home = Path.home()
    folders = [Path(os.environ.get("XDG_CONFIG_HOME") or home / ".config"), *home.glob(".var/app/*/config")]
    # <browser>/<profile>, and some have the company before.
    found = {path for folder in folders for pattern in ("*/*/Favicons", "*/*/*/Favicons") for path in folder.glob(pattern)}
    return sorted(found, key=lambda path: path.stat().st_mtime, reverse=True)


def icon(address, paths):
    for path in paths:
        try:
            # The browser keeps it locked while it is open. If it is writing at that moment, the next time will do.
            base = sqlite3.connect(f"{path.as_uri()}?mode=ro&immutable=1", uri=True)
            try:
                for scheme in ("https", "http"):
                    # The one after "/" is "0": everything in that address, with the index of the database.
                    row = base.execute(QUERY, (f"{scheme}://{address}/", f"{scheme}://{address}0")).fetchone()
                    if row and row[0].startswith(b"\x89PNG"):
                        return row[0]
            finally:
                base.close()
        except sqlite3.Error:
            continue
    return None


def main():
    folder = Path(os.environ["XDG_RUNTIME_DIR"]) / "umbriel-edit-sites"
    folder.mkdir(mode=0o700, exist_ok=True)
    paths = databases()
    found = {}
    for address in sys.argv[1:]:
        # It becomes the name of a file.
        if not re.fullmatch(r"\w[\w.-]*(:\d+)?", address):
            continue
        data = icon(address, paths)
        if data:
            file = folder / f"{address.replace(':', '_')}.png"
            file.write_bytes(data)
            found[address] = str(file)
    print(json.dumps(found))


main()
