#!/bin/bash
# MCP + RIPEstat. Uso: bash mcp_ripe.sh [IP [endpoint]]   (sin IP = servidor MCP)
# Antonio Taboada - hackingyseguridad.com 2026
set -f
C=${CURL:-curl}
TODOS="network-info prefix-overview abuse-contact-finder maxmind-geo-lite reverse-dns-ip"

ripe () {   # $1 = IP, $2 = endpoint (opcional)
    case "$1" in ""|-*|*[!0-9A-Fa-f.:/]*) echo "IP no valida"; return 1;; esac
    case "$2" in *[!a-z0-9-]*) echo "Endpoint no valido"; return 1;; esac
    for E in ${2:-$TODOS}; do
        echo "== $E"
        $C -sS -m 30 "https://stat.ripe.net/data/$E/data.json?resource=$1" 2>&1
        echo
    done
}

[ $# -gt 0 ] && { ripe "$1" "$2"; exit $?; }

val () { echo "$L" | sed -n 's/.*"'$1'" *: *"\{0,1\}\([^",}]*\).*/\1/p'; }
res () { echo "{\"jsonrpc\":\"2.0\",\"id\":$ID,\"result\":$1}"; }

while IFS= read -r L; do
    ID=`val id`
    [ -z "$ID" ] && continue
    case "$ID" in *[!0-9]*) ID="\"$ID\"";; esac
    case "`val method`" in
    initialize) res '{"protocolVersion":"2024-11-05","capabilities":{"tools":{}},"serverInfo":{"name":"ripe","version":"1.0"}}';;
    tools/list) res '{"tools":[{"name":"ripe","description":"Datos de RIPEstat de una IP: red, ASN, abuse, geolocalizacion, DNS inverso","inputSchema":{"type":"object","properties":{"ip":{"type":"string"},"endpoint":{"type":"string","description":"Opcional, p. ej. whois"}},"required":["ip"]}}]}';;
    tools/call)
        IP=`val ip | sed 's|\\\\/|/|g'`
        T=`ripe "$IP" "\`val endpoint\`" | tr '\011' ' ' | tr -d '\001-\010\013-\037' |
           sed 's/\\\\/\\\\\\\\/g; s/"/\\\\"/g' | awk '{printf "%s\\\\n", $0}'`
        res "{\"content\":[{\"type\":\"text\",\"text\":\"$T\"}]}";;
    *) res '{}';;
    esac
done
