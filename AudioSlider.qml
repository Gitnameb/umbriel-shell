import QtQuick
import Quickshell.Services.Pipewire

// Volume of the sound output or input in use: its icon mutes it.
QuickSlider {
    id: root
    property bool isInput: false
    // Without a microphone the default source is what an output plays.
    readonly property var node: !isInput ? Pipewire.defaultAudioSink : Pipewire.defaultAudioSource?.isSink ? null : Pipewire.defaultAudioSource
    readonly property var audio: node?.audio ?? null

    PwObjectTracker { objects: [root.node] }
    visible: audio !== null
    glyph: isInput ? Sound.microphoneGlyph(audio) : Sound.volumeGlyph(audio)
    title: node?.description || node?.nickname || ""
    hasSwitch: true
    active: !(audio?.muted ?? false)
    hasDetails: true
    value: Math.min(1, audio?.volume ?? 0)
    stepSize: Sound.stepSize
    onMoved: newValue => audio.volume = newValue
    onToggled: audio.muted = !audio.muted
}
