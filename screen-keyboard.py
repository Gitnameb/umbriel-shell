#!/usr/bin/python3
"""Presses keys for the on-screen keyboard, for ScreenKeyboard.qml.

Reads one JSON object per line:
  {"layout": "es", "variant": ""}               the layout to use; answers with one line, the keys to draw (see describe)
  {"text": "a", "modifiers": ["ctrl"]}          types a character
  {"key": "Tab", "modifiers": ["shift"]}        presses a key that types nothing
  {"paste": "terminal"}                         pastes; the value is "terminal" in one of them, and empty elsewhere

It speaks virtual-keyboard to the compositor directly and takes the layouts from libxkbcommon, so it needs nothing else
installed. Characters use their real key, as shortcuts and games expect; those that the layout lacks, such as accents or
symbols, go in keys that keyboards do not have.
"""
import ctypes
import json
import os
import re
import select
import socket
import struct
import sys
import time
import unicodedata

MANAGER = "zwp_virtual_keyboard_manager_v1"
DISPLAY, REGISTRY, SYNC = 1, 2, 3

# Key codes as the kernel numbers them.
KEYS = {"Escape": 1, "BackSpace": 14, "Tab": 15, "Return": 28, "space": 57, "Home": 102, "Up": 103, "Page_Up": 104, "Left": 105,
        "Right": 106, "End": 107, "Down": 108, "Page_Down": 109, "Insert": 110, "Delete": 111, "F11": 87, "F12": 88,
        "super": 125, "shift": 42, "ctrl": 29, "alt": 56}
KEYS.update({f"F{number}": 58 + number for number in range(1, 11)})
DIGITS = [*range(2, 14)]
ROWS = [[*range(16, 28)], [*range(30, 41), 43], [86, *range(44, 54)]]
# With what each one is written: AltGr is the key of the third level.
LEVELS = [[], [42], [100], [42, 100]]
# Free for characters: from 139 to 247, except those that some layouts use for modifiers.
SPARE = [code for code in range(139, 248) if not 195 <= code <= 199]

VARIANTS = {
    "a": "áàâäãåæā", "c": "çćč", "d": "ðď", "e": "éèêëēęě", "g": "ğ", "i": "íìîïī", "l": "ł", "n": "ñńň", "o": "óòôöõøœō", "r": "ř",
    "s": "ßśš", "t": "þť", "u": "úùûüūů", "y": "ýÿ", "z": "žźż", ".": "?!¿¡:;…", ",": ";'\"", "-": "–—·", "€": "$£¥¢", "$": "€£¥¢",
    "£": "€$¥¢", "&": "§¶", "+": "±", "/": "÷\\", "*": "×•★", "\"": "«»“”„", "'": "‘’`´", "%": "‰°ºª", "=": "≠≈≤≥", "?": "¿", "!": "¡",
    "~": "^¨`´", "#": "№", "1": "¹½¼", "2": "²", "3": "³¾", "0": "∅",
}
CURRENCY = {"us": "$", "gb": "£"}


def is_mark(character):
    """Whether it is written over or next to another one, as the vowels of Hindi or Thai."""
    return unicodedata.category(character) in ("Mn", "Mc")


def is_letter(character):
    return len(character) == 1 and (character.isalpha() or is_mark(character))


class RuleNames(ctypes.Structure):
    _fields_ = [(name, ctypes.c_char_p) for name in ("rules", "model", "layout", "variant", "options")]


class Xkb:
    """The few functions of libxkbcommon that are needed."""
    def __init__(self):
        self.library = ctypes.CDLL("libxkbcommon.so.0")
        for name in ("context_new", "keymap_new_from_names", "keymap_new_from_string", "keymap_get_as_string", "state_new"):
            getattr(self.library, f"xkb_{name}").restype = ctypes.c_void_p
        self.context = ctypes.c_void_p(self.library.xkb_context_new(0))

    def call(self, name, *arguments):
        return getattr(self.library, f"xkb_{name}")(*arguments)

    def from_names(self, layout, variant):
        names = RuleNames(None, None, layout.encode(), variant.encode(), None)
        return ctypes.c_void_p(self.call("keymap_new_from_names", self.context, ctypes.byref(names), 0))

    def from_text(self, text):
        return ctypes.c_void_p(self.call("keymap_new_from_string", self.context, text.encode(), 1, 0))

    def text(self, keymap):
        return ctypes.string_at(self.call("keymap_get_as_string", keymap, 1)).decode()

    def pressing(self, keymap, codes):
        """The state of the keyboard with these keys down."""
        state = ctypes.c_void_p(self.call("state_new", keymap))
        for code in codes:
            self.call("state_update_key", state, code + 8, 1)
        return state

    def character(self, state, code):
        size = self.call("state_key_get_utf8", state, code + 8, None, 0)
        buffer = ctypes.create_string_buffer(size + 1)
        self.call("state_key_get_utf8", state, code + 8, buffer, size + 1)
        return buffer.value.decode()

    def modifiers(self, keymap, codes):
        state = self.pressing(keymap, codes)
        mask = self.call("state_serialize_mods", state, 1)
        self.call("state_unref", state)
        return mask


class Layout:
    def __init__(self, xkb, layout, variant):
        self.xkb = xkb
        self.name = layout
        base = xkb.from_names(layout, variant)
        if not base:
            raise ValueError(f"unknown layout: {layout} {variant}")
        # Where each character is: its key and the ones to hold with it.
        self.places = {}
        self.characters = {}
        codes = [*DIGITS, *ROWS[0], *ROWS[1], 41, *ROWS[2], 57]
        for held in LEVELS:
            state = xkb.pressing(base, held)
            for code in codes:
                character = xkb.character(state, code)
                if character.isprintable() and character:
                    self.characters.setdefault(code, []).append(character)
                    self.places.setdefault(character, (code, held))
            xkb.call("state_unref", state)
        self.describe()
        self.text = self.add_missing(xkb.text(base))
        self.keymap = xkb.from_text(self.text)
        if not self.keymap:
            raise ValueError(f"the keys could not be added to {layout}")

    def describe(self):
        """The keys to draw: rows of letters and of symbols, each one as [character, with shift, others on holding it]."""
        def row_of(codes):
            row = []
            for code in codes:
                found = self.characters.get(code, [""])
                # The Spanish layout has a key for ç, that is found under the c.
                if is_letter(found[0]) and found[0] not in "ªºç" or found[0] == "ç" and code == 39:
                    shifted = found[1] if len(found) > 1 and is_letter(found[1]) else self.upper(found[0])
                    row.append([found[0], shifted, [c for c in found[2:] if is_letter(c) and c not in "ªº"]])
            return row
        letters = [row_of(codes) for codes in ROWS]
        # Some have letters among the digits too. Those of Latin ones, as in French, are found under others.
        is_latin = any(key[0] in "aeiou" for row in letters for key in row)
        self.top = [] if is_latin else row_of(DIGITS)
        if not is_latin:
            letters[1] += row_of([41])
        # A few are not worth taking the place of the digits.
        if len(self.top) < 6:
            letters[0] += self.top
            self.top = []
        rows = [*letters, self.top]
        shown = {key[0] for row in rows for key in row}
        for row in rows:
            for key in row:
                others = [*VARIANTS.get(key[0], ""), *(c.lower() for c in key[2])]
                key[2] = [[c, self.upper(c)] for c in dict.fromkeys(others) if c not in shown and c != key[1]]
        currency = CURRENCY.get(self.name, "€")
        symbols = [f"@#{currency}_&-+()/", "*\"':;!?¿¡%", "=<>{}[]\\|~"]
        self.letters = letters
        self.symbols = [[self.symbol(c) for c in row] for row in symbols]
        self.digits = [self.symbol(c) for c in "1234567890"]
        self.punctuation = [self.symbol(c) for c in ",."]

    @staticmethod
    def upper(character):
        return character.upper() if len(character.upper()) == 1 else character

    @staticmethod
    def symbol(character):
        return [character, character, [[c, c] for c in VARIANTS.get(character, "")]]

    def add_missing(self, text):
        """Gives a key to each character that the layout does not have, in the text of the keymap."""
        every = [key for row in [*self.letters, self.top, *self.symbols, self.digits, self.punctuation] for key in row]
        pairs = [key[:2] for key in every] + [pair for key in every for pair in key[2]]
        missing = [pair for pair in pairs if any(c not in self.places for c in pair)]
        names = {int(code) - 8: name for name, code in re.findall(r"(<[^>]+>) = (\d+);", text)}
        added = []
        spare = iter(SPARE)
        for lower, upper in missing:
            if lower in self.places and upper in self.places:
                continue
            code = next((code for code in spare if code in names), None)
            if code is None:
                break
            self.places.setdefault(lower, (code, []))
            self.places.setdefault(upper, (code, [42]))
            added.append((names[code], lower, upper))
        for name, _, _ in added:
            text = re.sub(rf"\n\s*key {re.escape(name)} \{{.*?\}};", "", text, flags=re.S)
        lines = "".join(f'\tkey {name} {{ type= "TWO_LEVEL", [ U{ord(lower):04X}, U{ord(upper):04X} ] }};\n' for name, lower, upper in added)
        start = text.index("\n", text.index("xkb_symbols")) + 1
        return text[:start] + lines + text[start:]

    def answer(self):
        marks = "".join(sorted({c for c in self.places if is_mark(c)}))
        return {"letters": self.letters, "top": self.top, "marks": marks, "symbols": self.symbols, "digits": self.digits, "punctuation": self.punctuation}


class Keyboard:
    def __init__(self):
        path = os.path.join(os.environ.get("XDG_RUNTIME_DIR", ""), os.environ.get("WAYLAND_DISPLAY", "wayland-0"))
        self.socket = socket.socket(socket.AF_UNIX)
        self.socket.connect(path)
        self.data = b""
        self.last_id = SYNC
        self.globals = {}
        self.ready = False
        self.xkb = Xkb()
        self.layout = None
        self.request(DISPLAY, 1, struct.pack("=I", REGISTRY))
        self.request(DISPLAY, 0, struct.pack("=I", SYNC))
        while not self.ready:
            if not self.read():
                sys.exit("the compositor closed the connection")
        if MANAGER not in self.globals:
            sys.exit("the compositor has no virtual keyboards")
        seat = self.bind("wl_seat")
        manager = self.bind(MANAGER)
        self.last_id += 1
        self.id = self.last_id
        self.request(manager, 0, struct.pack("=II", seat, self.id))

    def request(self, target, opcode, arguments=b"", fd=None):
        message = struct.pack("=II", target, (len(arguments) + 8) << 16 | opcode) + arguments
        if fd is None:
            self.socket.sendall(message)
        else:
            socket.send_fds(self.socket, [message], [fd])

    def bind(self, interface):
        self.last_id += 1
        text = interface.encode() + b"\0"
        text += b"\0" * (-len(text) % 4)
        self.request(REGISTRY, 0, struct.pack("=II", self.globals[interface], len(interface) + 1) + text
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

    def on_event(self, target, opcode, body):
        if target == DISPLAY and opcode == 0:
            size = struct.unpack_from("=I", body, 8)[0]
            sys.exit(body[12:12 + size - 1].decode())
        elif target == REGISTRY and opcode == 0:
            name, size = struct.unpack_from("=II", body)
            self.globals[body[8:8 + size - 1].decode()] = name
        elif target == SYNC:
            self.ready = True

    def use(self, layout, variant):
        self.layout = Layout(self.xkb, layout, variant)
        data = self.layout.text.encode() + b"\0"
        file = os.memfd_create("keymap")
        os.write(file, data)
        self.request(self.id, 0, struct.pack("=II", 1, len(data)), file)
        os.close(file)

    def send(self, code, pressed):
        self.request(self.id, 1, struct.pack("=III", time.monotonic_ns() // 1000000 & 0xffffffff, code, pressed))

    def hold(self, codes):
        mask = self.xkb.modifiers(self.layout.keymap, codes) if codes else 0
        self.request(self.id, 2, struct.pack("=IIII", mask, 0, 0, 0))

    def press(self, code, held):
        # The modifiers are pressed as well: some programs look at their keys.
        for index, modifier in enumerate(held):
            self.send(modifier, 1)
            self.hold(held[:index + 1])
        self.send(code, 1)
        self.send(code, 0)
        for index, modifier in reversed([*enumerate(held)]):
            self.send(modifier, 0)
            self.hold(held[:index])

    def handle(self, order):
        if "layout" in order:
            self.use(order["layout"], order.get("variant", ""))
            print(json.dumps(self.layout.answer()), flush=True)
            return
        if not self.layout:
            return
        if "paste" in order:
            # The layouts of other alphabets do not have the v.
            if "v" in self.layout.places:
                order = {"text": "v", "modifiers": ["ctrl", "shift"] if order["paste"] else ["ctrl"]}
            else:
                order = {"key": "Insert", "modifiers": ["shift"]}
        held = [KEYS[name] for name in order.get("modifiers", [])]
        if "text" in order:
            if order["text"] not in self.layout.places:
                return
            code, needed = self.layout.places[order["text"]]
            held += [key for key in needed if key not in held]
        else:
            code = KEYS[order["key"]]
        self.press(code, held)


def main():
    keyboard = Keyboard()
    pending = b""
    while True:
        ready, _, _ = select.select([sys.stdin.buffer, keyboard.socket], [], [])
        if keyboard.socket in ready and not keyboard.read():
            return
        if sys.stdin.buffer in ready:
            data = os.read(sys.stdin.fileno(), 65536)
            if not data:
                return
            *lines, pending = (pending + data).split(b"\n")
            for line in lines:
                try:
                    keyboard.handle(json.loads(line))
                except (ValueError, KeyError) as error:
                    print(error, file=sys.stderr, flush=True)


if __name__ == "__main__":
    main()
