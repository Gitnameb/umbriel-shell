# Installing on Debian 13

For a Debian 13 just installed, without any desktop ("Debian desktop environment" and the like unchecked in its installer),
or for one already in use. It needs an Internet connection, 2 GB of free space (4 to compile Umbriel) and an Intel or AMD graphics card with the free drivers.

    tar -xf umbriel-edit-debian13.tar.gz
    ./umbriel-edit/install.sh

It is run as your user and asks for the password once: yours with `sudo`, or the one of root. When it ends, restart and log in.

To update, run it again with a newer file. Your configuration is kept.

## What it does

- Adds the backports of Debian and the [repository of Noctalia](https://docs.noctalia.dev/umbriel/), which has the libraries that Umbriel needs.
- Tells apt, in `/etc/apt/preferences.d/umbriel-edit`, to take the whole family of those libraries from the backports, also in 32 bits.
  Without it, Steam or Nautilus could not be installed. It stays after uninstalling, as the libraries do.
- Finds out the hardware of the computer and installs the firmware that it needs, and only that.
- Installs this edit of Umbriel in `/usr/local`: already compiled, or compiling it there. See below.
- Puts the shell in `~/shell`. If there was another one, it is kept as `~/shell.before-…`; a git repository is
  left alone.
- Creates `~/.config/umbriel/config.toml`, with the keyboard of the system. It is yours: it includes `~/shell/config/umbriel.toml`, and
  what you add to it wins.
- Installs the login screen, the same as the lock screen, only if there is none; `--replace-login` uses it anyway. It runs in greetd, with a copy
  of the shell of its own in `/usr/local/share/umbriel-edit/login`, and leaves tuigreet for when it cannot be shown.
- Hands the network over to NetworkManager if it got its address by itself; a network configured by hand is left alone.

- Makes the shutdown wait 20 seconds, and not 90, for a program that does not close.
- Hides the menu of GRUB while there is only one system in the computer, and starts it directly; with another one, the menu is shown. It is
  looked at again with each update of the kernel. If its time was already changed by hand, it is left alone.

## Already compiled, or compiling it

The file has both the source code of Umbriel and a package with it compiled, for 64-bit PCs (amd64). The installer asks which one to
use; `--prebuilt` and `--build` answer beforehand. On another kind of computer, or without the package, it is compiled.

- **Already compiled** takes some seconds and needs no tools. It is the package `umbriel-edit`, that apt knows about; it is not the
  official one, `umbriel`, and both can be installed.
- **Compiling it** takes some minutes and 600 MB of tools, that stay for the updates. It is for who prefers to run what they compiled,
  or changes the code.

Changing from one to the other is running the installer again.

## Only some parts

Each thing above is a part that can be run on its own, be skipped or be rehearsed:

    ./install.sh --help                   # the parts
    ./install.sh --dry-run                # tells everything that it would do, and changes nothing
    ./install.sh --only hardware          # after changing the graphics card, or with a new Wi-Fi adapter
    ./install.sh --skip login,network

If one fails, it tells how to go on from there.

## Hardware

`python3 install/modules/hardware.py` shows what there is and what it needs, without changing anything. It knows processors, graphics
cards, Wi-Fi, cable network, Bluetooth and sound. NVIDIA cards stay with the free driver: the one of NVIDIA depends on the model and
is left [to each person](https://wiki.debian.org/NvidiaGraphicsDrivers). If yours is not right, open an issue with what it shows.

`uninstall.sh` removes Umbriel and the login screen; `uninstall.sh --login`, only the login screen, and the one that there was before comes back.

## Files

- `../install.sh`: options and checks. `modules/` has one file per part and `common.sh` their list, in order; `system.sh` runs those that
  need root. `modules/hardware.py` has the table of drivers and firmware.
- `tests/test_hardware.py`: tries the hardware of other computers.
- `make-deb.sh`: compiles the package of Umbriel. On a clean Debian 13, not to ask for more than it needs.
- `make-bundle.sh`: makes the file to install on other computers, from the two repositories and the package:

      version=$(install/make-bundle.sh --version ~/umbriel-edit)
      install/make-deb.sh ~/umbriel-edit "$version"
      install/make-bundle.sh ~/umbriel-edit umbriel-edit-debian13.tar.gz "umbriel-edit_${version}_amd64.deb"
