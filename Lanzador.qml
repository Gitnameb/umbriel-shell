import QtQuick
import Quickshell
import Quickshell.Wayland

// Cajón: aplicaciones a la izquierda, ajustes rápidos a la derecha y cierre de sesión abajo.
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
    onVisibleChanged: {
        confirmar = "";
        ajustes.pagina = "";
        campo.forceActiveFocus();
        if (visible) {
            Brillo.leer();
        }
    }
    Connections {
        target: Wifi
        function onVaAPedirClave() { raiz.visible = false; }
    }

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
        // Encima del botón que lo abre. La ventana cubre también la barra.
        anchors { left: parent.left; leftMargin: 8; bottom: parent.bottom; bottomMargin: Tema.altoBarra + 8 }
        width: 860
        height: 510
        radius: Tema.radio + 4
        color: Tema.fondo
        border { width: 1; color: Tema.resaltado }
        MouseArea { anchors.fill: parent }
        // Lo que no use la pieza enfocada.
        Keys.onEscapePressed: ajustes.pagina !== "" ? ajustes.volver() : raiz.visible = false

        TextInput {
            id: campo
            anchors { top: parent.top; left: parent.left; right: separador.left; margins: 18 }
            focus: true
            activeFocusOnTab: true
            color: Tema.texto
            font { family: Tema.letra; pixelSize: 17 }
            onTextChanged: lista.currentIndex = 0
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
                bottom: linea.top; left: parent.left; right: separador.left; margins: 10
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
            id: separador
            anchors { top: parent.top; bottom: linea.top; right: parent.right; rightMargin: ajustes.width + 28 }
            width: 1
            color: Tema.resaltado
        }
        Ajustes {
            id: ajustes
            anchors { top: parent.top; topMargin: 14; right: parent.right; rightMargin: 14 }
            abierto: raiz.visible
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
                enfocable: true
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
                    enfocable: true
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
