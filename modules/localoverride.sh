#!/usr/bin/env bash
set -e
repo="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
source "$repo/modules/preset.sh"
distro="$1"
shift
if [[ "${1:-}" != init ]]; then
  printf 'Usage: mi localoverride init [--preset NAME]\n' >&2
  exit 1
fi
shift
if [[ $# -eq 2 && "$1" == --preset ]]; then
  preset="$2"
elif [[ $# -eq 0 ]]; then
  preset="${MI_PRESET:-}"
  if [[ -z "$preset" && -f "$HOME/.config/mi/preset" ]]; then
    preset="$(cat "$HOME/.config/mi/preset")"
    mi_validate_preset "$repo" "$preset" || exit 1
  fi
  preset="${preset:-default}"
else
  printf 'Usage: mi localoverride init [--preset NAME]\n' >&2
  exit 1
fi
mi_validate_preset "$repo" "$preset" || exit 1
case "$distro" in
  *void*) manifests=(void.packages) ;;
  *arch*) manifests=(arch.packages) ;;
  *macos*) manifests=(macos.packages) ;;
  *debian*|*ubuntu*) manifests=(debian-apt.packages debian.packages) ;;
  *) printf 'Unsupported distribution: %s\n' "$distro" >&2; exit 1 ;;
esac
dir="$HOME/.config/mi/overrides"
# Validate all manifests before creating files.
for manifest in "${manifests[@]}"; do
  mi_load_package_list "$repo/profiles/$preset/$manifest" entries || exit 1
done
mkdir -p -- "$dir"
for manifest in "${manifests[@]}"; do
  dest="$dir/$manifest"
  if [[ -e "$dest" || -L "$dest" ]]; then
    printf 'Skipped existing: %s\n' "$dest"
    continue
  fi
  mi_load_package_list "$repo/profiles/$preset/$manifest" entries || exit 1
  # noclobber protects against a file appearing after the existence check.
  (
    set -o noclobber
    {
      printf '# Mi local package overrides (%s; preset: %s)\n' "$manifest" "$preset"
      printf '# Add packages with +name; exclude with -name. Exclusions win.\n'
      printf '# All lines below are comments; no overrides are active initially.\n'
      printf '# +example-package\n\n'
      printf '# Uncomment an exclusion below to omit a preset package.\n'
      printf '#-%s\n' "${entries[@]}"
    } > "$dest"
  ) || exit 1
  printf 'Created: %s\n' "$dest"
done
