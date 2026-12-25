#!/usr/bin/env bash
# Shared package selection for deploy and sweep.
# Caller sets repo and receives the selected packages in the 'packages' array.
mi_select_packages() {
  local repo="${1:?Repository root required}"
  local selection="${2:-profile}"
  local package_dir package
  shift
  if (( $# > 0 )); then shift; fi
  packages=()
  if (( $# > 0 )); then
    packages=("$@")
  elif [[ -n "${MI_PACKAGES:-}" ]]; then
    read -r -a packages <<< "${MI_PACKAGES}"
  elif [[ "$selection" != all ]]; then
    source "$repo/modules/preset.sh"
    local preset="${MI_PRESET:-default}"
    if [[ "${MI_PROFILE:-host}" == container && -z "${MI_PRESET:-}" ]]; then preset=boxkit-container; fi
    mi_validate_preset "$repo" "$preset" || return 1
    if [[ "$(cat "$repo/profiles/$preset/deploy.packages")" == "*" ]]; then
      for package_dir in "$repo"/packages/*; do
        [[ -d "$package_dir" ]] && packages+=("${package_dir##*/}")
      done
    else
      mi_load_package_list "$repo/profiles/$preset/deploy.packages" packages || return 1
    fi
  else
    for package_dir in "$repo"/packages/*; do
      [[ -d "$package_dir" ]] && packages+=("${package_dir##*/}")
    done
  fi
  if [[ "$selection" != all && "$(uname -s)" == Darwin ]]; then
    local -a linux_filtered=()
    for package in "${packages[@]}"; do
      [[ "$package" == viwm ]] || linux_filtered+=("$package")
    done
    packages=("${linux_filtered[@]}")
  fi
  for package in "${packages[@]}"; do
    if [[ ! "$package" =~ ^[a-zA-Z0-9_-]+$ || ! -d "$repo/packages/$package" ]]; then
      printf 'Invalid or unknown package: %s\n' "$package" >&2
      return 1
    fi
  done
}
