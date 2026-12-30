import QtQuick

// How an event repeats, in the form.
Column {
    id: root
    required property var form
    readonly property var words: form.words
    readonly property var rule: form.draft.rule
    // One of those that can be changed here.
    readonly property bool isKnown: rule !== null && !rule.other
    readonly property string start: form.draft.start

    function change(changes) {
        form.set({ rule: Object.assign({}, rule, changes) });
    }
    function choose(every) {
        if (every === "") {
            form.set({ rule: null });
        } else if (every !== "other") {
            const before = isKnown ? rule : { interval: 1, until: "", count: 0 };
            form.set({ rule: { every: every, interval: before.interval, days: every === "WEEKLY" ? [EventWords.weekday(start)] : [], monthly: "day", until: before.until, count: before.count } });
        }
    }
    // The last day stays for the next time.
    function defaultEnd() {
        const date = GoogleCalendar.date(start);
        const months = { DAILY: 1, WEEKLY: 3, MONTHLY: 12, YEARLY: 60 }[rule.every];
        return GoogleCalendar.key(new Date(date.getFullYear(), date.getMonth() + months, date.getDate()));
    }

    spacing: 2
    FormChoices {
        first: true
        last: !root.isKnown
        label: root.form.texts.repeats
        options: [["", root.words.never], ["DAILY", root.words.day], ["WEEKLY", root.words.week], ["MONTHLY", root.words.month], ["YEARLY", root.words.year], ...(root.rule?.other ? [["other", root.words.otherRule]] : [])]
            .map(([value, name]) => ({ value: value, name: name }))
        value: root.rule === null ? "" : root.rule.other ? "other" : root.rule.every
        onChosen: value => root.choose(value)
    }
    FormBox {
        visible: root.isKnown
        last: !["WEEKLY", "MONTHLY"].includes(root.rule?.every)
        title: root.words.each
        Row {
            anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
            spacing: 8
            FormStepper { value: root.rule?.interval ?? 1; onChanged: value => root.change({ interval: value }) }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: root.isKnown ? root.words.units[({ DAILY: "days", WEEKLY: "weeks", MONTHLY: "months", YEARLY: "years" })[root.rule.every]][root.rule.interval === 1 ? 0 : 1] : ""
                color: Theme.text
                font { family: Theme.fontFamily; pixelSize: Theme.fontSize }
            }
        }
    }
    FormBox {
        visible: root.rule?.every === "WEEKLY"
        last: true
        height: 74
        Text { x: 16; y: 8; text: root.words.theDays; color: Theme.mutedText; font { family: Theme.fontFamily; pixelSize: 11 } }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 29
            spacing: 16
            Repeater {
                // From the first day of the week of the language.
                model: EventWords.week.map((_, i) => EventWords.week[(i + Qt.locale().firstDayOfWeek + 6) % 7])
                Rectangle {
                    id: weekday
                    required property string modelData
                    readonly property bool isOn: root.rule?.days?.includes(modelData) ?? false
                    function toggle() {
                        const days = EventWords.week.filter(d => d === modelData ? !isOn : root.rule.days.includes(d));
                        // At least one.
                        if (days.length > 0) {
                            root.change({ days: days });
                        }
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
                        text: root.words.initials[EventWords.week.indexOf(weekday.modelData)]
                        color: weekday.isOn ? Theme.background : Theme.text
                        font { family: Theme.fontFamily; pixelSize: Theme.fontSize }
                    }
                    MouseArea { id: mouse; anchors.fill: parent; hoverEnabled: true; onClicked: weekday.toggle() }
                }
            }
        }
    }
    FormChoices {
        visible: root.rule?.every === "MONTHLY"
        last: true
        label: root.words.theDay
        options: ["day", ...(EventWords.ordinal(root.start) !== -1 ? ["nth"] : []), ...(EventWords.isLast(root.start) ? ["last"] : [])]
            .map(kind => ({ value: kind, name: EventWords.capital(EventWords.monthly(kind, root.start)) }))
        value: root.rule?.monthly
        onChosen: value => root.change({ monthly: value })
    }
    Item { width: 1; height: 4 }
    FormBox { visible: root.isKnown; first: true; hasMark: true; checked: root.isKnown && !root.rule.until && !root.rule.count; title: root.words.noEnd; onClicked: root.change({ until: "", count: 0 }) }
    FormBox {
        visible: root.isKnown
        hasMark: true
        checked: root.isKnown && root.rule.until !== ""
        title: root.words.untilTitle
        value: root.isKnown && root.rule.until && root.form.hasMonth ? EventWords.day(root.rule.until) : ""
        onClicked: {
            if (!checked) {
                root.change({ until: root.defaultEnd(), count: 0 });
            }
        }
        Row {
            visible: parent.checked && !root.form.hasMonth
            anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
            function step(days) {
                root.form.pick(GoogleCalendar.date(root.form.dayAt(root.form.at(root.rule.until) + days * 86400000)));
            }
            IconButton { glyph: "chevron-left"; onClicked: parent.step(-1) }
            Text { anchors.verticalCenter: parent.verticalCenter; text: root.isKnown && root.rule.until ? EventWords.day(root.rule.until) : ""; color: Theme.text; font { family: Theme.fontFamily; pixelSize: Theme.fontSize } }
            IconButton { glyph: "chevron-right"; onClicked: parent.step(1) }
        }
    }
    FormBox {
        visible: root.isKnown
        last: true
        hasMark: true
        checked: root.isKnown && root.rule.count > 0
        title: root.words.after
        onClicked: {
            if (!checked) {
                root.change({ until: "", count: 10 });
            }
        }
        Row {
            visible: parent.checked
            anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
            spacing: 8
            // As many as Google takes.
            FormStepper { to: 730; value: root.rule?.count || 10; onChanged: value => root.change({ count: value }) }
            Text { anchors.verticalCenter: parent.verticalCenter; text: root.words.timesUnit; color: Theme.text; font { family: Theme.fontFamily; pixelSize: Theme.fontSize } }
        }
    }
    Hint {
        width: parent.width
        height: implicitHeight + 16
        text: root.rule === null ? "" : root.rule.other ? root.words.otherRuleAbout
            : [`${EventWords.rule(root.rule, root.start, false)}.`, root.rule.until && root.form.hasMonth ? root.words.pickUntil : ""].filter(part => part).join("\n")
    }
}
