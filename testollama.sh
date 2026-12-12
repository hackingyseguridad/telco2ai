#!/bin/sh
# Comprobación mínima de Ollama: servidor, modelo instalado, capacidades y una consulta.
# Compatible con shells antiguos (POSIX sh). Usa jq si está instalado; si no, sed.
# hackingyseguridad.com 2026
#
# Uso:  sh testollama.sh        Variables: MODELO (qwen3:8b), OLLAMA_HOST

HOST="${OLLAMA_HOST:-http://localhost:11434}"
case "$HOST" in http://*|https://*) ;; *) HOST="http://$HOST" ;; esac
MODELO="${MODELO:-qwen3.8:27b}"

# Escapa \ y " para incrustar texto en JSON (las preguntas son de una línea).
json_escape() {
  printf '%s' "$1" | sed 's/\\/\\\\/g; s/"/\\"/g'
}

# Extrae el valor de una clave de texto: usa jq o, si no hay, sed.
campo() {  # campo <clave> <jq-filtro>  (lee el JSON de stdin)
  if command -v jq >/dev/null 2>&1; then
    jq -r "$2 // empty" 2>/dev/null
  else
    sed -n "s/.*\"$1\":\"\(\([^\"\\\\]\|\\\\.\)*\)\".*/\1/p" | head -n 1 |
      sed 's/\\n/ /g; s/\\"/"/g; s/\\u003c/</g; s/\\u003e/>/g; s/\\u0026/\&/g'
  fi
}

# --- 1. Servidor ------------------------------------------------------------
version=$(curl -s --max-time 5 "$HOST/api/version" | campo version '.version')
if [ -z "$version" ]; then
  echo "ERROR: no hay respuesta de Ollama en $HOST (¿está en ejecución?)" >&2
  exit 1
fi
echo "Servidor: Ollama $version  ($HOST)"

# --- 2. Modelo instalado ----------------------------------------------------
if curl -s --max-time 10 "$HOST/api/tags" | grep -q "\"name\":\"$MODELO\""; then
  echo "Modelo instalado: $MODELO"
else
  echo "ERROR: el modelo $MODELO no está instalado. Ejecuta: ollama pull $MODELO" >&2
  exit 1
fi

# --- 3. Datos reales del modelo (no los que él diga de sí mismo) ------------
info=$(curl -s --max-time 10 -X POST "$HOST/api/show" \
  -H "Content-Type: application/json" -d "{\"model\":\"$(json_escape "$MODELO")\"}")
if command -v jq >/dev/null 2>&1; then
  echo "$info" | jq -r '"Familia: \(.details.family // "?")  Tamaño: \(.details.parameter_size // "?")  Cuantización: \(.details.quantization_level // "?")"'
  echo "$info" | jq -r 'if .capabilities then "Capacidades: " + (.capabilities | join(", ")) else empty end'
else
  echo "Tamaño: $(echo "$info" | campo parameter_size x)  Cuantización: $(echo "$info" | campo quantization_level x)"
  caps=$(echo "$info" | sed -n 's/.*"capabilities":\[\([^]]*\)\].*/\1/p' | tr -d '"')
  [ -n "$caps" ] && echo "Capacidades: $caps"
fi

# --- 4. Consulta --------------------------------------------------------------
# think:false evita que qwen3 gaste num_predict en el razonamiento
# keep_alive mantiene el modelo cargado entre preguntas
preguntar() {
  pregunta=$(json_escape "$1")
  json="{\"model\":\"$(json_escape "$MODELO")\",\"stream\":false,\"think\":false,\"keep_alive\":\"10m\",\"options\":{\"temperature\":0,\"num_predict\":100},\"messages\":[{\"role\":\"user\",\"content\":\"$pregunta\"}]}"
  curl -s --max-time 300 -X POST "$HOST/api/chat" \
    -H "Content-Type: application/json" -d "$json" | campo content '.message.content'
}

# Las respuestas sobre sí mismo son orientativas: un modelo puede equivocarse.
t0=$(date +%s)
echo "Modelo (según él): $(preguntar "Responde en una frase: qué modelo de IA eres")"
echo "Versión (según él): $(preguntar "Responde en una frase: qué versión del modelo eres")"
echo "Tiempo: $(( $(date +%s) - t0 )) s"
