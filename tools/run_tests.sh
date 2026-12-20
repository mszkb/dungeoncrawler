#!/usr/bin/env bash
# Führt Import + GUT-Tests headless aus. Godot-Binary via $GODOT (Default: godot).
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
"$GODOT" --headless --import >/dev/null 2>&1 || true
mkdir -p tests/results
"$GODOT" --headless -s addons/gut/gut_cmdln.gd -gconfig=res://.gutconfig.json "$@"
