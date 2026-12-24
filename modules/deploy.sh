#!/bin/bash
set -e
here="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
source "${here}/message.sh"

target=${1:?Package name required}
cd -- "${here}/../packages/${target}"
dest="$(bash ./location)"
# A preset may replace the payload, but never the destination script.
# Keep normal link/copy semantics and avoid writing through repository links.
payload="$PWD"
layout="$PWD"
if [[ "${MI_PROFILE:-host}" != container && -z "${MI_PACKAGES:-}" ]]; then
  candidate="$here/../profiles/${MI_PRESET:-default}/overrides/$target"
  if [[ -d "$candidate" ]]; then
    payload="$(cd -- "$candidate" && pwd)"
    if [[ -d files && ! -d "$payload/files" || -d this && ! -d "$payload/this" ]]; then
      printf 'Override payload type mismatch: %s\n' "$candidate" >&2
      exit 1
    fi
  fi
fi
cd -- "$payload"
[ -n "$dest" ] || { printf 'Empty destination for %s\n' "$target" >&2; exit 1; }

create_link()
{
  if [ "${MI_DEPLOY_MODE:-link}" = copy ]; then
    bash "${here}/make_copy.sh" "$1" "$2"
  else
    bash "${here}/make_link.sh" "$1" "$2"
  fi
  green "Deployed ${MI_DEPLOY_MODE:-link} of $1 to $2"
}

if [ -f "$layout/recursive-files" ] && [ -d files ]; then
  while IFS= read -r -d '' f; do
    relative="${f#./files/}"
    # Pi keybindings are a default, not a replacement for a local override.
    if [[ "$target" == pi && "$relative" == keybindings.json &&
          ( -e "$dest/$relative" || -L "$dest/$relative" ) ]]; then
      continue
    fi
    create_link "$payload/files/$relative" "$dest/$relative"
  done < <(find ./files -type f -print0)
elif [ -d "files" ]; then
  mkdir -p -- "$dest"
  while IFS= read -r -d '' f; do
    src="$(cd -- "$(dirname -- "$f")" && pwd)/$(basename -- "$f")"
    create_link "$src" "$dest/$(basename -- "$src")"
  done < <(find ./files -maxdepth 1 -mindepth 1 -print0)
elif [[ "$target" == codex && -d this ]]; then
  # Codex owns its home directory; deploy only managed files.
  while IFS= read -r -d '' f; do
    relative="${f#./this/}"
    create_link "$payload/this/$relative" "$dest/$relative"
  done < <(find ./this -type f -print0)
elif [ -d "this" ]; then
  create_link "$(pwd)/this" "$dest"
else
  red "Cannot find config files."
  exit 1
fi
