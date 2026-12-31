#!/usr/bin/python3
"""Edits files that only the administrator can write, with the text editor of each person.

edit-as-admin.py FILE...     opens a copy of each one. When it is saved, it asks for the password and puts it in its place
edit-as-admin.py --install   makes it what opens text files, also with a double click. Those that need no permission go straight to the editor
edit-as-admin.py --remove    leaves the editor to open them, as before

The editor never runs as root: only the small program below does, with the text that was saved. It ends when the editor closes.
"""
import hashlib
import os
import shutil
import signal
import subprocess
import sys
import tempfile
import time

import gi

gi.require_version("Gio", "2.0")
gi.require_version("GioUnix", "2.0")
from gi.repository import Gio, GioUnix, GLib  # noqa: E402

HERE = os.path.dirname(os.path.realpath(__file__))
ENTRY = "umbriel-edit-as-admin.desktop"
# The rest of the text files are a kind of the first one.
EDITOR_KEY = "X-Umbriel-Editor"
TYPES = ["text/plain", "application/x-zerosize"]
# An editor that has it already open gives the file to that window, and ends.
HANDED_OVER = 3
# If there is no way to know when the editor closes, it stops after this long without saving.
LONGEST = 4 * 60 * 60

# As text, and not as a file, for root not to run what the user can change. The new file is made next to the old one, with its owner
# and permissions, and takes its place at once: a power cut leaves one or the other, never half.
# The window of the password shows how it starts and how it ends: what it does, and to which file.
SAVE = r"""# Edit as administrator:
set -eu
before=$1 after=$2 file=$3
[ -f "$file" ] || exit 4
[ -z "$before" ] || [ "$(sha256sum < "$file" | cut -d" " -f1)" = "$before" ] || exit 3
new=$(mktemp "$(dirname "$file")/.umbriel-edit.XXXXXX")
trap 'rm -f "$new"' EXIT
cp -a -- "$file" "$new"
cat > "$new"
[ "$(sha256sum < "$new" | cut -d" " -f1)" = "$after" ] || exit 5
kept=/var/backups/umbriel-edit$file
mkdir -p "$(dirname "$kept")"
cp -a -- "$file" "$kept.$(date +%Y%m%d-%H%M%S)"
sync "$new"
mv -f -- "$new" "$file"
# Only the last ten.
ls -1d -- "$kept".[0-9]*-[0-9]* | sort -r | tail -n +11 | while IFS= read -r old; do rm -f -- "$old"; done
[ "$file" != /etc/fstab ] || ! [ -d /run/systemd/system ] || systemctl daemon-reload || true
"""


def text(key):
    """What it says is in Translations.qml, with everything else that the shell says."""
    try:
        return subprocess.run(["qs", "-p", HERE, "ipc", "call", "admin", "text", key], capture_output=True, text=True, timeout=5).stdout.strip() or key
    except (OSError, subprocess.TimeoutExpired):
        return key


def digest(content):
    return hashlib.sha256(content).hexdigest()


def problems(path, copy):
    """What is wrong with those that can leave the computer without starting, or without administrator."""
    if path == "/etc/fstab":
        command = ["findmnt", "--verify", "--tab-file", copy]
    elif path == "/etc/sudoers" or path.startswith("/etc/sudoers.d/"):
        command = ["/usr/sbin/visudo", "-c", "-f", copy]
    else:
        return ""
    try:
        result = subprocess.run(command, capture_output=True, text=True, timeout=20)
    except (OSError, subprocess.TimeoutExpired):
        return ""
    if result.returncode == 0:
        return ""
    lines = (result.stdout + result.stderr).replace(copy, os.path.basename(path)).splitlines()
    # visudo cannot read the other files of that folder without permission, and that is not a mistake of this one.
    lines = [line for line in lines if "/etc/sudoers.d/" not in line]
    if path == "/etc/fstab":
        # Each error, with the folder that it is about.
        found, place = [], ""
        for line in lines:
            if line and not line[0].isspace():
                place = line
            elif "[E]" in line:
                found.append(f"{place}: {line.split('[E]')[1].strip()}")
        lines = found or lines
    return "\n".join(line for line in lines if line.strip())[:400]


def entry_path():
    return os.path.join(GLib.get_user_data_dir(), "applications", ENTRY)


def remembered():
    """The editor that opened text files before this did."""
    entry = GLib.KeyFile()
    try:
        entry.load_from_file(entry_path(), GLib.KeyFileFlags.NONE)
        return entry.get_string("Desktop Entry", EDITOR_KEY)
    except GLib.Error:
        return ""


def find_editor():
    """The one of this person for plain text. Not the one of each kind of file: that of a web page is the browser."""
    apps = [Gio.AppInfo.get_default_for_type("text/plain", False), *Gio.AppInfo.get_all_for_type("text/plain")]
    if apps[0] and apps[0].get_id() == ENTRY:
        try:
            apps.insert(0, GioUnix.DesktopAppInfo.new(remembered()))
        except TypeError:
            pass  # It is not installed any more.
    return next((app for app in apps if app and app.get_id() != ENTRY and app.get_commandline()), None)


def open_with(app, path):
    """Its process. Not with Gio, which does not say when it ends."""
    command, words = [], GLib.shell_parse_argv(app.get_commandline())[1]
    for word in words:
        if word in ("%f", "%F", "%u", "%U"):
            command.append(path)
        elif word not in ("%i", "%c", "%k"):
            command.append(word.replace("%%", "%"))
    if path not in command:
        command.append(path)
    if getattr(app, "get_boolean", lambda key: False)("Terminal"):
        command = [os.path.join(HERE, "terminal.sh"), *command]
    return command, subprocess.Popen(command, cwd=os.path.expanduser("~"), start_new_session=True)


def running(program):
    """The processes of this person that run it."""
    found = []
    wanted = os.path.realpath(shutil.which(program) or program)
    for pid in filter(str.isdigit, os.listdir("/proc")):
        try:
            if os.path.realpath(f"/proc/{pid}/exe") == wanted:
                found.append(int(pid))
        except OSError:
            pass
    return found


class Edit:
    def __init__(self, path, done):
        self.path, self.done = path, done
        self.name = os.path.basename(path)
        self.busy = self.closed = False
        self.timer = 0
        self.last_use = time.monotonic()
        base = os.path.join(os.environ.get("XDG_RUNTIME_DIR") or tempfile.gettempdir(), "umbriel-edit-admin")
        os.makedirs(base, mode=0o700, exist_ok=True)
        # The name stays the same, for the editor to know what it is.
        self.folder = tempfile.mkdtemp(dir=base)
        self.copy = os.path.join(self.folder, self.name)

    def start(self):
        try:
            with open(self.path, "rb") as file:
                content = file.read()
        except PermissionError:
            # Some cannot even be read.
            result = subprocess.run(["pkexec", "/bin/cat", "--", self.path], capture_output=True)
            if result.returncode:
                return self.finish()
            content = result.stdout
        self.saved = digest(content)
        with open(os.open(self.copy, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600), "wb") as file:
            file.write(content)
        self.tried = self.stamp()
        app = find_editor()
        if not app:
            self.tell("adminNoEditor")
            return self.finish()
        self.monitor = Gio.File.new_for_path(self.folder).monitor_directory(Gio.FileMonitorFlags.WATCH_MOVES, None)
        self.monitor.connect("changed", self.on_change)
        self.opened = time.monotonic()
        self.command, self.process = open_with(app, self.copy)
        GLib.child_watch_add(GLib.PRIORITY_DEFAULT, self.process.pid, self.on_exit)

    def stamp(self):
        try:
            info = os.stat(self.copy)
            return info.st_ino, info.st_mtime_ns, info.st_size
        except FileNotFoundError:
            return None

    # When the editor closes

    def on_exit(self, *_):
        if time.monotonic() - self.opened < HANDED_OVER:
            others = running(self.command[0])
            if others:
                self.left = len(others)
                for pid in others:
                    try:
                        GLib.unix_fd_add_full(GLib.PRIORITY_DEFAULT, os.pidfd_open(pid), GLib.IOCondition.IN, self.on_other_exit)
                    except OSError:
                        self.on_other_exit()
            else:
                GLib.timeout_add_seconds(600, self.on_wait)
            return
        self.on_close()

    def on_other_exit(self, *_):
        self.left -= 1
        if self.left == 0:
            self.on_close()
        return False

    def on_wait(self):
        if not self.busy and time.monotonic() - self.last_use > LONGEST:
            self.on_close()
            return False
        return True

    def on_close(self):
        self.closed = True
        # What was saved just before closing.
        if not self.busy:
            self.look()

    # When it is saved

    def on_change(self, *_):
        # Editors empty it, write it and rename it: only what is left at the end counts.
        if self.timer:
            GLib.source_remove(self.timer)
        self.timer = GLib.timeout_add(400, self.on_quiet)

    def on_quiet(self):
        self.timer = 0
        if not self.busy:
            self.look()
        return False

    def look(self):
        now = self.stamp()
        if now and now != self.tried:
            self.tried = now
            with open(self.copy, "rb") as file:
                self.content = file.read()
            if digest(self.content) != self.saved:
                self.last_use = time.monotonic()
                self.busy = True
                wrong = problems(self.path, self.copy)
                if wrong:
                    self.ask("adminWrong", wrong, "adminSaveAnyway", self.save)
                else:
                    self.save()
                return
        if self.closed:
            self.finish()

    def save(self, force=False):
        command = ["pkexec", "/bin/sh", "-c", SAVE, "sh", "" if force else self.saved, digest(self.content), self.path]
        process = Gio.Subprocess.new(command, Gio.SubprocessFlags.STDIN_PIPE)
        process.communicate_async(GLib.Bytes.new(self.content), None, self.on_saved)

    def on_saved(self, process, result):
        try:
            process.communicate_finish(result)
        except GLib.Error:
            pass  # It ended without reading: its code says why.
        code = process.get_exit_status() if process.get_if_exited() else -1
        if code == 0:
            self.saved = digest(self.content)
            self.tell("adminSaved", self.path)
            self.rest()
        elif code == 3:
            self.ask("adminChanged", self.path, "adminSaveAnyway", lambda: self.save(True))
        elif code in (126, 127):
            self.ask("adminNoPermission", self.path, "adminTryAgain", self.save)
        else:
            self.ask("adminFailed", self.path, "adminTryAgain", self.save)

    def rest(self):
        self.busy = False
        # It may have been saved again meanwhile.
        self.look()

    # What it says

    def tell(self, key, about=""):
        subprocess.run(["notify-send", "-a", self.name, "-i", "accessories-text-editor", "--", text(key), about], check=False)

    def ask(self, key, about, action, then):
        """The question goes away on its own if the file is saved again."""
        process = Gio.Subprocess.new(["notify-send", "-a", self.name, "-i", "dialog-warning", "-u", "critical", "-A", f"yes={text(action)}", "--",
                                      text(key), about], Gio.SubprocessFlags.STDOUT_PIPE)
        asked = self.stamp()

        def on_look():
            if self.stamp() not in (asked, None):
                process.send_signal(signal.SIGINT)
                return False
            return True
        looking = GLib.timeout_add(1000, on_look)

        def on_answer(process, result):
            if self.stamp() in (asked, None):
                GLib.source_remove(looking)
            answer = process.communicate_utf8_finish(result)[1] or ""
            if answer.strip() == "yes":
                then()
            else:
                self.rest()
        process.communicate_utf8_async(None, None, on_answer)

    def finish(self):
        shutil.rmtree(self.folder, ignore_errors=True)
        self.done()


def write_entry(editor):
    """With the icon of the editor, which is what opens."""
    icon = editor.get_string("Icon") if editor else None
    command = os.path.join(HERE, "edit-as-admin.py")
    # xdg-open, which browsers use, does not understand the quotes.
    if " " in command:
        command = f'"{command}"'
    content = f"""[Desktop Entry]
Type=Application
Name=Edit as administrator
Name[es]=Editar como administrador
Comment=Edits files of the system with your text editor
Comment[es]=Edita archivos del sistema con tu editor de texto
Exec={command} %F
Icon={icon or "accessories-text-editor"}
Terminal=false
MimeType={";".join(TYPES)};
{EDITOR_KEY}={editor.get_id() if editor else ""}
"""
    path = entry_path()
    try:
        with open(path, encoding="utf-8") as file:
            if file.read() == content:
                return
    except FileNotFoundError:
        pass
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8") as file:
        file.write(content)
    subprocess.run(["update-desktop-database", os.path.dirname(path)], check=False)


def default_of(kind):
    app = Gio.AppInfo.get_default_for_type(kind, False)
    return app.get_id() if app else ""


def text_types(editor):
    """The kinds of text that the editor says it opens."""
    return ["text/plain", *(kind for kind in editor.get_supported_types() if kind != "text/plain" and Gio.content_type_is_a(kind, "text/plain"))]


def set_default(name, kinds):
    if kinds:
        subprocess.run(["xdg-mime", "default", name, *kinds], check=False)


def install():
    editor = find_editor()
    taken = [kind for kind in text_types(editor) if default_of(kind) in (editor.get_id(), ENTRY)] if editor else []
    others = {kind: default_of(kind) for kind in TYPES if kind not in taken}
    write_entry(editor)
    set_default(ENTRY, taken)
    # Those that something else opened go on as they were: this one would go first for being in the folder of the user.
    for kind, before in others.items():
        if before not in ("", ENTRY):
            set_default(before, [kind])


def remove():
    editor = find_editor()
    if editor:
        set_default(editor.get_id(), [kind for kind in text_types(editor) if default_of(kind) == ENTRY])
    if os.path.exists(entry_path()):
        os.remove(entry_path())
        subprocess.run(["update-desktop-database", os.path.dirname(entry_path())], check=False)


def main():
    if sys.argv[1:] == ["--install"]:
        return install()
    if sys.argv[1:] == ["--remove"]:
        return remove()
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    loop = GLib.MainLoop()
    edits = []
    pending = [0]

    def done():
        pending[0] -= 1
        if pending[0] == 0:
            GLib.idle_add(loop.quit)
    for name in sys.argv[1:]:
        path = os.path.realpath(Gio.File.new_for_commandline_arg(name).get_path() or name)
        if not os.path.isfile(path):
            continue
        if os.access(path, os.W_OK):
            # It does not need any permission.
            app = find_editor()
            if app:
                open_with(app, path)
            continue
        edits.append(Edit(path, done))
    pending[0] = len(edits)
    for edit in edits:
        edit.start()
    # Another editor may have been chosen since the last time.
    if os.path.exists(entry_path()):
        write_entry(find_editor())
    if edits:
        loop.run()


if __name__ == "__main__":
    main()
