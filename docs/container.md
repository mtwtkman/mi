# Deploying Mi inside development containers

Mi's container profile is independent of the container engine. It is supported
inside development containers managed by Boxkit (rootless Podman), as well as
other environments with a separate HOME.

## Usage

Run inside the container:

```bash
MI_PROFILE=container ./mi deploy
```

The default configuration packages are read from `profiles/boxkit-container/deploy.packages`: `git`, `codex`, and `neovim`.
When Codex is selected, Mi checks for a working `codex` command, including
`~/.local/bin/codex`. If missing, it downloads and runs the
[official standalone installer](https://github.com/openai/codex) in
noninteractive mode (no sudo, npm or Node.js required). This requires
network access and curl or wget. The executable is installed under
`~/.local/bin`; if necessary, add that directory to your PATH:

```bash
export PATH="$HOME/.local/bin:$PATH"
```

Existing Codex installations are not replaced or upgraded by Mi.
Authentication and login are performed separately by the user.
Command-line tools such as `fzf`, `ripgrep`, and Python 3 (for structured live grep) must be installed separately
using the container's package manager, for example with
`[packages] additional = ...` in `boxkit.ini`.

To select packages explicitly:

```bash
MI_PROFILE=container MI_PACKAGES="git codex neovim" ./mi deploy
```

To copy selected package configuration from a host Mi checkout into a
separate Boxkit HOME:

```bash
MI_PACKAGES="neovim git" HOME=./.boxkit/home ./mi deploy
```

When `MI_PACKAGES` is set, Mi resolves `HOME` relative to the invoking
working directory before running any package `location` scripts. Linux
also permits a target HOME that does not yet exist; on macOS the
target directory must already exist. Selected packages are always copied,
never linked, and host user-service activation is skipped. Host-mode
deployments refuse a target HOME resolving to the account's regular HOME,
even if its path is spelled relatively. Selected deployment sets
`XDG_CONFIG_HOME` to `$HOME/.config` so inherited host XDG paths cannot
redirect the copy. Host-mode copying deploys only configuration files; it does not install
CLI binaries. Run the container profile inside the container to install Codex.

The container profile uses `MI_DEPLOY_MODE=copy` by default when no package
selection is given. The default avoids references to the Mi checkout when
it is not shared with the container.

In the container profile, `install`, `update`, and `purge` are refused
to avoid unintended package-manager operations. The host profile is unaffected.

## Safety and persistence

- Use a separate container HOME rather than directly reusing the host HOME.
  Boxkit's `.boxkit/home` is separate and persists across container
  recreation.
- Copy mode is not a security boundary. Host access depends on runtime
  mounts and integrations such as SSH agent and D-Bus.
- Re-deploying unchanged files does nothing. Differences back up the prior
  destination to a timestamped `.mi.bk.*`; existing backups are not overwritten.
  Codex configuration is copied file by file into `~/.codex`, never replacing
  the entire directory. Authentication, sessions and other unmanaged settings
  remain untouched.
- `MI_PACKAGES` accepts a space-separated list of Mi package names.
- Host-specific packages such as `sway`, `foot`, `tmux`, and `waybar`
  are not selected in the default container profile.

## Tests

```bash
bash tests/deploy.sh
bash tests/codex.sh
```

These tests use isolated temporary HOME directories and a mocked installer
without installing actual packages.

Pi is no longer managed. Existing Pi installations, user files and backups
are not removed automatically. Host-mode symlinks to removed Mi-managed Pi
files may become dangling after updating the Mi checkout; those old
configuration files remain available in Git history.
