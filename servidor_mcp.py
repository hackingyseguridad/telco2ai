#!/usr/bin/env python3
"""Servidor MCP de demo: herramientas de gestión de red.

Por defecto trabaja con un inventario SIMULADO en memoria (no toca ningún equipo).
Con API_URL apunta a una API HTTP real, que debe ser de laboratorio.

Las herramientas de solo lectura y la que modifica están separadas, y todos los
argumentos se validan aquí, con independencia de lo que haya decidido el modelo.
"""
import os

from mcp.server.mcpserver import MCPServer
from mcp.server.mcpserver.exceptions import ToolError

API_URL = os.getenv("API_URL")  # sin definir = modo simulado
ROUTERS_PERMITIDOS = {"R1", "R2"}
INTERFACES = range(1, 49)
MAX_SALIDA = 1000  # recorta lo que se devuelve al modelo (menos superficie de inyección)

# Estado simulado: router -> interfaz -> estado
_SIM = {r: {i: "up" for i in INTERFACES} for r in ROUTERS_PERMITIDOS}
_SIM["R1"][3] = "down"

mcp = MCPServer("gestion-red")


def _validar(router: str, interfaz: int | None = None) -> None:
    """Lanza ToolError si los argumentos no son válidos: el modelo lee el motivo (is_error)."""
    if router not in ROUTERS_PERMITIDOS:
        raise ToolError(f"Router desconocido: {router!r}. Permitidos: {sorted(ROUTERS_PERMITIDOS)}")
    if interfaz is not None and interfaz not in INTERFACES:
        raise ToolError(f"Interfaz fuera de rango: {interfaz}. Permitido: 1-48")


def _http(metodo: str, ruta: str) -> str:
    import httpx  # solo hace falta con una API real

    r = httpx.request(metodo, f"{API_URL}{ruta}", timeout=10)
    r.raise_for_status()
    return r.text


def _recortar(texto: str) -> str:
    return texto if len(texto) <= MAX_SALIDA else texto[:MAX_SALIDA] + " [recortado]"


@mcp.tool()
def estado_router(router: str) -> str:
    """Resumen del estado de un router: interfaces caídas (solo lectura). router: R1 o R2."""
    _validar(router)
    if API_URL:
        return _recortar(_http("GET", f"/routers/{router}/status"))
    caidas = [i for i, e in _SIM[router].items() if e != "up"]
    return f"{router}: {len(_SIM[router]) - len(caidas)} interfaces up, caídas: {caidas or 'ninguna'}"


@mcp.tool()
def estado_interfaz(router: str, interfaz: int) -> str:
    """Estado de una interfaz concreta (solo lectura). router: R1 o R2; interfaz: 1-48."""
    _validar(router, interfaz)
    if API_URL:
        return _recortar(_http("GET", f"/routers/{router}/interfaces/{interfaz}"))
    return f"{router} interfaz {interfaz}: {_SIM[router][interfaz]}"


@mcp.tool()
def reiniciar_interfaz(router: str, interfaz: int) -> str:
    """Reinicia una interfaz. MODIFICA el equipo: el orquestador exige confirmación humana."""
    _validar(router, interfaz)
    if API_URL:
        return _recortar(_http("POST", f"/routers/{router}/interfaces/{interfaz}/restart"))
    _SIM[router][interfaz] = "up"
    return f"{router} interfaz {interfaz}: reiniciada (simulado), estado up"


if __name__ == "__main__":
    mcp.run()  # transporte stdio
