-- Experimento: Billar dinámico (teoría del caos).
-- Billar de Sinai: mesa rectangular con obstáculo circular central.
-- Pequeñas diferencias en el ángulo inicial generan trayectorias completamente
-- distintas después de pocos rebotes (sensibilidad a condiciones iniciales).

local billiards = {}
local state   = require "state"
local config
local physics = require "billiards_physics"
local ui      = require "pendulum_ui"

-- ── Geometría de la mesa (coordenadas pantalla, calculadas en load/update) ────
local tX, tY, tW, tH        -- bounds del tapete
local obstacle = { x = 0, y = 0, r = 60 }
local BALL_R   = 8
local CUSHION  = 14          -- grosor visual de la banda

-- ── Estado ───────────────────────────────────────────────────────────────────
local balls      = {}
local launched   = false
local simPaused  = false
local TRAIL_MAX  = 220

-- Parámetros de lanzamiento (reflejan sliders)
local launchAngle = 32.0     -- grados
local launchSpeed = 320.0
local ghostCount  = 2        -- bolas fantasma adicionales
local perturbDeg  = 0.30     -- separación angular entre bolas (grados)

-- ── Layout ────────────────────────────────────────────────────────────────────
local margin = 16
local lineH  = 50
local panelX, panelY

-- ── UI ────────────────────────────────────────────────────────────────────────
local sliderOrder = { "angle", "speed", "ghosts", "perturb" }
local sliders     = {}
local buttons     = {}
local draggingSlider = nil

local sections = {
    { label = "DISPARO", keys = { "angle", "speed"   } },
    { label = "CAOS",    keys = { "ghosts", "perturb" } },
}

-- ── Fuentes ───────────────────────────────────────────────────────────────────
local fontUI
local fontTitle
local fontTiny

-- ── Paleta ────────────────────────────────────────────────────────────────────
-- Índice 1 = bola principal; 2..6 = fantasmas
local palette = {
    { 1.00, 1.00, 1.00, 1 },   -- blanca
    { 0.95, 0.38, 0.30, 1 },   -- roja
    { 0.28, 0.75, 0.95, 1 },   -- cyan
    { 0.95, 0.82, 0.22, 1 },   -- amarilla
    { 0.62, 0.38, 0.95, 1 },   -- violeta
    { 0.30, 0.92, 0.52, 1 },   -- verde
}

-- ── Helpers ───────────────────────────────────────────────────────────────────
local function computeTable(w, h)
    tX = CUSHION + 24
    tY = CUSHION + 36
    tW = panelX - 20 - tX
    tH = h - tY - CUSHION - 20
    obstacle.x = tX + tW / 2
    obstacle.y = tY + tH / 2
    obstacle.r = math.min(tW, tH) * 0.12
end

local function newBall(angle_deg, colorIdx)
    local rad = math.rad(angle_deg)
    -- Posición de lanzamiento: izquierda-centro de la mesa
    local lx = tX + tW * 0.20
    local ly = tY + tH * 0.50
    return {
        x = lx, y = ly,
        vx = math.cos(rad) * launchSpeed,
        vy = math.sin(rad) * launchSpeed,
        trail    = {},
        color    = palette[colorIdx] or palette[#palette],
        bounces  = 0,
    }
end

local function launchBalls()
    balls   = {}
    -- Bola principal
    table.insert(balls, newBall(launchAngle, 1))
    -- Fantasmas con perturbaciones simétricas
    for i = 1, ghostCount do
        local sign   = (i % 2 == 1) and 1 or -1
        local factor = math.ceil(i / 2)
        local angle  = launchAngle + sign * factor * perturbDeg
        table.insert(balls, newBall(angle, i + 1))
    end
    launched  = true
    simPaused = false
end

local function resetAll()
    balls    = {}
    launched = false
end

-- ── Sliders ───────────────────────────────────────────────────────────────────
local function buildSliders()
    local x = panelX + margin
    local y = panelY + 76

    for _, sec in ipairs(sections) do
        y = y + 18
        for _, key in ipairs(sec.keys) do
            local val, mn, mx_, lbl, dec
            if     key == "angle"   then val,mn,mx_,lbl,dec = launchAngle, 0,   360, "Ángulo (°)",      1
            elseif key == "speed"   then val,mn,mx_,lbl,dec = launchSpeed, 80,  600, "Velocidad",       0
            elseif key == "ghosts"  then val,mn,mx_,lbl,dec = ghostCount,  0,   5,   "Bolas extra",     0
            elseif key == "perturb" then val,mn,mx_,lbl,dec = perturbDeg,  0.05,3.0, "Perturbación (°)",2
            end
            sliders[key] = ui.slider(x, y, val, mn, mx_, lbl, dec)
            y = y + lineH
        end
    end
end

local function readSliders()
    launchAngle = sliders.angle   and sliders.angle.value           or launchAngle
    launchSpeed = sliders.speed   and sliders.speed.value           or launchSpeed
    ghostCount  = sliders.ghosts  and math.floor(sliders.ghosts.value)  or ghostCount
    perturbDeg  = sliders.perturb and sliders.perturb.value         or perturbDeg
end

-- ── Lifecycle ─────────────────────────────────────────────────────────────────
function billiards.load(cfg)
    config = cfg
    ui.setColors(cfg)
    margin = ui.getMargin()
    lineH  = ui.getLineH()

    fontUI    = love.graphics.newFont(13)
    fontTitle = love.graphics.newFont(12)
    fontTiny  = love.graphics.newFont(11)

    local w, h = love.graphics.getDimensions()
    panelX = w - ui.getPanelWidth() - 10
    panelY = 20
    computeTable(w, h)
    buildSliders()
end

function billiards.update(dt)
    local w, h = love.graphics.getDimensions()
    panelX = w - ui.getPanelWidth() - 10
    panelY = 20
    computeTable(w, h)

    if draggingSlider then
        readSliders()
        return
    end

    if simPaused or not launched then return end

    local dt2 = math.min(dt, 1 / 30)
    for _, b in ipairs(balls) do
        physics.step(b, dt2, tX, tY, tW, tH, obstacle, BALL_R)
        b.trail[#b.trail + 1] = { b.x, b.y }
        while #b.trail > TRAIL_MAX do
            table.remove(b.trail, 1)
        end
    end
end

-- ── Draw ──────────────────────────────────────────────────────────────────────
function billiards.draw()
    love.graphics.clear(config.BG[1], config.BG[2], config.BG[3], config.BG[4])
    local w, h = love.graphics.getDimensions()
    love.graphics.setFont(fontUI)

    -- ── Barra de título ───────────────────────────────────────────────────────
    love.graphics.setColor(0, 0, 0, 0.35)
    love.graphics.rectangle("fill", 0, 0, panelX - 4, 30)
    love.graphics.setFont(fontTitle)
    love.graphics.setColor(config.TEXT[1], config.TEXT[2], config.TEXT[3], 0.55)
    love.graphics.print(
        "Billar dinámico (Sinai)  —  sensibilidad a condiciones iniciales" ..
        "   ·   ESC menú  ·  R reiniciar  ·  P pausa  ·  ENTER lanzar",
        10, 8)
    love.graphics.setFont(fontUI)

    if simPaused then
        love.graphics.setColor(config.ACCENT[1], config.ACCENT[2], config.ACCENT[3], 0.9)
        love.graphics.print("⏸  PAUSADO", 10, h - 28)
    end

    -- ── Mesa: madera exterior ─────────────────────────────────────────────────
    love.graphics.setColor(0.28, 0.15, 0.06, 1)
    love.graphics.rectangle("fill",
        tX - CUSHION, tY - CUSHION,
        tW + CUSHION * 2, tH + CUSHION * 2, 6, 6)

    -- ── Tapete verde ─────────────────────────────────────────────────────────
    love.graphics.setColor(0.06, 0.26, 0.11, 1)
    love.graphics.rectangle("fill", tX, tY, tW, tH)

    -- Línea interior de las bandas
    love.graphics.setColor(0.09, 0.32, 0.14, 1)
    love.graphics.setLineWidth(1.5)
    love.graphics.rectangle("line", tX + 6, tY + 6, tW - 12, tH - 12)
    love.graphics.setLineWidth(1)

    -- ── Troneras (esquinas + centros de bandas largas) ────────────────────────
    local pR = 11
    love.graphics.setColor(0.03, 0.03, 0.05, 1)
    local pockets = {
        { tX,        tY        },
        { tX + tW,   tY        },
        { tX,        tY + tH   },
        { tX + tW,   tY + tH   },
        { tX + tW/2, tY        },
        { tX + tW/2, tY + tH   },
    }
    for _, p in ipairs(pockets) do
        love.graphics.circle("fill", p[1], p[2], pR)
    end

    -- ── Marcas de diamante en las bandas (decorativas) ────────────────────────
    love.graphics.setColor(0.55, 0.38, 0.18, 0.7)
    local dR = 3
    for i = 1, 3 do
        local fx = tX + tW * (i / 4)
        love.graphics.circle("fill", fx, tY - CUSHION/2, dR)
        love.graphics.circle("fill", fx, tY + tH + CUSHION/2, dR)
    end
    for i = 1, 2 do
        local fy = tY + tH * (i / 3)
        love.graphics.circle("fill", tX - CUSHION/2, fy, dR)
        love.graphics.circle("fill", tX + tW + CUSHION/2, fy, dR)
    end

    -- ── Obstáculo de Sinai (cilindro central) ─────────────────────────────────
    -- Sombra
    love.graphics.setColor(0, 0, 0, 0.45)
    love.graphics.circle("fill", obstacle.x + 3, obstacle.y + 3, obstacle.r)
    -- Cuerpo (madera oscura)
    love.graphics.setColor(0.22, 0.12, 0.05, 1)
    love.graphics.circle("fill", obstacle.x, obstacle.y, obstacle.r)
    -- Borde
    love.graphics.setColor(0.38, 0.22, 0.10, 1)
    love.graphics.setLineWidth(2.5)
    love.graphics.circle("line", obstacle.x, obstacle.y, obstacle.r)
    love.graphics.setLineWidth(1)
    -- Brillo sutil
    love.graphics.setColor(1, 1, 1, 0.05)
    love.graphics.circle("fill", obstacle.x - obstacle.r * 0.3,
                                 obstacle.y - obstacle.r * 0.3,
                                 obstacle.r * 0.45)

    -- ── Indicador de lanzamiento (cuando no hay bolas en juego) ───────────────
    if not launched then
        local lx  = tX + tW * 0.20
        local ly  = tY + tH * 0.50
        local rad = math.rad(launchAngle)
        local len = 70

        -- Dirección principal
        love.graphics.setColor(1, 1, 1, 0.55)
        love.graphics.setLineWidth(1.5)
        -- Línea discontinua
        local seg = 10
        for i = 0, seg - 1, 2 do
            local t0, t1 = i / seg, (i + 1) / seg
            love.graphics.line(
                lx + math.cos(rad) * len * t0, ly + math.sin(rad) * len * t0,
                lx + math.cos(rad) * len * t1, ly + math.sin(rad) * len * t1)
        end
        -- Punta de flecha
        local ex, ey = lx + math.cos(rad) * len, ly + math.sin(rad) * len
        love.graphics.polygon("fill",
            ex,                              ey,
            ex + math.cos(rad + 2.5) * 10,  ey + math.sin(rad + 2.5) * 10,
            ex + math.cos(rad - 2.5) * 10,  ey + math.sin(rad - 2.5) * 10)
        love.graphics.setLineWidth(1)

        -- Direcciones de los fantasmas
        for i = 1, ghostCount do
            local sign   = (i % 2 == 1) and 1 or -1
            local factor = math.ceil(i / 2)
            local ga     = math.rad(launchAngle + sign * factor * perturbDeg)
            local gc     = palette[i + 1] or palette[#palette]
            love.graphics.setColor(gc[1], gc[2], gc[3], 0.28)
            love.graphics.line(lx, ly,
                lx + math.cos(ga) * len,
                ly + math.sin(ga) * len)
        end

        -- Bola en posición de lanzamiento
        love.graphics.setColor(0.8, 0.8, 0.8, 0.6)
        love.graphics.circle("fill", lx, ly, BALL_R)
    end

    -- ── Trails ───────────────────────────────────────────────────────────────
    for _, b in ipairs(balls) do
        local n = #b.trail
        if n >= 2 then
            for i = 1, n - 1 do
                local alpha = (i / n) * 0.55
                love.graphics.setColor(b.color[1], b.color[2], b.color[3], alpha)
                love.graphics.line(
                    b.trail[i][1],   b.trail[i][2],
                    b.trail[i+1][1], b.trail[i+1][2])
            end
        end
    end

    -- ── Bolas ────────────────────────────────────────────────────────────────
    for i, b in ipairs(balls) do
        local alpha = (i == 1) and 1.0 or 0.85
        -- Sombra
        love.graphics.setColor(0, 0, 0, 0.38)
        love.graphics.circle("fill", b.x + 2, b.y + 2, BALL_R)
        -- Cuerpo
        love.graphics.setColor(b.color[1], b.color[2], b.color[3], alpha)
        love.graphics.circle("fill", b.x, b.y, BALL_R)
        -- Brillo especular
        love.graphics.setColor(1, 1, 1, 0.32)
        love.graphics.circle("fill",
            b.x - BALL_R * 0.32, b.y - BALL_R * 0.32, BALL_R * 0.38)
        -- Borde
        love.graphics.setColor(1, 1, 1, 0.12)
        love.graphics.circle("line", b.x, b.y, BALL_R)
    end

    -- ── Panel lateral ─────────────────────────────────────────────────────────
    local panelH = h - 40
    love.graphics.setColor(0.10, 0.10, 0.14, 0.97)
    love.graphics.rectangle("fill", panelX, panelY, ui.getPanelWidth(), panelH, 8, 8)
    love.graphics.setColor(config.ACCENT[1], config.ACCENT[2], config.ACCENT[3], 0.55)
    love.graphics.rectangle("line", panelX, panelY, ui.getPanelWidth(), panelH, 8, 8)

    -- Franja de cabecera
    love.graphics.setColor(
        config.ACCENT[1] * 0.2,
        config.ACCENT[2] * 0.2,
        config.ACCENT[3] * 0.25, 1)
    love.graphics.rectangle("fill", panelX, panelY, ui.getPanelWidth(), 48, 8, 8)
    love.graphics.rectangle("fill", panelX, panelY + 24, ui.getPanelWidth(), 24)

    -- Título del panel + leyenda de bolas
    love.graphics.setColor(config.TEXT[1], config.TEXT[2], config.TEXT[3], 1)
    love.graphics.printf("Billar dinámico",
        panelX + margin, panelY + 10,
        ui.getPanelWidth() - 2 * margin, "center")

    -- Dots de color (compactos, una fila)
    local dotX = panelX + margin
    local dotY = panelY + 30
    local shown = launched and #balls or (1 + ghostCount)
    love.graphics.setFont(fontTiny)
    for i = 1, shown do
        local c = palette[i] or palette[#palette]
        love.graphics.setColor(c[1], c[2], c[3], 1)
        love.graphics.circle("fill", dotX + 5, dotY + 5, 4)
        love.graphics.setColor(config.TEXT[1], config.TEXT[2], config.TEXT[3], 0.6)
        local lbl = i == 1 and "Principal" or ("Ghost " .. (i - 1))
        love.graphics.print(lbl, dotX + 13, dotY)
        dotX = dotX + 13 + love.graphics.getFont():getWidth(lbl) + 10
    end
    love.graphics.setFont(fontUI)

    -- ── Sliders con separadores ───────────────────────────────────────────────
    if sliders.angle then
        local sx = panelX + margin
        local sy = panelY + 76
        for _, sec in ipairs(sections) do
            ui.drawSection(sec.label, sx, sy, ui.getPanelWidth() - 2 * margin)
            sy = sy + 18
            for _, key in ipairs(sec.keys) do
                ui.drawSlider(sliders[key])
                sy = sy + lineH
            end
        end
    end

    -- ── Métricas de caos ──────────────────────────────────────────────────────
    -- Posición Y base: debajo de los sliders
    local metY = panelY + 76 + 2 * 18 + 4 * lineH + 10

    if launched and #balls >= 1 then
        -- Rebotes de la bola principal
        love.graphics.setFont(fontTiny)
        love.graphics.setColor(config.TEXT[1], config.TEXT[2], config.TEXT[3], 0.6)
        love.graphics.print("Rebotes (principal)", panelX + margin, metY)
        love.graphics.setColor(config.TEXT[1], config.TEXT[2], config.TEXT[3], 1)
        love.graphics.printf(tostring(balls[1].bounces),
            panelX + margin, metY,
            ui.getPanelWidth() - 2 * margin, "right")
        metY = metY + 18

        -- Barra de divergencia (solo con 2+ bolas)
        if #balls >= 2 then
            local b1, b2 = balls[1], balls[2]
            local dx  = b1.x - b2.x
            local dy  = b1.y - b2.y
            local sep = math.sqrt(dx*dx + dy*dy)
            local diag = math.sqrt(tW*tW + tH*tH)
            local t   = math.min(1, sep / (diag * 0.5))

            love.graphics.setColor(config.TEXT[1], config.TEXT[2], config.TEXT[3], 0.6)
            love.graphics.print("Divergencia", panelX + margin, metY)
            metY = metY + 14

            -- Fondo barra
            local bw = ui.getPanelWidth() - 2 * margin
            love.graphics.setColor(0.14, 0.14, 0.18, 1)
            love.graphics.rectangle("fill", panelX + margin, metY, bw, 8, 3, 3)

            -- Relleno: verde → amarillo → rojo
            local gr = math.min(1, t * 2)
            local gg = math.min(1, (1 - t) * 2)
            love.graphics.setColor(gr, gg, 0.08, 1)
            love.graphics.rectangle("fill", panelX + margin, metY, bw * t, 8, 3, 3)
            metY = metY + 18
        end
        love.graphics.setFont(fontUI)
    end

    -- ── Botones ───────────────────────────────────────────────────────────────
    local btnY  = metY + 8
    local fullW = ui.getPanelWidth() - 2 * margin
    local mx, my = love.mouse.getPosition()

    buttons.launch = ui.button(panelX + margin, btnY, fullW, 36,
                               launched and "⟳  Relanzar" or "▶  Lanzar")
    btnY = btnY + 44
    buttons.pause = ui.button(panelX + margin, btnY, fullW, 32,
                              simPaused and "▶  Reanudar" or "⏸  Pausar")

    for _, btn in pairs(buttons) do
        if btn then ui.drawButton(btn, ui.hitButton(btn, mx, my)) end
    end
end

-- ── Input ─────────────────────────────────────────────────────────────────────
function billiards.mousepressed(x, y, button)
    if button ~= 1 then return end
    if x < panelX then return end

    for _, key in ipairs(sliderOrder) do
        local s = sliders[key]
        if s and ui.hitSlider(s, x, y) then
            draggingSlider = key
            ui.sliderFromMouse(s, x)
            readSliders()
            return
        end
    end

    if buttons.launch and ui.hitButton(buttons.launch, x, y) then
        readSliders()
        launchBalls()
        return
    end
    if buttons.pause and ui.hitButton(buttons.pause, x, y) then
        simPaused = not simPaused
        return
    end
end

function billiards.mousereleased(x, y, button)
    if button == 1 then draggingSlider = nil end
end

function billiards.mousemoved(x, y)
    if draggingSlider and sliders[draggingSlider] then
        ui.sliderFromMouse(sliders[draggingSlider], x)
        readSliders()
    end
end

function billiards.keypressed(key)
    if key == "r" then
        resetAll()
        buildSliders()
    elseif key == "p" then
        simPaused = not simPaused
    elseif key == "return" or key == "space" then
        readSliders()
        launchBalls()
    end
end

function billiards.wheelmoved(x, y)
    -- zoom no aplica en billar (mesa fija), pero dejamos el hook por consistencia
end

return billiards