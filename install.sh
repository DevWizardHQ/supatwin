#!/usr/bin/env bash
set -euo pipefail
umask 077
cd "$(dirname "$0")"
bin="$HOME/.local/bin"
tools="$HOME/.local/share/supatwin"
os=$(uname -s)
arch=$(uname -m)
case "$os" in MINGW*|MSYS*) os=Windows ;; esac
case "$arch" in aarch64) arch=arm64 ;; esac
stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT
die() { echo "$*" >&2; exit 1; }
have() { command -v "$1" >/dev/null; }
confirm() {
  local reply
  read -r -p "$1 [Y/n] " reply || exit 130
  reply=${reply%$'\r'}
  case "$reply" in ''|y|Y|yes|Yes) return 0 ;; *) return 1 ;; esac
}
fetch() {
  local digest
  curl --proto '=https' --proto-redir '=https' -fsSL --retry 2 "$1" -o "$2"
  if have sha256sum; then digest=$(sha256sum "$2"); else digest=$(shasum -a 256 "$2"); fi
  [ "${digest%% *}" = "$3" ] || die "Checksum mismatch for $1"
}
linux_packages() {
  local pg pkg
  local packages=() elevate=()
  if [ "$(id -u)" != 0 ]; then
    have sudo || die 'Install sudo or ask an administrator for dependencies.'
    elevate=(sudo)
  fi
  if have apt-get; then
    pkg=apt-get; pg=postgresql-client
  elif have dnf; then
    pkg=dnf; pg=postgresql
  elif have pacman; then
    pkg=pacman; pg=postgresql-libs
  elif have zypper; then
    pkg=zypper; pg=postgresql
  else
    die 'Automatic setup supports apt, dnf, pacman and zypper. Install the missing tools manually.'
  fi
  if [ "$need_pg" = yes ]; then packages+=("$pg"); fi
  if [ "$need_gum" = yes ]; then packages+=(curl ca-certificates tar gzip coreutils); fi
  if [ "$need_utils" = yes ]; then
    packages+=(coreutils gawk grep sed)
    case "$pkg" in apt-get) packages+=(ncurses-bin) ;; *) packages+=(ncurses) ;; esac
  fi
  case "$pkg" in
    apt-get) ${elevate[@]+"${elevate[@]}"} apt-get update
      ${elevate[@]+"${elevate[@]}"} apt-get install -y "${packages[@]}" ;;
    dnf) ${elevate[@]+"${elevate[@]}"} dnf install -y "${packages[@]}" ;;
    pacman) ${elevate[@]+"${elevate[@]}"} pacman -S --needed --noconfirm "${packages[@]}" ;;
    zypper) ${elevate[@]+"${elevate[@]}"} zypper --non-interactive install "${packages[@]}" ;;
  esac
}
mac_packages() {
  if ! have brew; then
    confirm 'Install Homebrew from the official installer?' || exit 1
    fetch https://raw.githubusercontent.com/Homebrew/install/6e00322e1cb8d4a9f048a35857771ab8a3f4eb00/install.sh "$stage/brew" 1a3e980f037257256f665a6dd3a67091d6f760e62459ea73c1bbd2e454c6530b
    /bin/bash "$stage/brew"
  fi
  if [ "$need_pg" = yes ]; then brew install libpq; fi
  if [ "$need_gum" = yes ]; then brew install gum; fi
}
portable_gum() {
  local digest stem
  stem="gum_2.0.2_${os}_${arch}"
  case "$os-$arch" in
    Linux-arm64) digest=8ebf8b54ec1e8c81f2bb58b59ff9b70998186a4d11375f0cf357b80e0ccfa1d5 ;;
    Linux-x86_64) digest=d842e06d93dbed90af48cb8dd10698db6f22e331fc40346bb37bbc753109edc2 ;;
    Windows-x86_64) digest=0397091dec9b4e8f00e02b90fd3eb07bf45acabbdb61d67437950f18e03a8b79 ;;
    *) die "Install Gum manually on $os $arch." ;;
  esac
  if [ "$os" = Windows ]; then
    fetch "https://github.com/charmbracelet/gum/releases/download/v2.0.2/$stem.zip" "$stage/gum.zip" "$digest"
    extract_windows "$stage/gum.zip" "$stage" "$stem/gum.exe"
    install -m 755 "$stage/$stem/gum.exe" "$tools/bin/gum.exe"
  else
    fetch "https://github.com/charmbracelet/gum/releases/download/v2.0.2/$stem.tar.gz" "$stage/gum.tgz" "$digest"
    tar -xzf "$stage/gum.tgz" -C "$stage" "$stem/gum"
    install -m 755 "$stage/$stem/gum" "$tools/bin/gum"
  fi
}
extract_windows() {
  local archive=$1 destination=$2
  shift 2
  local tar_exe
  tar_exe="$(cygpath -u "$WINDIR")/System32/tar.exe"
  [ -x "$tar_exe" ] || die 'Windows tar.exe is required. Use Windows 10 1803 or newer.'
  "$tar_exe" -xf "$(cygpath -w "$archive")" -C "$(cygpath -w "$destination")" "$@"
}
windows_packages() {
  [ "$arch" = x86_64 ] || die 'Use x64 Git Bash or WSL 2.'
  if [ "$need_pg" = yes ]; then
    fetch https://get.enterprisedb.com/postgresql/postgresql-18.7-1-windows-x64-binaries.zip "$stage/postgres.zip" ead0bbc27fb678fa24dcf86b738981323042abd073c744103bf7f3aed23f9a33
    extract_windows "$stage/postgres.zip" "$tools" pgsql/bin pgsql/lib pgsql/share
  fi
}
echo "SupaTwin · $os $arch"
if [ -e "$bin/supatwin" ] && ! grep -q '^# SupaTwin CLI$' "$bin/supatwin"; then
  die "Refusing to overwrite unrelated file $bin/supatwin"
fi
export PATH="$tools/bin:$tools/pgsql/bin:$PATH:/opt/homebrew/bin:/usr/local/bin:/opt/homebrew/opt/libpq/bin:/usr/local/opt/libpq/bin"
need_pg=no need_gum=no need_utils=no
bash ./supatwin --check-postgres >/dev/null 2>&1 || need_pg=yes
gum choose --help 2>&1 | grep -- '--label-delimiter' >/dev/null || need_gum=yes
for tool in awk grep sed clear tput comm sort paste cut tr head tail wc du; do
  have "$tool" || need_utils=yes
done
mkdir -p "$tools/bin" "$bin"
if [ "$need_pg$need_gum$need_utils" != nonono ]; then
  echo "Setup needed – PostgreSQL clients: $need_pg, Gum: $need_gum, system utilities: $need_utils"
  confirm 'Install missing dependencies now?' || exit 1
  case "$os" in
    Darwin) mac_packages ;;
    Linux) linux_packages ;;
    Windows) windows_packages ;;
    *) die "Unsupported OS: $os" ;;
  esac
  if [ "$os" != Darwin ] && [ "$need_gum" = yes ]; then portable_gum; fi
fi
for tool in awk grep sed clear comm sort paste cut tr head tail wc du; do
  have "$tool" || die "Missing utility: $tool"
done
gum choose --help | grep -- '--label-delimiter' >/dev/null || die 'Update Charmbracelet Gum.'
bash ./supatwin configure
bash ./supatwin doctor
tmp=$(mktemp "$bin/.supatwin.XXXXXX")
install -m 755 ./supatwin "$tmp"
if [ -f "$bin/supatwin" ] && ! cmp -s "$tmp" "$bin/supatwin"; then
  previous=$(mktemp "$bin/.previous.XXXXXX")
  install -m 755 "$bin/supatwin" "$previous"
  mv -f "$previous" "$bin/supatwin.previous"
fi
mv -f "$tmp" "$bin/supatwin"
case ":$PATH:" in
  *":$bin:"*) ;;
  *)
    case "${SHELL:-}" in */zsh) rc="$HOME/.zshrc" ;; *) rc="$HOME/.bashrc" ;; esac
    line='export PATH="$HOME/.local/bin:$PATH"'
    if confirm "Add ~/.local/bin to PATH in $rc?"; then
      grep -Fqx "$line" "$rc" 2>/dev/null || printf '\n%s\n' "$line" >> "$rc"
    fi
    echo "For this shell run: $line" ;;
esac
echo 'Installed. Run supatwin to start.'
