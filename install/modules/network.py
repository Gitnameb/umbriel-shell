#!/usr/bin/env python3
"""Hands the network that the installer of Debian left in /etc/network/interfaces over to NetworkManager.

NetworkManager leaves alone what is there, and the shell could not show or change it. Only what gets its address by itself (DHCP)
is moved; with anything else the file stays as it is. It applies on the next start, not to cut the connection now.
"""
import os
import re
import shutil
import sys
import uuid

FILE = "/etc/network/interfaces"
CONNECTIONS = "/etc/NetworkManager/system-connections"
KNOWN = {"wpa-ssid", "wpa-psk"}


def say(english, spanish):
    print(spanish if os.environ.get("LANG", "").startswith("es") else english)


def parse(text):
    """The interfaces with their methods and options, or None if there is something that is not understood."""
    interfaces = {}
    options = None
    for line in text.replace("\\\n", " ").splitlines():
        words = line.split()
        if not words or words[0].startswith("#"):
            continue
        if words[0] in ("auto", "allow-hotplug", "allow-auto"):
            options = None
        elif words[0] in ("source", "source-directory"):
            folder = os.path.dirname(words[1]) if words[0] == "source" else words[1]
            if os.path.isdir(folder) and os.listdir(folder):
                return None
            options = None
        elif words[0] == "iface" and len(words) == 4:
            methods, options = interfaces.setdefault(words[1], ([], {}))
            methods.append((words[2], words[3]))
        elif words[0] in KNOWN and options is not None:
            options[words[0]] = line.split(None, 1)[1].strip()
        else:
            return None
    interfaces.pop("lo", None)
    return interfaces


def is_simple(methods):
    return all(method in (("inet", "dhcp"), ("inet6", "auto"), ("inet6", "dhcp")) for method in methods)


def save_wifi(options):
    name = options["wpa-ssid"].strip('"')
    # As a list of bytes, any name is valid.
    ssid = "".join(f"{byte};" for byte in name.encode())
    lines = ["[connection]", f"id={re.sub(r'[^\w .-]', '_', name)}", f"uuid={uuid.uuid4()}", "type=wifi", "", "[wifi]", f"ssid={ssid}", ""]
    if "wpa-psk" in options:
        key = options["wpa-psk"].strip('"').replace("\\", "\\\\").replace(" ", "\\s")
        lines += ["[wifi-security]", "key-mgmt=wpa-psk", f"psk={key}", ""]
    lines += ["[ipv4]", "method=auto", "", "[ipv6]", "method=auto", ""]
    path = f"{CONNECTIONS}/from-debian-installer-{uuid.uuid4().hex[:8]}.nmconnection"
    # Only root can read it from the first moment.
    with open(os.open(path, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600), "w") as file:
        file.write("\n".join(lines))


def main():
    try:
        with open(FILE) as file:
            interfaces = parse(file.read())
    except FileNotFoundError:
        interfaces = {}
    if interfaces == {}:
        say("NetworkManager already handles it.", "NetworkManager ya la maneja.")
        return
    if interfaces is None or not all(is_simple(methods) for methods, _ in interfaces.values()):
        say(f"It is configured by hand in {FILE}: it stays as it is, and the shell will not be able to change it.",
            f"Está configurada a mano en {FILE}: se queda como está, y la shell no podrá cambiarla.")
        return
    for _, options in interfaces.values():
        if "wpa-ssid" in options:
            save_wifi(options)
    copy = f"{sys.argv[1]}/interfaces.before"
    shutil.copy2(FILE, copy)
    # It may hold the password of the Wi-Fi.
    os.chmod(copy, 0o600)
    with open(FILE + ".new", "w") as file:
        file.write("# The network is handled by NetworkManager.\nauto lo\niface lo inet loopback\n")
    os.replace(FILE + ".new", FILE)
    say("NetworkManager will handle it from the next start.", "NetworkManager la manejará desde el próximo arranque.")


main()
