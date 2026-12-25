if [ -f ~/.bash_profile.extra ]; then
  source ~/.bash_profile.extra
fi

if [ -z "$DISPLAY" ] && [ "$(tty)" = "/dev/tty1" ] && command -v dbus-run-session > /dev/null && [ -x "$HOME/.local/bin/viwm" ]; then
  export XDG_SESSION_TYPE=wayland
  export XDG_SESSION_DESKTOP=viwm
  export XDG_CURRENT_DESKTOP=viwm
  export GTK_THEME="Adwaita:dark"
  exec dbus-run-session ~/.local/bin/viwm --native --ime /usr/bin/fcitx5
fi

if [ -f ~/.bashrc ]; then
  . ~/.bashrc
fi
