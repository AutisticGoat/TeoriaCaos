-- Experimento: Órbitas N-body (problema de los N cuerpos / teoría del caos).
-- Añadir cuerpos, modificar masa, posición y velocidad en tiempo real.

local orbits  = {}
local state   = require "state"
local config
local physics = require "orbits_physics"
local ui      = require "pendulum_ui"

-- ── Estado de simulación ──────────────────────────────────────────────────────
local bodies       = {}
local selectedIndex = 1
local simScale     = 1.0       -- zoom (unidades mundo → píxeles)
local simPaused    = false
local centerX, centerY

-- Constantes físicas (sobreescritas desde config en load)
local G          = 100
local softening  = 5
local trailLength = 200
local SUBSTEPS   = 6          -- sub-pasos Velocity Verlet por frame

-- ── Layout ────────────────────────────────────────────────────────────────────
local margin = 16
local lineH  = 50
local panelX, panelY

-- ── UI ────────────────────────────────────────────────────────────────────────
local sliderOrder = { "mass", "px", "py", "vx", "vy" }
local sliders     = {}
local buttons     = {}
local draggingSlider = nil

-- Secciones del panel
local sections = {
    { label = "MASA",      keys = { "mass" } },
    { label = "POSICIÓN",  keys = { "px", "py" } },
    { label = "VELOCIDAD", keys = { "vx", "vy" } },
}

-- ── Fuentes (cacheadas) ───────────────────────────────────────────────────────
local fontUI
local fontTitle
local fontTiny

-- ── Paleta ───────────────────────────────────────────────────────────────────
local palette = {
    { 1.00, 0.85, 0.40, 1 },   -- estrella: amarillo cálido
    { 0.30, 0.75, 0.95, 1 },
    { 0.40, 0.92, 0.50, 1 },
    { 0.95, 0.50, 0.25, 1 },
    { 0.72, 0.45, 0.95, 1 },
    { 0.30, 0.88, 0.82, 1 },
    { 0.95, 0.52, 0.72, 1 },
    { 0.60, 0.82, 0.30, 1 },
    { 0.90, 0.62, 0.38, 1 },
    { 0.38, 0.68, 0.95, 1 },
}

-- ── Helpers ───────────────────────────────────────────────────────────────────
local function newBody(x, y, vx, vy, mass)
    local idx = #bodies   -- antes de insertar
    return {
        x = x or 0,  y = y or 0,
        vx = vx or 0, vy = vy or 0,
        mass  = mass or 50,
        trail = {},
        color = palette[(idx % #palette) + 1],
    }
end

-- Velocidad circular alrededor del centro de masa de los demás cuerpos.
-- Aproximación: solo considera el cuerpo más masivo como atractor dominante.
local function circularVelocity(x, y, dominantMass)
    local r = math.sqrt(x*x + y*y)
    if r < 1 then return 0, 0 end
    local speed = math.sqrt(G * dominantMass / r)
    -- Dirección perpendicular al radio (sentido antihorario)
    local ux, uy = x / r, y / r
    return -uy * speed, ux * speed
end

-- Condiciones iniciales: 3 cuerpos con velocidades orbitales correctas para G=100.
-- Estrella central (masa dominante) + 2 planetas en órbitas casi-circulares
-- + 1 cuerpo perturbador en órbita excéntrica para garantizar caos.
local function initThreeBodies()
    bodies = {}
    local Mstar = 200

    -- Estrella central
    table.insert(bodies, newBody(0, 0, 0, 0, Mstar))

    -- Planeta 1: órbita casi-circular a r=100
    local vx1, vy1 = circularVelocity(100, 0, Mstar)
    table.insert(bodies, newBody(100, 0, vx1, vy1, 20))

    -- Planeta 2: órbita casi-circular a r=130, desfasado 140°
    local p2x = math.cos(math.rad(140)) * 130
    local p2y = math.sin(math.rad(140)) * 130
    local vx2, vy2 = circularVelocity(p2x, p2y, Mstar)
    table.insert(bodies, newBody(p2x, p2y, vx2, vy2, 15))

    -- Cuerpo 3: órbita excéntrica (perturbador) → garantiza caos en el sistema
    local p3x = math.cos(math.rad(260)) * 80
    local p3y = math.sin(math.rad(260)) * 80
    local vx3, vy3 = circularVelocity(p3x, p3y, Mstar)
    -- Perturbación radial del 30% para hacerlo excéntrico
    vx3 = vx3 * 1.30
    vy3 = vy3 * 1.30
    table.insert(bodies, newBody(p3x, p3y, vx3, vy3, 10))

    selectedIndex = 1
end

-- ── Sliders ───────────────────────────────────────────────────────────────────
-- Llamar solo al cambiar de cuerpo o reiniciar, NUNCA por frame.
local function buildSliders()
    local b = bodies[selectedIndex]
    if not b then return end

    local x = panelX + margin
    local y = panelY + 80

    for _, sec in ipairs(sections) do
        y = y + 18
        for _, key in ipairs(sec.keys) do
            local val, mn, mx_, lbl, dec
            if     key == "mass" then val, mn, mx_, lbl, dec = b.mass, 1,    500,  "Masa",        1
            elseif key == "px"   then val, mn, mx_, lbl, dec = b.x,   -400,  400,  "Pos. X",      0
            elseif key == "py"   then val, mn, mx_, lbl, dec = b.y,   -400,  400,  "Pos. Y",      0
            elseif key == "vx"   then val, mn, mx_, lbl, dec = b.vx,  -20,   20,   "Velocidad X", 2
            elseif key == "vy"   then val, mn, mx_, lbl, dec = b.vy,  -20,   20,   "Velocidad Y", 2
            end
            sliders[key] = ui.slider(x, y, val, mn, mx_, lbl, dec)
            y = y + lineH
        end
    end
end

local function applySliders()
    local b = bodies[selectedIndex]
    if not b or not sliders.mass then return end
    b.mass = sliders.mass.value
    b.x    = sliders.px.value
    b.y    = sliders.py.value
    b.vx   = sliders.vx.value
    b.vy   = sliders.vy.value
end

local function syncSliders()
    local b = bodies[selectedIndex]
    if not b or not sliders.mass then return end
    ui.updateSlider(sliders.mass, b.mass)
    ui.updateSlider(sliders.px,  b.x)
    ui.updateSlider(sliders.py,  b.y)
    ui.updateSlider(sliders.vx,  b.vx)
    ui.updateSlider(sliders.vy,  b.vy)
end

-- ── Lifecycle ─────────────────────────────────────────────────────────────────
function orbits.load(cfg)
    config      = cfg
    G           = cfg.ORBITS.G           or 100
    softening   = cfg.ORBITS.MIN_DIST    or 5
    trailLength = cfg.ORBITS.TRAIL_LENGTH or 200
    ui.setColors(cfg)

    margin = ui.getMargin()
    lineH  = ui.getLineH()

    fontUI    = love.graphics.newFont(13)
    fontTitle = love.graphics.newFont(12)
    fontTiny  = love.graphics.newFont(11)

    local w, h = love.graphics.getDimensions()
    panelX  = w - ui.getPanelWidth() - 10
    panelY  = 20
    centerX = w / 2
    centerY = h / 2

    initThreeBodies()
    buildSliders()
end

function orbits.update(dt)
    local w, h = love.graphics.getDimensions()
    centerX = w / 2
    centerY = h / 2
    panelX  = w - ui.getPanelWidth() - 10
    panelY  = 20

    if #bodies == 0 then return end
    if selectedIndex > #bodies then
        selectedIndex = #bodies
        buildSliders()
    end

    if draggingSlider then
        applySliders()
        return
    end

    if simPaused then return end

    -- Integración con sub-pasos para estabilidad
    physics.stepN(bodies, G, math.min(dt, 1/30), softening, SUBSTEPS)

    -- Guardar trail en coordenadas MUNDO (no pantalla)
    -- así el zoom no desplaza el historial
    for _, b in ipairs(bodies) do
        b.trail[#b.trail + 1] = { b.x, b.y }
        while #b.trail > trailLength do
            table.remove(b.trail, 1)
        end
    end
end

-- ── Draw ──────────────────────────────────────────────────────────────────────
function orbits.draw()
    love.graphics.clear(config.BG[1], config.BG[2], config.BG[3], config.BG[4])

    local w, h = love.graphics.getDimensions()
    love.graphics.setFont(fontUI)

    -- ── Barra de título ───────────────────────────────────────────────────────
    love.graphics.setColor(0, 0, 0, 0.35)
    love.graphics.rectangle("fill", 0, 0, panelX - 4, 30)
    love.graphics.setColor(config.TEXT[1], config.TEXT[2], config.TEXT[3], 0.55)
    love.graphics.setFont(fontTitle)
    love.graphics.print(
        "Órbitas N-body — problema de los N cuerpos   ·   ESC menú  ·  R reiniciar  ·  P pausa  ·  rueda zoom",
        10, 8)
    love.graphics.setFont(fontUI)

    if simPaused then
        love.graphics.setColor(config.ACCENT[1], config.ACCENT[2], config.ACCENT[3], 0.9)
        love.graphics.print("⏸  PAUSADO", 10, h - 28)
    end

    -- ── Guía espacial: círculos de referencia y ejes ─────────────────────────
    love.graphics.setColor(1, 1, 1, 0.04)
    for _, r in ipairs({ 80, 150, 230, 320 }) do
        love.graphics.circle("line", centerX, centerY, r * simScale)
    end
    love.graphics.setColor(1, 1, 1, 0.06)
    love.graphics.line(centerX - 20, centerY, centerX + 20, centerY)
    love.graphics.line(centerX, centerY - 20, centerX, centerY + 20)

    -- ── Trails (coordenadas mundo → pantalla en tiempo de dibujo) ─────────────
    for _, b in ipairs(bodies) do
        local n = #b.trail
        if n >= 2 then
            for i = 1, n - 1 do
                local alpha = (i / n) * (config.ORBITS and config.ORBITS.TRAIL_ALPHA or 0.45)
                love.graphics.setColor(b.color[1], b.color[2], b.color[3], alpha)
                local x0 = centerX + b.trail[i][1]   * simScale
                local y0 = centerY + b.trail[i][2]   * simScale
                local x1 = centerX + b.trail[i+1][1] * simScale
                local y1 = centerY + b.trail[i+1][2] * simScale
                love.graphics.line(x0, y0, x1, y1)
            end
        end
    end

    -- ── Cuerpos ───────────────────────────────────────────────────────────────
    for i, b in ipairs(bodies) do
        local sx = centerX + b.x * simScale
        local sy = centerY + b.y * simScale
        local radius = 4 + math.sqrt(b.mass) * 0.55

        -- Halo (para cuerpos masivos / estrella)
        if b.mass > 100 then
            love.graphics.setColor(b.color[1], b.color[2], b.color[3], 0.12)
            love.graphics.circle("fill", sx, sy, radius * 2.8)
            love.graphics.setColor(b.color[1], b.color[2], b.color[3], 0.22)
            love.graphics.circle("fill", sx, sy, radius * 1.8)
        end

        -- Sombra
        love.graphics.setColor(0, 0, 0, 0.35)
        love.graphics.circle("fill", sx + 2, sy + 2, radius)

        -- Cuerpo principal
        love.graphics.setColor(b.color[1], b.color[2], b.color[3], 1)
        love.graphics.circle("fill", sx, sy, radius)

        -- Brillo
        love.graphics.setColor(1, 1, 1, 0.18)
        love.graphics.circle("line", sx, sy, radius)

        -- Anillo de selección
        if i == selectedIndex then
            love.graphics.setColor(1, 1, 1, 0.7)
            love.graphics.circle("line", sx, sy, radius + 5)
            love.graphics.setColor(1, 1, 1, 0.2)
            love.graphics.circle("line", sx, sy, radius + 8)
        end
    end

    -- ── Panel lateral ─────────────────────────────────────────────────────────
    local panelH = h - 40
    love.graphics.setColor(0.10, 0.10, 0.14, 0.97)
    love.graphics.rectangle("fill", panelX, panelY, ui.getPanelWidth(), panelH, 8, 8)

    local selC = bodies[selectedIndex] and bodies[selectedIndex].color or config.ACCENT
    love.graphics.setColor(selC[1], selC[2], selC[3], 0.55)
    love.graphics.rectangle("line", panelX, panelY, ui.getPanelWidth(), panelH, 8, 8)

    -- Franja de color en cabecera
    love.graphics.setColor(selC[1], selC[2], selC[3], 0.18)
    love.graphics.rectangle("fill", panelX, panelY, ui.getPanelWidth(), 48, 8, 8)
    love.graphics.rectangle("fill", panelX, panelY + 24, ui.getPanelWidth(), 24)

    -- ── Selector de cuerpo ────────────────────────────────────────────────────
    local arrowSz = 24
    local arrowY  = panelY + 10
    local centerPX = panelX + ui.getPanelWidth() / 2

    buttons.prev = ui.button(panelX + margin,                                  arrowY, arrowSz, arrowSz, "‹")
    buttons.next = ui.button(panelX + ui.getPanelWidth() - margin - arrowSz,  arrowY, arrowSz, arrowSz, "›")

    love.graphics.setColor(selC[1], selC[2], selC[3], 1)
    love.graphics.printf(
        "Cuerpo " .. selectedIndex .. " / " .. #bodies,
        panelX + margin + arrowSz + 4,
        arrowY + 4,
        ui.getPanelWidth() - 2 * (margin + arrowSz + 4),
        "center")

    -- Puntos indicadores
    local dotR   = 4
    local dotY   = arrowY + arrowSz + 10
    local totalW = #bodies * (dotR * 2 + 5) - 5
    local dotX   = centerPX - totalW / 2 + dotR
    for i, b in ipairs(bodies) do
        if i == selectedIndex then
            love.graphics.setColor(b.color[1], b.color[2], b.color[3], 1)
            love.graphics.circle("fill", dotX, dotY, dotR)
        else
            love.graphics.setColor(b.color[1], b.color[2], b.color[3], 0.3)
            love.graphics.circle("fill", dotX, dotY, dotR - 1)
            love.graphics.setColor(b.color[1], b.color[2], b.color[3], 0.5)
            love.graphics.circle("line", dotX, dotY, dotR - 1)
        end
        dotX = dotX + dotR * 2 + 5
    end

    -- ── Sliders con separadores ───────────────────────────────────────────────
    if sliders.mass then
        local sx = panelX + margin
        local sy = panelY + 80
        for _, sec in ipairs(sections) do
            ui.drawSection(sec.label, sx, sy, ui.getPanelWidth() - 2 * margin)
            sy = sy + 18
            for _, key in ipairs(sec.keys) do
                ui.drawSlider(sliders[key])
                sy = sy + lineH
            end
        end
    end

    -- ── Energía total (indicador de estabilidad numérica) ─────────────────────
    -- Verde = conservando bien; rojo = integrador perdiendo energía
    if not simPaused and #bodies >= 2 then
        local E   = physics.totalEnergy(bodies, G, softening)
        love.graphics.setFont(fontTiny)
        love.graphics.setColor(0.4, 0.4, 0.45, 0.9)
        love.graphics.print(string.format("E = %.0f", E),
            panelX + margin,
            panelY + 80 + 3 * 18 + 5 * lineH + 4)
        love.graphics.setFont(fontUI)
    end

    -- ── Botones de acción ─────────────────────────────────────────────────────
    -- 3 secciones × 18 + 5 sliders × lineH + cabecera 80 + margen
    local btnY  = panelY + 80 + 3 * 18 + 5 * lineH + 28
    local halfW = (ui.getPanelWidth() - 2 * margin - 8) / 2
    local mx, my = love.mouse.getPosition()

    buttons.add   = ui.button(panelX + margin,             btnY, halfW, 34, "+ Cuerpo")
    buttons.del   = ui.button(panelX + margin + halfW + 8, btnY, halfW, 34, "− Cuerpo")
    btnY = btnY + 42
    buttons.reset = ui.button(panelX + margin, btnY,
                              ui.getPanelWidth() - 2 * margin, 32, "Reiniciar (3 cuerpos)")
    btnY = btnY + 40
    buttons.pause = ui.button(panelX + margin, btnY,
                              ui.getPanelWidth() - 2 * margin, 32,
                              simPaused and "▶  Reanudar" or "⏸  Pausar")

    for _, btn in pairs(buttons) do
        if btn then ui.drawButton(btn, ui.hitButton(btn, mx, my)) end
    end
end

-- ── Input ─────────────────────────────────────────────────────────────────────
function orbits.mousepressed(x, y, button)
    if button ~= 1 then return end
    if x < panelX then return end

    for _, key in ipairs(sliderOrder) do
        local s = sliders[key]
        if s and ui.hitSlider(s, x, y) then
            draggingSlider = key
            ui.sliderFromMouse(s, x)
            applySliders()
            return
        end
    end

    if buttons.prev and ui.hitButton(buttons.prev, x, y) then
        if #bodies > 1 then
            selectedIndex = (selectedIndex - 2) % #bodies + 1
            syncSliders()
            buildSliders()
        end
        return
    end
    if buttons.next and ui.hitButton(buttons.next, x, y) then
        if #bodies > 1 then
            selectedIndex = selectedIndex % #bodies + 1
            syncSliders()
            buildSliders()
        end
        return
    end
    if buttons.add and ui.hitButton(buttons.add, x, y) then
        if #bodies >= (config.ORBITS.MAX_BODIES or 10) then return end
        local angle = math.random() * math.pi * 2
        local r     = 80 + math.random() * 150
        local px    = math.cos(angle) * r
        local py    = math.sin(angle) * r
        local vx, vy = circularVelocity(px, py, bodies[1] and bodies[1].mass or 200)
        local mass  = 10 + math.random() * 30
        table.insert(bodies, newBody(px, py, vx, vy, mass))
        selectedIndex = #bodies
        buildSliders()
        return
    end
    if buttons.del and ui.hitButton(buttons.del, x, y) then
        if #bodies <= 1 then return end
        table.remove(bodies, selectedIndex)
        if selectedIndex > #bodies then selectedIndex = #bodies end
        buildSliders()
        return
    end
    if buttons.reset and ui.hitButton(buttons.reset, x, y) then
        initThreeBodies()
        buildSliders()
        return
    end
    if buttons.pause and ui.hitButton(buttons.pause, x, y) then
        simPaused = not simPaused
        return
    end
end

function orbits.mousereleased(x, y, button)
    if button == 1 then draggingSlider = nil end
end

function orbits.mousemoved(x, y)
    if draggingSlider and sliders[draggingSlider] then
        ui.sliderFromMouse(sliders[draggingSlider], x)
        applySliders()
    end
end

function orbits.keypressed(key)
    if key == "r" then
        initThreeBodies()
        buildSliders()
    elseif key == "p" then
        simPaused = not simPaused
    elseif key == "left" and #bodies > 1 then
        selectedIndex = (selectedIndex - 2) % #bodies + 1
        syncSliders()
        buildSliders()
    elseif key == "right" and #bodies > 1 then
        selectedIndex = selectedIndex % #bodies + 1
        syncSliders()
        buildSliders()
    elseif key >= "1" and key <= "9" then
        local n = tonumber(key)
        if n <= #bodies then
            selectedIndex = n
            buildSliders()
        end
    end
end

function orbits.wheelmoved(x, y)
    simScale = y > 0
        and math.min(4.0, simScale * 1.12)
        or  math.max(0.2, simScale / 1.12)
end

return orbits