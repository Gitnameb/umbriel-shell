#!/usr/bin/python3
"""Asks for a folder, or for a file, with the dialog of the system, and prints its path; nothing if it was cancelled.

    choose-folder.py TITLE [CURRENT FOLDER]
    choose-folder.py --file TITLE
"""
import sys

from gi.repository import Gio, GLib

PORTAL = "org.freedesktop.portal"


def main():
    asks_file = sys.argv[1] == "--file"
    title, current = (sys.argv[2], "") if asks_file else (sys.argv[1], sys.argv[2] if len(sys.argv) > 2 else "")
    bus = Gio.bus_get_sync(Gio.BusType.SESSION)
    loop = GLib.MainLoop()
    token = "umbriel_edit"
    # The answer comes in a signal of this object, which has to be listened to before asking.
    request = f"/org/freedesktop/portal/desktop/request/{bus.get_unique_name()[1:].replace('.', '_')}/{token}"

    def answered(_bus, _sender, _path, _interface, _signal, parameters):
        response, results = parameters.unpack()
        if response == 0 and results.get("uris"):
            print(Gio.File.new_for_uri(results["uris"][0]).get_path(), flush=True)
        loop.quit()

    bus.signal_subscribe(f"{PORTAL}.Desktop", f"{PORTAL}.Request", "Response", request, None, Gio.DBusSignalFlags.NONE, answered)
    options = {"directory": GLib.Variant("b", not asks_file), "handle_token": GLib.Variant("s", token)}
    if current:
        options["current_folder"] = GLib.Variant("ay", current.encode() + b"\0")
    bus.call_sync(f"{PORTAL}.Desktop", "/org/freedesktop/portal/desktop", f"{PORTAL}.FileChooser", "OpenFile",
                  GLib.Variant("(ssa{sv})", ("", title, options)), None, Gio.DBusCallFlags.NONE, -1, None)
    loop.run()


main()
