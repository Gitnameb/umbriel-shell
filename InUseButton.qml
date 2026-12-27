import QtQuick
import Quickshell.Services.Pipewire

// Appears while a program uses the microphone, a camera, the screen or the location; its menu tells which one.
ShellButton {
    id: root
    readonly property var microphone: Pipewire.defaultAudioSource?.audio ?? null
    readonly property bool isMuted: microphone?.muted ?? false

    function glyphOf(kind) {
        return kind === "microphone" && isMuted ? "microphone-off" : kind;
    }

    visible: InUse.uses.length > 0
    onVisibleChanged: {
        if (!visible) {
            menu.visible = false;
        }
    }
    color: hovered || menu.visible ? Qt.lighter(Theme.inUse, 1.12) : Theme.inUse
    glyphs: InUse.used.map(kind => ({ name: glyphOf(kind), color: Theme.background }))
    onClicked: Menus.toggle(menu)

    PwObjectTracker { objects: [Pipewire.defaultAudioSource] }
    Tooltip {
        anchorItem: root
        visible: root.hovered && !menu.visible
        text: InUse.used.map(kind => {
            const apps = InUse.uses.filter(u => u.kind === kind && u.app).map(u => u.app).join(", ");
            return apps ? `${Translations.t[kind]}: ${apps}` : Translations.t[kind];
        }).join(" · ")
    }
    BarMenu {
        id: menu
        anchorItem: root
        PageHeader { width: 280; title: Translations.t.inUse }
        Repeater {
            model: InUse.uses
            ListRow {
                required property var modelData
                required property int index
                width: 280
                enabled: false
                isPlain: true
                first: index === 0
                last: index === InUse.uses.length - 1
                glyph: modelData.kind
                title: modelData.app || Translations.t[modelData.kind]
                status: modelData.app ? Translations.t[modelData.kind] : ""
            }
        }
        Item { visible: silence.visible; width: 1; height: 6 }
        ListRow {
            id: silence
            visible: root.microphone !== null && InUse.used.includes("microphone")
            width: 280
            glyph: "microphone-off"
            title: Translations.t.muteMicrophone
            hasSwitch: true
            checked: root.isMuted
            onClicked: root.microphone.muted = !root.isMuted
        }
    }
}
