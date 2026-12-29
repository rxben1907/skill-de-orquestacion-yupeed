#!/bin/sh
# Encarga una tarea de código a Codex y muestra solo su informe.
# Encargar:  sh codex.sh CARPETA ENCARGO.md ID_DE_SESION_DE_CLAUDE
#            (repetirlo con el mismo ID continúa la misma conversación de Codex)
# Comprobar: sh codex.sh --disponible
# Salida 3 = no disponible (sin instalar, sin sesión o sin cuota). 5 = ya hay un Codex en esa carpeta.
set -u
aqui=$(cd "$(dirname "$0")" && pwd)
base="$HOME/.orquestacion-yupeed"

codex=$(command -v codex || true)
app=/Applications/ChatGPT.app/Contents/Resources/codex-cli/bin/codex
[ -n "$codex" ] || { [ -x "$app" ] && codex=$app; }
[ -n "$codex" ] || { echo "Codex no está instalado."; exit 3; }
"$codex" login status >/dev/null 2>&1 || { echo "Codex no tiene sesión iniciada."; exit 3; }

# En Mac, /usr/bin/python3 sin las herramientas de Apple solo abre un aviso de instalación.
python=$(command -v python3 || true)
[ "$python" != /usr/bin/python3 ] || [ "$(uname)" != Darwin ] || xcode-select -p >/dev/null 2>&1 || python=

if [ "${1:-}" = --disponible ]; then
  if [ -n "$python" ]; then "$python" -I "$aqui/codex_app.py" cuota "$codex"; [ $? -ne 3 ] || exit 3; fi
  echo "Codex está disponible."; exit 0
fi

[ $# -ge 2 ] || { sed -n '2,6p' "$0"; exit 2; }
carpeta=$(cd "$1" && pwd -P) || exit 2
encargo=$(cd "$(dirname "$2")" && pwd)/$(basename "$2")
[ -r "$encargo" ] || { echo "No puedo leer el encargo: $2"; exit 2; }
claude=$(printf %s "${3:-suelta}" | tr -cd 'A-Za-z0-9-')

umask 077
mkdir -p "$base/hilos" "$base/ocupado"
clave=$(printf %s "$carpeta" | cksum | cut -d' ' -f1)
hilo="$base/hilos/$claude-$clave"
[ "$claude" != suelta ] || rm -f "$hilo"

# Un solo Codex por carpeta.
cerrojo="$base/ocupado/$clave"
if ! mkdir "$cerrojo" 2>/dev/null; then
  otro=$(cat "$cerrojo/pid" 2>/dev/null || true)
  if [ -z "$otro" ] || kill -0 "$otro" 2>/dev/null; then echo "Ya hay un Codex trabajando en $carpeta."; exit 5; fi
fi
echo $$ > "$cerrojo/pid"
trap 'rm -f "$cerrojo/pid"; rmdir "$cerrojo" 2>/dev/null' EXIT
trap 'exit 143' TERM INT HUP

# Nombre de la conversación: el mismo que tiene la sesión de Claude Code.
nombre=
for t in "${CLAUDE_CONFIG_DIR:-$HOME/.claude}"/projects/*/"$claude".jsonl; do
  [ -f "$t" ] || continue
  for campo in customTitle aiTitle; do
    [ -n "$nombre" ] || nombre=$(sed -nE 's/^\{"type":"[a-z]*-title".*"'$campo'":"(([^"\\]|\\.)*)".*/\1/p' "$t" 2>/dev/null | tail -1 | tr -d '\\')
  done
done
if [ -z "$nombre" ]; then
  nombre=$(sed -n 's/^Objetivo: *//p' "$encargo" | head -1 | cut -c1-80)
fi

tmp=$(mktemp -d "${TMPDIR:-/tmp}/codex.XXXXXX")
estado=4
if [ -n "$python" ]; then
  "$python" -I "$aqui/codex_app.py" encargo "$codex" "$carpeta" "$encargo" "$tmp/informe.txt" "$tmp/log.txt" "$hilo" "$nombre"
  estado=$?
  [ "$estado" -ne 3 ] || exit 3
fi
if [ "$estado" -eq 4 ]; then
  echo "Aviso: esta tarea no se verá en la app de Codex."
  cd "$carpeta" || exit 2
  red='sandbox_workspace_write.network_access=false'
  if [ -s "$hilo" ]; then
    "$codex" exec resume --skip-git-repo-check -c 'sandbox_mode="workspace-write"' -c "$red" -o "$tmp/informe.txt" "$(cat "$hilo")" - <"$encargo" >"$tmp/log.txt" 2>&1
  else
    "$codex" exec --skip-git-repo-check -s workspace-write -c "$red" --color never -o "$tmp/informe.txt" - <"$encargo" >"$tmp/log.txt" 2>&1
  fi
  estado=$?
  [ -s "$hilo" ] || sed -n 's/^session id: *//p' "$tmp/log.txt" | head -1 > "$hilo"
fi

if [ "$estado" -eq 0 ] && [ -s "$tmp/informe.txt" ]; then
  cat "$tmp/informe.txt"; echo
else
  echo "Codex falló (salida $estado). Final del registro:"
  tail -20 "$tmp/log.txt" | cut -c1-600
  [ "$estado" -ne 0 ] || estado=1
fi
echo "Conversación en Codex: ${nombre:-sin nombre} ($(cat "$hilo" 2>/dev/null))"
echo "Tokens: $(grep -A1 '^tokens used' "$tmp/log.txt" | tail -1)"
echo "Registro: $tmp/log.txt"
exit "$estado"
