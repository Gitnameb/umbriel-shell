import QtQuick

// Wide tile with a slider: the icon is the switch, when there is something to switch, and the name opens more options.
// Drag the slider, scroll anywhere on the tile, or use the left and right keys.
Rectangle {
    id: root
    property string glyph: ""
    property string title: ""
    property real value: 0
    // How much each turn of the wheel or key moves it.
    property real stepSize: 0.05
    property string valueText: `${Math.round(value * 100)}%`
    property bool hasSwitch: false
    property bool active: true
    property bool hasDetails: false
    readonly property bool dimmed: hasSwitch && !active
    signal moved(real newValue)
    signal toggled()
    signal expanded(bool byKeyboard)

    function step(steps) {
        moved(Math.max(0, Math.min(1, value + steps * stepSize)));
    }
    function focusDetails() {
        details.forceActiveFocus();
    }

    implicitWidth: 320
    implicitHeight: 60
    radius: 14
    color: root.hasDetails && body.containsMouse ? Theme.highlight : Theme.surface

    MouseArea {
        id: body
        anchors.fill: parent
        hoverEnabled: true
        onClicked: {
            if (root.hasDetails) {
                root.expanded(false);
            }
        }
        onWheel: event => root.step(event.angleDelta.y > 0 ? 1 : -1)
    }
    TileSwitch {
        id: iconSwitch
        x: 7
        anchors.verticalCenter: parent.verticalCenter
        activeFocusOnTab: root.hasSwitch
        glyph: root.glyph
        isSwitch: root.hasSwitch
        active: root.active && root.hasSwitch
        onToggled: root.toggled()
    }
    Text {
        anchors { left: iconSwitch.right; leftMargin: 8; right: percentage.left; rightMargin: 8 }
        y: 10
        text: root.title
        textFormat: Text.PlainText
        elide: Text.ElideRight
        color: root.dimmed ? Theme.mutedText : Theme.text
        font { family: Theme.fontFamily; pixelSize: Theme.fontSize; weight: Font.DemiBold }
    }
    Text {
        id: percentage
        anchors { right: parent.right; rightMargin: 12 }
        y: 12
        text: root.valueText
        color: Theme.mutedText
        font { family: Theme.fontFamily; pixelSize: 11 }
    }
    // Before the slider, which stays above it for the mouse.
    Rectangle {
        id: details
        anchors.fill: parent
        radius: root.radius
        color: "transparent"
        border { width: activeFocus ? 2 : 0; color: Theme.accent }
        activeFocusOnTab: true
        Keys.onPressed: event => {
            if (event.key === Qt.Key_Left || event.key === Qt.Key_Right) {
                root.step(event.key === Qt.Key_Right ? 1 : -1);
                event.accepted = true;
            } else {
                KeyNav.handle(details, event, () => {
                    if (root.hasDetails) {
                        root.expanded(true);
                    }
                });
            }
        }
    }
    Item {
        id: track
        anchors { left: iconSwitch.right; leftMargin: 8; right: parent.right; rightMargin: 12; bottom: parent.bottom; bottomMargin: 5 }
        height: 24
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width
            height: 6
            radius: 3
            color: Qt.lighter(Theme.highlight, 1.2)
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
}
