#!/usr/bin/env bash
set -euo pipefail

: "${AUR_SSH_PRIVATE_KEY:?AUR_SSH_PRIVATE_KEY secret is not set}"

pkgbase="$(awk -F' *= *' '/^pkgbase/{print $2; exit}' .SRCINFO)"
pkgver="$(awk -F' *= *' '/^\tpkgver/{print $2; exit}' .SRCINFO)"
pkgrel="$(awk -F' *= *' '/^\tpkgrel/{print $2; exit}' .SRCINFO)"

[ -n "$pkgbase" ] || { echo 'error: pkgbase not found in .SRCINFO' >&2; exit 2; }

install -d -m700 "$HOME/.ssh"
printf '%s\n' "$AUR_SSH_PRIVATE_KEY" > "$HOME/.ssh/aur"
chmod 600 "$HOME/.ssh/aur"
ssh-keyscan -t ed25519 aur.archlinux.org >> "$HOME/.ssh/known_hosts" 2>/dev/null
cat >> "$HOME/.ssh/config" <<EOF
Host aur.archlinux.org
  IdentityFile $HOME/.ssh/aur
  User aur
  StrictHostKeyChecking yes
EOF
chmod 600 "$HOME/.ssh/config"

workdir="$(mktemp -d)"
trap 'rm -rf "$workdir"' EXIT

git clone "ssh://aur@aur.archlinux.org/${pkgbase}.git" "$workdir/aur"
install -m644 PKGBUILD "$workdir/aur/PKGBUILD"
install -m644 .SRCINFO "$workdir/aur/.SRCINFO"

cd "$workdir/aur"
git config user.name 'github-actions[bot]'
git config user.email '41898282+github-actions[bot]@users.noreply.github.com'
git add PKGBUILD .SRCINFO
if git diff --cached --quiet; then
  echo 'AUR is already up to date'
  exit 0
fi
git commit -m "upgpkg: ${pkgbase} ${pkgver}-${pkgrel}"
git push origin HEAD:master
