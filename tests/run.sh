#!/bin/sh
# Integration test: temp HOME and temp --home; install, desktop entry, status,
# check, control, install.sh, uninstall. Never touches the real home.
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
S="$ROOT/ru-cert-sandbox"
T=$(mktemp -d); fail=0
export HOME="$T" XDG_DATA_HOME="$T/.local/share"
H="$T/sb"
APP="$XDG_DATA_HOME/applications/ru-cert-sandbox.desktop"
ICON="$XDG_DATA_HOME/icons/hicolor/scalable/apps/ru-cert-sandbox.svg"
ok() { echo "PASS: $*"; }
bad() { echo "FAIL: $*"; fail=1; }
if command -v shellcheck >/dev/null; then
  if shellcheck "$S" "$ROOT/install.sh"; then ok shellcheck; else bad shellcheck; fi
fi
if "$S" --home "$H" install --desktop-icon; then ok install; else bad install; fi
if [ -f "$APP" ] && [ -f "$ICON" ] && [ -f "$T/Desktop/ru-cert-sandbox.desktop" ]; then ok "menu entry, icon, desktop icon created"; else bad "desktop files missing"; fi
if command -v desktop-file-validate >/dev/null; then
  if desktop-file-validate "$APP"; then ok desktop-file-validate; else bad desktop-file-validate; fi
fi
grep -q '^Actions=Remove;' "$APP" && grep -q 'remove$' "$APP" && ok "remove action" || bad "remove action"
grep -qi 'MimeType' "$APP" && bad "must not register URL handler" || ok "no URL handler"
if "$S" --home "$H" status | grep -q 'Russian Trusted Sub CA: until Mar  6 .* 2027' && ! "$S" --home "$H" status | grep -q MISSING; then ok status; else bad status; fi
if "$S" --home "$H" check www.sberbank.ru; then ok "sberbank valid"; else bad "sberbank should be valid"; fi
E="$H/control"; mkdir -p "$E/home/.pki/nssdb"; certutil -d "sql:$E/home/.pki/nssdb" -N --empty-password
if "$S" --home "$H" --profile control check www.sberbank.ru; then bad "control should fail"; else ok "control (empty db) fails"; fi
"$S" --home "$H" check github.com; echo "INFO: github.com rc=$?"
if "$S" --home "$H" uninstall && [ ! -d "$H/default" ] && [ ! -f "$APP" ] && [ ! -f "$ICON" ] && [ ! -f "$T/Desktop/ru-cert-sandbox.desktop" ]; then ok "uninstall removes sandbox, menu entry, icons"; else bad uninstall; fi
# install.sh from the source folder, into the temp HOME
if sh "$ROOT/install.sh" >/dev/null && [ -x "$T/.local/bin/ru-cert-sandbox" ] && [ -f "$APP" ]; then ok "install.sh"; else bad install.sh; fi
if "$T/.local/bin/ru-cert-sandbox" uninstall && [ ! -f "$APP" ]; then ok "uninstall after install.sh"; else bad "uninstall after install.sh"; fi
# missing dependency message
mkdir -p "$T/nobin"; ln -s "$(command -v sh)" "$T/nobin/sh"; ln -s "$(command -v uname)" "$T/nobin/uname"
out=$(PATH="$T/nobin" sh "$ROOT/install.sh" 2>&1); rc=$?
if [ $rc -ne 0 ] && echo "$out" | grep -q 'sudo apt install bubblewrap libnss3-tools curl openssl'; then ok "missing-deps message"; else bad "missing-deps message"; echo "$out"; fi
rm -rf "$T"; exit $fail
