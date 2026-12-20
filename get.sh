#!/usr/bin/env bash
(
  set -euo pipefail
  umask 077
  version=0.2.1
  commit=52f30fc2b9acb4b3164e61ad297f64444f8edf09
  digest=dbf892a6e644ba187acf142a35c96b04b403beefcb3b585f40e4c2635234ce27
  repo=https://github.com/DevWizardHQ/supatwin
  work=$(mktemp -d)
  trap 'rm -rf "$work"' EXIT
  src="$work/supatwin-$version"
  echo "Getting SupaTwin v$version"
  if command -v git >/dev/null && git --version >/dev/null 2>&1; then
    git -c advice.detachedHead=false clone --quiet --depth 1 --branch "v$version" "$repo.git" "$src"
    if [ "$(git -C "$src" rev-parse HEAD)" != "$commit" ]; then
      echo 'Unexpected release commit. Installation stopped.' >&2
      exit 1
    fi
  else
    archive="$work/release.tar.gz"
    curl -fsSL --proto '=https' --proto-redir '=https' "$repo/releases/download/v$version/supatwin-$version.tar.gz" -o "$archive"
    if command -v sha256sum >/dev/null; then
      actual=$(sha256sum < "$archive")
    else
      actual=$(shasum -a 256 < "$archive")
    fi
    if [ "${actual%% *}" != "$digest" ]; then
      echo 'Archive checksum mismatch. Installation stopped.' >&2
      exit 1
    fi
    tar -xzf "$archive" -C "$work"
  fi
  bash "$src/install.sh"
)
