#!/usr/bin/env python3
"""Prints the synchronized lyrics of a song as JSON: [[seconds, line], ...], or [] without them.

Usage: lyrics.py FILE_OR_URL

They come from the tags of MP3, M4A and FLAC files, or from an .lrc file with the same name next to the song.
"""
import json
import re
import sys
from pathlib import Path
from urllib.parse import unquote, urlsplit

STAMP = re.compile(r"\[(\d+):(\d+(?:[.:]\d+)?)\]")
WORD_STAMP = re.compile(r"<\d+:\d+(?:[.:]\d+)?>")
OFFSET = re.compile(r"^\[offset:\s*([+-]?\d+)\s*\]", re.IGNORECASE | re.MULTILINE)
ENCODINGS = ("latin-1", "utf-16", "utf-16-be", "utf-8")
# More than any lyrics: larger tags are pictures, or broken files.
LIMIT = 4 << 20


def parse(text):
    """Lines of an LRC text. One can have several times, when it repeats."""
    offset = OFFSET.search(text)
    # A positive one means that the lines show sooner.
    shift = int(offset[1]) / 1000 if offset else 0
    lines = {}
    for row in text.splitlines():
        row = row.strip().lstrip("\ufeff")
        times = []
        while stamp := STAMP.match(row):
            times.append(int(stamp[1]) * 60 + float(stamp[2].replace(":", ".")))
            row = row[stamp.end():].lstrip()
        words = " ".join(WORD_STAMP.sub("", row).split())
        for time in times:
            time = max(0, round(time - shift, 3))
            # Two at once are usually the line and its translation.
            lines[time] = " · ".join(filter(None, (lines.get(time), words)))
    result = [[time, lines[time]] for time in sorted(lines)]
    # Lyrics without times are at times written with all of them at zero.
    return result if len(result) > 1 and any(words for _, words in result) else []


def id3(file):
    """Texts in the ID3v2 tag of an MP3."""
    header = file.read(10)
    if header[:3] != b"ID3" or header[3] not in (3, 4):
        return
    version, flags = header[3], header[5]

    def number(data, is_synchsafe=True):
        value = 0
        for byte in data:
            value = value << 7 | byte & 0x7F if is_synchsafe else value << 8 | byte
        return value

    end = 10 + number(header[6:10])
    if flags & 0x40:
        size = number(file.read(4), version == 4)
        file.seek(size - 4 if version == 4 else size, 1)
    while file.tell() + 10 < end:
        frame = file.read(10)
        name, size = frame[:4], number(frame[4:8], version == 4)
        if not name.strip(b"\0") or size > end - file.tell():
            return
        if name not in (b"USLT", b"TXXX") or not 4 < size < LIMIT:
            file.seek(size, 1)
            continue
        body = file.read(size)
        if version == 4 and frame[9] & 1:
            body = body[4:]
        if flags & 0x80 or version == 4 and frame[9] & 2:
            body = body.replace(b"\xff\0", b"\xff")
        encoding = ENCODINGS[body[0]] if body[0] < 4 else "latin-1"
        text = body[4 if name == b"USLT" else 1:]
        # A description comes first, up to a null character.
        width = 2 if encoding.startswith("utf-16") else 1
        cut = next((i for i in range(0, len(text) - width + 1, width) if not any(text[i:i + width])), None)
        if cut is not None:
            yield text[cut + width:].decode(encoding, "replace").strip("\0")


def flac(file):
    """Texts in the comments of a FLAC."""
    if file.read(4) != b"fLaC":
        return
    is_last = False
    while not is_last:
        header = file.read(4)
        if len(header) < 4:
            return
        is_last, size = header[0] & 0x80, int.from_bytes(header[1:], "big")
        if header[0] & 0x7F != 4:
            file.seek(size, 1)
            continue
        block = file.read(size)

        def take(at):
            end = at + 4 + int.from_bytes(block[at:at + 4], "little")
            return block[at + 4:end], end

        _, at = take(0)
        count, at = int.from_bytes(block[at:at + 4], "little"), at + 4
        for _ in range(count):
            if at >= len(block):
                return
            comment, at = take(at)
            name, _, value = comment.partition(b"=")
            if b"LYRICS" in name.upper():
                yield value.decode("utf-8", "replace")


def mp4(file):
    """Text of the lyrics atom of an M4A: moov > udta > meta > ilst > ©lyr > data."""
    file.seek(0, 2)
    start, end = 0, file.tell()
    for wanted in (b"moov", b"udta", b"meta", b"ilst", b"\xa9lyr", b"data"):
        while start + 8 <= end:
            file.seek(start)
            header = file.read(16)
            size, body = int.from_bytes(header[:4], "big"), start + 8
            if size == 1:
                size, body = int.from_bytes(header[8:], "big"), start + 16
            elif size == 0:
                size = end - start
            if size < 8:
                return
            if header[4:8] == wanted:
                # These two have a few more bytes before what they hold.
                start, end = body + {b"meta": 4, b"data": 8}.get(wanted, 0), min(end, start + size)
                break
            start += size
        else:
            return
    if end - start < LIMIT:
        file.seek(start)
        yield file.read(end - start).decode("utf-8", "replace")


def texts(path):
    with path.open("rb") as file:
        start = file.read(12)
        file.seek(0)
        reader = id3 if start[:3] == b"ID3" else flac if start[:4] == b"fLaC" else mp4 if start[4:8] == b"ftyp" else None
        if reader:
            yield from reader(file)
    beside = path.with_suffix(".lrc")
    if beside.is_file() and beside.stat().st_size < LIMIT:
        data = beside.read_bytes()
        try:
            yield data.decode("utf-16" if data[:2] in (b"\xff\xfe", b"\xfe\xff") else "utf-8-sig")
        except UnicodeDecodeError:
            yield data.decode("latin-1")


def main():
    source = sys.argv[1]
    path = Path(unquote(urlsplit(source).path) if source.startswith("file://") else source)
    lines = []
    try:
        lines = next(filter(None, map(parse, texts(path))), [])
    except (OSError, IndexError, ValueError) as error:
        print(error, file=sys.stderr)
    print(json.dumps(lines))


if __name__ == "__main__":
    main()
