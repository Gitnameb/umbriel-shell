#!/usr/bin/python3
"""What the windows with an unknown name are, for Icons.qml: the program of the menu that opened them, or the icon that an AppImage carries.
PinnedApps.qml puts in the menu the ones that are pinned.

appimage.py look PID APP_ID  as JSON: "ids" are the menu entries that it may be, the surest first, and "programs" the names of what runs.
                             Of an AppImage, "icon" is a copy that outlives its window, and "file" where it is
appimage.py pin PID APP_ID   adds its menu entry
appimage.py unpin ID         removes that entry. The AppImage stays where it is
"""
import json
import os
import re
import shutil
import sys

DATA = os.environ.get("XDG_DATA_HOME") or os.path.expanduser("~/.local/share")
ICONS = os.path.join(DATA, "umbriel-edit/pinned-icons")
# As in PinnedApps.qml.
PREFIX = "umbriel-edit-pinned-"


def is_name(word):
    return re.fullmatch(r"\w[\w.-]*", word) is not None


def look(pid):
    """(where it is open, its file). The programs that it starts say the same, so the file is only told for its own."""
    try:
        with open(f"/proc/{pid}/environ", "rb") as file:
            values = dict(os.fsdecode(line).split("=", 1) for line in file.read().split(b"\0") if b"=" in line)
        program = os.readlink(f"/proc/{pid}/exe")
    except OSError:
        return "", ""
    inside, path = values.get("APPDIR", "").rstrip("/"), values.get("APPIMAGE", "")
    is_own = inside and program.startswith(inside + "/") and os.path.isfile(path) and path.isprintable()
    return inside, path if is_own else ""


SHELLS = re.compile(r"(ba|da|z|k|fi)?sh|python[\d.]*|perl|env")


def read(path):
    try:
        with open(path, "rb") as file:
            return os.fsdecode(file.read())
    except OSError:
        return ""


def program_of(pid):
    try:
        return os.path.basename(os.readlink(f"/proc/{pid}/exe")).removesuffix(" (deleted)")
    except OSError:
        return ""


def words_of(pid):
    """The names of what runs: its file, and with a script the one of the script."""
    program = program_of(pid)
    line = [os.path.basename(word) for word in read(f"/proc/{pid}/cmdline").split("\0")[:3] if word and not word.startswith("-")]
    return [name for name in dict.fromkeys([program, *line[:2 if SHELLS.fullmatch(program) else 1]]) if name and not SHELLS.fullmatch(name)]


def origin(pid):
    """The menu entries that a process may come from. What it says of itself is not needed: the system writes down who opened it."""
    inside = re.search(r"^name=(.+)$", read(f"/proc/{pid}/root/.flatpak-info"), re.M)
    if inside:
        return [inside[1]]
    # As open-app.sh and other launchers name them: app-LAUNCHER-ID-NUMBER.scope
    unit = re.search(r"/app-(?:[^-/]+-)?([^-/]+)(?:-(\d+)[^/]*)?\.(?:scope|service)", read(f"/proc/{pid}/cgroup"))
    if not unit:
        return []
    name = re.sub(r"\\x([0-9a-f]{2})", lambda code: chr(int(code[1], 16)), unit[1])
    leader = unit[2] or ""
    # What is opened from a terminal, or by another program, is in its unit too. A script that opens the program is not another one.
    return [name] if leader in ("", str(pid)) or SHELLS.fullmatch(program_of(leader)) or not program_of(leader) else []


def copy_icon(inside, folder, name):
    icon = os.path.join(inside, ".DirIcon")
    if not inside or not os.path.isfile(icon):
        return ""
    os.makedirs(folder, exist_ok=True)
    return shutil.copyfile(icon, os.path.join(folder, name))


def about(inside):
    """What it says of itself, to look for it in the menu."""
    result = []
    for name in sorted(os.listdir(inside)):
        if name.endswith(".desktop"):
            with open(os.path.join(inside, name), encoding="utf-8", errors="replace") as file:
                for line in file.read().splitlines()[1:]:
                    if line.startswith("["):
                        break
                    if re.match(r"(Name|GenericName|Comment|Keywords|Categories)(\[[\w@.]+\])?\s*=", line):
                        result.append(line)
            break
    return result


def pin(pid, app_id):
    inside, path = look(pid)
    if not path:
        return 1
    lines = about(inside)
    if not any(re.match(r"Name\s*=", line) for line in lines):
        lines.append("Name=" + re.sub(r"\.appimage$", "", os.path.basename(path), flags=re.I).replace("\\", "\\\\"))
    icon = copy_icon(inside, ICONS, app_id) or "application-x-executable"
    # First what the quotes ask for, and then what every value does.
    command = re.sub(r'(["`$\\])', r"\\\1", path).replace("%", "%%").replace("\\", "\\\\")
    folder = os.path.join(DATA, "applications")
    os.makedirs(folder, exist_ok=True)
    target = os.path.join(folder, f"{PREFIX}{app_id}.desktop")
    with open(target + ".new", "w", encoding="utf-8") as output:
        output.write("\n".join(["[Desktop Entry]", "Type=Application", *lines, f'Exec="{command}" %U', f"Icon={icon}", f"StartupWMClass={app_id}", ""]))
    os.replace(target + ".new", target)
    return 0


def unpin(entry):
    app_id = entry.removeprefix(PREFIX)
    if app_id == entry or not is_name(app_id):
        return 1
    for path in (os.path.join(DATA, "applications", f"{entry}.desktop"), os.path.join(ICONS, app_id)):
        if os.path.exists(path):
            os.remove(path)
    return 0


def main():
    words = sys.argv[1:]
    if len(words) == 3 and words[0] in ("look", "pin") and words[1].isdigit() and (words[0] == "look" or is_name(words[2])):
        if words[0] == "pin":
            sys.exit(pin(words[1], words[2]))
        inside, path = look(words[1])
        result = {"ids": origin(words[1]), "programs": words_of(words[1])}
        if inside and is_name(words[2]):
            result.update({"icon": copy_icon(inside, os.path.join(os.environ["XDG_RUNTIME_DIR"], "umbriel-edit-icons"), words[2]), "file": path})
        print(json.dumps(result))
    elif len(words) == 2 and words[0] == "unpin":
        sys.exit(unpin(words[1]))
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    main()
