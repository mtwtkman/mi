# Shared Linux SSH agent

On Linux **host** deployments (`./mi deploy` or `./mi install`),
Mi installs `~/.config/systemd/user/ssh-agent.service` regardless of
whether the distribution uses Arch or Debian packaging.

The service listens at `%t/ssh-agent.sock` (typically
`$XDG_RUNTIME_DIR/ssh-agent.sock`). Mi **automatically enables and starts** the unit when a systemd user manager is available. It never kills existing SSH agents or replaces a different existing unit. Without a systemd user manager, installation succeeds but activation is skipped.

To activate manually if the user manager was unavailable during deployment:

```bash
systemctl --user daemon-reload
systemctl --user enable --now ssh-agent.service
```

Mi’s managed `.bashrc` exports the stable socket only when `SSH_AUTH_SOCK`
is unset or empty, `XDG_RUNTIME_DIR` is nonempty, and the shared socket exists.
Existing agent settings (including forwarded sockets) are preserved, even if
stale. Open a new shell after starting the service, then load a key:

```bash
ssh-add ~/.ssh/id_ed25519
```

To explicitly select the shared agent instead of an existing setting, run
`export SSH_AUTH_SOCK="${XDG_RUNTIME_DIR}/ssh-agent.sock"` in your shell.

Avoid `eval "$(ssh-agent -s)"` in `.bashrc`: it spawns a new agent
for each shell and changes the socket location.

Boxkit's `./box enter` can discover this socket automatically when
creating a Distrobox container. The Mi `MI_PROFILE=container` profile
does not install or activate the host agent service.

An existing, different unit file is left unchanged and deployment
fails rather than overwriting it. The service assumes `/usr/bin/ssh-agent`
exists (install the distribution's OpenSSH client package). On Linux
systems without a systemd user manager, the unit can be installed but
cannot be activated with `systemctl --user`.
