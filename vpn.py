#!/usr/bin/python3
"""The VPNs that NetworkManager keeps.

    vpn.py list             JSON: [{ uuid, name, kind, state, needsLogin, user, hasPassword }]
    vpn.py add FILE         of OpenVPN or WireGuard; prints the uuid. It does not connect on its own
    vpn.py login UUID       reads { "user", "password" } from the input and saves them. Without a password, the one there was stays
"""
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile

from gi.repository import Gio, GLib

NM = "org.freedesktop.NetworkManager"
ROOT = "/org/freedesktop/NetworkManager"
CONNECTION = f"{NM}.Settings.Connection"
STATES = {1: "connecting", 2: "connected", 3: "disconnecting"}

bus = Gio.bus_get_sync(Gio.BusType.SYSTEM)


def call(path, interface, method, arguments=None):
    return bus.call_sync(NM, path, interface, method, arguments, None, Gio.DBusCallFlags.NONE, 20000, None)


def get(path, interface, name):
    return call(path, "org.freedesktop.DBus.Properties", "Get", GLib.Variant("(ss)", (interface, name))).unpack()[0]


def connections():
    """Path and settings of each VPN."""
    for path in call(f"{ROOT}/Settings", f"{NM}.Settings", "ListConnections").unpack()[0]:
        try:
            settings = call(path, CONNECTION, "GetSettings")
        except GLib.Error:
            continue  # It was just deleted.
        if settings.unpack()[0]["connection"]["type"] in ("vpn", "wireguard"):
            yield path, settings


def active_states():
    states = {}
    for path in get(ROOT, NM, "ActiveConnections"):
        try:
            states[get(path, f"{NM}.Connection.Active", "Uuid")] = STATES.get(get(path, f"{NM}.Connection.Active", "State"), "off")
        except GLib.Error:
            pass  # It has just ended.
    return states


def list_all():
    states = active_states()
    found = []
    for _path, settings in connections():
        values = settings.unpack()[0]
        connection, vpn = values["connection"], values.get("vpn", {})
        kind = "wireguard" if connection["type"] == "wireguard" else vpn.get("service-type", "").rsplit(".", 1)[-1]
        data = vpn.get("data", {})
        found.append({
            "uuid": connection["uuid"], "name": connection["id"], "kind": kind, "state": states.get(connection["uuid"], "off"),
            "needsLogin": kind == "openvpn" and data.get("connection-type") in ("password", "password-tls"),
            "user": data.get("username", ""), "hasPassword": data.get("password-flags", "0") == "0" and "username" in data,
        })
    print(json.dumps(sorted(found, key=lambda v: v["name"].lower())))


def nmcli(*arguments):
    done = subprocess.run(["nmcli", *arguments], capture_output=True, text=True, env={**os.environ, "LC_ALL": "C.UTF-8"})
    if done.returncode:
        sys.exit(done.stderr.strip())
    return done.stdout


def add(file):
    with open(file, encoding="utf-8", errors="replace") as opened:
        text = opened.read(1 << 20)
    before = {settings.unpack()[0]["connection"]["uuid"] for _path, settings in connections()}
    if re.search(r"^\s*\[Interface\]", text, re.I | re.M):
        # The name of the file becomes that of the network interface, which has few letters to choose from.
        name = re.sub(r"[^A-Za-z0-9_-]", "", os.path.splitext(os.path.basename(file))[0])[:15] or "wireguard"
        with tempfile.TemporaryDirectory() as folder:  # Only for this user: it has the private key.
            nmcli("connection", "import", "type", "wireguard", "file", shutil.copyfile(file, f"{folder}/{name}.conf"))
    else:
        nmcli("connection", "import", "type", "openvpn", "file", os.path.abspath(file))
    for uuid in {settings.unpack()[0]["connection"]["uuid"] for _path, settings in connections()} - before:
        # One of WireGuard starts as soon as it is added, and every time the computer does.
        nmcli("connection", "modify", uuid, "connection.autoconnect", "no", "connection.id", os.path.splitext(os.path.basename(file))[0])
        if active_states().get(uuid):
            subprocess.run(["nmcli", "connection", "down", uuid], capture_output=True)
        print(uuid)


def login(uuid):
    given = json.load(sys.stdin)
    path, settings = next((p, s) for p, s in connections() if s.unpack()[0]["connection"]["uuid"] == uuid)
    # As they come, with their types, to give back all that is not changed.
    groups = settings.get_child_value(0)
    groups = {groups.get_child_value(i).get_child_value(0).get_string(): groups.get_child_value(i).get_child_value(1) for i in range(groups.n_children())}
    vpn = {key: groups["vpn"].lookup_value(key) for key in groups["vpn"].unpack()}
    data = {**vpn["data"].unpack(), "username": given["user"]}
    # The others, such as the one of a certificate, would be lost when saving.
    secrets = call(path, CONNECTION, "GetSecrets", GLib.Variant("(s)", ("vpn",))).unpack()[0].get("vpn", {}).get("secrets", {})
    if given.get("password"):
        secrets["password"] = given["password"]
        data["password-flags"] = "0"
    vpn["data"] = GLib.Variant("a{ss}", data)
    vpn["secrets"] = GLib.Variant("a{ss}", secrets)
    everything = {name: {key: group.lookup_value(key) for key in group.unpack()} for name, group in groups.items()}
    everything["vpn"] = vpn
    call(path, CONNECTION, "Update", GLib.Variant("(a{sa{sv}})", (everything,)))


if __name__ == "__main__":
    try:
        {"list": list_all, "add": add, "login": login}[sys.argv[1]](*sys.argv[2:])
    except GLib.Error as error:
        sys.exit(error.message)
