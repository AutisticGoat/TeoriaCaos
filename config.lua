-- Configuración global del proyecto (constantes y valores por defecto)
return {
    -- Ventana
    WIDTH = 1280,
    HEIGHT = 720,

    -- Colores (RGBA 0-1)
    BG = { 0.05, 0.05, 0.08, 1 },
    TEXT = { 0.9, 0.9, 0.95, 1 },
    ACCENT = { 0.2, 0.6, 0.9, 1 },
    ACCENT2 = { 0.9, 0.5, 0.2, 1 },

    -- Péndulo doble (valores por defecto)
    PENDULUM = {
        GRAVITY = 9.81,
        MAX_PENDULUMS = 8,
        TRAIL_LENGTH = 400,
        TRAIL_ALPHA = 0.5,
    },

    -- Órbitas N-body
    ORBITS = {
        G = 100,           -- Constante gravitacional (escala para visualización)
        MAX_BODIES = 10,
        TRAIL_LENGTH = 150,
        MIN_DIST = 5,      -- Evitar división por cero
    },
}
