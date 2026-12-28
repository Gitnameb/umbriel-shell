import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

// Volume of each application that is playing something. WirePlumber remembers them. Only exists while its page is open.
Column {
    id: root
    // Everything that applications play. What passes on the sound of others, such as Easy Effects, is told by its properties.
    readonly property var streams: Pipewire.nodes.values.filter(n => (n.type & PwNodeType.AudioOutStream) === PwNodeType.AudioOutStream && n.audio)
    // Its properties are only known while tracked.
    PwObjectTracker { objects: root.streams }
    // [{ id, name, icon, nodes }]
    readonly property var playing: {
        const apps = [];
        for (const node of streams) {
            if (!node.ready || Sound.isPassedOn(node)) {
                continue;
            }
            const app = Sound.appOf(node.properties);
            const known = apps.find(a => a.id === app.id);
            if (known) {
                known.nodes.push(node);
            } else {
                apps.push(Object.assign({ nodes: [node] }, app));
            }
        }
        return apps;
    }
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
            readonly property var nodes: root.playing.find(app => app.id === modelData.id)?.nodes ?? []
            // Two sounds of the same application move together; the louder one is told.
            readonly property real level: Math.min(1, Math.max(0, ...nodes.map(n => n.audio?.volume ?? 0)))
            property real lastLevel: 0
            onLevelChanged: {
                if (nodes.length > 0) {
                    lastLevel = level;
                }
            }

            width: root.width
            enabled: nodes.length > 0
            opacity: enabled ? 1 : 0.5
            icon: modelData.icon
            title: modelData.name
            hasSwitch: true
            active: nodes.length === 0 || nodes.some(n => !n.audio?.muted)
            value: enabled ? level : lastLevel
            valueText: active ? `${Math.round(value * 100)}%` : Translations.t.muted
            stepSize: Sound.stepSize
            onMoved: newValue => nodes.forEach(n => n.audio.volume = newValue)
            onToggled: {
                const muted = active;
                nodes.forEach(n => n.audio.muted = muted);
            }
        }
    }
}
