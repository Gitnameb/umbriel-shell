pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// The memories and disks. usage-watch.py tells which ones there are, and disks.py mounts and ejects them.
Singleton {
    id: root
    readonly property var texts: Translations.t.disks
    // As disks.py says.
    property var all: []
    // The real ones, with all their parts: { id, device, name, size, isExternal, isStick, isSystem, health, parts, signature }.
    property var drives: []
    // What the page "diskFormat" is about: { action, drive, part }. The action is "part", "whole", "space" or "raw".
    property var target: null
    readonly property var external: all.filter(d => d.isExternal)
    readonly property var internal: all.filter(d => !d.isExternal)
    // What each one is doing, or what went wrong, by its id.
    property var working: ({})
    property var problems: ({})
    // "" if it went well.
    property var results: ({})
    // The encrypted one that waits for its password, or null.
    property var asking: null
    property bool isWrong: false

    function find(id) {
        return all.find(d => d.id === id) ?? null;
    }
    function nameOf(disk) {
        return !disk ? "" : disk.isSystem && disk.path === "/" ? texts.system : disk.name || texts.unnamed.arg(Translations.size(disk.size));
    }
    function driveOf(id) {
        return drives.find(d => d.id === id) ?? null;
    }
    function driveName(drive) {
        return drive?.name || texts.unnamed.arg(Translations.size(drive?.size ?? 0));
    }
    // With a single part there is nothing to tell apart, unless the disk is failing.
    function isSimple(drive) {
        return drive.health !== "bad" && drive.parts.length === 1 && drive.parts[0].state === "disk";
    }
    // Of each part of a disk, the first with the accent. The others are those that do not look like it.
    readonly property var tones: {
        const light = Theme.isLight;
        const near = h => {
            const distance = Math.abs(h - Theme.accent.hslHue);
            return Theme.accent.hslSaturation > 0.15 && Math.min(distance, 1 - distance) < 0.09;
        };
        // Turns of the color wheel: green, orange, violet, yellow, pink and blue.
        return [Theme.accent, ...[0.44, 0.07, 0.75, 0.14, 0.91, 0.6].filter(h => !near(h)).map(h => Qt.hsla(h, light ? 0.6 : 0.55, light ? 0.42 : 0.62, 1))];
    }
    function kindName(kind) {
        return ({ vfat: "FAT32", exfat: "exFAT", ntfs: "NTFS" })[kind] ?? kind;
    }
    function toneOf(drive, index) {
        const position = drive.parts.slice(0, index).filter(p => p.state === "disk").length;
        return drive.parts[index]?.state === "disk" ? tones[position % tones.length] : Theme.mutedText;
    }
    // As in PartBar.qml.
    function lookOf(part) {
        return part.state === "disk" ? (find(part.disk)?.path ? "open" : "closed") : ["free", "blank", "raw"].includes(part.state) ? "none" : "plain";
    }
    function healthText(drive) {
        return ({ good: texts.healthGood, bad: texts.healthBad })[drive?.health] ?? "";
    }
    function glyph(disk) {
        return disk?.isLocked ? "lock" : disk?.isSystem ? "computer" : disk?.isStick ? "usb" : "disk";
    }
    function roomText(disk) {
        return disk.path === "" ? `${Translations.size(disk.size)} · ${disk.isLocked ? texts.locked : canBeTaken(disk) ? texts.idle : texts.notMounted}`
            : texts.room.arg(Translations.size(disk.free)).arg(Translations.size(disk.total)) + (disk.isReadOnly ? ` · ${texts.readOnly}` : !disk.isMine && !disk.isSystem ? ` · ${texts.notMine}` : disk.boot !== "" && !disk.isSystem ? ` · ${texts.atBoot}` : "");
    }

    // The ones that were already there. What is new gets mounted; what somebody unmounted stays so.
    PersistentProperties {
        id: seen
        reloadableId: "disks"
        property bool isStarted: false
        property string ids: "[]"
    }
    function update(read) {
        const before = JSON.parse(seen.ids);
        const isFirst = !seen.isStarted;
        const blank = d => d.isExternal && d.parts.some(p => p.state === "blank");
        drives = read.drives;
        all = read.disks;
        seen.isStarted = true;
        seen.ids = JSON.stringify([...external.map(d => d.id), ...external.filter(d => d.id.startsWith("dm_2d")).map(d => `open ${d.drive}`), ...drives.filter(blank).map(d => d.id)]);
        for (const drive of drives.filter(d => blank(d) && !before.includes(d.id))) {
            if (!isFirst && Settings.tellsDisks) {
                notify(drive, glyphOfDrive(drive), driveName(drive), `${Translations.size(drive.size)} · ${texts.noFormat}`, [["prepare", texts.prepare]]);
            }
        }
        for (const disk of external.filter(d => !before.includes(d.id) && d.path === "")) {
            // What is inside an encrypted one is mounted by who opened it.
            if (disk.isLocked) {
                // Not when it has just been closed.
                if (!isFirst && Settings.mountsDisks && !before.includes(`open ${disk.drive}`)) {
                    ask(disk);
                }
            } else if (Settings.mountsDisks && !disk.id.startsWith("dm_2d")) {
                run(["mount-new", disk.id], result => {
                    if (!isFirst && result.error === "") {
                        announce(disk.id);
                    } else if (!isFirst && result.error === "failed") {
                        tell(nameOf(disk), texts.cannotMount);
                    }
                });
            } else if (!isFirst) {
                announce(disk.id);
            }
        }
    }
    function onTakenOut(name) {
        tell(name || texts.name, texts.takenOut, "critical");
    }
    function refresh() {
        run(["list"], result => {
            if (result.disks) {
                root.drives = result.drives;
                root.all = result.disks;
            }
        });
    }

    function open(disk) {
        Menus.close();
        Quickshell.execDetached(["sh", "-c", 'unset MALLOC_CONF; exec xdg-open "$1"', "sh", disk.path]);
    }
    function ask(disk) {
        isWrong = false;
        asking = disk;
    }
    function unlock(password) {
        const disk = asking;
        isWrong = false;
        run(["unlock", disk.id], result => {
            isWrong = result.error === "wrong";
            if (!isWrong) {
                asking = null;
            }
        }, password);
    }
    function mount(disk) {
        disk.isLocked ? ask(disk) : act(disk, ["mount", disk.id]);
    }
    function unmount(disk) {
        act(disk, ["unmount", disk.id]);
    }
    function own(disk) {
        act(disk, ["own", disk.id]);
    }
    function format(disk, kind, name) {
        act(disk, ["format", disk.id, kind, name], result => {
            if (result.error === "") {
                tell(name || nameOf(disk), texts.formatted);
            }
        });
    }
    // As "target". It is kept by the drive.
    function prepare(target, kind, name, boots, isSure) {
        const { id, device, signature, isExternal } = target.drive;
        const which = { action: target.action, id, device: target.action === "raw" ? target.part.device : device, signature, isExternal, offset: target.part?.offset ?? 0, size: target.part?.size ?? 0 };
        act(target.drive, ["prepare", JSON.stringify(which), kind, name, boots ? "yes" : "no", isSure ? "yes" : "no"], result => {
            if (result.error === "") {
                tell(name || driveName(target.drive), texts.formatted);
            }
        });
    }
    function setBoot(disk, isOn) {
        act(disk, ["boot", disk.id, isOn ? "on" : "off"]);
    }
    // From a notification there is no other place to tell how it went.
    // Only that part, unless it is the last one that is open: then it can be taken out.
    function close(disk) {
        if (all.some(d => d.drive === disk.drive && d.id !== disk.id && d.path !== "")) {
            unmount(disk);
        } else {
            eject(disk);
        }
    }
    function ejectDrive(drive) {
        eject(all.find(d => d.drive === drive.id && d.path !== ""), false, driveName(drive));
    }
    // All of the memory where it is.
    function eject(disk, tellsAll, shownName) {
        const name = shownName ?? nameOf(disk);
        // What was said of its other parts is old.
        all.filter(d => d.drive === disk.drive).forEach(d => forget(d.id));
        act(disk, ["eject", disk.id], result => {
            if (result.error === "") {
                tell(name, texts.canBeTaken);
            } else if (tellsAll) {
                tell(name, problemText(result));
            }
        });
    }
    // All of the memory where it is, which is not in the list any more.
    function turnOff(disk, shownName) {
        const name = shownName ?? nameOf(disk);
        all.filter(d => d.drive === disk.drive).forEach(d => forget(d.id));
        act(disk, ["turn-off", disk.id], result => {
            if (result.error === "") {
                tell(name, texts.canBeTaken);
            }
        });
    }
    // Nothing of it is in use.
    function canBeTaken(disk) {
        return disk.isExternal && !all.some(d => d.drive === disk.drive && d.path !== "");
    }
    function problemText(result) {
        const programs = (result.programs ?? []).map(p => Apps.ofWindow(p)?.name ?? p);
        return result.error === "" || result.error === "refused" || result.error === "gone" ? ""
            : result.error === "twin" ? texts.twin : result.error === "written" ? texts.written : result.error === "busy" ? (programs.length > 0 ? texts.busyWith.arg(programs.join(", ")) : texts.busy) : texts.failed.arg(result.about ?? "");
    }
    // The last answer, to start again.
    function forget(id) {
        results = Object.assign({}, results, { [id]: undefined });
        problems = Object.assign({}, problems, { [id]: "" });
    }
    function act(disk, words, done) {
        working = Object.assign({}, working, { [disk.id]: true });
        problems = Object.assign({}, problems, { [disk.id]: "" });
        run(words, result => {
            problems = Object.assign({}, problems, { [result.id ?? disk.id]: problemText(result) });
            working = Object.assign({}, working, { [disk.id]: false });
            results = Object.assign({}, results, { [disk.id]: result.error });
            done?.(result);
            refresh();
        });
    }
    function run(words, done, input) {
        const helper = helperComponent.createObject(root, { command: [Quickshell.shellPath("disks.py"), ...words], done, input: input ?? "" });
        helper.running = true;
    }
    Component {
        id: helperComponent
        Process {
            id: helper
            property var done
            property string input: ""
            stdinEnabled: input !== ""
            onStarted: {
                if (input !== "") {
                    write(input + "\n");
                    input = "";
                }
            }
            stdout: StdioCollector {
                onStreamFinished: {
                    let result = { error: "failed" };
                    try {
                        result = JSON.parse(text);
                    } catch (error) {}
                    helper.done(result);
                    helper.destroy(1000);
                }
            }
        }
    }

    function tell(title, text, urgency) {
        Quickshell.execDetached(["notify-send", "-a", texts.name, "-u", urgency ?? "normal", "-h", "string:x-shell-glyph:disk", "--", title, text]);
    }
    // With its buttons, once it is known how much room it has.
    function announce(id) {
        run(["list"], result => {
            const disk = result.disks?.find(d => d.id === id);
            if (!disk || !Settings.tellsDisks) {
                return;
            }
            all = result.disks;
            const actions = disk.path === "" ? [["mount", texts.mount]] : [["open", Translations.t.open], ["eject", texts.eject]];
            notify(disk, glyph(disk), nameOf(disk), roomText(disk), actions);
        });
    }
    function glyphOfDrive(drive) {
        return drive.isStick ? "usb" : "disk";
    }
    function notify(disk, icon, title, text, actions) {
        const teller = tellerComponent.createObject(root, { disk });
        teller.command = ["notify-send", "-a", texts.name, "-h", `string:x-shell-glyph:${icon}`, "-h", `string:x-shell-disk:${disk.id}`,
            ...[].concat(...actions.map(a => ["-A", a.join("=")])), "--", title, text];
        teller.running = true;
    }
    // Its notification says nothing once it is not there.
    onAllChanged: {
        Notifications.dismissAll(Notifications.all.filter(n => n.hints["x-shell-disk"] && ![...all, ...drives].some(d => d.id === n.hints["x-shell-disk"])));
        if (asking && !find(asking.id)) {
            asking = null;
        }
    }
    Component {
        id: tellerComponent
        Process {
            id: teller
            property var disk
            stdout: StdioCollector {
                onStreamFinished: {
                    const chosen = text.trim();
                    if (chosen === "open") {
                        root.open(teller.disk);
                    } else if (chosen === "eject") {
                        root.eject(teller.disk, true);
                    } else if (chosen === "prepare") {
                        Menus.openSettings("disks");
                    } else if (chosen === "mount") {
                        root.mount(teller.disk);
                    }
                    teller.destroy(1000);
                }
            }
        }
    }
}
