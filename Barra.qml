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
    // Solo los identificadores: así un cambio de título o posición no rehace los botones.
    readonly property var ventanas: Umbriel.orden.filter(id => {
        const v = Umbriel.ventanas.find(w => w.id === id);
        return v && actual !== null && v.workspace === actual.id && !v.scratchpad;
    })
    readonly property var modos: [
        { id: "stacking", nombre: "Flotante" }, { id: "dwindle", nombre: "Mosaico" },
        { id: "master", nombre: "Principal" }, { id: "scrolling", nombre: "Tira" }
    ]

    screen: modelData
    anchors { bottom: true; left: true; right: true }
    implicitHeight: Tema.altoBarra
    color: Tema.fondo
    WlrLayershell.namespace: "umbriel-shell-barra"

    Row {
        id: izquierda
        anchors { left: parent.left; leftMargin: 6; verticalCenter: parent.verticalCenter }
        spacing: 4
        Boton { texto: "Aplicaciones"; onPulsado: barra.abrirLanzador() }
        Repeater {
            model: barra.escritorios
            Boton {
                required property var modelData
                texto: modelData.name
                activo: modelData.active
                colorTexto: modelData.active ? Tema.acento : modelData.occupied ? Tema.texto : Tema.textoSuave
                onPulsado: Umbriel.accion("workspace-switch", { workspace: modelData.index, output: modelData.output })
            }
        }
    }

    Row {
        anchors {
            left: izquierda.right; leftMargin: 12
            right: derecha.left; rightMargin: 12
            verticalCenter: parent.verticalCenter
        }
        spacing: 4
        clip: true
        Repeater {
            model: ScriptModel { values: barra.ventanas }
            Boton {
                required property string modelData
                readonly property var ventana: Umbriel.ventanas.find(v => v.id === modelData) ?? {}
                readonly property string appId: ventana.app_id ?? ""
                readonly property var app: DesktopEntries.heuristicLookup(appId)
                anchoMaximo: Math.max(44, Math.min(200, parent.width / Math.max(1, barra.ventanas.length) - 4))
                icono: Quickshell.iconPath(app?.icon ?? appId, "application-x-executable")
                texto: ventana.title || appId
                activo: ventana.active ?? false
                colorTexto: ventana.minimized ? Tema.textoSuave : Tema.texto
                botones: Qt.LeftButton | Qt.MiddleButton
                onPulsado: evento => {
                    if (evento.button === Qt.MiddleButton) {
                        Umbriel.accion("window-close", { window: modelData });
                    } else if (ventana.active && ventana.minimizable) {
                        Umbriel.accion("window-minimize", { window: modelData });
                    } else {
                        Umbriel.accion("window-focus", { window: modelData });
                    }
                }
            }
        }
    }

    Row {
        id: derecha
        anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
        spacing: 4
        Repeater {
            model: SystemTray.items
            Boton {
                id: bandeja
                required property var modelData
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
        Boton {
            id: modo
            readonly property int posicion: barra.modos.findIndex(m => m.id === barra.actual?.layout)
            texto: posicion >= 0 ? barra.modos[posicion].nombre : ""
            activo: menuModo.visible
            onPulsado: menuModo.visible = !menuModo.visible
            MenuBarra {
                id: menuModo
                ancla: modo
                Repeater {
                    model: barra.modos
                    Boton {
                        required property var modelData
                        width: 150
                        texto: modelData.nombre
                        colorTexto: modelData.id === barra.actual?.layout ? Tema.acento : Tema.texto
                        onPulsado: {
                            Umbriel.accion("workspace-set-layout", { layout: modelData.id });
                            menuModo.visible = false;
                        }
                    }
                }
            }
        }
        Boton {
            readonly property var audio: Pipewire.defaultAudioSink?.audio ?? null
            PwObjectTracker { objects: [Pipewire.defaultAudioSink] }
            visible: audio !== null
            texto: audio === null ? "" : audio.muted ? "Silencio" : `Vol ${Math.round(audio.volume * 100)}%`
            colorTexto: audio?.muted ? Tema.textoSuave : Tema.texto
            onPulsado: audio.muted = !audio.muted
            onRueda: pasos => audio.volume = Math.max(0, Math.min(1, audio.volume + pasos * 0.05))
        }
        Boton {
            texto: Qt.locale("es").toString(reloj.date, "ddd d MMM  HH:mm")
            SystemClock { id: reloj; precision: SystemClock.Minutes }
        }
        Boton {
            id: sesion
            texto: "Salir"
            activo: menuSesion.visible
            onPulsado: menuSesion.visible = !menuSesion.visible
            MenuBarra {
                id: menuSesion
                ancla: sesion
                // Umbriel ya pide confirmación al cerrar sesión; el resto pide un segundo clic.
                property string confirmar: ""
                onVisibleChanged: confirmar = ""
                Boton {
                    width: 180
                    texto: "Cerrar sesión"
                    onPulsado: { menuSesion.visible = false; Umbriel.accion("session-quit"); }
                }
                Repeater {
                    model: [{ orden: "reboot", nombre: "Reiniciar" }, { orden: "poweroff", nombre: "Apagar" }]
                    Boton {
                        required property var modelData
                        readonly property bool pendiente: menuSesion.confirmar === modelData.orden
                        width: 180
                        texto: pendiente ? `¿${modelData.nombre}? Pulsa otra vez` : modelData.nombre
                        colorTexto: pendiente ? Tema.aviso : Tema.texto
                        onPulsado: {
                            if (pendiente) {
                                Quickshell.execDetached(["systemctl", modelData.orden]);
                            } else {
                                menuSesion.confirmar = modelData.orden;
                            }
                        }
                    }
                }
            }
        }
    }
}
