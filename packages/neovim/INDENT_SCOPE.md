# Indent scope

No external plugin, Tree-sitter parser, highlighting, or background processing
is needed. The module is loaded on the first use.

- `ii` (Visual/operator-pending): linewise scope at the current indentation.
- `ai` (Visual/operator-pending): also include the nearest less-indented
  nonblank line above and below, if present.
- `[i` / `]i` (Normal/Visual): move to those boundary lines, or to the
  first/last scope line if no boundary exists.
- Counts ascend through actual indentation levels, e.g. `v2ii`.

Deeper indentation and intervening blank lines are included. Edge blank lines
are excluded from the inner object. When the cursor is on a blank line, use
the preceding nonblank line (or the following one if none precedes it).
Tabs are interpreted using the buffer's tabstop. At indent zero, in an
all-blank buffer, or if a requested parent scope doesn't exist, there is no
object; pending operators are cancelled.

This is indentation-based, not syntax-aware. In particular, the lower
boundary included by `ai` can be the next unrelated statement rather than
a closing delimiter. Use `ii` when that boundary must remain untouched.
