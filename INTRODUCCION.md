# Automatización simple con IA + Ollama + MCP + API

Demo mínima de un **agente de IA local** que gestiona equipos o servicios a partir de lenguaje natural: el usuario pregunta, un modelo de lenguaje decide qué herramienta usar, y un servidor MCP la ejecuta contra una API, SSH, Telnet, etc.

---

## 1. Objetivo y alcance

- Demostrar que con **un modelo pequeño que corre en local (sin GPU)** se puede construir un asistente de gestión de red/sistemas.
- Separar claramente tres responsabilidades: **decidir** (modelo), **orquestar** (script) y **ejecutar** (servidor MCP).
- Mantener el control: el modelo **propone**, el código **valida y ejecuta**.

**Fuera de alcance de esta demo:** autenticación multiusuario, alta disponibilidad, memoria a largo plazo.

---

## 2. Componentes

| Componente | Función | Tecnología |
|---|---|---|
| Usuario | Formula la petición en lenguaje natural | CLI / chat |
| Script Python | Orquestador y cliente MCP; mantiene el historial de mensajes | `ollama`, `mcp` |
| Ollama + Qwen3:8b | Interpreta la petición, elige la herramienta y redacta la respuesta | API `/api/chat` |
| Servidor MCP | Publica el catálogo de *tools* y las ejecuta; adapta la orden al protocolo de gestión | `FastMCP` (SDK Python de MCP) |
| API / SSH / Telnet | Sistema gestionado real (router, switch, servicio) | HTTP, SSH, Telnet… |

---

## 3. Modelo de IA

Modelo con **tool calling**, ejecutable en **CPU** y con poca memoria:

| Modelo | Peso en disco | RAM orientativa | Comando | Tool calling |
|---|---|---|---|---|
| Qwen3:8b | 5.2 GB | 8 GB | `ollama run qwen3:8b` | **Sí** |

> Los requisitos de RAM crecen con el tamaño del contexto (`num_ctx`). En CPU la respuesta puede tardar varios segundos por turno: es aceptable para una demo, no para tiempo real.

Referencia: <https://ollama.com/library/qwen3:8b>

---

## 4. ¿Qué función tiene Qwen3:8b con Tool Calling?

**Qwen es el cerebro que interpreta y decide; no ejecuta nada por sí mismo.** Solo genera texto: o una respuesta, o una petición estructurada de herramienta (`tool_call`). Quien ejecuta es siempre el script/servidor MCP.

Aporta cuatro cosas:

1. **Entender lenguaje natural.** El usuario escribe «¿cuál es el estado del router?» o «reinicia la interfaz 3» sin conocer comandos ni sintaxis de la API. Qwen traduce esa intención a una acción concreta.

2. **Elegir la herramienta y sus argumentos.** El script envía la pregunta junto con el catálogo de *tools* del servidor MCP (nombre, descripción y JSON Schema de parámetros). Qwen responde con un `tool_call` estructurado:

   ```json
   {
     "role": "assistant",
     "tool_calls": [
       { "function": { "name": "reiniciar_interfaz", "arguments": { "router": "R1", "interfaz": 3 } } }
     ]
   }
   ```

3. **Encadenar acciones.** Si una herramienta no basta, puede pedir otra tras ver el resultado (p. ej. primero `estado_interfaz`, luego `reiniciar_interfaz`). Es el bucle del agente.

4. **Explicar el resultado.** Recibe el JSON devuelto por la herramienta (mensaje con `role: "tool"`) y lo convierte en una respuesta legible: «La interfaz 3 estaba caída; la he reiniciado y ahora está activa».

**Qué NO hace:** no abre conexiones, no guarda credenciales, no ejecuta comandos, no tiene acceso a la red. Si pide una herramienta que no existe o con argumentos inválidos, el orquestador debe rechazarla.

### Modo de razonamiento (*thinking*)
Qwen3 puede razonar antes de responder. Ayuda a elegir bien la herramienta, pero añade latencia en CPU. En Ollama se controla con el parámetro `think` (`true`/`false`); para consultas simples conviene desactivarlo.

### Limitaciones de un modelo de 8B
- Puede **inventar argumentos** (un nombre de router que no existe) → validar siempre.
- Puede **elegir mal** entre herramientas de descripción parecida → descripciones claras y pocas tools.
- Con muchas tools o respuestas largas se degrada → limitar el tamaño de los resultados devueltos.

---

## 5. Workflow de la demo

El **script Python** es el orquestador: habla con Ollama (modelo Qwen3:8b) a través de su API y, cuando el modelo pide una herramienta, la ejecuta en el **servidor MCP**, que adapta la orden al protocolo de gestión (SSH, Telnet, API, …).

```text
 ┌─────────────┐
 │   Usuario   │
 └──────┬──────┘
        │ ① pregunta          ▲ ⑧ respuesta
        ▼                     │
 ┌────────────────────────────┴───┐  ② pregunta + tools  ┌──────────────────┐
 │         Script Python          │ ───────────────────▶ │      Ollama      │
 │    (orquestador + cliente MCP) │ ◀─────────────────── │  ┌────────────┐  │
 │                                │  ③ tool_call         │  │  qwen3:8b  │  │
 │                                │ ───────────────────▶ │  └────────────┘  │
 │                                │  ⑥ resultado (tool)  │                  │
 │                                │ ◀─────────────────── │                  │
 │                                │  ⑦ texto final       └──────────────────┘
 └──────┬─────────────────────────┘
        │ ④ ejecuta tool     ▲ ⑤ resultado
        ▼                    │
 ┌───────────────────────────┴────┐
 │          Servidor MCP          │
 └──────┬─────────────────────────┘
        │ petición HTTP/SSH  ▲ JSON / salida
        ▼                    │
 ┌───────────────────────────┴────┐
 │   API externa / SSH / Telnet   │
 └────────────────────────────────┘
```

Pasos:

1. El usuario formula la pregunta.
2. El script la envía a Ollama junto con el catálogo de tools (obtenido del servidor MCP con `list_tools`).
3. Qwen devuelve un `tool_call` (o directamente texto si no necesita herramientas).
4. El script **valida** el `tool_call` y lo ejecuta en el servidor MCP (`call_tool`).
5. El servidor MCP lanza la petición real y recibe el resultado.
6. El script devuelve el resultado al modelo como mensaje `tool`.
7. Qwen redacta el texto final (o pide otra herramienta: se repite 3-6).
8. El script entrega la respuesta al usuario.

### Diagrama de secuencia

```mermaid
sequenceDiagram
    autonumber
    actor U as Usuario
    participant S as Script Python (cliente MCP)
    participant O as Ollama (qwen3:8b)
    participant M as Servidor MCP
    participant A as API / SSH / Telnet

    U->>S: pregunta
    S->>M: list_tools()
    M-->>S: catálogo de tools
    S->>O: pregunta + tools

    loop mientras el modelo pida herramientas (máx. N iteraciones)
        O-->>S: tool_call
        S->>S: validar (lista blanca, argumentos, confirmación)
        S->>M: call_tool(nombre, args)
        M->>A: petición HTTP / comando SSH
        A-->>M: JSON / salida
        M-->>S: resultado
        S->>O: resultado (mensaje tool)
    end

    O-->>S: texto final
    S-->>U: respuesta
```

---

## 6. Ejemplo mínimo

### 6.1 Requisitos

```bash
ollama pull qwen3:8b
pip install ollama mcp httpx
```

### 6.2 Servidor MCP (`servidor_mcp.py`)

```python
import httpx
from mcp.server.fastmcp import FastMCP

mcp = FastMCP("gestion-red")
API = "http://192.0.2.10/api"   # dirección de ejemplo (documentación)
ROUTERS_PERMITIDOS = {"R1", "R2"}

@mcp.tool()
def estado_router(router: str) -> str:
    """Devuelve el estado general de un router (solo lectura)."""
    if router not in ROUTERS_PERMITIDOS:
        return f"Router desconocido: {router}"
    r = httpx.get(f"{API}/routers/{router}/status", timeout=10)
    return r.text

@mcp.tool()
def reiniciar_interfaz(router: str, interfaz: int) -> str:
    """Reinicia una interfaz de un router (acción que modifica el equipo)."""
    if router not in ROUTERS_PERMITIDOS or not (1 <= interfaz <= 48):
        return "Parámetros no válidos"
    r = httpx.post(f"{API}/routers/{router}/interfaces/{interfaz}/restart", timeout=10)
    return r.text

if __name__ == "__main__":
    mcp.run()   # transporte stdio
```

### 6.3 Orquestador (`orquestador.py`)

```python
import asyncio, ollama
from mcp import ClientSession, StdioServerParameters
from mcp.client.stdio import stdio_client

MODELO = "qwen3:8b"
MAX_ITER = 5
REQUIEREN_CONFIRMACION = {"reiniciar_interfaz"}

async def main():
    params = StdioServerParameters(command="python", args=["servidor_mcp.py"])
    async with stdio_client(params) as (r, w), ClientSession(r, w) as s:
        await s.initialize()
        catalogo = (await s.list_tools()).tools
        tools = [{"type": "function", "function": {
                    "name": t.name, "description": t.description,
                    "parameters": t.inputSchema}} for t in catalogo]
        validas = {t.name for t in catalogo}

        msgs = [{"role": "user", "content": input("> ")}]
        for _ in range(MAX_ITER):
            resp = ollama.chat(model=MODELO, messages=msgs, tools=tools,
                               options={"num_ctx": 8192, "temperature": 0})
            msgs.append(resp.message)
            if not resp.message.tool_calls:
                print(resp.message.content)
                return
            for call in resp.message.tool_calls:
                nombre, args = call.function.name, call.function.arguments
                if nombre not in validas:
                    salida = "Herramienta no permitida"
                elif nombre in REQUIEREN_CONFIRMACION and \
                     input(f"¿Ejecutar {nombre}{args}? [s/N] ").lower() != "s":
                    salida = "Acción cancelada por el usuario"
                else:
                    res = await s.call_tool(nombre, args)
                    salida = res.content[0].text if res.content else ""
                msgs.append({"role": "tool", "tool_name": nombre, "content": salida})
        print("Límite de iteraciones alcanzado")

asyncio.run(main())
```

---

## 7. Seguridad (imprescindible si se conecta a equipos reales)

- **El modelo no es de confianza.** Trata su salida como entrada de usuario no fiable.
- **Lista blanca de tools** y validación estricta de argumentos (tipos, rangos, destinos permitidos).
- **Mínimo privilegio:** tools de solo lectura por defecto; las de escritura, separadas y con **confirmación humana**.
- **Nada de herramientas genéricas** tipo `ejecutar_comando(cmd)` en producción: son ejecución remota de comandos delegada al modelo.
- **Credenciales solo en el servidor MCP** (variables de entorno o gestor de secretos), nunca en el prompt ni en el historial.
- **Inyección de prompt indirecta:** el contenido devuelto por la API/equipo (banners, descripciones, logs) llega al modelo y puede contener instrucciones maliciosas. Limitar y sanear los resultados.
- **Límite de iteraciones, timeouts y registro (auditoría)** de cada `tool_call` y su resultado.
- Ejecutar en red de laboratorio o con credenciales de prueba antes de tocar entornos reales.

---

## 8. Posibles ampliaciones

- Transporte MCP por HTTP (Streamable HTTP) en lugar de stdio, para servidor remoto.
- Más herramientas (inventario, backups de configuración, alertas).
- Varios agentes especializados (ver material de sistemas multiagente).
- Modelos mayores (14B/32B) si hay GPU, para mejorar la fiabilidad en la elección de tools.

---

## Referencias

- Qwen3:8b en Ollama: <https://ollama.com/library/qwen3:8b>
- Model Context Protocol: <https://modelcontextprotocol.io>
- API de Ollama (tools): <https://github.com/ollama/ollama/blob/main/docs/api.md>
- <http://www.hackingyseguridad.com/>
