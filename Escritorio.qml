import QtQuick
import Quickshell

// Un escritorio: su número y los iconos de sus ventanas.
Rectangle {
    id: raiz
    required property string modelData
    readonly property var datos: Umbriel.escritorios.find(e => e.id === modelData) ?? {}
    // Solo los identificadores: así un cambio de título o posición no rehace los iconos.
    readonly property var ventanas: Umbriel.orden.filter(id => {
        const v = Umbriel.ventanas.find(w => w.id === id);
        return v && v.workspace === modelData && !v.scratchpad;
    })

    implicitWidth: Math.max(28, fila.implicitWidth + 12)
    implicitHeight: 28
    radius: Tema.radio
    color: datos.active || raton.containsMouse ? Tema.resaltado : "transparent"

    MouseArea {
        id: raton
        anchors.fill: parent
        hoverEnabled: true
        onClicked: Umbriel.accion("workspace-switch", { workspace: raiz.datos.index, output: raiz.datos.output })
    }
    Row {
        id: fila
        anchors.centerIn: parent
        spacing: 3
        Text {
            anchors.verticalCenter: parent.verticalCenter
            width: implicitWidth + (raiz.ventanas.length > 0 ? 3 : 0)
            text: raiz.datos.name ?? ""
            color: raiz.datos.active ? Tema.acento : raiz.datos.occupied ? Tema.texto : Tema.textoSuave
            font { family: Tema.letra; pixelSize: Tema.tamano }
        }
        Repeater {
            model: ScriptModel { values: raiz.ventanas }
            Item {
                id: icono
                required property string modelData
                readonly property var ventana: Umbriel.ventanas.find(v => v.id === modelData) ?? {}
                readonly property string appId: ventana.app_id ?? ""
                readonly property var app: DesktopEntries.heuristicLookup(appId)
                width: 24
                height: 28

                Image {
                    anchors.centerIn: parent
                    width: 18
                    height: 18
                    sourceSize: Qt.size(36, 36)
                    source: Quickshell.iconPath(icono.app?.icon ?? icono.appId, "application-x-executable")
                    opacity: icono.ventana.minimized ? 0.4 : 1
                }
                Rectangle {
                    visible: icono.ventana.active ?? false
                    anchors { bottom: parent.bottom; bottomMargin: 1; horizontalCenter: parent.horizontalCenter }
                    width: 14
                    height: 2
                    radius: 1
                    color: Tema.acento
                }
                MouseArea {
                    id: zona
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
                    onClicked: evento => {
                        if (evento.button === Qt.RightButton) {
                            Menus.alternar(menu);
                        } else if (evento.button === Qt.MiddleButton) {
                            Umbriel.accion("window-close", { window: icono.modelData });
                        } else if (icono.ventana.active && icono.ventana.minimizable) {
                            Umbriel.accion("window-minimize", { window: icono.modelData });
                        } else {
                            Umbriel.accion("window-focus", { window: icono.modelData });
                        }
                    }
                }
                Etiqueta {
                    ancla: icono
                    visible: zona.containsMouse && !menu.visible
                    texto: icono.ventana.title || icono.appId
                }
                MenuVentana {
                    id: menu
                    ancla: icono
                    ventana: icono.ventana
                    app: icono.app
                }
            }
        }
    }
}
