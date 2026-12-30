# Quickshell, WirePlumber and the portal of Umbriel, newer than those of Debian: --packages release or git-dev. They are made here into packages, so
# apt knows about them: they are removed or replaced as any other, and when Debian has the same version, its own takes their place.
. "$(dirname "$0")/../common.sh"

debian="wireplumber quickshell"
# For the next time.
echo "$packages_from" | put "$state/packages-from"
# go_back PACKAGE...: to the ones of Debian.
go_back() {
    back=
    for package in "$@"; do
        official=$(apt-cache madison "$package" | awk '/Packages$/ && $3 !~ /~a13|[+]dev/ {print $3; exit}')
        [ -z "$official" ] || back="$back $package=$official"
    done
    [ -n "$back" ] || return 0
    step "Going back to the programs of Debian" "Volviendo a los programas de Debian"
    # shellcheck disable=SC2086 # One word per package.
    run apt-get install -y --no-install-recommends --allow-downgrades $back
}
# Only those that were made here. The word that tells it is in their version.
# shellcheck disable=SC2046 # One word per package.
# Where the first ones left it. It is not needed now.
run rm -f /etc/apt/sources.list.d/umbriel-edit-packages.sources
case "$packages_from" in
    debian)
        go_back $(dpkg-query -W -f '${Package} ${Version}\n' | sed -n 's/ .*~a13+[0-9]*$//p; s/ .*+dev[0-9].*$//p')
        exit 0
        ;;
    release)
        # Debian testing already has the others published, and the portal is only made with git-dev.
        if is_testing; then made='.*'; else made='xdg-desktop-portal-umbriel'; fi
        go_back $(dpkg-query -W -f '${Package} ${Version}\n' | sed -n "s/^\($made\) .*+dev[0-9].*\$/\1/p")
        if is_testing; then
            say "Debian testing already has the last ones published." "Debian testing ya trae los últimos publicados."
            exit 0
        fi
        ;;
esac

step "Making the newest programs (it takes from 10 to 30 minutes)" "Haciendo los programas más nuevos (tarda de 10 a 30 minutos)"
if [ -n "${DRY:-}" ]; then
    printf '  + %s: %s -> .deb\n' "$packages_from" "$debian$([ "$packages_from" = release ] || echo ' xdg-desktop-portal-umbriel')"
    exit 0
fi
apt-get update
apt_install dpkg-dev devscripts debhelper git

home=$(getent passwd "$user" | cut -d: -f6)
work="$home/.cache/umbriel-edit/packages"
as_user() { runuser -u "$user" -- env HOME="$home" DEBFULLNAME="Umbriel Edit" DEBEMAIL=umbriel-edit@localhost "$@"; }
in_folder() { folder=$1; shift; as_user env -C "$folder" "$@"; }
jobs=$(awk '/MemAvailable/{print int($2 / 1200000)}' /proc/meminfo)
[ "$jobs" -ge 1 ] || jobs=1
[ "$jobs" -le "$(nproc)" ] || jobs=$(nproc)

origin() {
    case "$1" in
        quickshell) echo https://github.com/quickshell-mirror/quickshell ;;
        wireplumber) echo https://gitlab.freedesktop.org/pipewire/wireplumber.git ;;
        xdg-desktop-portal-umbriel) echo https://github.com/noctalia-dev/xdg-desktop-portal-umbriel ;;
    esac
}
# The source code of Debian testing, read apart: apt has nothing of it in the system. By that word and not by its name, which changes with
# each Debian. The updates of the system do not depend on it either.
testing="$work/testing"
read_testing() {
    rm -rf "${testing:?}"
    as_user mkdir -p "$testing/lists/partial" "$testing/cache" || return 1
    keyring=/usr/share/keyrings/debian-archive-keyring
    if [ -e "$keyring.pgp" ]; then keyring=$keyring.pgp; else keyring=$keyring.gpg; fi
    as_user tee "$testing/testing.sources" >/dev/null <<END
Types: deb-src
URIs: http://deb.debian.org/debian
Suites: testing
Components: main
Signed-By: $keyring
END
    # Those of the system are read before, for its proxy. What it does after an update is not for this.
    as_user tee "$testing/apt.conf" >/dev/null <<END
Dir::Etc::sourcelist "$testing/testing.sources";
Dir::Etc::sourceparts "/dev/null";
Dir::Etc::preferencesparts "/dev/null";
Dir::State::lists "$testing/lists";
Dir::Cache "$testing/cache";
#clear APT::Update::Pre-Invoke;
#clear APT::Update::Post-Invoke;
#clear APT::Update::Post-Invoke-Success;
END
    as_user apt-get -c "$testing/apt.conf" update
}
# has_version PACKAGE VERSION: it is already installed, so it is not made again.
has_version() { [ "$(dpkg-query -W -f '${Version}' "$1" 2>/dev/null)" = "$2" ]; }
# build PACKAGE: leaves its packages in $work/PACKAGE, or none if there is nothing newer.
build() {
    rm -rf "${work:?}/$1"
    as_user mkdir -p "$work/$1"
    if [ "$1" = xdg-desktop-portal-umbriel ]; then
        # It is not in Debian.
        in_folder "$work/$1" apt-get source -qq --only-source "$1" || return 1
    else
        in_folder "$work/$1" apt-get -c "$testing/apt.conf" source -qq --only-source "$1" || return 1
    fi
    source=$(find "$work/$1" -mindepth 1 -maxdepth 1 -type d)
    if [ "$packages_from" = git-dev ]; then
        # The way in which Debian packs it, with the code of today. The patches of Debian are for its version.
        as_user git clone -q --filter=blob:none "$(origin "$1")" "$work/$1/code" || return 1
        as_user cp -r "$source/debian" "$work/$1/code/"
        rm -rf "$work/$1/code/debian/patches"
        date=$(git -c safe.directory='*' -C "$work/$1/code" log -1 --format=%cd --date=format:%Y%m%d%H%M)
        old=$(in_folder "$source" dpkg-parsechangelog -S Version)
        ! has_version "$1" "${old%-*}+dev$date" || return 0
        source="$work/$1/code"
        as_user sh -c 'echo "3.0 (native)" > "$1/debian/source/format"' sh "$source"
        in_folder "$source" dch -b -v "${old%-*}+dev$date" --distribution unstable "Code of $date." || return 1
        # What changed since that version is not a mistake.
        rm -f "$source"/debian/*.symbols
    else
        ! has_version "$1" "$(in_folder "$source" dpkg-parsechangelog -S Version)~a13+1" || return 0
        in_folder "$source" dch -b -l "~a13+" --distribution trixie "Made for Debian 13." || return 1
    fi
    # Only for GNOME, and that of Debian 13 cannot with this.
    sed -i '/dh-sequence-gnome,/d' "$source/debian/control"
    set -- "$1" "$source"
    if is_testing; then apt-get build-dep -y "$2"; else apt-get build-dep -y -t trixie-backports "$2"; fi || return 1
    in_folder "$2" env DEB_BUILD_OPTIONS="nocheck nodoc noautodbgsym parallel=$jobs" nice dpkg-buildpackage -b -uc -us || return 1
}
[ "$packages_from" = release ] || debian="$debian xdg-desktop-portal-umbriel"
# For what each one tells, which is written before anything else.
as_user mkdir -p "$work"
read_testing || fail "The source code of Debian testing cannot be read. Try again later." "No se puede leer el código de Debian testing. Prueba más tarde."
failed=
total=$(echo "$debian" | wc -w)
number=0
for program in $debian; do
    number=$((number + 1))
    step "$program ($number of $total)" "$program ($number de $total)"
    watcher=
    : > "$work.$program.log"
    # Only where somebody looks at it: in a file it would be thousands of lines.
    if [ -t 1 ]; then
        progress "$work.$program.log" &
        watcher=$!
    fi
    made=1
    build "$program" > "$work.$program.log" 2>&1 || made=
    if [ -n "$watcher" ]; then
        kill "$watcher" 2>/dev/null || true
        wait "$watcher" 2>/dev/null || true
        printf '\r\033[K'
    fi
    if [ -n "$made" ]; then
        # Only the packages that are already installed: the others are not needed.
        files=
        for file in "$work/$program"/*.deb; do
            [ -e "$file" ] || continue
            name=$(dpkg-deb -f "$file" Package)
            ! dpkg-query -W -f '${Status}' "$name" 2>/dev/null | grep -q ' installed$' || files="$files $file"
        done
        if [ -z "$files" ]; then
            say "It is already the newest." "Ya es el más nuevo."
            continue
        fi
        # shellcheck disable=SC2086 # One word per file.
        apt-get install -y --no-install-recommends --allow-downgrades $files || failed="$failed $program"
    else
        failed="$failed $program"
    fi
done
rm -rf "${testing:?}"
# The shell works with any of them.
[ -z "$failed" ] || say "These could not be made, and those that there were stay:$failed. What happened is in $work.*.log" \
    "Estos no se pudieron hacer, y quedan los que había:$failed. Lo que pasó está en $work.*.log"
