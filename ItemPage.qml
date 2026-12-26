import QtQuick

// Options of one device or network: what it is, connect or disconnect, and forget. Anything else goes below.
Column {
    id: root
    property string glyph: ""
    property string name: ""
    property string status: ""
    property string detail: ""
    property color detailColor: Theme.mutedText
    property bool connected: false
    default property alias rows: extra.data
    signal connectionToggled()
    signal forgotten()

    spacing: 8

    Column {
        width: parent.width
        topPadding: 8
        bottomPadding: 10
        spacing: 4
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 60
            height: 60
            radius: 30
            color: root.connected ? Theme.accent : Theme.surface
            Glyph {
                anchors.centerIn: parent
                size: 28
                name: root.glyph
                color: root.connected ? Theme.background : Theme.text
            }
        }
        Text {
            topPadding: 6
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: root.name
            textFormat: Text.PlainText
            elide: Text.ElideRight
            color: Theme.text
            font { family: Theme.fontFamily; pixelSize: 16; weight: Font.DemiBold }
        }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 6
            Text { text: root.status; color: Theme.mutedText; font { family: Theme.fontFamily; pixelSize: 12 } }
            Text { visible: text !== ""; text: root.detail; color: root.detailColor; font { family: Theme.fontFamily; pixelSize: 12 } }
        }
    }
    Row {
        width: parent.width
        spacing: 8
        PageButton {
            width: (root.width - 8) / 2
            glyph: root.connected ? "close" : "plug"
            label: root.connected ? Translations.t.disconnect : Translations.t.connect
            onClicked: root.connectionToggled()
        }
        PageButton {
            width: (root.width - 8) / 2
            glyph: "trash"
            label: Translations.t.forget
            dangerous: true
            onClicked: root.forgotten()
        }
    }
    Column {
        id: extra
        width: parent.width
        spacing: 2
    }
}
