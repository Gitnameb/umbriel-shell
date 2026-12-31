#!/usr/bin/python3
"""Removes the programs that came as a .deb or from Flatpak. ProgramInstaller.qml shows it, and AppMenu.qml asks for it.

remove-program.py list       the ids of the menu entries that can be removed, as JSON
remove-program.py info ID    what it is, and what would go with it, as JSON. It does not need permission
remove-program.py remove ID PACKAGES keep|delete
                             removes it, and leaves how it goes in state.json, in the runtime folder. PACKAGES is the list that info gave,
                             as JSON: if it would be another one now, it does nothing. The last word is for the data of a Flatpak program
remove-program.py clean SCOPE REFS
                             removes what no Flatpak program uses any more. Both words are those that "remove" left in state.json
"""
import concurrent.futures
import glob
import json
import os
import re
import subprocess
import sys
import tempfile

sys.dont_write_bytecode = True
import install_common as common
from install_common import run

FLATPAK = {"--system": "/var/lib/flatpak/exports/share", "--user": os.path.expanduser("~/.local/share/flatpak/exports/share")}
# Without them there is no session, network, sound or way to install again.
NEEDED = {"quickshell", "umbriel", "umbriel-edit", "xdg-desktop-portal", "xdg-desktop-portal-gtk", "xdg-desktop-portal-umbriel", "xwayland", "greetd", "polkitd", "pkexec", "sudo",
          "network-manager", "pipewire", "wireplumber", "bluez", "dbus-user-session", "libpam-systemd", "python3", "python3-gi", "libglib2.0-bin",
          "xdg-utils", "flatpak"}

# As text, and not as a file, for root not to run what the user can change.
REMOVE = r"""# Uninstall a program:
trap '' PIPE
exec 3>&1
export LC_ALL=C.UTF-8 DEBIAN_FRONTEND=noninteractive
planned=$(apt-get -s remove "$@" | sed -n 's/^Remv \([^ ]*\).*/\1/p' | sort)
[ "$planned" = "$(printf '%s\n' "$@" | sort)" ] || { echo "E: Something has changed meanwhile" >&2; exit 1; }
apt-get -y -o DPkg::Lock::Timeout=600 -o APT::Status-Fd=3 remove "$@" </dev/null
"""


def data_folders():
    folders = (os.environ.get("XDG_DATA_DIRS") or "/usr/local/share:/usr/share").split(":")
    return [folder.rstrip("/") for folder in folders if folder and "flatpak" not in folder]


def packages_of(paths):
    """{ path: package }, of those that belong to one."""
    result = {}
    if paths:
        for line in run("dpkg-query", "-S", *paths).stdout.splitlines():
            package, _, path = line.partition(": ")
            if path in paths and "," not in package and not package.startswith("diversion "):
                result[path] = package
    return result


def entries():
    """{ id: ("--system" or "--user", id of Flatpak) or ("deb", package) }"""
    result = {}
    paths = [path for folder in data_folders() for path in glob.glob(f"{folder}/applications/*.desktop")]
    for path, package in packages_of(paths).items():
        result.setdefault(os.path.basename(path)[:-8], ("deb", package))
    for scope, folder in FLATPAK.items():
        for path in glob.glob(f"{folder}/applications/*.desktop"):
            # /var/lib/flatpak/app/org.gnome.Calculator/current/active/export/...
            found = re.search(r"/app/([^/]+)/", os.readlink(path)) if os.path.islink(path) else None
            if found:
                result.setdefault(os.path.basename(path)[:-8], (scope, found.group(1)))
    return result


def plan(*words):
    text = run("apt-get", "-s", *words).stdout
    return [line.split()[1] for line in text.splitlines() if line.startswith("Remv ")]


def is_needed(packages):
    if NEEDED & {package.split(":")[0] for package in packages}:
        return True
    text = run("dpkg-query", "-W", "-f", "${Essential} ${Protected} ${Priority}\n", *packages).stdout
    return "yes" in text or "required" in text


def is_last_terminal(package):
    """Without a terminal, many things could not be mended."""
    terminals = set()
    for folder in data_folders():
        for path in glob.glob(f"{folder}/applications/*.desktop"):
            with open(path, encoding="utf-8", errors="replace") as file:
                if re.search(r"^Categories=.*\bTerminalEmulator\b", file.read(), re.M):
                    terminals.add(path)
    owners = {packages_of([path]).get(path, path) for path in terminals}
    return owners == {package}


def size_of(*folders):
    """Flatpak keeps what is equal only once, with several names: it is counted once too."""
    files = {}
    for folder in folders:
        for place, _, names in os.walk(folder):
            for name in names:
                try:
                    about = os.lstat(os.path.join(place, name))
                except OSError:
                    continue
                files[about.st_dev, about.st_ino] = about.st_blocks * 512
    return sum(files.values())


def info_deb(package):
    status = run("dpkg-query", "-W", "-f", "${Version}\n${Installed-Size}", package).stdout.split("\n")
    result = {"package": package, "version": status[0], "removes": [], "unused": [], "problem": ""}
    # Each one takes a while, so they go together. The second is what was already left over, and the third, what this one would leave.
    with concurrent.futures.ThreadPoolExecutor() as pool:
        gone, before, everything = pool.map(lambda words: plan(*words), [("remove", package), ("autoremove",), ("--auto-remove", "remove", package)])
    if package not in gone:
        return dict(result, problem="refused", details=[])
    if is_needed(gone):
        return dict(result, problem="needed")
    if is_last_terminal(package):
        return dict(result, problem="terminal")
    result["removes"] = [name for name in gone if name != package]
    # What came for it and nobody else uses, without what was already like that before.
    unused = [name for name in everything if name not in gone and name not in before]
    if unused and not is_needed(unused) and set(plan("remove", *gone, *unused)) == {*gone, *unused}:
        result["unused"] = unused
    result["packages"] = [*gone, *result["unused"]]
    sizes = run("dpkg-query", "-W", "-f", "${Installed-Size}\n", *result["packages"]).stdout.split()
    result["freed"] = 1024 * sum(int(size) for size in sizes if size.isdigit())
    if status[1:] == [""] or not status[1]:
        # It does not say how much it takes.
        files = run("dpkg-query", "-L", package).stdout.splitlines()
        result["freed"] += sum(os.lstat(path).st_blocks * 512 for path in files if os.path.isfile(path) and not os.path.islink(path))
    return result


def info(entry):
    kind, name = entries().get(entry, ("", ""))
    if not kind:
        return {"problem": "unknown"}
    if kind == "deb":
        return dict(info_deb(name), kind="remove")
    about = run("flatpak", "info", kind, name).stdout
    version = re.search(r"^\s*Version: (.+)$", about, re.M)
    origin = re.search(r"^\s*Origin: (.+)$", about, re.M)
    place = run("flatpak", "info", kind, "--show-location", name).stdout.strip()
    return {"kind": "remove", "package": name, "version": version.group(1) if version else "", "source": origin.group(1).capitalize() if origin else "Flatpak",
            "removes": [], "unused": [], "packages": [name], "freed": size_of(place) if place else 0,
            "dataSize": size_of(os.path.expanduser(f"~/.var/app/{name}")), "problem": ""}


def services_of(packages):
    """What they have running in the background: { name: process }. It would go on after removing them."""
    files = run("dpkg-query", "-L", *packages).stdout.splitlines()
    result = {}
    for name in {os.path.basename(path) for path in files if re.search(r"/systemd/user/[^/@]+\.service$", path)}:
        pid = run("systemctl", "--user", "show", "-P", "MainPID", name).stdout.strip()
        if pid not in ("", "0"):
            result[name] = int(pid)
    return result


def unused_refs(scope):
    """What no program of Flatpak uses any more, as it tells it. It is asked, and told no."""
    text = common.talk(["flatpak", "uninstall", scope, "--unused"], [], lambda *_: None)[1]
    return [f"{name}//{branch}" for name, branch in re.findall(r"^\s*\d+\.\s+(\S+)\s+(\S+)\s+r\s*$", text, re.M)]


def clean(scope, refs):
    if scope not in FLATPAK or not refs or unused_refs(scope) != refs:
        return 1
    return common.talk(["flatpak", "uninstall", scope, "--unused"], ["Proceed with these changes"], lambda *_: None)[0]


def remove(entry, packages, deletes_data):
    state = common.State()
    kind, name = entries().get(entry, ("", ""))
    state.set(True, file=entry, step="asking" if kind == "deb" else "removing", package=name, number=0, total=0, progress=0, errors=[])
    if kind != "deb":
        # With "-y" it would not ask for the password, if it is needed.
        code, text = common.talk(["flatpak", "uninstall", kind, *(["--delete-data"] if deletes_data else []), name],
                                 ["Proceed with these changes", "Delete data for"], lambda *_: None)
        errors = common.flatpak_errors(text)
        is_cancelled = common.is_refused(text)
        # The program can be gone, and its data not.
        if code and entry not in entries():
            code = 0
    else:
        services = services_of(packages)
        with tempfile.TemporaryFile("w+") as output:
            process = subprocess.Popen(["pkexec", "/bin/sh", "-c", REMOVE, "sh", *packages], stdout=subprocess.PIPE, stderr=output, text=True, errors="replace")
            for line in process.stdout:
                found = re.match(r"pmstatus:(.+?):([\d.]+):", line)
                if found:
                    # It also names its own steps, such as "dpkg-exec".
                    current = found.group(1) if found.group(1) in packages else state.values["package"]
                    state.set(step="removing", package=current, progress=float(found.group(2)) / 100)
                elif state.values["step"] == "asking":
                    state.set(True, step="removing")
            code = process.wait()
            output.seek(0)
            errors = [line[2:].strip() for line in output.read().splitlines() if line.startswith("E:")][:3]
        is_cancelled = code in (126, 127)
    if code == 0:
        refs = unused_refs(kind) if kind != "deb" else []
        places = [run("flatpak", "info", kind, "--show-location", ref).stdout.strip() for ref in refs]
        state.set(True, step="done", progress=1, services=services if kind == "deb" else {}, scope=kind, unused=refs, unusedSize=size_of(*filter(None, places)))
    else:
        state.set(True, step="cancelled" if is_cancelled else "failed", errors=errors)


def main():
    words = sys.argv[1:]
    if words == ["list"]:
        print(json.dumps(sorted(entries())))
    elif len(words) == 2 and words[0] == "info":
        print(json.dumps(info(words[1])))
    elif len(words) == 4 and words[0] == "remove":
        remove(words[1], json.loads(words[2]), words[3] == "delete")
    elif len(words) == 3 and words[0] == "clean":
        sys.exit(clean(words[1], json.loads(words[2])))
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    main()
