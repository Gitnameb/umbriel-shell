#!/usr/bin/python3
"""Tells the shell which devices are connected to the hotspot.

The Wi-Fi driver knows them, and tells when one comes or goes; the address of each comes from the kernel, and its name, if it
gave one, from the server that NetworkManager runs for the hotspot. Hotspot.qml runs this with the name of the interface and
gets a JSON list per line:
    [{"mac": "aa:bb:cc:dd:ee:ff", "ip": "10.42.0.12", "name": "Phone"}]
"""
import fcntl
import json
import select
import socket
import struct
import sys
import time

sys.dont_write_bytecode = True
from nl80211 import DUMP, attribute, listen, request  # noqa: E402

GET_STATION, IFINDEX, MAC = 17, 3, 6
GET_ADDRESS = 0x8915


def addresses(interface):
    """IP of each MAC."""
    found = {}
    with open("/proc/net/arp", encoding="ascii") as file:
        for line in file.readlines()[1:]:
            ip, _, flags, mac, _, device = line.split()
            if device == interface and int(flags, 16) & 2:
                found[mac] = ip
    return found


def own_address(interface):
    with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as link:
        return socket.inet_ntoa(fcntl.ioctl(link, GET_ADDRESS, struct.pack("256s", interface.encode()[:15]))[20:24])


def read_name(data, position):
    labels = []
    # A name can go on somewhere else; the limit is for a broken answer that goes around.
    for _ in range(64):
        size = data[position]
        if size == 0:
            break
        if size >= 0xC0:
            position = struct.unpack_from(">H", data, position)[0] & 0x3FFF
            continue
        labels.append(data[position + 1:position + 1 + size].decode("utf8", "replace"))
        position += 1 + size
    return labels


def name_of(ip, server, port=53):
    """The name that a device gave when it asked for its address; empty without one."""
    question = b"".join(bytes([len(part)]) + part.encode() for part in [*reversed(ip.split(".")), "in-addr", "arpa"]) + b"\0"
    try:
        with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as link:
            link.settimeout(1)
            link.connect((server, port))
            link.send(struct.pack(">6H", 1, 0x100, 1, 0, 0, 0) + question + struct.pack(">2H", 12, 1))
            answer = link.recv(1024)
        if struct.unpack_from(">H", answer, 6)[0] == 0:
            return ""
        # After the question: name (2 bytes, as it points to it), type, class, time and size.
        return read_name(answer, 12 + len(question) + 4 + 12)[0]
    except (OSError, IndexError, struct.error):
        return ""


def main(interface):
    events = listen("mlme")
    index = attribute(IFINDEX, struct.pack("I", socket.if_nametoindex(interface)))

    last = None
    names = {}
    # When each one was first seen: its address and name take a moment, and may never come.
    since = {}
    while True:
        macs = sorted(station[MAC].hex(":") for station in request(GET_STATION, DUMP, index) if MAC in station)
        ips = addresses(interface)
        since = {mac: since.get(mac, time.monotonic()) for mac in macs}
        names = {mac: names.get(mac, "") for mac in macs}
        for mac in macs:
            if mac in ips and not names[mac] and time.monotonic() - since[mac] < 30:
                names[mac] = name_of(ips[mac], own_address(interface))
        clients = [{"mac": mac, "ip": ips.get(mac, ""), "name": names[mac]} for mac in macs]
        if clients != last:
            last = clients
            print(json.dumps(clients), flush=True)
        is_settling = any(not (c["ip"] and c["name"]) and time.monotonic() - since[c["mac"]] < 30 for c in clients)
        if select.select([events], [], [], 2 if is_settling else 60)[0]:
            events.recv(65536)
            time.sleep(0.3)


if __name__ == "__main__":
    main(sys.argv[1])
