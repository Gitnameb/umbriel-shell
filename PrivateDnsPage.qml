import QtQuick

// Choice of the one that tells the addresses, or the name of another one.
Column {
    id: root
    readonly property bool isOther: !PrivateDns.known.some(k => k.server === PrivateDns.server)
    spacing: 10
    Component.onCompleted: PrivateDns.problem = ""

    Column {
        width: parent.width
        spacing: 2
        Repeater {
            model: PrivateDns.known
            ListRow {
                required property var modelData
                required property int index
                width: root.width
                first: index === 0
                last: false
                title: modelData.name
                status: modelData.about
                active: PrivateDns.server === modelData.server
                fills: true
                onClicked: PrivateDns.choose(modelData.server)
            }
        }
        EditRow {
            width: root.width
            first: false
            label: Translations.t.dns.other
            value: root.isOther ? PrivateDns.server : ""
            placeholder: "dns.example.com"
            maximumLength: 253
            pattern: /^([a-z0-9-]+\.)+[a-z0-9-]+$/i
            onEdited: text => PrivateDns.choose(text)
        }
    }
    Hint {
        width: parent.width
        height: implicitHeight + 8
        color: PrivateDns.problem !== "" ? Theme.warning : Theme.mutedText
        text: PrivateDns.isBusy ? Translations.t.dns.testing : PrivateDns.problem || Translations.t.dns.about
    }
}
