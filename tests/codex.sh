#!/usr/bin/env bash
set -euo pipefail
repo="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf -- "$tmp"' EXIT
export DISTRO=ubuntu MI_PROFILE=container
unset MI_PRESET MI_PACKAGES MI_DEPLOY_MODE XDG_CONFIG_HOME
mkdir -p "$tmp/bin"
# Do not rely on whether the CI runner happens to have Codex installed.
export PATH="$tmp/bin:/usr/bin:/bin"
export MI_TEST_LOG="$tmp/calls"
export MI_TEST_MODE=success
cat > "$tmp/bin/curl" <<'MOCK'
#!/bin/bash
set -eu
[[ "$*" == "-fsSL https://chatgpt.com/codex/install.sh -o "* ]]
printf 'download\n' >> "$MI_TEST_LOG"
cat > "$4" <<'INSTALLER'
#!/bin/sh
set -eu
printf 'installer\n' >> "$MI_TEST_LOG"
test "$CODEX_NON_INTERACTIVE" = 1
test "$CODEX_INSTALL_DIR" = "$HOME/.local/bin"
test "$CODEX_HOME" = "$HOME/.codex"
test "${PATH%%:*}" = "$CODEX_INSTALL_DIR"
test "$CODEX_INSTALL_DAEMON_ONLY" = 0
test "$CODEX_INSTALL_DEFER_SELECTION" = 0
if [ "$MI_TEST_MODE" = missing-binary ]; then exit 0; fi
mkdir -p "$CODEX_INSTALL_DIR"
printf '#!/bin/sh\necho codex-cli 0.180.0\n' > "$CODEX_INSTALL_DIR/codex"
chmod +x "$CODEX_INSTALL_DIR/codex"
if [ "$MI_TEST_MODE" = installer-failure ]; then exit 21; fi
INSTALLER
if [[ "$MI_TEST_MODE" == download-failure ]]; then exit 22; fi
MOCK
chmod +x "$tmp/bin/curl"

# Fresh deployment installs the CLI without writing shell startup files.
export HOME="$tmp/fresh"
bash "$repo/mi" deploy
[[ "$("$HOME/.local/bin/codex" --version)" == 'codex-cli 0.180.0' ]]
cmp "$HOME/.codex/hooks.json" "$repo/packages/codex/this/hooks.json"
[[ ! -L "$HOME/.codex/hooks.json" && ! -e "$HOME/.bashrc" ]]
printf 'download\ninstaller\n' > "$tmp/expected"
cmp "$MI_TEST_LOG" "$tmp/expected"
cp -a "$HOME" "$tmp/before"
bash "$repo/mi" deploy
cmp "$MI_TEST_LOG" "$tmp/expected"
diff -r --no-dereference "$tmp/before" "$HOME"

# A failed comparison must leave even a locally modified copy in place.
printf 'local edit\n' > "$HOME/.config/git/local"
cp -a "$HOME" "$tmp/edited"
mkdir "$tmp/broken"
printf '#!/bin/sh\nexit 2\n' > "$tmp/broken/diff"
chmod +x "$tmp/broken/diff"
if PATH="$tmp/broken:$PATH" bash "$repo/mi" deploy git; then
  echo 'Expected comparison failure' >&2
  exit 1
fi
diff -r --no-dereference "$tmp/edited" "$HOME"

# Selecting unrelated packages or host-mode copies must not fetch the CLI.
HOME="$tmp/selected" MI_PACKAGES=git bash "$repo/mi" deploy
[[ ! -e "$tmp/selected/.local/bin/codex" ]]
HOME="$tmp/host-copy" MI_PROFILE=host MI_PACKAGES=codex bash "$repo/mi" deploy
[[ -f "$tmp/host-copy/.codex/hooks.json" && ! -e "$tmp/host-copy/.local/bin/codex" ]]
cmp "$MI_TEST_LOG" "$tmp/expected"

# Positional selection of codex also installs the CLI for a container.
HOME="$tmp/positional" bash "$repo/mi" deploy codex
[[ -x "$tmp/positional/.local/bin/codex" && ! -e "$tmp/positional/.config/git" ]]
# Explicit Pi selection is no longer supported.
if HOME="$tmp/removed" bash "$repo/mi" deploy pi; then exit 1; fi

# An unsuccessful download must not execute a partial script.
for mode in download-failure installer-failure missing-binary; do
  export HOME="$tmp/$mode" MI_TEST_MODE="$mode"
  : > "$MI_TEST_LOG"
  if bash "$repo/mi" deploy codex; then
    printf 'FAIL: accepted %s\n' "$mode" >&2
    exit 1
  fi
  if [[ "$mode" == download-failure ]]; then
    grep -qx download "$MI_TEST_LOG"
    [[ "$(wc -l < "$MI_TEST_LOG")" == 1 ]]
    [[ ! -e "$HOME/.local/bin/codex" ]]
  else
    cmp "$MI_TEST_LOG" "$tmp/expected"
  fi
  [[ ! -e "$HOME/.codex/hooks.json" ]]
done

# Existing CLI on PATH must be kept, without installing a duplicate.
export HOME="$tmp/existing" MI_TEST_MODE=success
cp "$tmp/fresh/.local/bin/codex" "$tmp/bin/codex"
: > "$MI_TEST_LOG"
bash "$repo/mi" deploy codex
[[ ! -s "$MI_TEST_LOG" && ! -e "$HOME/.local/bin/codex" ]]
[[ -f "$HOME/.codex/hooks.json" ]]

echo 'Codex container deployment regression tests passed.'
