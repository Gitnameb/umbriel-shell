# shell

A basic desktop shell for Umbriel, built with Quickshell. It grows as needs come up.

    ~/shell/start.sh

To install it with its edit of Umbriel on a Debian 13 or testing without any desktop, see [install/README.md](install/README.md).

Toggle the launcher, for example from a keybind:

    qs -p ~/shell ipc call launcher toggle

## Settings

In `~/.config/umbriel-edit/shell.json`; changes apply right away:

    {
        "wallpaper": "/path/to/image.png",
        "barPosition": "bottom",
        "barStyle": "full",
        "panelBorder": "subtle",
        "autoHideBar": true,
        "keyboardLayouts": ["es", "us"],
        "keyboardLayout": "es"
    }

Most of them can be changed in the settings tab of the launcher. Options of Umbriel chosen there are kept in the same
file, under `umbriel`, and applied over its configuration, which is never written.

Without `keyboardLayouts`, the keyboard stays as Umbriel or the system configure it. Edited by hand, they apply
on starting.

The wallpaper can also be changed from the settings or with `qs -p ~/shell ipc call wallpaper set /path/to/image.png`.

## Files

- `Settings.qml`: reads and writes those settings.
- `Bar.qml`: applications, workspaces, tray, layout, network, Bluetooth, sound, notifications and time, as a full bar, a floating one or islands.
- `Clock.qml`: time, date and weather; each part opens its own tab of the launcher. On a birthday, `CandleTime.qml` writes the time with candles.
- `Internet.qml`: whether the connection has internet, which only NetworkManager with its connectivity package tells.
- `Wired.qml`: tells the network cable from a phone that shares its internet over USB.
- `NetworkButton.qml`: cable, phone over USB, Wi-Fi, hotspot and Bluetooth in one button, with what is on without any use dimmed.
- `Traffic.qml`: how fast data comes and goes, for the bar.
- `SoundButton.qml`: volume, and next to it the microphone, a camera, the screen or the location while a program uses them.
  `InUse.qml` knows which one; `usage-watch.py` watches the cameras and GeoClue for it (needs `python3-gi`).
  Browsers based on Chromium do not use GeoClue, so their location is not seen.
- `HeatAlerts.qml`: notifies when one of them stays too hot.
- `HardwareButton.qml`, `PartDetails.qml`, `StatRow.qml`: processor, graphics card and memory, with their menu; `Hardware.qml` reads the sensors (the
  graphics card needs a driver of the kernel, such as amdgpu).
- `Workspace.qml`: the icons of the windows of the workspace on screen, and the number of the others.
- `PrivateDns.qml`, with `PrivateDnsList.qml`, `PrivateDnsPage.qml` and `private-dns.py`: an encrypted server for the whole computer, with systemd-resolved.
  `private-dns-root.py` is the part that runs as root; the installer puts a copy in `/usr/local/lib/umbriel-edit`, and then it asks for no password.
- `Vpn.qml`, with `VpnList.qml`, `VpnsPage.qml`, `VpnPage.qml` and `vpn.py`: the VPNs of NetworkManager, also as a quick setting and in the bar.
- `DefaultAppsPage.qml`, `DefaultAppList.qml`: the browser, file manager, text editor and terminal to use, among the installed ones; `DefaultApps.qml` has
  them, and `default-apps.py` reads and changes them where every program looks (`mimeapps.list`, and `xdg-terminals.list` for the terminal).
- `terminal.sh`: opens the chosen terminal, with a command inside if there is one. If it is not installed any more, foot or any other one.
- `Themes.qml`: dark, light and by the time of day, and those that each person makes with a name, which are the ones that have colors of their own.
  `ThemePage.qml` has the list, and `ThemeEditor.qml` changes the one in use. `Appearance.qml` works out the colors from it.
- `edit-as-admin.py`: "Edit as administrator", what opens text files, with the icon of the editor of each person. Those that need no permission go
  straight to that editor (`--remove` leaves everything as before). Of the others it opens a copy of the file in the text editor of each person,
  asks for the password when it is saved, and puts it in its place. The previous ones stay in `/var/backups/umbriel-edit`, up to ten of each file.
- `AutostartPage.qml`, `AutostartAppPage.qml`, `AutostartSearch.qml`: what opens when logging in, and whether it failed. `Autostart.qml` has it and
  `autostart.py` does it, with the usual files of `~/.config/autostart`; its `--install` makes them all wait for the tray and lets the programs of
  Flatpak ask to be there (`config/umbriel-edit.portal`, which `usage-watch.py` answers).
- `Disks.qml`, `DisksButton.qml`, `DisksPage.qml`, `DiskPage.qml`, `DiskFormatPage.qml`, `DriveCard.qml` (a disk with its parts), `PartBar.qml` (a piece of its bar), `DiskKey.qml` (what its colors mean), `DrivePage.qml`, `DiskRow.qml`, `DiskPassword.qml`: memories and disks. `disks.py` mounts, ejects,
  formats and unlocks them through udisks, and writes in `/etc/fstab` the ones that are mounted when starting; `usage-watch.py` tells when one is plugged in.
- `Updates.qml`, `UpdatesPage.qml`, `UpdatePackagesPage.qml`: the updates of the repositories of apt and of Flatpak, inside About. `updates.py` finds
  them, without permission and once a day, with lists of its own in `~/.cache/umbriel-edit/updates` (43 MB), and installs all of them,
  or only one with its own button.
- `Icons.qml`: where the icon of each application is, also of those installed with the shell running, which Qt does not find, and of an AppImage
  without a menu entry, with `appimage.py`, which also puts in the menu the ones that are pinned.
- `Tasks.qml`: what is in progress, with how far it is: installations, what programs tell to the icons of Ubuntu and KDE (`LauncherEntry`), and
  notifications with a `value`. `TaskCard.qml` shows each one over the notifications, and `NotificationButton.qml` all of them as a ring.
- `ProgramInstaller.qml`: the window that installs a program: what it is, and whether it is new, an update or an older version. If it fails, it tells
  what was brought for it and stays. `deb-install.py` is for a double click on a `.deb` file, with apt: it never removes other programs, and a new one
  that fails is taken out. `flatpak-install.py` is for the button of Flathub (`flatpak+https://` links) and `.flatpakref` files. `remove-program.py` removes them, from the right-click
  menu of each application (`AppMenu.qml`), and has the list of what cannot be removed. `install_common.py`
  has what both share.
- `WindowMenu.qml`: menu on right click on a window icon, with the options of `WindowOptions.qml`.
- `Launcher.qml`: tabs with applications, notifications and `Calendar.qml`, quick settings and `PowerMenu.qml`, with the session actions; `RailTab.qml`
  is each tab.
- `QuickSettings.qml`: quick settings in the launcher, with `QuickTile.qml`, `TileGrid.qml` and `QuickSlider.qml`;
  `TileSwitch.qml` is the icon of both.
- `Keyboard.qml`: keyboard layouts, applied through Umbriel; `KeyboardList.qml` and `KeyboardSearch.qml` are their pages.
- `SettingsPanel.qml`: settings tab of the launcher, with a page for each section: `AppearancePage.qml`, `WallpaperPage.qml`, `BarPage.qml`, `NotificationsPage.qml`, `WindowsPage.qml`,
  `WindowButtonsPage.qml`, `WorkspacesPage.qml` (with `WorkspaceModes.qml`), `ScreenPage.qml` (with `ScreenModeList.qml` and `ScreenRotationList.qml`), `MousePage.qml`, `KeyboardPage.qml` and `AboutPage.qml`.
- `Screens.qml`: place, scale, mode and rotation of the screens. Without a scale chosen, it follows the resolution so that everything looks as in 1920 × 1080; `ScreenMap.qml` is where they are dragged; `ScreenPrompt.qml` asks whether to keep a change, or it goes back. Resolutions that the screen does not announce can be typed, and are saved by screen in `ownModes`.
- `UmbrielSettings.qml`: options of Umbriel changed there; `ConfigSwitch.qml`, `ConfigChoice.qml` and `ConfigSlider.qml`
  change one by its key. To add another one, use one of them in a page and list its key in `SettingsPanel.qml`.
- `Apps.qml`: which application a window belongs to. `AppMenu.qml` is the menu of each one in the launcher, and
  `app-location.sh` shows where it is installed.
- `AppsPage.qml`, `AppPage.qml`: every application, and what each one is allowed to do. `app-permissions.py` reads and changes what those from Flatpak can reach.
- `WindowRules.qml`: window rules added to those of Umbriel, for the title bar, the opacity and each window; `WindowRulesPage.qml` and
  `WindowRulePage.qml` choose the latter, with `ChoiceRow.qml`. After changing the window rules of the configuration, restart the shell.
- `Appearance.qml`, `AppearancePage.qml`, `ThemePage.qml`, `ColorSwatch.qml`, `ColorPicker.qml`: light or dark theme, accent color, also taken from the wallpaper and passed on to
  Umbriel, transparency, and blur, which is done by Umbriel. For menus to show only the wallpaper, Umbriel needs
  `appearance.blur.layer_popups_optimized`, which is not in the original.
- `NightLight.qml`, `NightLightPage.qml`: warmer colors at night, by hand or on a schedule; `night-light.py` changes the
  screens (needs `python3`).
- `Hotspot.qml`, `HotspotPage.qml`: shares the connection over Wi-Fi (needs NetworkManager and `dnsmasq-base`).
  `hotspot.sh` saves it and turns it on, `hotspot-channel.py` finds a 5 GHz channel where the card can
  share, and `hotspot-clients.py` tells who is connected; both use `nl80211.py`.
- `AutoOff.qml`, `AutoOffRow.qml`: turns off Wi-Fi, the hotspot and Bluetooth after some time without use.
  What is turned off, by hand or by this, stays off on the next start; the system keeps it (`rfkill` for Bluetooth).
- `WifiBand.qml`, `BandList.qml`: the band of a saved network or of the hotspot. `wifi-network.sh` reads the password that NetworkManager
  keeps for a network, to share it.
- `QrCode.qml`: code to scan with a phone (needs `qrencode`). `WifiSharePage.qml`: that of a saved network.
- `VirtualScreen.qml`, `VirtualScreenPage.qml`: a phone or a tablet as one more monitor, over VNC with a password and
  encryption (needs `wayvnc` and `openssl`, and `qrencode` for the code); `virtual-screen.sh` prepares the keys. With "Open games here", it adds rules to
  Umbriel, while it is on, for Steam and its games.
- `screen-picker.py`: makes the applications that ask for a screen, such as Steam for Steam Link, get the virtual one while it
  is on. It is used by putting its path in `chooser_cmd`, in `[screencast]` of `~/.config/xdg-desktop-portal-umbriel/config.toml`.
- `Wifi.qml`, `WifiList.qml`, `BluetoothDevices.qml`, `BluetoothList.qml`: networks and devices, shared by the bar and the
  launcher.
- `PageHeader.qml`, `ListRow.qml`, `EditRow.qml`, `ItemPage.qml`, `PageButton.qml`, `ScrollColumn.qml`, `Hint.qml`: what the pages of the
  quick settings are made of. `BluetoothPairing.qml` and `BluetoothComputer.qml` are pages of their own.
- `Sound.qml`: the icons of the volume and the microphone. `AudioSlider.qml`: volume of the sound output or input. `AudioList.qml`: choice of sound output or input.
  `AppSounds.qml`: who is playing something, and its volume; the wheel over a window icon in the bar moves it. `AppVolumes.qml`: the list of them.
- `WifiPassword.qml`: window that asks for a network password.
- `PolkitPrompt.qml`: window that asks for the password when a program needs permission to change the system. There can only be one program that does it
  in a session: with another one, such as `hyprpolkitagent`, that one asks. `systemctl --user mask hyprpolkitagent` leaves it to the shell from the next session on.
- `BluetoothPrompt.qml`: window to pair Bluetooth devices, with their codes, and to receive files.
  `bluetooth-agent.py` talks to BlueZ (needs `python3-gi`, and `bluez-obexd` for files).
- `AlertSounds.qml`: what the shell plays, which is the notifications, if they are wanted, and the alarms. `SoundVolumes.qml` has the two volumes, media and alerts,
  with `AlertSlider.qml` for the second one, and `AlertsPage.qml` chooses the sound of the notifications.
- `ClockPage.qml`: the clock of the launcher, with `AlarmForm.qml`, `TimerView.qml` and `StopwatchView.qml` at one side, and their lists at the other: `ClockCities.qml`, `AlarmList.qml`, `TimerList.qml` and `LapList.qml`.
  `Alarms.qml` knows when the alarms and the timers are due and makes them ring, with `pw-play` and the sounds of `sound-theme-freedesktop`; `LockAlarm.qml` shows them over the
  lock screen. `PlaceSearch.qml` looks for a city, here and for the weather. `qs -p ~/shell ipc call clock stop` or `snooze` answers to the one that rings.
- `Calendar.qml`: the calendar of the launcher, with `DayEvents.qml` for what there is on a day and `EventForm.qml` to add or change something.
  The form has a page for the repetitions (`EventRepeat.qml`), the reminders (`EventReminders.qml`), the rest (`EventMore.qml`), the time zone (`EventZone.qml`)
  and which days to change of what repeats (`EventScope.qml`); `EventWords.qml` tells them in words. Its pieces are `FormBox.qml`, `FormField.qml`, `FormChoices.qml`, `FormStepper.qml` and `WeekdayPicker.qml`.
  It uses both sides of the launcher: the month and, at the other side of the line, the chosen day.
  `GoogleCalendar.qml` keeps the events and gives the reminders, `google-calendar.py` talks to Google and `GoogleCalendarPage.qml` explains how
  to link it, and [docs/google-calendar.md](docs/google-calendar.md) in detail: each person makes a free key of their own. The key and the permission are only readable by the user, in
  `~/.local/share/umbriel-edit/calendar`. With `GOOGLE_CALENDAR_HOST` it uses another server, to try it without an account.
- `Weather.qml`: the weather, from [Open-Meteo](https://open-meteo.com), every half hour and only with a city chosen in `WeatherSettings.qml`.
  It is in the clock, on each day of the calendar and in `WeatherPage.qml`, a tab of the launcher. With `WEATHER_HOST` it uses another server, to try it.
- `Brightness.qml`: brightness of the monitor (needs `ddcutil`) or of a laptop (needs `brightnessctl`), also with
  `qs -p ~/shell ipc call brightness up` or `down`.
- `AppTheme.qml`: tells the applications whether the theme is light or dark. `Sun.qml`: when the sun sets and rises.
- `Notifications.qml`: received notifications; `NotificationPopups.qml` shows the popups, `NotificationButton.qml` the
  bell, `NotificationList.qml` the list in the launcher, `NotificationGroup.qml` those of one application and
  `NotificationCard.qml` each card. `NotificationPicture.qml` is its picture. `NotificationDot.qml` marks the applications with unseen ones.
- `NotificationsTab.qml`: the notifications tab with both sides, with `NotificationDetail.qml` at the right. `NotificationList.qml` is the one of low screens.
  `SiteIcons.qml` and `site-icons.py` find the icon of the pages that send none.
- `lock.sh`, `lock.qml`, `LockScreen.qml`, `pam/lock`: lock screen. It is a program apart from the shell, which `lock.sh` starts again if it stops:
  meanwhile Umbriel keeps everything hidden. `lock.sh preview` shows it in a window that Escape closes, to try changes or the password.
- `login.sh`, `login.qml`, `login-sessions.py`, `LoginChoice.qml`, `Users.qml`: the login screen, which is `LockScreen.qml` before a session. greetd runs a
  copy that install/modules/login.sh makes, so changes need `./install.sh --only login`. `login.sh preview` shows it in a window.
- `boot-disks.py`: the other disks to start from, in the login screen. It writes to UEFI, so there is a rule of polkit only for it.
- `Suspend.qml`, `AutoSuspend.qml`: suspend the computer without use, unless it is doing something: sound, a call, a download, an
  installation, the hotspot, the virtual screen, a timer or an alarm that is near.
- `suspend.sh`: locks the session and then suspends. When something else suspends the computer, `usage-watch.py` locks it first.
- `StartupPage.qml`, `boot-menu.sh`: show or hide the menu of GRUB.
- `LoginLook.qml`, `login-look.sh`: leave the wallpaper, color and keyboards where the login screen can read them.
- `Apps.qml`, `open-app.sh`: open each application under its own name, for portals to remember what each one was allowed to do.
- `AutoLock.qml`, `ScreenOff.qml`: lock the session and turn the screens off without use, unless a program
  asks not to (`usage-watch.py` tells); `LockPage.qml` and `MinutesList.qml` are their settings.
- `BluetoothReconnect.qml`: connects to the saved devices when Bluetooth turns on, if chosen.
- `Mobile.qml`: mobile network of a laptop with a SIM card (needs `modemmanager`, which the installer adds where there is a modem);
  `qs -p ~/shell ipc call mobile preview` shows a simulated one until `stop`.
- `PinnedApps.qml`, `PinnedAppsPage.qml`, `PinnedAppPage.qml`: windows whose icon stays in its place of the bar when they are closed, one slot for each; their
  floating windows open where they were, and they open when the session starts, once in each.
- `LightSensor.qml`: light around, for the automatic brightness of `Brightness.qml` in laptops with a sensor (needs `iio-sensor-proxy`, which
  the installer adds where there is one); `qs -p ~/shell ipc call light preview` simulates one until `stop`: the wheel over the icon changes the light.
- `Airplane.qml`, `AirplanePage.qml`: airplane mode. `PowerModes.qml`: the power modes, in the menu of the performance (needs `power-profiles-daemon`).
- `Battery.qml`, `BatteryButton.qml`, `BatteryIcon.qml`: battery of a laptop, in the bar and on the lock screen (needs `upower`). In a computer without one,
  `qs -p ~/shell ipc call battery preview` shows a simulated one until `stop`: the wheel over its icon changes the level and the middle button plugs it in. `BatteryAlerts.qml`: warns when it or a Bluetooth device runs low.
- `Clipboard.qml`, `ClipboardList.qml`, `ClipboardDetail.qml`, `clipboard.py`: what was copied, in its tab of the launcher (needs `wl-clipboard`),
  with what is chosen whole on the other side. Links are only shown: nothing is loaded until they are opened. Texts and images can be saved, in the folder `Clipboard` of the documents. It is only kept in memory, except what is pinned
  (in `~/.local/share/umbriel-edit/clipboard`), and never what password managers mark as secret.
- `Music.qml`: what is playing in any program, and its controls, also with `qs -p ~/shell ipc call music toggle`, `next` or `previous`.
  `MusicPage.qml` is its tab in the launcher, `MusicButton.qml` its place in the bar and `Cover.qml` its picture.
- `Lyrics.qml`: synchronized lyrics of the songs of this computer, which `lyrics.py` reads from their tags or from an `.lrc` file.
  `LyricsLine.qml` shows the current line in the bar and `LyricsList.qml` all of them in the tab.
- `LevelPopup.qml`: shows the volume or the brightness when the keys change them.
- `Wallpaper.qml`: background. `WallpaperPage.qml` chooses it among the images of a folder, each one a `Thumbnail.qml`; `choose-folder.py` asks for the folder.
- `Umbriel.qml`: state and actions through the Umbriel socket.
- `Shortcuts.qml`: the keyboard shortcuts of its configuration, shown next to what does the same.
- `TrayMenu.qml`: menu of a program in the tray, with the options that it gives.
- `BarMenu.qml`, `MenuPanel.qml`, `Menus.qml`, `Tooltip.qml`: menus and hover text next to the bar, which can be at the bottom or at the top.
- `ShellButton.qml`, `IconButton.qml`, `ToggleSwitch.qml`, `KeyNav.qml`: common controls and keyboard navigation. With `isSplit`, each icon of a `ShellButton` is pressed on its own.
- `SmoothWheel.qml`: the wheel of the mouse. Every list that scrolls has one, or a click just after the wheel would be lost.
- `ScreenKeyboard.qml`, `ScreenKeyboardPanel.qml`, `ScreenKeyboardKeys.qml`, `ScreenKeyboardKey.qml`, `ScreenKeyboardBar.qml`, `ScreenKeyboardClipboard.qml`, `ScreenKeyboardOptions.qml`: on-screen keyboard, with the letters
  of the layout in use. `screen-keyboard.py` presses its keys (needs `python3` and `libxkbcommon0`). It opens from the keyboard tile or
  with `qs -p ~/shell ipc call keyboard toggle` and, if chosen in its options, when a text field is touched (needs Umbriel Edit).
  Slide along the space bar to move the cursor, and to the left from the backspace to erase words. What was copied is in its bar.
  Drag it by the handle at its top to leave it floating, and back to the bottom to dock it. `ScreenKeyboardRoom.qml` makes room for it when the bar is at the top.
- `Glyph.qml`, `Drawings.qml`, `Distro.qml`: the shell's own icons and the distribution logo.
- `Theme.qml`: colors and sizes.
- `PanelBorder.qml`, `PanelRegion.qml`, `RoundRegion.qml`: painted border of the panels, like glass or with the accent color, and what the background effect covers.
- `TextShadow.qml`: shadow of the text when the panels are almost transparent.
- `Translations.qml`: the shell's texts, in English and Spanish.

- `install.sh`, `uninstall.sh`, `install/`: installer for Debian 13 and testing.
- `config/umbriel.toml`, `screenshot.sh`: the configuration of Umbriel that the installer sets up, and the screenshots of its shortcuts.

## Contributing

Why things are the way they are is in [docs/decisions.md](docs/decisions.md), and what went wrong before, why, and how it was solved in [docs/fixes.md](docs/fixes.md): add yours.

Code, comments and commit messages are in English. Every visible text goes in `Translations.qml`, never in the other
files. To add a language, copy the `en` list there and translate its values.

## License

[GPL-3.0](LICENSE) or later: use it, change it and share it. Whoever shares it, changed or not, has to share its code under the same license.
It is made for [Umbriel](https://github.com/noctalia-dev/umbriel), which is a project of its own with the MIT license, and it is not official.
