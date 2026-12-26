import QtQuick
import Quickshell

// Menú de clic derecho de una ventana: lo que ofrece su aplicación y lo que puede hacer Umbriel con ella.
MenuBarra {
    id: raiz
    required property var ventana
    required property var app
    readonly property var escritorio: Umbriel.escritorios.find(e => e.id === ventana.workspace) ?? null
    readonly property int ancho: 230

    haciaLaDerecha: true

    // Estas acciones de Umbriel solo actúan sobre la ventana enfocada.
    function conFoco(accion, campos) {
        if (!ventana.active) {
            Umbriel.accion("window-focus", { window: ventana.id });
        }
        Umbriel.accion(accion, campos);
    }
    function conId(accion) {
        Umbriel.accion(accion, { window: ventana.id });
    }

    component Opcion: Boton {
        width: raiz.ancho
        anchoMaximo: raiz.ancho
        onPulsado: raiz.visible = false
    }
    component Linea: Item {
        width: raiz.ancho
        height: 7
        Rectangle { y: 3; width: parent.width; height: 1; color: Tema.resaltado }
    }

    // Las aplicaciones declaran estas opciones en su archivo .desktop.
    Repeater {
        model: raiz.app?.actions ?? []
        Opcion {
            required property var modelData
            texto: modelData.name
            onPulsado: modelData.execute()
        }
    }
    Opcion {
        visible: raiz.app !== null && !raiz.app.actions.some(a => a.id === "new-window")
        texto: Textos.t.abrirOtra
        onPulsado: raiz.app.execute()
    }
    Linea { visible: raiz.app !== null }

    Opcion {
        visible: (raiz.ventana.minimizable || raiz.ventana.minimized) ?? false
        texto: raiz.ventana.minimized ? Textos.t.mostrar : Textos.t.minimizar
        onPulsado: raiz.conId(raiz.ventana.minimized ? "window-focus" : "window-minimize")
    }
    Opcion {
        texto: raiz.ventana.maximized ? Textos.t.desmaximizar : Textos.t.maximizar
        onPulsado: raiz.conFoco(raiz.ventana.maximized_to_edges
            ? "window-toggle-maximize-to-edges" : "window-toggle-maximize")
    }
    Opcion {
        texto: raiz.ventana.fullscreen ? Textos.t.salirPantallaCompleta : Textos.t.pantallaCompleta
        onPulsado: raiz.conFoco("window-toggle-fullscreen")
    }
    Opcion {
        visible: raiz.escritorio !== null && raiz.escritorio.layout !== "stacking"
        texto: raiz.ventana.floating ? Textos.t.mosaico : Textos.t.flotar
        onPulsado: raiz.conId("window-toggle-floating")
    }
    Opcion {
        texto: raiz.ventana.fixed_resolution ? Textos.t.quitarResolucionFija : Textos.t.resolucionFija
        onPulsado: raiz.conFoco("window-toggle-fixed-resolution")
    }
    Linea {}
    Text {
        x: 8
        height: 22
        verticalAlignment: Text.AlignVCenter
        text: Textos.t.moverEscritorio
        color: Tema.textoSuave
        font { family: Tema.letra; pixelSize: Tema.tamano }
    }
    Flow {
        width: raiz.ancho
        Repeater {
            model: Umbriel.escritorios.filter(e => e.output === raiz.ventana.output)
            Boton {
                required property var modelData
                texto: modelData.name
                enabled: modelData.id !== raiz.ventana.workspace
                colorTexto: enabled ? Tema.texto : Tema.acento
                onPulsado: {
                    raiz.visible = false;
                    raiz.conFoco("window-move-to-workspace-silent", { workspace: modelData.index, output: modelData.output });
                }
            }
        }
    }
    Linea {}
    Opcion {
        texto: Textos.t.cerrar
        colorTexto: Tema.aviso
        onPulsado: raiz.conId("window-close")
    }
}
