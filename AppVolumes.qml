import QtQuick
import Quickshell

// Volume of each application that is playing something.
Column {
    id: root
    readonly property var playing: AppSounds.playing
    // Some applications close their sound when paused: they stay for a moment, for the list not to jump.
    property var shown: []
    onPlayingChanged: {
        const news = playing.filter(app => !shown.some(s => s.id === app.id));
        if (news.length > 0) {
            shown = [...shown, ...news.map(app => ({ id: app.id, name: app.name, icon: app.icon }))].sort((a, b) => a.name.localeCompare(b.name));
        }
        if (playing.length < shown.length) {
            leaving.restart();
        }
    }
    Timer {
        id: leaving
        interval: 5000
        onTriggered: root.shown = root.shown.filter(s => root.playing.some(app => app.id === s.id))
    }

    spacing: 4

    Caption { text: Translations.t.applications }
    Repeater {
        model: ScriptModel { values: root.shown; objectProp: "id" }
        QuickSlider {
            id: slider
            required property var modelData
            readonly property var app: AppSounds.find(modelData.id)
            readonly property real level: AppSounds.volume(app)
            property real lastLevel: 0
            onLevelChanged: {
                if (app !== null) {
                    lastLevel = level;
                }
            }

            width: root.width
            enabled: app !== null
            opacity: enabled ? 1 : 0.5
            icon: modelData.icon
            title: modelData.name
            hasSwitch: true
            active: !AppSounds.isMuted(app)
            value: enabled ? level : lastLevel
            valueText: active ? `${Math.round(value * 100)}%` : Translations.t.muted
            stepSize: Sound.stepSize
            onMoved: newValue => AppSounds.setVolume(app, newValue)
            onToggled: AppSounds.toggleMuted(app)
        }
    }
}
