import QtQuick
import Quickshell

// Calendar, in the system language and with its first day of the week. With Google Calendar, what there is on the chosen day is below.
Item {
    id: root
    readonly property date today: clock.date
    readonly property int firstDay: Qt.locale().firstDayOfWeek % 7
    // First day of the month on display.
    property date month: new Date(today.getFullYear(), today.getMonth(), 1)
    property date chosen: today
    // "month", "year" to choose another month, or "add" for a new event.
    property string view: "month"
    readonly property bool isInside: view !== "month"
    readonly property bool hasEvents: GoogleCalendar.isLinked || GoogleCalendar.synced > 0
    readonly property bool isOnToday: isSameDay(chosen, today) && month.getMonth() === today.getMonth() && month.getFullYear() === today.getFullYear()
    // As a long date is written in the language of the system, without the year.
    readonly property string dayFormat: Qt.locale().dateFormat(Locale.LongFormat).replace(/(,|'?\s*'?de'?)?\s*'?y+.*$/, "")
    signal leaving()
    signal linkRequested()

    onVisibleChanged: {
        if (visible) {
            GoogleCalendar.refresh();
        }
    }

    function isSameDay(a, b) {
        return a.toDateString() === b.toDateString();
    }
    function move(months) {
        if (view === "add") {
            return;
        }
        month = new Date(month.getFullYear(), month.getMonth() + (view === "year" ? 12 * months : months), 1);
        chosen = month.getFullYear() === today.getFullYear() && month.getMonth() === today.getMonth() ? today : month;
    }
    function choose(day) {
        chosen = day;
        month = new Date(day.getFullYear(), day.getMonth(), 1);
    }
    function moveDay(days) {
        if (view === "month") {
            choose(new Date(chosen.getFullYear(), chosen.getMonth(), chosen.getDate() + days));
        }
    }
    function add() {
        if (view === "month" && GoogleCalendar.isLinked) {
            view = "add";
        }
    }
    function back() {
        view = "month";
    }
    function reset() {
        view = "month";
        choose(today);
    }
    function named(date, format) {
        const name = Qt.locale().toString(date, format);
        return name[0].toUpperCase() + name.slice(1);
    }

    SystemClock { id: clock; precision: SystemClock.Hours }

    component Label: Text {
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        color: Theme.text
        font { family: Theme.fontFamily; pixelSize: Theme.fontSize }
    }

    Item {
        id: header
        visible: root.view !== "add"
        width: parent.width
        height: 28
        ShellButton {
            focusable: true
            text: root.view === "year" ? root.month.getFullYear() : root.named(root.month, "MMMM yyyy")
            fontSize: 17
            onClicked: root.view = root.view === "year" ? "month" : "year"
        }
        Row {
            anchors.right: parent.right
            ShellButton { focusable: true; visible: !root.isOnToday; text: Translations.t.today; textColor: Theme.accent; onClicked: root.reset() }
            ShellButton { focusable: true; glyph: "chevron-left"; padding: 5; onClicked: root.move(-1) }
            ShellButton { focusable: true; glyph: "chevron-right"; padding: 5; onClicked: root.move(1) }
        }
    }

    Column {
        id: days
        visible: root.view === "month"
        y: 32
        width: parent.width
        readonly property real cellWidth: width / 7
        readonly property int offset: (root.month.getDay() - root.firstDay + 7) % 7
        // Only the weeks that the month has: the rest is for the events.
        readonly property int weeks: Math.ceil((offset + new Date(root.month.getFullYear(), root.month.getMonth() + 1, 0).getDate()) / 7)
        readonly property real cellHeight: root.hasEvents ? 40 : Math.min(56, (root.height - y - 24 - 58) / weeks)
        spacing: 2
        Row {
            Repeater {
                model: 7
                Label {
                    required property int index
                    width: days.cellWidth
                    height: 22
                    text: Qt.locale().standaloneDayName((root.firstDay + index) % 7, Locale.ShortFormat)
                    color: Theme.mutedText
                    font.pixelSize: 11
                }
            }
        }
        Grid {
            columns: 7
            Repeater {
                model: 42
                Item {
                    id: cell
                    required property int index
                    readonly property date day: new Date(root.month.getFullYear(), root.month.getMonth(), 1 - days.offset + index)
                    readonly property bool isToday: root.isSameDay(day, root.today)
                    readonly property bool isChosen: root.isSameDay(day, root.chosen)
                    readonly property bool isOfMonth: day.getMonth() === root.month.getMonth()
                    // One for each calendar or color, not for each event.
                    readonly property var colors: GoogleCalendar.on(day).map(e => e.color).filter((color, i, all) => all.indexOf(color) === i).slice(0, 3)
                    visible: index < days.weeks * 7
                    width: days.cellWidth
                    height: days.cellHeight
                    Rectangle {
                        anchors.centerIn: parent
                        width: 36
                        height: 36
                        radius: Theme.radius
                        color: cell.isToday ? Theme.accent : cell.isChosen || mouse.containsMouse ? Theme.highlight : "transparent"
                    }
                    Rectangle {
                        visible: cell.isChosen && !cell.isToday
                        anchors.centerIn: parent
                        width: 36
                        height: 36
                        radius: Theme.radius
                        color: "transparent"
                        border { width: 1; color: Theme.accent }
                    }
                    Label {
                        anchors { fill: parent; bottomMargin: cell.colors.length > 0 ? 6 : 0 }
                        text: cell.day.getDate()
                        color: cell.isToday ? Theme.background : cell.isOfMonth ? Theme.text : Theme.mutedText
                        opacity: cell.isToday || cell.isOfMonth ? 1 : 0.5
                        font.weight: cell.isToday ? Font.Bold : Font.Normal
                    }
                    Row {
                        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 6 }
                        spacing: 3
                        opacity: cell.isOfMonth ? 1 : 0.5
                        Repeater {
                            model: cell.colors
                            Rectangle {
                                required property string modelData
                                width: 5
                                height: 5
                                radius: 2.5
                                color: cell.isToday ? Theme.background : modelData
                            }
                        }
                    }
                    MouseArea {
                        id: mouse
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: root.choose(cell.day)
                        onDoubleClicked: root.add()
                    }
                }
            }
        }
        WheelHandler { acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad; onWheel: event => root.move(event.angleDelta.y > 0 ? -1 : 1) }
    }

    Grid {
        visible: root.view === "year"
        y: 44
        width: parent.width
        columns: 3
        Repeater {
            model: 12
            Item {
                id: monthCell
                required property int index
                readonly property bool isCurrent: index === root.today.getMonth() && root.month.getFullYear() === root.today.getFullYear()
                width: parent.width / 3
                height: 56
                Rectangle {
                    anchors { fill: parent; margins: 4 }
                    radius: Theme.radius
                    color: monthCell.isCurrent ? Theme.accent : monthMouse.containsMouse ? Theme.highlight : Theme.surface
                    Label {
                        anchors.fill: parent
                        text: root.named(new Date(2000, monthCell.index, 1), "MMMM")
                        color: monthCell.isCurrent ? Theme.background : Theme.text
                    }
                }
                MouseArea {
                    id: monthMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: {
                        root.month = new Date(root.month.getFullYear(), monthCell.index, 1);
                        root.move(0);
                        root.view = "month";
                    }
                }
            }
        }
        WheelHandler { acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad; onWheel: event => root.move(event.angleDelta.y > 0 ? -1 : 1) }
    }

    DayEvents {
        visible: root.view === "month" && root.hasEvents
        anchors { top: days.bottom; topMargin: 8; bottom: parent.bottom; left: parent.left; right: parent.right }
        day: root.chosen
        isToday: root.isSameDay(root.chosen, root.today)
        title: root.named(root.chosen, dayFormat)
        onAddRequested: root.add()
        onLinkRequested: root.linkRequested()
        onLeaving: root.leaving()
    }
    ListRow {
        visible: root.view === "month" && !root.hasEvents
        anchors { bottom: parent.bottom; left: parent.left; right: parent.right }
        glyph: "calendar"
        title: Translations.t.googleCalendar.linkCalendar
        status: Translations.t.googleCalendar.about
        endGlyph: "chevron-right"
        onClicked: root.linkRequested()
    }

    // It starts empty each time.
    Loader {
        active: root.view === "add"
        anchors.fill: parent
        sourceComponent: EventForm {
            day: root.chosen
            title: root.named(root.chosen, dayFormat)
            onBack: root.back()
        }
    }
}
