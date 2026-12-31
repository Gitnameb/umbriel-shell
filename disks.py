#!/usr/bin/python3
"""The memories and disks, for the shell. udisks does the work, and asks for permission when it is needed. Disks.qml shows it.

disks.py list            as JSON: "disks" are the ones that can be mounted, and "drives" the real ones with all their parts
disks.py mount ID        ID is the name of the device, such as sdb1
disks.py mount-new ID    the same, but not while the session is locked: it waits
disks.py unmount ID      only that part
disks.py eject ID        closes all the parts of that memory, which stays in the list
disks.py turn-off ID     the same, and cuts its power: to use it again it has to be plugged in again
disks.py unlock ID       opens one that is encrypted, with the password from the input, and mounts it
disks.py own ID          makes everything in it belong to this person
disks.py format ID KIND NAME
                         erases it and leaves it empty, as "ext4", "exfat", "ntfs" or "vfat", belonging to this person
disks.py prepare WHICH KIND NAME BOOT SURE
                         makes a new part, empty: WHICH is JSON, one of "drives" with "action": "whole", "space" or "raw". BOOT and SURE are "yes" or
                         "no": to mount it when starting, and to go on although something is written there
disks.py boot ID on|off  whether it is mounted when starting the computer, in /etc/fstab
They answer with JSON: {"error": "", ...}. usage-watch.py uses this too, to tell what changes.
"""
import json
import os
import re
import subprocess
import sys
import time
import unicodedata

from gi.repository import Gio, GLib

UDISKS = "org.freedesktop.UDisks2"
ROOT = "/org/freedesktop/UDisks2"
BLOCK, DRIVE, PARTITION, FILESYSTEM, ENCRYPTED, LOOP = (f"{UDISKS}.{name}" for name in ("Block", "Drive", "Partition", "Filesystem", "Encrypted", "Loop"))
# Parts that only the computer uses: EFI, reserved and recovery of Windows, BIOS boot, and the recovery of the old tables.
HIDDEN = {"c12a7328-f81f-11d2-ba4b-00a0c93ec93b", "e3c9e316-0b5c-4db8-817d-f92df00215ae", "de94bba4-06d1-4d40-a16a-bfd50179d6ac",
          "21686148-6449-6e6f-744e-656564454649", "0xef", "0x27"}
OF_SYSTEM = {"/", "/home", "/usr", "/var"}

# As text, and not as a file, for root not to run what the user can change. What was written by hand is never touched, and "nofail" lets the
# computer start without the disk.
BOOT = r"""# Choose whether a disk is mounted when starting the computer:
import os, re, shutil, subprocess, sys
action, uuid, kind, name, uid, gid = sys.argv[1:]
if not (re.fullmatch(r"[\w-]+", uuid) and re.fullmatch(r"[\w-]+", name) and uid.isdigit() and gid.isdigit()):
    sys.exit("wrong words")
FSTAB = "/etc/fstab"
def run(*words): return subprocess.run(words, capture_output=True, text=True)
def write(text):
    with open(FSTAB + ".new", "w") as output:
        output.write(text)
        output.flush()
        os.fsync(output.fileno())
    os.chmod(FSTAB + ".new", 0o644)
    os.replace(FSTAB + ".new", FSTAB)
    run("systemctl", "daemon-reload")
before = open(FSTAB).read()
is_ours = lambda line: line.split()[:1] == ["UUID=" + uuid] and "x-umbriel-edit" in line
if action == "off":
    write("".join(line for line in before.splitlines(True) if not is_ours(line)))
    sys.exit()
if any(line.split()[:1] == ["UUID=" + uuid] for line in before.splitlines()):
    sys.exit("it is already there")
always = "nofail,x-systemd.device-timeout=5s,x-gvfs-show,x-umbriel-edit"
# These do not know of owners: everything belongs to who is said here.
owner = f"uid={uid},gid={gid},umask=022,"
has_3g = os.path.exists("/sbin/mount.ntfs-3g")
kinds = {
    "ntfs": ("ntfs-3g" if has_3g else "ntfs3", owner + "windows_names,", 0),
    "exfat": ("exfat", owner, 0),
    "vfat": ("vfat", owner + "utf8=1,", 0),
    # These keep who each file belongs to inside the disk. Only the first ones are checked by fsck.
    "ext2": ("ext2", "", 2), "ext3": ("ext3", "", 2), "ext4": ("ext4", "", 2),
    "btrfs": ("btrfs", "", 0), "xfs": ("xfs", "", 0), "f2fs": ("f2fs", "", 0),
}
if kind not in kinds:
    sys.exit("this kind cannot be there")
kind, options, order = kinds[kind]
taken = {line.split()[1] for line in before.splitlines() if len(line.split()) > 1 and not line.startswith("#")}
base = point = "/mnt/" + name
number = 1
while point in taken or os.path.ismount(point) or (os.path.isdir(point) and os.listdir(point)) or os.path.isfile(point):
    number += 1
    point = f"{base}-{number}"
if not os.path.exists(FSTAB + ".before-umbriel-edit"):
    shutil.copy2(FSTAB, FSTAB + ".before-umbriel-edit")
made = not os.path.isdir(point)
os.makedirs(point, exist_ok=True)
write(before + ("" if before.endswith("\n") else "\n") + f"UUID={uuid} {point} {kind} {options}{always} 0 {order}\n")
for target in run("findmnt", "-lno", "TARGET", "--source", os.path.realpath("/dev/disk/by-uuid/" + uuid)).stdout.splitlines():
    if run("umount", target).returncode:
        # Something is using it: it stays where it is until the next start.
        sys.exit()
done = run("mount", point)
if done.returncode:
    write(before)
    if made:
        os.rmdir(point)
    sys.exit(done.stderr.strip() or "it could not be mounted")
"""


# What is erased has to be the same that was shown, and never what the system uses. If it was mounted when starting, it still is.
FORMAT = r"""# ERASE a disk and leave it empty:
import os, re, shutil, subprocess, sys, time
from gi.repository import Gio, GLib
device, uuid, size, kind, name, uid, gid = sys.argv[1:]
path = "/dev/" + device
if not (re.fullmatch(r"[a-z0-9]+", device) and kind in ("ext4", "exfat", "ntfs", "vfat") and uid.isdigit() and gid.isdigit() and re.fullmatch(r"[^/\\\x00-\x1f]{0,32}", name)):
    sys.exit("wrong words")
def run(*words): return subprocess.run(words, capture_output=True, text=True)
bus = Gio.bus_get_sync(Gio.BusType.SYSTEM)
place = "/org/freedesktop/UDisks2/block_devices/" + device
def look(name):
    return bus.call_sync("org.freedesktop.UDisks2", place, "org.freedesktop.DBus.Properties", "Get",
                         GLib.Variant("(ss)", ("org.freedesktop.UDisks2.Block", name)), None, Gio.DBusCallFlags.NONE, -1, None).unpack()[0]
if not uuid or look("IdUUID") != uuid or str(look("Size")) != size:
    sys.exit("it is not the same disk any more")
points = run("findmnt", "-lno", "TARGET", "--source", path).stdout.splitlines()
if any(point in ("/", "/home", "/usr", "/var", "/boot", "/boot/efi") or point.startswith(("/home/", "/usr/", "/var/", "/boot/")) for point in points):
    sys.exit("the system uses it")
if any(line.split()[0] == path for line in open("/proc/swaps").read().splitlines()[1:]) or os.listdir(f"/sys/class/block/{device}/holders"):
    sys.exit("the system uses it")
for point in points:
    if run("umount", point).returncode:
        # Nothing has been touched.
        for other in points:
            os.path.ismount(other) or run("mount", other)
        sys.exit(3)
options = {"label": GLib.Variant("s", name), "update-partition-type": GLib.Variant("b", True)}
try:
    bus.call_sync("org.freedesktop.UDisks2", place, "org.freedesktop.UDisks2.Block", "Format", GLib.Variant("(sa{sv})", (kind, options)), None, Gio.DBusCallFlags.NONE, GLib.MAXINT, None)
except GLib.Error as problem:
    Gio.DBusError.strip_remote_error(problem)
    sys.exit(problem.message)
FINISH_HERE
finish(path, kind, uid, gid)
for _ in range(50):
    new = look("IdUUID")
    if new and new != uuid:
        break
    time.sleep(0.1)
FSTAB = "/etc/fstab"
before = open(FSTAB).read()
lines = before.splitlines(True)
point = ""
for number, line in enumerate(lines):
    if line.split()[:1] in (["UUID=" + uuid], [path]):
        words = line.split()
        point = words[1]
        owner = "" if kind == "ext4" else f"uid={uid},gid={gid},umask=022," + ("windows_names," if kind == "ntfs" else "utf8=1," if kind == "vfat" else "")
        shown = [word for word in words[3].split(",") if word.startswith(("x-", "nofail", "noauto"))]
        shown += [word for word in ("nofail", "x-systemd.device-timeout=5s") if word.split("=")[0] not in [other.split("=")[0] for other in shown]]
        lines[number] = f"UUID={new} {point} {'ntfs-3g' if kind == 'ntfs' else kind} {owner}{','.join(shown)} 0 {2 if kind == 'ext4' else 0}\n"
if point and new:
    if not os.path.exists(FSTAB + ".before-umbriel-edit"):
        shutil.copy2(FSTAB, FSTAB + ".before-umbriel-edit")
    with open(FSTAB + ".new", "w") as output:
        output.writelines(lines)
        output.flush()
        os.fsync(output.fileno())
    os.chmod(FSTAB + ".new", 0o644)
    os.replace(FSTAB + ".new", FSTAB)
    run("systemctl", "daemon-reload")
if point:
    run("mount", point.replace("\\040", " "))
"""


# Makes parts. What it touches has to be as it was shown, and nothing of it in use.
PREPARE = r"""# ERASE a disk, or make a new part in it:
import json, os, re, shutil, subprocess, sys, time
from gi.repository import Gio, GLib
which, kind, name, boot, sure, uid, gid = sys.argv[1:]
which = json.loads(which)
action, device = which["action"], which["device"]
if not (re.fullmatch(r"[a-z0-9]+", device) and kind in ("ext4", "exfat", "ntfs", "vfat") and uid.isdigit() and gid.isdigit() and re.fullmatch(r"[^/\\\x00-\x1f]{0,32}", name)):
    sys.exit("wrong words")
def run(*words): return subprocess.run(words, capture_output=True, text=True)
U, ROOT = "org.freedesktop.UDisks2", "/org/freedesktop/UDisks2"
bus = Gio.bus_get_sync(Gio.BusType.SYSTEM)
def call(path, interface, method, parameters=None):
    return bus.call_sync(U, path, interface, method, parameters, None, Gio.DBusCallFlags.NONE, GLib.MAXINT, None)
def objects(): return call(ROOT, "org.freedesktop.DBus.ObjectManager", "GetManagedObjects").unpack()[0]
SIGNATURE_HERE
all_ = objects()
path = f"{ROOT}/block_devices/{device}"
if path not in all_ or signature(all_, all_[path][U + ".Block"]["Drive"]) != which["signature"]:
    sys.exit("it is not as it was any more")
mine = [device] if action != "space" else []
if action == "whole":
    mine += [other.rsplit("/", 1)[1] for other, faces in all_.items() if faces.get(U + ".Partition", {}).get("Table") == path]
swaps = [line.split()[0] for line in open("/proc/swaps").read().splitlines()[1:]]
points = []
for one in mine:
    holders = f"/sys/class/block/{one}/holders"
    if "/dev/" + one in swaps or os.listdir(holders):
        sys.exit("something uses it")
    points += run("findmnt", "-lno", "TARGET", "--source", "/dev/" + one).stdout.splitlines()
if any(point in ("/", "/home", "/usr", "/var", "/boot") or point.startswith(("/home/", "/usr/", "/var/", "/boot/")) for point in points):
    sys.exit("the system uses it")
if action != "space" and sure != "yes":
    # Without a format is not the same as empty.
    with open("/dev/" + device, "rb") as source:
        size = source.seek(0, 2)
        places = [(0, 4 << 20), (max(0, size - (1 << 20)), 1 << 20), *((size * number // 512 // 4096 * 4096, 65536) for number in range(1, 512))]
        for start, length in places:
            source.seek(start)
            if source.read(length).strip(b"\0"):
                sys.exit(4)
for point in points:
    if run("umount", point).returncode:
        for other in points:
            os.path.ismount(other) or run("mount", other)
        sys.exit(3)
old = [all_[f"{ROOT}/block_devices/{one}"][U + ".Block"]["IdUUID"] for one in mine]
label = {"label": GLib.Variant("s", name)}
try:
    if action == "raw":
        call(path, U + ".Block", "Format", GLib.Variant("(sa{sv})", (kind, dict(label, **{"update-partition-type": GLib.Variant("b", True)}))))
        new = device
    else:
        start, size = which.get("offset", 0), which.get("size", 0)
        if action == "whole":
            # The old table is what every other device understands, up to its limit of 2 TB.
            table = "dos" if which["isExternal"] and all_[path][U + ".Block"]["Size"] < 2 * 10 ** 12 else "gpt"
            call(path, U + ".Block", "Format", GLib.Variant("(sa{sv})", (table, {})))
            run("udevadm", "settle", "--timeout=5")
            # All of it.
            start, size = 0, 0
        for number in range(50):
            if U + ".PartitionTable" in objects().get(path, {}):
                break
            time.sleep(0.1)
        new = call(path, U + ".PartitionTable", "CreatePartitionAndFormat", GLib.Variant("(ttssa{sv}sa{sv})",
            (start, size, "", "", {}, kind, dict(label, **{"update-partition-type": GLib.Variant("b", True)})))).unpack()[0].rsplit("/", 1)[1]
except GLib.Error as problem:
    Gio.DBusError.strip_remote_error(problem)
    sys.exit(problem.message)
FINISH_HERE
finish("/dev/" + new, kind, uid, gid)
uuid = ""
for _ in range(50):
    uuid = objects().get(f"{ROOT}/block_devices/{new}", {}).get(U + ".Block", {}).get("IdUUID", "")
    if uuid and uuid not in old:
        break
    time.sleep(0.1)
text = open("/etc/fstab").read()
gone = ["UUID=" + one for one in old if one]
if any(line.split()[:1] and line.split()[0] in gone for line in text.splitlines()):
    # The lines of what was erased.
    if not os.path.exists("/etc/fstab.before-umbriel-edit"):
        shutil.copy2("/etc/fstab", "/etc/fstab.before-umbriel-edit")
    with open("/etc/fstab.new", "w") as output:
        output.writelines(line for line in text.splitlines(True) if not (line.split()[:1] and line.split()[0] in gone))
        output.flush()
        os.fsync(output.fileno())
    os.chmod("/etc/fstab.new", 0o644)
    os.replace("/etc/fstab.new", "/etc/fstab")
    run("systemctl", "daemon-reload")
if boot == "yes" and uuid:
    folder = re.sub(r"[^\w-]+", "-", name).strip("-") or "disk-" + uuid[:8]
    run("udevadm", "settle", "--timeout=5")
    done = run(sys.executable, "-I", "-c", BOOT, "on", uuid, kind, folder, uid, gid)
    if done.returncode:
        sys.exit(done.stderr.strip())
"""

# For both: who draws it, and what is left to do with a new one.
SIGNATURE = r"""
def signature(all_, drive):
    return "|".join(sorted(f"{path.rsplit('/', 1)[1]}:{faces['org.freedesktop.UDisks2.Block']['IdUUID']}:{faces['org.freedesktop.UDisks2.Block']['Size']}"
                           for path, faces in all_.items() if faces.get("org.freedesktop.UDisks2.Block", {}).get("Drive") == drive))
"""
FINISH = r"""
def finish(path, kind, uid, gid):
    run("udevadm", "settle", "--timeout=5")
    if kind != "ext4":
        return
    # It keeps 5% for root, which only makes sense in the disk of the system: 50 GB of each 1000.
    run("tune2fs", "-m", "1", path)
    # Empty, it belongs to root: only its folder has to change.
    work = "/run/umbriel-format"
    os.makedirs(work, mode=0o700, exist_ok=True)
    if run("mount", path, work).returncode == 0:
        os.chown(work, int(uid), int(gid))
        run("umount", work)
    os.rmdir(work)
"""
PREPARE = PREPARE.replace("SIGNATURE_HERE", SIGNATURE).replace("FINISH_HERE", FINISH + f"BOOT = {BOOT!r}")
FORMAT = FORMAT.replace("FINISH_HERE", FINISH)
exec(SIGNATURE)


def bus():
    return Gio.bus_get_sync(Gio.BusType.SYSTEM)


def call(path, interface, method, parameters=None, seconds=-1):
    # As long as the password takes to be typed.
    return bus().call_sync(UDISKS, path, interface, method, parameters, None, Gio.DBusCallFlags.NONE, seconds * 1000 if seconds > 0 else GLib.MAXINT, None)


def objects():
    return call(ROOT, "org.freedesktop.DBus.ObjectManager", "GetManagedObjects", seconds=10).unpack()[0]


def text_of(value):
    return bytes(value).rstrip(b"\0").decode(errors="replace")


def mounts_of(faces):
    return [text_of(point) for point in faces.get(FILESYSTEM, {}).get("MountPoints", [])]


def drive_of(all_, faces):
    """That of what holds it, if it is inside an encrypted one."""
    backing = faces[BLOCK].get("CryptoBackingDevice", "/")
    return all_[backing][BLOCK]["Drive"] if backing in all_ else faces[BLOCK]["Drive"]


def listing(all_=None):
    all_ = all_ or objects()
    result = []
    system_drives = {drive_of(all_, faces) for faces in all_.values() if BLOCK in faces and "/" in mounts_of(faces)} - {"/"}
    for path, faces in sorted(all_.items()):
        block = faces.get(BLOCK)
        if not block or block["IdUsage"] not in ("filesystem", "crypto") or block["HintIgnore"] or faces.get(LOOP, {}).get("BackingFile"):
            continue
        if faces.get(PARTITION, {}).get("Type", "").lower() in HIDDEN or block["IdType"] == "squashfs":
            continue
        mounts = mounts_of(faces)
        if any(point == "/boot" or point.startswith("/boot/") for point in mounts):
            continue
        if ENCRYPTED in faces and faces[ENCRYPTED].get("CleartextDevice", "/") != "/":
            # What is inside is there by itself.
            continue
        drive = drive_of(all_, faces)
        about = all_.get(drive, {}).get(DRIVE, {})
        holder = all_.get(block.get("CryptoBackingDevice", "/"), faces)
        entry = next((values for kind, values in block["Configuration"] if kind == "fstab"), None)
        options = text_of(entry["opts"]).split(",") if entry else []
        one = {
            "id": path.rsplit("/", 1)[1], "drive": drive.rsplit("/", 1)[1], "name": block["HintName"] or block["IdLabel"], "kind": block["IdType"], "size": block["Size"],
            "isExternal": not holder[BLOCK]["HintSystem"] and drive not in system_drives, "isSystem": bool(OF_SYSTEM & set(mounts)),
            "isStick": about.get("ConnectionBus") == "usb" and about.get("RotationRate", 0) <= 0,
            # A reader of cards is not turned off with its card.
            "canTurnOff": not holder[BLOCK]["HintSystem"] and drive not in system_drives and bool(about.get("CanPowerOff"))
                          and not about.get("Media", "").startswith(("flash_", "optical")) and not about.get("Optical", False), "isLocked": block["IdUsage"] == "crypto",
            "canBoot": block.get("CryptoBackingDevice", "/") == "/" and bool(block["IdUUID"]),
            "boot": "" if not entry or "noauto" in options else "ours" if "x-umbriel-edit" in options else "theirs",
            "path": mounts[0] if mounts else "", "free": 0, "total": 0, "isReadOnly": False, "isMine": True, "hasSystem": False,
        }
        if mounts:
            try:
                room = os.statvfs(mounts[0])
                one.update({"free": room.f_bavail * room.f_frsize, "total": room.f_blocks * room.f_frsize, "isReadOnly": bool(room.f_flag & os.ST_RDONLY),
                            "isMine": os.access(mounts[0], os.W_OK), "hasSystem": all(os.path.isdir(f"{mounts[0]}/{name}") for name in ("etc", "usr"))})
            except OSError:
                pass
        result.append(one)
    return result


def error_of(problem):
    name = Gio.DBusError.get_remote_error(problem) or ""
    Gio.DBusError.strip_remote_error(problem)
    kind = "busy" if name.endswith("DeviceBusy") else "refused" if "NotAuthorized" in name else "failed"
    return {"error": kind, "about": problem.message}


def programs_in(folder):
    """The ones of this person with something open there."""
    names = set()
    for process in filter(str.isdigit, os.listdir("/proc")):
        base = f"/proc/{process}"
        try:
            links = [f"{base}/cwd", f"{base}/exe", *(f"{base}/fd/{name}" for name in os.listdir(f"{base}/fd"))]
        except OSError:
            continue
        for link in links:
            try:
                if (os.readlink(link) + "/").startswith(folder.rstrip("/") + "/"):
                    with open(f"{base}/comm", encoding="utf-8", errors="replace") as source:
                        names.add(source.read().strip())
                    break
            except OSError:
                pass
    return sorted(names)


def mount(name):
    path = f"{ROOT}/block_devices/{name}"
    options = [{}]
    if objects()[path][BLOCK]["IdType"] == "ntfs":
        # ntfs-3g sees when Windows is only asleep, and then it opens the disk only to read. The one of the kernel would write on it.
        options.insert(0, {"fstype": GLib.Variant("s", "ntfs")})
    for number, option in enumerate(options, 1):
        try:
            return {"error": "", "path": call(path, FILESYSTEM, "Mount", GLib.Variant("(a{sv})", (option,))).unpack()[0]}
        except GLib.Error as problem:
            result = error_of(problem)
            if result["error"] == "refused" or number == len(options):
                return result


def is_locked():
    """Whether the lock screen is there."""
    for process in filter(str.isdigit, os.listdir("/proc")):
        try:
            with open(f"/proc/{process}/cmdline", "rb") as source:
                if b"/lock.qml" in source.read() and os.stat(f"/proc/{process}").st_uid == os.getuid():
                    return True
        except OSError:
            pass
    return False


def unmount(name):
    path = f"{ROOT}/block_devices/{name}"
    for point in mounts_of(objects()[path]):
        try:
            call(path, FILESYSTEM, "Unmount", GLib.Variant("(a{sv})", ({},)))
        except GLib.Error as problem:
            result = error_of(problem)
            return dict(result, programs=programs_in(point)) if result["error"] == "busy" else result
    return {"error": ""}


def close(name):
    """Only that part. One that is encrypted and can be carried around is locked too."""
    result = unmount(name)
    all_ = objects()
    holder = all_[f"{ROOT}/block_devices/{name}"][BLOCK].get("CryptoBackingDevice", "/")
    if not result["error"] and holder != "/" and not all_[holder][BLOCK]["HintSystem"]:
        call(holder, ENCRYPTED, "Lock", GLib.Variant("(a{sv})", ({},)))
    return result


def eject(name, turns_off=False):
    """Leaves all of it written and closed. It stays plugged in, to be mounted again; turned off, it does not come back until it is plugged in again."""
    all_ = objects()
    drive = drive_of(all_, all_[f"{ROOT}/block_devices/{name}"])
    parts = [path for path, faces in all_.items() if BLOCK in faces and (drive_of(all_, faces) == drive if drive != "/" else path.endswith(f"/{name}"))]
    for path in parts:
        result = unmount(path.rsplit("/", 1)[1]) if mounts_of(all_[path]) else {"error": ""}
        if result["error"]:
            # The one that is in use may be another.
            return dict(result, id=path.rsplit("/", 1)[1])
    try:
        for path in parts:
            if all_[path].get(ENCRYPTED, {}).get("CleartextDevice", "/") != "/":
                call(path, ENCRYPTED, "Lock", GLib.Variant("(a{sv})", ({},)))
        if turns_off:
            call(drive, DRIVE, "PowerOff", GLib.Variant("(a{sv})", ({},)))
    except GLib.Error as problem:
        if turns_off:
            return error_of(problem)
        # Everything is written by now: it can be taken out all the same.
        print(problem.message, file=sys.stderr)
    return {"error": ""}


def unlock(name, password):
    try:
        path = call(f"{ROOT}/block_devices/{name}", ENCRYPTED, "Unlock", GLib.Variant("(sa{sv})", (password, {}))).unpack()[0]
    except GLib.Error as problem:
        result = error_of(problem)
        return dict(result, error="wrong") if result["error"] == "failed" else result
    # What it has inside takes a moment to be known.
    for _ in range(30):
        if FILESYSTEM in objects().get(path, {}):
            return mount(path.rsplit("/", 1)[1])
        time.sleep(0.1)
    return {"error": ""}


def own(name):
    one = next((one for one in listing() if one["id"] == name), None)
    if not one or not one["path"] or one["hasSystem"] or one["isSystem"]:
        return {"error": "failed", "about": ""}
    try:
        call(f"{ROOT}/block_devices/{name}", FILESYSTEM, "TakeOwnership", GLib.Variant("(a{sv})", ({"recursive": GLib.Variant("b", True)},)))
    except GLib.Error as problem:
        return error_of(problem)
    return {"error": ""}


def boot(name, action):
    all_ = objects()
    block = all_[f"{ROOT}/block_devices/{name}"][BLOCK]
    # A copy of a whole disk has the same one, and the computer could take either.
    if action == "on" and sum(faces.get(BLOCK, {}).get("IdUUID") == block["IdUUID"] for faces in all_.values()) > 1:
        return {"error": "twin"}
    folder = re.sub(r"[^\w-]+", "-", block["HintName"] or block["IdLabel"]).strip("-") or f"disk-{block['IdUUID'][:8]}"
    done = subprocess.run(["pkexec", "/usr/bin/python3", "-I", "-c", BOOT, action, block["IdUUID"], block["IdType"], folder, str(os.getuid()), str(os.getgid())],
                          capture_output=True, text=True)
    return {"error": "" if done.returncode == 0 else "refused" if done.returncode in (126, 127) else "failed", "about": done.stderr.strip()}


def label_for(kind, label):
    """What each format takes as a name: with another it would fail, once erased."""
    if kind == "vfat":
        plain = unicodedata.normalize("NFKD", label).encode("ascii", "ignore").decode().upper()
        return re.sub(r"[^A-Z0-9 _-]", "", plain)[:11].strip()
    # That one counts bytes.
    return label.encode()[:16].decode(errors="ignore") if kind == "ext4" else label


def format_(name, kind, label):
    label = label_for(kind, label)
    all_ = objects()
    one = next((one for one in listing(all_) if one["id"] == name), None)
    if not one or one["isSystem"] or one["isLocked"] or not one["canBoot"]:
        return {"error": "failed", "about": ""}
    if one["path"] and (programs := programs_in(one["path"])):
        return {"error": "busy", "programs": programs}
    block = all_[f"{ROOT}/block_devices/{name}"][BLOCK]
    done = subprocess.run(["pkexec", "/usr/bin/python3", "-I", "-c", FORMAT, name, block["IdUUID"], str(block["Size"]), kind, label, str(os.getuid()), str(os.getgid())],
                          capture_output=True, text=True)
    if done.returncode in (126, 127):
        return {"error": "refused"}
    if done.returncode == 3:
        return {"error": "busy", "programs": []}
    if done.returncode:
        return {"error": "failed", "about": done.stderr.strip()}
    if not any(one["id"] == name and one["path"] for one in listing()):
        return mount(name)
    return {"error": ""}


def health_of(faces):
    """What the disk says of itself: "good", "bad" or "" """
    ata, nvme = faces.get(f"{DRIVE}.Ata", {}), faces.get(f"{UDISKS}.NVMe.Controller", {})
    about = ata if ata.get("SmartUpdated") else nvme if nvme.get("SmartUpdated") else None
    if not about:
        return ""
    is_bad = about.get("SmartFailing") or about.get("SmartCriticalWarning")
    return "bad" if is_bad else "good"


def drives(all_, disks):
    """The real ones, each with its parts in order, and the room that no part uses."""
    result = []
    names = {one["id"]: one for one in disks}
    inside = {faces[BLOCK]["CryptoBackingDevice"]: path for path, faces in all_.items() if BLOCK in faces and faces[BLOCK].get("CryptoBackingDevice", "/") != "/"}
    for path, faces in sorted(all_.items()):
        block, about = faces.get(BLOCK), all_.get(faces.get(BLOCK, {}).get("Drive"), {})
        drive = about.get(DRIVE)
        if not drive or PARTITION in faces or not block["Size"] or drive["Optical"] or block["HintIgnore"] or path.rsplit("/", 1)[1].startswith("fd"):
            continue
        table = faces.get(f"{UDISKS}.PartitionTable")
        parts = []
        if table is None:
            ids = [path]
        else:
            ids = sorted((other for other, more in all_.items() if more.get(PARTITION, {}).get("Table") == path and not more[PARTITION]["IsContainer"]),
                         key=lambda other: all_[other][PARTITION]["Offset"])
        def row(other):
            more = all_[other]
            shown = names.get(inside.get(other, other).rsplit("/", 1)[1])
            kind = more[BLOCK]["IdType"]
            state = "disk" if shown else "swap" if kind == "swap" else "boot" if more.get(PARTITION, {}).get("Type", "").lower() in HIDDEN or mounts_of(more) \
                else "raw" if not kind and not more[BLOCK]["IdUsage"] else "other"
            return {"state": state, "device": other.rsplit("/", 1)[1], "disk": shown["id"] if shown else "", "kind": kind, "size": more[BLOCK]["Size"],
                    "used": 1 - shown["free"] / shown["total"] if shown and shown["total"] else 0}
        if table is None:
            only = row(path)
            parts = [dict(only, state="blank") if only["state"] == "raw" else only]
        else:
            containers = [more[PARTITION] for more in all_.values() if more.get(PARTITION, {}).get("Table") == path and more[PARTITION]["IsContainer"]]
            primaries = sum(more.get(PARTITION, {}).get("Table") == path and not more[PARTITION]["IsContained"] for more in all_.values())
            position = 1 << 20
            for other in [*ids, None]:
                start = all_[other][PARTITION]["Offset"] if other else block["Size"] - (1 << 20)
                # Less is only the space that is left to align them.
                if start - position > 100 * 10 ** 6:
                    is_inside = any(one["Offset"] <= position < one["Offset"] + one["Size"] for one in containers)
                    can = table["Type"] == "gpt" or table["Type"] == "dos" and primaries < 4 and not is_inside
                    parts.append({"state": "free", "device": "", "disk": "", "kind": "", "offset": position, "size": start - position, "used": 0, "canUse": can})
                if other:
                    parts.append(row(other))
                    position = start + all_[other][PARTITION]["Size"]
            if not ids:
                parts = [{"state": "blank", "device": path.rsplit("/", 1)[1], "disk": "", "kind": "", "size": block["Size"], "used": 0}]
        mounts = {point for other in ids for point in mounts_of(all_[inside.get(other, other)])}
        result.append({"id": block["Drive"].rsplit("/", 1)[1], "device": path.rsplit("/", 1)[1], "name": " ".join((drive["Model"] or drive["Vendor"]).split()), "size": block["Size"],
                       "isExternal": not block["HintSystem"], "isStick": drive["ConnectionBus"] == "usb" and drive["RotationRate"] <= 0,
                       # Nothing of it can be erased.
                       "isSystem": any(point in OF_SYSTEM or point.startswith("/boot") for point in mounts) or any(one["state"] in ("swap", "other") for one in parts),
                       "health": health_of(about), "parts": parts, "signature": signature(all_, block["Drive"])})
    return result


def everything():
    all_ = objects()
    disks = listing(all_)
    return {"disks": disks, "drives": drives(all_, disks)}


def prepare(which, kind, label, boots, sure):
    which, label = json.loads(which), label_for(kind, label)
    if which["action"] == "whole":
        for one in listing():
            if one["drive"] == which["id"] and one["path"] and (programs := programs_in(one["path"])):
                return {"error": "busy", "programs": programs}
    done = subprocess.run(["pkexec", "/usr/bin/python3", "-I", "-c", PREPARE, json.dumps(which), kind, label, boots, sure, str(os.getuid()), str(os.getgid())],
                          capture_output=True, text=True)
    kinds = {0: "", 126: "refused", 127: "refused", 3: "busy", 4: "written"}
    return {"error": kinds.get(done.returncode, "failed"), "about": done.stderr.strip()}


class Watcher:
    """For usage-watch.py: tells the list each time that it changes, and what is taken out without ejecting it."""
    def __init__(self, tell):
        self.tell, self.pending, self.shown, self.names = tell, 0, None, {}
        for interface, signal, action in (("org.freedesktop.DBus.ObjectManager", None, self.on_object), ("org.freedesktop.DBus.Properties", "PropertiesChanged", self.on_change)):
            bus().signal_subscribe(UDISKS, interface, signal, None, None, Gio.DBusSignalFlags.NONE, action)
        self.plan()

    def on_change(self, _bus, _sender, path, _interface, _signal, parameters):
        interface, changes, _ = parameters.unpack()
        if interface == FILESYSTEM and "MountPoints" in changes and not changes["MountPoints"]:
            self.names.pop(path, None)
        self.plan()

    def on_object(self, _bus, _sender, _path, _interface, signal, parameters):
        path, faces = parameters.unpack()
        if signal == "InterfacesRemoved" and path in self.names and (BLOCK in faces or FILESYSTEM in faces):
            self.tell({"takenOut": self.names.pop(path)})
        self.plan()

    def plan(self):
        if not self.pending:
            self.pending = GLib.timeout_add(300, self.look)

    def look(self):
        self.pending = 0
        try:
            news = everything()
        except GLib.Error:
            # Without udisks there is nothing to tell.
            news = {"disks": [], "drives": []}
        disks = news["disks"]
        self.names = {f"{ROOT}/block_devices/{one['id']}": one["name"] for one in disks if one["isExternal"] and one["path"]}
        if news != self.shown:
            self.shown = news
            self.tell(news)
        return False


def main():
    words = sys.argv[1:]
    actions = {"mount": mount, "unmount": close, "eject": eject, "turn-off": lambda name: eject(name, True), "own": own}
    try:
        if words == ["list"]:
            result = everything()
        elif len(words) == 2 and words[0] in actions:
            result = actions[words[0]](words[1])
        elif len(words) == 2 and words[0] == "mount-new":
            while is_locked():
                time.sleep(1)
            result = mount(words[1])
        elif len(words) == 2 and words[0] == "unlock":
            result = unlock(words[1], sys.stdin.readline().rstrip("\n"))
        elif len(words) == 6 and words[0] == "prepare":
            result = prepare(*words[1:])
        elif len(words) == 4 and words[0] == "format":
            result = format_(*words[1:])
        elif len(words) == 3 and words[0] == "boot" and words[2] in ("on", "off"):
            result = boot(words[1], words[2])
        else:
            sys.exit(__doc__)
    except KeyError:
        result = {"error": "gone"}
    except GLib.Error as problem:
        result = error_of(problem)
    print(json.dumps(result))


if __name__ == "__main__":
    main()
