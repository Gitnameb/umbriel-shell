#!/usr/bin/python3
"""Color temperature of the screens, for NightLight.qml.

Reads one temperature in kelvin per line and fades to it. 6500 is neutral: the screens are then left alone. It speaks
wlr-gamma-control to the compositor directly, so it needs nothing else installed. On exit the colors go back to normal.
"""
import array
import math
import os
import select
import socket
import struct
import sys
import time

NEUTRAL = 6500
FADE_SECONDS = 0.4
MANAGER = "zwlr_gamma_control_manager_v1"
DISPLAY, REGISTRY, SYNC = 1, 2, 3


def white(kelvin):
    """Red, green and blue of a white of that temperature, from 0 to 1 (Tanner Helland's approximation)."""
    def raw(k):
        return 255, 99.4708 * math.log(k / 100) - 161.1196, 138.5177 * math.log(k / 100 - 10) - 305.0448
    return [min(1, max(0, value / neutral)) for value, neutral in zip(raw(kelvin), raw(NEUTRAL))]


class Screens:
    def __init__(self):
        path = os.path.join(os.environ.get("XDG_RUNTIME_DIR", ""), os.environ.get("WAYLAND_DISPLAY", "wayland-0"))
        self.socket = socket.socket(socket.AF_UNIX)
        self.socket.connect(path)
        self.data = b""
        self.last_id = SYNC
        self.manager = None
        # Id of each wl_output by its global name, and [output, size] of each gamma control by its id.
        self.outputs = {}
        self.controls = {}
        self.kelvin = NEUTRAL
        self.request(DISPLAY, 1, struct.pack("=I", REGISTRY))
        self.request(DISPLAY, 0, struct.pack("=I", SYNC))

    def request(self, target, opcode, arguments=b"", fd=None):
        message = struct.pack("=II", target, (len(arguments) + 8) << 16 | opcode) + arguments
        if fd is None:
            self.socket.sendall(message)
        else:
            socket.send_fds(self.socket, [message], [fd])

    def bind(self, name, interface):
        self.last_id += 1
        text = interface.encode() + b"\0"
        text += b"\0" * (-len(text) % 4)
        self.request(REGISTRY, 0, struct.pack("=II", name, len(interface) + 1) + text
                     + struct.pack("=II", 1, self.last_id))
        return self.last_id

    def read(self):
        """Handles what the compositor says. False when it is gone."""
        data = self.socket.recv(65536)
        if not data:
            return False
        self.data += data
        while len(self.data) >= 8:
            target, word = struct.unpack_from("=II", self.data)
            size = word >> 16
            if len(self.data) < size:
                break
            self.on_event(target, word & 0xffff, self.data[8:size])
            self.data = self.data[size:]
        return True

    def on_event(self, target, opcode, arguments):
        if target == DISPLAY and opcode == 0:
            sys.exit(f"Wayland error: {arguments[12:].rstrip(bytes(1)).decode(errors='replace')}")
        elif target == REGISTRY and opcode == 0:
            name, length = struct.unpack_from("=II", arguments)
            interface = arguments[8:8 + length - 1].decode()
            if interface == MANAGER:
                self.manager = self.bind(name, interface)
            elif interface == "wl_output":
                self.outputs[name] = self.bind(name, interface)
                self.take()
        elif target == REGISTRY and opcode == 1:
            output = self.outputs.pop(struct.unpack("=I", arguments)[0], None)
            for control in [c for c, (o, _size) in self.controls.items() if o == output]:
                self.release(control)
        elif target == SYNC:
            print("ready" if self.manager else "unavailable", flush=True)
        elif target in self.controls and opcode == 0:
            self.controls[target][1] = struct.unpack("=I", arguments)[0]
            self.paint(target)
        elif target in self.controls and opcode == 1:
            # The screen cannot do it, or another program already does.
            self.release(target)
            print("failed", flush=True)

    def take(self):
        """Gets the control of the screens that lack it, only while there is something to change."""
        if self.kelvin == NEUTRAL or not self.manager:
            return
        taken = [output for output, _size in self.controls.values()]
        for output in self.outputs.values():
            if output not in taken:
                self.last_id += 1
                self.controls[self.last_id] = [output, 0]
                self.request(self.manager, 0, struct.pack("=II", self.last_id, output))

    def release(self, control):
        del self.controls[control]
        self.request(control, 1)

    def paint(self, control):
        size = self.controls[control][1]
        if size < 2:
            return
        ramps = array.array("H")
        for level in white(self.kelvin):
            ramps.extend(round(65535 * level * i / (size - 1)) for i in range(size))
        fd = os.memfd_create("gamma")
        os.write(fd, ramps.tobytes())
        os.lseek(fd, 0, os.SEEK_SET)
        self.request(control, 0, fd=fd)
        os.close(fd)

    def set(self, kelvin):
        self.kelvin = kelvin
        if kelvin == NEUTRAL:
            for control in list(self.controls):
                self.release(control)
            return
        self.take()
        for control in self.controls:
            self.paint(control)


def main():
    screens = Screens()
    start = target = NEUTRAL
    began = 0
    pending = b""
    while True:
        fading = screens.kelvin != target
        ready = select.select([screens.socket, sys.stdin], [], [], 1 / 60 if fading else None)[0]
        if screens.socket in ready and not screens.read():
            return
        if sys.stdin in ready:
            data = os.read(sys.stdin.fileno(), 4096)
            if not data:
                # The shell is gone.
                return
            *lines, pending = (pending + data).split(b"\n")
            if lines:
                start, target, began = screens.kelvin, min(NEUTRAL, max(1500, int(lines[-1]))), time.monotonic()
        if screens.kelvin != target:
            progress = min(1, (time.monotonic() - began) / FADE_SECONDS)
            screens.set(target if progress == 1 else round(start + (target - start) * progress))


main()
