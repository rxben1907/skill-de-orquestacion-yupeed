"""Habla con Codex por su servidor propio, para que la conversación se vea en la app.

codex_app.py cuota CODEX
codex_app.py encargo CODEX CARPETA ENCARGO INFORME LOG ARCHIVO_HILO NOMBRE
Salidas: 0 bien, 1 Codex falló, 3 sin cuota, 4 no se pudo empezar (se puede usar «codex exec»).
"""
import json
import os
import signal
import subprocess
import sys
import threading
import time


class NoEmpezo(Exception):
    pass


class Servidor:
    def __init__(self, codex, log):
        self.log, self.n, self.avisos = log, 0, []
        self.p = subprocess.Popen([codex, "app-server"], stdin=subprocess.PIPE, stdout=subprocess.PIPE,
                                  stderr=subprocess.DEVNULL, text=True, encoding="utf-8")
        # Solo el arranque tiene límite de tiempo; el trabajo puede durar lo que haga falta.
        self.reloj = threading.Timer(60, self.p.kill)
        self.reloj.daemon = True
        self.reloj.start()
        self.pedir("initialize", {"clientInfo": {"name": "orquestacion-yupeed", "version": "1"}})
        self.enviar({"method": "initialized"})

    def enviar(self, m):
        try:
            self.p.stdin.write(json.dumps(m) + "\n")
            self.p.stdin.flush()
        except OSError:
            raise NoEmpezo("el servidor de Codex se cerró")

    def leer(self):
        while True:
            linea = self.p.stdout.readline()
            if not linea:
                raise NoEmpezo("el servidor de Codex se cerró")
            m = json.loads(linea)
            if "id" in m and "method" in m:  # pide permiso o datos: aquí nadie puede responder
                self.enviar({"id": m["id"], "error": {"code": -32601, "message": "sin usuario presente"}})
                continue
            return m

    def pedir(self, metodo, datos):
        self.n += 1
        yo = self.n
        self.enviar({"id": yo, "method": metodo, "params": datos})
        while True:
            m = self.leer()
            if m.get("id") == yo:
                if "error" in m:
                    raise NoEmpezo(f"{metodo}: {m['error'].get('message')}")
                return m["result"]
            self.avisos.append(m)

    def siguiente(self):
        return self.avisos.pop(0) if self.avisos else self.leer()

    def cerrar(self):
        self.reloj.cancel()
        self.p.terminate()
        try:
            self.p.wait(10)
        except subprocess.TimeoutExpired:
            self.p.kill()


def sin_cuota(s):
    """Texto si no queda cuota; None si queda o no se puede saber."""
    try:
        r = s.pedir("account/rateLimits/read", None)
    except NoEmpezo:
        return None
    if r.get("ordinaryUsageAllowed") is not False:
        return None
    lim = r.get("rateLimits") or {}
    agotadas = [v for v in (lim.get("primary"), lim.get("secondary")) if v and v.get("usedPercent", 0) >= 100]
    vuelve = max((v.get("resetsAt") or 0 for v in agotadas), default=0)
    cuando = time.strftime(" Vuelve el %d/%m a las %H:%M.", time.localtime(vuelve)) if vuelve else ""
    return "Codex no tiene cuota disponible." + cuando


def encargo(codex, carpeta, ruta, informe, log, archivo_hilo, nombre):
    empezo = False
    with open(log, "w", encoding="utf-8") as registro:
        s = None
        try:
            s = Servidor(codex, registro)
            agotada = sin_cuota(s)
            if agotada:
                print(agotada)
                return 3
            try:
                mcp = (s.pedir("config/read", {}).get("config") or {}).get("mcp_servers") or {}
            except NoEmpezo:
                mcp = {}
            # Sin internet, sin conectores y escribiendo solo en el proyecto.
            ajustes = {"sandbox_workspace_write.network_access": False, "features.apps": False,
                       "features.plugins": False, "web_search": "disabled"}
            ajustes.update({f"mcp_servers.{n}.enabled": False for n in mcp})
            base = {"cwd": carpeta, "sandbox": "workspace-write", "approvalPolicy": "never", "config": ajustes}

            hilo = None
            if os.path.exists(archivo_hilo):
                with open(archivo_hilo, encoding="utf-8") as f:
                    anterior = f.read().strip()
                try:
                    hilo = s.pedir("thread/resume", {**base, "threadId": anterior})["thread"]["id"]
                except NoEmpezo as e:
                    registro.write(f"no se pudo continuar {anterior}: {e}\n")
            if not hilo:
                hilo = s.pedir("thread/start", base)["thread"]["id"]
                with open(archivo_hilo, "w", encoding="utf-8") as f:
                    f.write(hilo)
            registro.write(f"session id: {hilo}\n")
            if nombre:
                try:
                    s.pedir("thread/name/set", {"threadId": hilo, "name": nombre})
                except NoEmpezo as e:
                    registro.write(f"sin nombre: {e}\n")

            with open(ruta, encoding="utf-8") as f:
                texto = f.read()
            empezo = True  # desde aquí Codex puede haber tocado archivos: no se repite por otra vía
            s.pedir("turn/start", {"threadId": hilo, "input": [{"type": "text", "text": texto}]})
            s.reloj.cancel()
            final, tokens = "", None
            while True:
                m = s.siguiente()
                tipo, d = m.get("method"), m.get("params") or {}
                if d.get("threadId") not in (None, hilo):
                    continue
                if tipo == "item/completed":
                    registro.write(json.dumps(d["item"], ensure_ascii=False)[:4000] + "\n")
                    registro.flush()
                    if d["item"].get("type") == "agentMessage":
                        final = d["item"].get("text", "")
                elif tipo == "thread/tokenUsage/updated":
                    tokens = d["tokenUsage"]["total"]
                elif tipo == "turn/completed":
                    turno = d["turn"]
                    if tokens:
                        frescos = tokens["inputTokens"] - tokens["cachedInputTokens"] + tokens["outputTokens"]
                        registro.write(f"tokens used\n{frescos} (acumulado de la conversación, sin caché)\n")
                    with open(informe, "w", encoding="utf-8") as f:
                        f.write(final)
                    if turno["status"] == "completed":
                        return 0
                    error = (turno.get("error") or {}).get("message", "sin detalle")
                    registro.write(f"turno {turno['status']}: {error}\n")
                    return 1
        except NoEmpezo as e:
            registro.write(f"error: {e}\n")
            return 1 if empezo else 4
        finally:
            if s:
                s.cerrar()


def main():
    signal.signal(signal.SIGTERM, lambda *_: sys.exit(143))
    accion, codex = sys.argv[1:3]
    if accion == "encargo":
        return encargo(codex, *sys.argv[3:9])
    try:
        s = Servidor(codex, None)
    except NoEmpezo:
        return 4
    try:
        agotada = sin_cuota(s)
    finally:
        s.cerrar()
    if agotada:
        print(agotada)
        return 3
    return 0


sys.exit(main())
