#!/usr/bin/python3
"""Installs programs from Flathub, and from any other place that gives .flatpakref files. ProgramInstaller.qml shows it.

flatpak-install.py LINK      what the button of the page does: opens the window of the shell. LINK is flatpak+https://..., or a file
flatpak-install.py info LINK what it is, and what would change, as JSON. It does not need permission
flatpak-install.py install LINK
                             installs it, and leaves how it goes in state.json, in the runtime folder
flatpak-install.py --install makes it what opens these links and files
"""
import configparser
import fcntl
import json
import os
import pty
import re
import shutil
import struct
import sys
import termios
import urllib.error
import urllib.parse
import urllib.request

sys.dont_write_bytecode = True
import install_common as common
from install_common import run

ENTRY = "umbriel-flatpak-install.desktop"
KINDS = ["x-scheme-handler/flatpak+https", "application/vnd.flatpak.ref"]
FLATHUB = "https://dl.flathub.org/repo"
FLATHUB_API = "https://flathub.org/api/v2"
LARGEST = 4 * 1024 * 1024
UNITS = {"bytes": 1, "byte": 1, "kB": 1000, "MB": 1000 ** 2, "GB": 1000 ** 3}
# " 3.     org.gnome.Platform     51     i     flathub     < 435.0 MB (partial)"
ROW = re.compile(r"^\s*(\d+)\.\s+(?:\[.\]\s+)?(\S+)\s+(\S+)\s+([iur])\S*\s+\S+(?:\s+<?\s*([\d.,]+)\s*(\w+))?", re.M)
PROGRESS = re.compile(r"(?:Installing|Updating)(?: (\d+)/(\d+))?…[^%\r\n]*?(\d+)%")


def fetch(address, seconds=8):
    if not address.startswith("https://"):
        raise ValueError(address)
    with urllib.request.urlopen(address, timeout=seconds) as answer:
        if not answer.url.startswith("https://"):
            raise ValueError(answer.url)
        content = answer.read(LARGEST + 1)
    if len(content) > LARGEST:
        raise ValueError(address)
    return content


def read_reference(link):
    """What the file says, and where it is."""
    os.makedirs(common.RUNTIME, mode=0o700, exist_ok=True)
    if link.startswith("/"):
        with open(link, "rb") as source:
            content = source.read(LARGEST)
    else:
        content = fetch(re.sub(r"^flatpak\+", "", link), 15)
    parser = configparser.ConfigParser(interpolation=None, strict=False)
    parser.optionxform = str
    try:
        parser.read_string(content.decode(errors="replace"))
        reference = dict(parser["Flatpak Ref"])
    except (configparser.Error, KeyError):
        return None
    # They become words of a command.
    if not re.fullmatch(r"\w[\w-]*(\.[\w-]+)+", reference.get("Name", "")) or not re.fullmatch(r"\w[\w.-]*", reference.setdefault("Branch", "master")):
        return None
    reference["path"] = os.path.join(common.RUNTIME, "program.flatpakref")
    with open(reference["path"], "wb") as output:
        output.write(content)
    return reference


def place_of(reference):
    """The name of the place it comes from, if it is known here, and whether it is only of this person."""
    for line in run("flatpak", "remotes", "--columns=name,url,options").stdout.splitlines():
        name, address, options = (line.split("\t") + ["", ""])[:3]
        if address.rstrip("/") == reference.get("Url", "").rstrip("/"):
            return name, "--user" if "user" in options.split(",") else "--system"
    return "", "--system"


def talk(command, accepts, on_text):
    """flatpak only tells how it goes to a terminal, so it gets one. With its option to say yes to everything it would not ask for the
    password either: here it is told yes to what the window has shown, and no to anything else."""
    child, terminal = pty.fork()
    if child == 0:
        os.environ.update(LC_ALL="C.UTF-8", TERM="dumb")
        os.execvp(command[0], command)
    fcntl.ioctl(terminal, termios.TIOCSWINSZ, struct.pack("HHHH", 50, 240, 0, 0))
    text = ""
    while True:
        try:
            piece = os.read(terminal, 65536)
        except OSError:
            break
        if not piece:
            break
        piece = re.sub(r"\x1b\[[?\d;]*[A-Za-z]", "", piece.decode(errors="replace")).replace("\xa0", " ").replace("\r\n", "\n")
        text += piece
        question = re.search(r"[^\n]*(\[[Yy]/[Nn]\]|\[0-\d+\]):?\s*$", piece)
        if question:
            # The runtime it needs is only chosen here. What starts everything is the last question.
            is_runtime = "Do you want to install it" in question.group()
            is_expected = "Proceed with these changes" in question.group() or "remote be kept" in piece
            os.write(terminal, b"0\n" if "[0-" in question.group() else b"y\n" if is_runtime or accepts and is_expected else b"n\n")
        on_text(piece, text)
    return os.waitstatus_to_exitcode(os.waitpid(child, 0)[1]), text


def rows_of(text):
    """What it is going to do: { number: (id, is it an update, bytes to download) }"""
    result = {}
    for number, name, _, action, size, unit in ROW.findall(text):
        result[int(number)] = (name, action == "u", float(size.replace(",", ".") or 0) * UNITS.get(unit, 0) if size else 0)
    return result


def errors_of(text):
    return [line.split(":", 1)[1].strip() for line in text.splitlines() if re.match(r"(error|Error):", line)][-3:]


def about_flathub(name):
    """In the language of the person, if it is translated."""
    result = {}
    try:
        about = json.loads(fetch(f"{FLATHUB_API}/appstream/{name}?locale={urllib.parse.quote(common.language()[:2] or 'en')}"))
        result = {"name": about.get("name"), "about": about.get("summary"), "author": about.get("developer_name"),
                  "version": next((release.get("version") for release in about.get("releases") or []), "")}
        icon = fetch(about["icon"])
        result["icon"] = common.keep_icon(icon, os.path.splitext(urllib.parse.urlparse(about["icon"]).path)[1])
    except (OSError, ValueError, KeyError, TypeError):
        pass
    try:
        result["isVerified"] = json.loads(fetch(f"{FLATHUB_API}/verification/{name}/status")).get("verified") is True
        summary = json.loads(fetch(f"{FLATHUB_API}/summary/{name}"))
        result.update({"size": summary["installed_size"], "download": summary["download_size"]})
    except (OSError, ValueError, KeyError, TypeError, AttributeError):
        pass
    return {key: value for key, value in result.items() if value}


def info(link):
    if not shutil.which("flatpak"):
        return {"problem": "flatpak"}
    try:
        reference = read_reference(link)
    except urllib.error.HTTPError:
        return {"problem": "broken"}
    except (OSError, ValueError):
        return {"problem": "offline" if not link.startswith("/") else "broken"}
    if not reference:
        return {"problem": "broken"}
    name = reference["Name"]
    is_flathub = reference.get("Url", "").rstrip("/") == FLATHUB
    result = {"package": name, "entry": name, "name": name, "about": "", "icon": "", "version": "", "installed": "", "kind": "new", "problem": "",
              "added": [], "updated": [], "source": "Flathub" if is_flathub else urllib.parse.urlparse(reference.get("Url", "")).hostname or ""}
    if is_flathub:
        result.update(about_flathub(name))
    else:
        result.update({"name": reference.get("Title") or name, "about": reference.get("Comment", "")})
    here = run("flatpak", "info", name)
    if here.returncode == 0:
        result["installed"] = next(iter(re.findall(r"^\s*Version: (.+)$", here.stdout, re.M)), "")
        result["kind"] = "same"
    remote, scope = place_of(reference)
    if not remote:
        # Without the place, there is no way to know the rest before adding it, which already needs permission.
        result.pop("download", None)
        return dict(result, isNewSource=True)
    if result["kind"] == "same":
        newest = run("flatpak", "remote-info", scope, "--show-commit", remote, name).stdout.strip()
        if newest and newest != run("flatpak", "info", "--show-commit", name).stdout.strip():
            result["kind"] = "update"
    if result["kind"] != "same":
        # It says what it would do, and the answer is no.
        action = ["update", scope, name] if result["kind"] == "update" else ["install", scope, remote, f"{name}//{reference['Branch']}"]
        code, text = talk(["flatpak", *action], False, lambda *_: None)
        rows = rows_of(text).values()
        if not rows and code:
            return dict(result, problem="refused", details=errors_of(text))
        result["added"] = [row[0] for row in rows if row[0] != name and not row[1]]
        result["updated"] = [row[0] for row in rows if row[0] != name and row[1]]
        result["download"] = sum(row[2] for row in rows) or result.get("download", 0)
    return result


def installed():
    lines = run("flatpak", "list", "--columns=ref,active").stdout.splitlines()
    return dict(line.split("\t")[:2] for line in lines if "\t" in line)


def install(link):
    state = common.State()
    state.set(True, file=link, step="preparing", package="", number=0, total=0, progress=0, errors=[])
    try:
        reference = read_reference(link)
    except (OSError, ValueError):
        reference = None
    if not reference:
        state.set(True, step="failed")
        return
    name = reference["Name"]
    remote, scope = place_of(reference)
    before = installed()
    is_here = any(line.split("/")[0] == name for line in before)
    if is_here and remote:
        newest = run("flatpak", "remote-info", scope, "--show-commit", remote, name).stdout.strip()
        is_same = newest == run("flatpak", "info", "--show-commit", name).stdout.strip()
        action = ["install", scope, "--reinstall", remote, name] if is_same else ["update", scope, name]
    elif remote:
        action = ["install", scope, remote, f"{name}//{reference['Branch']}"]
    else:
        # The place is added too, for the program to be updated.
        action = ["install", scope, "--from", reference["path"]]

    def on_text(piece, text):
        found = PROGRESS.findall(piece)
        if not found:
            return
        number, total, percent = (int(value or 1) for value in found[-1])
        rows = rows_of(text)
        # Each one counts for what it downloads.
        weights = [max(rows[key][2], 100000) if key in rows else 100000 for key in range(1, total + 1)]
        done = sum(weights[:number - 1]) + weights[number - 1] * percent / 100
        state.set(step="downloading", package=rows[number][0] if number in rows else name, number=number, total=total,
                  progress=max(state.values["progress"], done / sum(weights)))

    code, text = talk(["flatpak", *action], True, on_text)
    if code == 0:
        state.set(True, step="done", progress=1)
        return
    wrong = errors_of(text)
    after = installed()
    others = [line for line in after if line.split("/")[0] != name]
    added = [line.split("/")[0] for line in others if line not in before]
    updated = [line.split("/")[0] for line in others if before.get(line, after[line]) != after[line]]
    if not added and not updated and re.search(r"not allowed for user|NotAuthorized|dismissed", text):
        state.set(True, step="cancelled")
    else:
        state.set(True, step="failed", errors=wrong, added=added, updated=updated)


def main():
    words = sys.argv[1:]
    if words == ["--install"]:
        common.register(__file__, ENTRY, KINDS, "Installs a program from Flathub", "Instala un programa de Flathub")
    elif len(words) >= 2 and words[0] == "info":
        print(json.dumps(info(words[1])))
    elif len(words) >= 2 and words[0] == "install":
        install(words[1])
    elif len(words) == 1 and words[0].startswith("flatpak+https://"):
        common.open_window("flatpak", words[0])
    elif len(words) == 1:
        common.open_window("flatpak", common.path_of(words[0]))
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    main()
