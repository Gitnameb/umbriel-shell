# Shared by the scripts of this folder.

# say "English" "Spanish"
say() {
    case "${LC_ALL:-${LC_MESSAGES:-${LANG:-}}}" in
        es*) printf '%s\n' "$2" ;;
        *) printf '%s\n' "$1" ;;
    esac
}
step() { printf '\n\033[1m'; say "$1" "$2"; printf '\033[0m'; }
fail() { printf '\033[31m' >&2; say "$1" "$2" >&2; printf '\033[0m' >&2; exit 1; }

# Asks for the password once, with sudo or, where there is none, with the one of root.
as_root() {
    if command -v sudo >/dev/null && id -nG | tr ' ' '\n' | grep -qx sudo; then
        sudo -- "$@"
    else
        say "The password of root (the administrator) is needed." "Hace falta la contraseña de root (el administrador)."
        # The arguments reach the command as they are, whatever they contain.
        su root -s /bin/sh -c 'exec "$0" "$@"' -- "$@"
    fi
}
