import QtQuick

// What is playing, in the bar: its picture pauses it and the rest opens its tab.
Rectangle {
    id: root
    property int maximumWidth: 240
    readonly property bool isPlaying: Music.current?.isPlaying ?? false
    signal clicked()

    visible: Settings.showMusic && Music.current !== null && maximumWidth >= 100
    implicitWidth: Math.min(maximumWidth, cover.width + 8 + Math.max(title.implicitWidth, artist.implicitWidth) + 10)
    implicitHeight: 34
    radius: Theme.radius
    color: mouse.containsMouse || pause.containsMouse ? Theme.highlight : "transparent"

    MouseArea { id: mouse; anchors.fill: parent; hoverEnabled: true; onClicked: root.clicked() }
    Cover {
        id: cover
        // As tall as the button, and with its corners.
        width: root.height
        height: root.height
        radius: root.radius
        source: Music.current?.trackArtUrl ?? ""
        isLive: Music.isLive
        opacity: root.isPlaying || pause.containsMouse ? 1 : 0.5
        Rectangle {
            visible: pause.containsMouse
            anchors.fill: parent
            color: Qt.alpha(Theme.background, 0.6)
            Glyph { anchors.centerIn: parent; size: 18; name: root.isPlaying ? "pause" : "play" }
        }
    }
    MouseArea { id: pause; anchors.fill: cover; hoverEnabled: true; onClicked: Music.toggle() }
    Column {
        anchors { left: cover.right; leftMargin: 8; right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
        Text {
            id: title
            width: parent.width
            text: Music.current?.trackTitle ?? ""
            textFormat: Text.PlainText
            elide: Text.ElideRight
            color: root.isPlaying ? Theme.text : Theme.mutedText
            font { family: Theme.fontFamily; pixelSize: 12; weight: Font.DemiBold }
        }
        Text {
            id: artist
            width: parent.width
            text: Music.artist(Music.current)
            textFormat: Text.PlainText
            elide: Text.ElideRight
            color: Theme.mutedText
            font { family: Theme.fontFamily; pixelSize: 10 }
        }
    }
}
