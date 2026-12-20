#!/usr/bin/env bash
(
  set -euo pipefail
  umask 077
  version=0.1.1
  commit=22066ddb8a40c8673e647f35981dd756becfa7c8
  digest=91db7b4eb4cb57ec1b96a4124efe6229f286954899a9a1ad28df9fe8a4d14954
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
