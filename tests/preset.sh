#!/usr/bin/env bash
set -euo pipefail
repo="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf -- "$tmp"' EXIT
export HOME="$tmp/home" XDG_CONFIG_HOME="$tmp/home/.config" DISTRO=arch
unset MI_PRESET MI_PACKAGES MI_PROFILE MI_DEPLOY_MODE
mkdir -p "$HOME" "$tmp/bin"
export PATH="$tmp/bin:$PATH"
export MI_TEST_LOG="$tmp/log"
cat > "$tmp/bin/paru" <<'MOCK'
#!/bin/bash
printf '%s\n' "$*" >> "$MI_TEST_LOG"
MOCK
chmod +x "$tmp/bin/paru"
bash "$repo/mi" preset set potato
[[ "$(bash "$repo/mi" preset)" == potato ]]
# Test installer without touching the real host: direct distro invocation
# with container profile suppresses service management.
HOME="$tmp/container-home" XDG_CONFIG_HOME="$tmp/container-home/.config" \
  MI_PRESET=potato MI_PROFILE=container bash "$repo/distro/arch.sh" install
grep -q 'bash bash-completion foot' "$MI_TEST_LOG"
if grep -Eq 'podman|crun|slirp4netns' "$MI_TEST_LOG"; then exit 1; fi
# Verify the saved preset in a fresh host HOME; never activate real services.
unset XDG_RUNTIME_DIR
bash "$repo/mi" deploy
[[ -L "$HOME/.bashrc" ]]
[[ -L "$HOME/.config/nvim" ]]
[[ ! -e "$HOME/.pi/agent/settings.json" ]]
# Explicit selection overrides the preset.
bash "$repo/mi" deploy --preset potato pi
[[ -L "$HOME/.pi/agent/settings.json" ]]
if bash "$repo/mi" deploy --preset invalid; then exit 1; fi
source "$repo/modules/select_packages.sh"
MI_PRESET=potato mi_select_packages "$repo" profile
[[ " ${packages[*]} " == *" neovim "* ]]
[[ " ${packages[*]} " == *" viwm "* ]]
[[ " ${packages[*]} " != *" pi "* ]]
MI_PRESET=default mi_select_packages "$repo" profile
[[ " ${packages[*]} " == *" pi "* ]]
bash "$repo/mi" preset set default
[[ "$(bash "$repo/mi" preset)" == default ]]
echo 'Preset regression tests passed.'
