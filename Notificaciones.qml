import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Notifications

// Avisos emergentes, en la esquina superior derecha.
PanelWindow {
    visible: Avisos.emergentes.length > 0
    anchors { top: true; right: true }
    margins { top: 12; right: 12 }
    implicitWidth: 360
    implicitHeight: Math.max(1, columna.implicitHeight)
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "shell-notificaciones"

    Column {
        id: columna
        width: parent.width
        spacing: 8
        Repeater {
            model: ScriptModel { values: Avisos.emergentes }
            Aviso {
                id: tarjeta
                required property var modelData
                aviso: modelData
                width: columna.width

                // Los críticos esperan a que se cierren a mano.
                Timer {
                    running: !tarjeta.critico && tarjeta.aviso.expireTimeout !== 0 && !tarjeta.encima
                    interval: tarjeta.aviso.expireTimeout > 0 ? tarjeta.aviso.expireTimeout : 6000
                    onTriggered: Avisos.ocultar(tarjeta.aviso)
                }
            }
        }
    }
}
