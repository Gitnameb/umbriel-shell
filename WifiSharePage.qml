import QtQuick
import Quickshell.Io

// Code and password of a saved network, to connect other devices to it.
Column {
    id: root
    property var network: null
    readonly property bool isOpen: network !== null && Wifi.isOpenNetwork(network)
    // Only while it is on screen.
    property string password: ""
    property bool isLoaded: false

    onNetworkChanged: {
        password = "";
        isLoaded = false;
        reader.running = false;
        if (network && !Wifi.isOpenNetwork(network)) {
            // Set here: a binding could still have the name of the previous one.
            reader.command = ["sh", "-c", reader.script, "sh", network.name];
            reader.running = true;
        }
    }
    spacing: 10

    QrCode {
        anchors.horizontalCenter: parent.horizontalCenter
        text: root.isOpen || root.password !== "" ? Wifi.shareText(root.network.name, root.password) : ""
    }
    Hint {
        width: parent.width
        height: implicitHeight + 8
        text: root.isOpen || root.password !== "" ? Translations.t.scanToConnect : root.isLoaded ? Translations.t.passwordNotSaved : ""
    }
    Column {
        width: parent.width
        spacing: 2
        StatRow { width: parent.width; last: !passwordRow.visible; label: Translations.t.name; value: root.network?.name ?? "" }
        StatRow { id: passwordRow; visible: root.password !== ""; width: parent.width; first: false; label: Translations.t.password; value: root.password }
    }
    Process {
        id: reader
        // The profile of a network can have another name.
        readonly property string script: `
            for id in $(nmcli -t -f UUID,TYPE connection show | sed -n 's/:802-11-wireless$//p'); do
                [ "$(nmcli -e no -g 802-11-wireless.ssid connection show "$id")" = "$1" ] || continue
                [ "$(nmcli -g 802-11-wireless.mode connection show "$id")" != ap ] || continue
                password=$(nmcli -e no -s -g 802-11-wireless-security.psk connection show "$id")
                [ -z "$password" ] || { printf %s "$password"; exit; }
            done`
        stdout: StdioCollector {
            onStreamFinished: {
                root.password = root.network ? text : "";
                root.isLoaded = true;
            }
        }
    }
}
