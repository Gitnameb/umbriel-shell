#!/usr/bin/python3
"""Encrypted name servers for the whole computer, with systemd-resolved.

    private-dns.py status        JSON: { available, server }, with the name of the chosen one; empty for those of each network
    private-dns.py set [SERVER]  asks for the password. It ends with 3 if the server cannot be found, and with 4 if it does not answer: then
                                 everything stays as it was
"""
import json
import os
import re
import socket
import subprocess
import sys

FILE = "/etc/systemd/resolved.conf.d/umbriel-edit.conf"
# By address: with the names failing, they could not be looked for.
KNOWN = {
    "one.one.one.one": ["1.1.1.1", "1.0.0.1", "2606:4700:4700::1111", "2606:4700:4700::1001"],
    "dns.quad9.net": ["9.9.9.9", "149.112.112.112", "2620:fe::fe", "2620:fe::9"],
    "dns.adguard-dns.com": ["94.140.14.14", "94.140.15.15", "2a10:50c0::ad1:ff", "2a10:50c0::ad2:ff"],
}
NAME = re.compile(r"(?=.{4,253}$)([a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?\.)+[a-z][a-z0-9-]*[a-z0-9]")
# What runs as root. It trusts nothing of what it is given.
APPLY = r'''
import ipaddress, os, re, subprocess, sys
file, name, addresses = sys.argv[1], sys.argv[2], [str(ipaddress.ip_address(a)) for a in sys.argv[3:]]
if name and (not re.fullmatch(r"[a-z0-9.-]{4,253}", name) or not addresses):
    sys.exit(2)
try:
    with open(file) as opened:
        before = opened.read()
except FileNotFoundError:
    before = None
def put(text):
    if text is None:
        if os.path.exists(file):
            os.remove(file)
    else:
        os.makedirs(os.path.dirname(file), mode=0o755, exist_ok=True)
        with open(file, "w") as opened:
            opened.write(text)
        os.chmod(file, 0o644)
    # After a few changes in a row it would be refused, and left stopped.
    subprocess.run(["/usr/bin/systemctl", "reset-failed", "systemd-resolved"])
    subprocess.run(["/usr/bin/systemctl", "restart", "systemd-resolved"], check=True)
if not name:
    put(None)
    sys.exit()
servers = " ".join(f"{a}#{name}" for a in addresses)
answers = False
try:
    put(f"# Written by the settings of Umbriel Edit.\n[Resolve]\nDNS={servers}\nDNSOverTLS=yes\nDomains=~.\n")
    for _ in range(2):
        try:
            answers = answers or subprocess.run(["/usr/bin/resolvectl", "query", "--cache=no", name], capture_output=True, timeout=8).returncode == 0
        except subprocess.TimeoutExpired:
            pass
finally:
    # Whatever happens, never without names.
    if not answers:
        put(before)
sys.exit(0 if answers else 4)
'''


def status():
    server = ""
    try:
        with open(FILE, encoding="utf-8") as opened:
            server = re.search(r"^DNS=\S+#(\S+)", opened.read(), re.M)[1]
    except (OSError, TypeError):
        pass
    # Without the link, the programs do not ask it.
    uses = os.path.realpath("/etc/resolv.conf").startswith("/run/systemd/resolve/")
    active = subprocess.run(["systemctl", "is-active", "--quiet", "systemd-resolved"]).returncode == 0
    print(json.dumps({"available": uses and active, "server": server}))


def choose(name=""):
    name = name.strip().lower().rstrip(".")
    addresses = []
    if name:
        if not NAME.fullmatch(name):
            sys.exit(3)
        try:
            addresses = KNOWN.get(name) or list(dict.fromkeys(a[4][0] for a in socket.getaddrinfo(name, 853, type=socket.SOCK_STREAM)))
        except OSError:
            sys.exit(3)
    sys.exit(subprocess.run(["pkexec", "/usr/bin/python3", "-I", "-c", APPLY, FILE, name, *addresses]).returncode)


if __name__ == "__main__":
    {"status": status, "set": choose}[sys.argv[1]](*sys.argv[2:])
