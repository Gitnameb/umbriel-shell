import QtQuick

// Picture of a notification. The ones of the shell itself have one of its icons; the rest, their image or that of their application.
Item {
    id: root
    property string glyph: ""
    property string source: ""

    visible: glyph !== "" || (source !== "" && image.status !== Image.Error)
    width: 32
    height: 32
    Rectangle {
        visible: root.glyph !== ""
        anchors.fill: parent
        radius: 10
        color: Theme.highlight
        Glyph { anchors.centerIn: parent; size: 20; name: root.glyph; color: Theme.accentText }
    }
    Image {
        id: image
        anchors.fill: parent
        sourceSize: Qt.size(64, 64)
        fillMode: Image.PreserveAspectFit
        source: root.glyph === "" ? root.source : ""
    }
}
