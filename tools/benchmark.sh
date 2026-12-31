#!/bin/bash
# macOS source tree and extracted package share this script.
set -eu
cd "$(dirname "$0")"
app="./SaltWind.app"
if [[ ! -d "$app" ]]; then
    zip="../build/macos/SaltWind.zip"
    [[ -f "$zip" ]] || { echo 'Build or extract the macOS Release first.' >&2; exit 2; }
    ditto -x -k "$zip" ../build/macos
    app="../build/macos/SaltWind.app"
fi
game="$app/Contents/MacOS/SaltWind"
[[ -x "$game" ]] || { echo 'Missing or non-executable SaltWind binary.' >&2; exit 2; }
runs="${RUNS:-3}"
renderer="${RENDERER:-mobile}"
size="${RESOLUTION:-1600x900}"
if [[ $(uname -m) == x86_64 && $(sysctl -in hw.optional.arm64 2>/dev/null || true) != 1 ]]; then
    renderer="${RENDERER:-gl_compatibility}"
    size="${RESOLUTION:-1280x720}"
fi
[[ $runs =~ ^[1-9][0-9]?$ ]] || { echo 'RUNS must be between 1 and 99.' >&2; exit 2; }
tiers=("${QUALITY:-low}")
modes=("${MODE:-tdm}")
case "${1:-}" in
    tdm|demolition|hostage) modes=("$1"); shift ;;
    both) modes=(tdm demolition); shift ;;
    matrix)
        if [[ -n "${QUALITY:-}" || -n "${RESOLUTION:-}" || "${SCALE:-1}" != 1 ]]; then
            echo 'Matrix uses fixed sizes at 100%. Use both for a custom profile.' >&2
            exit 2
        fi
        tiers=(low medium high)
        modes=(tdm demolition hostage)
        shift ;;
esac
if [[ "${1:-}" == --quick ]]; then runs=1; fi
batch="sw-$(date +%Y%m%d-%H%M%S)-$$"
echo "Reports: $HOME/Library/Application Support/Godot/app_userdata/SaltWind/reports/$batch"
for tier in "${tiers[@]}"; do
    if [[ "${#tiers[@]}" -gt 1 && $tier != low ]]; then size=1920x1080; fi
    for ((i=1; i<=runs; i++)); do
        for mode in "${modes[@]}"; do
            power=unknown
            case "$(pmset -g batt 2>/dev/null || true)" in
                *"AC Power"*) power=ac ;;
                *"Battery Power"*) power=battery ;;
            esac
            echo "$tier $size $mode $i/$runs ($power). Keep SaltWind focused. Esc cancels."
            "$game" --disable-vsync --resolution "$size" --rendering-method "$renderer" \
                -- --benchmark "--mode=$mode" "--seed=${SEED:-42001}" "--quality=$tier" \
                "--scale=${SCALE:-1}" "--power=$power" "--batch=$batch" "$@"
        done
    done
done
echo "Collection complete. Check each profile with check_frames.py."
