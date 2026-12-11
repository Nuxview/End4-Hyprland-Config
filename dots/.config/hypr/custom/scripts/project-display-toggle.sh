#!/usr/bin/env bash
# Keep the flyout loaded between opens, with a cold-start fallback.
qml="$(dirname -- "$0")/ProjectDisplay.qml"
if [[ ${1:-} == --preload ]]; then
    exec qs -n -p "$qml"
fi
if qs ipc -p "$qml" call projectDisplay toggle >/dev/null 2>&1; then
    exit 0
fi
PROJECT_DISPLAY_SHOW=1 exec qs -n -p "$qml"
