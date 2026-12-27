pragma Singleton
import QtQuick
import Quickshell

// The shortcuts of Umbriel, as its configuration has them now, to show next to what does the same.
Singleton {
    id: root
    // { "Mod+Q": "window-close" }
    property var binds: ({})
    property string modKey: "Super"

    // The keys that run an action, such as "Super+Q"; empty without any. Of commands, the end is enough.
    function of(action) {
        const keys = Object.keys(binds).find(k => !k.startsWith("XF86")
            && (binds[k] === action || binds[k].startsWith("spawn ") && binds[k].endsWith(action)));
        return (keys ?? "").split("+").map(k => k === "Mod" ? modKey : Translations.t.keys[k] ?? k).join("+");
    }
    function read() {
        Umbriel.getConfig("keybinds", value => {
            const found = {};
            for (const keys of Object.keys(value ?? {})) {
                found[keys] = String(value[keys].action ?? value[keys]);
            }
            if (JSON.stringify(found) !== JSON.stringify(binds)) {
                binds = found;
            }
        });
        // Without a value it is Super.
        Umbriel.getConfig("general.mod_key", value => modKey = value ? value[0].toUpperCase() + value.slice(1) : "Super");
    }
    // Umbriel does not tell when its configuration changes, so they are read again whenever they may be shown.
    Component.onCompleted: read()
    Connections {
        target: Menus
        function onOpenChanged() {
            if (Menus.open) {
                root.read();
            }
        }
    }
}
