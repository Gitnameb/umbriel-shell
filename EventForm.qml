import QtQuick

// A new event for Google Calendar, or one that is changed. Without a time, it takes the whole day.
FocusScope {
    id: root
    property date day
    property string title: ""
    // The one to change; without it, it is a new one.
    property var event: null
    // The month is next to it.
    property bool canChangeDay: false
    readonly property int days: event ? GoogleCalendar.daysAfter(event) : 0
    readonly property var texts: Translations.t.googleCalendar
    property string calendar: (GoogleCalendar.writable.find(c => c.isMain) ?? GoogleCalendar.writable[0])?.id ?? ""
    property int repeat: 0
    readonly property var repetitions: ["", "DAILY", "WEEKLY", "MONTHLY", "YEARLY"]
    readonly property string time: hour(timeField.text)
    readonly property string endTime: hour(endField.text)
    readonly property bool canSave: titleField.text.trim() !== "" && timeField.isValid && endField.isValid && ["", "sync"].includes(GoogleCalendar.task)
    // Only the errors of this attempt.
    property bool wasSent: false
    signal back()

    // "9", "930", "9:30" and "21.30" are times too. Empty for what is not one.
    function hour(text) {
        const parts = text.trim().match(/^(\d{1,2})(?:[:.h ]?(\d{2}))?$/);
        if (!parts || Number(parts[1]) > 23 || Number(parts[2] || 0) > 59) {
            return "";
        }
        return `${parts[1].padStart(2, "0")}:${parts[2] || "00"}`;
    }
    function save() {
        if (canSave) {
            wasSent = GoogleCalendar.save({
                id: event?.id ?? "", calendar: event?.calendar ?? calendar, title: titleField.text.trim(), date: GoogleCalendar.key(day), time: time,
                endTime: time ? endTime : "", days: days, repeat: repetitions[repeat]
            });
        }
    }
    Connections {
        target: GoogleCalendar
        function onSaved() { root.back(); }
    }
    Component.onCompleted: {
        if (event) {
            titleField.text = event.title;
            if (event.start.includes("T")) {
                timeField.text = event.start.slice(11);
                endField.text = event.end.slice(11);
            }
        }
        titleField.focusField();
    }

    component Field: Rectangle {
        id: field
        property alias text: input.text
        property string label: ""
        property string placeholder: ""
        property bool isValid: true
        function focusField() {
            input.forceActiveFocus();
        }
        height: 60
        radius: 4
        color: Theme.surface
        border { width: input.activeFocus || !isValid ? 2 : 0; color: isValid ? Theme.accent : Theme.warning }
        MouseArea { anchors.fill: parent; cursorShape: Qt.IBeamCursor; onClicked: field.focusField() }
        Text {
            x: 16
            y: 11
            text: field.label
            color: Theme.mutedText
            font { family: Theme.fontFamily; pixelSize: 11 }
        }
        TextInput {
            id: input
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 16; rightMargin: 16; bottomMargin: 11 }
            activeFocusOnTab: true
            clip: true
            selectByMouse: true
            maximumLength: 200
            color: Theme.text
            font { family: Theme.fontFamily; pixelSize: Theme.fontSize }
            onAccepted: root.save()
            Keys.onUpPressed: nextItemInFocusChain(false).forceActiveFocus()
            Keys.onDownPressed: nextItemInFocusChain(true).forceActiveFocus()
            Text {
                visible: input.text === ""
                anchors.verticalCenter: parent.verticalCenter
                text: field.placeholder
                color: Theme.mutedText
                font: input.font
            }
        }
    }
    component Choices: Rectangle {
        id: choices
        property string label: ""
        default property alias options: flow.data
        width: parent.width
        height: flow.y + flow.height + 8
        radius: 4
        color: Theme.surface
        Text {
            x: 16
            y: 10
            text: choices.label
            color: Theme.mutedText
            font { family: Theme.fontFamily; pixelSize: 11 }
        }
        Flow {
            id: flow
            x: 8
            y: 28
            width: parent.width - 16
            spacing: 2
        }
    }

    PageHeader {
        id: header
        width: parent.width
        title: root.title
        canGoBack: true
        onBack: root.back()
    }
    ScrollColumn {
        y: 48
        width: parent.width
        maxHeight: parent.height - y
        Column {
            id: fields
            width: parent.width
            spacing: 2
            Field {
                id: titleField
                width: parent.width
                topLeftRadius: 14
                topRightRadius: 14
                label: root.texts.title
                placeholder: root.texts.newEvent
            }
            Row {
                width: parent.width
                spacing: 2
                Field {
                    id: timeField
                    width: (parent.width - 2) / 2
                    label: root.texts.hour
                    placeholder: root.texts.allDay
                    isValid: text.trim() === "" || root.time !== ""
                }
                Field {
                    id: endField
                    width: (parent.width - 2) / 2
                    enabled: timeField.text.trim() !== ""
                    opacity: enabled ? 1 : 0.5
                    label: root.texts.end
                    placeholder: enabled ? root.texts.oneHour : ""
                    isValid: !enabled || text.trim() === "" || root.endTime !== ""
                }
            }
            Choices {
                visible: !root.event
                label: root.texts.repeats
                Repeater {
                    model: root.texts.repetitions
                    ShellButton {
                        required property string modelData
                        required property int index
                        focusable: true
                        text: modelData
                        textColor: active ? Theme.accentText : Theme.text
                        active: root.repeat === index
                        onClicked: root.repeat = index
                    }
                }
            }
            Choices {
                visible: !root.event && GoogleCalendar.writable.length > 1
                label: root.texts.calendar
                Repeater {
                    model: GoogleCalendar.writable
                    ShellButton {
                        required property var modelData
                        focusable: true
                        text: modelData.name
                        textColor: active ? Theme.accentText : Theme.text
                        active: root.calendar === modelData.id
                        onClicked: root.calendar = modelData.id
                    }
                }
            }
            ListRow {
                width: parent.width
                first: false
                enabled: root.canSave
                glyph: "check"
                title: root.wasSent && GoogleCalendar.task !== "" ? root.texts.syncing : root.texts.save
                status: root.wasSent && GoogleCalendar.task === "" && GoogleCalendar.error ? root.texts.errors[GoogleCalendar.error] : ""
                onClicked: root.save()
            }
        }
        Hint {
            visible: text !== ""
            width: parent.width
            height: implicitHeight
            text: !root.event ? "" : [
                root.event.repeats ? root.texts.onlyThisDay : "", root.days > 0 ? root.texts.lasts.arg(root.days + 1) : "",
                root.canChangeDay ? root.texts.changeDay : ""
            ].filter(part => part).join("\n")
        }
    }
}
