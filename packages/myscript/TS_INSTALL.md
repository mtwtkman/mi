# ts-install

Manage native Tree-sitter parsers without installing a Neovim plugin or changing editor configuration.

- `ts-install LANG URL` installs or updates from the specified Git repository; omitting URL reuses the recorded source.
- `ts-install` updates all enabled records and exits nonzero if any fail.
- `ts-install rm LANG` removes the managed parser and queries.
- `ts-install ls` lists recorded sources.

The existing CSV database and environment overrides are retained. Defaults follow XDG_STATE_HOME and XDG_DATA_HOME (or the original locations under HOME). Hyphenated language names are normalized to underscores. Requires Bash, Git, a C compiler, GNU coreutils, flock (util-linux), and C++ for C++ scanners.

If nvim is available, the built library is loaded in a clean headless instance before installation. This checks load/ABI compatibility, not query compatibility. Only install trusted sources: parsers and external scanners are native code. The tool clones the latest default branch as before; revision pinning is not implemented.

Parser/query/database changes are staged and rolled back on ordinary installation failures. Writers sharing the same DB are serialized. The managed language query directory is replaced on update (including removal of stale queries if the grammar no longer supplies them); keep hand-written queries separately in the editor configuration. Only the selected grammar's own queries are installed. Filesystem crashes or SIGKILL cannot be made atomic across multiple directories.
