pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// The updates of the programs and of the system. updates.py finds and installs them, and nothing is installed without asking for it.
Singleton {
    id: root
    readonly property var texts: Translations.t.updates
    // As updates.py says: { checked, isOffline, silent, apt, kept, aptSize, flatpak, alone }.
    property var about: ({})
    readonly property var packages: about.apt ?? []
    readonly property var security: packages.filter(p => p.isSecurity)
    readonly property var securityRows: rowsOf(security)
    readonly property var systemRows: rowsOf(system)
    // [{ name, icon, about, packages }]: one for each program, whatever many packages it is made of.
    function rowsOf(list) {
        const groups = {};
        for (const p of list) {
            groups[p.source] = [...(groups[p.source] ?? []), p];
        }
        return Object.keys(groups).map(source => {
            const group = groups[source];
            const main = group.find(p => p.entry !== "");
            return { name: main ? nameOf(main.package) : group.some(p => p.package.startsWith("linux-image")) ? "Linux" : source, icon: main?.entry ?? "",
                about: `${group[0].from}  →  ${group[0].to}`, packages: group.map(p => p.package) };
        });
    }
    readonly property bool canInstall: !isBusy && !isChecking
    readonly property var apps: packages.filter(p => !p.isSecurity && p.entry !== "")
    readonly property var system: packages.filter(p => !p.isSecurity && p.entry === "")
    readonly property var flatpaks: (about.flatpak ?? []).filter(f => f.isApp)
    readonly property var flatpakParts: (about.flatpak ?? []).filter(f => !f.isApp)
    readonly property int count: packages.length + (about.flatpak ?? []).length
    readonly property real size: (about.aptSize ?? 0) + (about.flatpak ?? []).reduce((sum, f) => sum + f.size, 0)
    readonly property bool wasChecked: (about.checked ?? 0) > 0
    readonly property bool isUpToDate: wasChecked && count === 0 && (about.aptErrors ?? []).length === 0
    readonly property bool isChecking: helper.running && helper.asks

    // How the installation goes. It goes on by itself, even if the shell starts again.
    property var progress: ({})
    readonly property string step: progress.step ?? ""
    readonly property bool isBusy: ["asking", "preparing", "downloading", "installing"].includes(step)
    readonly property string stepText: {
        const name = nameOf(progress.package ?? "");
        return step === "downloading" ? Translations.t.setupDownloading.arg(name) + (progress.total > 1 ? ` (${progress.number}/${Math.max(progress.number, progress.total)})` : "")
            : step === "installing" && name !== "" ? Translations.t.setupInstalling.arg(name) : Translations.t.setupPreparing;
    }
    // Whether its page is in sight, where a notification would be too much.
    property bool isShown: false

    readonly property string checkedText: {
        if (about.isOffline) {
            return texts.offline;
        }
        const date = new Date(1000 * (about.checked ?? 0));
        const isToday = date.toDateString() === new Date().toDateString();
        return !wasChecked ? texts.never : (isToday ? texts.checkedToday : texts.checked).arg(Qt.locale().toString(date, isToday ? "HH:mm" : "dddd d, HH:mm"));
    }
    readonly property string summary: count === 0 ? "" : (count === 1 ? texts.one : texts.many.arg(count)) + (security.length > 0 ? texts.ofSecurity.arg(security.length) : "")

    // A package or a program of Flatpak, by the name that people know.
    function nameOf(id) {
        const entry = packages.find(p => p.package === id)?.entry || id;
        const flatpak = (about.flatpak ?? []).find(f => f.id === id);
        return DesktopEntries.byId(entry)?.name ?? flatpak?.name ?? id;
    }
    function check() {
        ask(["check"]);
    }
    // With what is already known: something can have been installed by hand since then.
    function look() {
        ask(["look"]);
    }
    function ask(words) {
        if (!helper.running && !isBusy) {
            helper.asks = words[0] === "check";
            helper.isQuiet = words.includes("--quiet");
            helper.command = ["nice", Quickshell.shellPath("updates.py"), ...words];
            helper.running = true;
        }
    }
    // All of them, or only some: { apt: [packages], flatpak: [ids] }.
    function install(which) {
        if (canInstall && count > 0) {
            progress = { step: "asking" };
            Quickshell.execDetached([Quickshell.shellPath("updates.py"), "install", ...(which ? [JSON.stringify(which)] : [])]);
        }
    }

    // Once a day. The clock of the timer stops while the computer sleeps, so it looks at the time often.
    property real tried: 0
    Timer {
        interval: 5 * 60 * 1000
        repeat: true
        running: Settings.tellsUpdates
        onTriggered: {
            const now = Date.now();
            if (now - 1000 * (root.about.checked ?? 0) > 24 * 3600 * 1000 && now - root.tried > 3600 * 1000) {
                root.tried = now;
                root.ask(["check", "--quiet"]);
            }
        }
    }
    function announce() {
        const keys = [...packages.map(p => `${p.package} ${p.to}`), ...(about.flatpak ?? []).map(f => `${f.id} ${f.to}`)];
        const isNew = keys.some(key => !Settings.toldUpdates.includes(key));
        if (isNew && !isShown) {
            tell(texts.name, summary);
        }
        if (isNew || keys.length !== Settings.toldUpdates.length) {
            Settings.toldUpdates = keys;
        }
    }
    function tell(title, text) {
        teller.running = false;
        teller.command = ["notify-send", "-a", texts.name, "-h", "string:x-shell-glyph:restart", "-A", `default=${Translations.t.open}`, "--", title, text];
        teller.running = true;
    }
    // A click on the notification opens the page.
    Process {
        id: teller
        stdout: StdioCollector {
            onStreamFinished: {
                if (text.trim() === "default") {
                    Menus.openSettings("updates");
                }
            }
        }
    }
    Process {
        id: helper
        property bool asks: false
        property bool isQuiet: false
        stdout: StdioCollector {
            onStreamFinished: {
                if (text === "") {
                    return;
                }
                root.about = JSON.parse(text);
                if (root.about.isBusy && !root.isBusy) {
                    root.progress = { step: "preparing" };
                }
                if (helper.isQuiet) {
                    root.announce();
                }
            }
        }
    }
    Component.onCompleted: ask(["last"])

    onStepChanged: {
        if (step === "done" || step === "failed") {
            if (!isShown) {
                tell(step === "done" ? texts.done : texts.failed, step === "done" && progress.needsRestart ? texts.needsRestart : "");
            }
            // It is still busy until this ends.
            Qt.callLater(look);
        }
    }
    // For Tasks.qml.
    readonly property var task: isBusy && step !== "asking" ? { app: "", title: texts.updating, detail: stepText, icon: "", progress: progress.progress ?? 0 } : null
    FileView {
        id: state
        path: `${Quickshell.env("XDG_RUNTIME_DIR")}/umbriel-edit-install/updates.json`
        printErrors: false
        onLoaded: {
            try {
                const read = JSON.parse(text());
                if (root.isBusy) {
                    root.progress = read;
                }
            } catch (error) {}
        }
    }
    Timer {
        interval: 300
        repeat: true
        running: root.isBusy
        onTriggered: state.reload()
    }
}
