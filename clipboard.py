#!/usr/bin/python3
"""Keeps what is copied, for the clipboard tab of the launcher.

Only in memory, in $XDG_RUNTIME_DIR: it is gone when the session ends. What is pinned is kept on the disk until it is unpinned. What password managers mark as secret is not kept.
Clipboard.qml runs it, and gets the whole list as a line of JSON: what is pinned, then the rest, each newest first. kind is "text", "link", "color" or "image":
    [{"id": "…", "kind": "text", "path": "/…", "time": seconds, "pinned": false, "text": "beginning"}, {"id": "…", "kind": "image", …, "size": [width, height]}]

    clipboard.py store         what is in the clipboard now
    clipboard.py list
    clipboard.py copy ID       puts it back in the clipboard
    clipboard.py delete ID...
    clipboard.py pin ID        or unpin
    clipboard.py save ID       copies it to the folder Clipboard of the documents, as .png or .txt, and prints no list
"""
import hashlib
import json
import os
import re
import shutil
import signal
import subprocess
import sys
import time
from pathlib import Path

FOLDER = Path(os.environ["XDG_RUNTIME_DIR"]) / "umbriel-edit-clipboard"
PINNED = Path(os.environ.get("XDG_DATA_HOME") or Path.home() / ".local/share") / "umbriel-edit/clipboard"
# Without the pinned ones.
MAX_ENTRIES = 50
MAX_SIZE = {"text": 1 << 20, "image": 20 << 20}
SAVED_AS = {".text": ".txt", ".image": ".png"}
TYPES = {"text": "text/plain", "image": "image/png"}
# A program that offers something and does not answer must not stop the rest.
TIMEOUT = 5
LINK = re.compile(r"https?://\S+", re.IGNORECASE)
COLOR = re.compile(r"#([0-9a-f]{3}|[0-9a-f]{6})", re.IGNORECASE)
SECRET = "x-kde-passwordManagerHint"


def paste(*options):
    try:
        return subprocess.run(["wl-paste", *options], stdin=subprocess.DEVNULL, capture_output=True, check=False, timeout=TIMEOUT).stdout
    except subprocess.TimeoutExpired:
        return b""


def files(folder):
    return sorted(folder.iterdir(), key=lambda file: file.stat().st_mtime_ns, reverse=True)


def entries():
    return files(PINNED) + files(FOLDER)


def find(name):
    return next((file for file in entries() if file.name == name), None)


def drain():
    """wl-paste --watch sends the content here too. Left unread, a large image would keep its program busy forever."""
    signal.alarm(2 * TIMEOUT)
    while sys.stdin.buffer.read(1 << 20):
        pass
    signal.alarm(0)


def store():
    types = paste("--list-types").decode(errors="replace").split("\n")
    if SECRET in types:
        return
    if any(name.startswith("text/plain") for name in types):
        kind, data = "text", paste("--no-newline", "--type", "text")
    elif TYPES["image"] in types:
        kind, data = "image", paste("--type", TYPES["image"])
    else:
        return
    if not data.strip() or len(data) > MAX_SIZE[kind]:
        return
    # The same thing twice is only one entry, which goes back to the top.
    name = f"{hashlib.sha256(data).hexdigest()}.{kind}"
    if (PINNED / name).exists():
        return
    (FOLDER / name).write_bytes(data)
    for old in files(FOLDER)[MAX_ENTRIES:]:
        old.unlink(missing_ok=True)


def describe(file):
    entry = {"id": file.name, "path": str(file), "time": file.stat().st_mtime, "pinned": file.parent == PINNED}
    with file.open("rb") as content:
        start = content.read(4096)
    if file.suffix == ".image":
        # Where every PNG has its size.
        return {**entry, "kind": "image", "size": [int.from_bytes(start[16:20]), int.from_bytes(start[20:24])]}
    text = start.decode(errors="ignore").strip()
    whole = len(start) < 4096
    kind = "link" if whole and LINK.fullmatch(text) else "color" if whole and COLOR.fullmatch(text) else "text"
    return {**entry, "kind": kind, "text": text[:400]}


def save(file):
    documents = subprocess.run(["xdg-user-dir", "DOCUMENTS"], capture_output=True, text=True, check=True).stdout.strip()
    folder = Path(documents) / "Clipboard"
    # Readable as any other file, not only by who copied it.
    os.umask(0o022)
    folder.mkdir(parents=True, exist_ok=True)
    shutil.copyfile(file, folder / (time.strftime("%Y-%m-%d %H.%M.%S") + SAVED_AS[file.suffix]))


def main():
    os.umask(0o077)
    FOLDER.mkdir(exist_ok=True)
    PINNED.mkdir(parents=True, exist_ok=True)
    command, *names = sys.argv[1:]
    if command == "store":
        if not sys.stdin.isatty():
            drain()
        store()
    elif command == "copy":
        file = find(names[0])
        if file:
            with file.open("rb") as content:
                subprocess.run(["wl-copy", "--type", TYPES[file.suffix[1:]]], stdin=content, stdout=subprocess.DEVNULL,
                               stderr=subprocess.DEVNULL, check=False)
    elif command == "save":
        file = find(names[0])
        if not file:
            sys.exit(1)
        save(file)
        return
    elif command in ("pin", "unpin"):
        file = find(names[0])
        target = PINNED if command == "pin" else FOLDER
        if file and file.parent != target:
            shutil.move(file, target / file.name)
    elif command == "delete":
        for file in filter(None, map(find, names)):
            file.unlink(missing_ok=True)
    print(json.dumps([describe(file) for file in entries()]), flush=True)


main()
