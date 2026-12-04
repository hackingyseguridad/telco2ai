#!/bin/bash

# mcp.sh - Extractor de información de una  web mínimo para ser usado como tool MCP
# Uso: ./mcp.sh <url>

set -euo pipefail

MAX_SIZE=1048576
TIMEOUT=10

extract_text() {
    local html="$1"
    printf '%s' "$html" | sed -e 's/<script[^>]*>.*<\/script>//g' -e 's/<style[^>]*>.*<\/style>//g' | sed 's/<[^>]*>//g' | tr -s ' \n' ' ' | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//'
}

extract_links() {
    local html="$1"
    if printf '' | grep -qP '' 2>/dev/null; then
        printf '%s' "$html" | grep -oP 'href="\K[^"]+' | head -20
    else
        printf '%s' "$html" | grep -o 'href="[^"]*"' | sed 's/href="//;s/"//' | head -20
    fi
}

if [ $# -lt 1 ]; then
    echo '{"error": "Se requiere una URL como argumento."}' >&2
    exit 1
fi

TARGET_URL="$1"

if [[ ! "$TARGET_URL" =~ ^https?:// ]]; then
    echo '{"error": "URL inválida. Debe comenzar con http:// o https://"}' >&2
    exit 1
fi

HTML_CONTENT=$(curl -sL -m "$TIMEOUT" --max-filesize "$MAX_SIZE" -A "Mozilla/5.0 (Compatible; MCP-Bash-Extractor/1.0)" "$TARGET_URL" 2>/dev/null) || {
    echo '{"error": "Fallo al descargar la página o tiempo de espera agotado."}' >&2
    exit 1
}

if [ -z "$HTML_CONTENT" ]; then
    echo '{"error": "La página está vacía o no se pudo obtener contenido."}' >&2
    exit 1
fi

TITLE=$(printf '%s' "$HTML_CONTENT" | tr '\n' ' ' | grep -oP '(?<=<title>).*?(?=</title>)' | head -1 | sed 's/<[^>]*>//g')
TITLE=${TITLE:-"Sin título"}

LINKS_JSON=$(extract_links "$HTML_CONTENT" | jq -R -s 'split("\n") | map(select(length > 0)) | .[0:10]')

CLEAN_TEXT=$(extract_text "$HTML_CONTENT")
TRUNCATED_TEXT=$(printf '%s' "$CLEAN_TEXT" | cut -c1-500)
if [ ${#CLEAN_TEXT} -gt 500 ]; then
    TRUNCATED_TEXT="$TRUNCATED_TEXT..."
fi

jq -n \
    --arg url "$TARGET_URL" \
    --arg title "$TITLE" \
    --arg text "$TRUNCATED_TEXT" \
    --argjson links "$LINKS_JSON" \
    '{
        "content": [
            {
                "type": "text",
                "text": ("URL: " + $url + "\n" +
                         "Título: " + $title + "\n" +
                         "Enlaces encontrados (primeros 10): " + ($links | join(", ")) + "\n" +
                         "Texto (resumen): " + $text)
            }
        ]
    }'
