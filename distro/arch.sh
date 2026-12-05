#!/bin/bash
here="$(readlink -m $(dirname ${BASH_SOURCE[0]}))"

install_paru()
{
  currentdir=$(pwd)
  sudo pacman -S --noconfirm --needed base-devel
  workdir="/tmp/paru_build"
  mkdir $workdir
  cd $workdir
  git clone https://aur.archlinux.org/paru.git
  cd paru
  makepkg -si
  cd $currentdir
  /bin/rm -rf $workdir
}

mi_install_packages() {
  local -a install_packages=()
  mi_load_install_list "$here/../profiles/${MI_PRESET:-default}/arch.packages" install_packages || return 1
  if [[ "${1:-}" == --dry-run ]]; then
    mi_print_install_list "paru packages" "${install_packages[@]}"
    return 0
  fi
  (( ${#install_packages[@]} > 0 )) || return 0
  command -v paru >/dev/null || install_paru || return 1
  paru -S --needed --noconfirm "${install_packages[@]}"
}

mi_update_packages() {
  paru -Syu --noconfirm && checkrebuild
}

mi_purge_packages() {
  paru -c --noconfirm
}

source "${here}/_common.sh"
perform "$@"
