#!/usr/bin/python3
"""Prints a 5 GHz channel where this card can share now, and its width; nothing if there is none.

Intel cards only share where they are sure that it is allowed, and they work out the country from the networks around. They
forget it while they share in 2.4 GHz, and take some seconds to know it again. hotspot.sh runs this:
    hotspot-channel.py INTERFACE SECONDS_TO_WAIT
"""
import struct
import sys
import time

sys.dont_write_bytecode = True
from nl80211 import DUMP, attribute, attributes, request  # noqa: E402

GET_WIPHY, WIPHY, WIPHY_BANDS, SPLIT_DUMP = 1, 1, 22, 174
BAND_CHANNELS = 1
FREQUENCY, DISABLED, NO_START, RADAR = 1, 2, 3, 5
# Those that join in a wide one.
GROUPS = ([36, 40, 44, 48], [149, 153, 157, 161])


def allowed(index):
    channels = set()
    for part in request(GET_WIPHY, DUMP, attribute(SPLIT_DUMP, b"")):
        if WIPHY_BANDS not in part or struct.unpack("I", part[WIPHY][:4])[0] != index:
            continue
        for band in attributes(part[WIPHY_BANDS]).values():
            for data in attributes(attributes(band).get(BAND_CHANNELS, b"")).values():
                channel = attributes(data)
                frequency = struct.unpack("I", channel[FREQUENCY][:4])[0]
                if 5000 < frequency < 5900 and not channel.keys() & {DISABLED, NO_START, RADAR}:
                    channels.add((frequency - 5000) // 5)
    return channels


def main(interface, seconds):
    with open(f"/sys/class/net/{interface}/phy80211/index", encoding="ascii") as file:
        index = int(file.read())
    end = time.monotonic() + float(seconds)
    while True:
        channels = allowed(index)
        for group in GROUPS:
            if channels.issuperset(group):
                print(group[0], "80mhz")
                return
        if channels and time.monotonic() >= end:
            print(min(channels), "20mhz")
            return
        if time.monotonic() >= end:
            return
        time.sleep(0.5)


if __name__ == "__main__":
    main(*sys.argv[1:])
