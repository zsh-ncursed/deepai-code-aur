#!/usr/bin/env bash
set -euo pipefail

feed="${FEED_URL:-https://downloads.deepai.org/deepai-code/releases/latest-linux.yml}"
pkgbuild="${1:-PKGBUILD}"

yml="$(curl -fsSL "$feed")"
version="$(printf '%s\n' "$yml" | awk '/^version:/{print $2; exit}')"
b64="$(printf '%s\n' "$yml" | awk '/^sha512:/{print $2; exit}')"

[ -n "$version" ] && [ -n "$b64" ] || { echo "error: cannot parse $feed" >&2; exit 2; }

# latest-linux.yml ships base64; PKGBUILD needs hex
sha="$(printf '%s' "$b64" | base64 -d | od -An -v -tx1 | tr -d ' \n')"

current="$(awk -F= '/^pkgver=/{print $2; exit}' "$pkgbuild")"
current_sha="$(awk -F"'" '/^sha512sums=/{print $2; exit}' "$pkgbuild")"
rel="$(awk -F= '/^pkgrel=/{print $2; exit}' "$pkgbuild")"

if [ "$version" = "$current" ] && [ "$sha" = "$current_sha" ]; then
  echo "up-to-date: $current"
  exit 0
fi

if [ "$version" = "$current" ]; then
  echo "same version $current but new checksum: bumping pkgrel"
  sed -i -E "s/^pkgrel=.*/pkgrel=$((rel + 1))/; s/^sha512sums=.*/sha512sums=('$sha')/" "$pkgbuild"
else
  echo "new version: $current -> $version"
  sed -i -E "s/^pkgver=.*/pkgver=$version/; s/^pkgrel=.*/pkgrel=1/; s/^sha512sums=.*/sha512sums=('$sha')/" "$pkgbuild"
fi
