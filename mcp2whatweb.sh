#!/bin/bash
# MCP + WhatWeb. Uso: bash mcp_whatweb.sh [url]   (sin url = servidor MCP)
# hackingyseguridad.com 2026

set -f
W=${WHATWEB:-whatweb}

ww () {   # rechaza opciones, caracteres raros y ficheros locales
    case "$1" in ""|-*|*[!A-Za-z0-9._:/?=%-]*) echo "Objetivo no valido"; return 1;; esac
    [ -e "$1" ] && { echo "Objetivo no valido"; return 1; }
    $W --color=never "$1" 2>&1 </dev/null
}

[ $# -gt 0 ] && { ww "$1"; exit $?; }

val () { echo "$L" | sed -n 's/.*"'$1'" *: *"\{0,1\}\([^",}]*\).*/\1/p'; }
res () { echo "{\"jsonrpc\":\"2.0\",\"id\":$ID,\"result\":$1}"; }

while IFS= read -r L; do
    ID=`val id`
    [ -z "$ID" ] && continue
    case "$ID" in *[!0-9]*) ID="\"$ID\"";; esac
    case "`val method`" in
    initialize) res '{"protocolVersion":"2024-11-05","capabilities":{"tools":{}},"serverInfo":{"name":"whatweb","version":"1.0"}}';;
    tools/list) res '{"tools":[{"name":"whatweb","description":"Tecnologias de un portal web autorizado","inputSchema":{"type":"object","properties":{"url":{"type":"string"}},"required":["url"]}}]}';;
    tools/call)
        U=`val url | sed 's|\\\\/|/|g'`
        T=`ww "$U" | tr '\011' ' ' | tr -d '\001-\010\013-\037' |
           sed 's/\\\\/\\\\\\\\/g; s/"/\\\\"/g' | awk '{printf "%s\\\\n", $0}'`
        res "{\"content\":[{\"type\":\"text\",\"text\":\"$T\"}]}";;
    *) res '{}';;
    esac
done
