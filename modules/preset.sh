#!/usr/bin/env bash
# Preset definitions are data, never sourced as shell code.
mi_validate_preset() {
  case "$2" in
    default|potato) [[ -d "$1/profiles/$2" ]] && return 0 ;;
  esac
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
