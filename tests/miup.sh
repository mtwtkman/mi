#!/usr/bin/env bash
set -euo pipefail
repo="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf -- "$tmp"' EXIT

export HOME="$tmp/home"
mkdir -p "$HOME"
export GIT_CONFIG_NOSYSTEM=1 GIT_AUTHOR_NAME=Tester GIT_AUTHOR_EMAIL=test@example.invalid
export GIT_COMMITTER_NAME=Tester GIT_COMMITTER_EMAIL=test@example.invalid
unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE
remote="$tmp/remote.git"
source="$tmp/upstream"
export MI_HOME="$tmp/local checkout"

git init --quiet --bare --initial-branch=main "$remote"
git clone --quiet "$remote" "$source"
printf 'initial\n' > "$source/file"
git -C "$source" add file
git -C "$source" commit --quiet -m initial
git -C "$source" push --quiet origin main
git clone --quiet "$remote" "$MI_HOME"

local_git() { git -C "$MI_HOME" "$@"; }
head() { local_git rev-parse HEAD; }
update() { bash "$repo/packages/myscript/this/miup" <<< "$1"; }
expect_fail() {
  if update y > "$tmp/output" 2>&1; then
    printf 'FAIL: unsafe update accepted (%s)\n' "$1" >&2
    cat "$tmp/output" >&2
    exit 1
  fi
  [[ "$(head)" == "$2" ]]
}
advance() {
  printf '%s\n' "$1" >> "$source/file"
  git -C "$source" commit --quiet -am "$1"
  git -C "$source" push --quiet origin main
}

initial=$(head)
update y
[[ "$(head)" == "$initial" ]]

advance next
target=$(git -C "$source" rev-parse HEAD)
update n
[[ "$(head)" == "$initial" ]]
bash "$repo/packages/myscript/this/miup" < /dev/null
[[ "$(head)" == "$initial" ]]

local_git switch --quiet -c topic
expect_fail 'topic branch' "$initial"
[[ "$(local_git symbolic-ref --short HEAD)" == topic ]]
local_git switch --quiet main
local_git switch --quiet --detach "$initial"
expect_fail 'detached HEAD' "$initial"
local_git switch --quiet main

printf 'dirty\n' >> "$MI_HOME/file"
expect_fail 'unstaged change' "$initial"
grep -qx dirty "$MI_HOME/file"
local_git add file
expect_fail 'staged change' "$initial"
local_git diff --cached --quiet && exit 1
local_git restore --staged --worktree file
printf 'untracked\n' > "$MI_HOME/untracked"
expect_fail 'untracked file' "$initial"
grep -qx untracked "$MI_HOME/untracked"
rm "$MI_HOME/untracked"

# Change HEAD while confirmation is pending; the preview must not be applied.
mkfifo "$tmp/answer"
exec 3<> "$tmp/answer"
bash "$repo/packages/myscript/this/miup" <&3 > "$tmp/pending" 2>&1 &
pid=$!
# The diff is displayed before reading from stdin; wait for it without a race.
for ((i=0; i<100; i++)); do
  if grep -q '^diff --git ' "$tmp/pending"; then break; fi
  sleep 0.05
done
if ! grep -q '^diff --git ' "$tmp/pending"; then
  kill "$pid" 2>/dev/null || true
  wait "$pid" || true
  exit 1
fi
local_git switch --quiet -c pending-topic
printf 'y\n' >&3
if wait "$pid"; then exit 1; fi
exec 3>&-
[[ "$(head)" == "$initial" && "$(local_git symbolic-ref --short HEAD)" == pending-topic ]]
local_git switch --quiet main

# A previously fetched target must not be used after a failed fetch.
mv "$remote" "$tmp/unavailable"
expect_fail 'fetch failure with stale tracking ref' "$initial"
mv "$tmp/unavailable" "$remote"

update y
[[ "$(head)" == "$target" ]]
cmp "$MI_HOME/file" "$source/file"

# Equal trees can still be different commits; never use diff emptiness as a gate.
git -C "$source" commit --quiet --allow-empty -m upstream-empty
git -C "$source" push --quiet origin main
update y
[[ "$(head)" == "$(git -C "$source" rev-parse HEAD)" ]]

# A clean checkout with unpublished commits is not safe to reset.
local_git commit --quiet --allow-empty -m local-only
ahead=$(head)
expect_fail 'local ahead (same tree)' "$ahead"
advance divergent
expect_fail 'divergent main' "$ahead"
[[ "$(local_git log -1 --format=%s)" == local-only ]]

# Recreate a clean test checkout to exercise ignored-file protection.
export MI_HOME="$tmp/ignored checkout"
git clone --quiet "$remote" "$MI_HOME"
ignored_head=$(head)
printf 'private\n' > "$MI_HOME/private"
printf 'private\n' >> "$MI_HOME/.git/info/exclude"
printf 'upstream\n' > "$source/private"
git -C "$source" add private
git -C "$source" commit --quiet -m tracked-private
git -C "$source" push --quiet origin main
expect_fail 'ignored file collision' "$ignored_head"
grep -qx private "$MI_HOME/private"

echo 'miup regression tests passed.'
