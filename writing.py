#!/usr/bin/python3
"""Corrects what is written, with any keyboard, and suggests words, for Writing.qml.

The programs themselves tell the text around the cursor, through the input method protocol: no key is read, and nothing is known of
the ones that do not take part in it. Passwords and terminals are left alone. What is written is neither kept nor sent anywhere.

Reads one JSON object per line:
  {"languages": ["es", "en_US"], "corrects": true, "suggests": false, "paused": false}   any of them; languages, the main one first
  {"choose": "word"}                                                                     writes a suggestion
  {"punctuation": true}                                                                  the next erasing does not undo a correction
Writes:
  {"words": ["hola", "holas"], "main": 0}     the suggestions; main is the one that the space would write, or -1
  {"status": "downloading"}                   or "ready", "offline" and "taken", when there is another input method
"""
import json
import os
import re
import select
import struct
import subprocess
import sys
import threading

import dictionary
from compositor import Connection

MANAGER = "zwp_input_method_manager_v2"
# Of the text-input protocol: normal and only letters; and hidden or sensitive.
PURPOSES, SECRET = (0, 1), 64 | 128
OPENING, CLOSING = "¿¡([{\"'«“‘*_", ",;:!?.…)]}\"'»”’*_"


def tell(**message):
    print(json.dumps(message, ensure_ascii=False), flush=True)


class Field:
    """The text field in use."""
    def __init__(self):
        self.before = self.after = ""
        self.has_text = False
        self.has_selection = False
        self.purpose = self.hint = 0

    @property
    def is_open(self):
        return self.has_text and not self.has_selection and self.purpose in PURPOSES and not self.hint & SECRET


class Writing(Connection):
    def __init__(self):
        self.id = None
        super().__init__()
        if MANAGER not in self.globals:
            sys.exit("the compositor has no input methods")
        seat = self.bind("wl_seat")
        manager = self.bind(MANAGER)
        self.id = self.new_id()
        self.request(manager, 0, struct.pack("=II", seat, self.id))
        self.dictionary = dictionary.Dictionary()
        self.options = {"corrects": False, "suggests": False, "paused": False}
        self.wanted = []
        # How many times each side has finished telling something.
        self.serial = self.commits = 0
        # Times in a row that the text was told without a change, and whether the last one is still to be answered.
        self.repeated = 0
        self.owes = False
        self.is_active = False
        self.field = Field()
        self.pending = Field()
        # The end of the word at the cursor was typed just now, instead of being there before.
        self.is_typing = False
        # What was written instead of what, while erasing can undo it.
        self.last = None
        # How the text was before a change, and halfway: some programs tell these after it, and others not even the result.
        self.passing = ()
        self.told = None

    # ---- the protocol

    def on_event(self, target, opcode, body):
        if target != self.id:
            return
        if opcode == 0:
            self.pending = Field()
            self.field = Field()
            self.is_active = True
            self.forget()
        elif opcode == 1:
            self.is_active = False
        elif opcode == 2:
            size = struct.unpack_from("=I", body)[0]
            text = body[4:4 + size - 1]
            cursor, anchor = struct.unpack_from("=II", body, 4 + size + -size % 4)
            self.pending.before = text[:cursor].decode(errors="ignore")
            self.pending.after = text[cursor:].decode(errors="ignore")
            self.pending.has_selection = cursor != anchor
            self.pending.has_text = True
        elif opcode == 4:
            self.pending.hint, self.pending.purpose = struct.unpack_from("=II", body)
        elif opcode == 5:
            self.serial += 1
            told = (self.field.before, self.field.after)
            commits = self.commits
            self.on_change()
            self.repeated = self.repeated + 1 if told == (self.field.before, self.field.after) else 0
            # Chromium tells nothing else until each thing that it told is answered. The wait is for those that answer to an answer.
            if self.commits == commits and self.is_active:
                if self.repeated < 6:
                    self.commit()
                else:
                    self.owes = True
        elif opcode == 6:
            tell(status="taken")
            sys.exit()

    def commit(self):
        self.commits += 1
        self.owes = False
        self.request(self.id, 3, struct.pack("=I", self.serial))

    def replace(self, old, new):
        """Changes the end of what is before the cursor."""
        if old:
            self.request(self.id, 2, struct.pack("=II", len(old.encode()), 0))
        self.request(self.id, 0, self.string(new.encode()))
        self.commit()
        start = self.field.before[:len(self.field.before) - len(old)]
        self.passing = (self.field.before[-40:], start[-40:])
        self.field.before = start + new
        self.is_typing = False

    # ---- what it does

    def forget(self):
        self.is_typing = False
        self.last = None
        self.passing = ()

    def on_change(self):
        """The program told how its text is now."""
        old, new = self.field, self.pending
        self.field = new
        if not new.is_open:
            new.before = new.after = ""
        self.pending = Field()
        for name in ("before", "after", "has_text", "has_selection", "purpose", "hint"):
            setattr(self.pending, name, getattr(new, name))
        if not self.is_active or not new.is_open or self.options["paused"] or not self.dictionary.bases:
            self.forget()
            self.suggest()
            return
        if new.before[-40:] == old.before[-40:]:
            self.passing = ()
            return
        if new.before[-40:] in self.passing:
            self.field.before = old.before
            return
        self.passing = ()
        # Only the end is compared: of a long text, some programs tell a part that moves. Several letters at once are of a program that is slow.
        typed = next((new.before[-n:] for n in range(1, 5) if n <= len(new.before) and new.before[:-n][-40:] == old.before[-40:]), "")
        erased = old.before[-1:] if old.before[:-1][-40:] == new.before[-40:] else ""
        last, self.last = self.last, None
        if erased and last and old.before.endswith(last[1] + " "):
            # Right after a correction, erasing brings back what was written, and it is not corrected again.
            self.dictionary.learn(last[0].rstrip(CLOSING))
            self.replace(last[1], last[0])
        elif typed == " " and self.is_typing and self.options["corrects"] and self.correct(old.before):
            pass
        else:
            self.is_typing = typed[-1:].isalpha() or len(typed) == 1 and typed in CLOSING and self.is_typing
        self.suggest()

    @staticmethod
    def last_word(text):
        """The word at the end of a text, what is before it and the punctuation after it. Not in an address, a name with numbers or a path."""
        token = re.search(r"\S*$", text)[0]
        start = token.lstrip(OPENING)
        word = start.rstrip(CLOSING)
        return (word, text[:len(text) - len(start)], start[len(word):]) if word.isalpha() else ("", text, "")

    def correct(self, text):
        word, before, end = self.last_word(text)
        right = self.dictionary.correct(word, before) if word else None
        if right and right != word and not self.field.after[:1].isalnum():
            self.replace(f"{word}{end} ", f"{right}{end} ")
            self.last = (word + end, right + end)
            return True
        return False

    def suggest(self):
        words, main = [], -1
        if self.options["suggests"] and not self.options["paused"] and self.is_active and self.field.is_open and self.dictionary.bases \
                and not self.field.after[:1].isalnum():
            word, before, end = self.last_word(self.field.before)
            if word and not end:
                right = self.dictionary.correct(word, before)
                if right and right != word:
                    words, main = [word, right], 1
                words += [other for other in self.dictionary.complete(word, before) if other not in words][:3 - len(words)]
        if self.told != (words, main):
            self.told = (words, main)
            tell(words=words, main=main)

    def handle(self, order):
        if "choose" in order:
            word, _, end = self.last_word(self.field.before)
            if word and not end and self.is_active and self.field.is_open:
                if order["choose"] == word:
                    self.dictionary.learn(word)
                self.last = None
                self.replace(word, order["choose"] + " ")
                self.suggest()
            return
        if "punctuation" in order:
            self.last = None
            return
        self.options.update({name: order[name] for name in self.options if name in order})
        if "languages" in order:
            self.wanted = order["languages"]
            self.prepare()
        self.suggest()

    def prepare(self):
        missing = [name for name in self.wanted if not (dictionary.FOLDER / f"{name}.db").exists()]
        self.dictionary.use([name for name in self.wanted if name not in missing])
        if missing:
            tell(status="downloading")
            threading.Thread(target=self.download, args=(missing,), daemon=True).start()
        else:
            tell(status="ready")

    def download(self, languages):
        try:
            for name in languages:
                # Apart, for its memory to be given back.
                subprocess.run([sys.executable, "-c", "import sys, dictionary; dictionary.download(sys.argv[1])", name],
                               cwd=os.path.dirname(os.path.abspath(__file__)), check=True)
            os.write(self.wake, b"d")
        except (OSError, subprocess.SubprocessError) as error:
            print(error, file=sys.stderr, flush=True)
            tell(status="offline")


def main():
    writing = Writing()
    downloaded, writing.wake = os.pipe()
    pending = b""
    while True:
        ready, _, _ = select.select([sys.stdin.buffer, writing.socket, downloaded], [], [], 0.3 if writing.owes else None)
        if not ready and writing.owes:
            writing.commit()
        if writing.socket in ready and not writing.read():
            return
        if downloaded in ready:
            os.read(downloaded, 100)
            writing.prepare()
        if sys.stdin.buffer in ready:
            data = os.read(sys.stdin.fileno(), 65536)
            if not data:
                return
            *lines, pending = (pending + data).split(b"\n")
            for line in lines:
                try:
                    writing.handle(json.loads(line))
                except (ValueError, KeyError) as error:
                    print(error, file=sys.stderr, flush=True)


if __name__ == "__main__":
    main()
