import QtQuick
import Quickshell
import Quickshell.Io

// Private DNS and the VPNs. The networks themselves are in the quick settings.
Column {
    id: root
    signal pageRequested(string page)
    signal vpnRequested(string uuid)
    // To hide the launcher while the file is chosen, and to come back.
    signal leaving()
    signal returning()
    spacing: 8
    Component.onCompleted: {
        PrivateDns.read();
        Vpn.addFailed = false;
        Vpn.refresh();
    }

    ListRow {
        width: parent.width
        glyph: "globe"
        title: Translations.t.dns.name
        status: PrivateDns.available ? PrivateDns.name : Translations.t.dns.missing
        enabled: PrivateDns.available
        endGlyph: enabled ? "chevron-right" : ""
        onClicked: root.pageRequested("privateDns")
    }
    Caption { text: "VPN" }
    VpnList {
        visible: Vpn.available
        width: parent.width
        hasOptions: true
        onOptionsRequested: uuid => root.vpnRequested(uuid)
    }
    ListRow {
        width: parent.width
        glyph: "plus"
        title: Translations.t.vpn.add
        status: Translations.t.vpn.addAbout
        onClicked: {
            if (!choosing.running) {
                choosing.running = true;
                root.leaving();
            }
        }
    }
    Hint {
        visible: Vpn.addFailed
        width: parent.width
        height: implicitHeight + 8
        color: Theme.warning
        text: Translations.t.vpn.addFailed
    }
    Process {
        id: choosing
        command: ["python3", Quickshell.shellPath("choose-folder.py"), "--file", Translations.t.vpn.add]
        stdout: StdioCollector {
            onStreamFinished: {
                if (text.trim() !== "") {
                    Vpn.add(text.replace(/\n$/, ""));
                }
                root.returning();
            }
        }
    }
}
