import QtQuick
import Quickshell.Services.Pipewire

// Volume: click to mute, scroll to adjust.
ShellButton {
    id: root
    readonly property var audio: Pipewire.defaultAudioSink?.audio ?? null
    readonly property bool muted: audio?.muted ?? false
    readonly property int level: Math.round((audio?.volume ?? 0) * 100)

    PwObjectTracker { objects: [Pipewire.defaultAudioSink] }
    visible: audio !== null
    glyph: muted ? "volume-off" : level === 0 ? "volume-0" : level < 50 ? "volume-1" : "volume-2"
    text: muted ? "" : `${level}%`
    textColor: muted ? Theme.mutedText : Theme.text
    onClicked: audio.muted = !audio.muted
    scrollable: true
    onScrolled: steps => audio.volume = Math.max(0, Math.min(1, audio.volume + steps * 0.05))

    Tooltip {
        anchorItem: root
        visible: root.hovered
        text: `${Translations.t.volume}: ${root.muted ? Translations.t.muted : root.level + "%"}`
    }
}
