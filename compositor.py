"""A connection to the compositor in the Wayland protocol, with only what screen-keyboard.py and writing.py need."""
import os
import socket
import struct
import sys

DISPLAY, REGISTRY, SYNC = 1, 2, 3


class Connection:
    def __init__(self):
        path = os.path.join(os.environ.get("XDG_RUNTIME_DIR", ""), os.environ.get("WAYLAND_DISPLAY", "wayland-0"))
        self.socket = socket.socket(socket.AF_UNIX)
        self.socket.connect(path)
        self.data = b""
        self.last_id = SYNC
        self.globals = {}
        self.ready = False
        self.request(DISPLAY, 1, struct.pack("=I", REGISTRY))
        self.request(DISPLAY, 0, struct.pack("=I", SYNC))
        while not self.ready:
            if not self.read():
                sys.exit("the compositor closed the connection")

    def new_id(self):
        self.last_id += 1
        return self.last_id

    def request(self, target, opcode, arguments=b"", fd=None):
        message = struct.pack("=II", target, (len(arguments) + 8) << 16 | opcode) + arguments
        if fd is None:
            self.socket.sendall(message)
        else:
            socket.send_fds(self.socket, [message], [fd])

    @staticmethod
    def string(data):
        """Bytes as an argument of a request."""
        data += b"\0"
        return struct.pack("=I", len(data)) + data + b"\0" * (-len(data) % 4)

    def bind(self, interface):
        new = self.new_id()
        self.request(REGISTRY, 0, struct.pack("=I", self.globals[interface]) + self.string(interface.encode()) + struct.pack("=II", 1, new))
        return new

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
            message, self.data = self.data[8:size], self.data[size:]
            if target == DISPLAY and word & 0xffff == 0:
                size = struct.unpack_from("=I", message, 8)[0]
                sys.exit(message[12:12 + size - 1].decode())
            elif target == REGISTRY and word & 0xffff == 0:
                name, size = struct.unpack_from("=II", message)
                self.globals[message[8:8 + size - 1].decode()] = name
            elif target == SYNC:
                self.ready = True
            else:
                self.on_event(target, word & 0xffff, message)
        return True

    def on_event(self, target, opcode, body):
        pass
