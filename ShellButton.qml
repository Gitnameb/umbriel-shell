import QtQuick

// Common clickable element of the bar and the menus.
Rectangle {
    id: root
    property string text: ""
    property string icon: ""
    // Dot on the icon.
    property bool dot: false
    // One of the icons in Glyph.qml, in the text color.
    property string glyph: ""
    // Several of them, each with its color: [{ name, color }].
    property var glyphs: []
    // Two short lines, one above the other, such as a number and its unit. They always take the same space.
    property var lines: []
    property bool active: false
    // The keys that do the same: on the other side, only while it is pointed at. For the options of a menu.
    property string shortcut: ""
    // On the other side, quieter.
    property string endGlyph: ""
    property color textColor: Theme.text
    property int fontSize: Theme.fontSize
    property int maxWidth: 220
    property int padding: 8
    property int iconSize: 18
    // Smaller, in the same space.
    property real iconScale: 1
    property alias buttons: mouse.acceptedButtons
    // Whether it uses the wheel. Otherwise the wheel goes to the list the button is in.
    property bool scrollable: false
    // Whether Tab and the arrow keys can reach it.
    property bool focusable: false
    readonly property bool hovered: mouse.containsMouse
    signal clicked(var event)
    signal scrolled(int steps)

    implicitHeight: 28
    implicitWidth: Math.min(maxWidth, row.implicitWidth + 2 * padding)
    radius: Theme.radius
    color: active || mouse.containsMouse ? Theme.highlight : "transparent"
    border { width: activeFocus ? 2 : 0; color: Theme.accent }
    activeFocusOnTab: focusable && enabled
    Keys.onPressed: event => KeyNav.handle(root, event, () => root.clicked({ button: Qt.LeftButton }))

    Row {
        id: row
        anchors.verticalCenter: parent.verticalCenter
        x: root.padding
        spacing: 7
        Image {
            visible: root.icon !== ""
            anchors.verticalCenter: parent.verticalCenter
            source: root.icon
            width: root.iconSize
            height: root.iconSize
            sourceSize: Qt.size(2 * root.iconSize, 2 * root.iconSize)
            NotificationDot {
                visible: root.dot
                anchors { top: parent.top; right: parent.right; margins: -3 }
            }
        }
        Glyph {
            visible: root.glyph !== ""
            anchors.verticalCenter: parent.verticalCenter
            name: root.glyph
            size: root.iconSize
            color: root.textColor
            scale: root.iconScale
        }
        Repeater {
            model: root.glyphs
            Glyph {
                required property var modelData
                anchors.verticalCenter: parent.verticalCenter
                name: modelData.name
                color: modelData.color
            }
        }
        Column {
            visible: root.lines.length > 0
            anchors.verticalCenter: parent.verticalCenter
            width: 22
            Repeater {
                model: root.lines
                Text {
                    required property string modelData
                    required property int index
                    width: parent.width
                    height: index === 0 ? 10 : 9
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    text: modelData
                    color: index === 0 ? root.textColor : Theme.mutedText
                    font { family: Theme.fontFamily; pixelSize: index === 0 ? 10 : 8; weight: index === 0 ? Font.DemiBold : Font.Normal }
                }
            }
        }
        Text {
            visible: root.text !== ""
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, root.maxWidth - (root.icon !== "" || root.glyph !== "" ? 41 : 16) - (keys.visible ? keys.width + 8 : 0) - (root.endGlyph !== "" ? 26 : 0))
            text: root.text
            textFormat: Text.PlainText
            elide: Text.ElideRight
            color: root.textColor
            font.family: Theme.fontFamily
            font.pixelSize: root.fontSize
        }
    }
    Glyph {
        visible: root.endGlyph !== ""
        anchors { right: parent.right; rightMargin: root.padding; verticalCenter: parent.verticalCenter }
        name: root.endGlyph
        color: Theme.mutedText
        scale: 0.85
    }
    Text {
        id: keys
        visible: root.shortcut !== "" && (mouse.containsMouse || root.activeFocus)
        anchors { right: parent.right; rightMargin: root.padding; verticalCenter: parent.verticalCenter }
        text: root.shortcut
        color: Theme.mutedText
        font { family: Theme.fontFamily; pixelSize: Theme.fontSize }
    }
    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        onClicked: event => root.clicked(event)
        onWheel: event => {
            event.accepted = root.scrollable;
            if (root.scrollable) {
                root.scrolled(event.angleDelta.y > 0 ? 1 : -1);
            }
        }
    }
}
