import QtQuick
import Quickshell

// Reloj de la barra: hora y día de la semana a un lado; día, mes y año al otro. Al pulsarlo se abre el calendario.
Rectangle {
    id: raiz
    implicitWidth: fila.implicitWidth + 16
    implicitHeight: 34
    radius: Tema.radio
    color: menu.visible || raton.containsMouse ? Tema.resaltado : "transparent"

    function parte(formato) {
        return Qt.locale().toString(reloj.date, formato).replace(".", "").toUpperCase();
    }

    component Letrero: Text {
        lineHeightMode: Text.FixedHeight
        color: Tema.texto
        font { family: Tema.letra; weight: Font.DemiBold }
    }
    component Pequeno: Letrero {
        lineHeight: 9
        color: Tema.textoSuave
        font { pixelSize: 8; letterSpacing: 1 }
    }

    SystemClock { id: reloj; precision: SystemClock.Minutes }

    MouseArea {
        id: raton
        anchors.fill: parent
        hoverEnabled: true
        onClicked: Menus.alternar(menu)
    }
    MenuBarra {
        id: menu
        ancla: raiz
        onVisibleChanged: calendario.volver()
        Calendario { id: calendario; hoy: reloj.date }
    }
    Row {
        id: fila
        anchors.centerIn: parent
        spacing: 8

        Column {
            anchors.verticalCenter: parent.verticalCenter
            Letrero {
                anchors.right: parent.right
                text: raiz.parte("HH:mm")
                lineHeight: 21
                font.pixelSize: 21
            }
            Pequeno { anchors.right: parent.right; text: raiz.parte("dddd") }
        }
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: 1
            height: 28
            color: Qt.lighter(Tema.resaltado, 1.4)
        }
        Column {
            anchors.verticalCenter: parent.verticalCenter
            Letrero {
                text: raiz.parte("d")
                lineHeight: 13
                font.pixelSize: 13
            }
            Pequeno { text: raiz.parte("MMM") }
            Pequeno { text: raiz.parte("yyyy") }
        }
    }
}
