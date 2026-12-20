#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
box=$(mktemp -d)
trap 'rm -rf "$box"' EXIT
export HOME="$box/user home" XDG_CONFIG_HOME="$box/config" FIXTURES="$box/files"
bin="$HOME/.local/bin"
cfg="$XDG_CONFIG_HOME/supatwin"
mkdir -p "$bin" "$cfg/connections" "$FIXTURES"
export PATH="$bin:$PATH"
cp supatwin "$bin/supatwin"
printf 'private\n' > "$cfg/connections/example"
printf '%s\n' "$box/data" > "$cfg/dumps"
sed 's/^VERSION=.*/VERSION=0.10.0/' supatwin > "$FIXTURES/supatwin"
cat > "$bin/curl" <<'MOCK'
#!/usr/bin/env bash
set -eu
echo request >> "$FIXTURES/requests"
if [ "${OFFLINE:-0}" = 1 ]; then exit 1; fi
while [ "$#" -gt 1 ]; do
  if [ "$1" = -o ]; then dest=$2; fi
  shift
done
case "$1" in
  */latest) echo "https://github.com/DevWizardHQ/supatwin/releases/tag/v${LATEST:-0.10.0}" ;;
  */download/v0.10.0/*) cp "$FIXTURES/${1##*/}" "$dest" ;;
  *) exit 2 ;;
esac
MOCK
chmod +x "$bin/curl"
supatwin update --check | grep -F '0.10.0 is available'
LATEST=0.1.9 supatwin update --check | grep 'up to date'
if OFFLINE=1 supatwin update --check; then exit 1; fi
if LATEST=bad supatwin update --check; then exit 1; fi
printf 'n\n' | supatwin update
cmp supatwin "$bin/supatwin"
echo 'invalid  supatwin' > "$FIXTURES/SHA256SUMS"
if printf 'y\n' | supatwin update; then exit 1; fi
cmp supatwin "$bin/supatwin"
test ! -e "$bin/supatwin.previous"
write_manifest() {
  local digest
  if command -v sha256sum >/dev/null; then
    digest=$(sha256sum < "$FIXTURES/supatwin")
  else
    digest=$(shasum -a 256 < "$FIXTURES/supatwin")
  fi
  printf '%s  supatwin\r\n' "${digest%% *}" > "$FIXTURES/SHA256SUMS"
}
write_manifest
printf 'yes\n' | supatwin update
supatwin --version | grep '0.10.0'
OFFLINE=1 supatwin update --rollback
cmp supatwin "$bin/supatwin"
if supatwin update --rollback; then exit 1; fi
# Run the startup path with a simulated terminal and stop before any database tools.
sed -e 's/\[ -t 0 \]/true/g' -e '/^select_pg_client() {/i\
exit 0
' supatwin > "$bin/supatwin"
sed -e '/^select_pg_client() {/i\
exit 0
' "$FIXTURES/supatwin" > "$FIXTURES/next"
mv "$FIXTURES/next" "$FIXTURES/supatwin"
write_manifest
: > "$FIXTURES/requests"
supatwin configure --updates off
supatwin
test ! -s "$FIXTURES/requests"
supatwin configure --updates ask
printf 'n\n' | supatwin
supatwin
test "$(wc -l < "$FIXTURES/requests")" -eq 1
echo 1 > "$cfg/last-check"
OFFLINE=1 supatwin
echo 1 > "$cfg/last-check"
supatwin configure --updates auto
supatwin
supatwin --version | grep '0.10.0'
grep -qx private "$cfg/connections/example"
test "$(cat "$cfg/dumps")" = "$box/data"
echo 'Update checks passed'
