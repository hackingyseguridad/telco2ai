#!/bin/bash
# mcp_nmap.sh - Servidor MCP (stdio, JSON-RPC 2.0) para nmap. Sintaxis Bash 1.x
# Uso MCP:     ./mcp_nmap.sh
# Uso directo: ./mcp_nmap.sh objetivo1 [objetivo2 ... objetivo5]
# hackingyseguridad.com 2026

LC_ALL=C; export LC_ALL
PATH=$PATH:/usr/local/bin:/usr/bin:/bin; export PATH
NMAP=${NMAP:-nmap}
DIR=${NMAP_DIR:-$HOME}
set -f    # sin expansion de comodines

escanear () {
    $NMAP -Pn $1 $2 $3 $4 $5 -sVC -O --script=default,banner,vuln,vulners \
        --script-args mincvss=7 -p- --open \
        -oX resultado.xml -oG resultado.csv -oN resultado.txt
}

# Modo directo
if [ $# -gt 0 ]; then
    escanear "$1" "$2" "$3" "$4" "$5"
    exit $?
fi

cd "$DIR" || exit 1

campo () {      # valor de texto de una clave JSON
    echo "$LINEA" | sed -n 's/.*"'$1'"[ ]*:[ ]*"\([^"]*\)".*/\1/p'
}

json () {       # escapa texto para meterlo en una cadena JSON
    tr '\011' ' ' | tr -d '\001-\010\013-\037' |
    sed -e 's/\\/\\\\/g' -e 's/"/\\"/g' | awk '{ printf "%s\\n", $0 }'
}

responder () {
    echo "{\"jsonrpc\":\"2.0\",\"id\":$ID,$1}"
}

texto () {      # $1 = texto ya escapado, $2 = true/false (error)
    echo "{\"jsonrpc\":\"2.0\",\"id\":$ID,\"result\":{\"content\":[{\"type\":\"text\",\"text\":\"$1\"}],\"isError\":$2}}"
}

validar () {    # evita inyeccion de opciones y de comandos
    [ $# -ge 1 ] && [ $# -le 5 ] || return 1
    for A in "$@"; do
        case "$A" in
            -6|-T[0-5])             ;;
            -*)                     return 1 ;;
            *[!A-Za-z0-9._:/-]*)    return 1 ;;
        esac
    done
    return 0
}

# read -r conserva las barras invertidas del JSON
while IFS= read -r LINEA; do
    METODO=`campo method`
    ID=`echo "$LINEA" | sed -n 's/.*"id"[ ]*:[ ]*\([0-9][0-9]*\).*/\1/p'`
    if [ -z "$ID" ]; then
        S=`campo id`
        [ -n "$S" ] && ID="\"$S\""
    fi
    [ -z "$ID" ] && continue    # notificacion: no se responde

    case "$METODO" in
    initialize)
        VER=`campo protocolVersion`
        responder "\"result\":{\"protocolVersion\":\"${VER:-2024-11-05}\",\"capabilities\":{\"tools\":{}},\"serverInfo\":{\"name\":\"mcp-nmap\",\"version\":\"1.0\"}}"
        ;;
    ping)
        responder '"result":{}'
        ;;
    tools/list)
        responder '"result":{"tools":[{"name":"nmap_scan","description":"Escaneo nmap completo (todos los puertos, versiones, SO, scripts vuln y vulners CVSS>=7). Solo objetivos autorizados. Puede tardar muchos minutos.","inputSchema":{"type":"object","properties":{"objetivo":{"type":"string","description":"De 1 a 5 valores separados por espacio: IP, FQDN, CIDR, -6 o -T0..-T5"}},"required":["objetivo"]}}]}'
        ;;
    tools/call)
        if [ "`campo name`" != "nmap_scan" ]; then
            responder '"error":{"code":-32602,"message":"Herramienta desconocida"}'
            continue
        fi
        OBJ=`campo objetivo | sed 's/\\\\\//\//g'`
        if validar $OBJ; then
            SALIDA=`escanear $OBJ 2>&1 </dev/null`
            if [ $? -eq 0 ]; then ERR=false; else ERR=true; fi
            texto "`echo "$SALIDA" | sed -n '1,800p' | json`" $ERR
        else
            texto "Objetivo no valido" true
        fi
        ;;
    *)
        responder '"error":{"code":-32601,"message":"Metodo no soportado"}'
        ;;
    esac
done
