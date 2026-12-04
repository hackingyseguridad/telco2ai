#!/bin/bash
# mcp2.sh - Versión compatible con Bash 1.x
# Uso: ./mcp.sh <url>

# Sin set -euo pipefail (la opción pipefail no existe antes de bash 1.x)

MAX_SIZE=1048576
TIMEOUT=10

extract_text() {
    printf '%s' "$1" | sed -e 's/<script[^>]*>.*<\/script>//g' -e 's/<style[^>]*>.*<\/style>//g' | sed 's/<[^>]*>//g' | tr -s ' \n' ' ' | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//'
}

extract_links() {
    printf '%s' "$1" | grep -o 'href="[^"]*"' | sed 's/href="//;s/"//' | head -20
}

if [ $# -lt 1 ]; then
    echo '{"error": "Se requiere una URL como argumento."}' >&2
    exit 1
fi

TARGET_URL="$1"

# Usar case en lugar de [[ =~ ]]
case "$TARGET_URL" in
    http://*|https://*) ;;
    *) echo '{"error": "URL inválida."}' >&2; exit 1 ;;
esac

HTML_CONTENT=`curl -sL -m "$TIMEOUT" --max-filesize "$MAX_SIZE" -A "Mozilla/5.0 (Compatible; MCP-Bash-Extractor/1.0)" "$TARGET_URL" 2>/dev/null`
if [ $? -ne 0 ] || [ -z "$HTML_CONTENT" ]; then
    echo '{"error": "Fallo al descargar la página."}' >&2
    exit 1
fi

# Extraer título con sed (sin grep -P)
TITLE=`printf '%s' "$HTML_CONTENT" | tr '\n' ' ' | sed -n 's/.*<title>\(.*\)<\/title>.*/\1/p' | head -1 | sed 's/<[^>]*>//g'`
[ -z "$TITLE" ] && TITLE="Sin título"

LINKS_RAW=`extract_links "$HTML_CONTENT"`
LINKS_JSON=`printf '%s' "$LINKS_RAW" | jq -R -s 'split("\n") | map(select(length > 0)) | .[0:10]'`

CLEAN_TEXT=`extract_text "$HTML_CONTENT"`
TRUNCATED_TEXT=`printf '%s' "$CLEAN_TEXT" | cut -c1-500`
CLEAN_LEN=${#CLEAN_TEXT}
if [ "$CLEAN_LEN" -gt 500 ]; then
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
                         "Enlaces: " + ($links | join(", ")) + "\n" +
                         "Texto: " + $text)
            }
        ]
    }'
