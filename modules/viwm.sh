#!/bin/bash
mi_viwm_enabled() {
  [[ "$(uname -s)" == Linux && "$(uname -m)" == x86_64 && "${MI_PROFILE:-host}" == host ]] || return 1
  local -a packages=()
  local package
  mi_select_packages "$here/.." profile || return 1
  for package in "${packages[@]}"; do
    [[ "$package" == viwm ]] && return 0
  done
  return 1
}

mi_viwm_install() (
  set -e
  local dest="$HOME/.local/bin/viwm" tmp metadata digest url
  mkdir -p -- "$(dirname -- "$dest")"
  tmp=$(mktemp -d "$(dirname -- "$dest")/.viwm.XXXXXXXX")
  trap 'rm -rf -- "$tmp"' EXIT
  metadata=$(curl -fsSL https://api.github.com/repos/mtwtkman/viwm/releases/latest)
  # jaq is included in the Linux manifests.
  url=$(printf '%s' "$metadata" | jaq -er '.assets[] | select(.name == "viwm-x86_64-linux-glibc") | .browser_download_url')
  digest=$(printf '%s' "$metadata" | jaq -er '.assets[] | select(.name == "viwm-x86_64-linux-glibc") | .digest')
  [[ "$url" == https://github.com/mtwtkman/viwm/releases/download/*/viwm-x86_64-linux-glibc ]]
  [[ "$digest" =~ ^sha256:[a-f0-9]{64}$ ]]
  if [[ -x "$dest" ]] && printf '%s  %s\n' "${digest#sha256:}" "$dest" | sha256sum -c --status; then
    return 0
  fi
  curl -fsSL "$url" -o "$tmp/viwm"
  printf '%s  %s\n' "${digest#sha256:}" "$tmp/viwm" | sha256sum -c -
  chmod 755 "$tmp/viwm"
  "$tmp/viwm" --version
  mv -fT -- "$tmp/viwm" "$dest"
)
