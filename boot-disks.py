#!/usr/bin/python3 -I
"""The other disks and systems that the computer can start from, for the login screen: what its own boot menu (F12 on many) is for.

boot-disks.py list       prints [{ id, name }], or null if this computer has no UEFI
boot-disks.py set ID     the next start, and only that one, will be from there. It has to be root

No program can open the boot menu of a computer, but UEFI lets the system say where to start next (BootNext). If that fails to start,
the computer goes on with its usual order.
"""
import json
import os
import platform
import re
import struct
import subprocess
import sys
import uuid

FOLDER = os.environ.get("BOOT_DISKS_EFIVARS", "/sys/firmware/efi/efivars") if os.getuid() else "/sys/firmware/efi/efivars"
GLOBAL = "8be4df61-93ca-11d2-aa0d-00e098032b8c"
# Kept without power, and seen before and after the system starts.
ATTRIBUTES = struct.pack("<I", 7)
# What every disk made to start from has, whatever its system.
LOADER = "\\EFI\\BOOT\\" + {"aarch64": "BOOTAA64.EFI", "i686": "BOOTIA32.EFI"}.get(platform.machine(), "BOOTX64.EFI")
SYSTEM_PARTITION = ("c12a7328-f81f-11d2-ba4b-00a0c93ec93b", "0xef")
# The entry for a disk that the computer does not have in its list. Always the same one, so that they do not pile up.
OURS = "Umbriel Edit: another disk"


def read(name):
    try:
        with open(f"{FOLDER}/{name}-{GLOBAL}", "rb") as file:
            return file.read()[4:]
    except OSError:
        return b""


def write(name, data):
    # In one go, as the kernel asks for.
    descriptor = os.open(f"{FOLDER}/{name}-{GLOBAL}", os.O_WRONLY | os.O_CREAT, 0o644)
    try:
        os.write(descriptor, ATTRIBUTES + data)
    finally:
        os.close(descriptor)


def parse(data):
    """An entry of the computer: its name, the partition and program it starts, and whether it is a whole disk in the old way (BIOS)."""
    flags, length = struct.unpack_from("<IH", data)
    end = 6
    while data[end:end + 2] != b"\0\0":
        if end + 2 > len(data):
            raise ValueError("no end of the name")
        end += 2
    entry = {"flags": flags, "name": data[6:end].decode("utf-16-le", "replace").strip(), "partition": "", "loader": "", "isOld": False}
    path = data[end + 2:end + 2 + length]
    while len(path) >= 4:
        kind, sub, size = struct.unpack_from("<BBH", path)
        if size < 4 or kind == 0x7F:
            break
        if (kind, sub) == (4, 1) and size >= 42:
            number, signature, form = struct.unpack_from("<I", path, 4)[0], path[24:40], path[41]
            entry["partition"] = str(uuid.UUID(bytes_le=signature)) if form == 2 else f"{struct.unpack_from('<I', signature)[0]:08x}-{number:02x}"
        elif (kind, sub) == (4, 4):
            entry["loader"] += path[4:size].decode("utf-16-le", "replace").rstrip("\0")
        elif kind == 5:
            entry["isOld"] = True
        path = path[size:]
    return entry


def build(partition):
    """The entry that starts a partition."""
    text = partition["partuuid"]
    if re.fullmatch(r"[0-9a-f]{8}-[0-9a-f]{2}", text):
        signature, form = struct.pack("<I", int(text[:8], 16)) + bytes(12), 1
    else:
        signature, form = uuid.UUID(text).bytes_le, 2
    # lsblk counts the start in pieces of 512 bytes, and UEFI in those of the disk.
    block = partition["log-sec"]
    path = struct.pack("<BBHIQQ", 4, 1, 42, partition["partn"], partition["start"] * 512 // block, partition["size"] // block) + signature + bytes([form, form])
    loader = (LOADER + "\0").encode("utf-16-le")
    path += struct.pack("<BBH", 4, 4, 4 + len(loader)) + loader + struct.pack("<BBH", 0x7F, 0xFF, 4)
    return struct.pack("<IH", 1, len(path)) + (OURS + "\0").encode("utf-16-le") + path


def numbers(data):
    return [n for n, in struct.iter_unpack("<H", data[:len(data) // 2 * 2])]


def disks():
    columns = "NAME,TYPE,TRAN,FSTYPE,LABEL,PARTTYPE,PARTFLAGS,PARTUUID,START,SIZE,PARTN,LOG-SEC,VENDOR,MODEL"
    found = subprocess.run(["lsblk", "-J", "-b", "-o", columns], capture_output=True, text=True, check=True, timeout=10).stdout
    return [d for d in json.loads(found)["blockdevices"] if d["type"] == "disk"]


def choices():
    """[{ id, name, number or partition }]"""
    current = (numbers(read("BootCurrent")) or [None])[0]
    order = numbers(read("BootOrder"))
    entries = {}
    for file in os.listdir(FOLDER):
        match = re.fullmatch(f"Boot([0-9A-F]{{4}})-{GLOBAL}", file)
        if match:
            try:
                entries[int(match[1], 16)] = parse(read(f"Boot{match[1]}"))
            except (struct.error, ValueError):
                pass
    all_disks = disks()
    partitions = {p["partuuid"].lower(): (disk, p) for disk in all_disks for p in disk.get("children") or [] if p["partuuid"]}
    model = lambda disk: " ".join((disk["model"] or disk["vendor"] or disk["name"]).split())
    folder = lambda entry: entry["loader"].upper().replace("/", "\\").rpartition("\\")[0]
    found = []
    # Several can lead to the same place. The system that is running is not one more: that is what restarting is for.
    seen = set()
    if current in entries:
        seen |= {(entries[current]["partition"], folder(entries[current])), (entries[current]["partition"], "\\EFI\\BOOT")}
    used = {entries[current]["partition"]} if current in entries else set()
    for number in sorted(entries, key=lambda n: (order.index(n) if n in order else len(order), n)):
        entry = entries[number]
        place = (entry["partition"], folder(entry))
        # Hidden ones, and the tools of the computer itself, are not systems.
        if entry["flags"] & 0x1F08 or entry["name"] == OURS or number == current:
            continue
        if entry["isOld"]:
            # They are all the disks there are: only those marked as one to start from.
            disk = next((d for d in all_disks if model(d) == " ".join(entry["name"].split())), None)
            if disk and any(p["partflags"] == "0x80" for p in disk.get("children") or []):
                found.append({"id": f"entry:{number:04X}", "name": f"{model(disk)} (BIOS)", "number": number})
        elif entry["partition"] in partitions and entry["loader"] and place not in seen:
            seen.add(place)
            used.add(entry["partition"])
            found.append({"id": f"entry:{number:04X}", "name": f"{entry['name']} · {model(partitions[entry['partition']][0])}", "number": number})
    # What the computer has not listed, such as a USB drive connected after turning it on.
    for disk in all_disks:
        able = [p for p in disk.get("children") or [] if p["fstype"] == "vfat" and p["partuuid"]]
        able = [p for p in able if p["parttype"] in SYSTEM_PARTITION] or (able[:1] if disk["tran"] == "usb" else [])
        for partition in able[:1]:
            if partition["partuuid"].lower() not in used:
                label = disk["label"] or partition["label"] or ""
                found.append({"id": f"disk:{partition['partuuid'].lower()}", "name": f"{label} · {model(disk)}" if label else model(disk),
                              "partition": {**partition, "partuuid": partition["partuuid"].lower()}})
    return found, entries


def main():
    if len(sys.argv) < 2 or sys.argv[1] not in ("list", "set"):
        sys.exit(__doc__)
    if not os.path.isdir(FOLDER) or not read("BootOrder"):
        print("null")
        sys.exit(sys.argv[1] == "set")
    found, entries = choices()
    if sys.argv[1] == "list":
        print(json.dumps([{"id": c["id"], "name": c["name"]} for c in found], ensure_ascii=False))
        return
    # Only one of the list: it runs as root for whoever is in front of the login screen.
    choice = next((c for c in found if sys.argv[2:] == [c["id"]]), None)
    if not choice:
        sys.exit("It is not there any more")
    number = choice.get("number")
    if number is None:
        number = next((n for n, e in entries.items() if e["name"] == OURS), None)
        if number is None:
            number = next(n for n in range(0x10000) if n not in entries)
        data = build(choice["partition"])
        if read(f"Boot{number:04X}") != data:
            write(f"Boot{number:04X}", data)
    write("BootNext", struct.pack("<H", number))


if __name__ == "__main__":
    main()
