### Automatización simple con IA + Ollama + MCP + API




### Modelos de IA con Ollama, compatible con CPU, tool calling y poca memoria:

| Modelo | -Peso- | -RAM- | Comando en Ollama | Tool Calling |
|---|---|---|---|---|
| Qwen3:8b * | 5.2 GB | 8 GB | `ollama run qwen3:8b` | **Sí** |




### Workflow de la demo, escenario simple:

Script Python seria el Orquestador que da ordenes a traves de la API de Ollama(Modelo IA Qwen3:8b), al servidor MCP que conecta y  adapta las ordenes al protocoolo de gestion (SSH, Telnet, API, ... )

Qwen es el cerebro que interpreta y decide; no ejecuta nada por sí mismo. Concretamente aporta tres cosas:

1. Entender lenguaje natural. El usuario escribe algo como "¿cuál es el estado del router?" o "reinicia la interfaz 3" sin saber comandos ni sintaxis de la API. Qwen traduce esa intención a una acción concreta.

2. Elegir la herramienta y sus argumentos (tool calling). El script le envía la pregunta junto con el catálogo de tools que ofrece el servidor MCP. Qwen responde con un tool_call estructurado

```text

 ┌─────────────┐
 │   Usuario   │
 └──────┬──────┘
        │ ① pregunta          ▲ ⑦ respuesta
        ▼                     │
 ┌────────────────────────────┴───┐  ② pregunta + tools  ┌──────────────────┐
 │         Script Python          │ ───────────────────▶ │      Ollama      │
 │    (orquestador + cliente MCP) │ ◀─────────────────── │  ┌────────────┐  │
 │                                │  ③ tool_call         │  │  qwen3:4b  │  │
 │                                │  ⑥ texto final       │  └────────────┘  │
 └──────┬─────────────────────────┘                      └──────────────────┘
        │ ④ ejecuta tool     ▲ ⑤ resultado
        ▼                    │  (vuelve al modelo)
 ┌───────────────────────────┴────┐
 │          Servidor MCP          │
 └──────┬─────────────────────────┘
        │ petición HTTP      ▲ JSON
        ▼                    │
 ┌───────────────────────────┴────┐
 │          API externa           │
 └────────────────────────────────┘

```

### Proceso: 

```mermaid
sequenceDiagram
    autonumber
    actor U as Usuario
    participant S as Script Python (cliente MCP)
    participant O as Ollama (qwen3:4b)
    participant M as Servidor MCP
    participant A as API, telnet , ssh gestion, 
    U->>S: pregunta
    S->>O: pregunta + tools
    O-->>S: tool_call
    S->>M: ejecuta tool
    M->>A: petición HTTP
    A-->>M: JSON
    M-->>S: resultado
    S->>O: resultado (mensaje tool)
    O-->>S: texto final
    S-->>U: respuesta
```




Referencias:

https://ollama.com/library/qwen3:8b

#
http://www.hackingyseguridad.com/
#



