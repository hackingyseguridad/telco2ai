#!/usr/bin/env python3
"""Consulta mínima a Ollama con qwen3:4b sin razonamiento: modelo y versión."""
import json
import os
import urllib.request

HOST = os.getenv("HOST", "http://localhost:11434")
MODELO = os.getenv("MODELO", "qwen3:4b")


def api(ruta: str, datos: dict) -> dict:
    req = urllib.request.Request(
        HOST + ruta,
        data=json.dumps(datos).encode(),
        headers={"Content-Type": "application/json"},
    )
    with urllib.request.urlopen(req, timeout=300) as r:
        return json.load(r)


def preguntar(pregunta: str) -> str:
    # raw + <think></think> vacío: el modelo responde sin razonar
    prompt = (f"<|im_start|>user\n{pregunta}<|im_end|>\n"
              "<|im_start|>assistant\n<think>\n\n</think>\n\n")
    return api("/api/generate", {
        "model": MODELO,
        "raw": True,
        "stream": False,
        "options": {"temperature": 0, "num_predict": 100, "stop": ["<|im_end|>"]},
        "prompt": prompt,
    })["response"].strip()


def version() -> str:
    # Dato real según Ollama; el modelo no conoce su versión
    d = api("/api/show", {"model": MODELO}).get("details", {})
    return f"{MODELO} {d.get('parameter_size', '')} {d.get('quantization_level', '')}".strip()


if __name__ == "__main__":
    print("Modelo:", preguntar("Qué modelo de IA eres? Responde en una frase."))
    print("Versión:", version())
