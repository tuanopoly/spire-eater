#!/bin/sh
# Runs the Godot test from the command line. Extra arguments go to the game, for example
#   ./run.sh 390x844 --level=33 --shots=3:/tmp/a.png --quit
GODOT="${GODOT:-/c/Users/tuanopoly/AppData/Local/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/Godot_v4.7.2-stable_win64_console.exe}"
size="$1"
shift
exec "$GODOT" --path "$(dirname "$0")" --resolution "$size" -- "$@"
