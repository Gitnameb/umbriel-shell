import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

// Choose where the sound goes to, or comes from.
Column {
    id: root
    property bool isInput: false
    readonly property var current: isInput ? Pipewire.defaultAudioSource : Pipewire.defaultAudioSink
    readonly property var devices: Pipewire.nodes.values.filter(n => n.audio && !n.isStream && n.isSink !== isInput)
        .sort((a, b) => label(a).localeCompare(label(b)))

    function label(node) {
        return node?.description || node?.nickname || node?.name || "";
    }

    spacing: 2

    Repeater {
        model: ScriptModel { values: root.devices }
        ListRow {
            required property var modelData
            required property int index
            width: root.width
            first: index === 0
            last: index === root.devices.length - 1
            glyph: root.isInput ? "microphone" : "speaker"
            title: root.label(modelData)
            active: modelData === root.current
            endGlyph: active ? "check" : ""
            onClicked: {
                if (root.isInput) {
                    Pipewire.preferredDefaultAudioSource = modelData;
                } else {
                    Pipewire.preferredDefaultAudioSink = modelData;
                }
            }
        }
    }
}
