#!/bin/bash
# Compiles every GDScript in the project (with autoloads) and prints errors.
cd "$(dirname "$0")/.."
godot --headless --path . --import >/dev/null 2>&1
godot --headless --path . --script res://tools/check_all.gd 2>&1 | grep -E "SCRIPT ERROR|Parse Error|FAILED|CHECKED|ERROR|WARNING: \[" -A1 | grep -v "^--$"
