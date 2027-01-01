# First steps, for whoever has never used Debian

*[En español](first-steps.es.md)*

From a computer with nothing to this desktop. Each grey line is a command: type it and press Enter.

## 1. Install Debian

Download [Debian 13](https://www.debian.org/download) and write it to a USB stick, for example with [balenaEtcher](https://etcher.balena.io).
**Installing it can erase what is in the disk: copy your files somewhere else before.** In its installer:

- **Password of root**: leave it empty, and your user will be the administrator. If you set one, do also step 3.
- **Use a network mirror**: yes.
- **Software to install**: uncheck "Debian desktop environment" and the desktops below it. Leave "standard system utilities" checked.

## 2. Log in

It starts on a black screen with text. That is fine: the desktop is not there yet. Write your user, not `root`, and then your password.
**Nothing is shown while you type a password**, not even dots. It is being written.

See that there is Internet:

    ping -c1 debian.org

If it says `1 received`, there is.

## 3. Have sudo

`sudo` runs a command as the administrator. See if you have it:

    sudo true

If it asks for your password and says nothing else, go to step 4. If it says `command not found`, or that you are not in the sudoers file, install it and
give yourself permission, with the password of root:

    su - -c "apt install sudo && adduser $USER sudo"
    exit

`exit` logs you out. Log in again, for the permission to count, and `sudo true` will work.

## 4. Install what is needed to download it

Programs are installed in Debian with `apt`, which is already there. (`pacman`, `dnf` and others are of other systems.)

    sudo apt update
    sudo apt install git

If it asks whether to continue, press Enter.

## 5. Install the desktop

    git clone https://github.com/Gitnameb/umbriel-shell ~/shell
    ~/shell/install.sh

Do not put `sudo` before it: it asks for the password by itself. It tells what it is going to do before starting, and downloads about 1 GB.

If it says `Permission denied`, give the file permission to run, and try again:

    chmod +x ~/shell/install.sh
    ~/shell/install.sh

## 6. Restart

    sudo reboot

Choose your user and write your password. Then:

- Tap **Super** (the key with the Windows logo) to open the launcher.
- **Super+Enter** opens a terminal.
- The wallpaper and the rest are in the settings, the gear of the launcher.

Did something fail? See [what to do](../install/README.md#if-something-does-not-go), or [ask](https://github.com/Gitnameb/umbriel-shell/issues).
