"""Talks to the Wi-Fi driver, as the program iw does, for the other scripts of the shell. Reading needs no permissions."""
import functools
import socket
import struct

NETLINK_GENERIC = 16
SOL_NETLINK, ADD_MEMBERSHIP = 270, 1
ERROR, DONE = 2, 3
REQUEST, DUMP = 0x1, 0x300
CONTROL, GET_FAMILY = 16, 3
FAMILY_ID, FAMILY_NAME, MULTICAST_GROUPS, GROUP_NAME, GROUP_ID = 1, 2, 7, 1, 2


def attribute(kind, value):
    return struct.pack("HH", len(value) + 4, kind) + value + bytes(-len(value) % 4)


def attributes(data):
    found = {}
    while len(data) >= 4:
        size, kind = struct.unpack_from("HH", data)
        if size < 4:
            break
        found[kind & 0x3FFF] = data[4:size]
        data = data[(size + 3) & ~3:]
    return found


def ask(family, command, flags, payload):
    """The attributes of each answer."""
    answers = []
    with socket.socket(socket.AF_NETLINK, socket.SOCK_RAW, NETLINK_GENERIC) as link:
        link.settimeout(5)
        link.bind((0, 0))
        link.send(struct.pack("IHHII", 20 + len(payload), family, REQUEST | flags, 1, 0) + struct.pack("BBH", command, 1, 0) + payload)
        while True:
            data = link.recv(65536)
            while data:
                size, kind, _, _, _ = struct.unpack_from("IHHII", data)
                if kind == DONE:
                    return answers
                if kind == ERROR:
                    raise OSError(-struct.unpack_from("i", data, 16)[0], "netlink")
                answers.append(attributes(data[20:size]))
                data = data[(size + 3) & ~3:]
            if not flags & DUMP:
                return answers


@functools.cache
def nl80211():
    """Number of the family, and those of its groups of events."""
    family = ask(CONTROL, GET_FAMILY, 0, attribute(FAMILY_NAME, b"nl80211\0"))[0]
    groups = [attributes(group) for group in attributes(family[MULTICAST_GROUPS]).values()]
    return (struct.unpack("H", family[FAMILY_ID][:2])[0],
            {g[GROUP_NAME].rstrip(b"\0").decode(): struct.unpack("I", g[GROUP_ID][:4])[0] for g in groups})


def request(command, flags, payload):
    return ask(nl80211()[0], command, flags, payload)


def listen(group):
    """A socket that can be read when there are events of that group."""
    events = socket.socket(socket.AF_NETLINK, socket.SOCK_RAW, NETLINK_GENERIC)
    events.bind((0, 0))
    events.setsockopt(SOL_NETLINK, ADD_MEMBERSHIP, nl80211()[1][group])
    return events
