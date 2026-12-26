pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Live Umbriel state and actions, through its official socket.
Singleton {
    id: root

    property var windows: []
    property var workspaces: []
    // Umbriel lists windows by recent use; here they keep the order in which they appeared.
    property var order: []
    readonly property string socketPath: Quickshell.env("UMBRIEL_SOCKET")
        || `${Quickshell.env("XDG_RUNTIME_DIR")}/umbriel-${Quickshell.env("WAYLAND_DISPLAY")}.sock`

    // fields: those of the "action" request described in Umbriel's docs/user/ipc.md.
    function action(name, fields) {
        requests.pending.push(JSON.stringify(Object.assign({ cmd: "action", action: name }, fields ?? {})));
        requests.send();
    }

    Socket {
        path: root.socketPath
        connected: true
        onConnectedChanged: {
            if (connected) {
                write('{"cmd":"subscribe","events":["workspaces","windows"]}\n');
                flush();
            }
        }
        parser: SplitParser {
            onRead: line => {
                const message = JSON.parse(line);
                if (message.event === "windows") {
                    const ids = message.data.map(v => v.id);
                    const known = root.order.filter(id => ids.includes(id));
                    root.order = known.concat(ids.filter(id => !known.includes(id)).reverse());
                    root.windows = message.data;
                } else if (message.event === "workspaces") {
                    root.workspaces = message.data;
                }
            }
        }
    }

    // Umbriel serves one request per connection, so they are sent one by one.
    Socket {
        id: requests
        property var pending: []
        path: root.socketPath
        function send() {
            if (!connected && pending.length > 0) {
                connected = true;
            }
        }
        onConnectedChanged: {
            if (connected) {
                write(pending.shift() + "\n");
                flush();
            } else {
                Qt.callLater(send);
            }
        }
        parser: SplitParser {
            onRead: line => {
                const reply = JSON.parse(line);
                if (reply.err) {
                    console.warn("Umbriel:", reply.err);
                }
                requests.connected = false;
            }
        }
    }
}
