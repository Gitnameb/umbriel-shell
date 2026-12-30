import QtQuick

// A number between two arrows, that can also be written.
Row {
    id: root
    property int value: 1
    property int from: 1
    property int to: 99
    signal changed(int value)

    spacing: 2
    function step(by) {
        const next = Math.max(from, Math.min(to, value + by));
        if (next !== value) {
            changed(next);
        }
    }
    IconButton { glyph: "chevron-left"; activeFocusOnTab: false; onClicked: root.step(-1) }
    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: 40
        height: 30
        radius: 8
        color: Theme.highlight
        border { width: input.activeFocus ? 2 : 0; color: Theme.accent }
        TextInput {
            id: input
            anchors.fill: parent
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            activeFocusOnTab: true
            selectByMouse: true
            maximumLength: 3
            validator: RegularExpressionValidator { regularExpression: /\d*/ }
            color: Theme.text
            font { family: Theme.fontFamily; pixelSize: Theme.fontSize }
            onActiveFocusChanged: activeFocus ? selectAll() : text = root.value
            onTextEdited: {
                const number = Number(text);
                if (number >= root.from && number <= root.to) {
                    root.changed(number);
                }
            }
            Keys.onUpPressed: root.step(1)
            Keys.onDownPressed: root.step(-1)
        }
        Binding { target: input; property: "text"; value: root.value; when: !input.activeFocus || Number(input.text) !== root.value && input.text !== "" }
    }
    IconButton { glyph: "chevron-right"; activeFocusOnTab: false; onClicked: root.step(1) }
}
