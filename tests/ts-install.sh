#!/bin/bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
tool="$root/packages/myscript/this/ts-install"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export HOME="$tmp/home" XDG_STATE_HOME="$tmp/state" XDG_DATA_HOME="$tmp/data"
unset TS_INSTALL_DB_FILE TS_INSTALL_PARSER_DIR TS_INSTALL_QUERY_DIR
db="$XDG_STATE_HOME/treesitter-installed.txt"
parsers="$XDG_DATA_HOME/nvim/site/parser"
queries="$XDG_DATA_HOME/nvim/site/queries"
mkdir -p "$HOME" "$tmp/bin"
# Fake only the optional Neovim check, to deterministically test both outcomes
# while compiling real native libraries and cloning local Git repositories.
cat > "$tmp/bin/nvim" <<'EOF'
#!/bin/bash
[[ -f "$TS_INSTALL_CHECK_PATH" && -n "$TS_INSTALL_CHECK_LANG" ]] || exit 2
[[ "${FAIL_ABI:-0}" != 1 ]]
EOF
chmod +x "$tmp/bin/nvim"
export PATH="$tmp/bin:$PATH"
run() { bash "$tool" "$@"; }
fail() { if run "$@"; then echo "Expected failure: $*" >&2; exit 1; fi; }
commit() { git -C "$1" add -A; git -C "$1" -c user.name=test -c user.email=test@example.invalid commit -qm test; }

run --help
run ls
[[ ! -e "$XDG_STATE_HOME" && ! -e "$XDG_DATA_HOME" ]]
fail rm ../unsafe
fail '../unsafe' ignored
[[ ! -e "$XDG_STATE_HOME" ]]

repo="$tmp/grammar repo"
git init -q "$repo"
mkdir -p "$repo/first/src" "$repo/second/src" "$repo/second/queries" "$repo/queries"
printf 'void *tree_sitter_other(void) { return 0; }\n' > "$repo/first/src/parser.c"
printf 'void *tree_sitter_test_lang(void) { return 0; }\n' > "$repo/second/src/parser.c"
printf 'void scanner(void) {}\n' > "$repo/second/src/scanner.c"
printf 'selected query\n' > "$repo/second/queries/highlights.scm"
printf 'wrong query\n' > "$repo/queries/highlights.scm"
commit "$repo"
run test-lang "$repo"
[[ -s "$parsers/test_lang.so" && -f "$queries/test_lang/highlights.scm" ]]
grep -qx 'selected query' "$queries/test_lang/highlights.scm"
grep -Fx "test_lang,$repo,y" "$db"
cp "$parsers/test_lang.so" "$tmp/parser.old"
cp "$db" "$tmp/db.old"
printf 'new query\n' > "$repo/second/queries/highlights.scm"
commit "$repo"
FAIL_ABI=1 fail test-lang
cmp "$tmp/parser.old" "$parsers/test_lang.so"
cmp "$tmp/db.old" "$db"
grep -qx 'selected query' "$queries/test_lang/highlights.scm"
printf 'broken C\n' > "$repo/second/src/parser.c"
commit "$repo"
fail test-lang
cmp "$tmp/parser.old" "$parsers/test_lang.so"
grep -qx 'selected query' "$queries/test_lang/highlights.scm"
printf 'void *tree_sitter_test_lang(void) { return 0; }\n' > "$repo/second/src/parser.c"
rm "$repo/second/queries/highlights.scm"
commit "$repo"
run test-lang
[[ ! -e "$queries/test_lang/highlights.scm" ]]
# Explicit URL overrides the saved one, but only on successful install.
fail test-lang "$tmp/does-not-exist"
grep -Fx "test_lang,$repo,y" "$db"
# Force a parser installation rename failure after query replacement.
printf 'restored query\n' > "$repo/second/queries/highlights.scm"
commit "$repo"
run test-lang
real_mv=$(command -v mv)
export REAL_MV="$real_mv"
cat > "$tmp/bin/mv" <<'EOF'
#!/bin/bash
if [[ "${FAIL_RENAME:-0}" == 1 && "${*: -1}" == */test_lang.so && "${@: -2:1}" == */new ]]; then
  exit 1
fi
exec "$REAL_MV" "$@"
EOF
chmod +x "$tmp/bin/mv"
cp "$parsers/test_lang.so" "$tmp/parser.old"
cp "$db" "$tmp/db.old"
printf 'changed query\n' > "$repo/second/queries/highlights.scm"
commit "$repo"
FAIL_RENAME=1 fail test-lang
cmp "$tmp/parser.old" "$parsers/test_lang.so"
cmp "$tmp/db.old" "$db"
grep -qx 'restored query' "$queries/test_lang/highlights.scm"
# Bulk update continues to other languages, but reports any failure.
printf 'missing,%s,y\n' "$tmp/does-not-exist" >> "$db"
fail
grep -qx 'changed query' "$queries/test_lang/highlights.scm"
run rm test-lang
[[ ! -e "$parsers/test_lang.so" && ! -e "$queries/test_lang" ]]
grep -Fx "test_lang,$repo,n" "$db"
# Old hyphenated DB entries are canonicalized when removed.
printf 'legacy-name,%s,y\n' "$repo" >> "$db"
run rm legacy-name
grep -Fx "legacy_name,$repo,n" "$db"
! grep -q '^legacy-name,' "$db"
echo "ts-install regression tests passed"
