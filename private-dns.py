#!/usr/bin/python3
"""Encrypted name servers for the whole computer, with systemd-resolved.

    private-dns.py status                 JSON: { available, server, isFree }. The server is empty for those of each network, "automatic", or the name of
                                          the chosen one. With isFree, changing it asks for no password
    private-dns.py set [--sure] [SERVER]  ends with 3 if the server cannot be found, and with 4 if it does not answer: then everything stays as it was.
                                          --sure keeps it anyway
"""
import json
import os
import re
import socket
import subprocess
import sys

FILE = "/etc/systemd/resolved.conf.d/umbriel-edit.conf"
HELPER = "/usr/local/lib/umbriel-edit/private-dns"
POLICY = "/etc/polkit-1/actions/io.github.umbriel-edit.private-dns.policy"
# By address: with the names failing, they could not be looked for.
KNOWN = {
    "one.one.one.one": ["1.1.1.1", "1.0.0.1", "2606:4700:4700::1111", "2606:4700:4700::1001"],
    "dns.adguard-dns.com": ["94.140.14.14", "94.140.15.15", "2a10:50c0::ad1:ff", "2a10:50c0::ad2:ff"],
    "dns.quad9.net": ["9.9.9.9", "149.112.112.112", "2620:fe::fe", "2620:fe::9"],
}
NAME = re.compile(r"(?=.{4,253}$)([a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?\.)+[a-z][a-z0-9-]*[a-z0-9]")


def status():
    server = ""
    try:
        with open(FILE, encoding="utf-8") as opened:
            text = opened.read()
        found = re.search(r"^DNS=\S+#(\S+)", text, re.M)
        server = found[1] if found else "automatic"
    except OSError:
        pass
    # Without the link, the programs do not ask it.
    uses = os.path.realpath("/etc/resolv.conf").startswith("/run/systemd/resolve/")
    active = subprocess.run(["systemctl", "is-active", "--quiet", "systemd-resolved"]).returncode == 0
    print(json.dumps({"available": uses and active, "server": server, "isFree": os.path.exists(HELPER) and os.path.exists(POLICY)}))


def choose(*arguments):
    sure = [a for a in arguments if a == "--sure"]
    name = "".join(a for a in arguments if a != "--sure").strip().lower().rstrip(".")
    addresses = []
    if name not in ("", "automatic"):
        if not NAME.fullmatch(name):
            sys.exit(3)
        try:
            addresses = KNOWN.get(name) or list(dict.fromkeys(a[4][0] for a in socket.getaddrinfo(name, 853, type=socket.SOCK_STREAM)))[:16]
        except OSError:
            sys.exit(3)
    if os.path.exists(HELPER):
        program = [HELPER]
    else:
        # As text: root must not run a file that others can change.
        with open(f"{os.path.dirname(os.path.realpath(__file__))}/private-dns-root.py", encoding="utf-8") as opened:
            program = ["/usr/bin/python3", "-I", "-c", opened.read()]
    sys.exit(subprocess.run(["pkexec", *program, *sure, name, *addresses]).returncode)


if __name__ == "__main__":
    {"status": status, "set": choose}[sys.argv[1]](*sys.argv[2:])
