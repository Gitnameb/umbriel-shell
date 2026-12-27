import QtQuick
import Quickshell.Widgets

// Picture of what is playing, or a note without one.
ClippingRectangle {
    id: root
    property string source: ""
    color: Theme.highlight
    Glyph {
        visible: picture.status !== Image.Ready
        anchors.centerIn: parent
        size: Math.round(root.height * 0.45)
        name: "music"
        color: Theme.mutedText
    }
    Image {
        id: picture
        anchors.fill: parent
        source: root.source
        sourceSize: Qt.size(root.width * 2, root.height * 2)
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
    }
}
