

### Modelos de IA con Ollama, compatibles con CPU y poca memoria

| Modelo | -Peso- | -RAM- | Comando en Ollama | Tool Calling |
|---|---|---|---|---|
| Qwen3:1.7b * | 1.5 GB | 4 GB | `ollama run qwen3:1.7b` | - |
| phi4-mini * | 2.5 GB | 6 GB | `ollama run phi4-mini` | Sí |
| Qwen3:4b * | 2.6 GB | 6 GB | `ollama run qwen3:4b` | **Sí** |
| Qwen3:8b * | 5.2 GB | 8 GB | `ollama run qwen3:8b` | **Sí** |




### Workflow de la demo, escenario simple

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



Referencias:

https://ollama.com/library/qwen3




