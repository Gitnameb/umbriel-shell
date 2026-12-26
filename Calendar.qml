import QtQuick

// Month calendar, in the system language and with its first day of the week.
Column {
    id: root
    required property date today
    readonly property int cellSize: 36
    readonly property int firstDay: Qt.locale().firstDayOfWeek % 7
    // First day of the month on display.
    property date month: new Date(today.getFullYear(), today.getMonth(), 1)
    readonly property bool isCurrentMonth: month.getFullYear() === today.getFullYear() && month.getMonth() === today.getMonth()

    function move(months) {
        month = new Date(month.getFullYear(), month.getMonth() + months, 1);
    }
    function reset() {
        month = new Date(today.getFullYear(), today.getMonth(), 1);
    }

    width: cellSize * 7
    spacing: 4

    component Label: Text {
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        color: Theme.text
        font { family: Theme.fontFamily; pixelSize: Theme.fontSize }
    }

    Item {
        width: parent.width
        height: 28
        Label {
            x: 10
            height: parent.height
            text: {
                const name = Qt.locale().toString(root.month, "MMMM yyyy");
                return name[0].toUpperCase() + name.slice(1);
            }
            font { pixelSize: 15; weight: Font.DemiBold }
        }
        Row {
            anchors.right: parent.right
            ShellButton { visible: !root.isCurrentMonth; text: Translations.t.today; textColor: Theme.accent; onClicked: root.reset() }
            ShellButton { glyph: "chevron-left"; padding: 5; onClicked: root.move(-1) }
            ShellButton { glyph: "chevron-right"; padding: 5; onClicked: root.move(1) }
        }
    }
    Row {
        Repeater {
            model: 7
            Label {
                required property int index
                width: root.cellSize
                height: 22
                text: Qt.locale().standaloneDayName((root.firstDay + index) % 7, Locale.ShortFormat)
                color: Theme.mutedText
                font.pixelSize: 11
            }
        }
    }
    Grid {
        columns: 7
        // Always six weeks, so the panel keeps its height.
        Repeater {
            model: 42
            Rectangle {
                id: cell
                required property int index
                readonly property date day: {
                    const offset = (root.month.getDay() - root.firstDay + 7) % 7;
                    return new Date(root.month.getFullYear(), root.month.getMonth(), 1 - offset + index);
                }
                readonly property bool isToday: day.toDateString() === root.today.toDateString()
                width: root.cellSize
                height: 32
                radius: Theme.radius
                color: isToday ? Theme.accent : "transparent"
                Label {
                    anchors.fill: parent
                    text: cell.day.getDate()
                    color: cell.isToday ? Theme.background : cell.day.getMonth() === root.month.getMonth() ? Theme.text : Theme.mutedText
                    opacity: cell.isToday || cell.day.getMonth() === root.month.getMonth() ? 1 : 0.5
                    font.weight: cell.isToday ? Font.Bold : Font.Normal
                }
            }
        }
    }
    WheelHandler { acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad; onWheel: event => root.move(event.angleDelta.y > 0 ? -1 : 1) }
}
