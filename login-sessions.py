"""Prints the desktops that can be started from the login screen, as [{ id, name, command, environment }]."""
import configparser
import json
import os
import re
import shlex
import shutil
import sys

FOLDERS = ("/usr/local/share/wayland-sessions", "/usr/share/wayland-sessions")


def read(path):
    file = configparser.RawConfigParser(strict=False, delimiters=("=",), comment_prefixes=("#",))
    file.optionxform = str
    file.read(path, encoding="utf-8")
    entry = file["Desktop Entry"]
    if "true" in (entry.get("Hidden"), entry.get("NoDisplay")) or not shutil.which(entry.get("TryExec") or "sh"):
        return None
    # Without the places for files. greetd gives the words to a shell, one after the other.
    words = [shlex.quote(word) for word in shlex.split(entry["Exec"]) if not re.fullmatch("%[a-zA-Z]", word)]
    name = os.path.basename(path).removesuffix(".desktop")
    desktop = ":".join(part for part in entry.get("DesktopNames", "").split(";") if part)
    environment = ["XDG_SESSION_TYPE=wayland", f"XDG_SESSION_DESKTOP={name}"]
    if desktop:
        environment.append(f"XDG_CURRENT_DESKTOP={desktop}")
    if os.environ.get("LANG"):
        environment.append(f"LANG={os.environ['LANG']}")
    return {"id": name, "name": entry.get("Name", name), "command": words, "environment": environment} if words else None


found = {}
for folder in FOLDERS:
    for file_name in sorted(os.listdir(folder)) if os.path.isdir(folder) else []:
        if file_name.endswith(".desktop") and file_name not in found:
            try:
                found[file_name] = read(os.path.join(folder, file_name))
            except (OSError, ValueError, KeyError, configparser.Error) as error:
                print(f"{file_name}: {error}", file=sys.stderr)
print(json.dumps(sorted((s for s in found.values() if s), key=lambda s: s["name"].lower())))
