#!/bin/sh
# mcp.sh - Extrae título y texto de una web. Uso: sh mcp.sh <url>
# Requiere: curl y jq

case "${1:-}" in
    http://*|https://*) ;;
    *) echo "Uso: sh mcp.sh http://sitio" >&2; exit 1 ;;
esac

HTML=$(curl -sfL -m 10 "$1") || { echo "Error al descargar $1" >&2; exit 1; }
# Las páginas en ISO-8859-1 (como google.es) se pasan a UTF-8
printf '%s' "$HTML" | iconv -f UTF-8 -t UTF-8 >/dev/null 2>&1 ||
    HTML=$(printf '%s' "$HTML" | iconv -f ISO-8859-1 -t UTF-8)
HTML=$(printf '%s' "$HTML" | tr '\r\n' '  ')

TITULO=$(printf '%s' "$HTML" | sed -n 's/.*<title[^>]*>\([^<]*\)<\/title>.*/\1/Ip')
# Parte por cada </script> y </style> para borrar solo esos bloques
TEXTO=$(printf '%s' "$HTML" |
    sed 's/<\/script>/\n/Ig' | sed 's/<script.*//I' | tr '\n' ' ' |
    sed 's/<\/style>/\n/Ig' | sed 's/<style.*//I' | tr '\n' ' ' |
    sed 's/<[^>]*>/ /g; s/&nbsp;/ /g' | tr -s ' ' | cut -c1-500)

jq -n --arg t "URL: $1
Título: $TITULO
Texto: $TEXTO" '{content: [{type: "text", text: $t}]}'

