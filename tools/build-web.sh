#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
godot --headless --path game --export-release Web
python3 tools/version_web.py
python3 tools/vragenboek.py
cp Vragenboek.html docs/Vragenboek.html
