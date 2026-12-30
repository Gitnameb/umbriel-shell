import QtQuick

// A new event for Google Calendar, or one that is changed. What there is to choose is in pages of their own; the days are chosen in the month.
FocusScope {
    id: root
    property date day
    // The one to change, as it is in the list; without it, it is a new one.
    property var event: null
    // The month is next to it.
    property bool hasMonth: false
    readonly property var texts: Translations.t.googleCalendar
    readonly property var words: texts.form
    readonly property bool isNew: event === null
    // What is written, as details() of google-calendar.py gives it. Without hours of its own, what takes whole days still remembers some.
    property var draft: ({})
    property bool isWhole: false
    // As it was, to send only what changes.
    property var original: null
    property bool isReady: false
    // "", "repeat", "reminders", "text", "more", "zone" or "scope".
    property string page: ""
    // What the days of the month change: "start", "end" or "until".
    property string picking: "start"
    // Only the errors of this attempt.
    property bool wasSent: false
    readonly property bool isBirthday: draft.isBirthday ?? false
    readonly property var target: GoogleCalendar.calendars.find(c => c.id === draft.calendar) ?? null
    readonly property bool canSave: isReady && (draft.title ?? "").trim() !== "" && startField.isValid && endField.isValid && isOrdered && ["", "sync"].includes(GoogleCalendar.task)
    readonly property bool isOrdered: isWhole || isBirthday || at(draft.end, draft.endTime) >= at(draft.start, draft.time)
    signal back()

    // Without the hour changes of the year, which do not matter to add days.
    function at(day, time) {
        return Date.parse(`${day}T${time || "00:00"}:00Z`);
    }
    function dayAt(moment) {
        return new Date(moment).toISOString().slice(0, 10);
    }
    function timeAt(moment) {
        return new Date(moment).toISOString().slice(11, 16);
    }
    function set(changes) {
        draft = Object.assign({}, draft, changes);
    }
    // The end goes along with it, for it to last the same.
    function moveStart(day, time) {
        const start = at(day, time);
        const end = start + at(draft.end, draft.endTime) - at(draft.start, draft.time);
        const changes = { start: day, time: time, end: dayAt(end), endTime: timeAt(end) };
        const rule = draft.rule;
        // Of a new one, the day of the week too. In what already repeats, google-calendar.py moves all of them.
        if (original === null && rule?.every === "WEEKLY" && rule.days.length === 1 && rule.days[0] === EventWords.weekday(draft.start)) {
            changes.rule = Object.assign({}, rule, { days: [EventWords.weekday(day)] });
        }
        set(changes);
    }
    function moveEnd(time) {
        // Going past midnight, it is the next day; and the same one if it no longer does.
        const next = dayAt(at(draft.start) + 86400000);
        const isEarlier = at(draft.start, time) < at(draft.start, draft.time);
        set({ endTime: time, end: draft.end === draft.start && isEarlier ? next : draft.end === next && !isEarlier && at(draft.end, draft.endTime) - at(draft.start, draft.time) < 86400000 ? draft.start : draft.end });
    }
    function pick(date) {
        const key = GoogleCalendar.key(date);
        if (!isReady) {
            return;
        }
        if (page === "repeat") {
            if (draft.rule && !draft.rule.other && draft.rule.until && key >= draft.start) {
                set({ rule: Object.assign({}, draft.rule, { until: key }) });
            }
        } else if (picking === "end" && !isBirthday && key >= draft.start) {
            set({ end: key });
        } else {
            moveStart(key, draft.time);
        }
    }
    // For the month to mark it.
    function has(date) {
        const key = GoogleCalendar.key(date);
        return page === "repeat" && draft.rule?.until ? key === draft.rule.until : key >= draft.start && key <= (isBirthday ? draft.start : draft.end);
    }
    // To the page before it; false in the first one.
    function goBack() {
        if (page === "") {
            return false;
        }
        page = page === "zone" ? "more" : "";
        return true;
    }
    // "9", "930", "9:30" and "21.30" are times too. Empty for what is not one.
    function hour(text) {
        const parts = text.trim().match(/^(\d{1,2})(?:[:.h ]?(\d{2}))?$/);
        if (!parts || Number(parts[1]) > 23 || Number(parts[2] || 0) > 59) {
            return "";
        }
        return `${parts[1].padStart(2, "0")}:${parts[2] || "00"}`;
    }
    function timesOf(event, isWhole) {
        return { start: event.start, end: event.isBirthday ? event.start : event.end, time: isWhole ? "" : event.time, endTime: isWhole ? "" : event.endTime, zone: isWhole ? "" : event.zone };
    }
    function changes() {
        const isSame = (a, b) => JSON.stringify(a) === JSON.stringify(b);
        const result = {};
        for (const key of ["title", "place", "description", "color", "isBusy", "privacy", "reminders", "hasMeet"]) {
            const value = key === "title" ? draft.title.trim() : draft[key];
            if (isNew ? !isSame(value, blank[key]) : !isSame(value, original[key])) {
                result[key] = value;
            }
        }
        const times = timesOf(draft, isWhole || isBirthday);
        if (isNew) {
            return Object.assign(result, { times: times, rule: draft.rule, isBirthday: isBirthday });
        }
        const hasOtherRule = !isSame(draft.rule, original.rule);
        if (hasOtherRule) {
            result.rule = draft.rule;
        }
        if (hasOtherRule || !isSame(times, timesOf(original, original.time === ""))) {
            result.times = times;
        }
        if (draft.calendar !== original.calendar) {
            result.calendar = draft.calendar;
        }
        return result;
    }
    function save(scope) {
        startField.commit();
        endField.commit();
        if (!canSave) {
            return;
        }
        const found = changes();
        if (!isNew && Object.keys(found).length === 0) {
            back();
        } else if (!isNew && original.isSeries && !isBirthday && !scope) {
            page = "scope";
        } else {
            page = "";
            wasSent = GoogleCalendar.save({ id: event?.id ?? "", calendar: original?.calendar ?? draft.calendar, scope: scope || (isBirthday ? "all" : "one"), changes: found });
        }
    }
    function setWhole(value) {
        // Their reminders are not counted in the same way.
        set({ reminders: draft.reminders?.length > 0 ? null : draft.reminders, time: draft.time || "09:00", endTime: draft.endTime || "10:00" });
        isWhole = value;
    }

    readonly property var blank: ({ title: "", place: "", description: "", color: "", isBusy: true, privacy: "default", reminders: null, hasMeet: false })
    Connections {
        target: GoogleCalendar
        function onSaved() {
            if (root.wasSent) {
                root.back();
            }
        }
        function onDetailsRead(details) {
            if (details.id === root.event?.id && !root.isReady) {
                root.original = details;
                root.isWhole = details.time === "";
                root.draft = Object.assign({}, details);
                root.isReady = true;
                titleField.text = details.title;
                placeField.text = details.place;
            }
        }
    }
    Component.onCompleted: {
        const key = GoogleCalendar.key(day);
        if (isNew) {
            const now = new Date();
            const hour = key === GoogleCalendar.key(now) ? now.getHours() + 1 : 9;
            const start = at(key) + hour * 3600000;
            draft = Object.assign({}, blank, {
                start: dayAt(start), end: dayAt(start + 3600000), time: timeAt(start), endTime: timeAt(start + 3600000), zone: "", rule: null, isBirthday: false,
                calendar: (GoogleCalendar.writable.find(c => c.isMain) ?? GoogleCalendar.writable[0])?.id ?? ""
            });
            isReady = true;
        } else {
            // What the list knows, until the rest comes.
            isWhole = !event.start.includes("T");
            const end = GoogleCalendar.date(event.end);
            end.setMinutes(end.getMinutes() - (isWhole ? 1 : 0));
            draft = Object.assign({}, blank, {
                title: event.title, place: event.place, start: event.start.slice(0, 10), end: GoogleCalendar.key(end), time: event.start.slice(11), endTime: isWhole ? "" : event.end.slice(11),
                zone: "", rule: null, isBirthday: event.isBirthday, calendar: event.calendar
            });
            titleField.text = event.title;
            placeField.text = event.place;
            GoogleCalendar.readDetails(event);
        }
        titleField.focusField();
    }

    component Writing: FormBox {
        id: writing
        property alias text: input.text
        property string placeholder: ""
        property alias size: input.font.pixelSize
        signal edited(string text)
        function focusField() {
            input.forceActiveFocus();
        }
        border { width: input.activeFocus ? 2 : 0; color: Theme.accent }
        MouseArea { anchors.fill: parent; cursorShape: Qt.IBeamCursor; onClicked: writing.focusField() }
        TextInput {
            id: input
            anchors { left: parent.left; leftMargin: 44; right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
            activeFocusOnTab: true
            clip: true
            selectByMouse: true
            maximumLength: 500
            color: Theme.text
            font { family: Theme.fontFamily; pixelSize: Theme.fontSize }
            onTextEdited: writing.edited(text)
            onAccepted: root.save()
            Keys.onUpPressed: nextItemInFocusChain(false).forceActiveFocus()
            Keys.onDownPressed: nextItemInFocusChain(true).forceActiveFocus()
            Text {
                visible: input.text === ""
                anchors.verticalCenter: parent.verticalCenter
                text: writing.placeholder
                color: Theme.mutedText
                font: input.font
            }
        }
    }
    component When: FormBox {
        id: when
        property string label: ""
        property string key: ""
        property string time: ""
        property bool hasTime: true
        signal pressed()
        signal moved(string time)
        // Not while it is being written, as half an hour is another hour.
        function commit() {
            const time = root.hour(input.text);
            if (hasTime && time && time !== when.time) {
                moved(time);
            }
        }
        width: (parent.width - 2) / 2
        height: 52
        isValid: !hasTime || root.hour(input.text) !== ""
        MouseArea { anchors.fill: parent; onClicked: when.pressed() }
        Text { x: 16; y: 9; text: when.label; color: Theme.mutedText; font { family: Theme.fontFamily; pixelSize: 11 } }
        Text {
            x: 16
            y: 26
            width: parent.width - x - (when.hasTime ? 74 : 12)
            text: when.key ? EventWords.day(when.key) : ""
            elide: Text.ElideRight
            color: Theme.text
            font { family: Theme.fontFamily; pixelSize: Theme.fontSize }
        }
        Rectangle {
            visible: when.hasTime
            anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
            width: 58
            height: 30
            radius: 8
            color: Theme.highlight
            border { width: input.activeFocus ? 2 : 0; color: Theme.accent }
            TextInput {
                id: input
                anchors.fill: parent
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                activeFocusOnTab: visible
                selectByMouse: true
                maximumLength: 5
                color: Theme.text
                font { family: Theme.fontFamily; pixelSize: Theme.fontSize }
                onActiveFocusChanged: {
                    if (activeFocus) {
                        when.pressed();
                        selectAll();
                    } else {
                        when.commit();
                        if (root.hour(text)) {
                            text = Qt.binding(() => when.time);
                        }
                    }
                }
                text: when.time
                onAccepted: root.save()
                Keys.onUpPressed: nextItemInFocusChain(false).forceActiveFocus()
                Keys.onDownPressed: nextItemInFocusChain(true).forceActiveFocus()
            }
        }
    }
    component Gap: Item { width: 1; height: 4 }

    PageHeader {
        id: header
        width: parent.width
        title: ({ "": root.isNew ? root.texts.newEvent : root.texts.edit, repeat: root.words.repeat, reminders: root.texts.reminders, text: root.words.description, more: root.words.more, zone: root.words.zone, scope: root.texts.scope.title })[root.page]
        canGoBack: true
        onBack: {
            if (!root.goBack()) {
                root.back();
            }
        }
        ShellButton {
            visible: root.page === ""
            anchors { right: parent.right; rightMargin: 4; verticalCenter: parent.verticalCenter }
            implicitHeight: 32
            padding: 14
            focusable: true
            enabled: root.canSave
            opacity: enabled || root.wasSent && GoogleCalendar.task !== "" ? 1 : 0.4
            text: !root.isReady || root.wasSent && GoogleCalendar.task !== "" ? root.texts.syncing : root.texts.save
            color: hovered ? Theme.raise(Theme.accent, 1.1) : Theme.accent
            textColor: Theme.background
            border { width: activeFocus ? 2 : 0; color: Theme.text }
            onClicked: root.save()
        }
    }

    ScrollColumn {
        visible: root.page === ""
        y: 46
        width: parent.width
        maxHeight: parent.height - y
        Column {
            width: parent.width
            spacing: 2
            enabled: root.isReady
            Hint {
                visible: text !== ""
                width: parent.width
                height: implicitHeight + 12
                color: Theme.warning
                text: root.detailsError ? root.texts.errors[root.detailsError] : root.wasSent && GoogleCalendar.task === "" && GoogleCalendar.error ? root.texts.errors[GoogleCalendar.error] : ""
            }
            Writing {
                id: titleField
                first: true
                height: 44
                size: 16
                placeholder: root.isBirthday ? root.words.whoseBirthday : root.words.addTitle
                onEdited: text => root.set({ title: text })
                Rectangle {
                    visible: !root.isBirthday
                    x: 17
                    anchors.verticalCenter: parent.verticalCenter
                    width: 12
                    height: 12
                    radius: 6
                    color: GoogleCalendar.colorOf(root.draft.color) || (root.target?.color ?? "transparent")
                }
                Glyph { visible: root.isBirthday; x: 13; anchors.verticalCenter: parent.verticalCenter; name: "cake"; color: GoogleCalendar.colorOf(root.draft.color) || (root.target?.color ?? "transparent") }
            }
            Row {
                width: parent.width
                spacing: 2
                When {
                    id: startField
                    width: root.isBirthday ? parent.width : (parent.width - 2) / 2
                    last: root.isBirthday
                    label: root.isBirthday ? root.words.date : root.words.starts
                    key: root.draft.start ?? ""
                    time: root.draft.time ?? ""
                    hasTime: !root.isWhole && !root.isBirthday
                    isChosen: root.picking === "start"
                    onPressed: root.picking = "start"
                    onMoved: time => root.moveStart(root.draft.start, time)
                }
                When {
                    id: endField
                    visible: !root.isBirthday
                    label: root.words.ends
                    key: root.draft.end ?? ""
                    time: root.draft.endTime ?? ""
                    hasTime: !root.isWhole && !root.isBirthday
                    isChosen: root.picking === "end"
                    isValid: root.isOrdered && (!hasTime || !root.isReady || time !== "")
                    onPressed: root.picking = "end"
                    onMoved: time => root.moveEnd(time)
                }
            }
            // Without the month next to it.
            FormBox {
                visible: !root.hasMonth
                title: root.words.date
                Row {
                    anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                    function step(days) {
                        root.pick(GoogleCalendar.date(root.dayAt(root.at(root.picking === "end" ? root.draft.end : root.draft.start) + days * 86400000)));
                    }
                    IconButton { glyph: "chevron-left"; onClicked: parent.step(-1) }
                    IconButton { glyph: "chevron-right"; onClicked: parent.step(1) }
                }
            }
            FormBox { visible: !root.isBirthday; last: true; glyph: "clock"; title: root.texts.allDay; hasSwitch: true; checked: root.isWhole; onClicked: root.setWhole(!root.isWhole) }
            Gap {}
            FormBox {
                visible: !root.isBirthday
                first: true
                glyph: "repeat"
                title: root.words.repeat
                value: EventWords.rule(root.draft.rule, root.draft.start, true)
                opens: true
                onClicked: root.page = "repeat"
            }
            FormBox {
                first: root.isBirthday
                last: true
                glyph: "bell"
                title: root.texts.reminders
                value: root.remindersText
                opens: true
                onClicked: root.page = "reminders"
            }
            Gap {}
            Writing { id: placeField; visible: !root.isBirthday; first: true; glyph: "location"; placeholder: root.words.addPlace; onEdited: text => root.set({ place: text }) }
            FormBox {
                visible: !root.isBirthday
                glyph: "align-left"
                title: (root.draft.description ?? "").replace(/\s+/g, " ").trim() || root.words.addDescription
                isEmpty: (root.draft.description ?? "").trim() === ""
                opens: true
                onClicked: root.page = "text"
            }
            FormBox {
                first: root.isBirthday
                last: true
                Row {
                    anchors.centerIn: parent
                    spacing: Math.min(1, (parent.width - 12 - children.length * 32) / children.length)
                    Repeater {
                        // The first one is that of the calendar.
                        model: [{ id: "", color: root.target?.color ?? "gray" }, ...GoogleCalendar.colors]
                        ColorSwatch {
                            required property var modelData
                            scale: 0.88
                            swatch: modelData.color
                            chosen: (root.draft.color ?? "") === modelData.id
                            onClicked: root.set({ color: modelData.id })
                        }
                    }
                }
            }
            Gap {}
            FormBox { visible: !root.isBirthday || root.isNew; first: true; last: true; glyph: "gear"; title: root.words.more; opens: true; onClicked: root.page = "more" }
        }
    }
    readonly property string detailsError: !isReady ? GoogleCalendar.detailsError : ""
    readonly property string remindersText: {
        const list = draft.reminders ?? (isWhole || isBirthday ? null : target?.reminders ?? null);
        return !list ? words.usual : list.length === 0 ? words.none : list.length > 2 ? words.several.arg(list.length)
            : EventWords.reminders(list, isWhole || isBirthday);
    }

    // It is made when it is opened, and starts from its top.
    ScrollColumn {
        visible: root.page !== "" && root.page !== "zone"
        y: 46
        width: parent.width
        maxHeight: parent.height - y
        Loader {
            width: parent.width
            sourceComponent: ({ repeat: repeatPage, reminders: remindersPage, text: textPage, more: morePage, scope: scopePage })[root.page] ?? null
        }
    }
    Loader {
        active: root.page === "zone"
        anchors { fill: parent; topMargin: 46 }
        sourceComponent: EventZone { form: root }
    }
    Component { id: repeatPage; EventRepeat { form: root } }
    Component { id: remindersPage; EventReminders { form: root } }
    Component { id: morePage; EventMore { form: root } }
    Component {
        id: scopePage
        EventScope {
            readonly property var found: root.changes()
            hasOne: !("rule" in found) && !("calendar" in found)
            hasFollowing: !root.original.isFirst
            onChosen: scope => root.save(scope)
        }
    }
    Component {
        id: textPage
        Column {
            spacing: 2
            FormBox {
                first: true
                last: true
                height: Math.max(160, writing.implicitHeight + 28)
                border { width: writing.activeFocus ? 2 : 0; color: Theme.accent }
                TextEdit {
                    id: writing
                    anchors { fill: parent; margins: 14 }
                    focus: true
                    wrapMode: TextEdit.Wrap
                    textFormat: TextEdit.PlainText
                    selectByMouse: true
                    color: Theme.text
                    font { family: Theme.fontFamily; pixelSize: Theme.fontSize }
                    Component.onCompleted: {
                        text = root.draft.description;
                        cursorPosition = length;
                        forceActiveFocus();
                    }
                    onTextChanged: {
                        if (activeFocus) {
                            root.set({ description: text });
                        }
                    }
                }
            }
            Hint { visible: root.original?.hasFormat ?? false; width: parent.width; height: implicitHeight + 16; text: root.words.hasFormat }
        }
    }
}
