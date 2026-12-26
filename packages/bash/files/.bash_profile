if [ -f ~/.bash_profile.extra ]; then
  source ~/.bash_profile.extra
fi

if [ "$(uname -s)" = Linux ] && [ -z "$DISPLAY" ] && [ "$(tty)" = "/dev/tty1" ] && [ -S "$XDG_RUNTIME_DIR/bus" ] && [ -x "$HOME/.local/bin/viwm" ]; then
  export XDG_SESSION_TYPE=wayland
  export XDG_SESSION_DESKTOP=viwm
  export XDG_CURRENT_DESKTOP=viwm
  export GTK_THEME="Adwaita:dark"
  if DBUS_SESSION_BUS_ADDRESS="unix:path=$XDG_RUNTIME_DIR/bus" \
    "$HOME/.local/bin/viwm" --native --ime /usr/bin/fcitx5 \
    --xkb-file "$HOME/.config/jp_remap.xkb" \
    --launcher 'wofi --show drun'; then
    exit 0
  fi
  printf "viwm failed; continuing in login shell.\n" >&2
  unset XDG_SESSION_TYPE XDG_SESSION_DESKTOP XDG_CURRENT_DESKTOP
fi

if [ -f ~/.bashrc ]; then
  . ~/.bashrc
fi
