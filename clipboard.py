#!/usr/bin/python3
"""Keeps what is copied, for the clipboard tab of the launcher.

Only in memory, in $XDG_RUNTIME_DIR: it is gone when the session ends. What password managers mark as secret is not kept.
Clipboard.qml runs it, and gets the whole list as a line of JSON, newest first:
    [{"id": "…", "kind": "text", "text": "beginning"}, {"id": "…", "kind": "image", "path": "/…"}]

    clipboard.py store         what is in the clipboard now
    clipboard.py list
    clipboard.py copy ID       puts it back in the clipboard
    clipboard.py delete ID...
"""
import hashlib
import json
import os
import signal
import subprocess
import sys
from pathlib import Path

FOLDER = Path(os.environ["XDG_RUNTIME_DIR"]) / "umbriel-edit-clipboard"
MAX_ENTRIES = 50
MAX_SIZE = {"text": 1 << 20, "image": 20 << 20}
TYPES = {"text": "text/plain", "image": "image/png"}
# A program that offers something and does not answer must not stop the rest.
TIMEOUT = 5
SECRET = "x-kde-passwordManagerHint"


def paste(*options):
    try:
        return subprocess.run(["wl-paste", *options], stdin=subprocess.DEVNULL, capture_output=True, check=False, timeout=TIMEOUT).stdout
    except subprocess.TimeoutExpired:
        return b""


def entries():
    return sorted(FOLDER.iterdir(), key=lambda file: file.stat().st_mtime_ns, reverse=True)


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
    file = FOLDER / f"{hashlib.sha256(data).hexdigest()}.{kind}"
    file.write_bytes(data)
    for old in entries()[MAX_ENTRIES:]:
        old.unlink(missing_ok=True)


def describe(file):
    kind = file.suffix[1:]
    if kind == "image":
        return {"id": file.name, "kind": kind, "path": str(file)}
    with file.open("rb") as content:
        text = content.read(2000).decode(errors="ignore")
    return {"id": file.name, "kind": kind, "text": text.strip()[:400]}


def main():
    os.umask(0o077)
    FOLDER.mkdir(exist_ok=True)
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
    elif command == "delete":
        for file in filter(None, map(find, names)):
            file.unlink(missing_ok=True)
    print(json.dumps([describe(file) for file in entries()]), flush=True)


main()
