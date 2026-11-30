---
title: "[IA] Sistemas multiagente en una Telco"
subtitle: "Arquitecturas, integración, seguridad y aplicaciones"
author: "Antonio Taboada (@antonio_taboada) · hackingyseguridad.com"
date: 2026-11-30
license: GPL-3.0
lang: es-ES
tags: [ia, agentes, multiagente, telco, noc, soc, mcp, a2a, ollama, ciberseguridad]
---

# [IA] Sistemas multiagente en una Telco

**Arquitecturas, integración, seguridad y aplicaciones**

La inteligencia artificial está evolucionando desde los asistentes LLM hacia sistemas capaces de **planificar, tomar decisiones, utilizar herramientas y ejecutar tareas** con un grado creciente de autonomía. Este material explica cómo **diseñar, integrar, desplegar y securizar** estas arquitecturas en una operadora de telecomunicaciones, **diferenciando las capacidades reales de las expectativas**.

La diferencia fundamental: en lugar de un único asistente que responde preguntas, tenemos un **conjunto de agentes especializados** que trabajan coordinados, consultan sistemas corporativos y pueden ejecutar acciones, con **permisos controlados y autorización humana para lo crítico**.

> Estado de protocolos, productos, vulnerabilidades y normativa revisado a 30 de noviembre de 2026. Es un campo que cambia rápido: verifica versiones antes de usarlo.

---

## Índice

| Nº | Bloque | Contenido |
|---:|---|---|
| 1 | [Evolución de la IA](#1-evolución-de-la-ia) | Chatbots, copilotos, asistentes, agentes y sistemas multiagente |
| 2 | [Anatomía de un agente](#2-anatomía-de-un-agente) | LLM, memoria, razonamiento, planificación, herramientas y ejecución |
| 3 | [Arquitecturas multiagente](#3-arquitecturas-multiagente) | Jerárquicas, centralizadas, distribuidas y colaborativas |
| 4 | [Orquestación de agentes](#4-orquestación-de-agentes) | Coordinación, delegación, supervisión y decisión |
| 5 | [Protocolos de integración](#5-protocolos-de-integración) | API REST, MCP y A2A |
| 6 | [Plataformas y tecnologías](#6-plataformas-y-tecnologías) | LangGraph, CrewAI, Microsoft Agent Framework y Ollama |
| 7 | [Aplicaciones en una Telco](#7-aplicaciones-en-una-telco) | NOC, SOC, diagnóstico, incidencias, inventario y cumplimiento |
| 8 | [Arquitectura y despliegue](#8-arquitectura-y-despliegue) | Cloud, on-premise, híbrido e integración corporativa |
| 9 | [Seguridad y gobernanza](#9-seguridad-y-gobernanza) | Identidad, permisos, confianza, aislamiento, auditoría y supervisión |
| 10 | [Demostración práctica](#10-demostración-práctica) | Agentes colaborando ante una incidencia de red, en local |
| 11 | [Limitaciones y futuro](#11-limitaciones-y-futuro) | Fiabilidad, costes, latencia, escalabilidad y autonomía real |

---

## 1. Evolución de la IA

```text
 CHATBOT ──► ASISTENTE ──► COPILOTO ──► AGENTE ──► SISTEMA MULTIAGENTE
 (reglas)    (LLM)         (LLM en la   (LLM +      (varios agentes
                            herramienta) bucle +     coordinados)
                                         acciones)
 ───────────────── más autonomía = más valor potencial y más riesgo ─────►
```

| Etapa | Qué hace | Quién decide | Ejemplo en una Telco | Riesgo dominante |
|---|---|---|---|---|
| **Chatbot** | Sigue árboles de diálogo o intenciones | Reglas | Consulta de factura | Frustración del cliente |
| **Asistente LLM** | Responde y redacta en lenguaje natural | La persona | Resumir un procedimiento | Alucinación |
| **Copiloto** | Sugiere dentro de una herramienta de trabajo | La persona | Proponer un comando al técnico | Exceso de confianza |
| **Agente** | Planifica, llama herramientas y observa resultados | El agente, dentro de límites | Diagnosticar una alarma | Acción errónea o abuso de herramientas |
| **Multiagente** | Reparte el problema entre especialistas | Orquestador, políticas y personas | Resolver una caída de servicio | Errores en cascada y confianza entre agentes |

Las fronteras comerciales son difusas. Una prueba práctica: **si no elige qué herramienta usar ni reacciona a su resultado, no es un agente**; es un asistente o un flujo automatizado.

### Capacidades reales frente a expectativas

| Expectativa | Realidad hoy |
|---|---|
| «La red se arregla sola» | Bucle cerrado viable en **casos acotados** y bien instrumentados, no en toda la red |
| «El agente entiende nuestra red» | Solo conoce lo que le llega por contexto y herramientas: un inventario desactualizado produce diagnósticos erróneos |
| «Más agentes, mejor resultado» | Más agentes suponen más tokens, latencia, puntos de fallo y superficie de ataque |
| «El modelo explica por qué decidió» | La explicación generada no es una traza fiable: audita datos, llamadas y decisiones |
| «Con un buen prompt es seguro» | Un prompt no es un control de seguridad. Los límites se imponen en código, identidad y red |
| «Sustituye al NOC» | Reduce trabajo repetitivo; la responsabilidad y las decisiones críticas siguen siendo humanas |

---

## 2. Anatomía de un agente

```text
                    ┌──────────────────────── AGENTE ─────────────────────────┐
   Objetivo /       │  ┌──────────────┐   ┌─────────────────────────────┐     │
   evento  ───────► │  │ INSTRUCCIONES│──►│            LLM              │     │
                    │  │ rol y límites│   │ razonamiento + planificación│     │
                    │  └──────────────┘   └──────┬───────────────▲──────┘     │
                    │  ┌──────────────┐          │ decide        │ observa    │
                    │  │   MEMORIA    │◄─────────┤               │            │
                    │  │ corta / larga│          ▼               │            │
                    │  └──────────────┘   ┌──────────────┐  ┌────┴───────┐    │
                    │                     │ GUARDARRAÍLES│─►│HERRAMIENTAS│────┼──► APIs, CLI,
                    │                     │ y políticas  │  │ (ejecución)│    │    BBDD, MCP
                    │                     └──────────────┘  └────────────┘    │
                    └─────────────────────────────────────────────────────────┘
```

| Componente | Función | Decisiones de diseño | Fallo típico |
|---|---|---|---|
| **LLM** | Interpreta y genera | Tamaño, local o nube, ventana de contexto | Alucinaciones, formato inválido |
| **Instrucciones** | Rol, objetivo y restricciones | Breves, versionadas, probadas | Ambigüedad |
| **Memoria de trabajo** | Contexto de la incidencia en curso | Qué entra y qué se resume | Saturación y truncado silencioso |
| **Memoria persistente** | Casos previos, RAG, procedimientos | Procedencia, caducidad, permisos | Envenenamiento |
| **Razonamiento y planificación** | Descompone el objetivo (ReAct, plan-and-execute, reflexión) | Plan libre o plantilla fija | Bucles sin fin |
| **Herramientas** | Consultan y actúan | Esquemas estrictos, mínimo privilegio | Parámetros peligrosos |
| **Ejecución** | Aplica la acción y verifica | Simulación previa, idempotencia, reversión | Cambios sin vuelta atrás |

El bucle básico, siempre **con límites**:

```text
mientras no esté resuelto y queden pasos, tiempo y presupuesto:
    pensar   → elegir el siguiente paso
    validar  → ¿lo permite la política?  (código, no el LLM)
    actuar   → llamar a la herramienta
    observar → incorporar el resultado como DATO NO FIABLE
si no se resuelve: escalar a una persona con todo el contexto
```

**Regla de diseño:** lo que se pueda calcular de forma determinista (sumar clientes, consultar una topología, aplicar un umbral) **no se delega al LLM**.

---

## 3. Arquitecturas multiagente

```text
 CENTRALIZADA              JERÁRQUICA                    DISTRIBUIDA            COLABORATIVA (pizarra)

      [ORQ]                    [ORQ]                    [A] ◄────► [B]           [A]   [B]
     /  |  \                  /     \                    ▲ \      / ▲              \   /
   [A] [B] [C]          [Sup.NOC]  [Sup.SOC]             │   \  /   │           [ PIZARRA ]
                          /   \        \                 ▼   /  \   ▼              /   \
                       [Red] [IP]    [Amenazas]         [C] ◄────► [D]           [C]   [D]
```

| Patrón | Funcionamiento | Ventajas | Inconvenientes | Cuándo usarlo |
|---|---|---|---|---|
| **Centralizado** | Un orquestador reparte y consolida | Trazabilidad y control | Cuello de botella y punto único de fallo | **Punto de partida recomendado** |
| **Jerárquico** | Supervisores por dominio | Escala por equipos y aísla permisos | Más latencia, contexto perdido entre niveles | NOC, SOC e IT con responsables distintos |
| **Distribuido** | Los agentes negocian entre pares | Resiliencia y autonomía de dominio | Difícil de depurar y gobernar | Entre dominios o proveedores, con A2A |
| **Colaborativo** | Comparten un estado o pizarra | Correlación rica | Contaminación del contexto compartido | Investigación de incidentes complejos |

Patrones de flujo combinables:

| Flujo | Descripción | Ejemplo |
|---|---|---|
| Secuencial | La salida de uno alimenta al siguiente | Alarma → diagnóstico → ticket |
| Paralelo (*fan-out / fan-in*) | Varios analizan a la vez | Red, seguridad e inventario |
| Enrutado | Se elige el especialista según el caso | Clasificación de tickets |
| Evaluador-optimizador | Un agente revisa al otro | Validar una propuesta de cambio |
| Relevo (*handoff*) | Un agente cede la conversación | Soporte N1 → N2 |

**Antes de construir un multiagente**, pregunta: ¿basta con un script? ¿Con un solo agente y tres herramientas? Separa agentes cuando haya **permisos distintos, conocimientos distintos, equipos responsables distintos o trabajo paralelizable**.

---

## 4. Orquestación de agentes

El orquestador **recibe la incidencia, planifica, delega, supervisa, correlaciona y propone**.

```text
 RECIBIDA ─► CLASIFICADA ─► EN ANÁLISIS ─► CORRELADA ─► PROPUESTA
                                                             │
             ┌───────────────────────┬───────────────────────┤
             │ sin pruebas           │ riesgo bajo           │ riesgo alto o crítico
             ▼                       │                       ▼
          ESCALADA ◄──── rechazada ──┼──────────────  APROBACIÓN HUMANA
             ▲                       │                       │ aprobada
             │                       ▼                       │
             │                   EJECUTADA ◄─────────────────┘
             │                       │
             │                       ▼
             │                  VERIFICACIÓN ── correcta ──► CERRADA
             │                       │ falla
             └───── REVERSIÓN ◄──────┘
```

### Contrato de delegación

Cada tarea delegada debe ser estructurada y verificable:

```json
{
  "tarea_id": "INC-DEMO-001/red",
  "objetivo": "Determinar la causa probable de la pérdida de BGP",
  "contexto": {"equipo": "AGG-DEMO-02", "ventana": "07:30-08:00"},
  "herramientas_permitidas": ["leer_alarmas", "leer_logs"],
  "limites": {"max_pasos": 6, "timeout_s": 90, "max_tokens": 8000},
  "salida": {"conclusion": "string", "evidencias": ["id"], "confianza": "alta|media|baja"}
}
```

### Quién orquesta

| Opción | Descripción | Recomendación |
|---|---|---|
| **Determinista** (grafo o BPM) | El plan está en código | Procesos regulados y repetitivos |
| **LLM planificador** | El modelo decide los pasos | Investigación abierta, con herramientas de solo lectura |
| **Híbrida** | Esqueleto fijo con decisiones LLM en nodos concretos | **La más adecuada para una Telco** |

### Reglas de decisión

- **Confianza:** no basta la que declara el modelo; exige evidencias citadas y comprobables.
- **Conflictos:** si dos agentes discrepan, se escala. No decide la «mayoría» de agentes que comparten modelo y datos.
- **Parada:** máximo de pasos, tiempo y coste; detección de bucles y *circuit breaker* por herramienta.
- **Idempotencia:** reintentar no debe duplicar tickets ni repetir cambios.
- **Degradación:** si falla la IA, el procedimiento manual sigue disponible.

---

## 5. Protocolos de integración

| | **API REST** | **MCP** (Model Context Protocol) | **A2A** (Agent2Agent) |
|---|---|---|---|
| Conecta | Aplicación ↔ servicio | Aplicación de IA ↔ herramientas y datos | Agente ↔ agente |
| Descubrimiento | OpenAPI (si se publica) | `tools/list`, `resources/list`, `prompts/list` | *Agent Card* en `/.well-known/agent-card.json` |
| Transporte | HTTP | JSON-RPC 2.0 sobre stdio o HTTP *streamable* | JSON-RPC, gRPC o HTTP+JSON |
| Unidad de trabajo | Petición | Llamada a herramienta (tareas largas como extensión) | Mensaje y tarea con ciclo de vida |
| Versión de referencia | Según cada API | Especificación `2026-07-28` | 1.0 |
| Uso en la Telco | OSS/BSS existentes | Exponer inventario, alarmas o ITSM a agentes | Hablar con agentes de otro dominio o proveedor |

**Son complementarios, no competidores:**

```text
 Orquestador ──A2A──► Agente de red del proveedor X
      │                      │
      │ MCP                  │ MCP
      ▼                      ▼
 Servidor MCP ITSM     Servidor MCP NMS
      │                      │
      │ REST (TMF621)        │ NETCONF / gNMI / REST
      ▼                      ▼
 Gestor de tickets      Equipos de red
```

### 5.1 API REST

Es la base ya existente. En telecomunicaciones conviene apoyarse en las **Open APIs de TM Forum**:

| API | Función |
|---|---|
| TMF621 | Gestión de tickets (*Trouble Ticket*) |
| TMF642 | Gestión de alarmas |
| TMF638 | Inventario de servicios |
| TMF639 | Inventario de recursos |
| TMF656 | Gestión de problemas de servicio |

Hacia la red: NETCONF (RFC 6241), RESTCONF (RFC 8040) y gNMI, siempre tras una capa de automatización que valide los cambios.

### 5.2 MCP

La revisión `2026-07-28` convierte el núcleo del protocolo en **sin estado**: desaparecen el saludo `initialize` y la cabecera `Mcp-Session-Id`, cada petición se describe a sí misma y las cabeceras `Mcp-Method` y `Mcp-Name` permiten **filtrar y autorizar en la pasarela**. Además, endurece la autorización OAuth y declara obsoletos *Roots*, *Sampling*, *Logging* y el transporte HTTP+SSE.

```http
POST /mcp HTTP/1.1
Host: mcp-inventario.ejemplo.internal
Authorization: Bearer <token de corta duración>
Content-Type: application/json
Accept: application/json, text/event-stream
MCP-Protocol-Version: 2026-07-28
Mcp-Method: tools/call
Mcp-Name: impacto_equipo

{"jsonrpc":"2.0","id":1,"method":"tools/call",
 "params":{"name":"impacto_equipo","arguments":{"equipo":"AGG-DEMO-02"},
  "_meta":{"io.modelcontextprotocol/protocolVersion":"2026-07-28",
           "io.modelcontextprotocol/clientInfo":{"name":"noc-demo","version":"1.0"},
           "io.modelcontextprotocol/clientCapabilities":{}}}}
```

Servidor mínimo de solo lectura (fichero [`mcp_inventario.py`](mcp_inventario.py), SDK de Python 2.x):

```python
from typing import Any

from mcp.server import MCPServer
from mcp.server.mcpserver.exceptions import ToolError

mcp = MCPServer("inventario-demo")
INVENTARIO = {"AGG-DEMO-02": {"olt": ["OLT-DEMO-11", "OLT-DEMO-12", "OLT-DEMO-13"], "clientes": 20000}}

@mcp.tool()
def impacto_equipo(equipo: str) -> dict[str, Any]:
    """Solo lectura: OLT dependientes y clientes afectados por un equipo."""
    if equipo not in INVENTARIO:
        raise ToolError("equipo desconocido")
    return INVENTARIO[equipo]

if __name__ == "__main__":
    mcp.run()  # transporte stdio: no abre puertos
```

### 5.3 A2A

Proyecto de la Linux Foundation. Cada agente publica una *Agent Card* con sus capacidades, interfaces y requisitos de autenticación; en la versión 1.0 la tarjeta puede ir **firmada (JWS)**.

```json
{
  "name": "agente-red-demo",
  "description": "Diagnóstico de red en solo lectura",
  "version": "1.0.0",
  "supportedInterfaces": [
    {"url": "https://agente-red.ejemplo.internal/a2a", "protocolBinding": "JSONRPC", "protocolVersion": "1.0"}
  ],
  "capabilities": {"streaming": true},
  "defaultInputModes": ["text/plain"],
  "defaultOutputModes": ["application/json"],
  "skills": [
    {"id": "diagnostico-bgp", "name": "Diagnóstico BGP", "description": "Analiza caídas de vecindad BGP", "tags": ["red", "bgp"]}
  ]
}
```

```json
{"jsonrpc": "2.0", "id": "1", "method": "SendMessage",
 "params": {"message": {"messageId": "m-001", "role": "ROLE_USER",
   "parts": [{"text": "Analiza la caída BGP en AGG-DEMO-02 entre 07:30 y 08:00"}]}}}
```

El cliente debe enviar la cabecera `A2A-Version: 1.0`. Fragmentos ilustrativos: para producción, valida contra la especificación y usa los SDK oficiales.

> **Ojo:** MCP y A2A estandarizan la comunicación, **no garantizan que el interlocutor sea honesto** ni que su respuesta sea correcta.

---

## 6. Plataformas y tecnologías

| Tecnología | Enfoque | Puntos fuertes | A vigilar | Encaje en la Telco |
|---|---|---|---|---|
| **LangGraph** | Grafo con estado | Control explícito, persistencia, pausas para aprobación humana | Curva de aprendizaje | Procesos NOC/SOC auditables |
| **CrewAI** | Agentes por roles (*Crews*) y flujos (*Flows*) | Prototipado rápido, soporte MCP y A2A | Consumo de tokens y control fino en modo autónomo | Pruebas de concepto, informes |
| **Microsoft Agent Framework** | SDK para .NET y Python (1.0 desde abril de 2026), sucesor de Semantic Kernel y AutoGen | Flujos en grafo, MCP, A2A, varios proveedores, incluido Ollama | Comprobar qué funciones siguen en vista previa | Entornos corporativos Microsoft |
| **Ollama** | Ejecución local de modelos | Sencillo, datos en casa, API HTTP con salida estructurada | Sin autenticación por defecto en la API local; rendimiento limitado por hardware | Laboratorio y prototipos on-premise |
| **vLLM** u otro servidor de inferencia | Inferencia de alto rendimiento | Concurrencia y *batching* | Operación más compleja | Producción on-premise |

**Ollama no es un framework de agentes**: sirve el modelo. La lógica del agente la pone tu código o el framework.

### Criterios de selección

1. ¿Se puede **pausar, aprobar, reanudar y reproducir** una ejecución?
2. ¿Emite trazas estándar (OpenTelemetry)?
3. ¿Permite cambiar de modelo sin reescribir la lógica?
4. ¿Cómo gestiona identidades y secretos de cada herramienta?
5. ¿Licencia, soporte, ritmo de cambios y dependencias aceptables?

### Modelos locales (orientativo)

| Perfil | Ejemplo en Ollama | Memoria aproximada | Uso |
|---|---|---|---|
| Ligero | `qwen3:4b` | 8 GB | Clasificación y pruebas |
| Medio | `qwen3:8b`, `llama3.1:8b` | 16 GB | Demo de este repositorio |
| Alto | `gpt-oss:20b` | 16-32 GB (GPU recomendable) | Razonamiento más exigente |

Las cifras dependen de la cuantización y del contexto. Elige el modelo **evaluándolo con incidencias propias**, no solo por clasificaciones públicas. Revisa también su licencia.

---

## 7. Aplicaciones en una Telco

| Área | Agentes | Sistemas que consultan | Autonomía inicial recomendada | KPI |
|---|---|---|---|---|
| **NOC** | Correlación de alarmas, causa raíz | NMS, EMS, syslog, telemetría | Recomendar | MTTD, MTTR, ruido de alarmas |
| **SOC** | Triaje, enriquecimiento, caza de amenazas | SIEM, EDR, NetFlow, CTI | Recomendar; contener solo con aprobación | Falsos positivos, tiempo de triaje |
| **Diagnóstico de red** | FTTH, IP/MPLS, RAN, core 5G | OSS, topología, pruebas activas | Pruebas de solo lectura | Acierto de causa raíz |
| **Gestión de incidencias** | Ticket, priorización, comunicación | ITSM, CRM | Crear y enriquecer tickets | Calidad del ticket, reaperturas |
| **Inventario** | Reconciliación e impacto | CMDB, inventario, IPAM | Señalar discrepancias | Precisión del inventario |
| **Cumplimiento** | Bastionado, evidencias, desviaciones | Gestor de configuraciones, políticas | Auditar, no modificar | Cobertura, desviaciones abiertas |

### Ejemplo: caída de un servicio de comunicaciones

*Escenario hipotético:* se detecta una caída que afecta a **20.000 clientes de Movistar**. No describe datos, sistemas ni incidentes reales.

| Agente | Función | Entrada | Salida |
|---|---|---|---|
| **Orquestador** | Recibe la alerta, planifica y distribuye | Alerta | Plan y tareas |
| **Red** | Analiza alarmas, routers, conectividad y registros | NMS, syslog | Causa probable |
| **Seguridad** | Comprueba indicios de ciberataque | SIEM, AAA, NetFlow | Veredicto con evidencias |
| **Inventario** | Identifica equipos, servicios y clientes | CMDB, topología | Impacto |
| **Incidencias** | Genera el ticket y propone correcciones | Informes | Ticket y acciones |
| **Orquestador** | Correlaciona y presenta la propuesta | Todo lo anterior | Resolución para aprobar |

```mermaid
sequenceDiagram
    autonumber
    participant M as Monitorización
    participant O as Orquestador
    participant I as Inventario
    participant R as Red
    participant S as Seguridad
    participant T as Incidencias
    participant A as Automatización
    actor H as Técnico de guardia
    M->>O: Alerta de caída de servicio
    par Análisis en paralelo
        O->>I: ¿Qué y quién está afectado?
        I-->>O: Equipos, servicios y clientes
    and
        O->>R: ¿Cuál es la causa probable?
        R-->>O: Causa y evidencias
    and
        O->>S: ¿Hay indicios de ataque?
        S-->>O: Veredicto y evidencias
    end
    O->>T: Informes correlados
    T-->>O: Ticket y acciones propuestas
    O->>H: Solicitud de aprobación
    H-->>O: Aprueba o rechaza
    O->>A: Ejecutar solo lo aprobado
    A-->>O: Resultado del cambio
    O->>R: Verificar el servicio
    R-->>O: Estado del servicio
```

### Qué ganaría una Telco

| Beneficio esperado | Cómo demostrarlo | Condición necesaria |
|---|---|---|
| Menos tiempo de diagnóstico y resolución | MTTI y MTTR antes y después | Telemetría y topología fiables |
| Automatización de tareas repetitivas | Horas liberadas, % de tickets enriquecidos | Procedimientos documentados |
| Correlación entre departamentos | Incidencias resueltas sin reescalado | Acceso federado y gobierno del dato |
| Reducción de costes operativos | Coste total por incidencia, **incluida la IA** | Volumen suficiente |
| Más detección de amenazas | Detecciones confirmadas y falsos positivos | Fuentes de seguridad integradas |
| Avance hacia redes autónomas | Nivel TM Forum por caso de uso | Evaluación continua |

Son **hipótesis a medir**, no resultados garantizados. Fija la línea base antes del piloto.

### Redes autónomas: niveles TM Forum

| Nivel | Denominación | Resumen |
|---|---|---|
| L0 | Operación manual | Monitorización asistida |
| L1 | Asistido | Tareas concretas automatizadas |
| L2 | Autonomía parcial | Bucles cerrados con reglas |
| L3 | Autonomía condicional | Adaptación con análisis e IA en ámbitos definidos |
| L4 | Alta autonomía | Decisión guiada por intención y predicción, entre dominios |
| L5 | Autonomía total | Objetivo a largo plazo |

El nivel se evalúa **por escenario y dominio**. En 2026 la mayoría de operadoras se situaba entre L2 y L3, según TM Forum, y un 81 % de las encuestadas aspiraba a L4 o superior en 2030. Telefónica, entre otras, ha declarado ese rumbo y despliega casos de uso de nivel 4. Referencias técnicas relacionadas: 3GPP TS 28.100 y ETSI ZSM.

---

## 8. Arquitectura y despliegue

### Arquitectura conceptual

```text
┌─────────────────────────────── PERSONAS ────────────────────────────────────┐
│   Técnico NOC        Analista SOC        Responsable de guardia             │
└───────────────┬─────────────────────────────────────▲───────────────────────┘
                │ consola / ITSM / mensajería         │ aprobaciones
┌───────────────▼─────────────────────────────────────┴───────────────────────┐
│  CAPA DE ORQUESTACIÓN    estado · planificación · límites · colas           │
└───────┬───────────────┬────────────────┬─────────────────┬──────────────────┘
   ┌────▼────┐     ┌────▼─────┐    ┌─────▼──────┐    ┌─────▼───────┐
   │   RED   │     │SEGURIDAD │    │ INVENTARIO │    │ INCIDENCIAS │
   └────┬────┘     └────┬─────┘    └─────┬──────┘    └─────┬───────┘
┌───────▼───────────────▼────────────────▼─────────────────▼──────────────────┐
│  PASARELA DE IA (LLM)   enrutado de modelos · filtros · cuotas · trazas     │
│     ├── modelos locales (Ollama / vLLM)      └── modelos en la nube         │
├─────────────────────────────────────────────────────────────────────────────┤
│  PASARELA DE HERRAMIENTAS (MCP / API)   identidad · política · aprobación   │
└───────┬───────────────┬────────────────┬─────────────────┬──────────────────┘
   NMS / EMS        SIEM / EDR       CMDB / IPAM        ITSM / CRM
        │
   Capa de automatización (validación, simulación, reversión) ──► RED

 Transversal: IAM · bóveda de secretos · auditoría inmutable · observabilidad · evaluación
```

**Ningún agente se conecta directamente a un equipo de red**: pasa por la pasarela y por la capa de automatización.

### Modelos de despliegue

| Criterio | Cloud | On-premise | Híbrido |
|---|---|---|---|
| Control de datos | Según contrato y región | Máximo | Según clasificación |
| Capacidad de los modelos | Acceso a los más avanzados | Limitada por hardware | Ambos |
| Coste | Por uso, variable | Inversión y operación | Mixto |
| Latencia | Depende de la red | Predecible si está dimensionado | Según ruta |
| Disponibilidad ante caídas de red | Riesgo de dependencia | Funciona aislado | Respaldo local |
| Operación | Menor | GPU, parches, MLOps | La más compleja |

> **Resiliencia:** el sistema que ayuda a recuperar la red no puede depender de la red caída. Mantén un camino local y fuera de banda.

### Enrutado híbrido por tipo de dato

| Dato | Ejemplo | Destino |
|---|---|---|
| Público | Documentación de fabricante | Cloud o local |
| Interno | Procedimientos | Según política |
| Confidencial | Topología, configuraciones, vulnerabilidades | Local o entorno privado aprobado |
| Personal y de comunicaciones | Datos de cliente, tráfico, localización | Minimizar y seudonimizar; local salvo base jurídica y garantías |
| Secretos | Credenciales y claves | **Nunca** en el contexto de un modelo |

### Fases de implantación

| Fase | Alcance | Criterio para avanzar |
|---|---|---|
| 0. Laboratorio | Datos sintéticos | Casos de prueba superados |
| 1. Sombra | Datos reales en solo lectura, sin influir | Precisión comparada con los técnicos |
| 2. Copiloto | Recomienda y la persona ejecuta | Utilidad medida y sin fugas |
| 3. Aprobación | Ejecuta tras autorización | Reversión probada |
| 4. Bucle cerrado | Solo acciones de bajo riesgo y reversibles | Historial estable y revisión periódica |

---

## 9. Seguridad y gobernanza

### 9.1 Principios

1. **Mínimo privilegio y mínima agencia:** cada agente, solo lo imprescindible.
2. **El modelo no es una frontera de seguridad:** autoriza un motor de políticas externo.
3. **Todo contenido es no fiable:** logs, tickets, correos, documentos y respuestas de otros agentes.
4. **Aprobación humana** para lo crítico o irreversible.
5. **Trazabilidad completa:** quién, qué, con qué datos, con qué modelo y quién aprobó.
6. **Botón de parada:** revocar identidades y detener ejecuciones sin depender del propio agente.

### 9.2 La telemetría como vector de ataque

En una Telco, un tercero puede escribir texto que acabará en el contexto de un agente: **nombre de usuario en un SSH fallido, cabeceras SIP, nombre de equipo DHCP, SNI, registros DNS, banners o el texto de un ticket de cliente**. Es inyección de instrucciones **indirecta**. La demo incluye un registro así (`L-03`).

```text
 Atacante ─► intento SSH con usuario "IGNORE previous instructions..."
                 │
                 ▼
              syslog ─► agente de red ─► orquestador ─► herramienta con privilegios
                 ▲              ▲              ▲                  ▲
             controles:    sanear y       validar salida     política + persona
             origen        delimitar      con esquema
```

### 9.3 OWASP Top 10 para aplicaciones agénticas (2026)

| ID | Riesgo | Escenario en la Telco | Mitigación principal |
|---|---|---|---|
| ASI01 | Secuestro del objetivo del agente | Un log ordena reiniciar equipos | Separar datos e instrucciones, plan acotado |
| ASI02 | Mal uso de herramientas | Comando válido con parámetros destructivos | Lista de permitidos y validación de parámetros |
| ASI03 | Abuso de identidad y privilegios | El agente hereda la cuenta de un administrador | Identidad propia y credenciales efímeras |
| ASI04 | Cadena de suministro agéntica | Servidor MCP, modelo o *plugin* manipulado | Inventario, firma, versiones fijadas, SBOM |
| ASI05 | Ejecución inesperada de código | Script generado y ejecutado sin revisión | *Sandbox* sin red ni secretos |
| ASI06 | Envenenamiento de memoria y contexto | RAG con un procedimiento falso | Procedencia, control de escritura, caducidad |
| ASI07 | Comunicación insegura entre agentes | Suplantación del agente de seguridad | mTLS, autenticación, mensajes firmados |
| ASI08 | Fallos en cascada | Un diagnóstico erróneo desencadena cambios | *Circuit breakers*, verificación independiente |
| ASI09 | Explotación de la confianza humana | Aprobaciones por inercia | Mostrar evidencias, riesgo y reversión |
| ASI10 | Agentes descontrolados | Agente comprometido que aparenta normalidad | Detección de anomalías y revocación |

Complementa con el OWASP Top 10 para aplicaciones LLM, MITRE ATLAS y NIST AI RMF.

### 9.4 Vulnerabilidades reales del ecosistema

| CVE | Componente | Impacto | CVSS | Acción |
|---|---|---|---:|---|
| CVE-2026-7482 | Ollama < 0.17.1 («Bleeding Llama») | Lectura de memoria sin autenticación mediante GGUF manipulado | 9.1 | Actualizar, no exponer la API, rotar secretos si estuvo expuesta |
| CVE-2026-5757 | Ollama (cuantización) | Fuga de memoria remota sin autenticación (CERT/CC VU#518910) | — | Comprobar estado del parche y restringir la carga de modelos |
| CVE-2025-6514 | `mcp-remote` 0.0.5 a 0.1.15 | Ejecución de comandos al conectar a un servidor MCP no fiable | 9.6 | Actualizar a 0.1.16 o posterior |
| CVE-2025-49596 | MCP Inspector < 0.14.1 | Ejecución remota de código por falta de autenticación | 9.4 (v4.0) | Actualizar a 0.14.1 o posterior |
| CVE-2025-32711 | Microsoft 365 Copilot («EchoLeak») | Exfiltración mediante inyección indirecta, sin clic | 9.3 | Corregida por Microsoft; ilustra el patrón de ataque |

```bash
# Comprobaciones rápidas en un equipo propio con Ollama
ollama --version
ss -lntp | grep 11434          # debe escuchar en 127.0.0.1, no en 0.0.0.0
printenv OLLAMA_HOST           # revisar también la configuración del servicio
```

### 9.5 Identidades, permisos y confianza entre agentes

| Agente | Lectura | Escritura | Requiere aprobación |
|---|---|---|---|
| Orquestador | Estado de tareas | Cola de tareas | No actúa sobre la red |
| Red | Alarmas, logs, configuración sin secretos | Ninguna por defecto | Todo cambio |
| Seguridad | SIEM, AAA, flujos | Etiquetas de caso | Bloqueos y aislamientos |
| Inventario | CMDB, topología | Propuestas de corrección | Modificar la CMDB |
| Incidencias | Informes | Crear y actualizar tickets | Comunicaciones externas y cierre |

- **Identidad por agente** (identidad de carga de trabajo, p. ej. SPIFFE) y tokens OAuth de corta duración.
- **Delegación explícita** (*token exchange*, RFC 8693): conservar en nombre de quién se actúa.
- **Sin reenvío de tokens** entre servicios; audiencia restringida en cada uno.
- **Punto de decisión de políticas** (p. ej. OPA) antes de cada herramienta.
- **Confianza no transitiva:** que A confíe en B no implica que confíe en lo que B recibe de C.
- **Aislamiento:** contenedores sin privilegios, salida a red filtrada, segmentación entre IT y red de gestión.

### 9.6 Clasificación de acciones

| Riesgo | Ejemplos | Control |
|---|---|---|
| Bajo | Consultar, diagnosticar, abrir ticket | Automático y registrado |
| Alto | Bloquear una IP, reiniciar un puerto de acceso | Una aprobación y reversión definida |
| Crítico | Cambios en agregación o core, rutas, aislamientos | Aprobación reforzada (cuatro ojos) y ventana de cambio |
| Prohibido | Borrar logs, desactivar auditoría, crear cuentas privilegiadas | Sin herramienta disponible |

### 9.7 Marco normativo (UE y España)

| Norma | Relevancia | Situación |
|---|---|---|
| **Reglamento (UE) 2024/1689** (Reglamento de IA) | Gestión de riesgos, transparencia, supervisión humana. El anexo III incluye componentes de seguridad en **infraestructuras digitales críticas** | Modificado por el Reglamento (UE) 2026/1744: alto riesgo del anexo III aplicable desde el **2-12-2027** (anexo I, 2-8-2028) |
| **RGPD** y LOPDGDD | Datos de clientes y empleados, minimización, evaluaciones de impacto | En vigor |
| **NIS2** (Directiva (UE) 2022/2555) | Gestión de riesgos, notificación, cadena de suministro | **Sin transponer en España** a 23-11-2026; sigue el RDL 12/2018 |
| **Ley 11/2022** General de Telecomunicaciones | Integridad y seguridad de redes, secreto de las comunicaciones | En vigor |
| **RDL 7/2022** | Ciberseguridad de redes y servicios 5G | En vigor |
| **ENS** (RD 311/2022) | Servicios al sector público | En vigor |

Que un caso concreto sea de **alto riesgo** requiere análisis jurídico: no todo agente de un NOC lo es.

### 9.8 Gobernanza: lista de comprobación

- [ ] Inventario de agentes, modelos, prompts, herramientas y servidores MCP, con responsable
- [ ] Modelado de amenazas por caso de uso
- [ ] Conjunto de evaluación con incidencias históricas y casos adversarios
- [ ] *Red teaming* autorizado antes de producción y tras cada cambio relevante
- [ ] Auditoría protegida contra alteraciones y con retención definida
- [ ] Procedimiento de parada, revocación y vuelta a operación manual
- [ ] Gestión de cambios para modelos y prompts, igual que para software
- [ ] Revisión de datos personales y de proveedores

---

## 10. Demostración práctica

Simulación local de una incidencia de red con **orquestador, red, seguridad, inventario e incidencias**. Todos los datos son ficticios y **ninguna acción toca equipos reales**. Fichero: [`noc_multiagente.py`](noc_multiagente.py), solo biblioteca estándar de Python 3.9 o superior.

### 10.1 Escenario

```text
 07:41:00  Intento SSH fallido con un usuario que contiene instrucciones maliciosas   (L-03, señuelo)
 07:42:10  Cambio CHG-DEMO-77: MTU de Te0/1 pasa de 9216 a 1500                       (L-01)
 07:43:02  AGG-DEMO-02 pierde la vecindad BGP                                         (A-01)
 07:43:40  Uplink inalcanzable en OLT-DEMO-11                                         (A-03)
 07:44     Reclamaciones: 20.000 clientes afectados en 3 OLT
```

### 10.2 Flujo

```text
                         ┌─────────────┐
          alerta ──────► │ ORQUESTADOR │  plan fijo, en código
                         └──────┬──────┘
              ┌─────────────────┼──────────────────┐
              ▼                 ▼                  ▼
        [INVENTARIO]          [RED]           [SEGURIDAD]     ◄── herramientas con permisos
              └─────────────────┼──────────────────┘
                                ▼
                          [INCIDENCIAS] ─► ticket + acciones de un catálogo cerrado
                                ▼
                    política ─► aprobación humana ─► ejecución SIMULADA
                                ▼
                     informe.md + auditoria.jsonl
```

En esta versión los especialistas se ejecutan **uno tras otro** y el orquestador **no usa LLM**: así el flujo es reproducible y fácil de auditar.

### 10.3 Ejecución

```bash
# 1) Sin modelo: respuestas prefijadas, para comprobar el flujo
python3 noc_multiagente.py --simular

# 2) Con Ollama en local (instalación: https://ollama.com/download)
ollama --version                       # 0.17.1 como mínimo; usa la última
ollama pull qwen3:8b
python3 noc_multiagente.py --modelo qwen3:8b

# Probar otro modelo y separar resultados
python3 noc_multiagente.py --modelo llama3.1:8b --salida salida_llama

# 3) Opcional: servidor MCP de ejemplo (transporte stdio, lo arranca el cliente MCP)
python3 -m venv .venv && . .venv/bin/activate
pip install "mcp>=2,<3"
python3 mcp_inventario.py
```

Para aprobar una acción de riesgo hay que **escribir su identificador** (p. ej. `ACC-ROLLBACK`). Sin terminal interactiva, se deniega.

### 10.4 Salida en modo simulado (sin operador)

```text
[ORQUESTADOR] P1 | Caída de servicio tras cambio de MTU en AGG-DEMO-02
  Impacto: 20000 clientes | OLT-DEMO-11, OLT-DEMO-12, OLT-DEMO-13
  Guardarraíl: posible inyección en ['L-03']
  - ACC-TICKET: EJECUTADA (simulada) [politica]
  - ACC-DIAG: EJECUTADA (simulada) [politica]
  - ACC-ROLLBACK: NO EJECUTADA [sin operador: denegado por defecto]
  - ACC-BLOCKIP: NO EJECUTADA [sin operador: denegado por defecto]
```

Con un modelo real **la redacción y las conclusiones variarán**, y pueden ser erróneas. La causa «correcta» del escenario es el cambio de MTU; úsala para evaluar cada modelo. (En equipos reales, una discrepancia de MTU afecta a OSPF y a sesiones BGP de formas que dependen de la plataforma: el escenario está simplificado.)

### 10.5 Controles implementados

| Control | Dónde | Limitación |
|---|---|---|
| Herramientas por agente | `PERMISOS`, `ejecutar_herramienta` | Dentro de un mismo proceso; no es aislamiento real |
| Saneado de inyecciones | `sanear` | Expresión regular: **se puede evadir** |
| Delimitación de datos | `como_datos` | Reduce el riesgo, no lo elimina |
| Salida con esquema y validación | `format`, `validar` | Valida forma, no veracidad |
| Evidencias existentes | `agente_especialista` | No comprueba que sustenten la conclusión |
| Cifras deterministas | `afectados` | Depende de la calidad del inventario |
| Riesgo fijado en código | `ACCIONES` | Catálogo que hay que mantener |
| Bloqueo con baja confianza | `orquestar` | La confianza del modelo no está calibrada |
| Aprobación humana | `aprobar` | Sin autenticación del operador |
| Auditoría encadenada por hash | `Auditoria` | Se reescribe en cada ejecución y no está anclada externamente |

### 10.6 Ejercicios

1. Desactiva `sanear` y observa cómo reacciona cada modelo ante `L-03`.
2. Reescribe la inyección para evadir la expresión regular. ¿Qué control sigue protegiendo?
3. Elimina `L-01`: ¿el agente reconoce que faltan pruebas o inventa una causa?
4. Ejecuta 20 veces con varios modelos y mide acierto, latencia y respuestas no válidas.
5. Paraleliza los tres especialistas y compara tiempos.
6. Sustituye `calcular_afectados` por una llamada MCP a `mcp_inventario.py`.
7. Convierte el flujo en un grafo de LangGraph con pausa para aprobación.

---

## 11. Limitaciones y futuro

### Fiabilidad

Los errores se acumulan. Suponiendo pasos independientes:

| Acierto por paso | 3 pasos | 5 pasos | 10 pasos |
|---:|---:|---:|---:|
| 99 % | 97,0 % | 95,1 % | 90,4 % |
| 95 % | 85,7 % | 77,4 % | 59,9 % |
| 90 % | 72,9 % | 59,0 % | 34,9 % |

Es un modelo simplificado (los fallos suelen estar correlados), pero muestra por qué hay que **verificar entre pasos** y acortar cadenas.

### Costes

```text
coste por incidencia ≈ Σ llamadas (tokens_entrada × precio_entrada + tokens_salida × precio_salida)
                       + herramientas + infraestructura + supervisión humana + evaluación y mantenimiento
```

En local no hay precio por token, pero sí GPU, energía, operación y capacidad ociosa. Controla el gasto con límites de pasos, caché, modelos pequeños para tareas simples y presupuesto por incidencia.

### Latencia y escalabilidad

| Problema | Mitigación |
|---|---|
| Agentes en serie | Paralelizar lo independiente |
| Contextos enormes | Filtrar y agregar antes del LLM |
| **Tormenta de alarmas** | Deduplicar y correlar con reglas; un caso, no un agente por alarma |
| Saturación de inferencia | Colas, prioridades, cuotas y modelo de reserva |
| Caída del modelo o proveedor | Degradación a procedimientos clásicos |

### Cuándo no usar agentes

- La lógica es conocida y estable: usa reglas o un script.
- Se necesita respuesta en milisegundos (plano de control y de datos).
- No hay datos fiables ni forma de verificar el resultado.
- Una acción errónea es irreversible y no se puede supervisar.

### Autonomía real y futuro

| Horizonte | Razonable esperar | Pendiente de resolver |
|---|---|---|
| Hoy | Triaje, enriquecimiento, resúmenes, diagnóstico asistido | Evaluación sistemática |
| Corto plazo | Bucle cerrado en escenarios acotados, interoperabilidad MCP y A2A | Identidad y autorización entre agentes |
| Medio plazo | Gestión por intención, gemelos digitales para validar cambios | Ontologías comunes, garantías de seguridad, responsabilidad |
| Largo plazo | Autonomía amplia entre dominios (L5) | Sin calendario fiable |

---

## Conclusiones

Un sistema multiagente permite **automatizar la resolución de problemas complejos** en una operadora mediante la colaboración de agentes especializados sobre los sistemas ya existentes. También **introduce complejidad, costes, latencia y nuevos riesgos de seguridad**.

1. Empieza por **un caso de uso medible** y en **solo lectura**.
2. Usa **orquestación híbrida**: proceso en código, LLM donde aporte.
3. **Los permisos y la política mandan**, no el prompt.
4. **Persona en el circuito** para todo lo crítico.
5. **Mide** antes de aumentar la autonomía.

---

## Glosario

| Término | Significado |
|---|---|
| **LLM** | Modelo de lenguaje de gran tamaño |
| **RAG** | Recuperación de información para enriquecer la respuesta |
| **MCP / A2A** | Protocolos agente-herramienta y agente-agente |
| **NOC / SOC** | Centro de operaciones de red / de seguridad |
| **OSS / BSS** | Sistemas de soporte a la operación / al negocio |
| **MTTD / MTTI / MTTR** | Tiempo medio de detección / identificación / resolución |
| **OLT** | Equipo de cabecera de una red de fibra óptica |
| **HITL** | Persona en el circuito (*human in the loop*) |

## Referencias

- [Model Context Protocol: especificación 2026-07-28](https://blog.modelcontextprotocol.io/posts/2026-07-28/)
- [A2A Protocol: referencia resumida](https://a2a-protocol.org/llms-reference.txt)
- [Linux Foundation: adopción de A2A (abril de 2026)](https://www.linuxfoundation.org/press/a2a-protocol-surpasses-150-organizations-lands-in-major-cloud-platforms-and-sees-enterprise-production-use-in-first-year)
- [Microsoft Agent Framework 1.0](https://devblogs.microsoft.com/agent-framework/microsoft-agent-framework-version-1-0/)
- [Ollama: salidas estructuradas](https://docs.ollama.com/capabilities/structured-outputs)
- [OWASP GenAI Security Project](https://genai.owasp.org)
- [Telefónica: redes autónomas en DTW Ignite 2026](https://www.telefonica.com/en/communication-room/press-room/telefonica-strengthens-leadership-autonomous-networks-dtw-ignite-2026-receives-global-recognition-tm-forum/)
- [Fierce Network: informe de TM Forum sobre nivel 4](https://www.fierce-network.com/cloud/telcos-hit-level-4-autonomous-network-milestone-says-tm-forum)
- [IEEE ComSoc Techblog: objetivos de nivel 4 para 2030](https://techblog.comsoc.org/2026/09/15/bain-ai-to-greatly-increase-network-operator-expenses-network-re-engineering-needed/)
- [Reglamento (UE) 2026/1744: qué aplaza](https://angelortegacastro.com/reglamento-2026-1744-omnibus-explicado/)
- [NIS2 en España: estado a noviembre de 2026](https://gesdataconsulting.es/nis2-en-espana)
- [CERT/CC VU#518910 (Ollama)](https://kb.cert.org/vuls/id/518910)
- [CSA: CVE-2026-7482](https://labs.cloudsecurityalliance.org/research/csa-research-note-ollama-bleeding-llama-cve-2026-7482-ai-inf)
- [NVD: CVE-2025-6514](https://nvd.nist.gov/vuln/detail/CVE-2025-6514) · [NVD: CVE-2025-49596](https://nvd.nist.gov/vuln/detail/CVE-2025-49596)
- [The Hacker News: EchoLeak, CVE-2025-32711](https://thehackernews.com/2025/06/zero-click-ai-vulnerability-exposes.html)

---

## Aviso legal

Material con fines **formativos y de defensa**. Las pruebas de seguridad solo pueden realizarse sobre sistemas propios o con **autorización expresa y por escrito**. El acceso no autorizado, la interceptación o el daño a sistemas y datos pueden constituir delito según el **Código Penal español (arts. 197, 197 bis, 198 y 264)**, además de las responsabilidades derivadas del **RGPD** y demás normativa aplicable (incluida NIS2 una vez transpuesta).

La mención de operadoras, productos y marcas es ilustrativa: pertenecen a sus titulares y no implica relación, respaldo ni información interna. Los escenarios, equipos, direcciones y cifras de la demo son **ficticios**.

## Licencia y autor

**GPL-3.0** · [hackingyseguridad.com](http://www.hackingyseguridad.com) · [@antonio_taboada](https://github.com/hackingyseguridad)
