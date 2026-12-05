#!/usr/bin/env bash
set -euo pipefail
repo="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf -- "$tmp"' EXIT
export HOME="$tmp/home"
unset MI_PROFILE MI_PACKAGES MI_PRESET MI_DEPLOY_MODE
mkdir -p "$HOME/.config/mi/overrides"
source "$repo/modules/preset.sh"
manifest="$repo/profiles/potato/arch.packages"
printf '%s\n' '+river' '+bash' '-foot' '+foot' > "$HOME/.config/mi/overrides/arch.packages"
mi_load_install_list "$manifest" selected
[[ " ${selected[*]} " == *" river "* ]]
[[ " ${selected[*]} " != *" foot "* ]]
[[ " ${selected[*]} " != *" bash bash "* ]]
MI_PROFILE=container mi_load_install_list "$manifest" selected
[[ " ${selected[*]} " == *" foot "* ]]
printf '%s\n' '+--bad' > "$HOME/.config/mi/overrides/arch.packages"
if mi_load_install_list "$manifest" selected; then exit 1; fi
sed 's/^/-/' "$manifest" > "$HOME/.config/mi/overrides/arch.packages"
mi_load_install_list "$manifest" selected
[[ ${#selected[@]} -eq 0 ]]
# Use a miniature checkout to exercise the actual deployment code safely.
fixture="$tmp/repo"
mkdir -p "$fixture/modules" "$fixture/packages/example/this" "$fixture/profiles/potato/overrides/example/this"
cp "$repo"/modules/{deploy,message,make_link,make_copy,backup_existing}.sh "$fixture/modules/"
printf 'printf "%%s\\n" "$HOME/example"\n' > "$fixture/packages/example/location"
printf 'base\n' > "$fixture/packages/example/this/config"
printf 'override\n' > "$fixture/profiles/potato/overrides/example/this/config"
MI_PRESET=potato bash "$fixture/modules/deploy.sh" example
[[ -L "$HOME/example" && "$(cat "$HOME/example/config")" == override ]]
MI_PRESET=default bash "$fixture/modules/deploy.sh" example
[[ "$(cat "$HOME/example/config")" == base ]]
MI_PRESET=potato MI_PROFILE=container MI_DEPLOY_MODE=copy bash "$fixture/modules/deploy.sh" example
[[ ! -L "$HOME/example" && "$(cat "$HOME/example/config")" == base ]]
echo 'Override regression tests passed.'
