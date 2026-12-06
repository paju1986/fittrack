#!/bin/sh
# Lanzador del Flatpak: PySide6 se instaló con --prefix=/app
PY_SP="$(ls -d /app/lib/python3.*/site-packages 2>/dev/null | head -1)"
LD_LIBRARY_PATH="/app/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}" \
PYTHONPATH="$PY_SP" exec python3 /app/lib/fittrack/main.py "$@"