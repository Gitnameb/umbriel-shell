import QtQuick
import Quickshell

// What there is on a day of the calendar. Pressing an event shows what can be done with it.
Item {
    id: root
    property date day
    property bool isToday: false
    property string title: ""
    readonly property var texts: Translations.t.googleCalendar
    readonly property var events: GoogleCalendar.on(day)
    // The one that shows its options.
    property string openId: ""
    // Deleting asks for a second click.
    property bool isRemoving: false
    signal addRequested()
    signal editRequested(var event)
    signal linkRequested()
    signal leaving()

    onDayChanged: close()
    onVisibleChanged: close()
    function close() {
        openId = "";
        isRemoving = false;
    }

    property bool hasLine: true
    Rectangle { visible: root.hasLine; width: parent.width; height: 1; color: Theme.highlight }
    Text {
        id: heading
        anchors { left: parent.left; leftMargin: 8; right: status.left; rightMargin: 8; verticalCenter: addButton.verticalCenter }
        text: root.title
        elide: Text.ElideRight
        color: Theme.text
        font { family: Theme.fontFamily; pixelSize: Theme.fontSize; weight: Font.DemiBold }
    }
    Text {
        id: status
        anchors { right: addButton.left; rightMargin: 6; verticalCenter: addButton.verticalCenter }
        text: ["add", "edit", "remove"].includes(GoogleCalendar.task) ? root.texts.syncing
            : GoogleCalendar.isLinked && GoogleCalendar.error ? root.texts.errors[GoogleCalendar.error] : ""
        color: Theme.mutedText
        font { family: Theme.fontFamily; pixelSize: 11 }
    }
    Row {
        readonly property var weather: Weather.on(root.day)
        visible: weather !== null && status.text === ""
        anchors { right: addButton.visible ? addButton.left : parent.right; rightMargin: 8; verticalCenter: addButton.verticalCenter }
        spacing: 6
        WeatherGlyph { anchors.verticalCenter: parent.verticalCenter; size: 18; name: parent.weather?.glyph ?? "" }
        Text {
            text: parent.weather ? Weather.degrees(parent.weather.high) : ""
            color: Theme.text
            font { family: Theme.fontFamily; pixelSize: Theme.fontSize; weight: Font.DemiBold }
        }
        Text {
            text: parent.weather ? Weather.degrees(parent.weather.low) : ""
            color: Theme.mutedText
            font { family: Theme.fontFamily; pixelSize: Theme.fontSize }
        }
    }
    IconButton {
        id: addButton
        visible: GoogleCalendar.isLinked && GoogleCalendar.writable.length > 0
        anchors { right: parent.right; rightMargin: 2 }
        y: 6
        glyph: "plus"
        onClicked: root.addRequested()
        Tooltip { anchorItem: addButton; visible: addButton.hovered; text: root.texts.add }
    }

    ScrollColumn {
        y: 44
        width: parent.width
        maxHeight: parent.height - y
        ListRow {
            visible: GoogleCalendar.needsLinkAgain
            width: parent.width
            glyph: "calendar"
            title: root.texts.linkAgain
            status: root.texts.linkAgainAbout
            endGlyph: "chevron-right"
            onClicked: root.linkRequested()
        }
        Hint { visible: root.events.length === 0; width: parent.width; height: 40; text: root.texts.noEvents }
        Column {
            width: parent.width
            spacing: 2
            Repeater {
                model: root.events
                Column {
                    id: entry
                    required property var modelData
                    required property int index
                    readonly property bool isOpen: root.openId === modelData.id
                    readonly property bool isLast: index === root.events.length - 1
                    // Which days to delete has to be chosen; that is the second click.
                    readonly property bool isAsking: isOpen && root.isRemoving && modelData.repeats && !modelData.isBirthday
                    width: parent.width
                    spacing: 2
                    ListRow {
                        width: parent.width
                        first: entry.index === 0
                        last: entry.isLast && !entry.isOpen
                        dotColor: entry.modelData.isBirthday ? null : entry.modelData.color
                        glyph: entry.modelData.isBirthday ? "cake" : ""
                        glyphColor: entry.modelData.color
                        title: entry.modelData.title || root.texts.untitled
                        status: [GoogleCalendar.hours(entry.modelData, root.day), entry.modelData.place].filter(part => part).join(" · ")
                        onClicked: {
                            root.isRemoving = false;
                            root.openId = entry.isOpen ? "" : entry.modelData.id;
                        }
                    }
                    Rectangle {
                        visible: entry.isOpen && about.text !== ""
                        width: parent.width
                        height: about.height + 20
                        color: Theme.surface
                        radius: 4
                        Text {
                            id: about
                            anchors { left: parent.left; leftMargin: 46; right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
                            text: entry.modelData.about ?? ""
                            textFormat: Text.PlainText
                            wrapMode: Text.Wrap
                            maximumLineCount: 4
                            elide: Text.ElideRight
                            color: Theme.mutedText
                            font { family: Theme.fontFamily; pixelSize: 11 }
                        }
                    }
                    ListRow {
                        visible: entry.isOpen && (entry.modelData.meet ?? "").startsWith("https://")
                        width: parent.width
                        first: false
                        last: false
                        glyph: "camera"
                        title: root.texts.join
                        endGlyph: "open"
                        onClicked: {
                            root.leaving();
                            Quickshell.execDetached(["xdg-open", entry.modelData.meet]);
                        }
                    }
                    Rectangle {
                        visible: entry.isOpen
                        width: parent.width
                        height: 40
                        color: Theme.surface
                        topLeftRadius: 4
                        topRightRadius: 4
                        bottomLeftRadius: entry.isLast && !entry.isAsking ? 14 : 4
                        bottomRightRadius: bottomLeftRadius
                        Text {
                            anchors { left: parent.left; leftMargin: 46; right: actions.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                            text: entry.modelData.calendarName
                            textFormat: Text.PlainText
                            elide: Text.ElideRight
                            color: Theme.mutedText
                            font { family: Theme.fontFamily; pixelSize: 11 }
                        }
                        Row {
                            id: actions
                            anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                            spacing: 4
                            ShellButton {
                                visible: entry.modelData.link.startsWith("https://")
                                focusable: true
                                glyph: "open"
                                text: root.texts.openInGoogle
                                onClicked: {
                                    root.leaving();
                                    Quickshell.execDetached(["xdg-open", entry.modelData.link]);
                                }
                            }
                            ShellButton {
                                visible: (entry.modelData.canEdit ?? false) && GoogleCalendar.isLinked
                                focusable: true
                                glyph: "pencil"
                                text: root.texts.edit
                                onClicked: root.editRequested(entry.modelData)
                            }
                            ShellButton {
                                visible: entry.modelData.canRemove && GoogleCalendar.isLinked
                                focusable: true
                                glyph: "trash"
                                text: root.isRemoving && !entry.isAsking ? Translations.t.clickAgain : root.texts.remove
                                textColor: root.isRemoving ? Theme.warning : Theme.text
                                onClicked: {
                                    if (!root.isRemoving || entry.isAsking) {
                                        root.isRemoving = !root.isRemoving;
                                    } else if (GoogleCalendar.remove(entry.modelData, entry.modelData.isBirthday ? "all" : "one")) {
                                        root.close();
                                    }
                                }
                            }
                        }
                    }
                    EventScope {
                        visible: entry.isAsking
                        width: parent.width
                        first: false
                        last: entry.isLast
                        onChosen: scope => {
                            if (GoogleCalendar.remove(entry.modelData, scope)) {
                                root.close();
                            }
                        }
                    }
                }
            }
        }
    }
}
