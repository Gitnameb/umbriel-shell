import QtQuick

// The alarms, in the tab of the clock.
Column {
    id: root
    readonly property var texts: Translations.t.clock
    readonly property bool isMuted: AlertSounds.volume === 0
    // The one that is being changed.
    property string chosenId: ""
    signal chosen(var alarm)
    spacing: 10

    // "Work · Monday to Friday", or the day of the one that only rings once.
    function about(alarm) {
        const when = alarm.snoozed ? texts.snoozedUntil.arg(alarm.snoozed.slice(11)) : alarm.days.length > 0 ? EventWords.capital(EventWords.days(alarm.days))
            : !alarm.isOn ? texts.once : alarm.next.slice(0, 10) === Alarms.wall(new Date()).slice(0, 10) ? texts.today : texts.tomorrow;
        return [alarm.name, when].filter(part => part).join(" · ");
    }
    Column {
        width: parent.width
        spacing: 2
        Repeater {
            model: Settings.alarms
            FormBox {
                id: entry
                required property var modelData
                required property int index
                readonly property bool isOn: modelData.isOn || modelData.snoozed !== ""
                height: 66
                first: index === 0
                last: index === Settings.alarms.length - 1
                isPressable: true
                isChosen: modelData.id === root.chosenId
                onClicked: root.chosen(modelData)
                Column {
                    anchors { left: parent.left; leftMargin: 16; right: toggle.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
                    opacity: entry.isOn ? 1 : 0.55
                    Text { text: entry.modelData.time; color: Theme.text; font { family: Theme.fontFamily; pixelSize: 25; weight: Font.DemiBold } }
                    Text {
                        width: parent.width
                        text: root.about(entry.modelData)
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        color: Theme.mutedText
                        font { family: Theme.fontFamily; pixelSize: 11 }
                    }
                }
                ToggleSwitch { id: toggle; anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter } checked: entry.isOn; onToggled: Alarms.toggle(entry.modelData) }
            }
        }
        Hint { visible: Settings.alarms.length === 0; width: parent.width; text: root.texts.noAlarms }
        Hint {
            visible: Settings.alarms.length > 0
            width: parent.width
            height: implicitHeight + 20
            color: root.isMuted ? Theme.warning : Theme.mutedText
            text: root.isMuted ? root.texts.muted : root.texts.onlyOn
        }
    }
}
