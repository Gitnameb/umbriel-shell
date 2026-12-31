#!/usr/bin/python3
"""The programs that open when the session starts, for the settings of the shell. They are the usual files of ~/.config/autostart, which
systemd turns into services, so what other programs write there is here too.

autostart.py list            as JSON: the ones there are, and how each one went
autostart.py on|off ID       ID is the name of the file, without ".desktop"
autostart.py delay ID N      waits N seconds before opening it
autostart.py add APP         an application of the menu, by its id
autostart.py remove ID
autostart.py try ID          opens it now, as it would when starting
autostart.py --install       makes all of them wait for the tray, and lets the programs of Flatpak ask to be here
"""
import glob
import json
import os
import re
import shlex
import shutil
import subprocess
import sys

HOME = os.path.expanduser("~")
CONFIG = os.environ.get("XDG_CONFIG_HOME") or f"{HOME}/.config"
FOLDER = f"{CONFIG}/autostart"
SYSTEM = [f"{folder}/autostart" for folder in (os.environ.get("XDG_CONFIG_DIRS") or "/etc/xdg").split(":") if folder]
UNITS = f"{CONFIG}/systemd/user"
DELAY = "60-umbriel-edit-delay.conf"
DESKTOP = (os.environ.get("XDG_CURRENT_DESKTOP") or "umbriel").split(":")

# Many programs only look for the tray when they open. Without it they stay hidden, and seem not to have opened. Up to 10 seconds; the "-"
# is for them to open even if this fails, and "$$" is how systemd writes "$".
WAIT = """# Written by the shell of umbriel-edit (autostart.py): the programs that open with the session wait for its tray.
[Service]
ExecStartPre=-/bin/sh -c 'case "$$XDG_CURRENT_DESKTOP" in *umbriel*) ;; *) exit 0 ;; esac; for i in $$(seq 50); do \
busctl --user status org.kde.StatusNotifierWatcher >/dev/null 2>&1 && exit 0; sleep 0.2; done'
"""


def run(*command):
    return subprocess.run(command, capture_output=True, text=True, check=False, errors="replace").stdout


def read(path):
    """The keys of the main group."""
    values, is_inside = {}, False
    try:
        with open(path, encoding="utf-8", errors="replace") as file:
            for line in file:
                line = line.rstrip("\n")
                if line.startswith("["):
                    is_inside = line.strip() == "[Desktop Entry]"
                elif is_inside and "=" in line and not line.startswith("#"):
                    key, value = line.split("=", 1)
                    values.setdefault(key.strip(), value.strip())
    except OSError:
        pass
    return values


def write(path, text):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path + ".new", "w", encoding="utf-8") as output:
        output.write(text)
    os.replace(path + ".new", path)


def change(path, key, value):
    """That key of the main group; None takes it out."""
    with open(path, encoding="utf-8", errors="replace") as file:
        lines = file.read().splitlines()
    start = next(i for i, line in enumerate(lines) if line.strip() == "[Desktop Entry]") + 1
    end = next((i for i in range(start, len(lines)) if lines[i].startswith("[")), len(lines))
    inside = [line for line in lines[start:end] if line.split("=", 1)[0].strip() != key]
    if value is not None:
        inside.insert(0, f"{key}={value}")
    write(path, "\n".join([*lines[:start], *inside, *lines[end:]]) + "\n")


def unit_of(entry):
    return f"app-{run('systemd-escape', '--', entry).strip()}@autostart.service"


def program_of(command):
    """What really runs, and the id of the application if it is one of Flatpak."""
    try:
        words = shlex.split(command.replace("%%", "%"))
    except ValueError:
        words = command.split()
    if words and os.path.basename(words[0]) == "env":
        words = words[1:]
        while words and (words[0].startswith("-") or "=" in words[0]):
            words = words[1:]
    program = words[0] if words else ""
    flatpak = ""
    if os.path.basename(program) == "flatpak" and "run" in words:
        flatpak = next((word for word in words[words.index("run") + 1:] if not word.startswith("-")), "")
    return program, flatpak


def is_here(program, flatpak):
    if flatpak:
        return any(os.path.isdir(f"{folder}/app/{flatpak}") for folder in ("/var/lib/flatpak", f"{HOME}/.local/share/flatpak"))
    return shutil.which(program) is not None


def menu():
    """{ id: keys } of the applications of the menu."""
    data = [os.environ.get("XDG_DATA_HOME") or f"{HOME}/.local/share", *(os.environ.get("XDG_DATA_DIRS") or "/usr/local/share:/usr/share").split(":"),
            "/var/lib/flatpak/exports/share", f"{HOME}/.local/share/flatpak/exports/share"]
    result = {}
    for folder in data:
        for path in glob.glob(f"{folder}/applications/*.desktop"):
            result.setdefault(os.path.basename(path)[:-8], dict(read(path), path=path))
    return result


def entries():
    """{ id: path }, the ones of the user before those of the system."""
    result = {}
    for folder in [FOLDER, *SYSTEM]:
        for path in sorted(glob.glob(f"{folder}/*.desktop")):
            result.setdefault(os.path.basename(path)[:-8], path)
    return result


def is_for_this(values):
    only, never = (list(filter(None, values.get(key, "").split(";"))) for key in ("OnlyShowIn", "NotShowIn"))
    return not (only and not set(only) & set(DESKTOP)) and not set(never) & set(DESKTOP)


def how_it_went(unit):
    lines = run("systemctl", "--user", "show", unit, "-p", "LoadState,ActiveState,Result,ExecMainStartTimestampMonotonic,ExecMainExitTimestampMonotonic,"
                "ExecMainExitTimestamp", "--timestamp=unix").splitlines()
    about = dict(line.split("=", 1) for line in lines if "=" in line)
    started, ended = (int(about.get(f"ExecMain{key}TimestampMonotonic") or 0) for key in ("Start", "Exit"))
    if about.get("LoadState") == "not-found":
        return "new", 0
    if about.get("ActiveState") in ("active", "activating"):
        return "running", 0
    # Closing it later, or with the session, is not a failure to start.
    if about.get("ActiveState") == "failed" and (not started or ended - started < 15_000_000):
        return "failed", int((about.get("ExecMainExitTimestamp") or "@0").lstrip("@") or 0)
    return "closed" if started else "waiting", 0


def delay_path(entry):
    return f"{UNITS}/{unit_of(entry)}.d/{DELAY}"


def listing():
    apps, result = menu(), []
    for entry, path in entries().items():
        values = read(path)
        is_system = not path.startswith(FOLDER + "/")
        # Pieces of the desktop, and what somebody hid without saying what it was.
        if values.get("X-systemd-skip") == "true" or "X-GNOME-Autostart-Phase" in values or values.get("NoDisplay") == "true" and is_system \
                or not values.get("Exec") or not is_for_this(values):
            continue
        program, flatpak = program_of(values["Exec"])
        app = apps.get(entry) or apps.get(flatpak) or next(
            (other for other in apps.values() if program_of(other.get("Exec", ""))[0] == program and not flatpak and other.get("NoDisplay") != "true"), {})
        is_on = values.get("Hidden") != "true" and values.get("X-GNOME-Autostart-enabled") != "false"
        state, when = how_it_went(unit_of(entry))
        try:
            with open(delay_path(entry), encoding="utf-8") as file:
                delay = int(re.search(r"sleep (\d+)", file.read()).group(1))
        except (OSError, AttributeError):
            delay = 0
        language = (os.environ.get("LC_ALL") or os.environ.get("LC_MESSAGES") or os.environ.get("LANG") or "")[:2]
        name = next((source[key] for source in (app, values) for key in (f"Name[{language}]", "Name") if source.get(key)), entry)
        result.append({"id": entry, "name": name, "icon": app.get("Icon") or values.get("Icon") or "", "on": is_on, "delay": delay,
                       "state": state if is_here(program, flatpak) else "missing", "when": when,
                       "canRemove": not is_system and not any(os.path.exists(f"{folder}/{entry}.desktop") for folder in SYSTEM)})
    return sorted(result, key=lambda one: one["name"].casefold())


def own(entry):
    """The file of the user, from that of the system if there is none."""
    path = entries().get(entry)
    if not path:
        sys.exit(1)
    target = f"{FOLDER}/{entry}.desktop"
    if path != target:
        os.makedirs(FOLDER, exist_ok=True)
        shutil.copyfile(path, target)
    return target


def set_delay(entry, seconds):
    path = delay_path(entry)
    if seconds:
        write(path, f"# Written by the settings of the shell of umbriel-edit.\n[Service]\nExecStartPre=-/bin/sleep {seconds}\n")
    elif os.path.exists(path):
        os.remove(path)
        if not os.listdir(os.path.dirname(path)):
            os.rmdir(os.path.dirname(path))


def reload():
    run("systemctl", "--user", "daemon-reload")


def install():
    path = f"{UNITS}/app-@autostart.service.d/50-umbriel-edit.conf"
    write(path, WAIT)
    portals = f"{os.environ.get('XDG_DATA_HOME') or f'{HOME}/.local/share'}/xdg-desktop-portal/portals"
    os.makedirs(portals, exist_ok=True)
    shutil.copy(os.path.join(os.path.dirname(os.path.realpath(__file__)), "config/umbriel-edit.portal"), portals)
    reload()


def fresh_listing():
    """Another program can have added one, and systemd does not look until the next session."""
    result = listing()
    if any(one["on"] and one["state"] == "new" for one in result):
        reload()
        result = listing()
    return result


def main():
    words = sys.argv[1:]
    if words == ["--install"]:
        return install()
    action, entry = (words + ["", ""])[:2]
    if action != "list" and "/" in entry or action not in ("list", "on", "off", "delay", "add", "remove", "try"):
        sys.exit(__doc__)
    if action in ("on", "off"):
        path = own(entry)
        change(path, "X-GNOME-Autostart-enabled", None)
        change(path, "Hidden", "true" if action == "off" else None)
    elif action == "delay":
        set_delay(entry, max(0, min(60, int(words[2]))))
    elif action == "add":
        app = menu().get(entry)
        if app:
            os.makedirs(FOLDER, exist_ok=True)
            shutil.copyfile(app["path"], f"{FOLDER}/{entry}.desktop")
            # In the menu some are hidden, or only there under a condition.
            for key in ("NoDisplay", "Hidden", "TryExec"):
                change(f"{FOLDER}/{entry}.desktop", key, None)
    elif action == "remove":
        set_delay(entry, 0)
        if os.path.exists(f"{FOLDER}/{entry}.desktop"):
            os.remove(f"{FOLDER}/{entry}.desktop")
    if action != "list":
        reload()
    if action == "try":
        run("systemctl", "--user", "restart", unit_of(entry))
    print(json.dumps(fresh_listing()))


if __name__ == "__main__":
    main()
