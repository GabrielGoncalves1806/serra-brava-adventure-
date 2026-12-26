#!/bin/bash
# Troca o desenho dos blocos do jogo: ./tools/chao.sh lascas|placas|suave|antigo
cd "$(dirname "$0")/.." || exit 1
[ -f "referencia/chao/${1:-}.png" ] || { echo "Uso: $0 $(cd referencia/chao && ls ./*.png | sed 's/^..//; s/\.png$//' | paste -sd'|' -)"; exit 1; }
cp "referencia/chao/$1.png" assets/chao_leve.png && "${GODOT:-godot}" --headless --path . --import >/dev/null 2>&1 && echo "O jogo está com o desenho $1."
