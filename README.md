# deepai-code-bin

Arch Linux package for the [DeepAI Code](https://deepai.org) desktop app.
It repackages the official prebuilt AppImage; nothing is built from source.

AUR: <https://aur.archlinux.org/packages/deepai-code-bin>
Source: <https://github.com/zsh-ncursed/deepai-code-aur>

## Install

```sh
yay -S deepai-code-bin
# or
git clone https://aur.archlinux.org/deepai-code-bin.git
cd deepai-code-bin
makepkg -si
```

User data lives in `~/.deepai-code` (and `~/.config/deepai-code-v2`) and is
not touched by the package.

## What the package does

- downloads `DeepAI-Code-<version>-x86_64.AppImage` from
  `https://downloads.deepai.org/deepai-code/releases/`;
- verifies it against the `sha512` published in the vendor's
  `latest-linux.yml`;
- extracts it to `/opt/deepai-code`;
- installs `/usr/bin/deepai-code`, a `.desktop` entry and the icon.

The AppImage is fetched when the package is **built** (on the user's machine
or in CI), not at install time: pacman packages must install offline.

## Updates

The app bundles `electron-updater`, but self-updating only works when it runs
from a real `.AppImage`. Here the app runs from `/opt`, so updates arrive
through pacman/AUR:

```sh
yay -Syu
```

## CI/CD

`.github/workflows/build.yml` builds and lints the package in an
`archlinux:latest` container on every push and pull request.

`.github/workflows/update-aur.yml` runs every 6 hours and on demand:

1. reads the vendor feed `latest-linux.yml`;
2. if `version` or `sha512` changed, updates `pkgver`, `pkgrel` and
   `sha512sums`;
3. regenerates `.SRCINFO`;
4. builds the package in a clean Arch container (so a broken package never
   reaches AUR);
5. commits to this repository and pushes `PKGBUILD` + `.SRCINFO` to AUR.

AUR stores recipes only. Users of the AUR package download the AppImage and
build the package locally. A prebuilt binary repository (`pacman -S` without
building) is a separate thing — see *Binary repo* below.

GitHub disables scheduled workflows after 60 days without repository
activity; re-enable the workflow or push a commit occasionally.

## One-time setup

1. Push this repository to GitHub (this one:
   <https://github.com/zsh-ncursed/deepai-code-aur>).
2. Create an AUR account and add an SSH public key:
   <https://aur.archlinux.org/account/>
3. Create a deploy key:

   ```sh
   ssh-keygen -t ed25519 -C aur-deploy -f aur_deploy -N ''
   ```

   Add `aur_deploy.pub` to the AUR account and the private key as the
   repository secret `AUR_SSH_PRIVATE_KEY`
   (Settings -> Secrets and variables -> Actions).
4. Settings -> Actions -> General -> Workflow permissions: **Read and write**.
5. Run the `update-aur` workflow once (Actions -> update-aur -> Run workflow).

No AUR web submission is needed: pushing to
`ssh://aur@aur.archlinux.org/deepai-code-bin.git` creates the package if it
does not exist yet.

## Maintenance

- Packaging-only change: bump `pkgrel` manually.
- Set the `# Maintainer:` line in `PKGBUILD` to your name/email.
- Same upstream version but a new AppImage checksum (re-release): the update
  script bumps `pkgrel` automatically.
- New upstream version: `pkgver` is updated automatically and `pkgrel`
  resets to 1.
- Proprietary application: `license=('custom:DeepAI')`; the AppImage is
  redistributed as published by DeepAI. Check the vendor's terms.

## Binary repo (optional)

To let users install without building, add a second workflow that builds the
package and publishes it with `repo-add` to a static host (GitHub Pages,
Cloudflare R2, etc.). This repository intentionally does not do that: AUR is
recipe-only.