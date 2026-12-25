if [ -f ~/.bash_profile.extra ]; then
  source ~/.bash_profile.extra
fi

if [ "$(uname -s)" = Linux ] && [ -z "$DISPLAY" ] && [ "$(tty)" = "/dev/tty1" ] && command -v dbus-run-session > /dev/null && [ -x "$HOME/.local/bin/viwm" ]; then
  export XDG_SESSION_TYPE=wayland
  export XDG_SESSION_DESKTOP=viwm
  export XDG_CURRENT_DESKTOP=viwm
  export GTK_THEME="Adwaita:dark"
  if dbus-run-session "$HOME/.local/bin/viwm" --native --ime /usr/bin/fcitx5; then
    exit 0
  fi
  printf "viwm failed; continuing in login shell.\n" >&2
  unset XDG_SESSION_TYPE XDG_SESSION_DESKTOP XDG_CURRENT_DESKTOP
fi

if [ -f ~/.bashrc ]; then
  . ~/.bashrc
fi
