import QtQuick
import Quickshell.Services.Pipewire

// Volume, and next to it whatever is listening or watching: microphone, camera, screen or location. Scroll to adjust the volume
// and middle click to mute it.
ShellButton {
    id: root
    readonly property var audio: Pipewire.defaultAudioSink?.audio ?? null
    readonly property bool isMuted: audio?.muted ?? false
    readonly property int level: Math.round((audio?.volume ?? 0) * 100)

    function describe(kind) {
        const apps = InUse.uses.filter(u => u.kind === kind && u.app).map(u => u.app).join(", ");
        return apps ? `${Translations.t[kind]}: ${apps}` : Translations.t[kind];
    }

    PwObjectTracker { objects: [Pipewire.defaultAudioSink, Pipewire.defaultAudioSource] }
    visible: glyphs.length > 0
    glyphs: [
        ...InUse.used.map(kind => ({ name: kind === "microphone" ? Sound.microphoneGlyph(Pipewire.defaultAudioSource?.audio) : kind, color: Theme.inUse })),
        ...(audio ? [{ name: Sound.volumeGlyph(audio), color: isMuted ? Theme.mutedText : Theme.text }] : [])
    ]
    active: menu.visible
    buttons: Qt.LeftButton | Qt.MiddleButton
    onClicked: event => {
        if (event.button === Qt.MiddleButton && audio) {
            audio.muted = !isMuted;
        }
    }
    isSplit: true
    grows: true
    // What is in use, whose page is open: "microphone", "camera", "screen" or "location". Empty for the volume, with everything.
    property string page: ""
    // By what they say, as the icon of the microphone changes.
    readonly property var kinds: [...InUse.used, ""]
    readonly property var shownUses: InUse.uses.filter(u => page === "" || u.kind === page)
    function kindOf(name) {
        return name.startsWith("microphone") ? "microphone" : InUse.used.includes(name) ? name : "";
    }
    activePart: glyphs.length > 1 ? glyphs[kinds.indexOf(page)]?.name ?? "" : ""
    onPartClicked: name => {
        const kind = kindOf(name);
        Menus.togglePart(menu, page === kind);
        page = kind;
    }
    scrollable: audio !== null
    onScrolled: steps => Sound.step(audio, steps)

    Tooltip {
        anchorItem: root
        visible: root.hovered && !menu.visible
        text: {
            const kind = root.kindOf(root.partUnder?.name ?? "");
            return kind !== "" ? root.describe(kind) : root.audio ? `${Translations.t.volume}: ${root.isMuted ? Translations.t.muted : root.level + "%"}` : "";
        }
    }
    BarMenu {
        id: menu
        anchorItem: root
        PageHeader {
            width: 300
            title: root.page === "" ? Translations.t.sound : Translations.t[root.page]
            canGoBack: root.page !== ""
            onBack: root.page = ""
        }
        AudioSlider { visible: root.page === ""; width: 300; onExpanded: Menus.openPage("output") }
        Item { visible: root.page === "" && microphone.visible; width: 1; height: 4 }
        AudioSlider { id: microphone; visible: audio !== null && (root.page === "" || root.page === "microphone"); width: 300; isInput: true; onExpanded: Menus.openPage("input") }
        Caption { visible: root.shownUses.length > 0; topPadding: 10; text: Translations.t.inUse }
        Repeater {
            model: root.shownUses
            ListRow {
                required property var modelData
                required property int index
                width: 300
                enabled: false
                isPlain: true
                first: index === 0
                last: index === root.shownUses.length - 1
                glyph: modelData.kind
                title: modelData.app || Translations.t[modelData.kind]
                status: modelData.app ? Translations.t[modelData.kind] : ""
            }
        }
    }
}
