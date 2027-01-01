# umbriel-shell

A desktop for [Umbriel](https://github.com/noctalia-dev/umbriel) on Debian: bar, launcher, quick settings, notifications, calendar, lock screen and
settings, in one shell built with [Quickshell](https://quickshell.org). The look follows Android; the computer goes on being Debian.

**[Try it in your browser](https://gitnameb.github.io/umbriel-shell-demo/)**, without installing anything · **[Pruébalo en tu navegador](https://gitnameb.github.io/umbriel-shell-demo/)**, sin instalar nada

> [!WARNING]
> **This is a beta**, made by one person for their own computer and shared as it is. It is not an official project of Umbriel, Noctalia or Debian.

![The launcher, with the applications and the quick settings](docs/images/launcher.png)

| | |
|---|---|
| ![Notifications](docs/images/notifications.png) | ![Settings](docs/images/settings.png) |

## What it has

- **Bar** complete, floating or in islands, at the top or at the bottom. Each icon opens its own menu.
- **Launcher** with applications, clipboard, music with lyrics, clock with alarms, weather and calendar, also with Google Calendar.
- **Quick settings**: Wi-Fi, Bluetooth, hotspot, private DNS, VPN, night light, do not disturb, and the brightness and volume of each thing.
- **Settings** for the screen, windows, themes, applications and their permissions, disks, updates and what opens on starting.
- **Lock and login screens** that look the same, and a window that asks for the password of administrator.
- In **English and Spanish**, with the language of the system.

## Install

For **Debian 13** (also testing), on a computer with Intel or AMD graphics. It can be one just installed, without any desktop.

**New to Debian?** Follow the [first steps](docs/first-steps.md), from installing it and having `sudo` · **¿Empiezas de cero?** [Primeros pasos](docs/first-steps.es.md)

    sudo apt install git
    git clone https://github.com/Gitnameb/umbriel-shell ~/shell
    ~/shell/install.sh

Or with one line:

    sudo apt install wget
    sh -c "$(wget -qO- https://raw.githubusercontent.com/Gitnameb/umbriel-shell/main/get.sh)"

To choose the versions of Quickshell and WirePlumber, add one of these to `install.sh`, or after `sh` at the end of the one line:

    ~/shell/install.sh --packages debian     # those of Debian, the most tested: these, if nothing is said
    ~/shell/install.sh --packages release    # the last ones published; they are compiled, from 10 to 30 minutes more
    ~/shell/install.sh --packages git-dev    # the code of today, still to be published; it may fail

Then restart and log in. Tap Super to open the launcher; Super+Enter opens a terminal.

[What it changes in the system, and what to do if something fails](install/README.md) · To remove it: `~/shell/uninstall.sh`

It installs [an edit of Umbriel](https://github.com/Gitnameb/umbriel) with some changes that this shell needs.

## Not tried yet

It has been tried on a desktop computer with an AMD card and on clean virtual machines. **Not on real laptops** (touchpad, lid, battery), computers with
**4 GB** of memory, **NVIDIA** cards, or calls with Bluetooth headphones. If you try it on one, [tell how it went](https://github.com/Gitnameb/umbriel-shell/issues).

## For whoever wants to change it

[How it is made](docs/code.md) · [Why things are the way they are](docs/decisions.md) · [What went wrong, and how it was solved](docs/fixes.md)

## License

[GPL-3.0](LICENSE) or later: use it, change it and share it. Whoever shares it, changed or not, has to share its code under the same license.
It is made for [Umbriel](https://github.com/noctalia-dev/umbriel), which is a project of its own with the MIT license, and it is not official.
