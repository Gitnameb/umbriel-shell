#!/usr/bin/python3
"""Where an application came from and, if it is from Flatpak, what it is allowed to reach. AppPage.qml shows it.

app-permissions.py show ENTRY               as JSON: { "from": "deb", "flatpak" or "", "can": { "network", "files", "devices" }, "escapes" }
app-permissions.py set ENTRY WHAT on|off    changes one of those three for this user, and shows them again

ENTRY is the id of its menu entry. Only Flatpak puts a wall around its programs: the others reach all that the user does.
"""
import configparser
import glob
import json
import os
import re
import subprocess
import sys

FOLDERS = [os.path.expanduser("~/.local/share/flatpak/exports/share"), "/var/lib/flatpak/exports/share"]
# The folders of the user, and not those that the programs share to talk to each other.
PERSONAL = re.compile(r"(host|home|~|/home|/mnt|/media|/run/media|xdg-(desktop|documents|download|music|pictures|public-share|videos|templates))(/|:|$)")


def run(*command):
    return subprocess.run(command, capture_output=True, text=True, check=False, env={**os.environ, "LC_ALL": "C.UTF-8"})


def flatpak_of(entry):
    for folder in FOLDERS:
        path = f"{folder}/applications/{entry}.desktop"
        # /var/lib/flatpak/app/org.gnome.Calculator/current/active/export/...
        found = re.search(r"/app/([^/]+)/", os.readlink(path)) if os.path.islink(path) else None
        if found:
            return found.group(1)
    return ""


def context(program, option):
    """{ "shared": [...], "devices": [...], "filesystems": [...] }, as the program asks for them or as they are now."""
    parser = configparser.RawConfigParser(strict=False, delimiters=("=",))
    parser.optionxform = str
    parser.read_string(run("flatpak", "info", option, program).stdout)
    words = dict(parser["Context"]) if parser.has_section("Context") else {}
    return {key: [word for word in words.get(key, "").split(";") if word and not word.startswith("!")] for key in ("shared", "devices", "filesystems")}


def personal(words):
    return [word for word in words if PERSONAL.match(word)]


def show(entry):
    program = flatpak_of(entry)
    if program:
        now = context(program, "--show-permissions")
        can = {"network": "network" in now["shared"], "files": bool(personal(now["filesystems"])), "devices": "all" in now["devices"]}
        # It can ask for anything to run outside.
        escapes = "org.freedesktop.Flatpak=talk" in run("flatpak", "info", "--show-permissions", program).stdout
        return {"from": "flatpak", "can": can, "escapes": escapes}
    folders = (os.environ.get("XDG_DATA_DIRS") or "/usr/local/share:/usr/share").split(":")
    paths = [path for folder in folders if "flatpak" not in folder for path in glob.glob(f"{glob.escape(folder.rstrip('/'))}/applications/{glob.escape(entry)}.desktop")]
    return {"from": "deb" if paths and run("dpkg-query", "-S", *paths).returncode == 0 else ""}


def change(entry, what, is_on):
    program = flatpak_of(entry)
    if not program:
        sys.exit(f"{entry} is not from Flatpak")
    if what == "network":
        words = ["--share=network" if is_on else "--unshare=network"]
    elif what == "devices":
        # The graphics card is one of them, and without it nothing would be drawn.
        words = ["--device=all"] if is_on else ["--nodevice=all", "--device=dri"]
    elif what == "files":
        # What it asked for, or else the folder of the user.
        asked = personal(context(program, "--show-metadata")["filesystems"])
        now = personal(context(program, "--show-permissions")["filesystems"])
        words = [f"--filesystem={word}" for word in asked or ["home"]] if is_on else [f"--nofilesystem={word.split(':')[0]}" for word in {*now, *asked}]
    else:
        sys.exit(__doc__)
    done = run("flatpak", "override", "--user", *words, program)
    if done.returncode != 0:
        print(done.stderr, file=sys.stderr)


def main():
    if len(sys.argv) == 5 and sys.argv[1] == "set" and sys.argv[4] in ("on", "off"):
        change(sys.argv[2], sys.argv[3], sys.argv[4] == "on")
    elif len(sys.argv) != 3 or sys.argv[1] != "show":
        sys.exit(__doc__)
    print(json.dumps(show(sys.argv[2])))


main()
