import QtQuick
import Quickshell

// Menú pequeño encima de un botón de la barra; se cierra al pulsar fuera.
PopupWindow {
    id: raiz
    required property Item ancla
    default property alias contenido: columna.data

    anchor.item: ancla
    anchor.edges: Edges.Top | Edges.Right
    anchor.gravity: Edges.Top | Edges.Left
    anchor.margins.top: -10
    grabFocus: true
    color: "transparent"
    implicitWidth: columna.implicitWidth + 12
    implicitHeight: columna.implicitHeight + 12

    Rectangle {
        anchors.fill: parent
        radius: Tema.radio
        color: Tema.superficie
        border { width: 1; color: Tema.resaltado }
        Column {
            id: columna
            x: 6
            y: 6
            spacing: 2
        }
    }
}
