#!/usr/bin/python3
"""Lets programs ask not to lock the session, as browsers do while they show a video.

It is the service org.freedesktop.ScreenSaver, that desktops provide. AutoLock.qml runs this and gets, in each line, how many
requests there are. What asks in the way of Wayland instead goes straight to Umbriel.
"""
import sys

from gi.repository import Gio, GLib

NAME = "org.freedesktop.ScreenSaver"
INTERFACE = f"""<node><interface name="{NAME}">
<method name="Inhibit"><arg type="s" direction="in"/><arg type="s" direction="in"/><arg type="u" direction="out"/></method>
<method name="UnInhibit"><arg type="u" direction="in"/></method>
</interface></node>"""

# Who made each request, by its number.
requests = {}
watches = {}
last = 0


def tell():
    print(len(requests), flush=True)


def forget(sender):
    """A program that closes does not take its requests back."""
    for number in [number for number, owner in requests.items() if owner == sender]:
        del requests[number]
    Gio.bus_unwatch_name(watches.pop(sender))
    tell()


def called(bus, sender, _path, _interface, method, parameters, invocation):
    global last
    if method == "Inhibit":
        last += 1
        requests[last] = sender
        if sender not in watches:
            watches[sender] = Gio.bus_watch_name_on_connection(bus, sender, Gio.BusNameWatcherFlags.NONE, None,
                                                               lambda _bus, name: forget(name))
        invocation.return_value(GLib.Variant("(u)", (last,)))
    else:
        number = parameters.unpack()[0]
        if requests.get(number) == sender:
            del requests[number]
        invocation.return_value(None)
    tell()


def main():
    bus = Gio.bus_get_sync(Gio.BusType.SESSION)
    interface = Gio.DBusNodeInfo.new_for_xml(INTERFACE).interfaces[0]
    # Some programs use one path and some the other.
    for path in "/org/freedesktop/ScreenSaver", "/ScreenSaver":
        bus.register_object(path, interface, called)
    loop = GLib.MainLoop()
    Gio.bus_own_name_on_connection(bus, NAME, Gio.BusNameOwnerFlags.NONE, None, lambda *_: loop.quit())
    loop.run()
    sys.exit(1)


main()
