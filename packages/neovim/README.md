# External snippets

mi loads per-filetype JSON objects from `stdpath("data")/snippets/`
(usually `~/.local/share/nvim/snippets/`). Files are optional and are not
managed or overwritten by mi. Each object maps an alphanumeric/underscore
trigger to a native Neovim snippet body. Definitions are loaded on first
completion for that filetype, including caching missing files. Run
`:ReloadSnippets` after editing or adding files.

To preserve the former built-in snippets, run the following once (only for
files you want; do not overwrite existing custom definitions):

```sh
dir="${XDG_DATA_HOME:-$HOME/.local/share}/nvim/snippets"
mkdir -p "$dir"
(set -C; cat > "$dir/ruby.json" <<'JSON'
{
  "fsl": "# frozen_string_literal: true\n$0",
  "rubo": "# rubocop:disable $0",
  "dbg": "require 'debug';binding.break\n$0",
  "deb": "require 'debug';binding.break\n$0"
}
JSON
)
(set -C; cat > "$dir/python.json" <<'JSON'
{
  "pdb": "import pdb;pdb.set_trace();\n$0"
}
JSON
)
```

Invalid definitions are ignored with a warning. Native completion, snippet
expansion and tab navigation remain unchanged.
