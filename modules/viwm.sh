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
  local parser=jaq
  command -v jaq >/dev/null || parser=jq
  command -v "$parser" >/dev/null || { printf "viwm requires jaq or jq\n" >&2; return 1; }
  local dest="$HOME/.local/bin/viwm" tmp metadata digest url
  mkdir -p -- "$(dirname -- "$dest")" || return 1
  tmp=$(mktemp -d "$(dirname -- "$dest")/.viwm.XXXXXXXX") || return 1
  trap 'rm -rf -- "$tmp"' EXIT
  metadata=$(curl -fsSL https://api.github.com/repos/mtwtkman/viwm/releases/latest) || return 1
  # jaq is included in the Linux manifests.
  url=$(printf '%s' "$metadata" | "$parser" -er '.assets[] | select(.name == "viwm-x86_64-linux-glibc") | .browser_download_url') || return 1
  digest=$(printf '%s' "$metadata" | "$parser" -er '.assets[] | select(.name == "viwm-x86_64-linux-glibc") | .digest') || return 1
  [[ "$url" == https://github.com/mtwtkman/viwm/releases/download/*/viwm-x86_64-linux-glibc ]] || return 1
  [[ "$digest" =~ ^sha256:[a-f0-9]{64}$ ]] || return 1
  if [[ -x "$dest" ]] && printf '%s  %s\n' "${digest#sha256:}" "$dest" | sha256sum -c --status; then
    "$dest" --version || return 1
    return 0
  fi
  curl -fsSL "$url" -o "$tmp/viwm" || return 1
  printf '%s  %s\n' "${digest#sha256:}" "$tmp/viwm" | sha256sum -c - || return 1
  chmod 755 "$tmp/viwm" || return 1
  "$tmp/viwm" --version || return 1
  mv -fT -- "$tmp/viwm" "$dest"
)
