#!/usr/bin/python3
"""Finds and installs the updates, of the repositories of apt and of Flatpak. Updates.qml shows it.

updates.py check [--quiet]   asks the repositories, and prints what there is as JSON. It does not need permission: it keeps lists of its own.
                             With --quiet, not over a connection that is paid by what it uses
updates.py look              the same, with what the last check brought
updates.py last              what the last look found, without looking again
updates.py install           installs them all, and leaves how it goes in updates.json, in the runtime folder
"""
import fcntl
import glob
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import time

sys.dont_write_bytecode = True
import install_common as common
from install_common import run

HOME = os.path.expanduser("~")
FOLDER = os.path.join(os.environ.get("XDG_CACHE_HOME") or f"{HOME}/.cache", "umbriel-edit", "updates")
CONFIG = f"{FOLDER}/apt.conf"
CHECKED = f"{FOLDER}/checked.json"
STATE = os.path.join(common.RUNTIME, "updates.json")
LOCK = os.path.join(common.RUNTIME, "updates.lock")
# What only works after starting the computer again.
NEED_RESTART = re.compile(r"^(linux-image-|linux-modules-|libc6$|systemd$|dbus$|nvidia-kernel-|firmware-|(intel|amd64)-microcode$)")

# As text, and not as a file, for root not to run what the user can change. It never removes a program: what would need it waits.
UPGRADE = r"""# Update the programs and the system:
trap '' PIPE
exec 3>&1
export LC_ALL=C.UTF-8 DEBIAN_FRONTEND=noninteractive
[ -z "$(ls /var/lib/dpkg/updates 2>/dev/null)" ] || dpkg --configure -a >&2
apt-get -o DPkg::Lock::Timeout=600 update >&2 || true
exec apt-get -y --with-new-pkgs --no-remove -o DPkg::Lock::Timeout=600 -o APT::Status-Fd=3 \
    -o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold upgrade </dev/null
"""


def write_config():
    """Lists apart from the ones of the system, which only root can renew: compressed, and only of what can be installed."""
    os.makedirs(f"{FOLDER}/lists/partial", mode=0o700, exist_ok=True)
    os.makedirs(f"{FOLDER}/archives/partial", exist_ok=True)
    kinds = set(run("apt-get", "indextargets", "--format", "$(CREATED_BY)").stdout.split()) - {"Packages", "Sources"}
    lines = [f'Dir::State::Lists "{FOLDER}/lists";', f'Dir::Cache "{FOLDER}";', f'Dir::Cache::Archives "{FOLDER}/archives";', 'Dir::Cache::pkgcache "";',
             'Dir::Cache::srcpkgcache "";', f'APT::Sandbox::User "{os.environ.get("USER") or "root"}";', '#clear Acquire::Languages;', 'Acquire::Languages "none";',
             'Acquire::GzipIndexes "true";', 'Debug::NoLocking "true";', '#clear APT::Update::Pre-Invoke;', '#clear APT::Update::Post-Invoke;',
             '#clear APT::Update::Post-Invoke-Success;', 'Acquire::IndexTargets::deb-src::Sources::DefaultEnabled "false";',
             *(f'Acquire::IndexTargets::deb::{kind}::DefaultEnabled "false";' for kind in sorted(kinds))]
    with open(CONFIG, "w", encoding="utf-8") as output:
        output.write("\n".join(lines) + "\n")


def renew():
    """Asks the repositories. Gives back whether any answered, and the ones that did not."""
    write_config()
    done = run("apt-get", "-c", CONFIG, "-o", "Acquire::http::Timeout=15", "-o", "Acquire::https::Timeout=15", "update")
    lines = done.stdout.splitlines()
    silent = {re.sub(r"^\w+://", "", line.split()[1]).split("/")[0] for line in lines if line.startswith("Err:") and len(line.split()) > 1}
    return any(line.startswith(("Hit:", "Get:")) for line in lines), sorted(silent)


def is_paid_by_use():
    text = run("busctl", "get-property", "org.freedesktop.NetworkManager", "/org/freedesktop/NetworkManager", "org.freedesktop.NetworkManager", "Metered").stdout
    return text.split()[-1:] in (["1"], ["3"])


def applications():
    """The packages that bring something to the menu: { package: id of the application }"""
    result = {}
    lines = run("dpkg-query", "-S", "/usr/share/applications/*.desktop").stdout.splitlines()
    # The main one of a package tends to be the one with the shortest name.
    for line in sorted(lines, key=len):
        packages, _, path = line.rpartition(": ")
        try:
            with open(path, encoding="utf-8", errors="replace") as source:
                main = source.read().split("\n[Desktop Action")[0]
        except OSError:
            continue
        if not re.search(r"^(NoDisplay|Hidden|Terminal)\s*=\s*true", main, re.M):
            for package in packages.split(", "):
                result.setdefault(package.split(":")[0], os.path.basename(path)[:-8])
    return result


def sources():
    """What each package is a part of: libssl3t64 and openssl come from openssl."""
    return dict(line.split()[:2] for line in run("dpkg-query", "-W", "-f", "${Package} ${source:Package}\n").stdout.splitlines() if " " in line)


def of_apt(entries):
    plan = run("apt-get", "-c", CONFIG, "-s", "--with-new-pkgs", "--no-remove", "upgrade")
    found, news, parts = {}, 0, sources()
    # Inst openssl [3.5.4-1] (3.5.4-1+deb13u1 Debian-Security:13/stable-security [amd64])
    for name, before, after, place in re.findall(r"^Inst (\S+) (?:\[([^\]]*)\] )?\((\S+) ([^\[)]*)", plan.stdout, re.M):
        package = name.split(":")[0]
        if before:
            found[package] = {"package": package, "source": parts.get(package, package), "entry": entries.get(package, ""), "from": before, "to": after, "isSecurity": "security" in place.lower()}
        else:
            news += 1
    kept = re.search(r"kept back:\n((?:  .*\n)+)", plan.stdout)
    if not found:
        return [], kept.group(1).split() if kept else [], 0, 0
    uris = run("apt-get", "-c", CONFIG, "--print-uris", "-y", "--with-new-pkgs", "--no-remove", "upgrade").stdout
    size = sum(int(value) for value in re.findall(r"^'[^']+' \S+ (\d+)", uris, re.M))
    return list(found.values()), kept.group(1).split() if kept else [], size, news


def of_flatpak():
    """None if it could not be known."""
    result = []
    if not shutil.which("flatpak"):
        return result
    told = run("flatpak", "remote-ls", "--updates", "--columns=ref,name,version,download-size")
    if told.returncode:
        return None
    for line in told.stdout.splitlines():
        ref, name, version, size = (line.split("\t") + ["", "", ""])[:4]
        parts = ref.removeprefix("app/").removeprefix("runtime/").split("/")
        number = re.match(r"([\d.,]+)\s*(\w+)", size.replace("\xa0", " "))
        result.append({"id": parts[0], "name": name or parts[0], "to": version, "isApp": False,
                       "size": float(number.group(1).replace(",", ".")) * common.UNITS.get(number.group(2), 0) if number else 0})
    if result:
        apps = set(run("flatpak", "list", "--app", "--columns=application").stdout.split())
        for one in result:
            one["isApp"] = one["id"] in apps
    return result


def without_news(entries):
    """The programs that nobody tells about: the .deb files that came alone, and the AppImages."""
    names = [line.split("/")[0] for line in run("apt", "-c", CONFIG, "list", "?obsolete").stdout.splitlines() if "/" in line]
    result = [entries[name] for name in names if name in entries]
    for path in glob.glob(f"{HOME}/.local/share/applications/*.desktop"):
        try:
            with open(path, encoding="utf-8", errors="replace") as source:
                if re.search(r"^Exec=.*\.appimage\b", source.read(), re.M | re.I):
                    result.append(os.path.basename(path)[:-8])
        except OSError:
            pass
    return sorted(set(result))


def is_busy():
    os.makedirs(common.RUNTIME, mode=0o700, exist_ok=True)
    with open(LOCK, "w") as lock:
        try:
            fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
        except OSError:
            return True
    return False


def look(asks):
    last = json.loads(read(CHECKED) or "{}")
    if asks:
        answered, silent = renew()
        last["isOffline"], last["silent"] = not answered, silent
        if answered:
            last["checked"] = time.time()
    else:
        last["isOffline"] = False
    if last.get("checked"):
        entries = applications()
        packages, kept, size, news = of_apt(entries)
        others = of_flatpak()
        if others is None:
            others = last.get("flatpak", [])
        last.update({"apt": packages, "kept": kept, "aptSize": size, "aptNew": news, "flatpak": others, "alone": without_news(entries)})
        with open(CHECKED + ".new", "w", encoding="utf-8") as output:
            json.dump(last, output)
        os.replace(CHECKED + ".new", CHECKED)
    return dict(last, isBusy=is_busy())


def read(path):
    try:
        with open(path, encoding="utf-8") as source:
            return source.read()
    except OSError:
        return ""


def versions():
    lines = run("dpkg-query", "-W", "-f", "${db:Status-Status} ${Package} ${Version}\n").stdout.splitlines()
    return dict(line.split()[1:3] for line in lines if line.startswith("installed "))


def install():
    os.makedirs(common.RUNTIME, mode=0o700, exist_ok=True)
    lock = open(LOCK, "w")
    try:
        fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
    except OSError:
        return
    about = json.loads(read(CHECKED) or "{}")
    packages, others = about.get("apt", []), about.get("flatpak", [])
    sizes = about.get("aptSize", 0), sum(one["size"] for one in others)
    # Installing a package takes time too, however small it is.
    share = 0 if not packages else 1 if not others else min(0.9, max(0.1, (sizes[0] + 3e6 * len(packages)) / (sum(sizes) + 3e6 * len(packages) or 1)))
    state = common.State(STATE)
    state.set(True, step="asking" if packages else "preparing", package="", number=0, total=0, progress=0, errors=[], needsRestart=False)
    wrong = []
    if packages:
        before = versions()
        with tempfile.TemporaryFile("w+") as errors:
            process = subprocess.Popen(["pkexec", "/bin/sh", "-c", UPGRADE, "sh"], stdout=subprocess.PIPE, stderr=errors, text=True, errors="replace")
            reasons = common.follow_apt(process.stdout, state, len(packages) + about.get("aptNew", 0), share)
            code = process.wait()
            errors.seek(0)
            text = errors.read()
        if code in (126, 127):
            state.set(True, step="cancelled")
            return
        if code:
            wrong += reasons[:3] or common.errors_of(text) or [f"apt: {code}"]
        after = versions()
        state.set(True, needsRestart=any(NEED_RESTART.match(name) for name in after if before.get(name) != after[name]))
    if others:
        state.set(True, step="preparing", progress=max(share, state.values["progress"]))
        middle = share + (1 - share) / 2
        places = [scope for scope in ("--system", "--user") if run("flatpak", "remotes", scope).stdout.strip()]
        for number, scope in enumerate(places):
            start, end = (share, 1) if len(places) == 1 else ((share, middle), (middle, 1))[number]
            code, text = common.talk(["flatpak", "update", scope], ["Proceed with these changes"], common.flatpak_progress(state, "", start, end))
            if code:
                wrong += common.flatpak_errors(text) or [f"flatpak: {code}"]
    state.set(True, step="failed" if wrong else "done", errors=wrong[:3], progress=1)


def main():
    words = sys.argv[1:]
    if words == ["install"]:
        install()
    elif words == ["last"]:
        print(json.dumps(dict(json.loads(read(CHECKED) or "{}"), isBusy=is_busy())))
    elif words == ["look"]:
        print(json.dumps(look(False)))
    elif words[:1] == ["check"] and words[1:] in ([], ["--quiet"]):
        print(json.dumps(look(not (len(words) > 1 and is_paid_by_use()))))
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    main()
