#!/bin/bash
# macOS source tree and extracted package share this script.
set -eu
cd "$(dirname "$0")"
app="./Saltwind.app"
if [[ ! -d "$app" ]]; then
    zip="../build/macos/Saltwind.zip"
    [[ -f "$zip" ]] || { echo 'Build or extract the macOS Release first.' >&2; exit 2; }
    ditto -x -k "$zip" ../build/macos
    app="../build/macos/Saltwind.app"
fi
game="$app/Contents/MacOS/Saltwind"
[[ -x "$game" ]] || { echo 'Missing or non-executable Saltwind binary.' >&2; exit 2; }
power=unknown
case "$(pmset -g batt 2>/dev/null || true)" in
    *"AC Power"*) power=ac ;;
    *"Battery Power"*) power=battery ;;
esac
runs="${RUNS:-3}"
renderer="${RENDERER:-mobile}"
size="${RESOLUTION:-1600x900}"
if [[ $(uname -m) == x86_64 ]]; then
    renderer="${RENDERER:-gl_compatibility}"
    size="${RESOLUTION:-1280x720}"
fi
[[ $runs =~ ^[1-9][0-9]?$ ]] || { echo 'RUNS must be between 1 and 99.' >&2; exit 2; }
case "${1:-}" in
    tdm|demolition) MODE="$1"; shift ;;
esac
if [[ "${1:-}" == --quick ]]; then runs=1; fi
echo "Reports: $HOME/Library/Application Support/Godot/app_userdata/Saltwind/reports"
for ((i=1; i<=runs; i++)); do
    echo "Run $i/$runs. Keep Saltwind focused. Esc cancels."
    "$game" --disable-vsync --resolution "$size" --rendering-method "$renderer" \
        -- --benchmark "--mode=${MODE:-tdm}" "--seed=${SEED:-42001}" "--quality=${QUALITY:-low}" \
        "--scale=${SCALE:-1}" "--power=$power" "$@"
done
