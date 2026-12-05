#!/bin/bash
here="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

mi_install_packages() {
  local -a install_packages=()
  mi_load_install_list "$here/../profiles/${MI_PRESET:-default}/debian.packages" install_packages || return 1
  local -a apt_packages=()
  mi_load_install_list "$here/../profiles/${MI_PRESET:-default}/debian-apt.packages" apt_packages || return 1
  if [[ "${1:-}" == --dry-run ]]; then
    printf 'apt: update and system-wide upgrade\n'
    mi_print_install_list "apt packages" "${apt_packages[@]}"
    mi_print_install_list "Homebrew packages" "${install_packages[@]}"
    return 0
  fi
  sudo apt update || return
  sudo apt upgrade -y || return
  if (( ${#apt_packages[@]} > 0 )); then
    sudo apt install -y "${apt_packages[@]}" || return
  fi
  (( ${#install_packages[@]} > 0 )) || return 0

  local brew_bin
  if command -v brew >/dev/null 2>&1; then
    brew_bin="$(command -v brew)"
  else
    brew_bin="/home/linuxbrew/.linuxbrew/bin/brew"
    if [[ ! -x "$brew_bin" ]]; then
      # Preserve failures from either the download or the installer.
      (set -o pipefail; curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh | NONINTERACTIVE=1 /bin/bash) || return
    fi
    if [[ ! -x "$brew_bin" ]]; then
      printf 'Homebrew installation did not create %s\n' "$brew_bin" >&2
      return 1
    fi
  fi

  "$brew_bin" install "${install_packages[@]}"
}

mi_update_packages() {
  sudo apt update && sudo apt upgrade -y && brew update && brew upgrade
}

mi_purge_packages() {
  sudo apt autoclean && sudo apt autopurge && brew autoremove
}

source "${here}/_common.sh"
perform "$@"
