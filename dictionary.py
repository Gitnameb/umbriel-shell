"""The words of each language with how common they are, for writing.py.

They are those of the keyboard of Android (Apache License 2.0). Each language is downloaded once, the first time that it is used, and
kept in a small database, so that they do not take memory.
"""
import base64
import gzip
import os
import re
import sqlite3
import unicodedata
import urllib.request
from pathlib import Path

import spanish

SOURCE = "https://android.googlesource.com/platform/packages/inputmethods/LatinIME/+/refs/heads/main/dictionaries/{}_wordlist.combined.gz?format=TEXT"
FOLDER = Path(os.environ.get("XDG_DATA_HOME") or Path.home() / ".local/share") / "umbriel-edit/words"
# How it is written on purpose in informal texts, and names that look like a mistake.
INFORMAL = set("""bro xfa lol xdd okey oki nop sip debian ubuntu linux umbriel wayland quickshell kde gnome plasma hyprland nvidia radeon
    github gitlab brave firefox kick twitch youtube tiktok discord whatsapp telegram spotify steam android google gmail obs wifi
    bluetooth hotspot shell widget widgets login plugin plugins script scripts bug bugs commit commits driver drivers kernel desktop
    dock tiles kitty""".split())
NEIGHBORS = {}
for rows in (("qwertyuiop", "asdfghjklñ", "zxcvbnm"), ("йцукенгшщзхъ", "фывапролджэ", "ячсмитьбю")):
    for y, row in enumerate(rows):
        for x, key in enumerate(row):
            NEIGHBORS[key] = {rows[j][i] for j in range(max(0, y - 1), min(3, y + 2)) for i in range(max(0, x - 1), min(len(rows[j]), x + 2))}
# Written one instead of the other because they sound the same.
SOUNDS = [set(pair) for pair in ("bv", "sc", "sz", "cz", "gj", "ck", "nñ")]
SPELLINGS = [("ll", "y"), ("y", "ll"), ("k", "qu"), ("x", "cc"), ("cs", "x"), ("w", "hu"), ("gue", "güe"), ("gui", "gi"), ("ji", "gi"), ("je", "ge")]


def fold(word):
    """Without what is often left out: capital letters and accents, except for the ñ."""
    result = []
    for character in unicodedata.normalize("NFC", word.lower()):
        base = unicodedata.normalize("NFD", character)[0]
        result.append("е" if character == "ё" else base if base.isascii() and character != "ñ" else character)
    return "".join(result)


def download(language):
    """Leaves the words of a language ready."""
    FOLDER.mkdir(parents=True, exist_ok=True)
    with urllib.request.urlopen(SOURCE.format(language), timeout=30) as answer:
        text = gzip.decompress(base64.b64decode(answer.read())).decode()
    found = {}
    for word, frequency in re.findall(r"^ word=([^,]+),f=(\d+)", text, re.M):
        if int(frequency) > 0 and all(c.isalpha() or c in "'’-" or unicodedata.category(c) in ("Mn", "Mc") for c in word):
            found[word] = max(int(frequency), found.get(word, 0))
    if len(found) < 1000:
        raise ValueError(f"there are no words for {language}")
    partial = FOLDER / f"{language}.partial"
    partial.unlink(missing_ok=True)
    base = sqlite3.connect(partial)
    base.execute("CREATE TABLE words (folded TEXT, word TEXT, frequency INTEGER, PRIMARY KEY (folded, word)) WITHOUT ROWID")
    base.executemany("INSERT INTO words VALUES (?, ?, ?)", ((fold(word), word, frequency) for word, frequency in found.items()))
    base.commit()
    base.close()
    partial.rename(FOLDER / f"{language}.db")


def edits(word, letters):
    """What it could have been with one mistake: { word: how unlikely that mistake is }."""
    result = {}

    def add(other, cost):
        result[other] = min(cost, result.get(other, 1000))
    for i in range(len(word) + 1):
        head, tail = word[:i], word[i:]
        first = 45 if i == 0 else 0
        if tail:
            is_double = i > 0 and tail[0] == word[i - 1]
            add(head + tail[1:], 12 if tail[0] == "h" else first + (20 if is_double else 45))
        if len(tail) > 1 and tail[0] != tail[1]:
            add(head + tail[1] + tail[0] + tail[2:], 22)
        for letter in letters:
            if tail and letter != tail[0]:
                pair = {letter, tail[0]}
                add(head + letter + tail[1:], 6 if pair in SOUNDS else first + (36 if letter in NEIGHBORS.get(tail[0], ()) else 70))
            is_double = i > 0 and letter == word[i - 1]
            add(head + letter + tail, 12 if letter == "h" else first + (28 if is_double else 42))
    for one, other in SPELLINGS:
        for match in re.finditer(one, word):
            add(word[:match.start()] + other + word[match.end():], 8)
    result.pop(word, None)
    return result


def distance(one, other, most):
    """How many mistakes there are between them, or more than the most."""
    before, row = None, list(range(len(other) + 1))
    for i, a in enumerate(one, 1):
        current = [i]
        for j, b in enumerate(other, 1):
            cost = min(row[j] + 1, current[j - 1] + 1, row[j - 1] + (a != b))
            if before and j > 1 and a == other[j - 2] and one[i - 2] == b:
                cost = min(cost, before[j - 2] + 1)
            current.append(cost)
        if min(current) > most:
            return most + 1
        before, row = row, current
    return row[-1]


class Dictionary:
    def __init__(self):
        self.bases = []
        self.languages = []
        self.own = set()
        self.letters = "abcdefghijklmnopqrstuvwxyzñ"
        self.cache = {}
        self.last_words, self.last_language = None, 0
        try:
            self.own = set((FOLDER / "own.txt").read_text().split())
        except OSError:
            pass

    def use(self, languages):
        """The first one is that of the corrections; with the others, what they know is not a mistake."""
        for base in self.bases:
            base.close()
        self.cache = {}
        self.last_words = None
        self.languages = languages
        self.bases = [sqlite3.connect(f"file:{FOLDER / language}.db?mode=ro", uri=True) for language in languages]
        for base in self.bases:
            base.execute("PRAGMA cache_size = -1000")
        if self.bases:
            sample = self.bases[0].execute("SELECT folded FROM words WHERE frequency > 120").fetchall()
            self.letters = "".join(sorted({c for (word,) in sample for c in word if c.isalpha()}))

    def learn(self, word):
        """It was written like that on purpose."""
        if word.lower() not in self.own:
            self.own.add(word.lower())
            self.cache = {}
            FOLDER.mkdir(parents=True, exist_ok=True)
            with open(FOLDER / "own.txt", "a") as file:
                file.write(word.lower() + "\n")

    @staticmethod
    def written(base, folded):
        """The ways of writing each of these: { folded: [(word, frequency)] }."""
        result = {}
        folded = list(folded)
        for i in range(0, len(folded), 900):
            part = folded[i:i + 900]
            for key, word, frequency in base.execute(
                    f"SELECT folded, word, frequency FROM words WHERE folded IN ({','.join('?' * len(part))})", part):
                result.setdefault(key, []).append((word, frequency))
        return result

    @staticmethod
    def has(base, word):
        return base.execute("SELECT 1 FROM words WHERE folded = ? AND word IN (?, ?)", (fold(word), word, word.lower())).fetchone() is not None

    def is_own(self, word):
        return word.lower() in self.own or word.lower() in INFORMAL

    def language_of(self, before):
        """Which one the last words are in. The first one, if they do not tell."""
        words = tuple(re.findall(r"[^\W\d_]+", before[-80:])[-6:])
        if len(self.bases) < 2 or not words:
            return 0
        if words != self.last_words:
            points = [sum(self.has(base, word) for word in words) for base in self.bases]
            self.last_words, self.last_language = words, points.index(max(points))
        return self.last_language

    def correct(self, word, before=""):
        """What was meant, or None if it is right or it is not clear. before is the text that it follows."""
        # A capital letter in the middle of a sentence is a name.
        is_name = word[:1].isupper() and re.search(r"[^\s.!?¿¡\"«(][\s\"«(¿¡]*$", before) is not None
        lower = word.lower()
        if (not self.bases or len(word) < 3 or not word.isalpha() or word[1:] != word[1:].lower() or is_name or self.is_own(word)
                or re.search(r"(.)\1\1", lower) or re.fullmatch(r"[jhaeiou]*(ja|je|ji|ha|he)+[jhaeious]*|x+d+", lower)):
            return None
        key = (word, self.language_of(before))
        if key not in self.cache:
            if len(self.cache) > 200:
                self.cache = {}
            self.cache[key] = self.find(*key)
        return self.cache[key]

    def find(self, word, language):
        base = self.bases[language]
        if self.languages[language] == "es" and word.lower() in spanish.FIXED:
            return self.like(word, spanish.FIXED[word.lower()])
        if self.has(base, word) or self.languages[language] == "es" and word.lower() in spanish.KNOWN:
            return None
        folded = fold(word)
        if language > 0 and any(self.has(other, word) for other in self.bases):
            return None
        # Those with only an accent missing, also when another language has it without one, as in "version".
        bare = {folded, *(folded[:i] + "ñ" + folded[i + 1:] for i, c in enumerate(folded) if c == "n" and "ñ" in self.letters)}
        same = [entry for entries in self.written(base, bare).values() for entry in entries if entry[1] >= 40 and not entry[0].isupper()]
        # Not when it could be two, as "envío" and "envió".
        same.sort(key=lambda entry: -entry[1])
        if same:
            return self.like(word, same[0][0]) if len(same) == 1 or same[0][1] - same[1][1] >= 8 else None
        if self.languages[language] == "es":
            right = spanish.check(word.lower(), folded, lambda other: [entry[0] for entry in sorted(
                self.written(base, [other]).get(other, []), key=lambda entry: -entry[1])])
            if right:
                return self.like(word, right) if right != word.lower() else None
        if any(self.has(other, word) for other in self.bases):
            return None
        costs = edits(folded, self.letters)
        if len(word) == 3:
            costs = {other: cost for other, cost in costs.items() if sorted(other) == sorted(folded)}
        found = [(frequency - costs[key], other) for key, others in self.written(base, costs).items() for other, frequency in others]
        least = 70 if len(word) < 5 else 45 if len(word) < 7 else 30
        if not found and len(word) >= 7:
            rows = base.execute("SELECT folded, word, frequency FROM words WHERE folded >= ? AND folded < ? AND length(folded) BETWEEN ? AND ?",
                                (folded[:2], folded[:2] + "\uffff", len(folded) - 2, len(folded) + 2))
            found = [(frequency - 80, other) for key, other, frequency in rows if frequency > 60 and distance(folded, key, 2) <= 2]
        # Between two that only differ in the accent, the one that has it as it was written.
        found = sorted(((score - (0 if other == fold(other) else 15), other) for score, other in found if not other[1:2].isupper()), reverse=True)
        if not found or found[0][0] < least:
            return None
        others = [score for score, other in found[1:] if fold(other) != fold(found[0][1])]
        if others and found[0][0] - others[0] < 10:
            return None
        return self.like(word, found[0][1])

    @staticmethod
    def like(word, other):
        return other[0].upper() + other[1:] if word[0].isupper() else other

    def complete(self, start, before="", most=3):
        """The most common words that start like this."""
        if not self.bases or len(start) < 2:
            return []
        folded = fold(start)
        base = self.bases[self.language_of(before)]
        # A long one has to be more common to be worth it.
        rows = base.execute("SELECT word FROM words WHERE folded >= ? AND folded < ? ORDER BY frequency - 13 * length(word) - 40 * (word <> lower(word) AND ?) DESC LIMIT ?",
                            (folded, folded + "\uffff", start == start.lower(), most + 9)).fetchall()
        words = []
        for (word,) in rows:
            # With an accent of its own, those that have another one are not wanted.
            if any(a != b for a, b in zip(start.lower(), word.lower()) if a != fold(a)):
                continue
            word = self.like(start, word)
            if word != start and word not in words:
                words.append(word)
        return words[:most]
