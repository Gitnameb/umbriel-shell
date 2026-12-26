import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Notifications

PanelWindow {
    id: raiz
    visible: servidor.trackedNotifications.values.length > 0
    anchors { top: true; right: true }
    margins { top: 12; right: 12 }
    implicitWidth: 360
    implicitHeight: Math.max(1, columna.implicitHeight)
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "umbriel-shell-notificaciones"

    NotificationServer {
        id: servidor
        actionsSupported: true
        imageSupported: true
        onNotification: aviso => aviso.tracked = true
    }

    Column {
        id: columna
        width: parent.width
        spacing: 8
        Repeater {
            model: servidor.trackedNotifications
            Rectangle {
                id: tarjeta
                required property var modelData
                readonly property bool critica: modelData.urgency === NotificationUrgency.Critical
                width: columna.width
                height: contenido.implicitHeight + 24
                radius: Tema.radio
                color: Tema.superficie
                border { width: 1; color: critica ? Tema.aviso : Tema.resaltado }

                // Las críticas esperan a que se cierren a mano.
                Timer {
                    running: !tarjeta.critica && tarjeta.modelData.expireTimeout !== 0 && !zona.containsMouse
                    interval: tarjeta.modelData.expireTimeout > 0 ? tarjeta.modelData.expireTimeout : 6000
                    onTriggered: tarjeta.modelData.expire()
                }
                MouseArea {
                    id: zona
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    onClicked: evento => {
                        const abrir = tarjeta.modelData.actions.find(a => a.identifier === "default");
                        if (evento.button === Qt.LeftButton && abrir) {
                            abrir.invoke();
                        }
                        tarjeta.modelData.dismiss();
                    }
                }
                Column {
                    id: contenido
                    x: 14
                    y: 12
                    width: parent.width - 28
                    spacing: 4
                    Text {
                        width: parent.width
                        text: tarjeta.modelData.summary || tarjeta.modelData.appName
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        color: Tema.texto
                        font { family: Tema.letra; pixelSize: Tema.tamano; bold: true }
                    }
                    Text {
                        visible: text !== ""
                        width: parent.width
                        text: tarjeta.modelData.body
                        textFormat: Text.PlainText
                        wrapMode: Text.Wrap
                        maximumLineCount: 6
                        elide: Text.ElideRight
                        color: Tema.textoSuave
                        font { family: Tema.letra; pixelSize: Tema.tamano }
                    }
                    Row {
                        spacing: 6
                        Repeater {
                            model: tarjeta.modelData.actions.filter(a => a.identifier !== "default")
                            Boton {
                                required property var modelData
                                texto: modelData.text
                                colorTexto: Tema.acento
                                onPulsado: modelData.invoke()
                            }
                        }
                    }
                }
            }
        }
    }
}
