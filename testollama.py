#!/usr/bin/env python3
"""Consulta mínima a Ollama con qwen3:8b: modelo y versión."""
import json
import os
import urllib.request

URL = "http://localhost:11434/api/chat"
MODELO = os.getenv("MODELO", "qwen3.8:27b")

def preguntar(pregunta: str) -> str:
    cuerpo = json.dumps({
        "model": MODELO,
        "stream": False,
        "think": False,  # qwen3 razona por defecto; así num_predict no se gasta en el razonamiento
        "keep_alive": "10m",
        "options": {"temperature": 0, "num_predict": 50},
        "messages": [{"role": "user", "content": pregunta}],
    }).encode()
    req = urllib.request.Request(URL, data=cuerpo, headers={"Content-Type": "application/json"})
    with urllib.request.urlopen(req, timeout=300) as r:  # la primera carga del 8b tarda más
        return json.load(r)["message"]["content"].strip()

if __name__ == "__main__":
    print("Modelo:", preguntar("Qué modelo de IA eres"))
    print("Versión:", preguntar("Qué versión del modelo eres"))
