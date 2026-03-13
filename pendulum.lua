-- Experimento: Péndulo doble (teoría del caos).
-- Múltiples péndulos, cada uno con masa, longitud y velocidad ajustables.

local pendulum = {}
local state    = require "state"
local config
local physics  = require "pendulum_physics"
local ui       = require "pendulum_ui"

-- ── Estado de simulación ──────────────────────────────────────────────────────
local pendulums    = {}
local selectedIndex = 1
local scale        = 45        -- píxeles por unidad de longitud
local originX, originY
local trailLength  = 400
local gravity      = 9.81
local simPaused    = false

-- ── Layout (se leen desde ui en load) ─────────────────────────────────────────
local margin = 16
local lineH  = 50
local panelX, panelY

-- ── UI ────────────────────────────────────────────────────────────────────────
-- sliderOrder garantiza que los sliders siempre se dibujen en el mismo orden,
-- ya que pairs() en una tabla no garantiza orden consistente.
local sliderOrder = { "m1","m2","L1","L2","omega1","omega2","theta1","theta2" }
local sliders      = {}
local buttons      = {}
local draggingSlider = nil

-- ── Fuentes (cacheadas en load, no recreadas por frame) ───────────────────────
local fontUI    -- 13px para labels y botones
local fontTitle -- 12px para el título de pantalla
local fontTiny  -- 11px para anotaciones pequeñas

-- ── Paleta de colores para péndulos ──────────────────────────────────────────
local palette = {
    { 0.22, 0.72, 0.92, 1 },
    { 0.92, 0.38, 0.28, 1 },
    { 0.35, 0.90, 0.50, 1 },
    { 0.95, 0.72, 0.18, 1 },
    { 0.72, 0.38, 0.92, 1 },
    { 0.25, 0.90, 0.80, 1 },
    { 0.92, 0.48, 0.70, 1 },
    { 0.58, 0.82, 0.28, 1 },
}

-- ── Secciones del panel: agrupan sliders con separadores visuales ─────────────
-- Cada entrada: { label, claves de sliders en ese grupo }
local sections = {
    { label = "MASA",      keys = { "m1", "m2" } },
    { label = "LONGITUD",  keys = { "L1", "L2" } },
    { label = "VELOCIDAD", keys = { "omega1", "omega2" } },
    { label = "ÁNGULO",    keys = { "theta1", "theta2" } },
}

-- ── Helpers ───────────────────────────────────────────────────────────────────
local function newPendulum(m1, m2, L1, L2, theta1, theta2, omega1, omega2)
    return {
        m1 = m1 or 1,  m2 = m2 or 1,
        L1 = L1 or 1.2, L2 = L2 or 1.0,
        theta1 = theta1 or math.pi / 2,
        theta2 = theta2 or math.pi / 2,
        omega1 = omega1 or 0,
        omega2 = omega2 or 0,
        trail  = {},
        color  = palette[(#pendulums % #palette) + 1],
    }
end

local function addPendulum()
    if #pendulums >= config.PENDULUM.MAX_PENDULUMS then return end
    local p = pendulums[1]
    if p then
        pendulums[#pendulums + 1] = newPendulum(
            p.m1, p.m2, p.L1, p.L2,
            p.theta1 + 0.02, p.theta2, p.omega1, p.omega2)
    else
        pendulums[1] = newPendulum()
    end
    selectedIndex = #pendulums
end

-- buildSliders: construye los objetos slider para el péndulo seleccionado.
-- IMPORTANTE: llamar solo al cambiar de péndulo / reiniciar, nunca por frame.
local function buildSliders()
    local p = pendulums[selectedIndex]
    if not p then return end

    local x = panelX + margin
    -- La y inicial deja espacio para: cabecera del panel + selector + dots + separador
    local y = panelY + 80

    -- Iterar por secciones para insertar separadores entre grupos
    for _, sec in ipairs(sections) do
        y = y + 18   -- espacio para el separador de sección
        for _, key in ipairs(sec.keys) do
            local val, mn, mx_, lbl, dec
            if     key == "m1"     then val, mn, mx_, lbl, dec = p.m1,              0.1,  5,   "Masa 1 (kg)",    2
            elseif key == "m2"     then val, mn, mx_, lbl, dec = p.m2,              0.1,  5,   "Masa 2 (kg)",    2
            elseif key == "L1"     then val, mn, mx_, lbl, dec = p.L1,              0.2,  3,   "Longitud 1",     2
            elseif key == "L2"     then val, mn, mx_, lbl, dec = p.L2,              0.2,  3,   "Longitud 2",     2
            elseif key == "omega1" then val, mn, mx_, lbl, dec = p.omega1,          -8,   8,   "Vel. angular 1", 2
            elseif key == "omega2" then val, mn, mx_, lbl, dec = p.omega2,          -8,   8,   "Vel. angular 2", 2
            elseif key == "theta1" then val, mn, mx_, lbl, dec = math.deg(p.theta1),-180, 180, "Ángulo 1 (°)",   1
            elseif key == "theta2" then val, mn, mx_, lbl, dec = math.deg(p.theta2),-180, 180, "Ángulo 2 (°)",   1
            end
            sliders[key] = ui.slider(x, y, val, mn, mx_, lbl, dec)
            y = y + lineH
        end
    end
end

local function applySlidersToPendulum()
    local p = pendulums[selectedIndex]
    if not p or not sliders.m1 then return end
    p.m1    = sliders.m1.value
    p.m2    = sliders.m2.value
    p.L1    = sliders.L1.value
    p.L2    = sliders.L2.value
    p.omega1 = sliders.omega1.value
    p.omega2 = sliders.omega2.value
    p.theta1 = math.rad(sliders.theta1.value)
    p.theta2 = math.rad(sliders.theta2.value)
end

local function syncSlidersFromPendulum()
    local p = pendulums[selectedIndex]
    if not p or not sliders.m1 then return end
    ui.updateSlider(sliders.m1,     p.m1)
    ui.updateSlider(sliders.m2,     p.m2)
    ui.updateSlider(sliders.L1,     p.L1)
    ui.updateSlider(sliders.L2,     p.L2)
    ui.updateSlider(sliders.omega1, p.omega1)
    ui.updateSlider(sliders.omega2, p.omega2)
    ui.updateSlider(sliders.theta1, math.deg(p.theta1))
    ui.updateSlider(sliders.theta2, math.deg(p.theta2))
end

local function resetPendulums()
    pendulums = {}
    addPendulum()
    selectedIndex = 1
    buildSliders()
end

-- ── Lifecycle ─────────────────────────────────────────────────────────────────
function pendulum.load(cfg)
    config = cfg
    trailLength = cfg.PENDULUM.TRAIL_LENGTH or 400
    gravity     = cfg.PENDULUM.GRAVITY      or 9.81
    ui.setColors(cfg)

    margin = ui.getMargin()
    lineH  = ui.getLineH()

    -- Cachear fuentes una sola vez
    fontUI    = love.graphics.newFont(13)
    fontTitle = love.graphics.newFont(12)
    fontTiny  = love.graphics.newFont(11)

    local w, h = love.graphics.getDimensions()
    panelX = w - ui.getPanelWidth() - 10
    panelY = 20

    resetPendulums()
end

function pendulum.update(dt)
    local w, h = love.graphics.getDimensions()
    originX = w / 2
    originY = h * 0.22
    panelX  = w - ui.getPanelWidth() - 10
    panelY  = 20

    if not pendulums[selectedIndex] then
        selectedIndex = math.max(1, #pendulums)
        buildSliders()
    end

    if simPaused then return end

    for _, p in ipairs(pendulums) do
        p.theta1, p.theta2, p.omega1, p.omega2 = physics.step(
            p.theta1, p.theta2, p.omega1, p.omega2,
            p.m1, p.m2, p.L1, p.L2, gravity, math.min(dt, 1/60))
        local _, _, x2, y2 = physics.positions(
            p.theta1, p.theta2, p.L1, p.L2, scale, originX, originY)
        p.trail[#p.trail + 1] = { x2, y2 }
        while #p.trail > trailLength do
            table.remove(p.trail, 1)
        end
    end
end

-- ── Draw ──────────────────────────────────────────────────────────────────────
function pendulum.draw()
    love.graphics.clear(config.BG[1], config.BG[2], config.BG[3], config.BG[4])

    local w, h = love.graphics.getDimensions()
    love.graphics.setFont(fontUI)

    -- ── Barra de título superior ──────────────────────────────────────────────
    love.graphics.setColor(0, 0, 0, 0.35)
    love.graphics.rectangle("fill", 0, 0, panelX - 4, 30)

    love.graphics.setColor(config.TEXT[1], config.TEXT[2], config.TEXT[3], 0.55)
    love.graphics.setFont(fontTitle)
    love.graphics.print(
        "Péndulo doble — caos determinista   ·   ESC menú  ·  R reiniciar  ·  P pausa  ·  rueda zoom",
        10, 8)
    love.graphics.setFont(fontUI)

    -- Indicador de pausa (esquina superior izquierda del área de simulación)
    if simPaused then
        love.graphics.setColor(config.ACCENT[1], config.ACCENT[2], config.ACCENT[3], 0.9)
        love.graphics.print("⏸  PAUSADO", 10, h - 28)
    end

    -- ── Trails ───────────────────────────────────────────────────────────────
    for _, p in ipairs(pendulums) do
        if #p.trail >= 2 then
            for i = 1, #p.trail - 1 do
                local alpha = (i / #p.trail) * (config.PENDULUM.TRAIL_ALPHA or 0.5)
                love.graphics.setColor(p.color[1], p.color[2], p.color[3], alpha)
                love.graphics.line(p.trail[i][1], p.trail[i][2],
                                   p.trail[i+1][1], p.trail[i+1][2])
            end
        end
    end

    -- ── Varillas y masas ──────────────────────────────────────────────────────
    for i, p in ipairs(pendulums) do
        local x1, y1, x2, y2 = physics.positions(
            p.theta1, p.theta2, p.L1, p.L2, scale, originX, originY)
        love.graphics.setColor(p.color[1], p.color[2], p.color[3], 1)
        love.graphics.setLineWidth(i == selectedIndex and 2.5 or 1.5)
        love.graphics.line(originX, originY, x1, y1)
        love.graphics.line(x1, y1, x2, y2)

        -- Masa 1
        local r1 = 7 + p.m1 * 2
        love.graphics.setColor(p.color[1] * 0.6, p.color[2] * 0.6, p.color[3] * 0.6, 1)
        love.graphics.circle("fill", x1, y1, r1 + 2)   -- sombra
        love.graphics.setColor(p.color[1], p.color[2], p.color[3], 1)
        love.graphics.circle("fill", x1, y1, r1)
        love.graphics.setColor(1, 1, 1, 0.15)
        love.graphics.circle("line", x1, y1, r1)

        -- Masa 2
        local r2 = 7 + p.m2 * 2
        love.graphics.setColor(p.color[1] * 0.6, p.color[2] * 0.6, p.color[3] * 0.6, 1)
        love.graphics.circle("fill", x2, y2, r2 + 2)
        love.graphics.setColor(p.color[1], p.color[2], p.color[3], 1)
        love.graphics.circle("fill", x2, y2, r2)
        love.graphics.setColor(1, 1, 1, 0.15)
        love.graphics.circle("line", x2, y2, r2)
    end
    love.graphics.setLineWidth(1)

    -- ── Pivote ────────────────────────────────────────────────────────────────
    -- Cruz de guía
    love.graphics.setColor(0.4, 0.4, 0.45, 0.3)
    love.graphics.line(originX - 14, originY, originX + 14, originY)
    love.graphics.line(originX, originY - 14, originX, originY + 14)
    -- Aro exterior
    love.graphics.setColor(0.5, 0.5, 0.55, 0.6)
    love.graphics.circle("line", originX, originY, 7)
    -- Centro sólido
    love.graphics.setColor(0.7, 0.7, 0.75, 1)
    love.graphics.circle("fill", originX, originY, 5)

    -- ── Panel lateral ─────────────────────────────────────────────────────────
    local panelH = h - 40
    love.graphics.setColor(0.10, 0.10, 0.14, 0.97)
    love.graphics.rectangle("fill", panelX, panelY, ui.getPanelWidth(), panelH, 8, 8)

    -- Borde con color del péndulo seleccionado
    local selC = pendulums[selectedIndex] and pendulums[selectedIndex].color or config.ACCENT
    love.graphics.setColor(selC[1], selC[2], selC[3], 0.55)
    love.graphics.rectangle("line", panelX, panelY, ui.getPanelWidth(), panelH, 8, 8)

    -- Franja de color en la parte superior del panel
    love.graphics.setColor(selC[1], selC[2], selC[3], 0.18)
    love.graphics.rectangle("fill", panelX, panelY, ui.getPanelWidth(), 48, 8, 8)
    love.graphics.rectangle("fill", panelX, panelY + 24, ui.getPanelWidth(), 24)  -- cuadrar abajo

    -- ── Selector de péndulo: [ < ]  Péndulo N/Total  [ > ] ───────────────────
    local arrowSz = 24
    local arrowY  = panelY + 10
    local centerX = panelX + ui.getPanelWidth() / 2

    buttons.prev = ui.button(panelX + margin,                                  arrowY, arrowSz, arrowSz, "‹")
    buttons.next = ui.button(panelX + ui.getPanelWidth() - margin - arrowSz,  arrowY, arrowSz, arrowSz, "›")

    love.graphics.setColor(selC[1], selC[2], selC[3], 1)
    love.graphics.printf(
        "Péndulo " .. selectedIndex .. " / " .. #pendulums,
        panelX + margin + arrowSz + 4,
        arrowY + 4,
        ui.getPanelWidth() - 2 * (margin + arrowSz + 4),
        "center")

    -- Puntos indicadores (uno por péndulo)
    local dotR   = 4
    local dotY   = arrowY + arrowSz + 10
    local totalW = #pendulums * (dotR * 2 + 5) - 5
    local dotX   = centerX - totalW / 2 + dotR
    for i, p in ipairs(pendulums) do
        if i == selectedIndex then
            love.graphics.setColor(p.color[1], p.color[2], p.color[3], 1)
            love.graphics.circle("fill", dotX, dotY, dotR)
        else
            love.graphics.setColor(p.color[1], p.color[2], p.color[3], 0.3)
            love.graphics.circle("fill", dotX, dotY, dotR - 1)
            love.graphics.setColor(p.color[1], p.color[2], p.color[3], 0.5)
            love.graphics.circle("line", dotX, dotY, dotR - 1)
        end
        dotX = dotX + dotR * 2 + 5
    end

    -- ── Sliders con separadores de sección ───────────────────────────────────
    if sliders.m1 then
        local sx = panelX + margin
        -- Recalcular posiciones de los separadores para dibujarlos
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

    -- ── Botones de acción ─────────────────────────────────────────────────────
    -- Posición dinámica: debajo del último slider
    -- 4 secciones × 18px separador + 8 sliders × lineH + cabecera
    local btnY = panelY + 80 + 4 * 18 + 8 * lineH + 14
    local halfW = (ui.getPanelWidth() - 2 * margin - 8) / 2
    local mx, my = love.mouse.getPosition()

    buttons.add   = ui.button(panelX + margin,             btnY, halfW, 34, "+ Péndulo")
    buttons.reset = ui.button(panelX + margin + halfW + 8, btnY, halfW, 34, "Reiniciar")
    btnY = btnY + 42
    buttons.pause = ui.button(panelX + margin, btnY,
                              ui.getPanelWidth() - 2 * margin, 32,
                              simPaused and "▶  Reanudar" or "⏸  Pausar")

    for _, btn in pairs(buttons) do
        if btn then
            ui.drawButton(btn, ui.hitButton(btn, mx, my))
        end
    end
end

-- ── Input ─────────────────────────────────────────────────────────────────────
function pendulum.mousepressed(x, y, button)
    if button ~= 1 then return end
    if x < panelX then return end

    for _, key in ipairs(sliderOrder) do
        local s = sliders[key]
        if s and ui.hitSlider(s, x, y) then
            draggingSlider = key
            ui.sliderFromMouse(s, x)
            applySlidersToPendulum()
            return
        end
    end

    if buttons.prev and ui.hitButton(buttons.prev, x, y) then
        if #pendulums > 1 then
            selectedIndex = (selectedIndex - 2) % #pendulums + 1
            syncSlidersFromPendulum()
            buildSliders()
        end
        return
    end
    if buttons.next and ui.hitButton(buttons.next, x, y) then
        if #pendulums > 1 then
            selectedIndex = selectedIndex % #pendulums + 1
            syncSlidersFromPendulum()
            buildSliders()
        end
        return
    end
    if buttons.add and ui.hitButton(buttons.add, x, y) then
        addPendulum()
        buildSliders()
        return
    end
    if buttons.reset and ui.hitButton(buttons.reset, x, y) then
        resetPendulums()
        return
    end
    if buttons.pause and ui.hitButton(buttons.pause, x, y) then
        simPaused = not simPaused
        return
    end
end

function pendulum.mousereleased(x, y, button)
    if button == 1 then
        draggingSlider = nil
    end
end

function pendulum.mousemoved(x, y)
    if draggingSlider and sliders[draggingSlider] then
        ui.sliderFromMouse(sliders[draggingSlider], x)
        applySlidersToPendulum()
    end
end

function pendulum.keypressed(key)
    if key == "r" then
        resetPendulums()
    elseif key == "p" then
        simPaused = not simPaused
    elseif key == "left" and #pendulums > 1 then
        selectedIndex = (selectedIndex - 2) % #pendulums + 1
        syncSlidersFromPendulum()
        buildSliders()
    elseif key == "right" and #pendulums > 1 then
        selectedIndex = selectedIndex % #pendulums + 1
        syncSlidersFromPendulum()
        buildSliders()
    end
end

function pendulum.wheelmoved(x, y)
    scale = y > 0 and math.min(120, scale + 5) or math.max(20, scale - 5)
end

return pendulum