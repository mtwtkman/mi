#!/bin/bash
here="$(readlink -f $(dirname ${BASH_SOURCE[0]}))"

mi_install_packages() {
  local -a install_packages=()
  mi_load_package_list "$here/../profiles/${MI_PRESET:-default}/macos.packages" install_packages || return 1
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
