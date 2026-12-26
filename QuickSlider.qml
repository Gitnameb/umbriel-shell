import QtQuick

// Slider with its icon. Drag it, scroll over it, or use the left and right keys.
Item {
    id: root
    property real value: 0
    property bool dimmed: false
    property alias glyph: icon.glyph
    signal moved(real newValue)
    signal iconClicked()

    function step(steps) {
        moved(Math.max(0, Math.min(1, value + steps * 0.05)));
    }

    implicitWidth: 320
    implicitHeight: 36
    activeFocusOnTab: true
    Keys.onPressed: event => {
        if (event.key === Qt.Key_Left || event.key === Qt.Key_Right) {
            step(event.key === Qt.Key_Right ? 1 : -1);
            event.accepted = true;
        } else {
            KeyNav.handle(root, event, () => root.iconClicked());
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: Theme.radius
        color: "transparent"
        border { width: root.activeFocus ? 2 : 0; color: Theme.accent }
    }
    ShellButton {
        id: icon
        x: 4
        anchors.verticalCenter: parent.verticalCenter
        padding: 5
        textColor: root.dimmed ? Theme.mutedText : Theme.text
        onClicked: root.iconClicked()
    }
    Item {
        id: track
        anchors { left: icon.right; leftMargin: 8; right: label.left; rightMargin: 6 }
        height: parent.height
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width
            height: 6
            radius: 3
            color: Theme.highlight
            Rectangle {
                width: parent.width * root.value
                height: parent.height
                radius: 3
                color: root.dimmed ? Theme.mutedText : Theme.accent
            }
        }
        Rectangle {
            x: (parent.width - width) * root.value
            anchors.verticalCenter: parent.verticalCenter
            width: 16
            height: 16
            radius: 8
            color: root.dimmed ? Theme.mutedText : Theme.text
        }
        MouseArea {
            anchors.fill: parent
            function moveTo(x) {
                root.moved(Math.max(0, Math.min(1, (x - 8) / (width - 16))));
            }
            onPressed: event => moveTo(event.x)
            onPositionChanged: event => moveTo(event.x)
            onWheel: event => root.step(event.angleDelta.y > 0 ? 1 : -1)
        }
    }
    Text {
        id: label
        anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
        width: 36
        horizontalAlignment: Text.AlignRight
        text: `${Math.round(root.value * 100)}%`
        color: Theme.mutedText
        font { family: Theme.fontFamily; pixelSize: 11 }
    }
}
