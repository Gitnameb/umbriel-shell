import QtQuick
import Quickshell

// Campana: cuántos avisos hay sin ver y, al pulsarla, la lista de todos.
Boton {
    id: raiz
    simbolo: Avisos.noMolestar ? "campana-no" : "campana"
    texto: Avisos.sinVer > 0 ? Avisos.sinVer : ""
    colorTexto: Avisos.sinVer > 0 ? Tema.acento : Avisos.noMolestar ? Tema.textoSuave : Tema.texto
    activo: menu.visible
    onPulsado: Menus.alternar(menu)

    Etiqueta {
        ancla: raiz
        visible: raiz.encima && !menu.visible
        texto: Avisos.noMolestar ? `${Textos.t.notificaciones}: ${Textos.t.noMolestar}` : Textos.t.notificaciones
    }
    MenuBarra {
        id: menu
        readonly property int ancho: 360
        ancla: raiz
        onVisibleChanged: Avisos.listaAbierta = visible

        Item {
            width: menu.ancho
            height: 28
            Boton {
                texto: Textos.t.noMolestar
                simbolo: "campana-no"
                colorTexto: Avisos.noMolestar ? Tema.acento : Tema.textoSuave
                onPulsado: Avisos.noMolestar = !Avisos.noMolestar
            }
            Boton {
                visible: Avisos.todos.length > 0
                anchors.right: parent.right
                texto: Textos.t.borrarTodo
                onPulsado: Avisos.borrarTodos()
            }
        }
        Rectangle { width: menu.ancho; height: 1; color: Tema.resaltado }
        Text {
            visible: Avisos.todos.length === 0
            width: menu.ancho
            height: 70
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            text: Textos.t.sinNotificaciones
            color: Tema.textoSuave
            font { family: Tema.letra; pixelSize: Tema.tamano }
        }
        Flickable {
            visible: Avisos.todos.length > 0
            width: menu.ancho
            height: Math.min(contentHeight, 460)
            contentHeight: lista.implicitHeight + 6
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            Column {
                id: lista
                y: 6
                width: parent.width
                spacing: 6
                Repeater {
                    model: ScriptModel { values: Avisos.recientes }
                    Aviso {
                        required property var modelData
                        aviso: modelData
                        width: lista.width
                        color: Tema.fondo
                        onAbierto: menu.visible = false
                    }
                }
            }
        }
    }
}
