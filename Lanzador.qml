import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: raiz

    readonly property var resultados: {
        const limpio = t => (t ?? "").normalize("NFD").replace(/[\u0300-\u036f]/g, "").toLowerCase();
        const busca = limpio(campo.text.trim());
        const puntos = a => {
            const nombre = limpio(a.name);
            return nombre.startsWith(busca) ? 0
                : nombre.includes(busca) ? 1
                : limpio(`${a.genericName} ${a.comment} ${a.keywords.join(" ")}`).includes(busca) ? 2 : -1;
        };
        return DesktopEntries.applications.values
            .map(a => ({ app: a, puntos: puntos(a) }))
            .filter(r => r.puntos >= 0)
            .sort((x, y) => x.puntos - y.puntos || x.app.name.localeCompare(y.app.name))
            .map(r => r.app);
    }

    // Reiniciar y apagar piden un segundo clic.
    property string confirmar: ""
    onVisibleChanged: confirmar = ""

    function alternar() {
        campo.text = "";
        lista.currentIndex = 0;
        visible = !visible;
    }
    function abrir(app) {
        if (!app) {
            return;
        }
        visible = false;
        if (app.runInTerminal) {
            Quickshell.execDetached({ command: ["foot", ...app.command], workingDirectory: app.workingDirectory });
        } else {
            app.execute();
        }
    }

    visible: false
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    WlrLayershell.namespace: "shell-lanzador"

    MouseArea { anchors.fill: parent; onClicked: raiz.visible = false }

    Rectangle {
        anchors.centerIn: parent
        width: 520
        height: 510
        radius: Tema.radio + 4
        color: Tema.fondo
        border { width: 1; color: Tema.resaltado }
        MouseArea { anchors.fill: parent }

        TextInput {
            id: campo
            anchors { top: parent.top; left: parent.left; right: parent.right; margins: 18 }
            focus: true
            color: Tema.texto
            font { family: Tema.letra; pixelSize: 17 }
            onTextChanged: lista.currentIndex = 0
            Keys.onEscapePressed: raiz.visible = false
            Keys.onDownPressed: lista.incrementCurrentIndex()
            Keys.onUpPressed: lista.decrementCurrentIndex()
            onAccepted: raiz.abrir(raiz.resultados[lista.currentIndex])
            Text {
                visible: campo.text === ""
                text: Textos.t.buscar
                color: Tema.textoSuave
                font: campo.font
            }
        }
        ListView {
            id: lista
            anchors {
                top: campo.bottom; topMargin: 14
                bottom: linea.top; left: parent.left; right: parent.right; margins: 10
            }
            clip: true
            model: raiz.resultados
            highlightMoveDuration: 0
            delegate: Boton {
                required property var modelData
                required property int index
                width: ListView.view.width
                height: 36
                anchoMaximo: width
                icono: Quickshell.iconPath(modelData.icon, "application-x-executable")
                texto: modelData.name
                activo: ListView.isCurrentItem
                onPulsado: raiz.abrir(modelData)
            }
        }

        Rectangle {
            id: linea
            anchors { bottom: sesion.top; bottomMargin: 8; left: parent.left; right: parent.right }
            height: 1
            color: Tema.resaltado
        }
        Row {
            id: sesion
            anchors { bottom: parent.bottom; bottomMargin: 8; right: parent.right; rightMargin: 10 }
            spacing: 4
            Boton {
                simbolo: "salir"
                texto: Textos.t.cerrarSesion
                // Umbriel ya pide confirmación.
                onPulsado: { raiz.visible = false; Umbriel.accion("session-quit"); }
            }
            Repeater {
                model: [
                    { orden: "reboot", simbolo: "reiniciar", nombre: Textos.t.reiniciar },
                    { orden: "poweroff", simbolo: "apagar", nombre: Textos.t.apagar }
                ]
                Boton {
                    required property var modelData
                    readonly property bool pendiente: raiz.confirmar === modelData.orden
                    simbolo: modelData.simbolo
                    texto: pendiente ? Textos.t.confirmar.arg(modelData.nombre) : modelData.nombre
                    colorTexto: pendiente ? Tema.aviso : Tema.texto
                    onPulsado: {
                        if (pendiente) {
                            Quickshell.execDetached(["systemctl", modelData.orden]);
                        } else {
                            raiz.confirmar = modelData.orden;
                        }
                    }
                }
            }
        }
    }
}
