import QtQuick

// The days of the week as round buttons, several at once.
Row {
    id: root
    // "MO", "TU"...
    property var days: []
    signal toggled(var days)

    spacing: 16
    Repeater {
        // From the first day of the week of the language.
        model: EventWords.week.map((_, i) => EventWords.week[(i + Qt.locale().firstDayOfWeek + 6) % 7])
        Rectangle {
            id: weekday
            required property string modelData
            readonly property bool isOn: root.days.includes(modelData)
            function toggle() {
                root.toggled(EventWords.week.filter(d => d === modelData ? !isOn : root.days.includes(d)));
            }
            width: 36
            height: 36
            radius: 18
            color: isOn ? Theme.accent : mouse.containsMouse ? Theme.raise(Theme.highlight, 1.3) : Theme.highlight
            border { width: activeFocus ? 2 : 0; color: isOn ? Theme.text : Theme.accent }
            activeFocusOnTab: true
            Keys.onPressed: event => KeyNav.handle(weekday, event, () => toggle())
            Text {
                anchors.centerIn: parent
                text: EventWords.texts.initials[EventWords.week.indexOf(weekday.modelData)]
                color: weekday.isOn ? Theme.background : Theme.text
                font { family: Theme.fontFamily; pixelSize: Theme.fontSize }
            }
            MouseArea { id: mouse; anchors.fill: parent; hoverEnabled: true; onClicked: weekday.toggle() }
        }
    }
}
