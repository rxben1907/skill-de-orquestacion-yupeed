#!/bin/sh
# Relevo: si se acaba el límite de Claude, Codex continúa la tarea.
# sh relevo.sh guardar ID CARPETA < resumen   guarda por dónde va la tarea (y da por revisado lo de Codex)
# sh relevo.sh estado|esperar|detener|quitar ID
# aviso-limite y aviso-mensaje los llama Claude Code solo, con sus datos por la entrada.
set -u
aqui=$(cd "$(dirname "$0")" && pwd)
base="$HOME/.orquestacion-yupeed/relevos"
umask 077
accion=${1:-}
# Si Claude Code se cierra en ese instante, el aviso debe terminar de lanzar el relevo.
[ "$accion" != aviso-limite ] || trap '' TERM HUP INT

campo() { printf %s "$datos" | tr '\n' ' ' | sed -n 's/.*[{,] *"'"$1"'" *: *"\([^"]*\)".*/\1/p'; }
case "$accion" in
  aviso-*) datos=$(cat); id=$(campo session_id) ;;
  *) id=${2:-} ;;
esac
id=$(printf %s "$id" | tr -cd 'A-Za-z0-9-')
[ -n "$id" ] || { case "$accion" in aviso-*) exit 0 ;; esac; sed -n '2,5p' "$0"; exit 2; }
tarea="$base/$id.md"; resultado="$base/$id.resultado.txt"; pid="$base/$id.pid"

vivo() { [ -s "$pid" ] && kill -0 "$(cat "$pid")" 2>/dev/null; }
avisar() { [ "$(uname)" != Darwin ] || osascript -e "display notification \"$1\" with title \"Orquestación Yupeed\"" >/dev/null 2>&1 || true; }
estado() {
  if vivo; then echo "Codex está continuando la tarea ahora mismo. No edites el proyecto hasta que termine (relevo.sh esperar $id)."
  elif [ -s "$resultado" ]; then
    echo "Codex tomó el relevo cuando se acabó el límite de Claude. Falta revisar su trabajo. Su informe:"
    cat "$resultado"
  elif [ -s "$tarea" ]; then echo "Relevo preparado; Codex no ha intervenido."
  else echo "No hay relevo preparado."; fi
}

case "$accion" in
  guardar)
    vivo && { estado; exit 5; }
    carpeta=$(cd "${3:?falta la carpeta}" && pwd -P) || exit 2
    mkdir -p "$base"
    { echo "Proyecto: $carpeta"; cat; } > "$tarea.nuevo" && mv "$tarea.nuevo" "$tarea"
    rm -f "$resultado" "$pid"
    echo "Relevo guardado." ;;
  estado) estado ;;
  esperar) while vivo; do sleep 5; done; estado ;;
  detener)
    vivo || { estado; exit 0; }
    p=$(cat "$pid"); kill -TERM "-$p" 2>/dev/null || kill -TERM "$p"
    echo "Codex detenido. Revisa lo que dejó a medias." ;;
  quitar)
    vivo && { estado; exit 5; }
    rm -f "$tarea" "$resultado" "$pid"; echo "Relevo quitado." ;;
  aviso-mensaje)
    if vivo || [ -s "$resultado" ]; then estado; fi ;;
  aviso-limite)
    [ "$(campo error)" = rate_limit ] || exit 0
    # Solo el límite de uso, no una saturación pasajera del servidor.
    printf %s "$datos" | grep -Eiq "temporarily|not your usage limit" && exit 0
    printf %s "$datos" | grep -Eiq "hit your [^\"]*(limit|budget)|usage limit|spend limit" || exit 0
    # Una sola vez por resumen guardado.
    [ -s "$tarea" ] && [ ! -e "$resultado" ] && ! vivo || exit 0
    if command -v perl >/dev/null 2>&1; then
      # Lo separa del todo de Claude Code, que al cerrarse mata lo que lanzó, y espera a que esté separado.
      perl -MPOSIX -e '
        pipe(my $r, my $w); my $h = fork;
        if ($h) { close $w; <$r>; print $h; exit }
        POSIX::setsid(); $SIG{$_} = "DEFAULT" for qw(TERM HUP INT);
        open(STDIN, "<", "/dev/null"); open(STDOUT, ">", "/dev/null"); open(STDERR, ">", "/dev/null");
        exec @ARGV' sh "$aqui/relevo.sh" continuar "$id" > "$pid"
    else
      nohup sh "$aqui/relevo.sh" continuar "$id" </dev/null >/dev/null 2>&1 &
      echo $! > "$pid"
    fi ;;
  continuar)
    carpeta=$(sed -n '1s/^Proyecto: //p' "$tarea")
    encargo="$base/$id.encargo.md"; salida="$base/$id.salida"
    trap 'echo "Codex fue detenido a medias." > "$resultado"; rm -f "$encargo" "$salida"; exit 143' TERM INT HUP
    {
      echo "Objetivo: $(sed -n 's/^Objetivo: *//p' "$tarea" | head -1)"
      echo "Claude dejó esta tarea a medias al acabarse su límite de uso. Continúala tú."
      echo
      echo "Abajo está el último resumen que guardó Claude. Puede estar algo atrasado: antes de seguir, mira el estado real de los archivos y no rehagas lo que ya está."
      echo "Haz los pasos pendientes en orden y prueba cada uno. Respeta las decisiones tomadas."
      echo "No hagas commit, push, despliegues ni cambios en bases de datos remotas. No borres trabajo existente."
      echo "Detente si un paso necesita una aprobación, una decisión del usuario, internet o un conector, y dilo."
      echo "Al terminar responde en máximo 25 líneas: pasos hechos, archivos cambiados, pruebas ejecutadas y su resultado, y qué falta."
      echo
      cat "$tarea"
    } > "$encargo"
    avisar "Se acabó el límite de Claude. Codex continúa la tarea."
    # Si Claude dejó un Codex en marcha, espera a que termine.
    while :; do
      sh "$aqui/codex.sh" "$carpeta" "$encargo" "$id" > "$salida" 2>&1 & hijo=$!
      wait "$hijo"; codigo=$?
      [ "$codigo" -eq 5 ] || break
      sleep 10
    done
    mv "$salida" "$resultado"; rm -f "$encargo"
    if [ "$codigo" -eq 0 ]; then avisar "Codex terminó su parte. Claude la revisará cuando vuelvas."
    else avisar "Codex no pudo continuar la tarea. Mira el informe."; fi ;;
  *) sed -n '2,5p' "$0"; exit 2 ;;
esac
