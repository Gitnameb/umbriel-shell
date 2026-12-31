"""What deb-install.py, flatpak-install.py, remove-program.py and updates.py share. ProgramInstaller.qml and Updates.qml show what they say."""
import fcntl
import hashlib
import json
import os
import pty
import re
import shutil
import struct
import subprocess
import tempfile
import termios
import time
import urllib.parse

HERE = os.path.dirname(os.path.realpath(__file__))
CACHE = os.path.join(os.environ.get("XDG_CACHE_HOME") or os.path.expanduser("~/.cache"), "umbriel-edit", "install")
RUNTIME = os.path.join(os.environ.get("XDG_RUNTIME_DIR") or tempfile.gettempdir(), "umbriel-edit-install")
STATE = os.path.join(RUNTIME, "state.json")
ENGLISH = dict(os.environ, LC_ALL="C.UTF-8")
UNITS = {"bytes": 1, "byte": 1, "kB": 1000, "MB": 1000 ** 2, "GB": 1000 ** 3}
# " 3.     org.gnome.Platform     51     i     flathub     < 435.0 MB (partial)"
ROW = re.compile(r"^\s*(\d+)\.\s+(?:\[.\]\s+)?(\S+)\s+(\S+)\s+([iur])\S*\s+\S+(?:\s+<?\s*([\d.,]+)\s*(\w+))?", re.M)
PROGRESS = re.compile(r"(?:Installing|Updating)(?: (\d+)/(\d+))?…[^%\r\n]*?(\d+)%")


def run(*command):
    return subprocess.run(command, capture_output=True, text=True, errors="replace", env=ENGLISH)


def language():
    return (os.environ.get("LC_ALL") or os.environ.get("LC_MESSAGES") or os.environ.get("LANG") or "").split(".")[0]


def keep_icon(content, extension):
    """Only the last one."""
    shutil.rmtree(CACHE, ignore_errors=True)
    os.makedirs(CACHE, mode=0o700)
    path = os.path.join(CACHE, hashlib.sha256(content).hexdigest()[:16] + extension)
    with open(path, "wb") as output:
        output.write(content)
    return path


class State:
    def __init__(self, path=STATE):
        self.path, self.values, self.last = path, {}, 0
        os.makedirs(RUNTIME, mode=0o700, exist_ok=True)

    def set(self, force=False, **values):
        self.values.update(values)
        # It can change hundreds of times a second.
        if force or time.monotonic() - self.last > 0.1:
            self.last = time.monotonic()
            with open(self.path + ".new", "w", encoding="utf-8") as output:
                json.dump(self.values, output)
            os.replace(self.path + ".new", self.path)


def talk(command, accepts, on_text):
    """flatpak only tells how it goes to a terminal, so it gets one. With its option to say yes to everything it would not ask for the
    password either: here it is told yes to the questions in "accepts", which are what the window has shown, and no to anything else."""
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
            is_expected = any(words in piece for words in accepts)
            os.write(terminal, b"0\n" if "[0-" in question.group() else b"y\n" if is_runtime or is_expected else b"n\n")
        on_text(piece, text)
    return os.waitstatus_to_exitcode(os.waitpid(child, 0)[1]), text


def errors_of(text):
    return [line[2:].strip() for line in text.splitlines() if line.startswith("E:")][:3]


def follow_apt(lines, state, total, share=1):
    """Tells how apt goes, from what it says there, and gives back what went wrong. "share" is how much of the bar is for it."""
    downloads, reasons = {}, []
    for line in lines:
        # What comes from a folder does not count.
        # Get:1 http://deb.debian.org/debian trixie/main amd64 cowsay all 3.03 [21 kB]
        found = re.match(r"Get:(\d+) [^/\s]\S* \S+ \S+ (\S+) ", line)
        kind, _, rest = line.partition(":")
        if found:
            downloads[found.group(1)] = found.group(2)
            state.set(True, step="downloading", package=found.group(2), number=len(downloads), total=total)
        elif kind == "dlstatus" and rest.count(":") >= 2:
            # Half of the bar, if there is something to download.
            state.set(progress=share * float(rest.split(":")[1]) / 200 if downloads else 0)
        elif kind == "pmstatus" and rest.count(":") >= 2:
            package, percent = rest.split(":")[0], float(re.search(r":([\d.]+):", rest).group(1))
            if package == "dpkg-exec":
                package = ""
            start = 0.5 if downloads else 0
            state.set(step="installing", package=package or state.values["package"], number=0, total=0, progress=share * (start + percent / 100 * (1 - start)))
        elif kind == "pmerror" and rest.count(":") >= 2:
            reasons.append(f"{rest.split(':')[0]}: {rest.split(':', 2)[2].strip()}")
        elif state.values["step"] == "asking":
            state.set(True, step="preparing")
    return reasons


def rows_of(text):
    """What it is going to do: { number: (id, is it an update, bytes to download) }"""
    result = {}
    for number, name, _, action, size, unit in ROW.findall(text):
        result[int(number)] = (name, action == "u", float(size.replace(",", ".") or 0) * UNITS.get(unit, 0) if size else 0)
    return result


def flatpak_progress(state, name="", start=0, end=1):
    """For talk(): tells how flatpak goes, between those two points of the bar."""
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
                  progress=max(state.values["progress"], start + (end - start) * done / sum(weights)))
    return on_text


def flatpak_errors(text):
    return [line.split(":", 1)[1].strip() for line in text.splitlines() if re.match(r"(error|Error):", line)][-3:]


def is_refused(text):
    """Whether the password was not given to flatpak."""
    return re.search(r"not allowed for user|NotAuthorized|dismissed", text) is not None


def path_of(word):
    return os.path.abspath(urllib.parse.unquote(word[7:]) if word.startswith("file://") else word)


def open_window(kind, what):
    os.execvp("qs", ["qs", "-p", HERE, "ipc", "call", "install", "open", kind, what])


def register(program, entry, kinds, about, about_in_spanish):
    """Makes it what opens these files or links."""
    folder = os.path.join(os.environ.get("XDG_DATA_HOME") or os.path.expanduser("~/.local/share"), "applications")
    os.makedirs(folder, exist_ok=True)
    command = os.path.join(HERE, os.path.basename(program))
    # xdg-open, which browsers use, does not understand the quotes.
    if " " in command:
        command = f'"{command}"'
    with open(os.path.join(folder, entry), "w", encoding="utf-8") as output:
        output.write(f"""[Desktop Entry]
Type=Application
Name=Install
Name[es]=Instalar
Comment={about}
Comment[es]={about_in_spanish}
Exec={command} %u
Icon=package-x-generic
Terminal=false
MimeType={";".join(kinds)};
""")
    subprocess.run(["update-desktop-database", folder], check=False)
    subprocess.run(["xdg-mime", "default", entry, *kinds], check=False)
