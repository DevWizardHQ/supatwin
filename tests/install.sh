#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
box=$(mktemp -d)
trap 'rm -rf "$box"' EXIT
export HOME="$box/home" XDG_CONFIG_HOME="$box/config"
unset SUPATWIN_DUMPS
export PATH="$HOME/.local/bin:$PATH"
mkdir -p "$HOME"
for f in install.sh supatwin tests/*.sh; do bash -n "$f"; done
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
test -d "$HOME/Test dumps"
supatwin --help | grep -F 'Test dumps'
printf '\n' | bash install.sh
test "$(cat "$XDG_CONFIG_HOME/supatwin/dumps")" = "$HOME/Test dumps"
if printf 'relative\n' | supatwin configure; then exit 1; fi
printf '%s\n' "$HOME/next" | supatwin configure
supatwin doctor | grep -F "$HOME/next"
if supatwin invalid; then exit 1; fi
printf '%s\n' 'unrelated' > "$HOME/.local/bin/supatwin"
if bash install.sh </dev/null; then exit 1; fi
grep -qx unrelated "$HOME/.local/bin/supatwin"
echo 'Installer checks passed'
