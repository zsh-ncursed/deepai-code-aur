#!/usr/bin/env bash
set -euo pipefail

image="${ARCH_IMAGE:-archlinux:latest}"

# Build inside the container in /tmp so the bind-mounted workspace keeps its
# ownership (CI commits to it after the build).
docker run --rm --network host -v "$PWD:/src" -w /src "$image" bash -lc '
  set -euo pipefail
  pacman -Sy --noconfirm --needed --disable-download-timeout base-devel
  useradd -m builder
  rm -rf /tmp/build && mkdir -p /tmp/build
  cp -a /src/PKGBUILD /tmp/build/
  shopt -s nullglob
  for f in /src/*.AppImage; do cp -a "$f" /tmp/build/; done
  chown -R builder:builder /tmp/build
  su - builder -c "cd /tmp/build && makepkg --nodeps --noconfirm"
  cp -f /tmp/build/*.pkg.tar.zst /src/
  for f in /tmp/build/*.AppImage; do cp -f "$f" /src/; done
  chown --reference=/src/PKGBUILD /src/*.pkg.tar.zst /src/*.AppImage 2>/dev/null || true
'
