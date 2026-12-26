import QtQuick

// Wifi: el icono muestra la señal y el menú, las redes cercanas.
Boton {
    id: raiz
    visible: Wifi.equipo !== null
    simbolo: Wifi.simbolo
    colorTexto: Wifi.red ? Tema.texto : Tema.textoSuave
    activo: menu.visible
    onPulsado: Menus.alternar(menu)

    Etiqueta { ancla: raiz; visible: raiz.encima && !menu.visible; texto: `Wi-Fi: ${Wifi.red?.name ?? Textos.t.sinConexion}` }
    MenuBarra {
        id: menu
        ancla: raiz
        ListaWifi { activa: menu.visible }
    }
    Connections {
        target: Wifi
        function onVaAPedirClave() { menu.visible = false; }
    }
}
