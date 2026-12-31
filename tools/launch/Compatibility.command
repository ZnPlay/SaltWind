#!/bin/sh
set -eu
cd "$(dirname "$0")"
exec "./SaltWind.app/Contents/MacOS/SaltWind" --rendering-method gl_compatibility "$@"
