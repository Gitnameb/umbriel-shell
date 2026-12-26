import QtQuick
import Quickshell.Services.Pipewire

// Volume or microphone: click to mute, scroll to adjust.
ShellButton {
    id: root
    required property var node
    property bool isInput: false
    readonly property var audio: node?.audio ?? null
    readonly property bool muted: audio?.muted ?? false
    readonly property int level: Math.round((audio?.volume ?? 0) * 100)

    PwObjectTracker { objects: [root.node] }
    visible: audio !== null
    glyph: isInput ? (muted ? "microphone-off" : "microphone")
        : muted ? "volume-off" : level === 0 ? "volume-0" : level < 50 ? "volume-1" : "volume-2"
    text: isInput || muted ? "" : `${level}%`
    textColor: muted ? Theme.mutedText : Theme.text
    onClicked: audio.muted = !audio.muted
    scrollable: true
    onScrolled: steps => audio.volume = Math.max(0, Math.min(1, audio.volume + steps * 0.05))

    Tooltip {
        anchorItem: root
        visible: root.hovered
        text: `${root.isInput ? Translations.t.microphone : Translations.t.volume}: ${root.muted ? Translations.t.muted : root.level + "%"}`
    }
}
