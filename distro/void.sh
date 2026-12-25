#!/bin/bash
here="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

mi_install_packages() {
  local -a install_packages=()
  mi_load_install_list "$here/../profiles/${MI_PRESET:-default}/void.packages" install_packages || return 1
  if [[ "${1:-}" == --dry-run ]]; then
    mi_print_install_list "XBPS packages" "${install_packages[@]}"
    return 0
  fi
  (( ${#install_packages[@]} > 0 )) || return 0
  sudo xbps-install -Sy "${install_packages[@]}"
}

mi_update_packages() {
  sudo xbps-install -Suy
}

mi_purge_packages() {
  sudo xbps-remove -oy
}

source "${here}/_common.sh"
perform "$@"
