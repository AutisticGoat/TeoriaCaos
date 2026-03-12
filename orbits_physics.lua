-- Física N-body: gravitación Newtoniana. Integración Verlet para estabilidad.
-- Cuerpos: { x, y, vx, vy, mass, prevX, prevY } (prev para Verlet).

local M = {}

function M.acceleration(bodies, i, G, minDist)
    local b = bodies[i]
    local ax, ay = 0, 0
    for j, other in ipairs(bodies) do
        if j ~= i then
            local dx = other.x - b.x
            local dy = other.y - b.y
            local r2 = dx*dx + dy*dy + minDist*minDist
            local r = math.sqrt(r2)
            local F = G * other.mass / r2
            ax = ax + F * dx / r
            ay = ay + F * dy / r
        end
    end
    return ax, ay
end

-- Un paso de Verlet: actualiza posiciones y velocidades.
function M.step(bodies, G, dt, minDist)
    local n = #bodies
    local ax, ay = {}, {}
    for i = 1, n do
        ax[i], ay[i] = M.acceleration(bodies, i, G, minDist)
    end
    for i = 1, n do
        local b = bodies[i]
        local newX = 2*b.x - b.prevX + ax[i]*dt*dt
        local newY = 2*b.y - b.prevY + ay[i]*dt*dt
        b.vx = (newX - b.x) / dt
        b.vy = (newY - b.y) / dt
        b.prevX, b.prevY = b.x, b.y
        b.x, b.y = newX, newY
    end
end

-- Inicializar prev para Verlet (un paso de Euler hacia atrás).
function M.initVerlet(bodies, G, dt, minDist)
    for i, b in ipairs(bodies) do
        local ax, ay = M.acceleration(bodies, i, G, minDist)
        b.prevX = b.x - b.vx*dt
        b.prevY = b.y - b.vy*dt
    end
end

return M
