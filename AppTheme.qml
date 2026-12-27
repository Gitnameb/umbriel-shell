import QtQuick
import Quickshell
import Quickshell.Io

// Tells the applications whether the theme is light or dark, where the desktops do it. Those that follow the system change at once.
Scope {
    id: root
    readonly property string schema: "org.gnome.desktop.interface"
    readonly property string wanted: !Settings.isLoaded || !Settings.themeInApps ? "" : Appearance.isLight ? "light" : "dark"
    onWantedChanged: apply()
    Component.onCompleted: apply()

    function apply() {
        if (wanted !== "") {
            reader.running = true;
        }
    }
    function set(key, value) {
        Quickshell.execDetached(["gsettings", "set", schema, key, value]);
    }
    Process {
        id: reader
        command: ["sh", "-c", 'for key in color-scheme gtk-theme icon-theme; do gsettings get "$0" $key; done', root.schema]
        stdout: StdioCollector {
            onStreamFinished: {
                const [scheme, ...names] = text.trim().split("\n").map(line => line.replace(/^'|'$/g, ""));
                if (names.length < 2 || root.wanted === "") {
                    return;
                }
                if (scheme !== `prefer-${root.wanted}`) {
                    root.set("color-scheme", `prefer-${root.wanted}`);
                }
                // Themes with a dark version have it in their name. It is kept, to go back to the same one.
                const dark = Object.assign({}, Settings.darkAppThemes);
                ["gtk-theme", "icon-theme"].forEach((key, i) => {
                    if (root.wanted === "light" && /-dark$/i.test(names[i])) {
                        dark[key] = names[i];
                        root.set(key, names[i].replace(/-dark$/i, ""));
                    } else if (root.wanted === "dark" && dark[key]?.replace(/-dark$/i, "") === names[i]) {
                        root.set(key, dark[key]);
                    }
                });
                if (JSON.stringify(dark) !== JSON.stringify(Settings.darkAppThemes)) {
                    Settings.darkAppThemes = dark;
                }
            }
        }
    }
}
