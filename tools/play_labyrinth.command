#!/bin/zsh
cd "${0:A:h:h}" || exit 1
exec /Applications/Godot.app/Contents/MacOS/Godot --windowed --resolution 1280x720 --path "$PWD" res://scenes/demos/labyrinth.tscn
