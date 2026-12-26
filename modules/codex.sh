#!/usr/bin/env bash
# Install via the official standalone installer, only when a container needs it.
mi_codex_install() (
  local bin_dir="$HOME/.local/bin" installer
  export PATH="$bin_dir:$PATH"

  # Preserve an existing CLI (including a package-manager installation).
  # Do not download or update it on repeated deployments.
  if command -v codex >/dev/null 2>&1; then
    codex --version
    exit
  fi
  if [[ -e "$bin_dir/codex" || -L "$bin_dir/codex" ]]; then
    printf 'Refusing to overwrite existing Codex path: %s\n' "$bin_dir/codex" >&2
    exit 1
  fi

  installer="$(mktemp)" || exit 1
  trap 'rm -f -- "$installer"' EXIT
  # Download first, so a failed or incomplete transfer cannot run as a script.
  if command -v curl >/dev/null 2>&1; then
    curl -fsSL https://chatgpt.com/codex/install.sh -o "$installer" || exit 1
  elif command -v wget >/dev/null 2>&1; then
    wget -q -O "$installer" https://chatgpt.com/codex/install.sh || exit 1
  else
    printf 'curl or wget is required to install Codex CLI.\n' >&2
    exit 1
  fi

  # The installer verifies the release archive and includes its companion
  # executables. Supplying PATH avoids modifying shell startup files.
  CODEX_NON_INTERACTIVE=1 CODEX_INSTALL_DIR="$bin_dir" \
    CODEX_HOME="$HOME/.codex" CODEX_INSTALL_DAEMON_ONLY=0 \
    CODEX_INSTALL_DEFER_SELECTION=0 sh "$installer" || exit 1
  "$bin_dir/codex" --version
)
