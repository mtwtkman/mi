#!/usr/bin/env bash
set -euo pipefail
repo="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf -- "$tmp"' EXIT
export HOME="$tmp/home" DISTRO=arch
unset MI_PROFILE MI_PRESET MI_PACKAGES
bash "$repo/mi" localoverride --help
[[ ! -e "$HOME" ]]
if bash "$repo/mi" localoverride init --preset invalid; then exit 1; fi
[[ ! -e "$HOME" ]]
bash "$repo/mi" preset set potato
bash "$repo/mi" localoverride init
file="$HOME/.config/mi/overrides/arch.packages"
grep -qx '#-foot' "$file"
! grep -q '^[-+]' "$file"
! grep -qx '#-podman' "$file"
source "$repo/modules/preset.sh"
mi_load_install_list "$repo/profiles/potato/arch.packages" selected
mi_load_package_list "$repo/profiles/potato/arch.packages" expected
[[ "${selected[*]}" == "${expected[*]}" ]]
printf '+river\n' > "$file"
bash "$repo/mi" localoverride init --preset default
[[ "$(cat "$file")" == +river ]]
DISTRO=debian bash "$repo/mi" localoverride init --preset default
[[ -f "$HOME/.config/mi/overrides/debian-apt.packages" ]]
grep -qx '#-podman' "$HOME/.config/mi/overrides/debian.packages"
DISTRO=macos bash "$repo/mi" localoverride init
[[ -f "$HOME/.config/mi/overrides/macos.packages" ]]
echo 'Local override template tests passed.'
