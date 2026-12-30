#!/usr/bin/python3
"""Bluetooth agent: BlueZ asks it for pairing codes and for permission to receive files, and it asks the shell.

Quickshell cannot offer D-Bus objects, so BluetoothPrompt.qml runs this. It writes one JSON object per line for each
request and reads the answers the same way:
    {"id": 1, "type": "confirm", "device": "/org/bluez/hci0/dev_…", "code": "123456"}
    {"id": 1, "accept": true}
Received files go to the downloads folder.
"""
import json
import os
import shutil
import signal
import subprocess
import sys
import time

from gi.repository import Gio, GLib

AGENT_PATH = "/org/umbriel_edit/bluetooth_agent"
FILE_AGENT_PATH = "/org/umbriel_edit/bluetooth_file_agent"
INTERFACE = """
<node><interface name="org.bluez.Agent1">
  <method name="Release"/>
  <method name="Cancel"/>
  <method name="RequestPinCode"><arg type="o" direction="in"/><arg type="s" direction="out"/></method>
  <method name="RequestPasskey"><arg type="o" direction="in"/><arg type="u" direction="out"/></method>
  <method name="DisplayPinCode"><arg type="o" direction="in"/><arg type="s" direction="in"/></method>
  <method name="DisplayPasskey">
    <arg type="o" direction="in"/><arg type="u" direction="in"/><arg type="q" direction="in"/>
  </method>
  <method name="RequestConfirmation"><arg type="o" direction="in"/><arg type="u" direction="in"/></method>
  <method name="RequestAuthorization"><arg type="o" direction="in"/></method>
  <method name="AuthorizeService"><arg type="o" direction="in"/><arg type="s" direction="in"/></method>
</interface></node>
"""
FILE_INTERFACE = """
<node><interface name="org.bluez.obex.Agent1">
  <method name="Release"/>
  <method name="Cancel"/>
  <method name="AuthorizePush"><arg type="o" direction="in"/><arg type="s" direction="out"/></method>
</interface></node>
"""
# Where distributions keep it.
SERVICE_FOLDERS = ["/usr/libexec/bluetooth", "/usr/lib/bluetooth"]
# The service only writes here. Files leave when they are complete.
INCOMING = os.path.realpath(os.path.join(GLib.get_user_cache_dir(), "obexd"))
OBJECT_PUSH = "00001105-0000-1000-8000-00805f9b34fb"
# A device that has just been accepted may start its services; after that, only if it connects automatically.
SERVICE_SECONDS = 60


class Agent:
    """What both agents share: questions to the shell and their answers."""
    last_id = 0
    # Goes in the "cancel" message, to tell which questions are gone.
    subject = ""
    error_prefix = "org.bluez.Error"

    def __init__(self, bus):
        self.bus = bus
        self.owner = None
        self.waiting = {}

    def send(self, **message):
        print(json.dumps(message), flush=True)

    def ask(self, kind, source, invocation=None, **details):
        Agent.last_id += 1
        if invocation:
            self.waiting[Agent.last_id] = (kind, source, invocation)
        self.send(id=Agent.last_id, type=kind, **details)

    def reject(self, invocation, reason="Rejected"):
        invocation.return_dbus_error(f"{self.error_prefix}.{reason}", reason)

    def cancel(self):
        for _kind, _source, invocation in self.waiting.values():
            self.reject(invocation, "Canceled")
        self.waiting.clear()
        self.send(type="cancel", subject=self.subject)

    def answer(self, message):
        # It may have been canceled in the meantime.
        kind, source, invocation = self.waiting.pop(message.get("id"), (None, None, None))
        if not invocation:
            return
        if message.get("accept"):
            self.accept(kind, source, invocation, message)
        else:
            self.reject(invocation)

    def call(self, name, path, interface, method, parameters):
        return self.bus.call_sync(name, path, interface, method, parameters, None, Gio.DBusCallFlags.NONE, 5000, None)

    def unregister(self, _bus, _name):
        self.owner = None
        self.waiting.clear()
        self.send(type="cancel", subject=self.subject)


class PairingAgent(Agent):
    subject = "pairing"

    def __init__(self, bus):
        super().__init__(bus)
        self.accepted = {}

    def on_call(self, _bus, sender, _path, _interface, method, parameters, invocation):
        if sender != self.owner:
            self.reject(invocation)
            return
        arguments = parameters.unpack()
        device = arguments[0] if arguments else ""
        if method == "RequestPinCode":
            self.ask("pin", device, invocation, device=device)
        elif method == "RequestPasskey":
            self.ask("passkey", device, invocation, device=device)
        elif method == "RequestConfirmation":
            self.ask("confirm", device, invocation, device=device, code=f"{arguments[1]:06}")
        elif method == "RequestAuthorization":
            self.ask("authorize", device, invocation, device=device)
        elif method == "AuthorizeService":
            # Each file is asked about on its own.
            if arguments[1].lower() == OBJECT_PUSH or time.monotonic() - self.accepted.get(device, -SERVICE_SECONDS) < SERVICE_SECONDS:
                invocation.return_value(None)
            else:
                self.reject(invocation)
        else:
            if method == "DisplayPasskey":
                self.ask("display", device, device=device, code=f"{arguments[1]:06}", entered=arguments[2])
            elif method == "DisplayPinCode":
                self.ask("display", device, device=device, code=arguments[1], entered=0)
            else:
                self.cancel()
            invocation.return_value(None)

    def accept(self, kind, device, invocation, message):
        value = None
        if kind == "pin":
            value = GLib.Variant("(s)", (message["value"],))
        elif kind == "passkey":
            value = GLib.Variant("(u)", (int(message["value"]),))
        self.accepted[device] = time.monotonic()
        invocation.return_value(value)

    def register(self, _bus, _name, owner):
        self.owner = owner

        def call(method, parameters):
            self.call("org.bluez", "/org/bluez", "org.bluez.AgentManager1", method, parameters)
        try:
            call("RegisterAgent", GLib.Variant("(os)", (AGENT_PATH, "KeyboardDisplay")))
            call("RequestDefaultAgent", GLib.Variant("(o)", (AGENT_PATH,)))
        except GLib.Error as error:
            print(error.message, file=sys.stderr)


class FileAgent(Agent):
    """Files that other devices send. The first one of each connection is asked about; the rest come with it."""
    subject = "file"
    error_prefix = "org.bluez.obex.Error"

    def __init__(self, bus):
        super().__init__(bus)
        self.service = None
        self.start_delay = 1
        self.accepted_sessions = set()
        # What is being received, by transfer path.
        self.transfers = {}
        bus.signal_subscribe("org.bluez.obex", "org.freedesktop.DBus.Properties", "PropertiesChanged", None,
                             "org.bluez.obex.Transfer1", Gio.DBusSignalFlags.NONE, self.on_change)

    def properties(self, path, interface):
        reply = self.call("org.bluez.obex", path, "org.freedesktop.DBus.Properties", "GetAll",
                          GLib.Variant("(s)", (f"org.bluez.obex.{interface}",)))
        return reply.unpack()[0]

    def on_call(self, _bus, sender, _path, _interface, method, parameters, invocation):
        if sender != self.owner:
            self.reject(invocation)
        elif method == "AuthorizePush":
            path = parameters.unpack()[0]
            try:
                transfer = self.properties(path, "Transfer1")
                address = self.properties(transfer["Session"], "Session1").get("Destination", "")
            except (GLib.Error, KeyError) as error:
                print(error, file=sys.stderr)
                self.reject(invocation)
                return
            details = {"address": address, "name": safe_name(transfer.get("Name", "")), "size": transfer.get("Size", 0)}
            source = (path, transfer["Session"], details)
            if transfer["Session"] in self.accepted_sessions:
                self.accept("file", source, invocation, None)
            else:
                self.ask("file", source, invocation, **details)
        else:
            if method == "Cancel":
                self.cancel()
            invocation.return_value(None)

    def accept(self, _kind, source, invocation, _message):
        path, session, details = source
        self.accepted_sessions.add(session)
        file = free_path(INCOMING, details["name"])
        self.transfers[path] = {**details, "path": file}
        invocation.return_value(GLib.Variant("(s)", (file,)))

    def on_change(self, _bus, _sender, path, _interface, _signal, parameters):
        transfer = self.transfers.get(path)
        if not transfer:
            return
        changed = parameters.unpack()[1]
        if "Transferred" in changed and transfer["size"]:
            self.send(type="progress", address=transfer["address"], fraction=changed["Transferred"] / transfer["size"])
        if changed.get("Status") in ("complete", "error"):
            del self.transfers[path]
            self.finish(transfer, changed["Status"] == "complete")

    def finish(self, transfer, complete):
        partial = transfer["path"]
        try:
            if complete:
                folder = GLib.get_user_special_dir(GLib.UserDirectory.DIRECTORY_DOWNLOAD) or GLib.get_home_dir()
                transfer["path"] = shutil.move(partial, free_path(folder, transfer["name"]))
            elif os.path.exists(partial):
                # The service usually removes it.
                os.unlink(partial)
        except OSError as error:
            print(error, file=sys.stderr)
            complete = False
        self.send(type="received" if complete else "receiveFailed", **transfer)

    def register(self, _bus, _name, owner):
        self.owner = owner
        self.start_delay = 1
        self.accepted_sessions.clear()
        self.offer(owner, 5)

    def offer(self, owner, tries):
        """There can only be one, and when the shell reloads the one of before may still be there."""
        if owner != self.owner:
            return False
        try:
            self.call("org.bluez.obex", "/org/bluez/obex", "org.bluez.obex.AgentManager1", "RegisterAgent",
                      GLib.Variant("(o)", (FILE_AGENT_PATH,)))
        except GLib.Error as error:
            if tries > 1 and "AlreadyExists" in error.message:
                GLib.timeout_add_seconds(2, self.offer, owner, tries - 1)
            else:
                print(error.message, file=sys.stderr)
        return False

    def unregister(self, bus, name):
        super().unregister(bus, name)
        for transfer in self.transfers.values():
            self.finish(transfer, False)
        self.transfers.clear()
        GLib.timeout_add_seconds(self.start_delay, self.start_service)
        self.start_delay = min(self.start_delay * 2, 300)

    def start_service(self):
        """Not through D-Bus: that way it also offers contacts and messages, and without Evolution it then forgets to
        offer to receive files."""
        if self.owner:
            return False
        command = shutil.which("obexd", path=os.pathsep.join([os.environ.get("PATH", ""), *SERVICE_FOLDERS]))
        if command:
            os.makedirs(INCOMING, mode=0o700, exist_ok=True)
            self.service = subprocess.Popen([command, "--nodetach", "--plugin=bluetooth,filesystem,opp", f"--root={INCOMING}"],
                                            stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL,
                                            stderr=subprocess.DEVNULL)
        else:
            print("obexd not found: files cannot be received", file=sys.stderr)
        return False

    def stop_service(self):
        if self.service:
            self.service.terminate()


def safe_name(name):
    """The name comes from the other device: without folders, hidden files or strange characters."""
    name = "".join(c for c in name.replace("\\", "/").split("/")[-1] if c.isprintable()).strip().lstrip(".")
    stem, extension = os.path.splitext(name)
    return stem[:100] + extension[:20] or "file"


def free_path(folder, name):
    os.makedirs(folder, exist_ok=True)
    stem, extension = os.path.splitext(name)
    path = os.path.join(folder, name)
    number = 1
    while os.path.lexists(path):
        path = os.path.join(folder, f"{stem} ({number}){extension}")
        number += 1
    return path


def main():
    loop = GLib.MainLoop()
    system = Gio.bus_get_sync(Gio.BusType.SYSTEM)
    session = Gio.bus_get_sync(Gio.BusType.SESSION)
    pairing = PairingAgent(system)
    files = FileAgent(session)
    # Watching the names also registers the agents again if a service restarts.
    for agent, bus, path, interface, name in ((pairing, system, AGENT_PATH, INTERFACE, "org.bluez"),
                                              (files, session, FILE_AGENT_PATH, FILE_INTERFACE, "org.bluez.obex")):
        bus.register_object(path, Gio.DBusNodeInfo.new_for_xml(interface).interfaces[0], agent.on_call, None, None)
        Gio.bus_watch_name_on_connection(bus, name, Gio.BusNameWatcherFlags.NONE, agent.register, agent.unregister)

    def on_input(*_):
        line = sys.stdin.readline()
        if not line:
            # The shell is gone.
            loop.quit()
            return False
        message = json.loads(line)
        pairing.answer(message)
        files.answer(message)
        return True
    GLib.io_add_watch(sys.stdin, GLib.PRIORITY_DEFAULT, GLib.IO_IN | GLib.IO_HUP, on_input)
    GLib.unix_signal_add(GLib.PRIORITY_DEFAULT, signal.SIGTERM, loop.quit)
    loop.run()
    files.stop_service()


main()
