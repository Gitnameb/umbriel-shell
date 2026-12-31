pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Where the icon of each application is. Qt remembers the ones that were missing, and does not look again until the shell starts:
// those of the programs installed meanwhile are looked for here.
Singleton {
    id: root
    // The ones that Qt does not find: { name: path }
    property var found: ({})
    readonly property var folders: {
        const data = Quickshell.env("XDG_DATA_HOME") || `${Quickshell.env("HOME")}/.local/share`;
        const system = (Quickshell.env("XDG_DATA_DIRS") || "/usr/local/share:/usr/share").split(":");
        const all = [data, ...system, "/var/lib/flatpak/exports/share", `${data}/flatpak/exports/share`].map(folder => folder.replace(/\/+$/, ""));
        return all.filter((folder, i) => folder && all.indexOf(folder) === i).reduce((list, folder) => [...list, `${folder}/icons`, `${folder}/pixmaps`], []);
    }

    // Empty if there is none.
    function path(name) {
        const late = found[name];
        return name ? Quickshell.iconPath(name, true) || (late ? `file://${late}` : "") : "";
    }
    // With the one of any program instead.
    function ofApp(name) {
        return path(name) || Quickshell.iconPath("application-x-executable");
    }
    function ofWindow(app, appId) {
        return app ? ofApp(app.icon) : carried[appId]?.icon ? `file://${carried[appId].icon}` : ofApp(appId);
    }
    // Those of the tray come as an address with the name, or with a picture of their own.
    function ofTray(address) {
        const late = found[address.match(/^image:\/\/icon\/([^?]+)/)?.[1] ?? ""];
        return late ? `file://${late}` : address;
    }

    // What is known of the windows whose name says nothing: { app_id: { ids, programs, icon, file } }, as appimage.py tells it.
    // Apps.qml looks for their program with it. An AppImage that is not in the menu carries its icon inside.
    property var carried: ({})
    readonly property var unknown: Umbriel.windows.find(w => w.pid > 0 && (w.app_id ?? "") !== "" && !(w.app_id in carried) && !Apps.ofWindow(w.app_id)) ?? null
    onUnknownChanged: lookInside()
    function lookInside() {
        if (unknown && !inside.running) {
            inside.appId = unknown.app_id;
            inside.command = [Quickshell.shellPath("appimage.py"), "look", unknown.pid, unknown.app_id];
            inside.running = true;
        }
    }
    Process {
        id: inside
        property string appId: ""
        stdout: StdioCollector { id: insideText }
        onExited: {
            root.carried = Object.assign({}, root.carried, { [appId]: JSON.parse(insideText.text || "{}") });
            Qt.callLater(root.lookInside);
        }
    }

    readonly property var names: DesktopEntries.applications.values.map(app => app.icon)
    onNamesChanged: {
        // The program of an unknown one may have just been installed.
        carried = Object.keys(carried).filter(id => carried[id].icon).reduce((all, id) => Object.assign(all, { [id]: carried[id] }), {});
        look.isLast = false;
        look.interval = 1500;
        look.restart();
    }
    Timer {
        id: look
        // The files of a program can still be arriving: once more, a bit later.
        property bool isLast: false
        onTriggered: {
            const missing = root.names.filter((name, i) => /^[\w.+ -]+$/.test(name) && !root.path(name) && root.names.indexOf(name) === i);
            if (missing.length > 0) {
                const files = missing.reduce((list, name) => [...list, "-o", "-name", `${name}.svg`, "-o", "-name", `${name}.png`], []);
                finder.exec(["find", ...root.folders, "(", ...files.slice(1), ")"]);
                if (!isLast) {
                    isLast = true;
                    interval = 10000;
                    restart();
                }
            }
        }
    }
    Process {
        id: finder
        stdout: StdioCollector {
            onStreamFinished: {
                // The nearest to twice the size at which most are shown.
                const rank = path => path.endsWith(".svg") ? 0 : Math.abs(Number(path.match(/\/(\d+)x\d+\//)?.[1] ?? 500) - 64) + 1;
                const next = {};
                for (const path of text.split("\n").filter(line => line)) {
                    const name = path.split("/").pop().slice(0, -4);
                    if (!(name in next) || rank(path) < rank(next[name])) {
                        next[name] = path;
                    }
                }
                if (Object.keys(next).length > 0) {
                    root.found = Object.assign({}, root.found, next);
                }
            }
        }
    }
}
