### Automatización simple con IA + Ollama + MCP + API




### Modelos de IA con Ollama, compatibles con CPU y poca memoria:

| Modelo | -Peso- | -RAM- | Comando en Ollama | Tool Calling |
|---|---|---|---|---|
| Qwen3:1.7b  | 1.5 GB | 4 GB | `ollama run qwen3:1.7b` | - |
| phi4-mini  | 2.5 GB | 6 GB | `ollama run phi4-mini` | Sí |
| Qwen3:4b * | 2.6 GB | 6 GB | `ollama run qwen3:4b` | **Sí** |
| Qwen3:8b  | 5.2 GB | 8 GB | `ollama run qwen3:8b` | **Sí** |




### Workflow de la demo, escenario simple:

Script Python seria el Orquestador que da ordenes a traves de la API de Ollama(Modelo IA Qwen3:8b), al servidor MCP que conecta y  adapta las ordenes al protocoolo de gestion (SSH, Telnet, API, ... )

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

https://ollama.com/library/qwen3

#
http://www.hackingyseguridad.com/
#



