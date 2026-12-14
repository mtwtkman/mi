#!/usr/bin/env bash
set -euo pipefail
repo="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf -- "$tmp"' EXIT
script="$repo/packages/myscript/this/box-mireplace"
export LOG="$tmp/log"
export PATH="$tmp:$PATH"
cat > "$tmp/box-midep" <<'MOCK'
#!/usr/bin/env bash
echo "deploy $*" >> "$LOG"
exit "${DEP_STATUS:-0}"
MOCK
cat > "$tmp/box-misweep" <<'MOCK'
#!/usr/bin/env bash
echo "sweep $*" >> "$LOG"
exit "${SWEEP_STATUS:-0}"
MOCK
chmod +x "$tmp/box-midep" "$tmp/box-misweep"
"$script" neovim,git
printf 'deploy neovim,git\nsweep -f neovim,git\n' > "$tmp/expected"
diff -u "$tmp/expected" "$LOG"
: > "$LOG"
if DEP_STATUS=7 "$script" git; then exit 1; else [[ $? -eq 7 ]]; fi
[[ "$(cat "$LOG")" == 'deploy git' ]]
: > "$LOG"
if SWEEP_STATUS=8 "$script" git; then exit 1; else [[ $? -eq 8 ]]; fi
: > "$LOG"
if "$script" all; then exit 1; fi
[[ ! -s "$LOG" ]]
echo 'Mi box-mireplace regression tests passed.'
