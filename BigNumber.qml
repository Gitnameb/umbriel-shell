import QtQuick

// Two big digits to write, or to change with the wheel and the arrows. After the second one, the keyboard goes on to the next.
Rectangle {
    id: root
    property int value: 0
    property int to: 59
    property bool isLast: false
    // Without a box until it is used, for inside the ring of the timer.
    property bool isBare: false
    property alias size: input.font.pixelSize
    signal changed(int value)
    signal accepted()

    width: 92
    height: 72
    radius: 14
    color: isBare && !input.activeFocus && !pointer.hovered ? "transparent" : Theme.highlight
    border { width: input.activeFocus ? 2 : 0; color: Theme.accent }
    function focusField() {
        input.forceActiveFocus();
    }
    function step(by) {
        changed((value + by + to + 1) % (to + 1));
        if (input.activeFocus) {
            input.selectAll();
        }
    }
    function shown() {
        return String(value).padStart(2, "0");
    }
    onValueChanged: {
        if (!input.isTyping) {
            input.text = shown();
        }
    }
    Component.onCompleted: input.text = shown()
    TextInput {
        id: input
        property bool isTyping: false
        anchors.fill: parent
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        activeFocusOnTab: true
        selectByMouse: true
        maximumLength: 2
        validator: RegularExpressionValidator { regularExpression: /\d*/ }
        color: Theme.text
        selectionColor: Theme.accent
        selectedTextColor: Theme.background
        font { family: Theme.fontFamily; pixelSize: 44; weight: Font.DemiBold }
        onActiveFocusChanged: {
            if (activeFocus) {
                selectAll();
            } else {
                deselect();
                text = root.shown();
            }
        }
        onTextEdited: {
            const number = Number(text);
            // Neither 27 hours nor 80 minutes: the second digit is not taken.
            if (number > root.to) {
                text = text[0];
                return;
            }
            isTyping = true;
            root.changed(number);
            isTyping = false;
            if (text.length === 2 && !root.isLast) {
                nextItemInFocusChain(true).forceActiveFocus();
            }
        }
        onAccepted: root.accepted()
        Keys.onUpPressed: root.step(1)
        Keys.onDownPressed: root.step(-1)
    }
    HoverHandler { id: pointer }
    WheelHandler {
        // Qt does not always tell the mouse from the touchpad.
        acceptedDevices: PointerDevice.AllDevices
        // A touchpad sends many small steps.
        property real turned: 0
        onWheel: event => {
            turned += event.angleDelta.y;
            const steps = Math.trunc(turned / 120);
            if (steps !== 0) {
                turned -= steps * 120;
                root.step(steps);
            }
        }
    }
}
