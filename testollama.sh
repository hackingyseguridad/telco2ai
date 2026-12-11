#!/bin/sh
# Consulta mínima a api de Ollama con qwen3:8b (compatible shells antiguos)
# hackingyseguridad.com 2026

URL="http://localhost:11434/api/chat"
MODELO="${MODELO:-qwen3:8b}"

preguntar() {
  pregunta="$1"
  # think:false evita que qwen3 gaste num_predict en el razonamiento
  # keep_alive mantiene el modelo cargado entre preguntas
  json="{\"model\":\"$MODELO\",\"stream\":false,\"think\":false,\"keep_alive\":\"10m\",\"options\":{\"temperature\":0,\"num_predict\":50},\"messages\":[{\"role\":\"user\",\"content\":\"$pregunta\"}]}"
  curl -s --max-time 300 -X POST "$URL" \
    -H "Content-Type: application/json" \
    -d "$json" | sed -n 's/.*"content":"\([^"]*\)".*/\1/p'
}

echo "Modelo: $(preguntar "Qué modelo de IA eres")"
echo "Versión: $(preguntar "Qué versión del modelo eres")"
