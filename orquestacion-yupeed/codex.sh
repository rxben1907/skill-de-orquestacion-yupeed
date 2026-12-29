#!/bin/sh
# Encarga una tarea de código a Codex y muestra solo su informe.
# Nuevo:     sh codex.sh CARPETA ENCARGO.md
# Continuar: sh codex.sh CARPETA ENCARGO.md ID_DE_SESION
# Comprobar: sh codex.sh --disponible
# Salida 3 = Codex no está instalado o no tiene sesión iniciada.
set -u
codex=$(command -v codex || true)
app=/Applications/ChatGPT.app/Contents/Resources/codex-cli/bin/codex
[ -n "$codex" ] || { [ -x "$app" ] && codex=$app; }
[ -n "$codex" ] || { echo "Codex no está instalado."; exit 3; }
"$codex" login status >/dev/null 2>&1 || { echo "Codex no tiene sesión iniciada."; exit 3; }
[ "${1:-}" != --disponible ] || { echo "Codex está disponible."; exit 0; }

[ $# -ge 2 ] || { sed -n '2,6p' "$0"; exit 2; }
carpeta=$(cd "$1" && pwd) || exit 2
encargo=$(cd "$(dirname "$2")" && pwd)/$(basename "$2")
sesion=${3:-}
[ -r "$encargo" ] || { echo "No puedo leer el encargo: $2"; exit 2; }

tmp=$(mktemp -d "${TMPDIR:-/tmp}/codex.XXXXXX")
cd "$carpeta" || exit 2
if [ -n "$sesion" ]; then
  "$codex" exec resume --skip-git-repo-check -c 'sandbox_mode="workspace-write"' -o "$tmp/informe.txt" "$sesion" - <"$encargo" >"$tmp/log.txt" 2>&1
else
  "$codex" exec --skip-git-repo-check -s workspace-write --color never -o "$tmp/informe.txt" - <"$encargo" >"$tmp/log.txt" 2>&1
fi
estado=$?

if [ "$estado" -eq 0 ] && [ -s "$tmp/informe.txt" ]; then
  cat "$tmp/informe.txt"; echo
else
  echo "Codex falló (salida $estado). Final del registro:"
  tail -20 "$tmp/log.txt"
  [ "$estado" -ne 0 ] || estado=1
fi
echo "Sesión: $(sed -n 's/^session id: *//p' "$tmp/log.txt" | head -1)"
echo "Tokens: $(grep -A1 '^tokens used' "$tmp/log.txt" | tail -1)"
echo "Registro: $tmp/log.txt"
exit "$estado"
