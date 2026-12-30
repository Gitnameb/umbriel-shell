pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Keyboard layouts: the chosen ones are kept in the settings and given to Umbriel, which otherwise uses those of its own
// configuration or of the system. Each one is written as XKB does: "es" or, with a variant, "es(dvorak)".
Singleton {
    id: root
    // Every layout of the system: { id, name, isVariant, words }.
    readonly property var catalog: parse(file.text())
    // As Umbriel tells them, whoever changed them.
    readonly property var liveNames: Umbriel.keyboardLayouts?.names ?? []
    readonly property string currentName: liveNames[Umbriel.keyboardLayouts?.current_index ?? 0] ?? ""
    readonly property var chosen: Settings.keyboardLayouts.length > 0 ? [...Settings.keyboardLayouts]
        : liveNames.map(name => catalog.find(l => l.name === name)?.id).filter(id => id)
    readonly property string current: catalog.find(l => l.name === currentName)?.id ?? ""

    function name(id) {
        return catalog.find(l => l.id === id)?.name ?? id;
    }
    function use(id) {
        // XKB takes four at most.
        const others = chosen.filter(e => e !== id);
        const layouts = chosen.includes(id) ? chosen : [...others.slice(-3), id];
        Settings.keyboardLayout = id;
        Settings.keyboardLayouts = layouts;
        apply(layouts, id);
    }
    function next() {
        // Without a real keyboard, Umbriel does not tell the current one.
        use(chosen[(chosen.indexOf(current || Settings.keyboardLayout) + 1) % chosen.length]);
    }
    // Not the one in use.
    function remove(id) {
        const others = chosen.filter(e => e !== id);
        Settings.keyboardLayouts = others;
        apply(others, current);
    }
    // The first one is the active one: Umbriel can only go to the next, and in one keyboard at a time.
    function apply(ids, active) {
        const layouts = ids.includes(active) ? [active, ...ids.filter(id => id !== active)] : ids;
        const parts = layouts.map(id => id.match(/^([^(]*)\(?([^)]*)/));
        // Without variants in between, as there must be one for each layout.
        Umbriel.setConfig("input.keyboard.variant", "");
        Umbriel.setConfig("input.keyboard.layout", parts.map(p => p[1]).join(","));
        if (parts.some(p => p[2])) {
            Umbriel.setConfig("input.keyboard.variant", parts.map(p => p[2]).join(","));
        }
    }
    function plain(text) {
        return text.normalize("NFD").replace(/[\u0300-\u036f]/g, "").toLowerCase();
    }
    // Without a text, only the main ones.
    function search(text) {
        const words = plain(text).split(/\s+/).filter(w => w);
        return catalog.filter(l => words.length > 0 ? words.every(w => l.words.includes(w)) : !l.isVariant);
    }
    function parse(text) {
        const found = [];
        let section = "";
        for (const line of text.split("\n")) {
            const fields = line.match(/^\s+(\S+)\s+(.*)$/);
            const id = fields?.[1];
            if (line.startsWith("!")) {
                section = line.slice(1).trim();
            } else if (id && section === "layout" && id !== "custom") {
                found.push({ id, name: fields[2], isVariant: false });
            } else if (id && section === "variant") {
                const variant = fields[2].match(/^([^:]+): (.*)$/);
                if (variant) {
                    found.push({ id: `${variant[1]}(${id})`, name: variant[2], isVariant: true });
                }
            }
        }
        // The names are in English: each language is also found by its own name, such as "español".
        const own = {};
        for (const item of languagesFile.text().match(/<layout>\s*<configItem>[^]*?<\/configItem>/g) ?? []) {
            const codes = item.match(/<iso639Id>\w+/g) ?? [];
            own[item.match(/<name>(\w+)/)?.[1]] = codes.map(c => Qt.locale(c.slice(-3)).nativeLanguageName).join(" ");
        }
        for (const l of found) {
            l.words = plain(`${l.name} ${l.id} ${own[l.id.split("(")[0]] ?? ""}`);
        }
        return found.sort((a, b) => a.isVariant - b.isVariant || a.name.localeCompare(b.name));
    }

    FileView { id: file; path: "/usr/share/X11/xkb/rules/evdev.lst"; blockLoading: true }
    FileView { id: languagesFile; path: "/usr/share/X11/xkb/rules/evdev.xml"; blockLoading: true }
    // On starting, what was chosen another day.
    readonly property bool isReady: Umbriel.isReady && Settings.isLoaded
    onIsReadyChanged: {
        if (isReady && Settings.keyboardLayouts.length > 0) {
            apply([...Settings.keyboardLayouts], Settings.keyboardLayout);
        }
    }
}
