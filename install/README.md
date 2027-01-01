# Installing on Debian 13 or testing

For a Debian 13 or testing just installed, without any desktop ("Debian desktop environment" and the like unchecked in its installer),
or for one already in use. It needs an Internet connection, 2 GB of free space (4 to compile Umbriel) and an Intel or AMD graphics card with the free drivers.

If you have never used Debian, follow the [first steps](../docs/first-steps.md) ([en español](../docs/first-steps.es.md)).

Log in as your user, not as root. There are three ways; the result is the same.

**With git**, to see the code before running it:

    sudo apt install git
    git clone https://github.com/Gitnameb/umbriel-shell ~/shell
    ~/shell/install.sh

**With one line.** It downloads the last release, checks that it arrived whole and runs its installer:

    sudo apt install wget
    sh -c "$(wget -qO- https://raw.githubusercontent.com/Gitnameb/umbriel-shell/main/get.sh)"

**With the file** of the releases, `umbriel-edit-debian13.tar.gz`, which has everything inside:

    tar -xf umbriel-edit-debian13.tar.gz
    ./umbriel-edit/install.sh

With git, Umbriel is downloaded from [its own repository](https://github.com/Gitnameb/umbriel), already compiled or to compile it there.

### If something does not go

| It says | Do this |
|---|---|
| `sudo: command not found`, or that you are not in the sudoers file | Debian has no `sudo` for you if you gave root a password when installing it. To have it: `su - -c "apt install sudo && adduser $USER sudo"`, with the password of root; then log out and in again. The installer also works without it. |
| `Permission denied` on running `install.sh` | `sh ~/shell/install.sh`, or `chmod +x ~/shell/install.sh` and again. |
| apt asks for the installation disc | Debian was installed without a mirror. Take the disc away from the list, `su - -c "sed -i '/cdrom:/d' /etc/apt/sources.list"`, and add a mirror, as [Debian explains](https://wiki.debian.org/SourcesList). |
| `Unable to locate package git` | `sudo apt update`, and again. |
| `Temporary failure resolving`, or it cannot download | There is no Internet: see it with `ping -c1 debian.org`. |
| `~/shell` already exists | It is a previous one: to update, see below. |

It is run as your user and asks for the password once: yours with `sudo`, or the one of root. When it ends, restart and log in.

To update, `git -C ~/shell pull` and run it again, or use the same line or a newer file. Your configuration is kept.

## What it does

- Adds the backports of Debian and the [repository of Noctalia](https://docs.noctalia.dev/umbriel/), which has the libraries that Umbriel needs.
- Tells apt, in `/etc/apt/preferences.d/umbriel-edit`, to take the whole family of those libraries from the backports, also in 32 bits.
  Without it, Steam or Nautilus could not be installed. It stays after uninstalling, as the libraries do.
- Installs four applications, the first time only: the terminal foot, the file manager [Luciole](https://github.com/noctalia-dev/luciole), the
  browser [Brave Origin](https://brave.com/linux/), with its repository, and the text editor [Kate](https://kate-editor.org). They open folders,
  links and texts in this session until each person chooses others in the settings. Kate starts without its welcome page. Any of them can be removed, and updating does not bring it back.
- Finds out the hardware of the computer and installs the firmware that it needs, and only that.
- Installs this edit of Umbriel in `/usr/local`: already compiled, or compiling it there. See below.
- Puts the shell in `~/shell`. If there was another one, it is kept as `~/shell.before-…`; a git repository is
  left alone.
- Creates `~/.config/umbriel/config.toml`, with the keyboard of the system. It is yours: it includes `~/shell/config/umbriel.toml`, and
  what you add to it wins.
- Installs the login screen, the same as the lock screen, only if there is none; `--replace-login` uses it anyway. It runs in greetd, with a copy
  of the shell of its own in `/usr/local/share/umbriel-edit/login`, and leaves tuigreet for when it cannot be shown.
- Hands the network over to NetworkManager if it got its address by itself; a network configured by hand is left alone.
- Lets the person at the computer change the private DNS without a password, as the rest of the network.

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

## Debian 13 or testing, and how new the programs are

- **Debian 13** hardly changes: what works today works tomorrow. It is the recommended one.
- **Testing** has newer programs, but it changes almost every day, and there is no way back without installing again. The installer finds out which one
  it is; it never changes the version of Debian. Umbriel is always compiled there, as the package is for the libraries of Debian 13.

The installer also asks for how new Quickshell, WirePlumber and the portal have to be:

    ./install.sh --packages debian     # those of Debian, the most tested: these, if nothing is said
    ./install.sh --packages release    # the last ones that their developers published, made here. The code is that of Debian testing: a new one may take some days
    ./install.sh --packages git-dev    # the code of today of each project, still to be published; it may fail

The last two take from 10 to 30 minutes and 6 GB, and tell how they are going. They are packages of Debian: when it has the same version or a newer one, its own replaces them. To go
back: `./install.sh --only versions --packages debian`. If one cannot be made, the one that there was stays. They are not made again on their own: run the installer again. It remembers the
choice, and only makes those that changed.
The WirePlumber of `git-dev` has another library (0.6 and not 0.5): another program that uses the old one would stop working.
Umbriel is always the edit of this shell; its development version does not have what the shell uses.

## Programs of the backports

Part of the desktop comes from the backports of Debian 13, and apt would refuse to install programs such as Wine or KDE next to it. The installer makes
apt take the rest of each of those families from there too. It is only for the families that already come from the backports, and it is on by default:

    ./install.sh --only families --families off    # apt as it comes in Debian; "on" to have it again

The reasons are in [fixes.md](../docs/fixes.md). In testing it does nothing: there are no backports.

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
