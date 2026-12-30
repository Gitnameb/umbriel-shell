import QtQuick

// What is changed less often in an event, in the form.
Column {
    id: root
    required property var form
    readonly property var words: form.words
    readonly property var draft: form.draft

    spacing: 2
    FormChoices {
        visible: GoogleCalendar.writable.length > 1 && !root.form.isBirthday
        first: true
        last: true
        label: root.form.texts.calendar
        options: GoogleCalendar.writable.map(c => ({ value: c.id, name: c.name }))
        value: root.draft.calendar
        onChosen: value => root.form.set({ calendar: value })
    }
    Item { visible: !root.form.isBirthday; width: 1; height: 4 }
    FormChoices {
        visible: !root.form.isBirthday
        first: true
        label: root.words.showAs
        options: [{ value: true, name: root.words.busy }, { value: false, name: root.words.free }]
        value: root.draft.isBusy
        onChosen: value => root.form.set({ isBusy: value })
    }
    FormChoices {
        visible: !root.form.isBirthday
        last: true
        label: root.words.privacy
        options: ["default", "public", "private"].map((kind, i) => ({ value: kind, name: root.words.privacies[i] }))
        value: root.draft.privacy
        onChosen: value => root.form.set({ privacy: value })
    }
    Item { visible: !root.form.isBirthday; width: 1; height: 4 }
    FormBox {
        visible: !root.form.isBirthday
        first: true
        enabled: !root.form.isWhole
        glyph: "globe"
        title: root.words.zone
        value: root.draft.zone ? root.draft.zone.split("/").pop().replace(/_/g, " ") : root.words.ownZone
        opens: true
        onClicked: root.form.page = "zone"
    }
    FormBox { visible: !root.form.isBirthday; last: !birthday.visible; glyph: "camera"; title: root.words.meet; hasSwitch: true; checked: root.draft.hasMeet; onClicked: root.form.set({ hasMeet: !root.draft.hasMeet }) }
    FormBox {
        id: birthday
        // Google does not let an event become one, and they are only in the main calendar.
        visible: root.form.isNew && GoogleCalendar.writable.some(c => c.isMain)
        first: root.form.isBirthday
        last: true
        glyph: "cake"
        title: root.words.isBirthday
        hasSwitch: true
        checked: root.form.isBirthday
        onClicked: {
            root.form.picking = "start";
            root.form.set(checked ? { isBirthday: false } : { isBirthday: true, calendar: GoogleCalendar.writable.find(c => c.isMain).id, reminders: null });
        }
    }
    Hint { visible: root.form.isBirthday; width: parent.width; height: implicitHeight + 16; text: root.words.birthdayAbout }
}
