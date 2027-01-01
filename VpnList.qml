import QtQuick

// The VPNs: a click connects or disconnects.
Column {
    id: root
    property bool hasOptions: false
    signal optionsRequested(string uuid)
    spacing: 2

    Repeater {
        model: Vpn.all
        ListRow {
            required property var modelData
            required property int index
            width: root.width
            first: index === 0
            last: index === Vpn.all.length - 1
            glyph: "vpn"
            title: modelData.name
            status: Vpn.status(modelData)
            active: modelData.state === "connected"
            hasOptions: root.hasOptions
            onOptionsRequested: root.optionsRequested(modelData.uuid)
            // Without a password it could only fail.
            onClicked: modelData.state === "off" && Vpn.lacksLogin(modelData) ? root.optionsRequested(modelData.uuid) : Vpn.toggle(modelData)
        }
    }
}
