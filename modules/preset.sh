#!/usr/bin/env bash
# Preset definitions are data, never sourced as shell code.
mi_validate_preset() {
  if [[ "$2" =~ ^[a-zA-Z0-9][a-zA-Z0-9_-]*$ && -d "$1/profiles/$2" && -r "$1/profiles/$2/deploy.packages" ]]; then
    return 0
  fi
  printf 'Unknown preset: %s\n' "$2" >&2
  return 1
}

# Assign a validated whitespace-free package list to a caller-local array.
mi_load_package_list() {
  local file="$1" output="$2" entry
  local -a values=()
  [[ -r "$file" ]] || { printf 'Missing package list: %s\n' "$file" >&2; return 1; }
  while IFS= read -r entry || [[ -n "$entry" ]]; do
    [[ -z "$entry" || "$entry" == \#* ]] && continue
    [[ "$entry" =~ ^[a-zA-Z0-9][a-zA-Z0-9_.+-]*$ ]] || {
      printf 'Invalid package in %s: %s\n' "$file" "$entry" >&2
      return 1
    }
    values+=("$entry")
  done < "$file"
  (( ${#values[@]} > 0 )) || return 1
  # The output name is supplied only by internal callers.
  eval "$output=(\"\${values[@]}\")"
}

mi_boxkit_enabled() {
  [[ "$(cat "$1/profiles/${MI_PRESET:-default}/boxkit")" == yes ]]
}

# Local additions are applied first, exclusions always win. No shell evaluation
# of file contents; the array name is internal and names are validated.
mi_load_install_list() {
  local manifest="$1" output="$2" entry name item seen
  local override="$HOME/.config/mi/overrides/${manifest##*/}"
  local -a base_list=() additions=() exclusions=() result_list=()
  mi_load_package_list "$manifest" base_list || return 1
  if [[ "${MI_PROFILE:-host}" != container && -e "$override" ]]; then
    [[ -f "$override" && -r "$override" ]] || return 1
    while IFS= read -r entry || [[ -n "$entry" ]]; do
      [[ -z "$entry" || "$entry" == \#* ]] && continue
      name="${entry:1}"
      if [[ ! "$name" =~ ^[a-zA-Z0-9][a-zA-Z0-9_.+-]*$ ]]; then
        printf 'Invalid override in %s: %s\n' "$override" "$entry" >&2
        return 1
      fi
      case "$entry" in
        +*) additions+=("$name") ;;
        -*) exclusions+=("$name") ;;
        *) printf 'Expected + or - in %s: %s\n' "$override" "$entry" >&2; return 1 ;;
      esac
    done < "$override"
  fi
  for name in "${base_list[@]}" "${additions[@]}"; do
    seen=0
    for item in "${exclusions[@]}" "${result_list[@]}"; do
      if [[ "$item" == "$name" ]]; then seen=1; break; fi
    done
    (( seen == 0 )) && result_list+=("$name")
  done
  eval "$output=(\"\${result_list[@]}\")"
}
