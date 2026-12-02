#!/usr/bin/env python3
"""Consulta mínima a Ollama: modelo y versión."""
import json
import os
import urllib.request

URL = "http://localhost:11434/api/chat"
MODELO = os.getenv("MODELO", "qwen2.5:1.5b")

def preguntar(pregunta: str) -> str:
    cuerpo = json.dumps({
        "model": MODELO,
        "stream": False,
        "options": {"temperature": 0, "num_predict": 50},
        "messages": [{"role": "user", "content": pregunta}],
    }).encode()
    req = urllib.request.Request(URL, data=cuerpo, headers={"Content-Type": "application/json"})
    with urllib.request.urlopen(req, timeout=60) as r:
        return json.load(r)["message"]["content"].strip()

if __name__ == "__main__":
    print("Modelo:", preguntar("Qué modelo de IA eres"))
    print("Versión:", preguntar("Qué versión del modelo eres"))

