#!/bin/sh
# Instala la skill y sus agentes en ~/.claude. No reemplaza archivos distintos que ya existan.
set -eu
origen="$(cd "$(dirname "$0")" && pwd)/orquestacion-yupeed"
destino="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"
omitidos=0

copiar() {
  if [ -e "$2" ] && ! cmp -s "$1" "$2"; then
    echo "Omitido (ya existe y es distinto): $2"
    omitidos=1
  else
    mkdir -p "$(dirname "$2")"
    cp "$1" "$2"
    echo "Instalado: $2"
  fi
}

copiar "$origen/SKILL.md" "$destino/skills/orquestacion-yupeed/SKILL.md"
for archivo in codex.sh codex_app.py relevo.sh; do
  copiar "$origen/$archivo" "$destino/skills/orquestacion-yupeed/$archivo"
done
for agente in explore programador revisor; do
  copiar "$origen/agentes/$agente.md" "$destino/skills/orquestacion-yupeed/agentes/$agente.md"
  copiar "$origen/agentes/$agente.md" "$destino/agents/$agente.md"
done

[ "$omitidos" -eq 0 ] || echo "Revisa los archivos omitidos y cópialos a mano si quieres la versión nueva."
echo "Listo. Abre una sesión nueva de Claude Code y escribe /orquestacion-yupeed"
