pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// The icon that the browser shows in the tab of each page that sent a notification, as site-icons.py finds it.
Singleton {
    id: root
    // { address: path }
    property var found: ({})
    property var waiting: []

    function path(site) {
        return found[site] ? `file://${found[site]}` : "";
    }
    // With each notification, as the browser takes a while to keep the icon of a new page.
    function look(site) {
        if (site !== "" && !(site in found) && !waiting.includes(site)) {
            waiting = [...waiting, site];
            finder.start();
        }
    }
    Process {
        id: finder
        function start() {
            if (!running && root.waiting.length > 0) {
                command = [Quickshell.shellPath("site-icons.py"), ...root.waiting];
                root.waiting = [];
                running = true;
            }
        }
        stdout: StdioCollector { id: finderText }
        onExited: {
            root.found = Object.assign({}, root.found, JSON.parse(finderText.text || "{}"));
            Qt.callLater(start);
        }
    }
}
