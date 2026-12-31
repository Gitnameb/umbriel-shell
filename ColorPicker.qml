import QtQuick

// Any color: with the pointer, the arrows or its code.
Rectangle {
    id: root
    // As "#rrggbb".
    property string value: "#6594fa"
    // Under the code, if there is something to tell.
    property string note: ""
    // Nothing follows it in its group.
    property bool isLast: false
    signal picked(string value)

    // Kept here, as grays and black say nothing of their hue.
    property real hue: 0
    property real saturation: 0
    property real brightness: 1
    readonly property string own: Qt.hsva(hue, saturation, brightness, 1).toString()

    function load() {
        if (value === own) {
            return;
        }
        const color = Qt.color(value);
        if (color.hsvHue >= 0) {
            hue = color.hsvHue;
        }
        saturation = color.hsvSaturation;
        brightness = color.hsvValue;
    }
    function set(newHue, newSaturation, newBrightness) {
        const limited = v => Math.max(0, Math.min(1, v));
        hue = limited(newHue);
        saturation = limited(newSaturation);
        brightness = limited(newBrightness);
        picked(own);
    }
    function write(text, isFinished) {
        const digits = text.trim().replace(/^#/, "").toLowerCase();
        const isShort = isFinished && /^[0-9a-f]{3}$/.test(digits);
        code.isValid = isShort || /^[0-9a-f]{6}$/.test(digits) || !isFinished;
        if (isShort || /^[0-9a-f]{6}$/.test(digits)) {
            picked(`#${isShort ? digits.replace(/./g, "$&$&") : digits}`);
        }
    }
    onValueChanged: {
        load();
        if (!code.isEditing) {
            code.text = value;
            code.isValid = true;
        }
    }
    Component.onCompleted: {
        load();
        code.text = value;
    }

    height: column.height + 24
    color: Theme.surface
    radius: 4
    bottomLeftRadius: isLast ? 14 : 4
    bottomRightRadius: bottomLeftRadius

    component Handle: Rectangle {
        width: 18
        height: 18
        radius: 9
        border { width: 3; color: "white" }
        Rectangle { anchors { fill: parent; margins: -1 } radius: 10; color: "transparent"; border { width: 1; color: Qt.rgba(0, 0, 0, 0.45) } }
    }
    component Drag: MouseArea {
        signal moved(real x, real y)
        anchors.fill: parent
        // The page does not move with it.
        preventStealing: true
        onPressed: event => {
            parent.forceActiveFocus();
            moved(event.x / width, event.y / height);
        }
        onPositionChanged: event => moved(event.x / width, event.y / height)
    }

    Column {
        id: column
        x: 16
        y: 12
        width: parent.width - 32
        spacing: 12
        // Paler to the left and darker to the bottom.
        Rectangle {
            id: area
            width: parent.width
            height: 100
            radius: 10
            color: Qt.hsva(root.hue, 1, 1, 1)
            activeFocusOnTab: true
            Keys.onLeftPressed: root.set(root.hue, root.saturation - 0.02, root.brightness)
            Keys.onRightPressed: root.set(root.hue, root.saturation + 0.02, root.brightness)
            Keys.onUpPressed: root.set(root.hue, root.saturation, root.brightness + 0.02)
            Keys.onDownPressed: root.set(root.hue, root.saturation, root.brightness - 0.02)
            Rectangle {
                anchors.fill: parent
                radius: parent.radius
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0; color: "white" }
                    GradientStop { position: 1; color: Qt.rgba(1, 1, 1, 0) }
                }
            }
            Rectangle {
                anchors.fill: parent
                radius: parent.radius
                gradient: Gradient {
                    GradientStop { position: 0; color: "transparent" }
                    GradientStop { position: 1; color: "black" }
                }
            }
            Rectangle { visible: area.activeFocus; anchors { fill: parent; margins: -3 } radius: 13; color: "transparent"; border { width: 2; color: Theme.text } }
            Handle { x: root.saturation * area.width - 9; y: (1 - root.brightness) * area.height - 9; color: root.own }
            Drag { onMoved: (x, y) => root.set(root.hue, x, 1 - y) }
        }
        Rectangle {
            id: strip
            width: parent.width
            height: 14
            radius: 7
            activeFocusOnTab: true
            Keys.onLeftPressed: root.set(root.hue - 0.01, root.saturation, root.brightness)
            Keys.onRightPressed: root.set(root.hue + 0.01, root.saturation, root.brightness)
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: "#ff0000" }
                GradientStop { position: 1 / 6; color: "#ffff00" }
                GradientStop { position: 2 / 6; color: "#00ff00" }
                GradientStop { position: 3 / 6; color: "#00ffff" }
                GradientStop { position: 4 / 6; color: "#0000ff" }
                GradientStop { position: 5 / 6; color: "#ff00ff" }
                GradientStop { position: 1; color: "#ff0000" }
            }
            Rectangle { visible: strip.activeFocus; anchors { fill: parent; margins: -3 } radius: 10; color: "transparent"; border { width: 2; color: Theme.text } }
            Handle { x: root.hue * strip.width - 9; y: -2; color: Qt.hsva(root.hue, 1, 1, 1) }
            Drag { anchors.margins: -4; onMoved: x => root.set(x, root.saturation, root.brightness) }
        }
        Item {
            width: parent.width
            height: 36
            FormField {
                id: code
                property bool isEditing: false
                width: 150
                height: parent.height
                first: true
                last: true
                color: Theme.highlight
                border.color: isValid ? Theme.accent : Theme.warning
                placeholder: "#rrggbb"
                maximumLength: 7
                selectsAll: true
                // What was left half written goes back.
                onIsWritingChanged: {
                    if (!isWriting) {
                        text = root.value;
                        isValid = true;
                    }
                }
                onEdited: text => {
                    isEditing = true;
                    root.write(text, false);
                    isEditing = false;
                }
                onAccepted: root.write(text, true)
                Rectangle { x: 13; anchors.verticalCenter: parent.verticalCenter; width: 20; height: 20; radius: 10; color: root.value }
            }
            Text {
                anchors { left: code.right; leftMargin: 14; right: parent.right; verticalCenter: parent.verticalCenter }
                text: root.note
                wrapMode: Text.Wrap
                color: Theme.mutedText
                font { family: Theme.fontFamily; pixelSize: 11 }
            }
        }
    }
}
