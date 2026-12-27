import QtQuick
import Quickshell.Services.Pipewire

// Volume, and next to it whatever is listening or watching: microphone, camera, screen or location. Scroll to adjust the volume
// and middle click to mute it.
ShellButton {
    id: root
    readonly property var audio: Pipewire.defaultAudioSink?.audio ?? null
    readonly property bool isMuted: audio?.muted ?? false
    readonly property int level: Math.round((audio?.volume ?? 0) * 100)
    readonly property bool isMicrophoneMuted: Pipewire.defaultAudioSource?.audio?.muted ?? false
    readonly property string volumeGlyph: isMuted ? "volume-off" : level === 0 ? "volume-0" : level < 50 ? "volume-1" : "volume-2"

    function describe(kind) {
        const apps = InUse.uses.filter(u => u.kind === kind && u.app).map(u => u.app).join(", ");
        return apps ? `${Translations.t[kind]}: ${apps}` : Translations.t[kind];
    }

    PwObjectTracker { objects: [Pipewire.defaultAudioSink, Pipewire.defaultAudioSource] }
    visible: glyphs.length > 0
    glyphs: [
        ...InUse.used.map(kind => ({ name: kind === "microphone" && isMicrophoneMuted ? "microphone-off" : kind, color: Theme.inUse })),
        ...(audio ? [{ name: volumeGlyph, color: isMuted ? Theme.mutedText : Theme.text }] : [])
    ]
    active: menu.visible
    buttons: Qt.LeftButton | Qt.MiddleButton
    onClicked: event => {
        if (event.button === Qt.LeftButton) {
            Menus.toggle(menu);
        } else if (audio) {
            audio.muted = !isMuted;
        }
    }
    scrollable: audio !== null
    onScrolled: steps => audio.volume = Math.max(0, Math.min(1, audio.volume + steps * 0.05))

    Tooltip {
        anchorItem: root
        visible: root.hovered && !menu.visible
        text: [...InUse.used.map(root.describe), root.audio ? `${Translations.t.volume}: ${root.isMuted ? Translations.t.muted : root.level + "%"}` : ""]
            .filter(text => text).join(" · ")
    }
    BarMenu {
        id: menu
        anchorItem: root
        PageHeader { width: 300; title: Translations.t.sound }
        AudioSlider { width: 300; onExpanded: Menus.openPage("output") }
        Item { visible: microphone.visible; width: 1; height: 4 }
        AudioSlider { id: microphone; width: 300; isInput: true; onExpanded: Menus.openPage("input") }
        Caption { visible: InUse.uses.length > 0; topPadding: 10; text: Translations.t.inUse }
        Repeater {
            model: InUse.uses
            ListRow {
                required property var modelData
                required property int index
                width: 300
                enabled: false
                isPlain: true
                first: index === 0
                last: index === InUse.uses.length - 1
                glyph: modelData.kind
                title: modelData.app || Translations.t[modelData.kind]
                status: modelData.app ? Translations.t[modelData.kind] : ""
            }
        }
    }
}
