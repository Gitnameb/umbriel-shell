import QtQuick
import Quickshell
import Quickshell.Services.Notifications

// Tarjeta de un aviso, tanto emergente como en la lista.
Rectangle {
    id: raiz
    required property var aviso
    readonly property bool critico: aviso.urgency === NotificationUrgency.Critical
    readonly property bool encima: raton.containsMouse || cruz.encima
    readonly property string imagen: aviso.image || Quickshell.iconPath(aviso.appIcon, true)
        || Quickshell.iconPath(DesktopEntries.heuristicLookup(aviso.desktopEntry || aviso.appName)?.icon ?? "", true)
    signal abierto()

    implicitHeight: Math.max(contenido.implicitHeight, dibujo.visible ? 32 : 0) + 24
    radius: Tema.radio
    color: Tema.superficie
    border { width: 1; color: critico ? Tema.aviso : Tema.resaltado }

    MouseArea {
        id: raton
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: evento => {
            if (evento.button === Qt.RightButton) {
                raiz.aviso.dismiss();
            } else {
                raiz.abierto();
                Avisos.abrir(raiz.aviso);
            }
        }
    }
    Image {
        id: dibujo
        visible: raiz.imagen !== "" && status !== Image.Error
        x: 12
        y: 12
        width: 32
        height: 32
        sourceSize: Qt.size(64, 64)
        fillMode: Image.PreserveAspectFit
        source: raiz.imagen
    }
    Column {
        id: contenido
        x: dibujo.visible ? 56 : 14
        y: 12
        width: parent.width - x - 14
        spacing: 4
        Text {
            width: parent.width - 22
            text: `${raiz.aviso.appName}${raiz.aviso.appName ? " · " : ""}${Avisos.hora(raiz.aviso)}`
            textFormat: Text.PlainText
            elide: Text.ElideRight
            color: Tema.textoSuave
            font { family: Tema.letra; pixelSize: 11 }
        }
        Text {
            visible: text !== ""
            width: parent.width
            text: raiz.aviso.summary
            textFormat: Text.PlainText
            elide: Text.ElideRight
            color: Tema.texto
            font { family: Tema.letra; pixelSize: Tema.tamano; bold: true }
        }
        Text {
            visible: text !== ""
            width: parent.width
            text: raiz.aviso.body
            textFormat: Text.PlainText
            wrapMode: Text.Wrap
            maximumLineCount: 6
            elide: Text.ElideRight
            color: Tema.textoSuave
            font { family: Tema.letra; pixelSize: Tema.tamano }
        }
        Flow {
            visible: acciones.count > 0
            width: parent.width
            spacing: 6
            Repeater {
                id: acciones
                model: raiz.aviso.actions.filter(a => a.identifier !== "default")
                Boton {
                    required property var modelData
                    texto: modelData.text
                    colorTexto: Tema.acento
                    onPulsado: {
                        raiz.abierto();
                        modelData.invoke();
                    }
                }
            }
        }
    }
    Boton {
        id: cruz
        visible: raiz.encima
        anchors { top: parent.top; right: parent.right; margins: 5 }
        implicitHeight: 24
        margen: 3
        simbolo: "cerrar"
        colorTexto: Tema.textoSuave
        onPulsado: raiz.aviso.dismiss()
    }
}
