#!/bin/bash
set -euo pipefail
here="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
source "$here/message.sh"

src=${1:?Source path required}
dest=${2:?Destination path required}

[ -e "$src" ] || { printf 'Source does not exist: %s\n' "$src" >&2; exit 1; }
mkdir -p -- "$(dirname -- "$dest")"

# Do not rewrite an identical copy on repeated deploys.
if [ ! -L "$dest" ] && [ -e "$dest" ]; then
  if diff -qr -- "$src" "$dest" >/dev/null; then
    exit 0
  else
    # Only status 1 means different. Never move files on comparison errors.
    status=$?
    if (( status != 1 )); then
      printf 'Cannot compare %s with %s (check diffutils)\n' "$src" "$dest" >&2
      exit "$status"
    fi
  fi
fi

bash "$here/backup_existing.sh" "$dest"

cp -a -- "$src" "$dest"
