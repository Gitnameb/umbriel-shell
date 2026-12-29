import QtQuick
import Quickshell

// Google Calendar in the settings: how to link it the first time, and then which calendars are shown.
Column {
    id: root
    readonly property var texts: Translations.t.googleCalendar
    readonly property var addresses: [
        "https://console.cloud.google.com/projectcreate",
        "https://console.cloud.google.com/apis/library/calendar-json.googleapis.com",
        "https://console.cloud.google.com/auth/overview",
        "https://console.cloud.google.com/auth/audience",
        "https://console.cloud.google.com/auth/clients"
    ]
    readonly property bool isTurnedOff: GoogleCalendar.error === "apiDisabled"
    // Unlinking and changing the key ask for a second click.
    property string confirming: ""
    signal leaving()
    spacing: 10

    SystemClock { id: clock; precision: SystemClock.Minutes }

    Hint {
        visible: !GoogleCalendar.isLinked && !GoogleCalendar.hasKey
        width: parent.width
        height: implicitHeight
        text: root.texts.guide
    }
    ListRow {
        visible: !GoogleCalendar.isLinked
        width: parent.width
        glyph: "info"
        title: root.texts.fullGuide
        status: root.texts.fullGuideAbout
        endGlyph: "open"
        onClicked: {
            root.leaving();
            Quickshell.execDetached(["xdg-open", Quickshell.shellPath(root.texts.guideFile)]);
        }
    }
    // Once there is a key, linking again does not need them. Only the one that is still to be done, if there is one.
    Column {
        visible: !GoogleCalendar.isLinked && !GoogleCalendar.hasKey || root.isTurnedOff
        width: parent.width
        spacing: 2
        Repeater {
            model: root.texts.steps
            ListRow {
                required property var modelData
                required property int index
                visible: !root.isTurnedOff || index === 1
                width: root.width
                first: index === 0 || root.isTurnedOff
                last: index === root.addresses.length - 1 || root.isTurnedOff
                title: modelData.title
                status: modelData.status
                endGlyph: "open"
                onClicked: {
                    root.leaving();
                    Quickshell.execDetached(["xdg-open", root.addresses[index]]);
                }
            }
        }
    }
    Column {
        visible: !GoogleCalendar.isLinked
        width: parent.width
        spacing: 2
        ListRow {
            width: parent.width
            last: !otherKey.visible
            glyph: "calendar"
            active: true
            title: GoogleCalendar.isLinking ? Translations.t.cancel : root.texts.link
            status: GoogleCalendar.isLinking ? root.texts.waiting : GoogleCalendar.hasKey ? "" : root.texts.linkStatus
            onClicked: GoogleCalendar.isLinking ? GoogleCalendar.cancelLink() : GoogleCalendar.link()
        }
        ListRow {
            id: otherKey
            visible: GoogleCalendar.hasKey && !GoogleCalendar.isLinking
            width: parent.width
            first: false
            glyph: "restart"
            title: root.confirming === "key" ? Translations.t.clickAgain : root.texts.otherKey
            status: root.texts.otherKeyAbout
            onClicked: {
                if (root.confirming === "key") {
                    root.confirming = "";
                    GoogleCalendar.forgetKey();
                } else {
                    root.confirming = "key";
                }
            }
        }
    }
    Hint {
        visible: !GoogleCalendar.isLinked
        width: parent.width
        height: implicitHeight
        color: GoogleCalendar.error ? Theme.warning : Theme.mutedText
        text: GoogleCalendar.error ? root.texts.errors[GoogleCalendar.error] : root.texts.unverified
    }

    Column {
        visible: GoogleCalendar.isLinked
        width: parent.width
        spacing: 2
        Caption { text: root.texts.calendars }
        Repeater {
            model: GoogleCalendar.calendars
            ListRow {
                required property var modelData
                required property int index
                width: root.width
                first: index === 0
                last: index === GoogleCalendar.calendars.length - 1
                dotColor: modelData.color
                title: modelData.name
                hasSwitch: true
                checked: GoogleCalendar.isShown(modelData)
                onClicked: GoogleCalendar.setShown(modelData, !checked)
            }
        }
    }
    Column {
        visible: GoogleCalendar.isLinked
        width: parent.width
        spacing: 2
        ListRow {
            width: parent.width
            last: false
            glyph: "bell"
            title: root.texts.reminders
            hasSwitch: true
            checked: Settings.calendarReminders
            onClicked: {
                // Without those of the time it was off.
                Settings.calendarRemindedUntil = Date.now();
                Settings.calendarReminders = !Settings.calendarReminders;
            }
        }
        ListRow {
            readonly property real age: clock.date.getTime() / 1000 - GoogleCalendar.synced
            width: parent.width
            first: false
            last: false
            glyph: "restart"
            title: root.texts.syncNow
            status: GoogleCalendar.isBusy ? root.texts.syncing : GoogleCalendar.error ? root.texts.errors[GoogleCalendar.error]
                : age < 60 ? root.texts.syncedNow : root.texts.syncedAgo.arg(Translations.duration(age))
            onClicked: GoogleCalendar.sync()
        }
        ListRow {
            width: parent.width
            first: false
            glyph: "close"
            title: root.confirming === "unlink" ? Translations.t.clickAgain : root.texts.unlink
            status: root.texts.unlinkAbout
            onClicked: {
                if (root.confirming === "unlink") {
                    root.confirming = "";
                    GoogleCalendar.unlink();
                } else {
                    root.confirming = "unlink";
                }
            }
        }
    }
    Hint { visible: GoogleCalendar.isLinked; width: parent.width; height: implicitHeight + 16; text: root.texts.privacy }
}
