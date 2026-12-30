pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications

// The alarms and the timers: when they are due, and what happens then. They only ring with the session open: what goes by while the
// computer is asleep or off is told afterwards.
Singleton {
    id: root
    readonly property var texts: Translations.t.clock
    // Those of the sound theme of the system that can be heard from far.
    readonly property var sounds: ["alarm-clock-elapsed", "phone-incoming-call", "bell", "complete"]
    // [{ kind, id, title, minutes, isOnce }] of what rings now, with the minutes that it can be put off; 0 for none. With isOnce it sounds
    // a single time, and then only waits.
    property var ringing: []
    readonly property bool isRinging: ringing.length > 0
    readonly property bool isRepeating: ringing.some(r => !r.isOnce)
    readonly property string ringingTitle: ringing.map(r => r.title).join(", ")
    readonly property int snoozeMinutes: Math.max(0, ...ringing.map(r => r.minutes))
    readonly property string snoozeText: snoozeMinutes > 0 ? texts.putOff.arg(snoozeMinutes) : ""
    // { alarm, when } of the first one to come, or null.
    readonly property var upcoming: Settings.alarms.filter(a => a.isOn || a.snoozed).map(a => ({ alarm: a, when: [a.snoozed, a.isOn ? a.next : ""].filter(w => w).sort()[0] }))
        .sort((a, b) => a.when < b.when ? -1 : 1)[0] ?? null

    // As a clock on the wall tells it, for the changes of hour and of zone not to matter: "2026-12-31T07:00".
    function wall(date) {
        return Qt.formatDateTime(date, "yyyy-MM-ddTHH:mm");
    }
    function moment(wall) {
        const [y, m, d, h, min] = wall.split(/[-T:]/).map(Number);
        return new Date(y, m - 1, d, h, min);
    }
    // The next time of an alarm after a moment. Without days, the first one that comes.
    function nextOf(alarm, now) {
        for (let i = 0; i < 8; i++) {
            const day = new Date(now.getFullYear(), now.getMonth(), now.getDate() + i);
            const when = `${Qt.formatDate(day, "yyyy-MM-dd")}T${alarm.time}`;
            if (when > wall(now) && (alarm.days.length === 0 || alarm.days.includes(EventWords.week[(day.getDay() + 6) % 7]))) {
                return when;
            }
        }
        return "";
    }
    // { id, time, days, name, sound, snooze }: days are "MO"..., none for only once. It is turned on.
    function save(alarm) {
        const own = Object.assign({}, alarm, { id: alarm.id || `${Date.now()}`, isOn: true, snoozed: "", next: nextOf(alarm, new Date()) });
        Settings.alarms = [...Settings.alarms.filter(a => a.id !== own.id), own].sort((a, b) => a.time < b.time ? -1 : 1);
    }
    function change(id, changes) {
        Settings.alarms = Settings.alarms.map(a => a.id === id ? Object.assign({}, a, changes) : a);
    }
    function toggle(alarm) {
        const isOn = !(alarm.isOn || alarm.snoozed);
        change(alarm.id, { isOn: isOn, snoozed: "", next: isOn ? nextOf(alarm, new Date()) : "" });
    }
    function remove(id) {
        Settings.alarms = Settings.alarms.filter(a => a.id !== id);
    }

    // { id, total, left, end }: seconds, and the moment in which it ends; 0 while paused.
    function startTimer(seconds, name) {
        const timer = { id: `${Date.now()}`, name: name, total: seconds, left: seconds, end: Date.now() + seconds * 1000 };
        Settings.timers = [...Settings.timers, timer];
        return timer.id;
    }
    function leftOf(timer, now) {
        return timer.end > 0 ? Math.max(0, Math.ceil((timer.end - now) / 1000)) : timer.left;
    }
    function changeTimer(id, change) {
        Settings.timers = Settings.timers.map(t => t.id === id ? Object.assign({}, t, change(t)) : t);
    }
    function renameTimer(id, name) {
        changeTimer(id, () => ({ name: name }));
    }
    function pauseTimer(id) {
        changeTimer(id, t => t.end > 0 ? { left: leftOf(t, Date.now()), end: 0 } : { end: Date.now() + t.left * 1000 });
    }
    function addMinute(id) {
        changeTimer(id, t => ({ total: t.total + 60, left: t.left + 60, end: t.end > 0 ? t.end + 60000 : 0 }));
    }
    function removeTimer(id) {
        Settings.timers = Settings.timers.filter(t => t.id !== id);
    }

    function check() {
        if (!Settings.isLoaded) {
            return;
        }
        const now = new Date();
        const today = wall(now);
        const due = [];
        const missed = [];
        // Some minutes late it is still of use: the computer has just woken up.
        const isLate = when => now - when > 10 * 60000;
        const alarms = Settings.alarms.map(alarm => {
            const isSnoozeDue = alarm.snoozed !== "" && alarm.snoozed <= today;
            const isDue = alarm.isOn && alarm.next !== "" && alarm.next <= today;
            if (!isSnoozeDue && !isDue) {
                return alarm;
            }
            const when = moment(isDue ? alarm.next : alarm.snoozed);
            const title = [alarm.time, alarm.name].filter(part => part).join(" · ");
            (isLate(when) ? missed : due).push({ kind: "alarm", id: alarm.id, title: title, minutes: alarm.snooze, sound: alarm.sound, when: when });
            return Object.assign({}, alarm, isDue ? { snoozed: "", isOn: alarm.days.length > 0, next: alarm.days.length > 0 ? nextOf(alarm, now) : "" } : { snoozed: "" });
        });
        const ended = Settings.timers.filter(t => t.end > 0 && t.end <= now.getTime());
        for (const timer of ended) {
            const when = new Date(timer.end);
            (isLate(when) ? missed : due).push({ kind: "timer", id: timer.id, name: timer.name ?? "", title: timer.name?.trim() ? `${timer.name.trim()} · ${length(timer.total)}` : texts.timerOf.arg(length(timer.total)), minutes: 1, isOnce: !Settings.timerRepeats, sound: sounds[0], when: when });
        }
        if (due.length + missed.length > 0) {
            Settings.alarms = alarms;
            // By their id: those read from the file are other objects each time.
            Settings.timers = Settings.timers.filter(t => !ended.some(e => e.id === t.id));
        }
        for (const one of missed) {
            Quickshell.execDetached(["notify-send", "-a", texts.name, "-i", "clock", "-h", "string:x-shell-glyph:clock", "--", texts.missed, `${one.title}\n${EventWords.capital(Qt.locale().toString(one.when, "dddd d, HH:mm"))}`]);
        }
        if (due.length > 0) {
            ringing = [...ringing, ...due];
            start();
            tell();
        }
    }
    // "25 min", "1 h 30 min", "45 s".
    function length(seconds) {
        return [seconds >= 60 ? Translations.duration(Math.floor(seconds / 60) * 60) : "", seconds % 60 > 0 ? `${seconds % 60} s` : ""].filter(part => part).join(" ");
    }

    function stop() {
        ringing = [];
        withdraw();
    }
    function snooze() {
        const minutes = snoozeMinutes;
        for (const one of minutes > 0 ? ringing : []) {
            if (one.kind === "timer") {
                startTimer(minutes * 60, one.name);
            } else if (one.minutes > 0) {
                change(one.id, { snoozed: wall(new Date(Date.now() + one.minutes * 60000)) });
            }
        }
        stop();
    }

    // The notification has the buttons; closing it is stopping it. Only the last one counts, as it is replaced when something else rings.
    property int round: 0
    function withdraw() {
        round++;
        for (const notification of Notifications.all.filter(n => "x-shell-alarm" in n.hints)) {
            notification.dismiss();
        }
    }
    function tell() {
        withdraw();
        const actions = [...(snoozeText ? ["-A", `snooze=${snoozeText}`] : []), "-A", `stop=${texts.stop}`];
        notice.createObject(root, {
            round: round,
            command: ["notify-send", "-u", "critical", "-a", texts.name, "-i", "clock", "-h", "string:x-shell-glyph:clock", "-h", "string:x-shell-alarm:yes", ...actions, "--", ringingTitle, texts.ringing]
        });
    }
    Component {
        id: notice
        Process {
            id: process
            required property int round
            running: true
            stdout: SplitParser {
                onRead: line => {
                    if (process.round === root.round && line.trim() === "snooze") {
                        root.snooze();
                    }
                }
            }
            onExited: {
                if (process.round === root.round) {
                    root.stop();
                }
                destroy();
            }
        }
    }

    // To choose it.
    function hear(sound) {
        AlertSounds.play(sound);
    }
    // Again and again, until it is answered.
    function start() {
        AlertSounds.makeRoom();
        play();
    }
    onIsRingingChanged: {
        if (!isRinging) {
            player.running = false;
            AlertSounds.giveRoomBack();
        }
    }
    function play() {
        if (isRinging && !player.running) {
            player.command = AlertSounds.command(sounds.includes(ringing[0].sound) ? ringing[0].sound : sounds[0]);
            player.running = true;
        }
    }
    Process {
        id: player
        onExited: {
            if (root.isRepeating) {
                pause.restart();
            } else {
                AlertSounds.giveRoomBack();
            }
        }
    }
    Timer { id: pause; interval: 700; onTriggered: root.play() }
    // Nobody is there: it tries again later, if it can be put off.
    Timer {
        interval: 5 * 60000
        running: root.isRinging
        onTriggered: {
            const titles = root.ringingTitle;
            if (root.isRepeating) {
                root.snooze();
            } else {
                root.stop();
            }
            Quickshell.execDetached(["notify-send", "-a", root.texts.name, "-i", "clock", "-h", "string:x-shell-glyph:clock", "--", root.texts.missed, titles]);
        }
    }

    // The clock and not only a countdown, for it to be right after the computer sleeps.
    SystemClock { id: clock; precision: SystemClock.Minutes; enabled: Settings.alarms.some(a => a.isOn || a.snoozed) || Settings.timers.length > 0; onDateChanged: root.check() }
    Timer {
        readonly property real end: Math.min(...Settings.timers.filter(t => t.end > 0).map(t => t.end))
        running: isFinite(end)
        interval: isFinite(end) ? Math.max(1, Math.min(end - Date.now() + 20, 2000000000)) : 1000
        repeat: true
        onTriggered: root.check()
    }
    Connections {
        target: Settings
        function onIsLoadedChanged() { root.check(); }
    }
    Component.onCompleted: check()

    // For the lock screen, which is another program: it answers with the "clock" of shell.qml.
    readonly property string shared: isRinging ? JSON.stringify({ title: ringingTitle, snooze: snoozeText }) : "{}"
    onSharedChanged: sharedFile.setText(shared)
    FileView {
        id: sharedFile
        path: `${Quickshell.env("XDG_RUNTIME_DIR")}/umbriel-edit-alarm`
        preload: false
        printErrors: false
        Component.onCompleted: setText(root.shared)
    }
}
