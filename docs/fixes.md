# Fixes

What went wrong, why, and how it was solved, newest first. For whoever touches the same thing later.

## A title that changes made the shell work out all the windows

2027-01-01 · `Umbriel.qml`, `Workspace.qml`, `WindowRulePage.qml`

- **What.** With a terminal that shows something in progress in its title, the shell never rested: 3.5 % of a core with 10 changes a second.
- **Why.** Umbriel tells all the windows again for each title, and the icons, their order and the pinned ones were worked out again each time.
- **How.** If only titles changed, only the titles are updated, in `Umbriel.titles`. It is 1.8 % now.

## The private DNS still asked for the password after running the installer

2026-12-31 · `install/modules/network.sh`

- **Why.** polkit only watches the folders that were there when it started, and `/etc/polkit-1/actions` was not. It went on ignoring ours until the next start.
- **How.** The installer tells it to read everything again.

## Changing the private DNS a few times left no names at all

2026-12-31 · `private-dns.py`, `install/modules/packages.sh`

- **What.** While it was being made: after five changes in a row, no site could be found.
- **Why.** systemd refuses to start a service that has started too often, and systemd-resolved was left stopped.
- **How.** The count is cleared before each change. Besides, the new server has to answer, or the one from before is put back, whatever fails.
- **Also.** systemd-resolved takes the names over as soon as it is installed, knowing no server: the rest of the installation could not be downloaded.
  The installer tells it, in `/run` and until the computer restarts, those there were.

## The installer could lose the names of the Internet halfway

2026-12-31 · `install/modules/packages.sh`

- **What.** On a Debian just installed, the downloads failed from the second group of packages on: "Temporary failure resolving".
- **Why.** NetworkManager starts as soon as it is installed. Without a network of its own, it writes an empty `/etc/resolv.conf` over the one of the
  network that there was. Sometimes the other one wrote it again in time, so it did not always fail.
- **How.** Until the computer restarts, NetworkManager is told to leave the names alone, in `/run`, which is gone by itself. Then it takes the network over.

## Resolutions of another shape were stretched

2026-12-31 · Umbriel Edit, `src/output/scaling_mode.cpp`

- **What.** With 1920 × 864 typed by hand, the picture filled the whole screen, deformed, instead of having black bars.
- **Why.** The resolution went to the monitor as it was, and many monitors stretch it. The graphics card can fit it, but nobody asked it to.
- **How.** Umbriel sets the "scaling mode" of the connector to "Full aspect" when the shape is another one. The card then sends the native
  resolution and rate. Where the driver does not have it, only the menu of the monitor can do it. Seen on a real screen.

## Scrolling a page moved its sliders

2026-12-31 · `QuickSlider.qml`

- **What.** Going down a page of the settings with the wheel, a slider under the pointer changed instead of the page going on.
- **Why.** The wheel worked anywhere over a slider. There was a guard, but only for a third of a second after the last turn and while the pointer
  did not move.
- **How.** In a page that scrolls, the wheel is for the page until the slider is chosen by pressing it, which shows its border. Where nothing
  scrolls, such as the volume and the brightness of the launcher, it works at once as before.

## Kate with black icons over black

2026-12-31 · `install/modules/packages.sh`

- **What.** On a clean Debian with the dark theme, most of the icons of Kate could not be seen.
- **Why.** The icons are black, and a piece of KDE paints them with the color of the text. It is in a package that is only recommended
  (`libkf6iconthemes-bin`), and the installer does not take the recommended ones.
- **How.** It is installed with Kate. It takes 68 kB, and works in light and in dark.

## Applications in light after logging out and in again

2026-12-31 · `start.sh`

- **What.** Coming back soon after closing the session, some applications were light with the dark theme, and changed on their own after 2 minutes.
- **Why.** They ask the portal of the desktop for the theme, and it did not answer. When the session closed, D-Bus tried to start a piece of it
  (`xdg-desktop-portal-gtk`) without a screen. It failed, but D-Bus kept waiting for it for 2 minutes, and so did whoever asked for it.
- **How.** The shell starts the portal by its services when the session opens. As soon as it is there, D-Bus stops waiting.

## Windows without the icon of their program

2026-12-31 · `Apps.qml`, `Icons.qml`, `appimage.py`

- **What.** Disks, of GNOME, had the icon of any program in the bar.
- **Why.** Its window says "gnome-disks", its menu entry is "org.gnome.DiskUtility", and nothing in it tells that they are the same.
- **How.** When the name does not help, what matters is what runs: the only entry that runs that program, the Flatpak it belongs to, or the
  unit where the launcher opened it, which has the name of the entry. What a terminal opened does not count as the terminal.

## An ejected memory could not be mounted again

2026-12-31 · `disks.py`, `Disks.qml`

- **What.** After ejecting it, it was not in the list until it was unplugged and plugged in again.
- **Why.** Ejecting also cut its power, and for the computer it was not there any more.
- **How.** It is only closed, and stays in the list. Turning it off is another button.

## The pin options of a window opened an empty page

2026-12-31 · `WindowMenu.qml`, `Menus.qml`

- **What.** "Pin options", in the menu of a window, showed a page with nothing.
- **Why.** `Menus.openPage()` is for the quick settings, and that page belongs to the settings.
- **How.** `Menus.openSettings()`, which the notification of the updates uses too.

## Programs that open with the session seemed not to

2026-12-31 · `autostart.py`, `usage-watch.py`

- **What.** Easy Effects and others stayed hidden and without an icon in the tray. And the programs of Flatpak could not turn on their own option to
  start with the system.
- **Why.** Many only look for the tray when they open, and systemd opens them at the same time as the shell. The portal, for its part, only offers
  that option if some program answers to `org.freedesktop.impl.portal.Background`, which only GNOME and KDE bring.
- **How.** A systemd rule for `app-@autostart.service` waits for the tray. The helper that is always running answers to the portal, that does the rest.

## "Open its location" opened a file manager that was uninstalled

2026-12-31 · `app-location.sh`, `remove-program.py`, `ProgramInstaller.qml`

- **What.** It opened Thunar, already uninstalled, and with Arke as the default one.
- **Why.** Thunar stays in the background, and removing its files does not stop it. It went on answering to `org.freedesktop.FileManager1`, which only
  one program can do, and nobody looked at whether it was the default one.
- **How.** That service is only used if it is of the default file manager; otherwise that one opens the folder. And uninstalling a program stops the user
  services that it brought, unless they have a window open. Arke 0.14.1 opens the folder without selecting the file: it does not take that service.

## A pinned application had two icons, and a path with "%" did not open

2026-12-31 · `PinnedApps.qml`, `Apps.qml`

- **What.** Opened from the menu after closing the last window, a pinned application had its icon twice in the bar. Another one, with "%" in the path of
  its program, did not open.
- **Why.** With no window left, the slot of the last one went on being taken. And menu entries write "%" as "%%", which Quickshell leaves as it is.
- **How.** Only the slots of open windows count, and "%%" is read as "%".

## An AppImage had its icon in the menu but not in the bar

2026-12-31 · `Apps.qml`

- **What.** PineconeMC, added with Gear Lever, had the icon of any program in the bar, the window rules and the notifications.
- **Why.** Its menu entry is named after the file and says `ElyPrismLauncher`, but its window says `io.github.elyprismlauncher.ElyPrismLauncher`.
- **How.** If nothing has the whole name, its last part is compared too. Without Gear Lever there is no entry at all: then the icon that the AppImage
  carries inside is copied while it is open (`appimage.py`).

## A program just installed had no icon

2026-12-31 · `Icons.qml`

- **What.** Its icon was missing from the menu, the bar and the tray until the shell started again.
- **Why.** Qt remembers which icons do not exist, and does not look again.
- **How.** When there is a new program whose icon Qt does not find, the shell looks for it in the folders of the icons.

## Links and files that the browser could not open

2026-12-31 · `install_common.py`, `edit-as-admin.py`

- **What.** From the browser, the button of Flathub did nothing. `.deb` and text files would have failed too, although they opened from the file manager.
- **Why.** The path was between quotes in the menu entry, and `xdg-open` does not understand them.
- **How.** The quotes are only there if the path has spaces.

## Flatpak did not ask for the password

2026-12-31 · `flatpak-install.py`

- **What.** Without Flathub in the system, the installation ended at once: "not allowed for user".
- **Why.** The option that says yes to everything (`-y`) also stops it from asking for permission.
- **How.** Without that option, its questions are answered one by one.

## A program that fails to install

2026-12-31 · `deb-install.py`

- **What.** After a badly made `.deb`, the next ones said that they could not be installed, although they were.
- **Why.** The first one was left half installed, and apt fails each time that it finds it there.
- **How.** A new program that fails is taken out, and each one is judged by whether it is installed, not by how apt ends.

## With a color in the panels, all the text had the same tone

2026-12-30 · `Theme.qml`, `Clock.qml`

- **What.** The month and the year of the clock, and every secondary text, were almost as strong as the main one. And on a birthday the weekday could not be read over a light panel.
- **Why.** The secondary text got closer to the main one with the intensity of the color, up to 70 %, for it to be always readable.
- **How.** It is now the main one mixed with the color of the panel, as far as it can go: a contrast of at least 3.6, or 4.5 with transparency. On a birthday the weekday only takes the color of the candle over dark panels.

## Shuffle and repeat looked on when they were not, and off when they were on

2026-12-30 · `MusicMode.qml`, `MusicPage.qml`

- **What.** With Spotify outside of a playlist, where it blocks them, both buttons were as always and stayed on when pressed. And with a gray accent, one that was on looked dimmer than one that was off.
- **Why.** MPRIS has no way to say that a mode is blocked, and Quickshell takes for granted the value that it asks for. What was on only took the color of the accent.
- **How.** A bit after pressing one, the program is asked for its real value. If it did nothing, the button goes back to it and is dimmed until the next song; it cannot be known before pressing it. What is on has a filled circle.

## A timer told its end twice

2026-12-30 · `Alarms.qml`

- **What.** If the shell had been restarted with a timer running, two notifications appeared at once.
- **Why.** What is read from the file of the settings is another object each time, so the timer that had ended was not recognized and stayed for one more turn.
- **How.** They are compared by their id.

## The wheel did not change the numbers of the clock

2026-12-30 · `BigNumber.qml`, `TimerView.qml`

- **What.** In alarms and timers only the arrows of the keyboard did. Also, choosing another timer of the list wrote an error to the log.
- **Why.** A `WheelHandler` only takes a mouse unless told otherwise, and Qt does not always tell it from a touchpad. The error, because choosing makes the list again and the row was still using it.
- **How.** It takes the wheel of any device, as `SmoothWheel.qml` does, and choosing goes last.

## The login screen appeared again after the password

2026-12-30 · `login.qml`

- **What:** with the right password it closed, appeared again, and 5 seconds later the session started on its own.
- **Why:** it quit while it was still locked. Quickshell 0.3.2 then ends with an error, and `login.sh` took it for a failure and showed it again. greetd had already accepted the password and was waiting for it to close; after 5 seconds it closed it.
- **How:** it unlocks first and quits later. Tried with Quickshell 0.3.0 and 0.3.2, typing the password. A test that logs in on its own does not see this.

## apt refused to install Wine, KDE and others ("held broken packages")

2026-12-30 · `install/modules/families.sh`

- **What:** with the desktop installed, some programs could not be: Wine of 32 bits, KDE, `pipewire-jack` or what GTK programs need to be compiled.
- **Why:** part of the desktop comes from the backports. The packages of a family (Mesa, PipeWire, Wayland...) need the same version, also between 32 and 64 bits. apt looks for the missing ones in Debian 13, finds another version and refuses.
- **How:** if a family already comes from the backports, apt looks there for the rest of it. It is a normal preferences file of apt, and a script that writes it again after each change of the packages. Nothing is left running.
- **Why this way:** with `-t trixie-backports`, or choosing the repository in a window, one has to know where each piece comes from, and the next program fails again. Giving all the backports preference would change programs that work well with those of Debian 13.
- **What it means:** those families are updated from the backports. `./install.sh --only families --families off` turns it off.

## Programs of 32 bits that use ALSA had no sound

2026-12-30 · `install/modules/packages.sh`

- **What:** after a clean installation, a program of 32 bits that only knows ALSA had no sound.
- **Why:** Debian sends them to `pipewire-alsa`, which cannot be installed in 32 bits: PipeWire 1.6.9 is not in the backports for them, as it needs `libonnxruntime-dev`, and Debian does not have it in 32 bits.
- **How:** `/etc/alsa/conf.d/99-umbriel-edit.conf` sends them to PulseAudio, which PipeWire also answers. Tried with `aplay` of 32 and 64 bits.

## The installer failed on a Debian installed from a DVD or without network

2026-12-30 · `install/modules/packages.sh`, `versions.sh`, `common.sh`

- **What:** from a DVD, the disc is left as a repository and `apt-get update` fails without it. Without network there may be no repository.
- **How:** the disc is disabled, with a copy of the list, and Debian is added if it is missing.
- **Also:** the source code of testing is asked for by that word, not as `forky`, and read apart from the system. When testing changes its name, `apt update` does not complain.

## The portal stayed in its development version

2026-12-30 · `install/modules/versions.sh`

- **What:** going from `--packages git-dev` to `release`, the portal of Umbriel was still the one of development.
- **Why:** `release` only makes Quickshell and WirePlumber, and nothing took the portal back.
- **How:** `release` first goes back to the portal published. Tried going through the three options in a row.

## The installer could not make Quickshell or WirePlumber

2026-12-30 · `install/modules/versions.sh`

- **What:** `./install.sh --only versions --packages new` said "Directory nonexistent" and made none of them. The programs that there were stayed.
- **Why:** it writes what happens in `~/.cache/umbriel-edit`, and that folder was created later. In the virtual machine it was already there, from compiling Umbriel.
- **How:** it creates the folder before anything else. Tried after deleting it. The installer has to be tried without what previous tries left.

## The session was not locked when something else suspended the computer

2026-12-30 · `usage-watch.py`, `lock.sh`, `suspend.sh`

- **What:** only the button of the menu locked before suspending. Closing the lid, the key to suspend or `systemctl suspend` did not, so it would wake up without asking for the password.
- **Why:** nothing listened to the notice that logind gives before sleeping.
- **How:** `usage-watch.py`, which was already running, asks logind to wait (a `delay` inhibitor), locks with `lock.sh wait` and lets it go on when everything is covered. logind waits up to 5 seconds. Tried with a false logind: 1.1 s with a simulated lock screen that takes 1.

## Nobody asked for the password after removing the other program

2026-12-30 · `PolkitPrompt.qml`

- **What:** with `hyprpolkitagent` stopped and the shell reloaded, `pkexec` asked in the terminal instead of in the window.
- **Why:** there can only be one agent in a session. The shell was turned down at the start, and Quickshell does not try again: on a reload it hands over the same agent, still unregistered. Besides, `touch` does not reload it, since it ignores files whose content did not change.
- **How:** a second after loading, an agent that is not registered is replaced by a new one, once. So a reload is enough.

## The menus of the launcher ignored the transparency

2026-12-30 · `LauncherMenu.qml`, `PowerMenu.qml`, `AppMenu.qml`, `Launcher.qml`, `Theme.qml`

- **What:** with transparency, the menu to shut down and the one of the right click on an application were solid black over a translucent launcher.
- **Why:** they were drawn inside the window of the launcher. Umbriel only blurs what is behind a window, so there a translucent menu would have shown the list under it, and they had a solid color to be readable.
- **How:** both are now a small window of their own, `LauncherMenu.qml`, like the menus of the bar. Their color is that of the panels, as in the menus of the bar. A darker one was tried and looked out of place. Only without a background effect it is still solid (`Theme.menuOverPanel`). The arrow keys now move through their options as soon as they open.

## Things left halfway when the shell reloads

2026-12-30 · `Screens.qml`, `BluetoothPairing.qml`, `bluetooth-agent.py`, `HeatAlerts.qml`

- **What.** Looking for others like the one below. A resolution being tried stayed for good, a search for Bluetooth devices could go on and keep it from turning off by itself, files could stop arriving by Bluetooth, and the warning of heat was repeated.
- **Why.** What waits for something was only in memory, and what was started outside of the shell stayed. Only one program can receive files, and the one of before was sometimes still there.
- **How.** The resolution and the warning are in a `PersistentProperties`, and the question comes back with its 15 seconds. The search ends with its page. The agent tries again up to five times.
- **Not a mistake.** The time to lock and to turn the screen off also starts again, as Umbriel does not tell since when nobody uses the computer: it only takes longer. With the screen off, any key turns it on without the shell. The warning `Busy` in the log when Bluetooth turns off is only because its radio is blocked at the same time.
- **Tried** with a real adapter: a search that went on after a reload ends now, and it turned off 60 seconds after the last use, with a reload in between.

## Bluetooth took longer to turn off by itself

2026-12-30 · `AutoOff.qml`

- **What.** Set to turn off after 15 minutes without use, it took 37. The same could happen to Wi-Fi and the hotspot.
- **Why.** The count was a timer that started again each time that the shell reloaded, as it does when one of its files changes.
- **How.** What is kept is when it started to be without use, in a `PersistentProperties`, which a reload does not erase. After reloading, it waits for the rest, and at least 5 seconds, as what is connected takes a moment to be known.

## Letters missing in the on-screen keyboard

2026-12-30 · `screen-keyboard.py`, `Keyboard.qml`

- **What.** Russian had no ё, Hindi and Thai lacked most vowels, and without a real keyboard the globe key never left the first layout.
- **Why.** The rows only had the keys of the letters in a Latin layout, and only what Python calls letters, which leaves out the signs that are written over another one. Without a real keyboard, Umbriel does not tell the layout in use, so the next one was always the first.
- **How.** Other alphabets also take the key next to the 1 and the ones of the digits, which go to the corners, and signs count as letters, shown over a dotted circle. The globe key starts from the layout in the settings when Umbriel does not tell it.

## Pinned applications remembered what happened in another workspace

2026-12-30 · `PinnedApps.qml`

- **What.** If a pinned window moved to another workspace and floated there, the next one opened floating in the workspace of the pin.
- **Why.** `remember()` saved the size, the position and whether it floats wherever the window was, although the pin stays in its workspace.
- **How.** They are only saved while the window is in the workspace of its pin.

## Live broadcasts

2026-12-30 · `Music.qml`, `MusicPage.qml`

- **What.** The music tab showed a length of thousands of years.
- **Why.** A broadcast has no end, so the browser gives the largest number there is (9223372036854775807 microseconds). What Brave gave with a real one of each:

  | | Length | Current time | When it stops |
  |---|---|---|---|
  | Kick | endless | goes up since it was opened | "Paused", with the time at 0 once it is over |
  | YouTube | endless | goes up to 15 seconds and starts again | not checked |
  | TikTok | endless | goes up since it was opened | not checked |
  | Twitch | endless | goes up since it was opened | not checked |

  Checked on 30 December 2026.
- **How.** A length over 1e9 seconds is taken for a broadcast, and there is no bar. How long it has been playing is counted in `Music.qml`, only with the time at which it started, because the one of YouTube cannot be trusted. It starts from the one of the browser, in case it was open before the shell. Paused and over are the same for the browser, so both say "Stopped". For how long the channel has been broadcasting is not given.

## The clipboard showed things without asking

2026-12-30 · `ClipboardList.qml`

- **What.** Moving the pointer over the list changed the other side.
- **Why.** It was chosen by pointing, which is easy to do by accident, and each row read its file or loaded its image.
- **How.** A click chooses, and a double click copies and closes.

## The notifications of the calendar had another icon

2026-12-30 · `NotificationPicture.qml`, `GoogleCalendar.qml`

- **What.** It was a realistic one, unlike the rest of the shell.
- **Why.** The shell asked for `office-calendar`, which the icon theme draws.
- **How.** The notification carries the hint `x-shell-glyph` with the name of an icon of `Drawings.qml`. Any other of the shell can use it.

## Deleting something pinned with a single click

2026-12-29 · `ClipboardDetail.qml`

- **What.** After the first click, choosing something else kept the button waiting for the second one.
- **Why.** The button did not know that what it was going to delete had changed.
- **How.** It stops waiting when what is chosen changes. Fixed before it was in use.

## Lyrics without a current line

2026-12-29 · `Lyrics.qml`

- **What.** With the song paused when the shell started, no line was marked.
- **Why.** The line was only looked for while the song played.
- **How.** It is also looked for when the lyrics are shown.

## The calendar opened with the events of tomorrow

2026-12-29 · `GoogleCalendar.qml`, `Weather.qml`

- **What.** It happened from 19:00 to 20:00, five hours behind Greenwich.
- **Why.** `Qt.formatDate()` gives the day of Greenwich when the time is midnight there.
- **How.** `Qt.formatDateTime(date, "yyyy-MM-dd")`, which always uses the local day.

## Memory of the icons

2026-12-29 · `Drawings.qml`, `Glyph.qml`

- **What.** The shell started with some 25 MB more than now.
- **Why.** Each icon on the screen had its own copy of all the drawings.
- **How.** There is a single copy in `Drawings.qml`, and an icon is not drawn until it is first seen.

## A hole in the 4 of the candles

2026-12-29 · `CandleTime.qml`

- **What.** It was empty where its two lines cross.
- **Why.** The shapes of Qt leave empty what two pieces cover (`OddEven`).
- **How.** The 4 is drawn in one piece.

## The weather icon of the bar was blurred at some hours

2026-12-29 · `Clock.qml`

- **What.** It changed with the time.
- **Why.** The width of the time has decimals, so the icon after it fell between two pixels.
- **How.** The width is rounded.

## Pinned windows without their place

2026-12-28 · `PinnedApps.qml`

- **What.** Those already open when the shell started were taken for windows without one.
- **Why.** The windows are known before the workspaces, and on a reload even before the pins are read.
- **How.** They are given another chance while the shell starts.

## Clicks lost just after the wheel

2026-12-28 · `SmoothWheel.qml`

- **What.** The first click after scrolling a list did nothing.
- **Why.** `Flickable` takes a turn of the wheel as a throw with a finger, and the click only stopped it.
- **How.** `SmoothWheel.qml` moves the list instead. Every list that scrolls needs one.

## Memory that was not given back

2026-12-28 · `start.sh`

- **What.** The shell kept about 100 MB that it no longer used.
- **Why.** The memory allocator of Quickshell keeps it for later.
- **How.** `start.sh` tells it to give it back. Applications are opened without that setting.

## Permissions asked again in each session

2026-12-28 · `open-app.sh`

- **What.** A screen recorder asked which screen every time.
- **Why.** Portals save permissions for the unit where a program runs, and all of them ran as the shell.
- **How.** Each application is opened under its own name.

## Dark pixels around the glass border

2026-12-28 · `PanelRegion.qml`, `RoundRegion.qml`

- **What.** A dark line could be seen between the panel and its border.
- **Why.** The background ended a pixel before the border.
- **How.** It reaches the edge, and its corners follow the painted ones.

## A binding loop in the airplane mode

2026-12-28 · `Airplane.qml`

- **What.** Qt warned of a loop when it finished switching.
- **Why.** It cleared, while it was being worked out, one of the values that tell whether it is still switching.
- **How.** It is cleared after working it out.

## Rules that also changed the dialogs

2026-12-27 · `WindowRules.qml`

- **What.** The dialogs of an application opened like its main window, and saving a tiled window also tiled the ones that float.
- **Why.** The rule was for the whole application.
- **How.** Dialogs keep only how it looks; one that belongs to another window has rules of its own, by its title. Saving a tiled window no longer says that it is tiled.

## The hotspot tile was missing

2026-12-27 · `Hotspot.qml`

- **What.** It did not appear until the shell started again.
- **Why.** The Wi-Fi device appears before its name, and the question about it failed.
- **How.** It waits for the name.

## The hotspot refused 5 GHz

2026-12-27 · `hotspot.sh`, `hotspot-channel.py`

- **What.** Some Intel cards only shared in 2.4 GHz.
- **Why.** They forget the country while they share in 2.4 GHz, and without it 5 GHz is not allowed.
- **How.** The hotspot stops for a moment, for the card to know it again, and uses a channel that is allowed.

## Applications left in the previous theme

2026-12-27 · `AppTheme.qml`

- **What.** A quick change left some settings light and others dark.
- **Why.** They were changed one by one.
- **How.** They change in one go, and go back to what they had when the option is turned off.

## The clipboard stopped working

2026-12-27 · `clipboard.py`, `Clipboard.qml`

- **What.** A large image could block the program it came from, and after a reload nothing more was kept.
- **Why.** Nobody read what `wl-paste` sends, and nobody started it again if it stopped.
- **How.** What it sends is read, and it is started again.

## Icons that were not drawn

2026-12-27 · `Glyph.qml`

- **What.** With the shadow of the text, some icons were missing.
- **Why.** In Qt, a shape that starts empty may never show inside a layer.
- **How.** They are created once they have something to draw.

## Files over Bluetooth

2026-12-26 · `bluetooth-agent.py`

- **What.** Without Evolution they could not be received, and later they arrived empty.
- **Why.** `obexd` waits for the contacts of Evolution, and it only writes inside its own folder.
- **How.** It starts without contacts, and the files are received in its folder and moved to the downloads once complete.
