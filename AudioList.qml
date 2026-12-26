import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

// Choose where the sound goes to, or comes from.
ListView {
    id: root
    property bool isInput: false
    readonly property var current: isInput ? Pipewire.defaultAudioSource : Pipewire.defaultAudioSink
    readonly property var devices: Pipewire.nodes.values.filter(n => n.audio && !n.isStream && n.isSink !== isInput)
        .sort((a, b) => label(a).localeCompare(label(b)))

    function label(node) {
        return node?.description || node?.nickname || node?.name || "";
    }

    implicitHeight: contentHeight
    clip: true
    spacing: 2
    boundsBehavior: Flickable.StopAtBounds
    model: ScriptModel { values: root.devices }
    delegate: ShellButton {
        required property var modelData
        width: root.width
        maxWidth: root.width
        focusable: true
        text: root.label(modelData)
        textColor: modelData === root.current ? Theme.accent : Theme.text
        onClicked: {
            if (root.isInput) {
                Pipewire.preferredDefaultAudioSource = modelData;
            } else {
                Pipewire.preferredDefaultAudioSink = modelData;
            }
        }
    }
}
