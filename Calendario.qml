import QtQuick

// Calendario del mes, en el idioma del sistema y con su primer día de la semana.
Column {
    id: raiz
    required property date hoy
    readonly property int celda: 36
    readonly property int primerDia: Qt.locale().firstDayOfWeek % 7
    // Día 1 del mes que se muestra.
    property date mes: new Date(hoy.getFullYear(), hoy.getMonth(), 1)
    readonly property bool mesActual: mes.getFullYear() === hoy.getFullYear() && mes.getMonth() === hoy.getMonth()

    function mover(meses) {
        mes = new Date(mes.getFullYear(), mes.getMonth() + meses, 1);
    }
    function volver() {
        mes = new Date(hoy.getFullYear(), hoy.getMonth(), 1);
    }

    width: celda * 7
    spacing: 4

    component Letra: Text {
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        color: Tema.texto
        font { family: Tema.letra; pixelSize: Tema.tamano }
    }

    Item {
        width: parent.width
        height: 28
        Letra {
            x: 10
            height: parent.height
            text: {
                const nombre = Qt.locale().toString(raiz.mes, "MMMM yyyy");
                return nombre[0].toUpperCase() + nombre.slice(1);
            }
            font { pixelSize: 15; weight: Font.DemiBold }
        }
        Row {
            anchors.right: parent.right
            Boton { visible: !raiz.mesActual; texto: Textos.t.hoy; colorTexto: Tema.acento; onPulsado: raiz.volver() }
            Boton { simbolo: "atras"; margen: 5; onPulsado: raiz.mover(-1) }
            Boton { simbolo: "adelante"; margen: 5; onPulsado: raiz.mover(1) }
        }
    }
    Row {
        Repeater {
            model: 7
            Letra {
                required property int index
                width: raiz.celda
                height: 22
                text: Qt.locale().standaloneDayName((raiz.primerDia + index) % 7, Locale.ShortFormat)
                color: Tema.textoSuave
                font.pixelSize: 11
            }
        }
    }
    Grid {
        columns: 7
        // Siempre seis semanas, para que el panel no cambie de alto.
        Repeater {
            model: 42
            Rectangle {
                id: casilla
                required property int index
                readonly property date dia: {
                    const hueco = (raiz.mes.getDay() - raiz.primerDia + 7) % 7;
                    return new Date(raiz.mes.getFullYear(), raiz.mes.getMonth(), 1 - hueco + index);
                }
                readonly property bool esHoy: dia.toDateString() === raiz.hoy.toDateString()
                width: raiz.celda
                height: 32
                radius: Tema.radio
                color: esHoy ? Tema.acento : "transparent"
                Letra {
                    anchors.fill: parent
                    text: casilla.dia.getDate()
                    color: casilla.esHoy ? Tema.fondo : casilla.dia.getMonth() === raiz.mes.getMonth() ? Tema.texto : Tema.textoSuave
                    opacity: casilla.esHoy || casilla.dia.getMonth() === raiz.mes.getMonth() ? 1 : 0.5
                    font.weight: casilla.esHoy ? Font.Bold : Font.Normal
                }
            }
        }
    }
    WheelHandler { acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad; onWheel: evento => raiz.mover(evento.angleDelta.y > 0 ? -1 : 1) }
}
