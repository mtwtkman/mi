#!/bin/bash
here="$(readlink -f $(dirname ${BASH_SOURCE[0]}))"

mi_install_packages() {
  local -a install_packages=()
  mi_load_install_list "$here/../profiles/${MI_PRESET:-default}/macos.packages" install_packages || return 1
  if [[ "${1:-}" == --dry-run ]]; then
    mi_print_install_list "Homebrew packages" "${install_packages[@]}"
    return 0
  fi
  (( ${#install_packages[@]} > 0 )) || return 0
  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)" || return 1
  /opt/homebrew/bin/brew install "${install_packages[@]}"
}

mi_update_packages() {
  brew update
}

mi_purge_packages() {
  brew autoremove
}

source "${here}/_common.sh"
perform "$@"
