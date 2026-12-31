import QtQuick

// Wide tile with a slider: the icon is the switch, when there is something to switch, and the name opens more options.
// Drag the slider, scroll anywhere on the tile, or use the left and right keys. In a page that scrolls, the wheel is for the page, until
// the slider is chosen by pressing it.
Rectangle {
    id: root
    property string glyph: ""
    // An image instead of the glyph, such as the icon of an application.
    property string icon: ""
    property string title: ""
    property real value: 0
    // How much each turn of the wheel or key moves it.
    property real stepSize: 0.05
    property string valueText: `${Math.round(value * 100)}%`
    property bool hasSwitch: false
    property bool active: true
    property bool hasDetails: false
    // Off is not without use: the slider still works.
    property bool worksWhenOff: false
    readonly property bool dimmed: hasSwitch && !active && !worksWhenOff
    signal moved(real newValue)
    signal toggled()
    signal expanded(bool byKeyboard)

    function step(steps) {
        moved(Math.max(0, Math.min(1, value + steps * stepSize)));
    }
    // area is what the wheel was turned on.
    function scroll(event, area) {
        for (let item = parent; item; item = item.parent) {
            if (item.keepsWheel && (!details.activeFocus || item.keepsWheel(area.mapToItem(null, event.x, event.y)))) {
                event.accepted = false;
                return;
            }
        }
        // Touchpads also tell when the fingers touch and leave.
        if (event.angleDelta.y === 0) {
            return;
        }
        step(event.angleDelta.y > 0 ? 1 : -1);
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
            } else {
                root.focusDetails();
            }
        }
        onWheel: event => root.scroll(event, body)
    }
    TileSwitch {
        id: iconSwitch
        x: 7
        anchors.verticalCenter: parent.verticalCenter
        activeFocusOnTab: root.hasSwitch
        glyph: root.glyph
        icon: root.icon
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
    SliderTrack {
        anchors { left: iconSwitch.right; leftMargin: 8; right: parent.right; rightMargin: 12; bottom: parent.bottom; bottomMargin: 5 }
        id: track
        value: root.value
        dimmed: root.dimmed
        // A dot for each step, or for every few of them when they would be too many.
        parts: {
            const steps = Math.round(1 / root.stepSize);
            return steps / ([1, 2, 5, 10].find(n => steps % n === 0 && steps / n <= 20) ?? steps);
        }
        onMoved: newValue => root.moved(Math.min(1, Math.round(newValue / root.stepSize) * root.stepSize))
        onIsPressedChanged: {
            if (isPressed) {
                root.focusDetails();
            }
        }
        onScrolled: event => root.scroll(event, track)
    }
}
