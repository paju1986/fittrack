#!/bin/sh
# Flatpak launcher: PySide6 was installed with --prefix=/app
PY_SP="$(ls -d /app/lib/python3.*/site-packages 2>/dev/null | head -1)"
# Some mobile launchers (e.g. startplasmamobile) do not export WAYLAND_DISPLAY
# to the apps they start; without it Qt falls back to the offscreen plugin and
# no window appears. Detect the wayland socket as a fallback.
if [ -z "$WAYLAND_DISPLAY" ] && [ -z "$DISPLAY" ]; then
    for s in "${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"/wayland-*; do
        if [ -S "$s" ]; then
            WAYLAND_DISPLAY="${s##*/}"
            export WAYLAND_DISPLAY
            break
        fi
    done
fi
# On KDE desktops QtQuick.Controls tries to load the Breeze style, which is
# not present in this sandbox; without pinning the style the QML import fails
# and the app exits before showing a window.
LD_LIBRARY_PATH="/app/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}" \
PYTHONPATH="$PY_SP" QT_QUICK_CONTROLS_STYLE="${QT_QUICK_CONTROLS_STYLE:-Basic}" \
exec python3 /app/lib/fittrack/main.py "$@"