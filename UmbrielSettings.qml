pragma Singleton
import QtQuick
import Quickshell

// Options of Umbriel chosen here. They are kept in the settings of the shell and given to Umbriel on starting, over its
// own configuration, which is never written.
Singleton {
    id: root
    // { key: value }, with the keys of `umbriel config schema`.
    // Copied because the lists that come from the file are not arrays.
    readonly property var chosen: JSON.parse(JSON.stringify(Settings.umbriel))
    // Those that depend on the computer, for what nobody has chosen. Screens.qml gives them; null until it knows the screens.
    property var automatic: null
    readonly property var all: Object.assign({}, automatic, chosen)
    // What Umbriel uses for the ones that have been read.
    property var configured: ({})

    // Undefined when Umbriel does not have the option.
    function value(key) {
        return key in chosen ? chosen[key] : configured[key];
    }
    function set(key, value) {
        Settings.umbriel = Object.assign({}, chosen, { [key]: value });
    }
    // Several at once: { key: value }.
    function setAll(values) {
        Settings.umbriel = Object.assign({}, chosen, values);
    }
    function reset(keys) {
        const others = Object.assign({}, chosen);
        keys.forEach(key => delete others[key]);
        Settings.umbriel = others;
    }
    function read(keys) {
        for (const key of keys) {
            Umbriel.getConfig(key, value => configured = Object.assign({}, configured, { [key]: value }));
        }
    }
    function send() {
        if (!Umbriel.isReady || !Settings.isLoaded || automatic === null) {
            return;
        }
        const before = JSON.parse(saved.sent);
        const dropped = Object.keys(before).filter(key => !(key in all));
        for (const key in all) {
            if (JSON.stringify(all[key]) !== JSON.stringify(before[key])) {
                Umbriel.setConfig(key, all[key]);
            }
        }
        dropped.forEach(key => Umbriel.unsetConfig(key));
        saved.sent = JSON.stringify(all);
        read(dropped);
        applied();
    }
    signal applied()
    function isSent(key) {
        return key in JSON.parse(saved.sent);
    }

    readonly property string wanted: `${Umbriel.isReady} ${Settings.isLoaded} ${automatic !== null} ${JSON.stringify(all)}`
    // Not restarted, so that it also changes while a slider moves.
    onWantedChanged: delay.start()
    Component.onCompleted: delay.start()
    Timer { id: delay; interval: 50; onTriggered: root.send() }
    PersistentProperties {
        id: saved
        reloadableId: "umbriel-settings"
        // What Umbriel already has. Stored as text because objects are not kept.
        property string sent: "{}"
    }
}
