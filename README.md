# Mi

Mi manages personal development environment configuration and distribution-specific packages.

## Installation

```sh
git clone git@github.com:mtwtkman/mi /tmp/mi-setup
cd /tmp/mi-setup
bash setup
```

## Usage

```sh
./mi --help # Show commands and environment variables
./mi deploy   # Deploy managed configuration
./mi deploy neovim git  # Deploy only these configs (normal profile/mode)
MI_PACKAGES="neovim git" HOME=/path/to/container/home ./mi deploy  # Copy selected configs
./mi install  # Install configured packages and deploy
./mi update   # Update installed packages and managed tools
./mi sweep    # Review and remove Mi backup files (confirmation required)
```

Use `miup` to preview and confirm an update of the checkout at `MI_HOME`. It updates only a clean local `main` by fast-forward from `origin/main`; local-only commits, other branches, detached HEAD and working-tree changes are never reset.

Positional package names skip host user-service activation and cannot be combined with `MI_PACKAGES`, which retains its existing copy-to-alternate-HOME behavior.

For container configuration, use `MI_PROFILE=container ./mi deploy` (defaults to the `boxkit-container` preset). The container preset deploys Git, Codex and Neovim configuration and installs the Codex CLI using the official standalone installer if it is not already available. See [container deployment](docs/container.md).

## viwm

On Linux x86-64, host presets selecting the viwm configuration install and update the latest stable GitHub release into `~/.local/bin/viwm`. The release SHA-256 and executable version are checked before replacing the existing binary. The default preset selects viwm; potato does not. The binary requires glibc and compatible system libraries. Sway and Waybar configurations are no longer managed; existing system packages are not automatically uninstalled.

## Host presets

```sh
./mi install --preset potato
./mi deploy --preset potato
./mi preset set potato
./mi preset
./mi preset set default
MI_PRESET=potato ./mi install
```

Priority: explicit `--preset NAME` (immediately after the command), then
`MI_PRESET`, then `~/.config/mi/preset`, then `default` for hosts or `boxkit-container` for containers.
The saved preset is not inherited by container or MI_PACKAGES deployments.
Explicit deploy package names still override the preset's deployment list.
Potato omits Boxkit install/update and container tooling; it does not uninstall
existing packages or change configuration contents. System-wide update/purge
semantics are unchanged. Debian continues to use apt and Homebrew.
The default preset retains all configuration packages automatically.

## Preview installation

```sh
./mi install --dry-run
./mi install --preset potato --dry-run
```

The preview uses the same preset and local package override resolution as
installation. It lists explicit package requests by package manager, selected
configuration packages, preset payload overrides, and Boxkit/service actions.
It does not create directories, invoke package managers, install dependencies,
modify files, or activate services. It does not query installed versions or
calculate transitive dependencies. Debian's existing system-wide apt upgrade
is indicated separately.

## Overrides

For machine-specific installation choices, create one or more files under
`~/.config/mi/overrides/` (outside the checkout), named like the preset
installation manifests: `arch.packages`, `debian-apt.packages`,
`debian.packages` (Homebrew), or `macos.packages`.

Generate templates for the detected distribution (without overwriting existing files):

```sh
./mi localoverride init
./mi localoverride init --preset potato
```

The generated files contain commented exclusions for each package in the
selected preset, plus an addition example. They do not change installation
behavior until edited. Debian/Ubuntu generates both apt and Homebrew files.

Example `arch.packages`:

```text
+river
+waybar
-foot
-gcc
```

Blank lines and lines beginning with # are ignored. Additions are deduplicated
and exclusions win regardless of order. The override is applied after the
selected preset. Exclusions affect explicit installation requests only;
dependencies may still install excluded packages. No uninstall is performed.
An empty resulting list skips that package-manager install. Update/purge
and Boxkit bootstrap behavior are unchanged. Container profile ignores local
overrides.

For preset-specific configuration payloads, place a complete replacement
under `profiles/potato/overrides/<package>/this/` (or `files/`, matching
the original package). The original location script remains authoritative.
For example, `profiles/potato/overrides/neovim/this/init.lua` is part of
a complete Neovim replacement, not a single-file merge. Missing override
directories fall back to the original package. Container and MI_PACKAGES
copy deployments use the original payload. Host link mode links directly
to the selected payload. Existing backup behavior applies when switching.

## Documentation

- [Backup cleanup](docs/backup-cleanup.md)
- [SSH agent](docs/ssh-agent.md)
- [Boxkit integration](docs/boxkit.md)
- [Arch Linux package management](docs/arch-linux.md)

### Void Linux

`mi install`, `mi update`, `mi purge` and `mi localoverride init` support Void Linux (`DISTRO=void`) through XBPS. Both host presets have a `void.packages` manifest. The viwm release binary requires x86-64 glibc (not musl). Seatd is included in the Linux package manifests; service activation remains a host-specific operation.
