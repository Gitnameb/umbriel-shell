import QtQuick

// A new alarm, or one that is changed.
Column {
    id: root
    // As in Alarms.qml; without it, it is a new one.
    property var alarm: null
    readonly property var texts: Translations.t.clock
    readonly property var blank: ({ id: "", time: "07:00", days: [], name: "", sound: Alarms.sounds[0], snooze: 10 })
    property var draft: blank

    function open(alarm) {
        root.alarm = alarm;
        draft = Object.assign({}, blank, alarm);
        nameField.text = draft.name;
    }
    function focusField() {
        hour.focusField();
    }
    function set(changes) {
        draft = Object.assign({}, draft, changes);
    }
    function setTime(hour, minute) {
        set({ time: `${String(hour).padStart(2, "0")}:${String(minute).padStart(2, "0")}` });
    }
    function save() {
        Alarms.save(Object.assign({}, draft, { name: draft.name.trim() }));
        open(null);
    }
    spacing: 12

    Column {
        width: parent.width
        spacing: 2
        FormBox {
            first: true
            last: true
            height: 92
            Row {
                anchors.centerIn: parent
                spacing: 10
                BigNumber { id: hour; to: 23; value: Number(root.draft.time.slice(0, 2)); onChanged: value => root.setTime(value, minute.value); onAccepted: root.save() }
                Text { anchors.verticalCenter: parent.verticalCenter; text: ":"; color: Theme.text; font { family: Theme.fontFamily; pixelSize: 40; weight: Font.DemiBold } }
                BigNumber { id: minute; isLast: true; value: Number(root.draft.time.slice(3)); onChanged: value => root.setTime(hour.value, value); onAccepted: root.save() }
            }
        }
        Item { width: 1; height: 4 }
        FormBox {
            first: true
            height: 74
            Text {
                x: 16
                y: 8
                text: root.draft.days.length === 0 ? root.texts.once : EventWords.capital(EventWords.days(root.draft.days))
                color: Theme.mutedText
                font { family: Theme.fontFamily; pixelSize: 11 }
            }
            WeekdayPicker { anchors.horizontalCenter: parent.horizontalCenter; y: 29; days: root.draft.days; onToggled: days => root.set({ days: days }) }
        }
        FormField { id: nameField; last: true; glyph: "align-left"; placeholder: root.texts.alarmName; onEdited: text => root.set({ name: text }); onAccepted: root.save() }
        Item { width: 1; height: 4 }
        FormChoices {
            first: true
            label: root.texts.sound
            options: Alarms.sounds.map((sound, i) => ({ value: sound, name: root.texts.sounds[i] }))
            value: root.draft.sound
            onChosen: value => {
                root.set({ sound: value });
                Alarms.hear(value);
            }
        }
        FormChoices {
            last: true
            label: root.texts.snooze
            options: [0, 5, 10, 15, 30].map(m => ({ value: m, name: m === 0 ? root.texts.noSnooze : `${m} min` }))
            value: root.draft.snooze
            onChosen: value => root.set({ snooze: value })
        }
    }
    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 8
        PillButton { visible: root.alarm !== null; text: root.texts.cancel; onClicked: root.open(null) }
        PillButton { width: 120; isMain: true; text: Translations.t.googleCalendar.save; onClicked: root.save() }
        PillButton {
            visible: root.alarm !== null
            text: root.texts.remove
            onClicked: {
                Alarms.remove(root.alarm.id);
                root.open(null);
            }
        }
    }
}
