#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
box=$(mktemp -d)
trap 'rm -rf "$box"' EXIT
export HOME="$box/home" XDG_CONFIG_HOME="$box/config"
unset SUPATWIN_DUMPS
export PATH="$HOME/.local/bin:$PATH"
mkdir -p "$HOME"
for f in get.sh install.sh supatwin tests/*.sh; do bash -n "$f"; done
if [ "${TEST_AUTO_INSTALL:-0}" != 1 ]; then
  for tool in gum pg_dump pg_restore psql; do "$tool" --version >/dev/null; done
fi
printf 'y\n~/Test dumps\n' > "$box/input"
if gum choose --help 2>&1 | grep -- '--label-delimiter' >/dev/null &&
   psql --version && pg_dump --version && pg_restore --version; then
  printf '~/Test dumps\n' > "$box/input"
fi
bash install.sh < "$box/input"
supatwin doctor
mkdir "$box/broken wrappers"
for tool in psql pg_dump pg_restore; do
  printf '%s\n' '#!/bin/bash' 'echo "service missing" >&2' 'exit 1' > "$box/broken wrappers/$tool"
  chmod +x "$box/broken wrappers/$tool"
done
PATH="$box/broken wrappers:$PATH" supatwin doctor
printf '\n' | PATH="$box/broken wrappers:$PATH" bash install.sh
test -d "$HOME/Test dumps"
supatwin --help | grep -F 'Test dumps'
mkdir "$box/temp files"
printf '\n' | TMPDIR="$box/temp files" bash -c "$(cat get.sh)"
test -z "$(ls -A "$box/temp files")"
supatwin --version | grep -F 'SupaTwin 0.1.0'
mkdir "$box/stub"
printf '%s\n' '#!/bin/bash' 'if [ "$1" = --version ]; then exit 0; fi' 'echo unexpected' > "$box/stub/git"
chmod +x "$box/stub/git"
if PATH="$box/stub:$PATH" TMPDIR="$box/temp files" bash get.sh </dev/null; then exit 1; fi
test -z "$(ls -A "$box/temp files")"
if [ "$(uname -s)" = Linux ] || [ "$(uname -s)" = Darwin ]; then
  printf '%s\n' '#!/bin/bash' 'exit 1' > "$box/stub/git"
  printf '\n' | PATH="$box/stub:$PATH" TMPDIR="$box/temp files" bash get.sh
  test -z "$(ls -A "$box/temp files")"
fi
test "$(cat "$XDG_CONFIG_HOME/supatwin/dumps")" = "$HOME/Test dumps"
if printf 'relative\n' | supatwin configure; then exit 1; fi
printf '%s\n' "$HOME/next" | supatwin configure
supatwin doctor | grep -F "$HOME/next"
if supatwin invalid; then exit 1; fi
printf '%s\n' 'unrelated' > "$HOME/.local/bin/supatwin"
if bash install.sh </dev/null; then exit 1; fi
grep -qx unrelated "$HOME/.local/bin/supatwin"
echo 'Installer checks passed'
