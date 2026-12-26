pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Estado de Umbriel en vivo y envío de acciones, por su socket oficial.
Singleton {
    id: raiz

    property var ventanas: []
    property var escritorios: []
    // Umbriel lista las ventanas por uso reciente; aquí conservan el orden en que aparecieron.
    property var orden: []
    readonly property string ruta: Quickshell.env("UMBRIEL_SOCKET")
        || `${Quickshell.env("XDG_RUNTIME_DIR")}/umbriel-${Quickshell.env("WAYLAND_DISPLAY")}.sock`

    // campos: los de la petición "action" descrita en docs/user/ipc.md.
    function accion(nombre, campos) {
        ordenes.pendientes.push(JSON.stringify(Object.assign({ cmd: "action", action: nombre }, campos ?? {})));
        ordenes.enviar();
    }

    Socket {
        path: raiz.ruta
        connected: true
        onConnectedChanged: {
            if (connected) {
                write('{"cmd":"subscribe","events":["workspaces","windows"]}\n');
                flush();
            }
        }
        parser: SplitParser {
            onRead: linea => {
                const mensaje = JSON.parse(linea);
                if (mensaje.event === "windows") {
                    const ids = mensaje.data.map(v => v.id);
                    const conocidas = raiz.orden.filter(id => ids.includes(id));
                    raiz.orden = conocidas.concat(ids.filter(id => !conocidas.includes(id)).reverse());
                    raiz.ventanas = mensaje.data;
                } else if (mensaje.event === "workspaces") {
                    raiz.escritorios = mensaje.data;
                }
            }
        }
    }

    // Umbriel atiende una petición por conexión: se envían de una en una.
    Socket {
        id: ordenes
        property var pendientes: []
        path: raiz.ruta
        function enviar() {
            if (!connected && pendientes.length > 0) {
                connected = true;
            }
        }
        onConnectedChanged: {
            if (connected) {
                write(pendientes.shift() + "\n");
                flush();
            } else {
                Qt.callLater(enviar);
            }
        }
        parser: SplitParser {
            onRead: linea => {
                const respuesta = JSON.parse(linea);
                if (respuesta.err) {
                    console.warn("Umbriel:", respuesta.err);
                }
                ordenes.connected = false;
            }
        }
    }
}
