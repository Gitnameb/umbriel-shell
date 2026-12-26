import QtQuick
import QtQuick.Shapes

// Iconos propios de la barra, dibujados con líneas para que tomen el color que haga falta. No dependen del tema.
Item {
    id: raiz
    property string nombre: ""
    property color color: Tema.texto
    property int lado: 18

    readonly property string altavoz: "M3.5 9.5h3.5l5-4.5v14l-5-4.5h-3.5z"
    readonly property string microfono: "M12 3a3 3 0 0 1 3 3v5a3 3 0 0 1-6 0v-5a3 3 0 0 1 3-3z M6 11a6 6 0 0 0 12 0 M12 17v4"
    readonly property string campana: "M6 10a6 6 0 0 1 12 0c0 5 2 6.5 2 6.5h-16s2 -1.5 2 -6.5z M10 20.2a2.3 2.3 0 0 0 4 0"
    readonly property string raya: " M4 4l16 16"
    readonly property var ondas: ["M12 19h0.01", "M8.8 15.4a4.5 4.5 0 0 1 6.4 0", "M5.8 12a8.8 8.8 0 0 1 12.4 0", "M2.8 8.6a13 13 0 0 1 18.4 0"]
    // Cada icono: lo que va a pleno color y, si acaso, lo que va atenuado.
    readonly property var dibujos: ({
        "volumen-0": [altavoz],
        "volumen-1": [altavoz + " M15.5 9.2a4 4 0 0 1 0 5.6"],
        "volumen-2": [altavoz + " M15.5 9.2a4 4 0 0 1 0 5.6 M18.3 6.4a8 8 0 0 1 0 11.2"],
        "volumen-mudo": [altavoz + " M16 9.5l5 5 M21 9.5l-5 5"],
        "microfono": [microfono],
        "microfono-mudo": [microfono + raya],
        "wifi-0": [ondas[0], ondas.slice(1).join(" ")],
        "wifi-1": [ondas.slice(0, 2).join(" "), ondas.slice(2).join(" ")],
        "wifi-2": [ondas.slice(0, 3).join(" "), ondas[3]],
        "wifi-3": [ondas.join(" ")],
        "wifi-no": [ondas.join(" ") + raya],
        "ethernet": ["M3.5 5h17v14h-4v-3h-9v3h-4z M8 5v4 M12 5v4 M16 5v4"],
        "bluetooth": ["M7 7.5l10 9l-5 4.5v-18l5 4.5l-10 9"],
        "campana": [campana],
        "campana-no": [campana + raya],
        "cerrar": ["M7 7l10 10 M17 7l-10 10"],
        "salir": ["M14 4h-8v16h8 M10.5 12h9.5 M16.5 8.5l3.5 3.5l-3.5 3.5"],
        "reiniciar": ["M19.5 12a7.5 7.5 0 1 1 -2.2 -5.3l2.2 2.2 M19.5 4v4.9h-4.9"],
        "apagar": ["M12 3v8 M7 6.2a8 8 0 1 0 10 0"],
        "atras": ["M14.5 6l-6 6l6 6"],
        "adelante": ["M9.5 6l6 6l-6 6"],
        "sol": ["M12 8a4 4 0 1 1 0 8a4 4 0 0 1 0 -8 M12 2.5v2 M12 19.5v2 M2.5 12h2 M19.5 12h2 M5.3 5.3l1.4 1.4 M17.3 17.3l1.4 1.4 M5.3 18.7l1.4 -1.4 M17.3 6.7l1.4 -1.4"],
        "energia": ["M13 3l-8 11h6l-1 7l8 -11h-6z"],
        "candado": ["M6 11h12v9h-12z M8.5 11v-3a3.5 3.5 0 0 1 7 0v3"]
    })
    readonly property var dibujo: dibujos[nombre] ?? []

    implicitWidth: lado
    implicitHeight: lado

    component Trazo: ShapePath {
        property alias trazado: linea.path
        fillColor: "transparent"
        strokeWidth: 1.9
        capStyle: ShapePath.RoundCap
        joinStyle: ShapePath.RoundJoin
        PathSvg { id: linea }
    }
    Shape {
        width: 24
        height: 24
        scale: raiz.lado / 24
        transformOrigin: Item.TopLeft
        preferredRendererType: Shape.CurveRenderer
        Trazo { strokeColor: raiz.color; trazado: raiz.dibujo[0] ?? "" }
        Trazo { strokeColor: Qt.alpha(raiz.color, 0.3); trazado: raiz.dibujo[1] ?? "" }
    }
}
