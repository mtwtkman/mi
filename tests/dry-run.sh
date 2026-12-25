#!/usr/bin/env bash
set -euo pipefail
repo="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf -- "$tmp"' EXIT
export HOME="$tmp/home" DISTRO=arch
unset MI_PRESET MI_PROFILE MI_PACKAGES MI_DEPLOY_MODE
mkdir -p "$tmp/bin"
export PATH="$tmp/bin:$PATH"
export MI_TEST_LOG="$tmp/calls"
for command in sudo paru pacman brew curl git systemctl makepkg xbps-install xbps-remove; do
  cat > "$tmp/bin/$command" <<'MOCK'
#!/bin/bash
printf '%s\n' "$0 $*" >> "$MI_TEST_LOG"
exit 99
MOCK
  chmod +x "$tmp/bin/$command"
done
bash "$repo/mi" install --dry-run > "$tmp/plan"
grep -qx 'Preset: default' "$tmp/plan"
grep -qx '  podman' "$tmp/plan"
[[ ! -e "$HOME" && ! -e "$MI_TEST_LOG" ]]
mkdir -p "$HOME/.config/mi/overrides"
printf 'potato\n' > "$HOME/.config/mi/preset"
printf '+river\n-foot\n' > "$HOME/.config/mi/overrides/arch.packages"
bash "$repo/mi" install --dry-run > "$tmp/plan"
grep -qx 'Preset: potato' "$tmp/plan"
grep -qx '  river' "$tmp/plan"
# foot remains in the configuration plan, but not in the paru request.
sed '/^Configuration deployment/,$d' "$tmp/plan" > "$tmp/packages"
if grep -qx '  foot' "$tmp/packages"; then exit 1; fi
grep -qx 'Boxkit: skipped' "$tmp/plan"
if [[ "$(uname -s)" == Linux && "$(uname -m)" == x86_64 ]]; then
  grep -qx 'viwm: install latest GitHub release' "$tmp/plan"
fi
[[ ! -e "$HOME/.local" && ! -e "$HOME/.bashrc" && ! -e "$MI_TEST_LOG" ]]
bash "$repo/mi" install --dry-run --preset default > "$tmp/plan"
grep -qx 'Preset: default' "$tmp/plan"
bash "$repo/mi" install --preset potato --dry-run > "$tmp/plan"
grep -qx 'Preset: potato' "$tmp/plan"
DISTRO=debian bash "$repo/mi" install --dry-run > "$tmp/plan"
grep -q '^apt packages (' "$tmp/plan"
grep -q '^Homebrew packages (' "$tmp/plan"
DISTRO=macos bash "$repo/mi" install --dry-run > "$tmp/plan"
grep -q '^Homebrew packages (' "$tmp/plan"
DISTRO=void bash "$repo/mi" install --dry-run --preset default > "$tmp/plan"
grep -q '^XBPS packages (' "$tmp/plan"
grep -qx '  seatd' "$tmp/plan"
DISTRO=void bash "$repo/mi" localoverride init --preset potato
[[ -f "$HOME/.config/mi/overrides/void.packages" ]]
printf 'invalid\n' > "$HOME/.config/mi/overrides/arch.packages"
if bash "$repo/mi" install --dry-run; then exit 1; fi
if MI_PROFILE=container bash "$repo/mi" install --dry-run; then exit 1; fi
if bash "$repo/mi" install --dry-run --dry-run; then exit 1; fi
[[ ! -e "$MI_TEST_LOG" && ! -e "$HOME/.local" ]]
echo 'Dry-run regression tests passed.'
