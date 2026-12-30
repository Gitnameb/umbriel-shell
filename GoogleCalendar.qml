pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// The events of Google Calendar. google-calendar.py brings them every few minutes and leaves a copy, which is what is read here: nothing
// keeps running in between, and they are there without internet too.
Singleton {
    id: root
    property bool hasKey: false
    property bool isLinked: false
    // One of the names in google-calendar.py; empty when all is well.
    property string error: ""
    // What it is doing: "status", "link", "sync", "add", "edit", "remove", "unlink", "forget-key", or nothing.
    readonly property string task: tool.running ? tool.task : ""
    // The user is in the browser.
    readonly property bool isLinking: task === "link"
    readonly property bool isBusy: tool.running
    // Whether the result has to be told with a notification.
    property bool isInBrowser: false
    // [{ id, name, color, isMain, canWrite, isShown, reminders }]
    property var calendars: []
    // [{ id, calendar, title, place, start, end, color, reminders, canRemove, canEdit, repeats, isBirthday, about, meet, link }], by their start. The times are "2026-12-28T16:00", or
    // "2026-12-28" for a whole day; the end is not included.
    property var events: []
    // [{ id, color }]: those that an event can have instead of the one of its calendar.
    property var colors: []
    // In seconds.
    property real synced: 0
    // There were some, and they are still on display although Google does not let us in any more.
    readonly property bool needsLinkAgain: !isLinked && hasKey && synced > 0
    readonly property var writable: calendars.filter(c => c.canWrite)
    // An event was added or changed.
    signal saved()
    // All that can be changed of an event, which is not in the copy.
    signal detailsRead(var details)
    property string detailsError: ""
    // The browser is about to open, and nothing should cover it.
    signal leaving()

    function isShown(calendar) {
        return Settings.shownCalendars[calendar.id] ?? calendar.isShown;
    }
    function setShown(calendar, value) {
        const shown = JSON.parse(JSON.stringify(Settings.shownCalendars));
        shown[calendar.id] = value;
        Settings.shownCalendars = shown;
    }
    // Not formatDate(): it takes a time that is midnight in Greenwich for a day alone, and gives the day of there.
    function key(date) {
        return Qt.formatDateTime(date, "yyyy-MM-dd");
    }
    // As this computer understands it: by itself, a day alone would be taken as that of Greenwich.
    function date(text) {
        return new Date(text.includes("T") ? text : `${text}T00:00`);
    }
    // { day: its events }, for the calendar not to look for them each time.
    readonly property var days: {
        const result = {};
        const shown = {};
        for (const calendar of calendars) {
            if (isShown(calendar)) {
                shown[calendar.id] = calendar;
            }
        }
        for (const event of events) {
            const calendar = shown[event.calendar];
            if (!calendar) {
                continue;
            }
            const entry = Object.assign({}, event, { color: event.color || calendar.color, calendarName: calendar.name, isAllDay: !event.start.includes("T") });
            const end = date(event.end);
            const day = date(event.start.slice(0, 10));
            // Those of several days are in all of them.
            for (let count = 0; count < 400 && (count === 0 || day < end); count++) {
                const name = key(day);
                result[name] = result[name] ?? [];
                result[name].push(entry);
                day.setDate(day.getDate() + 1);
            }
        }
        for (const name in result) {
            // First what takes the whole day, or comes from another one.
            const order = e => e.isAllDay ? "" : e.start.slice(0, 10) < name ? "0" : e.start;
            result[name].sort((a, b) => order(a) < order(b) ? -1 : order(a) > order(b) ? 1 : 0);
        }
        return result;
    }
    function on(day) {
        return days[key(day)] ?? [];
    }
    // "16:00 – 17:00", in one of its days.
    function hours(event, day) {
        const t = Translations.t.googleCalendar;
        const today = key(day);
        const lastDay = date(event.end);
        lastDay.setMinutes(lastDay.getMinutes() - 1);
        const isLong = key(lastDay) !== event.start.slice(0, 10);
        const until = t.until.arg(Qt.locale().toString(lastDay, "d MMM").replace(".", ""));
        if (event.isAllDay) {
            return isLong ? `${t.allDay} · ${until}` : t.allDay;
        }
        const start = event.start.slice(11);
        const end = event.end.slice(11);
        if (!isLong) {
            return start === end ? start : `${start} – ${end}`;
        }
        return event.start.slice(0, 10) === today ? `${start} · ${until}` : key(lastDay) === today ? `– ${end}` : `${t.allDay} · ${until}`;
    }

    function run(task, ...options) {
        if (tool.running) {
            // After what it does by itself; the rest already ends by bringing the events.
            if (!["status", "sync"].includes(tool.task) || task === tool.task) {
                return false;
            }
            tool.next = [task, ...options];
            return true;
        }
        tool.task = task;
        tool.input = "";
        if (task === "add" || task === "edit") {
            tool.input = JSON.stringify(options[0]);
            options = [];
        }
        tool.command = ["python3", Quickshell.shellPath("google-calendar.py"), task, ...options];
        tool.running = true;
        return true;
    }
    function link() {
        run("link");
    }
    function cancelLink() {
        if (isLinking) {
            tool.running = false;
        }
    }
    function sync() {
        if (isLinked) {
            tried = Date.now();
            run("sync");
        }
    }
    // When the events are about to be seen.
    function refresh() {
        if (Date.now() - Math.max(tried, synced * 1000) > 60000) {
            sync();
        }
    }
    function colorOf(id) {
        return colors.find(c => c.id === id)?.color ?? "";
    }
    function readDetails(event) {
        detailsError = "";
        reader.running = false;
        reader.command = ["python3", Quickshell.shellPath("google-calendar.py"), "read", event.calendar, event.id];
        reader.running = true;
    }
    // Apart, not to wait for the events to be brought.
    Process {
        id: reader
        stdout: SplitParser {
            onRead: line => {
                const answer = JSON.parse(line);
                if (answer.event) {
                    root.detailsRead(answer.event);
                } else {
                    root.detailsError = answer.error ?? "failed";
                }
            }
        }
    }
    // { calendar, scope, changes }, as google-calendar.py explains; with an id, it changes that one.
    function save(event) {
        return run(event.id ? "edit" : "add", event);
    }
    // Of what repeats, scope is "one", "following" or "all".
    function remove(event, scope) {
        return run("remove", event.calendar, event.id, scope);
    }
    function unlink() {
        run("unlink");
    }
    function forgetKey() {
        run("forget-key");
    }

    // When it was last asked, in milliseconds.
    property real tried: 0

    Component.onCompleted: run("status")
    Process {
        id: tool
        property string task: ""
        property string input: ""
        // What the user asked for in the meantime.
        property var next: []
        stdinEnabled: true
        onStarted: {
            if (input !== "") {
                write(`${input}\n`);
                input = "";
            }
        }
        stdout: SplitParser {
            onRead: line => root.read(JSON.parse(line))
        }
        onRunningChanged: {
            if (!running && next.length > 0) {
                const [task, ...options] = next;
                next = [];
                root.run(task, ...options);
            }
        }
    }
    function read(answer) {
        if (answer.url) {
            isInBrowser = true;
            leaving();
            Quickshell.execDetached(["xdg-open", answer.url]);
            return;
        }
        const t = Translations.t.googleCalendar;
        const task = tool.task;
        const wasLinked = isLinked;
        hasKey = answer.hasKey;
        isLinked = answer.isLinked;
        // Knowing that it is not linked says nothing about what happened before.
        if (task !== "status") {
            error = answer.error ?? "";
        }
        file.reload();
        if (task === "status") {
            sync();
        } else if (task === "link") {
            if (!error) {
                tried = Date.now();
                // Without the reminders of before.
                Settings.calendarRemindedUntil = Date.now();
                tell(t.linked, t.linkedAbout);
            } else if (isInBrowser) {
                tell("Google Calendar", t.errors[error]);
            }
            isInBrowser = false;
        } else if ((task === "add" || task === "edit") && !error) {
            saved();
        } else if (task === "sync" && wasLinked && !isLinked) {
            tell("Google Calendar", t.errors.unlinked);
        }
    }
    function tell(title, text) {
        Quickshell.execDetached(["notify-send", "-a", Translations.t.calendar, "-i", "office-calendar", "-h", "string:x-shell-glyph:calendar", "--", title, text]);
    }

    FileView {
        id: file
        path: `${Quickshell.env("GOOGLE_CALENDAR_DIR") || `${Quickshell.env("XDG_DATA_HOME") || `${Quickshell.env("HOME")}/.local/share`}/umbriel-edit/calendar`}/events.json`
        printErrors: false
        onLoaded: {
            const copy = JSON.parse(text());
            root.calendars = copy.calendars;
            root.events = copy.events;
            root.colors = copy.colors ?? [];
            root.synced = copy.synced;
            root.remind();
        }
        onLoadFailed: {
            root.calendars = [];
            root.events = [];
            root.synced = 0;
        }
    }

    // The clock and not a countdown, for it to be right after the computer sleeps.
    SystemClock {
        precision: SystemClock.Minutes
        enabled: root.isLinked || root.synced > 0
        onDateChanged: {
            root.remind();
            // When it fails it tries more often, as the internet could be back.
            if (Date.now() - root.tried > (root.error ? 1.5 : 14.5) * 60000) {
                root.sync();
            }
        }
    }
    // Those whose time came since the last ones, also while the computer was off, unless the event is over.
    function remind() {
        if (!Settings.isLoaded || !Settings.calendarReminders || events.length === 0) {
            return;
        }
        const now = Date.now();
        const t = Translations.t.googleCalendar;
        const shown = calendars.filter(isShown).map(c => c.id);
        let any = false;
        for (const event of events) {
            if (event.reminders.length === 0 || !shown.includes(event.calendar)) {
                continue;
            }
            const start = date(event.start).getTime();
            if (date(event.end).getTime() <= now || !event.reminders.some(m => start - m * 60000 <= now && start - m * 60000 > Settings.calendarRemindedUntil)) {
                continue;
            }
            any = true;
            const isAllDay = !event.start.includes("T");
            const left = start - now;
            const day = Qt.locale().toString(date(event.start), "dddd d");
            const isToday = event.start.slice(0, 10) === key(new Date(now));
            const when = isAllDay ? (left <= 0 ? t.allDay : day) : left <= 30000 ? t.now : left < 3600000 ? t.inMinutes.arg(Translations.duration(left / 1000))
                : isToday ? event.start.slice(11) : `${day}, ${event.start.slice(11)}`;
            tell(event.title || t.untitled, [when, event.place].filter(part => part).join(" · "));
        }
        if (any) {
            Settings.calendarRemindedUntil = now;
        }
    }
    Connections {
        target: Settings
        function onIsLoadedChanged() { root.remind(); }
    }
}
