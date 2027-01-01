import QtQuick

// The modes of the private DNS, or the name of another server.
Column {
    id: root
    spacing: 8
    onVisibleChanged: PrivateDns.problem = ""

    // Above: the list is long.
    Hint {
        visible: PrivateDns.isBusy || PrivateDns.problem !== ""
        width: parent.width
        height: implicitHeight + 8
        color: PrivateDns.isBusy ? Theme.mutedText : Theme.warning
        text: PrivateDns.isBusy ? Translations.t.dns.testing : PrivateDns.problem
    }
    Column {
        width: parent.width
        spacing: 2
        Repeater {
            model: PrivateDns.modes
            ListRow {
                required property var modelData
                required property int index
                width: root.width
                first: index === 0
                last: false
                title: modelData.name
                status: modelData.about
                active: PrivateDns.chosen === modelData.server
                fills: true
                onClicked: PrivateDns.choose(modelData.server)
            }
        }
        EditRow {
            width: root.width
            first: false
            label: Translations.t.dns.other
            value: PrivateDns.modes.some(m => m.server === PrivateDns.chosen) ? "" : PrivateDns.chosen
            placeholder: "dns.example.com"
            maximumLength: 253
            pattern: /^([a-z0-9-]+\.)+[a-z0-9-]+$/i
            onEdited: text => PrivateDns.choose(text)
        }
    }
}
