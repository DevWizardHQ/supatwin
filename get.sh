#!/usr/bin/env bash
(
  set -euo pipefail
  umask 077
  version=0.1.0
  commit=c3c9b9f378db0c6193c82c9bfbcaa475a939e4ae
  digest=69857a9a7cc5e300305813b1f6f0fb5ebb99e0d1ba525a6196a3a6ef5cde71d0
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
