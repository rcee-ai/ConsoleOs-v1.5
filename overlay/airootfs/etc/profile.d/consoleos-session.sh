# Autologin lands here on tty1: start the console UI instead of a shell.
# (Lives in /etc, not in the user's home, so it can't be lost with hidden files.)
if [ "${USER:-}" = "console" ] && [ -z "${WAYLAND_DISPLAY:-}" ] && [ "$(tty)" = "/dev/tty1" ]; then
    exec /usr/bin/bash /usr/local/bin/consoleos-session   # via bash: works even if the exec bit is lost
fi
