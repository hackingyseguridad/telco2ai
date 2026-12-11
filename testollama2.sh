#!/bin/sh
# Consulta minima a la API de Ollama con qwen3:4b (compatible shells antiguos)
# hackingyseguridad.com 2026

HOST="${HOST:-http://localhost:11434}"
MODELO="${MODELO:-qwen3:4b}"

preguntar() {
  # Escapar \ y " para no romper el JSON
  pregunta=`printf '%s' "$1" | sed -e 's/\\\\/\\\\\\\\/g' -e 's/"/\\\\"/g'`
  # raw:true + <think></think> vacio: el modelo responde sin razonar
  prompt="<|im_start|>user\\n$pregunta<|im_end|>\\n<|im_start|>assistant\\n<think>\\n\\n</think>\\n\\n"
  json="{\"model\":\"$MODELO\",\"raw\":true,\"stream\":false,\"options\":{\"temperature\":0,\"num_predict\":100,\"stop\":[\"<|im_end|>\"]},\"prompt\":\"$prompt\"}"
  curl -s -X POST "$HOST/api/generate" \
    -H "Content-Type: application/json" \
    -d "$json" |
  sed -n 's/.*"response":"//p' |
  sed -e 's/","thinking":".*//' -e 's/","done".*//' \
      -e 's/\\n/ /g' -e 's/\\"/"/g' \
      -e 's/\\u003c/</g' -e 's/\\u003e/>/g'
}

# Dato real del modelo instalado, segun Ollama (no segun el propio modelo)
dato() {
  curl -s -X POST "$HOST/api/show" -d "{\"model\":\"$MODELO\"}" |
  sed -n "s/.*\"$1\":\"\([^\"]*\)\".*/\1/p"
}

printf '%s\n' "Modelo: $(preguntar 'Que modelo de IA eres? Responde en una frase.')"
printf '%s\n' "Version: $MODELO $(dato parameter_size) $(dato quantization_level)"
