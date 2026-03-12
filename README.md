# Teoría del Caos — Love2D

Proyecto interactivo en **LÖVE (Love2D)** que ilustra la **teoría del caos** mediante dos experimentos:

1. **Péndulo doble** — Caos determinista: pequeños cambios en condiciones iniciales llevan a trayectorias muy distintas.
2. **Órbitas N-body** — Problema de los N cuerpos: órbitas impredecibles cuando intervienen tres o más cuerpos gravitatorios.

## Requisitos

- [LÖVE 11.x](https://love2d.org/) (recomendado 11.4).

## Cómo ejecutar

- **Windows:** Arrastra la carpeta del proyecto sobre `love.exe` o ejecuta en terminal:
  ```bash
  love "c:\Users\Kotry\Desktop\TeoriaCaos"
  ```
- **Desde la carpeta del proyecto:**
  ```bash
  love .
  ```

## Estructura del proyecto

| Archivo | Descripción |
|---------|-------------|
| `conf.lua` | Configuración de ventana y módulos de Love2D. |
| `config.lua` | Constantes globales (colores, límites, física). |
| `main.lua` | Punto de entrada; delega en el estado activo (menú, péndulo, órbitas). |
| `state.lua` | Máquina de estados (menu / pendulum / orbits). |
| `menu.lua` | Menú principal para elegir experimento. |
| `pendulum.lua` | Lógica del experimento del péndulo doble. |
| `pendulum_physics.lua` | Física del péndulo doble (Lagrange + RK4). |
| `pendulum_ui.lua` | Componentes de UI reutilizables (sliders, botones). |
| `orbits.lua` | Lógica del experimento de órbitas N-body. |
| `orbits_physics.lua` | Física gravitatoria e integración Verlet. |

## Controles

### Menú
- **Clic** en un botón para elegir experimento.
- **ESC** — Salir.

### Péndulo doble
- **Panel derecho:** Sliders para masa 1/2, longitud 1/2, velocidad angular 1/2, ángulos 1/2 (del péndulo seleccionado).
- **+ Péndulo** — Añade otro péndulo (con ligera perturbación inicial para ver divergencia caótica).
- **Reiniciar** — Un solo péndulo con valores por defecto.
- **Pausar / Reanudar** — Pausa la simulación.
- **R** — Reiniciar.
- **P** — Pausa.
- **Rueda del ratón** — Zoom in/out.
- **ESC** — Volver al menú.

### Órbitas N-body
- **Panel derecho:** Sliders para masa, posición X/Y y velocidad X/Y del cuerpo seleccionado.
- **+ Cuerpo** — Añade un nuevo cuerpo (masa, posición y velocidad aleatorias).
- **- Cuerpo** — Elimina el cuerpo seleccionado.
- **Reiniciar (3 cuerpos)** — Vuelve a la configuración inicial (estrella + 3 planetas).
- **Teclas 1–9** — Seleccionar cuerpo por número.
- **Pausar / Reanudar** — Pausa la simulación.
- **R** — Reiniciar. **P** — Pausa.
- **Rueda del ratón** — Zoom.
- **ESC** — Volver al menú.

## Enfoque: teoría del caos

- **Péndulo doble:** Sistema determinista pero muy sensible a las condiciones iniciales; pequeñas diferencias en ángulos o velocidades generan trayectorias completamente distintas (caos determinista). Añadir varios péndulos con perturbaciones mínimas permite ver esa divergencia en tiempo real.
- **Órbitas:** El problema de los tres (o más) cuerpos no tiene solución analítica general y las órbitas son caóticas. Modificar masa, posición o velocidad de un cuerpo cambia las trayectorias de forma impredecible, ilustrando el carácter caótico del sistema.

## Depuración

Cada experimento está repartido en varios archivos para facilitar la depuración:
- **Física** en `*_physics.lua` (sin UI).
- **UI** en `pendulum_ui.lua` (compartida) y paneles en `pendulum.lua` / `orbits.lua`.
- **Estado y flujo** en `main.lua` y `state.lua`.

Si algo falla, revisa primero el módulo de física correspondiente y luego la UI y el estado en el experimento.
