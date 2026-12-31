pragma Singleton
import Quickshell

// The themes: dark, light and by the time of day, which have no other colors, and those that each person makes with a name.
Singleton {
    id: root
    readonly property var builtIn: ["dark", "light", "automatic"]
    readonly property var own: Settings.themes
    // The one in use, if it is one of those.
    readonly property var current: own.find(theme => theme.id === Settings.theme) ?? null
    // What it is made of. The accent and the color of the panels, "tint", are the name of one in Appearance.qml, "#rrggbb" or "automatic", for one
    // of the wallpaper; "tint" can also be empty, for none, or "accent", for the same one.
    readonly property var plain: ({
        id: "", name: "",
        // One of the built-in ones: how it is without a color in the panels, and whether those of the palette are deep or pale.
        base: "dark",
        // The "custom" ones are the last that were not of the palette, to come back to them.
        accent: "blue", customAccent: "", accentInText: false,
        tint: "", customTint: "", tintLevel: 1,
        // Which colors there are to choose from: "palette" or "wallpaper". And what there was before "automatic".
        accentChoices: "palette", accentBefore: "", tintChoices: "palette", tintBefore: ""
    })
    readonly property var look: complete(current ?? { base: builtIn.includes(Settings.theme) ? Settings.theme : "dark" })

    // One written by hand can have only some of it.
    function complete(theme) {
        return Object.assign({}, plain, theme);
    }
    // In the theme in use, which has to be one of their own.
    function change(values) {
        Settings.themes = own.map(theme => theme.id === Settings.theme ? Object.assign({}, theme, values) : theme);
    }
    // It starts as the one in use.
    function create() {
        const id = `own-${Date.now()}`;
        let name = Translations.t.myTheme;
        for (let number = 2; own.some(theme => theme.name === name); number++) {
            name = `${Translations.t.myTheme} ${number}`;
        }
        Settings.themes = own.concat(Object.assign({}, look, { id: id, name: name }));
        Settings.theme = id;
    }
    function remove() {
        const [id, base] = [Settings.theme, look.base];
        Settings.theme = base;
        Settings.themes = own.filter(theme => theme.id !== id);
    }
    // Of the "accent" or the "tint": "palette", "wallpaper" or "automatic".
    function modeOf(kind) {
        return look[kind] === "automatic" ? "automatic" : look[`${kind}Choices`];
    }
    function setMode(kind, mode) {
        const isAutomatic = look[kind] === "automatic";
        if (mode !== "automatic") {
            change({ [`${kind}Choices`]: mode, [kind]: isAutomatic ? look[`${kind}Before`] || plain[kind] : look[kind] });
        } else if (!isAutomatic) {
            change({ [`${kind}Before`]: look[kind], [kind]: "automatic" });
        }
    }
}
