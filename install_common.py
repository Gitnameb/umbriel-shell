"""What deb-install.py and flatpak-install.py share. ProgramInstaller.qml shows what they say."""
import hashlib
import json
import os
import shutil
import subprocess
import tempfile
import time
import urllib.parse

HERE = os.path.dirname(os.path.realpath(__file__))
CACHE = os.path.join(os.environ.get("XDG_CACHE_HOME") or os.path.expanduser("~/.cache"), "umbriel-edit", "install")
RUNTIME = os.path.join(os.environ.get("XDG_RUNTIME_DIR") or tempfile.gettempdir(), "umbriel-edit-install")
STATE = os.path.join(RUNTIME, "state.json")
ENGLISH = dict(os.environ, LC_ALL="C.UTF-8")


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
    def __init__(self):
        self.path, self.values, self.last = STATE, {}, 0
        os.makedirs(RUNTIME, mode=0o700, exist_ok=True)

    def set(self, force=False, **values):
        self.values.update(values)
        # It can change hundreds of times a second.
        if force or time.monotonic() - self.last > 0.1:
            self.last = time.monotonic()
            with open(self.path + ".new", "w", encoding="utf-8") as output:
                json.dump(self.values, output)
            os.replace(self.path + ".new", self.path)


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
