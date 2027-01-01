pragma Singleton
import Quickshell
import Quickshell.Io

// Who tells the addresses of the Internet to the computer: each network, or always the same one and encrypted. private-dns.py changes it.
Singleton {
    id: root
    property bool available: false
    // Its name; empty for the ones of each network.
    property string server: ""
    readonly property var known: [
        { server: "", name: Translations.t.dns.network, about: Translations.t.dns.networkAbout },
        { server: "one.one.one.one", name: "Cloudflare", about: Translations.t.dns.fast },
        { server: "dns.quad9.net", name: "Quad9", about: Translations.t.dns.safe },
        { server: "dns.adguard-dns.com", name: "AdGuard", about: Translations.t.dns.noAds }
    ]
    readonly property string name: known.find(k => k.server === server)?.name ?? server
    readonly property alias isBusy: changer.running
    // What went wrong the last time.
    property string problem: ""

    function read() {
        reader.running = true;
    }
    function choose(newServer) {
        if (!changer.running && newServer !== server) {
            problem = "";
            changer.command = [Quickshell.shellPath("private-dns.py"), "set", newServer];
            changer.running = true;
        }
    }
    Process {
        id: reader
        command: [Quickshell.shellPath("private-dns.py"), "status"]
        stdout: StdioCollector {
            onStreamFinished: {
                if (text !== "") {
                    const found = JSON.parse(text);
                    root.available = found.available;
                    root.server = found.server;
                }
            }
        }
    }
    Process {
        id: changer
        onExited: code => {
            // Without the password there is nothing to tell.
            root.problem = code === 0 || code === 126 || code === 127 ? "" : code === 3 ? Translations.t.dns.notFound : Translations.t.dns.noAnswer;
            root.read();
        }
    }
}
