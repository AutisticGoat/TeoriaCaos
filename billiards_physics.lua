-- Física de billar dinámico: rebotes elásticos en paredes y obstáculo circular.
-- Usa sub-pasos para evitar que bolas rápidas atraviesen colisionadores.

local M = {}

local SUBSTEPS = 6

-- Un sub-paso de Euler + detección de colisiones.
-- Devuelve true si hubo algún rebote en este sub-paso.
local function stepOnce(ball, dt, tX, tY, tW, tH, obs, bR)
    ball.x = ball.x + ball.vx * dt
    ball.y = ball.y + ball.vy * dt

    local bounced = false

    -- ── Paredes ───────────────────────────────────────────────────────────────
    if ball.x - bR < tX then
        ball.x  = tX + bR
        ball.vx = math.abs(ball.vx)
        bounced = true
    elseif ball.x + bR > tX + tW then
        ball.x  = tX + tW - bR
        ball.vx = -math.abs(ball.vx)
        bounced = true
    end

    if ball.y - bR < tY then
        ball.y  = tY + bR
        ball.vy = math.abs(ball.vy)
        bounced = true
    elseif ball.y + bR > tY + tH then
        ball.y  = tY + tH - bR
        ball.vy = -math.abs(ball.vy)
        bounced = true
    end

    -- ── Obstáculo circular (Sinai) ────────────────────────────────────────────
    if obs then
        local dx  = ball.x - obs.x
        local dy  = ball.y - obs.y
        local d2  = dx * dx + dy * dy
        local sep = obs.r + bR

        if d2 < sep * sep then
            local d = math.sqrt(d2)
            if d < 1e-4 then d = 1e-4 end

            local nx = dx / d
            local ny = dy / d

            -- Empujar la bola fuera del obstáculo
            ball.x = obs.x + nx * (sep + 0.5)
            ball.y = obs.y + ny * (sep + 0.5)

            -- Reflexión especular sobre la normal
            local dot = ball.vx * nx + ball.vy * ny
            if dot < 0 then   -- solo reflejar si se mueve hacia el obstáculo
                ball.vx = ball.vx - 2 * dot * nx
                ball.vy = ball.vy - 2 * dot * ny
                bounced = true
            end
        end
    end

    return bounced
end

-- Avanza la bola dt segundos con SUBSTEPS sub-pasos.
-- Incrementa ball.bounces con cada reflexión real.
function M.step(ball, dt, tX, tY, tW, tH, obs, bR)
    local h = dt / SUBSTEPS
    for _ = 1, SUBSTEPS do
        if stepOnce(ball, h, tX, tY, tW, tH, obs, bR) then
            ball.bounces = ball.bounces + 1
        end
    end
end

return M