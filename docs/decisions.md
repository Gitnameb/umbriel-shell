# Decisions

Why things are the way they are, to know it before changing them. What went wrong is in [fixes.md](fixes.md), and what was left out in the [ideas](ideas/README.md).

## In general

- **The shell is apart from Umbriel.** It asks for everything through the socket of Umbriel, so each one can change or start again on its own.
- **Nothing runs without being used.** Helpers start with what needs them and stop with it, and nothing is measured for the bar with the screens off. The hotspot and the virtual screen are off when the computer starts.
- **The pages of the settings exist only while they are open.** All of them together took about a tenth of the memory, and made the launcher slower to open.
- **Problems of other programs are not patched here.** What comes from Umbriel, WirePlumber or an application is written down to report it. Working around it here would hide it and be left behind when they fix it.
- **Every text is in one file.** `Translations.qml`, in English and Spanish, to add a language without touching the rest.

## Bar

- **Workspaces at the left, system at the right.** What belongs to windows is together, with the mode of the workspace next to them.
- **Only the icons of the workspace on screen.** The others are just their number, with a dot when one of their applications has notifications. By default, three workspaces are always there.
- **Each group is its own island.** With three big islands, things that already were in groups were put together. Each one is as big as what it has.
- **What is in use appears by itself.** The microphone, the camera, the screen and the location only show while a program uses them.
- **A dimmed icon is on without any use.** Wi-Fi without a network or Bluetooth without devices. When off, they are not there.
- **Windows are pinned, not applications.** Several of the same application can be pinned, each with its place and where it floated.
- **There is a second bar over what is in fullscreen.** Umbriel puts a window in fullscreen over the bar. The other one only exists while the launcher is open, and for three seconds with the first press of Super.

## Launcher

- **Two sides, depending on the tab.** What is chosen at the left and its contents at the right: calendar, weather, music and clipboard. The applications and the notifications have the tiles there. On a low screen there is only the left side.
- **The icon of a tile is the switch.** The rest of it opens its options, so there is no need for another button.
- **Four rows of tiles, and the rest by scrolling.** So that the launcher does not grow with each new one.
- **The session actions are in a button under the settings.** A row at the bottom made the launcher taller.
- **There are no categories.** Typing a few letters is faster. They are kept in the [ideas](ideas/README.md).

## Clipboard

- **Only in memory.** What is copied can be private, so it is gone when the session ends. There are 50 things at most, and what password managers mark as secret is not kept.
- **What is pinned is kept on the disk.** A pin that is gone the next day would be of no use. It is in a folder that only the user can open, without encryption.
- **Links are only shown.** Loading the page would tell the site that it was copied. The name of the site is the real one, not what comes before an `@`.
- **One file for each thing that is saved.** `.txt` or `.png`, to open, share or delete each one on its own. In the documents, as both are together.

## Music

- **Lyrics only from the songs of this computer.** From their tags or an `.lrc` file. Nothing is asked to any site.
- **Three tones, and a bolder line.** What was sung is fainter than what is to come, and the current line stands out without depending on the accent color.
- **A live broadcast without a picture has waves, not a note.** It is seldom music. The waves are those of an antenna, around a dot.
- **The sounds of an application move together.** Easy Effects is left out, as it is not something that one listens to, and WirePlumber remembers the volumes.

## Volume

- **Two volumes: media, and notifications with alarms.** One more for the alarms was too many controls. There is none for calls, as in Android: the applications of Linux do not say what kind of sound they make; each one has its own volume instead.
- **The volume of the alarms is a part of the general one.** An alarm never raises it: with headphones it could hurt. It does turn the sound on if it was muted, and stops the music; then everything goes back.
- **Their volume is the one of WirePlumber.** It keeps one for the notifications of any application, with the key of pipewire-pulse, so other mixers and applications share it. The shell first had one of its own, which nothing else knew about. Its policy by roles, with a volume for each kind of sound, was left out: it adds virtual outputs, which could clash with Easy Effects, and few applications say their kind.
- **The notifications have no sound until it is asked for.** The alarms ring all the same. Those applications that say that they play their own are left alone.

## Clock

- **Each part of the clock of the bar opens its own.** The time opens the alarms, timers and stopwatch; the date, the calendar; and the weather, the weather. Only the part under the pointer lights up.
- **In the clock, the list is at the left and what is chosen at the right.** It reads in order: the tab, the list under it, and the chosen one in big. The big part has all of the height, for when the launcher is smaller, and the button to add stays over the list. The quick times are only there for a new timer: with one running, another click started one more without anybody noticing.
- **In the settings, the list of sections stays at the left.** Going from one section to another took going back first. Only the names, for all of them to fit, and a narrow list, for the sliders of the pages to be long. The quick settings are left to the applications and the notifications.
- **An accent of one's own is corrected if it cannot be read.** Any color can be chosen, and the chosen one is kept as it is. With one too dark, or too light in the light theme, the buttons and their text would not be seen, so it is used as little lighter or darker as it takes, and the picker says so.
- **The days of the weather do not tell the chance of rain.** A percentage alone did not say of what it was. The icons of the morning, the afternoon and the night already tell when it is expected, and the chosen day has it at its side with its name.
- **While something rings, the whole clock of the bar pulses.** For whoever does not hear it. All of it is then one button that stops it, and the next click opens the menu as always.
- **The alarms ring with the session open, and do not wake the computer.** Waking it needs permissions of the system and does not work on every computer. What goes by meanwhile is told afterwards; with 10 minutes of delay or less, it still rings.
- **An alarm is stopped without the password.** It also goes through Do not disturb and turns the screens on. After 5 minutes without an answer it is put off by itself.
- **The other cities are looked for in Open-Meteo.** It is the one of the weather, and it knows any city in the language of each person. Only what is written there is sent; the hours are worked out in the computer.

## Calendar and weather

- **An event has the options of the Google API, and no others.** What the current permission allows is there. The guests are left for later; what needs another permission, or is not for all accounts, is out. It sends only what changes, so what the form does not show is kept.
- **What is changed often is on the first page.** Everything else is one press away, in pages of their own. The days are chosen in the month that is already next to it, without another calendar.
- **This day and those after it are two series.** Google has no way to change them at once and asks not to do it one by one: the old series ends the day before and a new one starts. The new one is made first, and undone if the old one cannot be cut, for nothing to be lost.
- **Each person links Google with a key of their own.** The shell has no server and shares no key. The key and the permission stay in the computer, only readable by the user.
- **The weather comes from Open-Meteo.** It is free and needs no account. Nothing is asked until a city is chosen.
- **Each kind of weather has its own icon.** More drops or flakes are more rain or snow. They are told apart at the size of the bar, so the heavy ones have a few big drops instead of many small ones.
- **Showers have a dark cloud and a clear one.** The dark one rains, and the clear one tells that it will soon stop.
- **Fog and ice are on the ground.** It is where they are in reality: buildings and a tree in the fog, and ice under the freezing rain.

## Connections and energy

- **Quickshell asks for the permissions and changes the networks.** The password for a change in the system was asked by another program, with 15 MB (6 here) and its own look, and the cable and the band were changed by scripts. NetworkManager and polkit do the work all the same. `nmcli` stays for what Quickshell does not give: the hotspot, the mobile network, the points in range and the saved passwords.
- **A band that does not connect goes back to the one before.** It would leave the computer without a network. It goes back when the connection stops trying, or after 30 seconds.
- **Airplane mode can leave Bluetooth on.** Always for a connected keyboard or mouse, as the computer could not be used without them. When it is turned off, it brings back what was on.
- **Bluetooth is turned off by blocking its radio.** BlueZ turns it on at every start, and the system does remember what is blocked.
- **Each saved Bluetooth device is tried once, and only one of sound.** Nothing tells whether the phone is using it, and some can be with two at once: insisting could take it away.
- **The heat warning waits.** Peaks of a few seconds are normal, so they do not count. The colors start at 80 and 90 % of the limit that the hardware itself gives.

## Windows

- **Rules start from an open window.** From its button or its icon, so there is no name to guess. They can be only for a title.
- **At most three tiled windows.** The rest float in the master mode, as more of them would be too narrow.
- **New windows go below the others.** In the master layout. Umbriel puts them on top of the stack, so each one took the second place in the bar and pushed the rest.
- **The icons are those of the buttons that Umbriel draws.** The same drawing and stroke, so that the same action always looks the same.

## Lock screen and login

- **The login screen chooses the disk to start from, instead of opening the boot menu.** No program can open that menu (F12, F11, Esc... in each computer). UEFI does let the system say where to start the next time, and only that one, so it works in any computer with UEFI and nothing depends on its brand. In those without it the button is hidden. A disk that does not start is skipped by the computer itself.
- **apt keeps the programs of the backports together, on its own.** Choosing the repository of each program by hand needs to know where each piece comes from. Only the families that already come from the backports take the rest from there. It is on by default, and --families off turns it off.
- **How new the programs are is chosen when installing.** Debian 13 with its own programs is the default, for being the most tested. Who wants the newest can ask for it, and gets packages that can be removed. The installer never changes the version of Debian: there is no way back from testing.
- **Suspending on its own waits for the computer to be quiet.** Five quiet minutes in a row: no sound, call, download (more than 50 kB/s on average), installation, hotspot, virtual screen, timer, nor an alarm in the next 12 hours, which would not ring. A program that works without sound nor internet does not count: it goes on after waking up. It is off except in laptops, where it is 30 minutes.
- **Suspending locks first.** The computer only sleeps once the lock screen covers everything, or the desktop would be seen for a moment on waking up. Closing the lid, a key or another program suspend it too: logind tells first and waits up to 5 seconds. From the menu, if it cannot be locked it does not suspend and tells it; in the other ways that cannot be prevented.
- **The lock screen is another program.** If the shell fails, the session stays locked, and it is started again if it stops. It replaces hyprlock.
- **The on-screen keyboard is our own.** The ready-made ones do not follow the theme, and the closest to a phone, Maliit, needs 100 MB and an older Qt. What needs large dictionaries, such as Japanese or Chinese, will use an existing engine.
- **The on-screen keyboard does not fix the punctuation in a terminal.** Nor in the password. Two spaces or a capital letter would change a command.
- **The on-screen keyboard writes in the password directly.** There it does not go through any other program.
- **The login screen is not used until it is asked for.** A failure there would leave the computer without a way in. The installer can put it in place and bring the other one back.

## Look

- **Icons of its own.** They do not depend on the icon theme and take any color. They are lines of the same width, and filled when it helps to tell them apart.
- **Not every icon is rounded.** Some read better at a small size with straight corners, as there is more room inside.
- **Eight accents, each clearly another.** There were three kinds of greenish blue, and green looked almost like teal. The hues are now spread around the rainbow, and for anything else there is the picker.
- **The panels can have the very color that is chosen.** At first the theme only took its hue, and a strong color ended up pale. How much of it is seen is now chosen too, and with all of it the panels have that same color. The text, the icons and the accent go light or dark by how light the panel is and not by the theme, which stays as it was for the applications. The more transparency, the less of it is seen: with all of it, only the boxes have it. The lock screen does not take it, as it goes over the wallpaper.
- **Edit as administrator, instead of a mode without limits.** Editors cannot save the files of the system, and most never ask for the password. A copy is opened in the usual editor and the password is asked for on saving, each time. The editor never runs as root: any mistake or add-on of it would have the whole computer. The previous file is kept, and fstab and sudoers are checked first, because a mistake there can leave the computer without starting or without administrator. It is not marked as hidden because Arke would not show it; the launcher leaves it out by its name.
- **Colors belong to a theme.** Dark, light and by the time of day are always there and have nothing to choose. Whoever wants other colors makes a theme with its name, and can have several and change with one press. Before, all the colors were always in the appearance, and choosing others lost the previous ones. The adaptive theme is gone: in one with a color in its panels, the text always follows it, and one without it says whether it is dark or light. This replaces what the entries on colors say about where they are chosen.
- **Four applications come with it, without asking.** foot, Luciole, Brave Origin and Kate: complete and light on memory. Kate brings about 290 MB of libraries of KDE, but none stays running, and nothing else in Debian has folders at the side and a terminal without setting them up. Choosing among several in the installer was one more thing to keep, and any of them can be removed. They are installed only the first time, and what each person chooses in the settings wins.
- **Default apps: four, and nothing else.** Browser, files, text editor and terminal, which is what the shell and the rest of the programs open by themselves. Photos, music and video are chosen in the Open with. They are kept where every program looks, and not in the settings of the shell. foot is only what opens when no terminal was chosen.
- **A double click is enough for the files of the system.** Looking for it in the Open with each time was too much. It is what opens text files by default, with the icon of the editor, and it gives to the editor those that need no permission. It remembers which editor there was, and follows it if another one is chosen. What another program opened, such as web pages, stays as it was.
- **Three ways to get a color.** A palette of eight that are clearly different, the real colors of the wallpaper to choose from, and one that is taken from it by itself. Those of the wallpaper go with it but can look alike, so the first ones are the ones that differ the most; changing to them does not apply any until it is chosen. Going back from the automatic one brings back what there was.
- **Buttons never have the color of their panel.** The accent and the panels can be chosen to be the same. The accent is then made lighter or darker, only as much as it takes to see it.
- **Panels and accent of the wallpaper, of different hues.** The panels take the hue that is seen the most in the image, deep or pale and not very vivid, as they are what there is most of. If the accent also comes from the image, it is its most vivid color of another hue, to stand out from them; when there is no other, how light it is tells it apart. An image without color gives grays.
- **A theme that adapts.** With a strong color in the panels, light or dark said little of the shell, and the applications could end up the other way around. The adaptive theme goes by what the text has behind, also in the applications: the color of the panels and, without one or through them, the wallpaper. Choosing a color turns it on and removing it brings the previous theme back; one chosen by hand stays.
- **The accent color can be left out of texts and icons.** Some are hard to read over some backgrounds. Buttons, sliders and switches keep it.
- **The text has a shadow when the panels are transparent.** Without a color behind, it could not be read over some wallpapers. It can be turned off.
- **The chosen one has the color of the accent.** In the lists where only one can be. A check mark at the end moved the text that was there. It stays where several can be chosen at once.
- **A resolution can be typed, and is saved only once it is seen.** Umbriel tries those that the screen does not announce, and goes to the recommended one if it is not taken, which is told. Up to twice the largest of the screen: one of 8000 × 8000 closed the shell in a virtual machine.
- **The picture can be moved between its black bars.** With a resolution of another shape, graphics cards only center it. In any other place Umbriel keeps the native signal and puts there a desktop of the chosen size, so nothing changes its size and it works with any card. It takes the picture away from a damaged part. Before, there were unused edges to choose, which only shrank the desktop more.
- **Everything takes the same part of any screen.** The scale follows the resolution, unless one is written in the configuration of Umbriel.

## On-screen keyboard

- **It does not correct nor suggest words.** It worked, but not in every program, and it is a project of its own. IBus Typing Booster was tried instead, and it keeps the passwords typed in Brave. See the [ideas](ideas/README.md).

## Installer

- **.deb files have a window of their own.** They needed the terminal. gdebi looks old, and the stores of GNOME and KDE bring 13 and 70 packages. Underneath it is apt, so everything is updated and removed as usual.
- **The button of Flathub opens the same window.** Its name, icon and author are asked to flathub.org, only when the button is pressed. Flathub is not added to the system until something from it is installed.
- **Only programs that tell their progress have a card.** Free Download Manager does. Brave does not, not even with libunity9 or as if this was KDE, and Arke only shows it in its window. Looking at their files to guess it would be fragile.
- **Programs are removed from their own menu.** What others need, what the system needs and the only terminal are told before. The data of a Flatpak program (its folder in ~/.var/app) goes too unless it is turned off: the window tells how much it is. What came in another way does not have the option, for it is not known what belongs to it.
- **What Flathub leaves unused is offered after removing.** Flatpak only tells it exactly once the program is gone. It is a button, and not done on its own, for it can be over 1 GB to download again.
- **Pinning an AppImage puts it in the menu.** It has a pin there, and goes when it is unpinned; the file is not touched. The entry is an ordinary one, so the search, the bar and other programs understand it.
- **A disk without a format is not called new, nor empty.** It cannot be known: one that was erased looks the same, and one with an unknown format too. Pieces of all of it are read first, and if something is written, its name is asked for.
- **Each application has a page in the settings.** With how it tells things, whether it opens by itself, its windows and what it can reach, as on a phone. Internet, files and devices can only be limited in Flatpak programs, which have a wall around them: for the rest it is said, instead of offering switches that do nothing. The camera goes with the other devices because Flatpak does not tell them apart.
- **Each icon of a group in the bar opens its own page.** The group grows while it is pointed at, as the workspace on screen, and the icon that would be pressed grows more. It does not get wider, or the rest of the bar would move aside. What has no page of its own opens the whole list.
- **The notifications of the browser say which page they are from.** Browsers write the address of the page inside the text, which took a line. It goes next to the time, with the icon that the page sends, and each page can be silenced or blocked. When the page sends no icon, it is the one of its tab, which is read from the browser in this computer, without asking the internet. They are together in the group of the browser; a setting gives each page its own. The address is never hidden: a page chooses its icon and its words, and could pose as another.
- **The notifications are read at the right.** As in the clipboard: what arrived at the left, by application, and what is chosen whole at the right, with its buttons. A group opens into short lines, to choose it or one of those inside. Do not disturb, with an end, and how each application tells things are next to the titles. The quick settings are left to the applications.
- **The time of the notifications can be chosen.** Six seconds from the start, and the important ones wait to be closed. That one can be turned off: then they stay for at least 15 seconds, as they are worth reading. An alarm that rings always waits, and what each application asks for is respected.
- **In fullscreen, Super shows the bar first.** The time or the battery can be seen without leaving the game or the video. Another press while the bar is there opens the launcher, and the bar stays while the mouse moves over it.
- **Super+Q closes the launcher, not what is behind.** The shortcuts go to what is in use, and with the launcher open that is the launcher.
- **The shortcuts act on the window in use.** Before, the mouse chose it if it was the last thing used, and the keyboard otherwise. Going fast, nobody could tell which one Super+Q would close. Now there are two options, each with a single rule: the window in use, from the start, or the one under the mouse.
- **Two heights in the bar.** 34 for what stands out: the launcher button, the workspace on screen, the clock, the music and the notifications with the memories. 28 for the rest. As islands the bar is 34 too, so that the large ones are 8 away from the screen and the windows, as these are from each other.
- **Connected without internet, in red.** And in yellow if the network asks to sign in. NetworkManager looks for it, with the page of Debian for that: nothing of the user is sent.
- **Each part is closed by itself, and the memory as a whole.** The button of a part closes only that one, and the one next to the name of the memory closes them all. What is closed is dimmed, all but the button to open it.
- **Ejecting does not cut the power.** All is written and closed, and the memory stays in the list to be mounted again without unplugging it. Turning it off is apart, next to its name, as it is of the whole and not of a part.
- **Each part of a disk has its color.** The same in the bar and in its row. One that is not mounted has stripes: dim, it looked empty, and nobody knows how full it is.
- **Parts are not moved nor resized.** It is the riskiest of all and is done very few times: GParted is there for that. Only empty space is used, or everything erased.
- **Formatting asks for the name of the disk.** And for the password. What is erased has to be the same disk that was shown, never one that the system uses, and its line of /etc/fstab goes on with the new format, in the same folder.
- **Memories are mounted alone, and the disks of the computer are chosen.** Those of the computer can have another system inside. The ones that stay are lines of /etc/fstab, with nofail, that work without the shell; the ones written by hand are not touched. For NTFS, ntfs-3g goes before the kernel: it sees when Windows is only asleep, and then it does not write.
- **Updates are looked for, and never installed alone.** Each place knows its own: apt for its repositories, Flatpak for Flathub. A .deb that came alone and an AppImage tell nobody, so they are named instead of taken for up to date. It never removes a program to update another.
- **Private DNS is for the whole computer, and never leaves it without names.** As on Android, one server for every network, with systemd-resolved. It is strict: with it, nothing is asked without encryption. Before staying, the new one has to answer. In a hotel that asks to log in, it has to be turned off for a moment. It is apart from the VPN, each with its own button, and can rest while one is connected. Only a few servers are listed: any other goes by its name. The installer leaves it without password for who is at the computer, who can already change the networks.
- **The VPNs are those of NetworkManager.** It already has OpenVPN and WireGuard, and those added with another program show too. None connects on its own, and the password is kept by the system, where only the administrator can read it.
- **The license is GPL-3.0.** Anyone can use and change it, but whoever shares it has to share the code too. With MIT it could be closed. Umbriel stays with its own, MIT.
- **What opens with the session are the usual files.** Those of ~/.config/autostart, that systemd starts. What other programs write there shows in the settings, and it goes on working without the shell. A single rule makes them all wait for the tray, up to 10 seconds.
- **The password window shows the command as it is.** A nicer text would have to be recognised by what it says, and any program could copy it to pass for ours.
- **Umbriel comes already compiled.** It takes seconds and no tools. Compiling it stays as a choice, and is what happens where there is no package.
- **Each part can be run on its own.** A failure tells how to go on, and `--dry-run` rehearses it without changing anything.
- **The boot menu hides with a single system.** It only made the start slower. The settings can bring it back.
- **A new installation looks like its pictures.** Islands at the top, transparency and the sunset, as in the README and in the demo of the web: whoever liked that finds it. Only without anything chosen: who already uses the shell keeps what they had.
