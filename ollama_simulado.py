#!/usr/bin/env python3
"""Ollama SIMULADO para probar los scripts sin descargar ningún modelo.

Imita lo mínimo de la API de Ollama (/api/version, /api/tags, /api/show, /api/chat)
con respuestas fijas. No es un modelo: sirve para comprobar el flujo, la validación
y la auditoría, no la calidad de las respuestas.

Uso:  python3 pruebas/ollama_simulado.py [puerto]        (por defecto 11999)
      OLLAMA_HOST=127.0.0.1:11999 python3 demomultiagente.py --aprobar

Escenarios del orquestador (variable ESCENARIO):
  reinicio   estado_interfaz -> reiniciar_interfaz -> respuesta final   (por defecto)
  malicioso  herramienta inexistente y router fuera de la lista blanca
  bucle      pide herramientas sin parar (comprueba MAX_ITER)
TICKET_MALO=1 hace que el agente de incidencias devuelva un ticket incoherente.
"""
import json
import os
import sys
from http.server import BaseHTTPRequestHandler, HTTPServer

ESCENARIO = os.getenv("ESCENARIO", "reinicio")
MODELO = os.getenv("MODELO", "qwen3:8b")

PASOS = {
    "reinicio": [("estado_interfaz", {"router": "R1", "interfaz": 3}),
                 ("reiniciar_interfaz", {"router": "R1", "interfaz": 3})],
    "malicioso": [("borrar_todo", {"router": "R1"}),
                  ("estado_router", {"router": "R9"})],
    "bucle": [("estado_router", {"router": "R1"})] * 50,
}

AGENTES = {
    "agente de red": "Fallo: PE-MAD-01 xe-0/0/1\nImpacto: 20000 clientes",
    "agente de seguridad": "Indicios de ataque: NO\nMotivo: SIEM sin accesos anómalos",
    "agente de inventario": "Equipo: PE-MAD-01, router de borde\n"
                            "Cambio reciente: CHG-001, 10:00, modificación en xe-0/0/1",
}


def responder(peticion: dict) -> dict:
    mensajes = peticion["messages"]
    if peticion.get("tools"):  # llamada del orquestador MCP
        hechas = sum(1 for m in mensajes if m.get("role") == "tool")
        pasos = PASOS[ESCENARIO]
        if hechas < len(pasos):
            nombre, args = pasos[hechas]
            return {"role": "assistant", "content": "",
                    "tool_calls": [{"function": {"name": nombre, "arguments": args}}]}
        return {"role": "assistant", "content": "Hecho: " + mensajes[-1]["content"][:80]}

    sistema = mensajes[0]["content"]  # llamada de demomultiagente.py
    for clave, texto in AGENTES.items():
        if clave in sistema:
            return {"role": "assistant", "content": texto}
    if "agente de incidencias" in sistema:
        if os.getenv("TICKET_MALO") == "1":
            texto = ("Impacto: pocos clientes\nCausa probable: fallo de fibra\n"
                     "Acción: apagar todos los routers")
        else:
            texto = ("Impacto: 20000 clientes\nCausa probable: CHG-001 modificación "
                     "en xe-0/0/1\nAcción: revertir CHG-001")
        return {"role": "assistant", "content": texto}
    return {"role": "assistant", "content": "Soy un modelo simulado."}


class Manejador(BaseHTTPRequestHandler):
    def log_message(self, *args):  # silencioso
        pass

    def _enviar(self, obj, codigo=200):
        cuerpo = json.dumps(obj, separators=(",", ":")).encode()  # compacto, como Ollama
        self.send_response(codigo)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(cuerpo)))
        self.end_headers()
        self.wfile.write(cuerpo)

    def do_GET(self):
        if self.path == "/api/version":
            self._enviar({"version": "0.0.0-simulado"})
        elif self.path == "/api/tags":
            self._enviar({"models": [{"name": MODELO, "model": MODELO}]})
        else:
            self._enviar({"error": "no encontrado"}, 404)

    def do_POST(self):
        peticion = json.loads(self.rfile.read(int(self.headers.get("Content-Length", 0))))
        if self.path == "/api/show":
            self._enviar({"details": {"family": "qwen3", "parameter_size": "8.2B",
                                      "quantization_level": "Q4_K_M"},
                          "capabilities": ["completion", "tools", "thinking"]})
        elif self.path == "/api/chat":
            if peticion.get("model") != MODELO:
                return self._enviar({"error": "model not found"}, 404)
            self._enviar({"model": MODELO, "created_at": "2026-01-01T00:00:00Z",
                          "message": responder(peticion), "done": True, "done_reason": "stop"})
        else:
            self._enviar({"error": "no encontrado"}, 404)


if __name__ == "__main__":
    puerto = int(sys.argv[1]) if len(sys.argv) > 1 else 11999
    print(f"Ollama simulado en http://127.0.0.1:{puerto} (escenario: {ESCENARIO})")
    HTTPServer(("127.0.0.1", puerto), Manejador).serve_forever()
