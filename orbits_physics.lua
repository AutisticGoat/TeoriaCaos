-- Física N-body: gravitación Newtoniana.
-- Usa Velocity Verlet (segundo orden, buena conservación de energía).
-- Se recomienda llamar step() varias veces por frame (substeps) para estabilidad.

local M = {}

-- Aceleración gravitatoria sobre el cuerpo i por todos los demás.
-- 'softening' evita singularidades cuando dos cuerpos se acercan mucho.
local function acceleration(bodies, i, G, softening)
    local b  = bodies[i]
    local ax, ay = 0, 0
    local s2 = softening * softening
    for j, other in ipairs(bodies) do
        if j ~= i then
            local dx = other.x - b.x
            local dy = other.y - b.y
            local r2 = dx*dx + dy*dy + s2
            local r  = math.sqrt(r2)
            local F  = G * other.mass / r2
            ax = ax + F * dx / r
            ay = ay + F * dy / r
        end
    end
    return ax, ay
end

-- Velocity Verlet completo en un sub-paso dt.
-- 1. x += v*dt + ½a*dt²
-- 2. Recalcular aceleración en nueva posición
-- 3. v += ½(a_old + a_new)*dt
function M.step(bodies, G, dt, softening)
    local n = #bodies

    -- Aceleraciones actuales
    local ax0, ay0 = {}, {}
    for i = 1, n do
        ax0[i], ay0[i] = acceleration(bodies, i, G, softening)
    end

    -- Actualizar posiciones
    for i, b in ipairs(bodies) do
        b.x = b.x + b.vx * dt + 0.5 * ax0[i] * dt * dt
        b.y = b.y + b.vy * dt + 0.5 * ay0[i] * dt * dt
    end

    -- Aceleraciones en las nuevas posiciones
    local ax1, ay1 = {}, {}
    for i = 1, n do
        ax1[i], ay1[i] = acceleration(bodies, i, G, softening)
    end

    -- Actualizar velocidades con promedio de aceleraciones
    for i, b in ipairs(bodies) do
        b.vx = b.vx + 0.5 * (ax0[i] + ax1[i]) * dt
        b.vy = b.vy + 0.5 * (ay0[i] + ay1[i]) * dt
    end
end

-- Ejecuta 'substeps' pasos de tamaño dt/substeps.
-- Más substeps = mayor estabilidad sin perder interactividad.
function M.stepN(bodies, G, dt, softening, substeps)
    local h = dt / substeps
    for _ = 1, substeps do
        M.step(bodies, G, h, softening)
    end
end

-- Energía total del sistema (cinética + potencial).
-- Útil para verificar conservación numérica.
function M.totalEnergy(bodies, G, softening)
    local E = 0
    local s2 = softening * softening
    for i, b in ipairs(bodies) do
        E = E + 0.5 * b.mass * (b.vx*b.vx + b.vy*b.vy)
        for j = i + 1, #bodies do
            local other = bodies[j]
            local dx = other.x - b.x
            local dy = other.y - b.y
            local r  = math.sqrt(dx*dx + dy*dy + s2)
            E = E - G * b.mass * other.mass / r
        end
    end
    return E
end

return M