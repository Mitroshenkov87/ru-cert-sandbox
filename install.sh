#!/bin/sh
# ru-cert-sandbox installer: no root needed. Checks dependencies, copies the
# program to ~/.local/bin and sets up the sandbox plus the menu entry.
# License: MIT.
set -eu

REPO_RAW="https://raw.githubusercontent.com/Mitroshenkov87/ru-cert-sandbox/main"
BIN_DIR="${RCS_BIN_DIR:-$HOME/.local/bin}"
DESKTOP_ICON=0
for a in "$@"; do
  case $a in
    --desktop-icon) DESKTOP_ICON=1 ;;
    -h|--help) echo "Usage: install.sh [--desktop-icon]"; exit 0 ;;
    *) echo "install.sh: unknown option $a" >&2; exit 1 ;;
  esac
done

say() { printf '%s\n' "$*"; }
fail() { printf 'install.sh: %s\n' "$*" >&2; exit 1; }

[ "$(uname -s)" = Linux ] || fail "this tool needs Linux"

missing=""
for c in bwrap certutil curl openssl; do
  command -v "$c" >/dev/null 2>&1 || missing="$missing $c"
done
have_browser=0
for b in /opt/google/chrome/google-chrome google-chrome google-chrome-stable chromium chromium-browser; do
  command -v "$b" >/dev/null 2>&1 && have_browser=1
done

pkg_for() { # pkg_for distro tool
  case $1:$2 in
    deb:bwrap) echo bubblewrap ;; deb:certutil) echo libnss3-tools ;; deb:*) echo "$2" ;;
    rpm:bwrap) echo bubblewrap ;; rpm:certutil) echo nss-tools ;; rpm:*) echo "$2" ;;
    arch:bwrap) echo bubblewrap ;; arch:certutil) echo nss ;; arch:*) echo "$2" ;;
    suse:bwrap) echo bubblewrap ;; suse:certutil) echo mozilla-nss-tools ;; suse:*) echo "$2" ;;
  esac
}
list_for() { out=""; for m in $missing; do out="$out $(pkg_for "$1" "$m")"; done; echo "${out# }"; }

if [ -n "$missing" ] || [ "$have_browser" = 0 ]; then
  [ -n "$missing" ] && say "Missing programs:$missing"
  if [ "$have_browser" = 0 ]; then
    say "No Google Chrome or Chromium found. Install one of them first:"
    say "  Google Chrome: https://www.google.com/chrome/   Chromium: from your distribution"
  fi
  if [ -n "$missing" ]; then
    say "Install the missing programs with one of these commands:"
    say "  Debian/Ubuntu:  sudo apt install $(list_for deb)"
    say "  Fedora:         sudo dnf install $(list_for rpm)"
    say "  Arch:           sudo pacman -S $(list_for arch)"
    say "  openSUSE:       sudo zypper install $(list_for suse)"
  fi
  fail "please install the missing programs and run the installer again"
fi

# Find the program: next to this installer (cloned repo / release), else download it.
src=""
case $0 in */*) d=$(dirname "$0") ;; *) d=. ;; esac
[ -f "$d/ru-cert-sandbox" ] && src="$d/ru-cert-sandbox"
tmp=""
if [ -z "$src" ]; then
  tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
  curl -fsSL --max-time 60 -o "$tmp/ru-cert-sandbox" "$REPO_RAW/ru-cert-sandbox" \
    || fail "could not download ru-cert-sandbox from $REPO_RAW"
  src="$tmp/ru-cert-sandbox"
fi
sh -n "$src" || fail "the program file is not a valid script"

mkdir -p "$BIN_DIR"
cp "$src" "$BIN_DIR/ru-cert-sandbox"
chmod 755 "$BIN_DIR/ru-cert-sandbox"
say "Installed $BIN_DIR/ru-cert-sandbox"

sb_home="${RCS_HOME:-$HOME/.local/share/ru-cert-sandbox}"
if [ -f "$sb_home/default/home/.pki/nssdb/cert9.db" ]; then
  say "Sandbox already set up; refreshing certificates."
  # shellcheck disable=SC2086
  "$BIN_DIR/ru-cert-sandbox" ${RCS_HOME:+--home "$RCS_HOME"} update-certs
elif [ "$DESKTOP_ICON" = 1 ]; then
  # shellcheck disable=SC2086
  "$BIN_DIR/ru-cert-sandbox" ${RCS_HOME:+--home "$RCS_HOME"} install --desktop-icon
else
  # shellcheck disable=SC2086
  "$BIN_DIR/ru-cert-sandbox" ${RCS_HOME:+--home "$RCS_HOME"} install
fi

say ""
say "Done. Open \"Russian Sites Browser\" from your applications menu."
case ":$PATH:" in *":$BIN_DIR:"*) ;; *)
  say "(Optional) $BIN_DIR is not in PATH; for terminal use run: export PATH=\"$BIN_DIR:\$PATH\"" ;;
esac
