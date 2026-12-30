import QtQuick

// When an event reminds of itself, in the form. Without any of its own, it has those of its calendar.
Column {
    id: root
    required property var form
    readonly property var words: form.words
    readonly property bool isWhole: form.isWhole || form.isBirthday
    readonly property bool isUsual: form.draft.reminders === null
    // Google does not tell the usual ones of a whole day.
    readonly property var list: form.draft.reminders ?? (isWhole ? [] : [...(form.target?.reminders ?? [])].sort((a, b) => a.minutes - b.minutes))
    readonly property var units: isWhole ? ["days", "weeks"] : ["minutes", "hours", "days", "weeks"]
    readonly property var sizes: ({ minutes: 1, hours: 60, days: 1440, weeks: 10080 })
    property bool isMail: false
    property int amount: 1
    property int unit: 0
    // Those of a whole day are at nine in the morning.
    readonly property int custom: amount * sizes[units[unit]] - (isWhole ? 540 : 0)

    function change(list) {
        form.set({ reminders: list });
    }
    function add(minutes) {
        const method = isMail ? "email" : "popup";
        if (list.length < 5 && !list.some(r => r.minutes === minutes && r.method === method)) {
            change([...list, { minutes: minutes, method: method }].sort((a, b) => a.minutes - b.minutes));
        }
    }

    spacing: 2
    FormBox {
        first: true
        last: root.list.length === 0
        title: root.words.usualOnes
        hasSwitch: true
        checked: root.isUsual
        onClicked: root.change(root.isUsual ? root.list : null)
    }
    Repeater {
        model: root.list
        FormBox {
            id: entry
            required property var modelData
            required property int index
            last: index === root.list.length - 1
            glyph: "bell"
            title: EventWords.reminder(modelData.minutes, root.isWhole)
            Text {
                anchors { right: parent.right; rightMargin: 46; verticalCenter: parent.verticalCenter }
                text: entry.modelData.method === "email" ? root.words.mail : root.words.notice
                color: Theme.mutedText
                font { family: Theme.fontFamily; pixelSize: 11 }
            }
            IconButton {
                anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
                glyph: "close"
                quiet: true
                onClicked: root.change(root.list.filter((_, i) => i !== entry.index))
            }
        }
    }
    Item { width: 1; height: 4 }
    FormChoices {
        first: true
        enabled: root.list.length < 5
        label: root.words.addReminder
        options: (root.isWhole ? [900, 2340, 9540] : [0, 5, 10, 30, 60, 1440]).map(m => ({ value: m, name: root.isWhole ? EventWords.amount(m + 540) : m === 0 ? root.words.atStart : EventWords.amount(m) }))
        onChosen: value => root.add(value)
    }
    FormBox {
        enabled: root.list.length < 5
        title: root.words.otherTime
        Row {
            anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
            spacing: 4
            FormStepper { to: Math.min(999, Math.floor(40320 / root.sizes[root.units[root.unit]])); value: root.amount; onChanged: value => root.amount = value }
            ShellButton {
                anchors.verticalCenter: parent.verticalCenter
                focusable: true
                text: root.words.units[root.units[root.unit]][root.amount === 1 ? 0 : 1]
                onClicked: {
                    root.unit = (root.unit + 1) % root.units.length;
                    root.amount = Math.min(root.amount, 40320 / root.sizes[root.units[root.unit]]);
                }
            }
            IconButton { glyph: "plus"; onClicked: root.add(root.custom) }
        }
    }
    FormBox { last: true; title: root.words.byMail; hasSwitch: true; checked: root.isMail; onClicked: root.isMail = !root.isMail }
    Hint { width: parent.width; height: implicitHeight + 16; text: root.isWhole ? root.words.wholeReminders : root.words.fiveReminders }
}
