import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Pipewire
import Quickshell.Services.SystemTray

PanelWindow {
    id: barra
    required property var modelData
    signal abrirLanzador()

    readonly property var escritorios: Umbriel.escritorios.filter(e => e.output === modelData.name)
    readonly property var actual: escritorios.find(e => e.active) ?? null
    readonly property var modos: ["stacking", "dwindle", "master", "scrolling"]

    screen: modelData
    anchors { bottom: true; left: true; right: true }
    implicitHeight: Tema.altoBarra
    color: Tema.fondo
    WlrLayershell.namespace: "shell-barra"

    // Por encima de todo, pero deja pasar el clic a lo que haya debajo.
    MouseArea {
        z: 1
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        onPressed: evento => {
            Menus.cerrar();
            evento.accepted = false;
        }
    }
    Row {
        anchors { left: parent.left; leftMargin: 6; verticalCenter: parent.verticalCenter }
        spacing: 4
        Boton { icono: Distro.logo; texto: Distro.logo === "" ? Textos.t.aplicaciones : ""; onPulsado: barra.abrirLanzador() }
        Repeater {
            model: ScriptModel { values: barra.escritorios.map(e => e.id) }
            Escritorio {}
        }
    }

    Reloj {
        id: reloj
        anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
    }
    Row {
        anchors { right: reloj.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
        spacing: 4
        // Bandeja: las aplicaciones en segundo plano, agrupadas como las ventanas de un escritorio.
        Rectangle {
            visible: SystemTray.items.values.length > 0
            implicitWidth: bandejas.implicitWidth + 8
            implicitHeight: 28
            radius: Tema.radio
            color: Tema.resaltado
            Row {
                id: bandejas
                anchors.centerIn: parent
                Repeater {
                    model: SystemTray.items
                    Boton {
                        id: bandeja
                        required property var modelData
                        margen: 4
                        color: encima ? Qt.lighter(Tema.resaltado, 1.4) : "transparent"
                        icono: modelData.icon
                        botones: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                        onPulsado: evento => {
                            if (evento.button === Qt.MiddleButton) {
                                modelData.secondaryActivate();
                            } else if (modelData.hasMenu && (evento.button === Qt.RightButton || modelData.onlyMenu)) {
                                const punto = bandeja.mapToItem(null, 0, 0);
                                modelData.display(barra, punto.x, punto.y);
                            } else {
                                modelData.activate();
                            }
                        }
                    }
                }
            }
        }
        Boton {
            id: modo
            texto: Textos.t[barra.actual?.layout] ?? ""
            activo: menuModo.visible
            onPulsado: Menus.alternar(menuModo)
            MenuBarra {
                id: menuModo
                ancla: modo
                Repeater {
                    model: barra.modos
                    Boton {
                        required property string modelData
                        width: 150
                        texto: Textos.t[modelData]
                        colorTexto: modelData === barra.actual?.layout ? Tema.acento : Tema.texto
                        onPulsado: {
                            Umbriel.accion("workspace-set-layout", { layout: modelData });
                            menuModo.visible = false;
                        }
                    }
                }
            }
        }
        BotonEthernet {}
        BotonWifi {}
        BotonBluetooth {}
        BotonAudio { nodo: Pipewire.defaultAudioSource; entrada: true }
        BotonAudio { nodo: Pipewire.defaultAudioSink }
        BotonAvisos {}
    }
}
