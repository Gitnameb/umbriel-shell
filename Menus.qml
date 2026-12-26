pragma Singleton
import Quickshell

// Lleva la cuenta del menú abierto. Umbriel cierra un menú al pulsar en otra aplicación, pero no al pulsar en el
// fondo o la barra, que son de la propia shell: esos llaman a cerrar().
Singleton {
    property var abierto: null
    property var recienCerrado: null

    function cerrar() {
        recienCerrado = abierto;
        if (abierto) {
            abierto.visible = false;
        }
    }
    // Para botones: el segundo clic cierra, y ya lo hizo al pulsar.
    function alternar(menu) {
        if (recienCerrado !== menu) {
            menu.visible = true;
        }
        recienCerrado = null;
    }
}
