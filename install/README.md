# Installing on Debian 13

For a Debian 13 just installed, without any desktop ("Debian desktop environment" and the like unchecked in its installer),
or for one already in use. It needs an Internet connection, 4 GB of free space and an Intel or AMD graphics card with the free drivers.

    tar -xf umbriel-edit-debian13.tar.gz
    ./umbriel-edit/install.sh

It is run as your user and asks for the password once: yours with `sudo`, or the one of root. When it ends, restart and log in.

To update, run it again with a newer file. Your configuration is kept.

## What it does

- Adds the backports of Debian and the [repository of Noctalia](https://docs.noctalia.dev/umbriel/), which has the libraries that Umbriel needs.
- Compiles this edit of Umbriel and installs it in `/usr/local`.
- Puts the shell in `~/shell`. If there was another one, it is kept as `~/shell.before-…`; a git repository is
  left alone.
- Creates `~/.config/umbriel/config.toml`, with the keyboard of the system. It is yours: it includes `~/shell/config/umbriel.toml`, and
  what you add to it wins.
- Installs greetd with tuigreet as login screen, only if there is none.
- Hands the network over to NetworkManager if it got its address by itself; a network configured by hand is left alone.

`uninstall.sh` removes Umbriel and the login screen.

## Files

- `../install.sh`: checks, and the files of the user; `system.sh` is the part that needs root and `network.py` that of the network.
- `make-bundle.sh`: makes the file to install on other computers, from the two repositories:

      install/make-bundle.sh ~/umbriel-edit
