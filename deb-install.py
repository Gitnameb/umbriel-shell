#!/usr/bin/python3
"""Installs the programs that come as a .deb file. DebInstaller.qml shows it.

deb-install.py FILE          what a double click does: opens the window of the shell
deb-install.py info FILE     what it is, and what would change, as JSON. It does not need permission
deb-install.py install FILE N
                             installs it, and leaves how it goes in state.json, in the runtime folder. N is how many others it adds or updates
deb-install.py --install     makes it what opens these files
"""
import hashlib
import json
import os
import re
import shutil
import subprocess
import sys
import tarfile
import tempfile
import time

HERE = os.path.dirname(os.path.realpath(__file__))
ENTRY = "umbriel-deb-install.desktop"
KINDS = ["application/vnd.debian.binary-package", "application/x-deb"]
CACHE = os.path.join(os.environ.get("XDG_CACHE_HOME") or os.path.expanduser("~/.cache"), "umbriel-edit", "deb")
RUNTIME = os.path.join(os.environ.get("XDG_RUNTIME_DIR") or tempfile.gettempdir(), "umbriel-edit-deb")
STATE = os.path.join(RUNTIME, "state.json")
ENGLISH = dict(os.environ, LC_ALL="C.UTF-8")
LARGEST_ICON = 4 * 1024 * 1024

# As text, and not as a file, for root not to run what the user can change. It works on a copy that nobody else can touch, which has to be the
# file that was shown. It never removes a program, whatever has changed since then. The output goes on even if nobody reads it any more.
INSTALL = r"""# Install a program:
trap '' PIPE
exec 3>&1
sum=$1 how=$2 file=$3
folder=$(mktemp -d /var/tmp/umbriel-deb.XXXXXX) || exit 1
trap 'rm -rf "$folder"' EXIT
chmod 755 "$folder"
copy=$folder/package.deb
cp -- "$file" "$copy" && chmod 644 "$copy" || exit 1
[ "$(sha256sum < "$copy" | cut -d" " -f1)" = "$sum" ] || { echo "E: The file has changed" >&2; exit 1; }
name=$(dpkg-deb -f "$copy" Package)
before=$(dpkg-query -W -f '${db:Status-Status}' "$name" 2>/dev/null)
case "$before" in installed) ;; *) before= ;; esac
export LC_ALL=C.UTF-8 DEBIAN_FRONTEND=noninteractive
[ -z "$(ls /var/lib/dpkg/updates 2>/dev/null)" ] || dpkg --configure -a >&2
[ "$how" != "update-lists" ] || apt-get -o DPkg::Lock::Timeout=60 update >&2 || true
apt-get -y --no-remove --allow-downgrades --reinstall -o DPkg::Lock::Timeout=60 -o APT::Status-Fd=3 \
    -o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold install "$copy" </dev/null
code=$?
[ "$code" != 0 ] || exit 0
# It also fails for what another program had left half done: what counts is this one.
status() { dpkg-query -W -f '${db:Status-Status} ${Version}' "$name" 2>/dev/null; }
[ "$(status)" != "installed $(dpkg-deb -f "$copy" Version)" ] || exit 0
# A new one that did not get to work is taken out, for it not to get in the way of the next ones.
case "$before$(status)" in
    half-*|unpacked*|triggers-*) dpkg --remove --force-remove-reinstreq "$name" >&2 ;;
esac
exit "$code"
"""


def run(*command):
    return subprocess.run(command, capture_output=True, text=True, errors="replace", env=ENGLISH)


def newer(one, other):
    return subprocess.run(["dpkg", "--compare-versions", one, "gt", other]).returncode == 0


def fields(file):
    result, last = {}, ""
    for line in run("dpkg-deb", "-f", file).stdout.splitlines():
        if line[:1].isspace():
            result[last] += "\n" + line.strip()
        elif ":" in line:
            last, value = line.split(":", 1)
            result[last] = value.strip()
    return result


def entry_of(text):
    """Of the menu entry of a program: only its first group."""
    entry = {}
    for line in text.partition("[Desktop Entry]")[2].split("\n[")[0].splitlines():
        key, found, value = line.partition("=")
        if found:
            entry.setdefault(key.strip(), value.strip())
    return entry


def look_inside(file, name):
    """The name and the icon that it will have in the menu, and its id there."""
    language = (os.environ.get("LC_MESSAGES") or os.environ.get("LANG") or "").split(".")[0]
    entries, icons, size_of_all = [], {}, 0
    reader = subprocess.Popen(["dpkg-deb", "--fsys-tarfile", file], stdout=subprocess.PIPE, stderr=subprocess.DEVNULL)
    try:
        with tarfile.open(fileobj=reader.stdout, mode="r|") as archive:
            for member in archive:
                path = member.name.lstrip("./")
                size_of_all += member.size
                if not member.isfile() or member.size > LARGEST_ICON:
                    continue
                if re.fullmatch(r"(usr/share|usr/local/share|opt/.+)/applications/[^/]+\.desktop", path) and member.size < 200000:
                    entry = entry_of(archive.extractfile(member).read().decode(errors="replace"))
                    if entry.get("NoDisplay") != "true" and entry.get("Type", "Application") == "Application":
                        entries.append((os.path.basename(path)[:-8], entry))
                elif re.match(r"(usr/share/(icons|pixmaps)|opt)/", path) and path.endswith((".png", ".svg")):
                    size = re.search(r"/(\d+)x\d+/", path)
                    # The nearest to twice the size at which it is shown.
                    rank = 0 if path.endswith(".svg") else abs(int(size.group(1)) - 128) + 1 if size else 500
                    key = os.path.basename(path)[:-4]
                    if key not in icons or rank < icons[key][0]:
                        icons[key] = (rank, path[-4:], archive.extractfile(member).read())
    except (tarfile.TarError, OSError):
        pass
    reader.stdout.close()
    reader.wait()
    if not entries:
        return {"size": size_of_all}
    # With several, the one that is called as the package.
    key, entry = min(entries, key=lambda pair: (name not in pair[0].lower(), len(pair[0])))
    result = {"entry": key, "name": next((entry[k] for k in (f"Name[{language}]", f"Name[{language[:2]}]", "Name") if k in entry), ""), "size": size_of_all}
    result["about"] = next((entry[k] for k in (f"Comment[{language}]", f"Comment[{language[:2]}]") if k in entry), "")
    icon = icons.get(re.sub(r"\.(png|svg)$", "", os.path.basename(entry.get("Icon", ""))))
    if icon:
        shutil.rmtree(CACHE, ignore_errors=True)
        os.makedirs(CACHE, mode=0o700)
        result["icon"] = os.path.join(CACHE, hashlib.sha256(icon[2]).hexdigest()[:16] + icon[1])
        with open(result["icon"], "wb") as output:
            output.write(icon[2])
    return result


def sizes(packages):
    """In bytes, once installed."""
    if not packages:
        return 0
    text = run("apt-cache", "show", "--no-all-versions", *packages).stdout
    return 1024 * sum(int(size) for size in re.findall(r"^Installed-Size: (\d+)", text, re.M))


def info(file):
    about = fields(file)
    name = about.get("Package", "")
    if not name:
        return {"problem": "broken"}
    summary = about.get("Description", "").split("\n")[0]
    result = {"package": name, "version": about.get("Version", ""), "problem": ""}
    result.update({"name": name, "about": summary, "icon": "", "entry": ""})
    result.update({key: value for key, value in look_inside(file, name).items() if value})
    status, _, version = run("dpkg-query", "-W", "-f", "${db:Status-Status} ${Version}", name).stdout.partition(" ")
    result["installed"] = version if status == "installed" else ""
    result["kind"] = "new" if not result["installed"] else "update" if newer(result["version"], version) else "older" if newer(version, result["version"]) else "same"
    machines = ["all", *run("dpkg", "--print-architecture").stdout.split(), *run("dpkg", "--print-foreign-architectures").stdout.split()]
    if about.get("Architecture") not in machines:
        return dict(result, problem="machine", details=[about.get("Architecture", "")])
    # What apt would do, without doing it.
    plan = run("apt-get", "-s", "--allow-downgrades", "--reinstall", "install", file)
    # "Inst sl (5.02 ...)" is new, and "Inst sl [5.01] (5.02 ...)" takes the place of another version.
    changed = [line.split()[1:3] for line in plan.stdout.splitlines() if line.startswith("Inst ")]
    others = [(package, before.startswith("[")) for package, before in changed if package.split(":")[0] != name]
    removed = [line.split()[1] for line in plan.stdout.splitlines() if line.startswith("Remv ")]
    result["added"] = [package for package, is_update in others if not is_update]
    result["updated"] = [package for package, is_update in others if is_update]
    result["addedSize"] = sizes(result["added"])
    if removed:
        return dict(result, problem="removes", details=removed)
    if plan.returncode:
        missing = re.findall(r"(?:Depends|PreDepends): (\S+(?: \([^)]*\))?)", plan.stdout)
        return dict(result, problem="missing" if missing else "refused", details=missing or errors_of(plan.stderr))
    return result


def installed():
    lines = run("dpkg-query", "-W", "-f", "${db:Status-Status} ${binary:Package} ${Version}\n").stdout.splitlines()
    return dict(line.split()[1:3] for line in lines if line.startswith("installed "))


def errors_of(text):
    return [line[2:].strip() for line in text.splitlines() if line.startswith("E:")][:3]


class State:
    def __init__(self, path):
        self.path, self.values, self.last = path, {}, 0
        os.makedirs(os.path.dirname(path), mode=0o700, exist_ok=True)

    def set(self, force=False, **values):
        self.values.update(values)
        # It can change hundreds of times a second.
        if force or time.monotonic() - self.last > 0.1:
            self.last = time.monotonic()
            with open(self.path + ".new", "w", encoding="utf-8") as output:
                json.dump(self.values, output)
            os.replace(self.path + ".new", self.path)


def install(file, total, path):
    state = State(path)
    state.set(True, file=file, step="asking", package="", number=0, total=0, progress=0, errors=[])
    with open(file, "rb") as source:
        digest = hashlib.file_digest(source, "sha256").hexdigest()
    before = installed()
    lists = "update-lists" if total else "as-they-are"
    with tempfile.TemporaryFile("w+") as errors:
        process = subprocess.Popen(["pkexec", "/bin/sh", "-c", INSTALL, "sh", digest, lists, file], stdout=subprocess.PIPE, stderr=errors, text=True, errors="replace")
        downloads, reasons = {}, []
        for line in process.stdout:
            # The file itself comes from a folder, and does not count.
            # Get:1 http://deb.debian.org/debian trixie/main amd64 cowsay all 3.03 [21 kB]
            found = re.match(r"Get:(\d+) [^/\s]\S* \S+ \S+ (\S+) ", line)
            kind, _, rest = line.partition(":")
            if found:
                downloads[found.group(1)] = found.group(2)
                state.set(True, step="downloading", package=found.group(2), number=len(downloads), total=total)
            elif kind == "dlstatus" and rest.count(":") >= 2:
                # Half of the bar, if there is something to download.
                state.set(progress=float(rest.split(":")[1]) / 200 if downloads else 0)
            elif kind == "pmstatus" and rest.count(":") >= 2:
                package, percent = rest.split(":")[0], float(re.search(r":([\d.]+):", rest).group(1))
                if package == "dpkg-exec":
                    package = ""
                start = 0.5 if downloads else 0
                state.set(step="installing", package=package or state.values["package"], number=0, total=0, progress=start + percent / 100 * (1 - start))
            elif kind == "pmerror" and rest.count(":") >= 2:
                reasons.append(f"{rest.split(':')[0]}: {rest.split(':', 2)[2].strip()}")
            elif state.values["step"] == "asking":
                state.set(True, step="preparing")
        code = process.wait()
        errors.seek(0)
        wrong = errors_of(errors.read())
    if code == 0:
        state.set(True, step="done", progress=1)
    elif code in (126, 127):
        state.set(True, step="cancelled")
    else:
        # What was brought for it stays.
        after, name = installed(), fields(file).get("Package")
        others = [package for package in after if package.split(":")[0] != name]
        state.set(True, step="failed", errors=reasons[:3] or wrong, added=[package for package in others if package not in before],
                  updated=[package for package in others if before.get(package, after[package]) != after[package]])


def register():
    folder = os.path.join(os.environ.get("XDG_DATA_HOME") or os.path.expanduser("~/.local/share"), "applications")
    os.makedirs(folder, exist_ok=True)
    with open(os.path.join(folder, ENTRY), "w", encoding="utf-8") as output:
        output.write(f"""[Desktop Entry]
Type=Application
Name=Install
Name[es]=Instalar
Comment=Installs a program that comes as a .deb file
Comment[es]=Instala un programa que viene en un archivo .deb
Exec="{HERE}/deb-install.py" %f
Icon=package-x-generic
Terminal=false
MimeType={";".join(KINDS)};
""")
    subprocess.run(["update-desktop-database", folder], check=False)
    subprocess.run(["xdg-mime", "default", ENTRY, *KINDS], check=False)


def main():
    words = sys.argv[1:]
    if words == ["--install"]:
        register()
    elif len(words) == 2 and words[0] == "info":
        print(json.dumps(info(os.path.abspath(words[1]))))
    elif len(words) == 3 and words[0] == "install":
        install(os.path.abspath(words[1]), int(words[2]), STATE)
    elif len(words) == 1 and os.path.isfile(words[0]):
        os.execvp("qs", ["qs", "-p", HERE, "ipc", "call", "deb", "open", os.path.abspath(words[0])])
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    main()
