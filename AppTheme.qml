import QtQuick
import Quickshell
import Quickshell.Io

// Tells the applications whether the theme is light or dark, where the desktops do it. Those that follow the system change at once.
// Without the option, they go back to what they had.
Scope {
    id: root
    readonly property string wanted: !Settings.isLoaded || Appearance.isAdaptive && Appearance.adaptiveLight < 0 ? "" : !Settings.themeInApps ? "own" : Appearance.isLightTheme ? "light" : "dark"
    // One change at a time: reading in the middle of the previous one would leave it halfway.
    property bool isBusy: false
    property bool isPending: false
    // Choosing a color can go through light and dark many times.
    onWantedChanged: delay.restart()
    Component.onCompleted: delay.restart()
    Timer { id: delay; interval: 400; onTriggered: root.apply() }

    function apply() {
        if (isBusy) {
            isPending = true;
        } else if (wanted !== "") {
            isBusy = true;
            reader.running = true;
        }
    }
    function finish() {
        isBusy = false;
        if (isPending) {
            isPending = false;
            apply();
        }
    }
    // Themes with a dark version have it in their name.
    function lightName(name) {
        return name.replace(/-dark$/i, "");
    }
    function change(current) {
        const saved = Object.assign({}, Settings.appThemes);
        const next = Object.assign({}, current);
        const scheme = "color-scheme";
        const names = ["gtk-theme", "icon-theme"];
        if (wanted === "light") {
            names.filter(key => lightName(current[key]) !== current[key]).forEach(key => {
                saved[key] = current[key];
                next[key] = lightName(current[key]);
            });
        } else {
            names.filter(key => saved[key] && lightName(saved[key]) === current[key]).forEach(key => next[key] = saved[key]);
        }
        if (wanted === "own") {
            next[scheme] = saved[scheme] ?? current[scheme];
        } else {
            saved[scheme] = saved[scheme] ?? current[scheme];
            next[scheme] = `prefer-${wanted}`;
        }
        const result = wanted === "own" ? {} : saved;
        if (JSON.stringify(result) !== JSON.stringify(Settings.appThemes)) {
            Settings.appThemes = result;
        }
        // The scheme goes last: it is the one that the browsers go by.
        return names.concat(scheme).filter(key => next[key] !== current[key]).reduce((all, key) => all.concat(key, next[key]), []);
    }

    Process {
        id: reader
        command: ["sh", "-c", 'for key in color-scheme gtk-theme icon-theme; do gsettings get org.gnome.desktop.interface $key; done']
        stdout: StdioCollector { id: output }
        onExited: {
            const [scheme, gtk, icons] = output.text.trim().split("\n").map(line => line.replace(/^'|'$/g, ""));
            const changes = icons ? root.change({ "color-scheme": scheme, "gtk-theme": gtk, "icon-theme": icons }) : [];
            if (changes.length === 0) {
                root.finish();
                return;
            }
            writer.command = ["sh", "-c", 'while [ $# -gt 0 ]; do gsettings set org.gnome.desktop.interface "$1" "$2"; shift 2; done', "sh"].concat(changes);
            writer.running = true;
        }
    }
    Process { id: writer; onExited: root.finish() }
}
