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
    function glyph(disk) {
        return disk?.isLocked ? "lock" : disk?.isSystem ? "computer" : disk?.isStick ? "usb" : "disk";
    }
    function roomText(disk) {
        return disk.path === "" ? `${Translations.size(disk.size)} · ${disk.isLocked ? texts.locked : texts.notMounted}`
            : texts.room.arg(Translations.size(disk.free)).arg(Translations.size(disk.total)) + (disk.isReadOnly ? ` · ${texts.readOnly}` : !disk.isMine && !disk.isSystem ? ` · ${texts.notMine}` : disk.boot !== "" && !disk.isSystem ? ` · ${texts.atBoot}` : "");
    }

    // The ones that were already there. What is new gets mounted; what somebody unmounted stays so.
    PersistentProperties {
        id: seen
        reloadableId: "disks"
        property bool isStarted: false
        property string ids: "[]"
    }
    function update(list) {
        const before = JSON.parse(seen.ids);
        const isFirst = !seen.isStarted;
        all = list;
        seen.isStarted = true;
        seen.ids = JSON.stringify(external.map(d => d.id));
        for (const disk of external.filter(d => !before.includes(d.id) && d.path === "")) {
            // What is inside an encrypted one is mounted by who opened it.
            if (disk.isLocked) {
                if (!isFirst && Settings.mountsDisks) {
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
            if (Array.isArray(result)) {
                root.all = result;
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
    function setBoot(disk, isOn) {
        act(disk, ["boot", disk.id, isOn ? "on" : "off"]);
    }
    // From a notification there is no other place to tell how it went.
    function eject(disk, tellsAll) {
        const name = nameOf(disk);
        act(disk, ["eject", disk.id], result => {
            if (result.error === "") {
                tell(name, texts.canBeTaken);
            } else if (tellsAll) {
                tell(name, problemText(result));
            }
        });
    }
    function problemText(result) {
        const programs = (result.programs ?? []).map(p => Apps.ofWindow(p)?.name ?? p);
        return result.error === "" || result.error === "refused" || result.error === "gone" ? ""
            : result.error === "twin" ? texts.twin : result.error === "busy" ? (programs.length > 0 ? texts.busyWith.arg(programs.join(", ")) : texts.busy) : texts.failed.arg(result.about ?? "");
    }
    function act(disk, words, done) {
        working = Object.assign({}, working, { [disk.id]: true });
        problems = Object.assign({}, problems, { [disk.id]: "" });
        run(words, result => {
            problems = Object.assign({}, problems, { [disk.id]: problemText(result) });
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
            const disk = Array.isArray(result) ? result.find(d => d.id === id) : null;
            if (!disk || !Settings.tellsDisks) {
                return;
            }
            all = result;
            const actions = disk.path === "" ? [["mount", texts.mount]] : [["open", Translations.t.open], ["eject", texts.eject]];
            const teller = tellerComponent.createObject(root, { disk });
            teller.command = ["notify-send", "-a", texts.name, "-h", `string:x-shell-glyph:${glyph(disk)}`, "-h", `string:x-shell-disk:${id}`,
                ...[].concat(...actions.map(a => ["-A", a.join("=")])), "--", nameOf(disk), roomText(disk)];
            teller.running = true;
        });
    }
    // Its notification says nothing once it is not there.
    onAllChanged: {
        Notifications.dismissAll(Notifications.all.filter(n => n.hints["x-shell-disk"] && !all.some(d => d.id === n.hints["x-shell-disk"])));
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
                    } else if (chosen === "mount") {
                        root.mount(teller.disk);
                    }
                    teller.destroy(1000);
                }
            }
        }
    }
}
