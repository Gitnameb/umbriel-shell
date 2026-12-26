# shell

Shell básica para Umbriel, hecha con Quickshell. Se amplía según haga falta.

    qs -p ~/shell

- `Barra.qml`: aplicaciones, escritorios, bandeja, modo, red, Bluetooth, sonido, avisos y hora.
- `Reloj.qml`: hora y fecha; al pulsarlo abre `Calendario.qml`.
- `BotonEthernet.qml`, `BotonWifi.qml`, `BotonBluetooth.qml`, `BotonAudio.qml`: sus botones y menús.
- `ClaveWifi.qml`: ventana que pide la contraseña de una red.
- `Simbolo.qml`: iconos propios de la barra.
- `Distro.qml`: logo de la distribución, para el botón de aplicaciones.
- `Escritorio.qml`: número de escritorio e iconos de sus ventanas.
- `MenuVentana.qml`: opciones de la aplicación y de la ventana al hacer clic derecho en su icono.
- `Ajustes.qml`: ajustes rápidos del cajón, con `Mosaico.qml` y `Deslizador.qml`.
- `Wifi.qml`, `ListaWifi.qml`, `ListaBluetooth.qml`: comunes a la barra y al cajón.
- `Brillo.qml`: brillo del monitor (necesita `ddcutil`).
- `Teclas.qml`: moverse con el teclado entre botones.
- `Lanzador.qml`: cajón con las aplicaciones, los ajustes rápidos y el cierre de sesión (`qs -p ~/shell ipc call lanzador alternar`).
- `Avisos.qml`: avisos recibidos; `Notificaciones.qml` muestra los emergentes, `BotonAvisos.qml` la campana con la
  lista y `Aviso.qml` cada tarjeta.
- `Fondo.qml`: fondo de pantalla.
- `Umbriel.qml`: estado y acciones por el socket de Umbriel.
- `Menus.qml`: qué menú está abierto, para cerrarlo al pulsar fuera.
- `Textos.qml`: textos de la shell, según el idioma del sistema.
- `Tema.qml`: colores y medidas.
