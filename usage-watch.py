#!/usr/bin/python3
"""Tells the shell which programs use a camera, whether something asks for the location, how many ask to stay awake, and what they
are downloading or copying; and locks the session before the computer sleeps. It also lets the programs of Flatpak ask to open with it,
and tells the memories and disks, which disks.py finds.

Most programs open cameras directly, so PipeWire does not know. The kernel tells when one is opened or closed, and only then
are its users looked for; GeoClue tells about the location. Those that do not want the session to lock, as browsers while they
show a video, ask the service org.freedesktop.ScreenSaver, that desktops provide; what asks in the way of Wayland instead goes
straight to Umbriel. logind tells before sleeping, whatever asked for it, and waits up to 5 seconds. All of it in one program, as each one takes about 14 MB. InUse.qml runs this and gets a JSON object per line:
    {"camera": ["brave"], "location": false, "awake": 0}
What is in progress goes apart, as it changes much more:
    {"tasks": {"freedownloadmanager": {"progress": 0.4, "count": 2}}}
"""
import ctypes
import glob
import json
import os
import re
import subprocess
import sys

sys.dont_write_bytecode = True
import disks
from gi.repository import Gio, GLib

IN_CLOSE = 0x08 | 0x10
IN_OPEN = 0x20
IN_CREATE = 0x100
IN_ATTRIB = 0x04
IN_NONBLOCK = 0o4000
IN_CLOEXEC = 0o2000000
# They only pass the picture on; InUse.qml sees who gets it.
CARRIERS = {"pipewire", "wireplumber"}
GEOCLUE = "org.freedesktop.GeoClue2"
SCREEN_SAVER = "org.freedesktop.ScreenSaver"
LOGIND = "org.freedesktop.login1"
SCREEN_SAVER_INTERFACE = f"""<node><interface name="{SCREEN_SAVER}">
<method name="Inhibit"><arg type="s" direction="in"/><arg type="s" direction="in"/><arg type="u" direction="out"/></method>
<method name="UnInhibit"><arg type="u" direction="in"/></method>
</interface></node>"""
# As in config/umbriel-edit.portal. Only this answers it here: the desktops of others bring their own.
BACKGROUND = "org.freedesktop.impl.portal.Background"
BACKGROUND_INTERFACE = f"""<node><interface name="{BACKGROUND}">
<method name="GetAppState"><arg type="a{{sv}}" direction="out"/></method>
<method name="NotifyBackground"><arg type="o" direction="in"/><arg type="s" direction="in"/><arg type="s" direction="in"/>
<arg type="u" direction="out"/><arg type="a{{sv}}" direction="out"/></method>
<signal name="RunningApplicationsChanged"/>
</interface></node>"""
libc = ctypes.CDLL(None, use_errno=True)


def camera_users():
    """Names of the programs of this user with a camera open."""
    users = set()
    for link in glob.iglob("/proc/[0-9]*/fd/*"):
        try:
            if not re.fullmatch(r"/dev/video\d+", os.readlink(link)):
                continue
            process = link.split("/")[2]
            with open(f"/proc/{process}/comm", encoding="utf8", errors="replace") as file:
                name = file.read().strip()
        except OSError:
            continue
        if name not in CARRIERS:
            users.add(name)
    return sorted(users)


class AwakeRequests:
    """The service that programs ask not to lock the session."""
    def __init__(self, tell):
        self.tell = tell
        # Who made each request, by its number.
        self.requests = {}
        self.watches = {}
        self.last = 0
        bus = Gio.bus_get_sync(Gio.BusType.SESSION)
        interface = Gio.DBusNodeInfo.new_for_xml(SCREEN_SAVER_INTERFACE).interfaces[0]
        # Some programs use one path and some the other.
        for path in "/org/freedesktop/ScreenSaver", "/ScreenSaver":
            bus.register_object(path, interface, self.on_call)
        # If another program has the name, this one gets it when that one leaves.
        Gio.bus_own_name_on_connection(bus, SCREEN_SAVER, Gio.BusNameOwnerFlags.NONE, None, None)

    def forget(self, sender):
        """A program that closes does not take its requests back."""
        for number in [number for number, owner in self.requests.items() if owner == sender]:
            del self.requests[number]
        Gio.bus_unwatch_name(self.watches.pop(sender))
        self.tell(len(self.requests))

    def on_call(self, bus, sender, _path, _interface, method, parameters, invocation):
        if method == "Inhibit":
            self.last += 1
            self.requests[self.last] = sender
            if sender not in self.watches:
                self.watches[sender] = Gio.bus_watch_name_on_connection(
                    bus, sender, Gio.BusNameWatcherFlags.NONE, None, lambda _bus, name: self.forget(name))
            invocation.return_value(GLib.Variant("(u)", (self.last,)))
        else:
            number = parameters.unpack()[0]
            if self.requests.get(number) == sender:
                del self.requests[number]
            invocation.return_value(None)
        self.tell(len(self.requests))


class Tasks:
    """How far the downloads and copies of each program are, which is what the icons of Ubuntu and KDE show."""
    def __init__(self):
        self.tasks = {}
        # The connection that told each one: a program that closes does not say that it has ended.
        self.senders = {}
        self.shown = {}
        self.pending = 0
        Gio.bus_get_sync(Gio.BusType.SESSION).signal_subscribe(
            None, "com.canonical.Unity.LauncherEntry", "Update", None, None, Gio.DBusSignalFlags.NONE, self.on_update)

    def on_update(self, bus, sender, _path, _interface, _signal, parameters):
        if parameters.get_type_string() != "(sa{sv})":
            return
        address, changes = parameters.unpack()
        name = address.removeprefix("application://").removesuffix(".desktop")
        # Each time it only tells what changes.
        task = self.tasks.setdefault(name, {})
        task.update({key: changes[key] for key in ("progress", "progress-visible", "count", "count-visible") if key in changes})
        if name not in self.senders:
            self.senders[name] = Gio.bus_watch_name_on_connection(
                bus, sender, Gio.BusNameWatcherFlags.NONE, None, lambda *_: self.forget(name))
        self.plan()

    def forget(self, name):
        Gio.bus_unwatch_name(self.senders.pop(name))
        del self.tasks[name]
        self.plan()

    def plan(self):
        # They can tell it many times a second.
        if not self.pending:
            self.pending = GLib.timeout_add(250, self.tell)

    def tell(self):
        self.pending = 0
        shown = {name: {"progress": round(min(1, max(0, task.get("progress", 0))), 2),
                        "count": task.get("count", 0) if task.get("count-visible") else 0}
                 for name, task in self.tasks.items() if task.get("progress-visible")}
        if shown != self.shown:
            self.shown = shown
            print(json.dumps({"tasks": shown}), flush=True)
        return False


class SleepLock:
    """Locks the session before the computer sleeps: otherwise the desktop would be seen on waking up."""
    def __init__(self, bus):
        self.bus = bus
        # While it is open, logind waits.
        self.hold = None
        self.locking = False
        self.is_going = False
        bus.signal_subscribe(LOGIND, f"{LOGIND}.Manager", "PrepareForSleep", "/org/freedesktop/login1", None,
                             Gio.DBusSignalFlags.NONE, self.on_sleep)
        self.take()

    def take(self):
        if self.hold is not None:
            return
        try:
            _, files = self.bus.call_with_unix_fd_list_sync(
                LOGIND, "/org/freedesktop/login1", f"{LOGIND}.Manager", "Inhibit",
                GLib.Variant("(ssss)", ("sleep", "Shell", "Lock the session first", "delay")),
                GLib.VariantType("(h)"), Gio.DBusCallFlags.NONE, -1, None, None)
            self.hold = files.steal_fds()[0]
        except GLib.Error as error:
            print("the computer will not wait for the lock screen before sleeping:", error.message, file=sys.stderr, flush=True)

    def release(self):
        if self.hold is not None:
            os.close(self.hold)
            self.hold = None

    def on_sleep(self, _bus, _sender, _path, _interface, _signal, parameters):
        self.is_going = parameters.unpack()[0]
        if self.locking:
            return
        if self.is_going:
            self.locking = True
            process = subprocess.Popen([os.path.join(os.path.dirname(os.path.abspath(__file__)), "lock.sh"), "wait"],
                                       stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL)
            GLib.child_watch_add(GLib.PRIORITY_DEFAULT, process.pid, self.on_locked, process)
        else:
            self.take()

    def on_locked(self, *_):
        self.locking = False
        # If it woke up meanwhile, the same one is kept for the next time.
        if self.is_going:
            self.release()
        else:
            self.take()


class Background:
    """The portal only lets the programs of Flatpak ask to open with the session if somebody is in charge of the ones in the background, though
    it writes the file by itself. autostart.py has the rest."""
    def __init__(self):
        bus = Gio.bus_get_sync(Gio.BusType.SESSION)
        bus.register_object("/org/freedesktop/portal/desktop", Gio.DBusNodeInfo.new_for_xml(BACKGROUND_INTERFACE).interfaces[0], self.on_call)
        Gio.bus_own_name_on_connection(bus, "org.freedesktop.impl.portal.desktop.umbriel_edit", Gio.BusNameOwnerFlags.NONE, None, None)

    def on_call(self, _bus, _sender, _path, _interface, method, _parameters, invocation):
        if method == "NotifyBackground":
            # They can stay there.
            invocation.return_value(GLib.Variant("(ua{sv})", (0, {"result": GLib.Variant("u", 1)})))
        else:
            # Which ones have a window is not told.
            invocation.return_value(GLib.Variant("(a{sv})", ({},)))


class Watch:
    def __init__(self):
        self.state = {"camera": [], "location": False, "awake": 0}
        self.pending = 0
        self.inotify = libc.inotify_init1(IN_NONBLOCK | IN_CLOEXEC)
        # New ones, when they are plugged in and when their permissions arrive.
        libc.inotify_add_watch(self.inotify, b"/dev", IN_CREATE)
        self.watch_cameras()
        GLib.io_add_watch(self.inotify, GLib.PRIORITY_DEFAULT, GLib.IO_IN, self.on_event)
        self.look()
        bus = Gio.bus_get_sync(Gio.BusType.SYSTEM)
        # It only runs while something needs it, and it must not be started for this.
        self.geoclue = Gio.DBusProxy.new_sync(
            bus, Gio.DBusProxyFlags.DO_NOT_AUTO_START | Gio.DBusProxyFlags.DO_NOT_CONNECT_SIGNALS, None,
            GEOCLUE, "/org/freedesktop/GeoClue2/Manager", f"{GEOCLUE}.Manager")
        self.geoclue.connect("g-properties-changed", self.on_location)
        self.geoclue.connect("notify::g-name-owner", self.on_location)
        self.on_location()
        self.sleep_lock = SleepLock(bus)
        AwakeRequests(lambda count: self.tell(awake=count))
        Tasks()
        Background()
        disks.Watcher(lambda news: print(json.dumps(news), flush=True))

    def watch_cameras(self):
        for path in glob.glob("/dev/video[0-9]*"):
            libc.inotify_add_watch(self.inotify, path.encode(), IN_OPEN | IN_CLOSE | IN_ATTRIB)

    def on_event(self, *_):
        os.read(self.inotify, 65536)
        # Programs open every camera for a moment to list them: only what stays open counts.
        if not self.pending:
            self.pending = GLib.timeout_add(400, self.look)
        return True

    def look(self):
        self.pending = 0
        self.watch_cameras()
        self.tell(camera=camera_users() if glob.glob("/dev/video[0-9]*") else [])
        return False

    def on_location(self, *_):
        in_use = self.geoclue.get_cached_property("InUse")
        self.tell(location=bool(self.geoclue.get_name_owner() and in_use and in_use.get_boolean()))

    def tell(self, **changes):
        state = {**self.state, **changes}
        if state != self.state:
            self.state = state
            print(json.dumps(state), flush=True)


if __name__ == "__main__":
    watch = Watch()
    GLib.MainLoop().run()
