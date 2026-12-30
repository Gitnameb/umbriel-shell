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
    // "month", "year" to choose another month, or "add" for a new event, or one that is changed.
    property string view: "month"
    property var editing: null
    readonly property bool isInside: view !== "month"
    readonly property bool hasEvents: GoogleCalendar.isLinked || GoogleCalendar.synced > 0
    readonly property bool isOnThisMonth: month.getMonth() === today.getMonth() && month.getFullYear() === today.getFullYear()
    readonly property bool isOnToday: isSameDay(chosen, today) && isOnThisMonth
    // Where the line of the launcher is: the month goes to its left and the events to its right. With 0 there is no line, and they go below.
    property real splitAt: 0
    readonly property bool isSplit: splitAt > 0
    readonly property real monthWidth: isSplit ? splitAt - 10 : width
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
        // With the month next to the new event, it can still be moved to another day.
        if (view === "add" && !isSplit) {
            return;
        }
        month = new Date(month.getFullYear(), month.getMonth() + (view === "year" ? 12 * months : months), 1);
        if (view === "add") {
            return;
        }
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
            editing = null;
            view = "add";
        }
    }
    function edit(event) {
        choose(GoogleCalendar.date(event.start.slice(0, 10)));
        editing = event;
        view = "add";
    }
    // From the pages of the event, first to it.
    function back() {
        if (view === "add" && form.item?.goBack()) {
            return;
        }
        // Where the event ended up.
        if (view === "add" && form.item?.wasSent) {
            choose(GoogleCalendar.date(form.item.draft.start));
        }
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
        visible: root.view !== "add" || root.isSplit
        width: root.monthWidth
        height: 28
        ShellButton {
            focusable: true
            text: root.view === "year" ? root.month.getFullYear() : root.named(root.month, "MMMM yyyy")
            fontSize: 17
            // It would lose what is written.
            enabled: root.view !== "add"
            onClicked: root.view = root.view === "year" ? "month" : "year"
        }
        Row {
            anchors.right: parent.right
            ShellButton { focusable: true; visible: !(root.view === "add" ? root.isOnThisMonth : root.isOnToday); text: Translations.t.today; textColor: Theme.accentText; onClicked: root.view === "add" ? root.month = new Date(root.today.getFullYear(), root.today.getMonth(), 1) : root.reset() }
            ShellButton { focusable: true; glyph: "chevron-left"; padding: 5; onClicked: root.move(-1) }
            ShellButton { focusable: true; glyph: "chevron-right"; padding: 5; onClicked: root.move(1) }
        }
    }

    Column {
        id: days
        visible: root.view === "month" || root.isSplit && root.view === "add"
        y: root.isSplit ? 40 : 32
        width: root.monthWidth
        readonly property real cellWidth: width / 7
        readonly property int offset: (root.month.getDay() - root.firstDay + 7) % 7
        // Only the weeks that the month has: the rest is for the events.
        readonly property int weeks: Math.ceil((offset + new Date(root.month.getFullYear(), root.month.getMonth() + 1, 0).getDate()) / 7)
        readonly property real cellHeight: root.isSplit ? Math.min(62, (root.height - y - 24) / weeks) : root.hasEvents ? 40 : Math.min(56, (root.height - y - 24 - 58) / weeks)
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
                    readonly property bool isChosen: root.view === "add" && form.item ? form.item.has(day) : root.isSameDay(day, root.chosen)
                    readonly property bool isOfMonth: day.getMonth() === root.month.getMonth()
                    // One for each calendar or color, not for each event. Birthdays have a cake instead.
                    readonly property var birthday: GoogleCalendar.on(day).find(e => e.isBirthday) ?? null
                    readonly property var colors: GoogleCalendar.on(day).filter(e => !e.isBirthday).map(e => e.color).filter((color, i, all) => all.indexOf(color) === i).slice(0, 3)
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
                        anchors.fill: parent
                        text: cell.day.getDate()
                        color: cell.isToday ? Theme.background : cell.isOfMonth ? Theme.text : Theme.mutedText
                        opacity: cell.isToday || cell.isOfMonth ? 1 : 0.5
                        font.weight: cell.isToday ? Font.Medium : Font.Normal
                    }
                    Row {
                        anchors { horizontalCenter: parent.horizontalCenter; top: parent.verticalCenter; topMargin: 9 }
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
                    // On the corner of the square, not to cover the number.
                    Glyph {
                        visible: cell.birthday !== null
                        anchors { horizontalCenter: parent.horizontalCenter; horizontalCenterOffset: 15; verticalCenter: parent.verticalCenter; verticalCenterOffset: -15 }
                        opacity: cell.isOfMonth ? 1 : 0.5
                        size: 18
                        name: "cake"
                        color: cell.birthday?.color ?? "transparent"
                    }
                    MouseArea {
                        id: mouse
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: root.view === "add" ? form.item?.pick(cell.day) : root.choose(cell.day)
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
        width: root.monthWidth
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
        visible: root.view !== "add" && root.hasEvents
        hasLine: !root.isSplit
        anchors { top: root.isSplit ? parent.top : days.bottom; topMargin: root.isSplit ? -8 : 8; bottom: parent.bottom; left: parent.left; leftMargin: root.isSplit ? root.splitAt + 10 : 0; right: parent.right }
        day: root.chosen
        isToday: root.isSameDay(root.chosen, root.today)
        title: root.named(root.chosen, Translations.dayFormat)
        onAddRequested: root.add()
        onEditRequested: event => root.edit(event)
        onLinkRequested: root.linkRequested()
        onLeaving: root.leaving()
    }
    ListRow {
        visible: root.view !== "add" && !root.hasEvents
        x: root.isSplit ? root.splitAt + 10 : 0
        y: root.isSplit ? 0 : parent.height - height
        width: parent.width - x
        glyph: "calendar"
        title: Translations.t.googleCalendar.linkCalendar
        status: Translations.t.googleCalendar.about
        endGlyph: "chevron-right"
        onClicked: root.linkRequested()
    }

    // It starts empty each time.
    Loader {
        id: form
        active: root.view === "add"
        anchors { fill: parent; leftMargin: root.isSplit ? root.splitAt + 10 : 0; topMargin: root.isSplit ? -6 : 0 }
        sourceComponent: EventForm {
            day: root.chosen
            event: root.editing
            hasMonth: root.isSplit
            onBack: root.back()
        }
    }
}
