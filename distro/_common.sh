#!/bin/bash
here="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
source "${here}/../modules/message.sh"
source "${here}/../modules/select_packages.sh"
source "${here}/../modules/boxkit.sh"
source "${here}/../modules/viwm.sh"
source "${here}/../modules/codex.sh"
source "${here}/../modules/preset.sh"

# Print a manifest-derived list without invoking any package manager.
mi_print_install_list() {
  local label="$1"
  shift
  printf '%s (%s):\n' "$label" "$#"
  if (( $# > 0 )); then printf '  %s\n' "$@"; else printf '  (none)\n'; fi
}

mi_install_plan() {
  local -a packages=()
  local target
  mi_select_packages "$here/.." profile || return 1
  printf 'Dry run: no changes will be made.\nPreset: %s\n' "${MI_PRESET:-default}"
  mi_install_packages --dry-run || return 1
  if mi_viwm_enabled; then printf 'viwm: install latest GitHub release\n'; fi
  if [[ "${MI_PROFILE:-host}" != container ]] && mi_boxkit_enabled "$here/.."; then
    printf 'Boxkit: install/update checkout as needed\n'
  else
    printf 'Boxkit: skipped\n'
  fi
  printf 'Configuration deployment (%s):\n' "${MI_DEPLOY_MODE:-link}"
  for target in "${packages[@]}"; do
    if [[ "${MI_PROFILE:-host}" != container && -z "${MI_PACKAGES:-}" && -d "$here/../profiles/${MI_PRESET:-default}/overrides/$target" ]]; then
      printf '  %s (preset override)\n' "$target"
    else
      printf '  %s\n' "$target"
    fi
  done
  if [[ "$(uname -s)" == Linux && "${MI_PROFILE:-host}" != container && -z "${MI_PACKAGES:-}" ]]; then
    printf 'SSH agent: configure user service; activate if available\n'
  fi
  printf 'Package-manager dependencies and installed versions are not resolved by this preview.\n'
}

install_basic_packages()
{
  blue "Install basic packages."
  mi_install_packages
}

deploy_settings()
{
  blue "Deploy configs."
  local target
  local -a packages=()
  mi_select_packages "$here/.." profile "$@" || return 1
  for target in "${packages[@]}"
  do
    if [[ "${MI_PROFILE:-host}" == container && "$target" == codex ]]; then
      blue "Ensure Codex CLI is installed."
      mi_codex_install || { red "Failed to install Codex CLI."; return 1; }
    fi
    blue "Deploy ${target} configs."
    if bash "${here}/../modules/deploy.sh" "${target}"; then
      green "Done."
    else
      red "Failed to deploy ${target}."
      return 1
    fi
  done
  if [ "$(uname -s)" = Linux ] && [ "${MI_PROFILE:-host}" != container ] && [[ -z "${MI_PACKAGES:-}" ]] && (( $# == 0 )); then
    bash "${here}/../modules/linux_user.sh" || return 1
  fi
  green "Done."
}

perform()
{
  local target_command="${1}"
  case "${target_command}" in
    install)
      if [[ "${2:-}" == --dry-run ]]; then mi_install_plan; return $?; fi
      install_basic_packages || return 1
      if mi_viwm_enabled; then mi_viwm_install || return 1; fi
      if [[ "${MI_PROFILE:-host}" != container ]] && mi_boxkit_enabled "$here/.."; then
        mi_boxkit_install || return 1
      fi
      deploy_settings
      ;;
    deploy) shift; deploy_settings "$@";;
    update)
      local failed=0
      blue "Updating system packages."
      if ! mi_update_packages; then
        red "Package update failed."
        failed=1
      fi
      if [[ "${MI_PROFILE:-host}" != container ]] && mi_boxkit_enabled "$here/.."; then
        blue "Updating Boxkit (Git checkout)."
        if ! mi_boxkit_update; then
          red "Boxkit update failed."
          failed=1
        fi
      fi
      if mi_viwm_enabled && ! mi_viwm_install; then
        red "viwm update failed."
        failed=1
      fi
      return "$failed"
      ;;
    purge)
      mi_purge_packages
      ;;
    *)
      red "Available commands are: install,deploy,update,purge"
      exit 1
      ;;
  esac
}
