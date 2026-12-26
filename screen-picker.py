#!/usr/bin/env python3
"""Answers which screen to share when an application asks for one.

It goes in chooser_cmd of xdg-desktop-portal-umbriel, which gives the request as JSON through the input and waits for the
choice through the output. Steam asks as it starts, before anybody looks at the computer from Steam Link: it gets the virtual
screen when that is on. For the others, and without it, the usual window asks.
"""
import json
import os
import sys

OUTPUT = "virtual-screen"
PICKER = "/usr/libexec/umbriel-share-picker"


def main():
    text = sys.stdin.read()
    try:
        request = json.loads(text)
    except ValueError:
        request = {}
    names = [output.get("name") for output in request.get("outputs", [])]
    if OUTPUT in names and "monitor" in request.get("types", []):
        print(json.dumps({"selections": [{"kind": "monitor", "output": OUTPUT}], "dynamic": False}))
        return
    # The other one takes the place of this one, with the request as its input.
    copy = os.memfd_create("request")
    os.write(copy, text.encode())
    os.lseek(copy, 0, os.SEEK_SET)
    os.dup2(copy, 0)
    os.execv(PICKER, [PICKER])


main()
