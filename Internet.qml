pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Networking

// Being connected is not having internet. NetworkManager looks for it, if its package for that is there: otherwise nothing is said.
Singleton {
    id: root
    readonly property int answer: Networking.connectivity
    readonly property bool isConnected: Networking.devices.values.some(d => d.connected)
    readonly property bool isDoubtful: Networking.canCheckConnectivity && isConnected && [NetworkConnectivity.None, NetworkConnectivity.Limited, NetworkConnectivity.Portal].includes(answer)
    // Not while it is still connecting.
    property bool isMissing: false
    // The network asks to sign in on a page, as those of hotels.
    readonly property bool asksToSignIn: isMissing && answer === NetworkConnectivity.Portal
    readonly property color color: !isMissing ? Theme.text : asksToSignIn ? Theme.caution : Theme.warning
    readonly property string text: !isMissing ? "" : asksToSignIn ? Translations.t.signInNeeded : Translations.t.noInternet
    onIsDoubtfulChanged: {
        if (isDoubtful) {
            settle.restart();
        } else {
            settle.stop();
            isMissing = false;
        }
    }
    Timer { id: settle; interval: 4000; onTriggered: root.isMissing = true }
    // By itself it only looks every five minutes. Without internet more often, to tell at once that it is back.
    Timer {
        running: Networking.canCheckConnectivity && root.isConnected
        repeat: true
        interval: root.isDoubtful ? 10000 : 60000
        onTriggered: Networking.checkConnectivity()
    }
    // Any page does: the network answers with its own.
    function signIn() {
        Quickshell.execDetached(["xdg-open", "http://network-test.debian.org/nm"]);
    }
}
