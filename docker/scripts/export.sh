#!/bin/sh
# Exporta el juego con un preset de game/export_presets.cfg.
# Uso: export.sh "<nombre del preset>" "<ruta de salida dentro de builds/>"
set -e

PRESET="$1"
OUTPUT="/project/builds/$2"

mkdir -p "$(dirname "$OUTPUT")"

# Importa los assets (necesario en un proyecto recién clonado)
godot --headless --path /project/game --import

godot --headless --path /project/game --export-release "$PRESET" "$OUTPUT"
echo "Exportado: builds/$2"
