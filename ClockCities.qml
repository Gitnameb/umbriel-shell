import QtQuick
import Quickshell
import Quickshell.Io

// The time in other cities, in the tab of the clock.
Column {
    id: root
    // Of the clock around it.
    required property date now
    readonly property var texts: Translations.t.clock
    readonly property var cities: Settings.cities
    readonly property string zones: cities.map(c => c.zone).join("\n")
    // { zone: minutes from UTC }
    property var offsets: ({})
    // With the button to take it away.
    property int openIndex: -1
    signal adding()

    // QML does not know the zones. They are asked again at each quarter, which is when a zone can change its hour.
    readonly property int quarter: Math.floor(now.getTime() / 900000)
    onQuarterChanged: read()
    onZonesChanged: read()
    onVisibleChanged: {
        openIndex = -1;
        read();
    }
    Component.onCompleted: read()
    function read() {
        if (visible && zones !== "") {
            reader.running = false;
            reader.asked = cities.map(c => c.zone);
            reader.command = ["sh", "-c", 'for zone; do TZ="$zone" date +%z; done', "sh", ...reader.asked];
            reader.running = true;
        }
    }
    Process {
        id: reader
        property var asked: []
        stdout: StdioCollector {
            onStreamFinished: {
                const found = {};
                text.trim().split("\n").forEach((line, i) => {
                    const parts = line.match(/^([+-])(\d\d)(\d\d)$/);
                    if (parts) {
                        found[reader.asked[i]] = (parts[1] === "-" ? -1 : 1) * (Number(parts[2]) * 60 + Number(parts[3]));
                    }
                });
                root.offsets = found;
            }
        }
    }
    // A date whose numbers are those of there.
    function there(zone) {
        return new Date(now.getTime() + (offsets[zone] + now.getTimezoneOffset()) * 60000);
    }
    function difference(zone) {
        const minutes = offsets[zone] + now.getTimezoneOffset();
        const size = Math.abs(minutes);
        const hours = `${Math.floor(size / 60)}${size % 60 > 0 ? `:${String(size % 60).padStart(2, "0")}` : ""}`;
        const date = there(zone);
        const day = date.toDateString() === now.toDateString() ? "" : date > now ? texts.tomorrow : texts.yesterday;
        return [minutes === 0 ? texts.sameTime : `${minutes > 0 ? "+" : "−"}${hours} h`, day.toLowerCase()].filter(part => part).join(", ");
    }

    spacing: 2
    Repeater {
        model: root.cities
        FormBox {
            id: entry
            required property var modelData
            required property int index
            readonly property bool isKnown: modelData.zone in root.offsets
            readonly property bool isOpen: root.openIndex === index
            first: index === 0
            title: modelData.name
            isPressable: true
            onClicked: root.openIndex = isOpen ? -1 : index
            Text {
                visible: entry.isKnown && !entry.isOpen
                anchors { right: time.left; rightMargin: 14; verticalCenter: parent.verticalCenter }
                text: entry.isKnown ? root.difference(entry.modelData.zone) : ""
                color: Theme.mutedText
                font { family: Theme.fontFamily; pixelSize: 11 }
            }
            Text {
                id: time
                visible: !entry.isOpen
                anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
                width: 46
                horizontalAlignment: Text.AlignRight
                text: entry.isKnown ? Qt.formatTime(root.there(entry.modelData.zone), "HH:mm") : ""
                color: Theme.text
                font { family: Theme.fontFamily; pixelSize: 17; weight: Font.DemiBold }
            }
            ShellButton {
                visible: entry.isOpen
                anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
                focusable: true
                glyph: "trash"
                text: root.texts.remove
                textColor: Theme.warning
                onClicked: {
                    root.openIndex = -1;
                    Settings.cities = root.cities.filter((_, i) => i !== entry.index);
                }
            }
        }
    }
    FormBox { first: root.cities.length === 0; last: true; glyph: "plus"; title: root.texts.addCity; opens: true; onClicked: root.adding() }
}
