#!/usr/bin/python3
"""Bluetooth pairing agent: BlueZ asks it for codes and permissions, and it passes them on to the shell.

Quickshell cannot offer D-Bus objects, so BluetoothPrompt.qml runs this. It writes one JSON object per line for each
request and reads the answers the same way:
    {"id": 1, "type": "confirm", "device": "/org/bluez/hci0/dev_…", "code": "123456"}
    {"id": 1, "accept": true}
"""
import json
import sys
import time

from gi.repository import Gio, GLib

AGENT_PATH = "/org/umbriel_edit/bluetooth_agent"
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
# A device that has just been accepted may start its services; after that, only if it connects automatically.
SERVICE_SECONDS = 60


class Agent:
    def __init__(self, bus):
        self.bus = bus
        self.owner = None
        self.waiting = {}
        self.accepted = {}
        self.last_id = 0

    def send(self, **message):
        print(json.dumps(message), flush=True)

    def ask(self, kind, device, invocation=None, **details):
        self.last_id += 1
        if invocation:
            self.waiting[self.last_id] = (kind, device, invocation)
        self.send(id=self.last_id, type=kind, device=device, **details)

    def reject(self, invocation, reason="Rejected"):
        invocation.return_dbus_error(f"org.bluez.Error.{reason}", reason)

    def on_call(self, _bus, sender, _path, _interface, method, parameters, invocation):
        if sender != self.owner:
            self.reject(invocation)
            return
        arguments = parameters.unpack()
        device = arguments[0] if arguments else ""
        if method == "RequestPinCode":
            self.ask("pin", device, invocation)
        elif method == "RequestPasskey":
            self.ask("passkey", device, invocation)
        elif method == "RequestConfirmation":
            self.ask("confirm", device, invocation, code=f"{arguments[1]:06}")
        elif method == "RequestAuthorization":
            self.ask("authorize", device, invocation)
        elif method == "AuthorizeService":
            if time.monotonic() - self.accepted.get(device, -SERVICE_SECONDS) < SERVICE_SECONDS:
                invocation.return_value(None)
            else:
                self.reject(invocation)
        else:
            if method == "DisplayPasskey":
                self.ask("display", device, code=f"{arguments[1]:06}", entered=arguments[2])
            elif method == "DisplayPinCode":
                self.ask("display", device, code=arguments[1], entered=0)
            else:
                self.cancel()
            invocation.return_value(None)

    def cancel(self):
        for _kind, _device, invocation in self.waiting.values():
            self.reject(invocation, "Canceled")
        self.waiting.clear()
        self.send(type="cancel")

    def answer(self, message):
        # It may have been canceled in the meantime.
        kind, device, invocation = self.waiting.pop(message.get("id"), (None, None, None))
        if not invocation:
            return
        if not message.get("accept"):
            self.reject(invocation)
            return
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
            self.bus.call_sync("org.bluez", "/org/bluez", "org.bluez.AgentManager1", method, parameters, None,
                               Gio.DBusCallFlags.NONE, -1, None)
        try:
            call("RegisterAgent", GLib.Variant("(os)", (AGENT_PATH, "KeyboardDisplay")))
            call("RequestDefaultAgent", GLib.Variant("(o)", (AGENT_PATH,)))
        except GLib.Error as error:
            print(error.message, file=sys.stderr)

    def unregister(self, _bus, _name):
        self.owner = None
        self.waiting.clear()
        self.send(type="cancel")


def main():
    loop = GLib.MainLoop()
    bus = Gio.bus_get_sync(Gio.BusType.SYSTEM)
    agent = Agent(bus)
    bus.register_object(AGENT_PATH, Gio.DBusNodeInfo.new_for_xml(INTERFACE).interfaces[0], agent.on_call, None, None)
    # Also registers again if the Bluetooth service restarts.
    Gio.bus_watch_name_on_connection(bus, "org.bluez", Gio.BusNameWatcherFlags.NONE, agent.register, agent.unregister)

    def on_input(*_):
        line = sys.stdin.readline()
        if not line:
            # The shell is gone.
            loop.quit()
            return False
        agent.answer(json.loads(line))
        return True
    GLib.io_add_watch(sys.stdin, GLib.PRIORITY_DEFAULT, GLib.IO_IN | GLib.IO_HUP, on_input)
    loop.run()


main()
