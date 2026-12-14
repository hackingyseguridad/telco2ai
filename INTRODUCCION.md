<img style="float:left" alt="http://hackingyseguridad.com/" src="https://github.com/hackingyseguridad/telco2ai/blob/main/banner2.png">

## Automatización con Orquestador + MCP + API Ollama con modelo qwen3.8 IA en local (offline)

Demo de un **agente de IA local** para reconocimiento de sistemas y webs a partir de lenguaje natural: el usuario pide, un modelo que corre en [Ollama](https://ollama.com) decide qué herramienta usar y un script en Bash la ejecuta.



---

### 1. Objetivo y alcance

- Construir un asistente de auditoría con **un modelo abierto en local** y herramientas habituales de Kali Linux.
- Separar tres responsabilidades: **decidir** (modelo), **orquestar** (script) y **ejecutar** (herramienta).
- Mantener el control: el modelo **propone**, el código **valida y ejecuta**.
- Funcionar también en sistemas sencillos: los servidores MCP y un orquestador están escritos en shell.

**Fuera de alcance:** explotación de vulnerabilidades, autenticación multiusuario, memoria a largo plazo y varios agentes.

---

### 2. Componentes

| Fichero | Qué es | Herramienta que usa |
|---|---|---|
| [`orquestador.sh`](orquestador.sh) | Orquestador en Bash; llama a los scripts en modo directo | `curl` contra Ollama |
| [`orquestador.py`](orquestador.py) | Orquestador en Python; cliente MCP con *tool calling* | `ollama`, `mcp` |
| [`mcp2nmap.sh`](mcp2nmap.sh) | Servidor MCP: puertos, versiones, sistema operativo y vulnerabilidades | `nmap` |
| [`mcp2httpx.sh`](mcp2httpx.sh) | Servidor MCP: título, código HTTP y tecnologías | `httpx-toolkit` |
| [`mcp2whatweb.sh`](mcp2whatweb.sh) | Servidor MCP: tecnologías y plugins | `whatweb` |
| [`mcp2ripe.sh`](mcp2ripe.sh) | Servidor MCP: ASN, prefijo, contacto de abuso, geolocalización y DNS inverso | [RIPEstat](https://stat.ripe.net/) |
| [`mcp2web.sh`](mcp2web.sh) | Script de un solo uso (**no es servidor MCP**): título y texto de una página | `curl`, `jq` |




```mermaid
flowchart LR
    U["Usuario"] --> O["Orquestador<br/>(.sh o .py)"]
    O <--> L["Ollama<br/>qwen3.8:27b"]
    O --> N["mcp2nmap.sh"]
    O --> H["mcp2httpx.sh"]
    O --> W["mcp2whatweb.sh"]
    O --> R["mcp2ripe.sh"]
    O --> P["mcp2web.sh"]
```

---

### 3. Instalación en Kali Linux

```bash
git clone https://github.com/hackingyseguridad/telco2ai
cd telco2ai
sudo apt install -y nmap httpx-toolkit whatweb curl jq
```

Instalar [Ollama](https://ollama.com/download), arrancarlo y descargar el modelo:

```bash
ollama pull qwen3.8:27b     # unos 18 GB
sh testollama.sh            # comprueba servidor, modelo y capacidades
```

Solo para `orquestador.py` (Python 3.10 o superior). Kali no suele permitir `pip install` en el Python del sistema, así que se usa un entorno virtual:

```bash
sudo apt install -y python3-venv
python3 -m venv venv
./venv/bin/pip install -r requirements.txt
```

> [`instalar.sh`](instalar.sh) no es necesario para esta demo y cambia el sistema (hora, actualización completa, permisos `777`, *swap*). Revísalo antes de ejecutarlo.

---

### 4. El modelo

| Modelo | Descarga | Memoria orientativa | Comando |
|---|---|---|---|
| `qwen3.8:27b` (por defecto) | 18 GB | GPU de 24 GB, o 32 GB de RAM o memoria unificada | `ollama pull qwen3.8:27b` |
| `qwen3:8b` (equipos modestos) | Menor | Menor | `ollama pull qwen3:8b` |

Para cambiar de modelo: `MODELO=qwen3:8b bash orquestador.sh "..."`. Un modelo pequeño se equivoca más al elegir herramienta y argumentos.

**El modelo no ejecuta nada.** Solo genera texto: la orden que propone o el resumen final. No abre conexiones ni lanza comandos.

---

### 5. Los scripts MCP

Cada `mcp2*.sh` (salvo `mcp2web.sh`) tiene **dos modos**.

#### 5.1 Modo directo

```bash
bash mcp2nmap.sh 192.168.1.10                  # hasta 5 argumentos
bash mcp2httpx.sh https://www.ejemplo.com
bash mcp2whatweb.sh www.ejemplo.com
bash mcp2ripe.sh 140.78.90.50                  # cinco consultas
bash mcp2ripe.sh 140.78.90.50 network-info     # una sola
sh   mcp2web.sh https://www.ejemplo.com        # exige http:// o https://
```

Comando de `nmap` que ejecuta `mcp2nmap.sh`:

```bash
nmap -Pn <objetivos> -sVC -O --script=default,banner,vuln,vulners --script-args mincvss=7 --open \
     -oX resultado.xml -oG resultado.csv -oN resultado.txt
```

- Analiza los puertos por defecto de `nmap`; para todos, añade `-p-` en el script.
- `-O` necesita **root**.
- `resultado.csv` usa el formato *grepable* de `nmap`, no es un CSV real.
- En modo directo **no valida** los argumentos; en modo MCP sí.

#### 5.2 Modo MCP (stdio, JSON-RPC 2.0)

Sin argumentos, el script lee peticiones JSON, una por línea, y responde por la salida estándar.

```bash
printf '%s\n' \
  '{"jsonrpc":"2.0","id":1,"method":"tools/list"}' \
  '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"ripe","arguments":{"ip":"140.78.90.50","endpoint":"network-info"}}}' \
  | bash mcp2ripe.sh
```

| Script | Herramienta | Argumentos |
|---|---|---|
| `mcp2nmap.sh` | `nmap_scan` | `objetivo`: de 1 a 5 valores (IP, FQDN, CIDR, `-6`, `-T0`..`-T5`) |
| `mcp2httpx.sh` | `httpx` | `url` |
| `mcp2whatweb.sh` | `whatweb` | `url` |
| `mcp2ripe.sh` | `ripe` | `ip`; `endpoint` (opcional) |

Para usarlos desde un cliente MCP, por ejemplo Claude Code:

```bash
claude mcp add ripe    -- bash "$PWD/mcp2ripe.sh"
claude mcp add whatweb -- bash "$PWD/mcp2whatweb.sh"
claude mcp add httpx   -- bash "$PWD/mcp2httpx.sh"
claude mcp add nmap    -- bash "$PWD/mcp2nmap.sh"
```

Son implementaciones **mínimas** del protocolo: usan el intercambio `initialize` y no la especificación sin estado [2026-07-28](https://blog.modelcontextprotocol.io/posts/2026-07-28/). El cliente del SDK de Python 2.x conecta con ellas; otros clientes conviene probarlos.

---

### 6. Orquestador en Bash (`orquestador.sh`)

```bash
bash orquestador.sh "analiza www.ejemplo.com con whatweb y httpx"
bash orquestador.sh          # sin argumentos, pregunta
```

No usa *tool calling* ni el protocolo MCP: pide al modelo **una línea** (`herramienta objetivo`) y ejecuta el script en modo directo.

```mermaid
sequenceDiagram
    autonumber
    actor U as Usuario
    participant S as orquestador.sh
    participant O as Ollama
    participant T as mcp2*.sh

    U->>S: petición
    loop máximo 5 pasos
        S->>O: petición + resultados anteriores
        O-->>S: "herramienta objetivo" o "fin"
        S->>S: validar y, si toca, pedir confirmación
        S->>T: ejecución en modo directo
        T-->>S: resultado
    end
    S->>O: petición + resultados
    O-->>S: resumen
    S-->>U: resumen
```

Controles que aplica el código:

- Solo las herramientas `nmap`, `httpx`, `whatweb`, `ripe` y `web`.
- El objetivo admite un juego reducido de caracteres, no puede empezar por `-` ni ser un fichero local.
- Pide confirmación **siempre** para `nmap`, y para cualquier objetivo que no figure en la petición (por ejemplo, una IP descubierta durante el análisis).
- Para si el modelo repite una orden, y como máximo tras 5 pasos.
- Devuelve al modelo hasta 3000 bytes de cada resultado.
- Anota las ejecuciones en `auditoria.log`.

Forma de la salida (orientativa: los datos dependen del objetivo y el resumen del modelo):

```text
[herramienta] whatweb www.ejemplo.com
http://www.ejemplo.com [200 OK] ... HTTPServer[...], IP[...], Title[...]
[herramienta] ripe 192.0.2.10
Ejecutar ripe sobre 192.0.2.10 ? [s/N] s
== network-info
{ ... }

[resumen]
...
```

---

### 7. Orquestador en Python (`orquestador.py`)

```bash
./venv/bin/python orquestador.py "analiza www.ejemplo.com con httpx y whatweb"
```

Arranca los cuatro servidores MCP, obtiene su catálogo (`list_tools`), lo entrega al modelo y ejecuta cada `tool_call` con `call_tool`. `mcp2web.sh` lo ejecuta directamente, tras validar la URL.

| Variable | Por defecto | Efecto |
|---|---|---|
| `MODELO` | `qwen3.8:27b` | Modelo de Ollama |
| `THINK` | `0` | `1` activa el razonamiento (más lento) |
| `NUM_CTX` | `16384` | Contexto del modelo |
| `MAX_SALIDA` | `6000` | Caracteres de cada resultado que recibe el modelo |
| `NMAP_TIMEOUT` | `3600` | Segundos de espera para `nmap` |
| `AUDITORIA` | `auditoria.jsonl` | Registro, una línea JSON por evento |

`OLLAMA_HOST`, `NMAP`, `NMAP_DIR`, `HTTPX`, `WHATWEB` y `CURL` también se respetan.

---

### 8. Cuál usar

| | `orquestador.sh` | `orquestador.py` |
|---|---|---|
| Dependencias | Bash, `curl` y utilidades básicas | Python, `ollama`, `mcp` |
| Protocolo MCP | No (modo directo) | Sí |
| Elección de herramienta | Una línea de texto | *Tool calling* nativo |
| Confirmación humana | `nmap` y objetivos no indicados | Solo `nmap_scan` |
| Registro | `auditoria.log` (ejecuciones) | `auditoria.jsonl` (todos los eventos) |
| Cuándo | Sistemas antiguos o mínimos | Auditoría detallada y ampliación por MCP |

---

### 9. Seguridad

- **El modelo no es de confianza:** su propuesta se trata como entrada de usuario.
- **Inyección de instrucciones:** títulos, cabeceras, banners y textos de una web llegan al modelo y pueden intentar manipularlo. En `orquestador.py`, `web`, `httpx` y `whatweb` no piden confirmación y podrían dirigirse a direcciones internas; con webs no fiables, añádelos a `REQUIEREN_CONFIRMACION`.
- **Root:** evita ejecutar todo como root. Si necesitas `-O`, hazlo en una máquina de auditoría dedicada.
- **Datos:** los resultados y los registros describen la infraestructura analizada; protégelos y no los subas al repositorio.
- **RIPEstat es un servicio externo:** la IP consultada sale de tu red.
- **Ficheros de resultados:** `nmap` sobrescribe `resultado.*` en cada escaneo.

---

<img style="float:left" alt="http://hackingyseguridad.com/" src="https://github.com/hackingyseguridad/telco2ai/blob/main/flujo.png">



### 10. Problemas frecuentes

| Síntoma | Causa y solución |
|---|---|
| `ModuleNotFoundError: No module named 'ollama'` | Se usó el Python del sistema: ejecuta `./venv/bin/python orquestador.py` |
| `ERROR de Ollama` | Comprueba que está en marcha y el modelo descargado: `ollama list` |
| `no address for ...` | El nombre no resuelve: revisa la ortografía y el DNS |
| `403 Forbidden` con `HTTPServer[cloudflare]` | Un WAF bloquea la petición; si la web es tuya, permite tu IP |
| `httpx` no reconoce las opciones | Es el `httpx` de Python: instala `httpx-toolkit` |
| `TCP/IP fingerprinting (for OS scan) requires root privileges` | Ejecuta con `sudo` o quita `-O` |
| `jq: not found` | `sudo apt install jq` (lo usa `mcp2web.sh`) |
| Respuestas de MCP rotas | Ejecuta con `bash`, no con `sh` |

---

### 11. Posibles ampliaciones

- Nuevas herramientas como scripts MCP (DNS, TLS, listas negras).
- Transporte MCP por HTTP (Streamable HTTP) con autenticación.
- Lista blanca de objetivos autorizados comprobada por el orquestador.
- Varios agentes especializados (ver el [README](README.md)).
- Evaluaciones automáticas: peticiones con la herramienta esperada, para comparar modelos.

---

## Referencias

- [IA en local offline. privacidad, sin conexion a internet](https://github.com/hackingyseguridad/ialocal)
- [Ollama: *tool calling*](https://docs.ollama.com/capabilities/tool-calling)
- [qwen3.8:27b en Ollama](https://ollama.com/library/qwen3.8:27b)
- [MCP Model Context Protocol](https://modelcontextprotocol.io)
- [RIPEstat Data API](https://stat.ripe.net/docs/data-api/ripestat-data-api)
- [hackingyseguridad.com](http://www.hackingyseguridad.com/)
