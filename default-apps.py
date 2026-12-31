#!/usr/bin/python3
"""The programs that open each thing, for the settings of the shell.

default-apps.py list     as JSON: the installed ones for each thing, and which one is chosen
default-apps.py set KIND ID     chooses it, and prints the list again. KIND is browser, files, editor or terminal
"""
import json
import os
import subprocess
import sys

import gi

gi.require_version("Gio", "2.0")
from gi.repository import Gio, GLib  # noqa: E402

ADMIN = "umbriel-edit-as-admin.desktop"
KINDS = {
    "browser": ("x-scheme-handler/https", "WebBrowser"),
    "files": ("inode/directory", "FileManager"),
    "editor": ("text/plain", "TextEditor"),
    "terminal": (None, "TerminalEmulator"),
}
# Pieces of foot that are not another terminal.
NOT_TERMINALS = ("footclient.desktop", "foot-server.desktop")


def categories(app):
    return (app.get_categories() or "").split(";")


def terminals_path():
    return os.path.join(GLib.get_user_config_dir(), "xdg-terminals.list")


def terminal():
    """The first one of the list, which terminal.sh opens. It is the one of xdg-terminal-exec."""
    try:
        with open(terminals_path(), encoding="utf-8") as file:
            return next((line.strip() for line in file if line.strip().endswith(".desktop")), "foot.desktop")
    except FileNotFoundError:
        return "foot.desktop"


def editor():
    """The one behind "Edit as administrator", which only gives it the files."""
    entry = GLib.KeyFile()
    try:
        entry.load_from_file(os.path.join(GLib.get_user_data_dir(), "applications", ADMIN), GLib.KeyFileFlags.NONE)
        return entry.get_string("Desktop Entry", "X-Umbriel-Editor")
    except GLib.Error:
        return ""


def listing():
    result = {}
    for name, (kind, category) in KINDS.items():
        if kind:
            default = Gio.AppInfo.get_default_for_type(kind, False)
            chosen = default.get_id() if default else ""
            apps = [app for app in Gio.AppInfo.get_all_for_type(kind) if category in categories(app)]
            if chosen == ADMIN:
                chosen = editor()
        else:
            chosen = terminal()
            apps = [app for app in Gio.AppInfo.get_all() if category in categories(app) and app.get_id() not in NOT_TERMINALS]
        apps = {app.get_id(): app for app in apps if app.get_id() != ADMIN and (app.should_show() or app.get_id() == chosen)}
        result[name] = {
            "chosen": chosen,
            "apps": [{"id": key, "name": app.get_display_name(), "icon": app.get_string("Icon") or ""}
                     for key, app in sorted(apps.items(), key=lambda pair: pair[1].get_display_name().lower())],
        }
    return result


def choose(name, wanted):
    before = listing()[name]
    if wanted not in [app["id"] for app in before["apps"]]:
        sys.exit(f"{wanted} is not installed")
    if name == "terminal":
        try:
            with open(terminals_path(), encoding="utf-8") as file:
                others = [line for line in file.read().splitlines() if line.strip() != wanted]
        except FileNotFoundError:
            others = []
        os.makedirs(os.path.dirname(terminals_path()), exist_ok=True)
        with open(terminals_path(), "w", encoding="utf-8") as file:
            file.write("\n".join([wanted, *others]) + "\n")
        return
    if name == "browser":
        kinds = ["x-scheme-handler/http", "x-scheme-handler/https", "text/html", "application/xhtml+xml"]
    elif name == "files":
        kinds = ["inode/directory"]
    else:
        # All the kinds of text that the previous one opened, if this one can.
        app = next(app for app in Gio.AppInfo.get_all_for_type("text/plain") if app.get_id() == wanted)
        kinds = ["text/plain"]
        for kind in app.get_supported_types():
            default = Gio.AppInfo.get_default_for_type(kind, False)
            if kind != "text/plain" and Gio.content_type_is_a(kind, "text/plain") and default and default.get_id() in (before["chosen"], ADMIN):
                kinds.append(kind)
    default = Gio.AppInfo.get_default_for_type("text/plain", False)
    subprocess.run(["xdg-mime", "default", wanted, *kinds], check=True)
    if name == "editor" and default and default.get_id() == ADMIN:
        # It takes its place again, now in front of this one.
        subprocess.run([os.path.join(os.path.dirname(os.path.realpath(__file__)), "edit-as-admin.py"), "--install"], check=True)


if __name__ == "__main__":
    if len(sys.argv) == 4 and sys.argv[1] == "set" and sys.argv[2] in KINDS:
        choose(*sys.argv[2:])
        # In another process: this one still sees what there was.
        os.execv(sys.executable, [sys.executable, os.path.realpath(__file__), "list"])
    if sys.argv[1:] != ["list"]:
        sys.exit(__doc__)
    print(json.dumps(listing()))
