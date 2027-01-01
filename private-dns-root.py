#!/usr/bin/python3 -I
"""What private-dns.py does as root. It trusts nothing of what it is given.

    private-dns-root.py [--sure] [NAME [ADDRESS...]]   without a name, each network has its own; "automatic" encrypts with those that can.
                                                       --sure keeps the new one even if it does not answer yet

The installer puts a copy where only root can change it, and then the person at the computer needs no password for this, as for the rest of the network.
"""
import ipaddress
import os
import re
import subprocess
import sys

FILE = "/etc/systemd/resolved.conf.d/umbriel-edit.conf"


def put(text):
    if text is None:
        if os.path.exists(FILE):
            os.remove(FILE)
    else:
        os.makedirs(os.path.dirname(FILE), mode=0o755, exist_ok=True)
        with open(FILE, "w", encoding="ascii") as opened:
            opened.write(text)
        os.chmod(FILE, 0o644)
    # After a few changes in a row it would be refused, and left stopped.
    subprocess.run(["/usr/bin/systemctl", "reset-failed", "systemd-resolved"], check=False)
    subprocess.run(["/usr/bin/systemctl", "restart", "systemd-resolved"], check=True)


def answers(name):
    for _ in range(2):
        try:
            if subprocess.run(["/usr/bin/resolvectl", "query", "--cache=no", name], capture_output=True, timeout=8).returncode == 0:
                return True
        except subprocess.TimeoutExpired:
            pass
    return False


def main(arguments):
    is_sure = arguments[:1] == ["--sure"]
    name, *addresses = arguments[is_sure:] or [""]
    addresses = [str(ipaddress.ip_address(a)) for a in addresses]
    head = "# Written by the settings of Umbriel Edit.\n[Resolve]\n"
    if name == "":
        put(None)
        return 0
    if name == "automatic":
        put(f"{head}DNSOverTLS=opportunistic\n")
        return 0
    if not re.fullmatch(r"[a-z0-9.-]{4,253}", name) or not 0 < len(addresses) <= 16:
        return 2
    try:
        with open(FILE, encoding="ascii") as opened:
            before = opened.read()
    except FileNotFoundError:
        before = None
    stays = False
    try:
        put(f"{head}DNS={' '.join(f'{a}#{name}' for a in addresses)}\nDNSOverTLS=yes\nDomains=~.\n")
        stays = is_sure or answers(name)
    finally:
        # Whatever happens, never without names.
        if not stays:
            put(before)
    return 0 if stays else 4


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
