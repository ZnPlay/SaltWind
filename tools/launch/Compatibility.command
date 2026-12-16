#!/bin/sh
set -eu
cd "$(dirname "$0")"
exec "./Saltwind.app/Contents/MacOS/Saltwind" --rendering-method gl_compatibility "$@"
