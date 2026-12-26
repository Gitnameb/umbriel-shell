import QtQuick
import Quickshell

// Menú pequeño encima de un botón de la barra; se cierra al pulsar fuera.
PopupWindow {
    id: raiz
    required property Item ancla
    // Hacia dónde crece: a la izquierda para los botones del borde derecho.
    property bool haciaLaDerecha: false
    default property alias contenido: columna.data

    anchor.item: ancla
    anchor.edges: Edges.Top | (haciaLaDerecha ? Edges.Left : Edges.Right)
    anchor.gravity: Edges.Top | (haciaLaDerecha ? Edges.Right : Edges.Left)
    anchor.margins.top: -10
    grabFocus: true
    onVisibleChanged: {
        if (visible) {
            Menus.abierto = raiz;
        } else if (Menus.abierto === raiz) {
            Menus.abierto = null;
        }
    }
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
