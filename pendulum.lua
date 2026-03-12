-- Experimento: Péndulo doble (teoría del caos).
-- Múltiples péndulos, cada uno con masa, longitud y velocidad ajustables.

local pendulum = {}
local state = require "state"
local config
local physics = require "pendulum_physics"
local ui = require "pendulum_ui"

-- Lista de péndulos. Cada uno: m1, m2, L1, L2, theta1, theta2, omega1, omega2, trail {}, color
local pendulums = {}
local selectedIndex = 1
local scale = 45      -- píxeles por unidad de longitud
local originX, originY
local trailLength = 400
local gravity = 9.81
local margin = 0
local lineH = 0

-- UI
local panelX, panelY
local sliders = {}
local buttons = {}
local draggingSlider = nil
local simPaused = false

-- Colores para cada péndulo (variación para distinguir)
local palette = {
    { 0.2, 0.7, 0.9, 1 },
    { 0.9, 0.4, 0.3, 1 },
    { 0.4, 0.9, 0.5, 1 },
    { 0.9, 0.7, 0.2, 1 },
    { 0.7, 0.4, 0.9, 1 },
    { 0.3, 0.9, 0.8, 1 },
    { 0.9, 0.5, 0.7, 1 },
    { 0.6, 0.8, 0.3, 1 },
}

local function newPendulum(m1, m2, L1, L2, theta1, theta2, omega1, omega2)
    return {
        m1 = m1 or 1, m2 = m2 or 1,
        L1 = L1 or 1.2, L2 = L2 or 1.0,
        theta1 = theta1 or math.pi/2, theta2 = theta2 or math.pi/2,
        omega1 = omega1 or 0, omega2 = omega2 or 0,
        trail = {},
        color = palette[(#pendulums % #palette) + 1],
    }
end

local function addPendulum()
    if #pendulums >= config.PENDULUM.MAX_PENDULUMS then return end
    local p = pendulums[1]
    local base = p and { m1 = p.m1, m2 = p.m2, L1 = p.L1, L2 = p.L2, theta1 = p.theta1, theta2 = p.theta2, omega1 = p.omega1, omega2 = p.omega2 } or nil
    if base then
        -- Pequeña perturbación en ángulo para mostrar sensibilidad al caos
        pendulums[#pendulums + 1] = newPendulum(base.m1, base.m2, base.L1, base.L2, base.theta1 + 0.02, base.theta2, base.omega1, base.omega2)
    else
        pendulums[1] = newPendulum(1, 1, 1.2, 1.0, math.pi/2, math.pi/2, 0, 0)
    end
    selectedIndex = #pendulums
end

local function resetPendulums()
    pendulums = {}
    addPendulum()
    selectedIndex = 1
end

local function buildSliders()
    local p = pendulums[selectedIndex]
    if not p then return end
    local x, y = panelX + margin, panelY + 120
    sliders.m1 = ui.slider(x, y, p.m1, 0.1, 5, "Masa 1 (kg)", 2)
    y = y + lineH
    sliders.m2 = ui.slider(x, y, p.m2, 0.1, 5, "Masa 2 (kg)", 2)
    y = y + lineH
    sliders.L1 = ui.slider(x, y, p.L1, 0.2, 3, "Longitud 1", 2)
    y = y + lineH
    sliders.L2 = ui.slider(x, y, p.L2, 0.2, 3, "Longitud 2", 2)
    y = y + lineH
    sliders.omega1 = ui.slider(x, y, p.omega1, -8, 8, "Vel. angular 1", 2)
    y = y + lineH
    sliders.omega2 = ui.slider(x, y, p.omega2, -8, 8, "Vel. angular 2", 2)
    y = y + lineH
    sliders.theta1 = ui.slider(x, y, math.deg(p.theta1), -180, 180, "Ángulo 1 (°)", 1)
    y = y + lineH
    sliders.theta2 = ui.slider(x, y, math.deg(p.theta2), -180, 180, "Ángulo 2 (°)", 1)
end

local function applySlidersToPendulum()
    local p = pendulums[selectedIndex]
    if not p or not sliders.m1 then return end
    p.m1 = sliders.m1.value
    p.m2 = sliders.m2.value
    p.L1 = sliders.L1.value
    p.L2 = sliders.L2.value
    p.omega1 = sliders.omega1.value
    p.omega2 = sliders.omega2.value
    p.theta1 = math.rad(sliders.theta1.value)
    p.theta2 = math.rad(sliders.theta2.value)
end

local function syncSlidersFromPendulum()
    local p = pendulums[selectedIndex]
    if not p or not sliders.m1 then return end
    ui.updateSlider(sliders.m1, p.m1)
    ui.updateSlider(sliders.m2, p.m2)
    ui.updateSlider(sliders.L1, p.L1)
    ui.updateSlider(sliders.L2, p.L2)
    ui.updateSlider(sliders.omega1, p.omega1)
    ui.updateSlider(sliders.omega2, p.omega2)
    ui.updateSlider(sliders.theta1, math.deg(p.theta1))
    ui.updateSlider(sliders.theta2, math.deg(p.theta2))
end

function pendulum.load(cfg)
    config = cfg
    trailLength = cfg.PENDULUM.TRAIL_LENGTH or 400
    gravity = cfg.PENDULUM.GRAVITY or 9.81
    ui.setColors(cfg)
    resetPendulums()
end

function pendulum.update(dt)
    local w, h = love.graphics.getDimensions()
    originX = w / 2
    originY = h * 0.22
    panelX = w - ui.getPanelWidth() - 10
    panelY = 20

    if not pendulums[selectedIndex] then
        selectedIndex = math.max(1, #pendulums)
    end
    buildSliders()

    if draggingSlider then
        local p = pendulums[selectedIndex]
        if p then applySlidersToPendulum() end
        return
    end

    if simPaused then return end

    for _, p in ipairs(pendulums) do
        p.theta1, p.theta2, p.omega1, p.omega2 = physics.step(
            p.theta1, p.theta2, p.omega1, p.omega2,
            p.m1, p.m2, p.L1, p.L2, gravity, math.min(dt, 1/60)
        )
        local x1, y1, x2, y2 = physics.positions(p.theta1, p.theta2, p.L1, p.L2, scale, originX, originY)
        p.trail[#p.trail + 1] = { x2, y2 }
        while #p.trail > trailLength do
            table.remove(p.trail, 1)
        end
    end
end

function pendulum.draw()
    local r, g, b, a = config.BG[1], config.BG[2], config.BG[3], config.BG[4]
    love.graphics.clear(r, g, b, a)

    local w, h = love.graphics.getDimensions()
    love.graphics.setFont(love.graphics.newFont(14))

    -- Título
    love.graphics.setColor(config.TEXT[1], config.TEXT[2], config.TEXT[3], config.TEXT[4])
    love.graphics.print("Péndulo doble (caos determinista) — ESC: menú | R: reiniciar | P: pausa | +/-: zoom", 12, 8)

    -- Trails
    for _, p in ipairs(pendulums) do
        if #p.trail >= 2 then
            for i = 1, #p.trail - 1 do
                local alpha = (i / #p.trail) * (config.PENDULUM.TRAIL_ALPHA or 0.5)
                love.graphics.setColor(p.color[1], p.color[2], p.color[3], alpha)
                love.graphics.line(p.trail[i][1], p.trail[i][2], p.trail[i+1][1], p.trail[i+1][2])
            end
        end
    end

    -- Varillas y masas
    for i, p in ipairs(pendulums) do
        local x1, y1, x2, y2 = physics.positions(p.theta1, p.theta2, p.L1, p.L2, scale, originX, originY)
        love.graphics.setColor(p.color[1], p.color[2], p.color[3], 1)
        love.graphics.setLineWidth(i == selectedIndex and 3 or 1.5)
        love.graphics.line(originX, originY, x1, y1)
        love.graphics.line(x1, y1, x2, y2)
        local r1 = 8 + p.m1 * 2
        local r2 = 8 + p.m2 * 2
        love.graphics.circle("fill", x1, y1, r1)
        love.graphics.circle("fill", x2, y2, r2)
    end
    love.graphics.setLineWidth(1)

    -- Pivote
    love.graphics.setColor(0.6, 0.6, 0.65, 1)
    love.graphics.circle("fill", originX, originY, 6)

    -- Panel UI
    love.graphics.setColor(0.12, 0.12, 0.16, 0.95)
    love.graphics.rectangle("fill", panelX, panelY, ui.getPanelWidth(), h - 40, 8, 8)
    love.graphics.setColor(config.ACCENT[1], config.ACCENT[2], config.ACCENT[3], 0.6)
    love.graphics.rectangle("line", panelX, panelY, ui.getPanelWidth(), h - 40, 8, 8)

    love.graphics.setColor(config.TEXT[1], config.TEXT[2], config.TEXT[3], config.TEXT[4])
    love.graphics.print("Controles (péndulo " .. selectedIndex .. "/" .. #pendulums .. ")", panelX + margin, panelY + 10)

    if sliders.m1 then
        for _, s in pairs(sliders) do
            ui.drawSlider(s)
        end
    end

    local by = panelY + 380
    buttons.add = ui.button(panelX + margin, by, (ui.getPanelWidth() - 2*margin - 10) / 2, 36, "+ Péndulo")
    buttons.reset = ui.button(panelX + margin + (ui.getPanelWidth() - 2*margin - 10) / 2 + 10, by, (ui.getPanelWidth() - 2*margin - 10) / 2, 36, "Reiniciar")
    by = by + 44
    buttons.pause = ui.button(panelX + margin, by, ui.getPanelWidth() - 2*margin, 32, simPaused and "Reanudar" or "Pausar")

    local mx, my = love.mouse.getPosition()
    for name, btn in pairs(buttons) do
        ui.drawButton(btn, ui.hitButton(btn, mx, my))
    end
end

function pendulum.mousepressed(x, y, button)
    if button ~= 1 then return end
    if x < panelX then return end

    for name, s in pairs(sliders) do
        if ui.hitSlider(s, x, y) then
            draggingSlider = name
            ui.sliderFromMouse(s, x)
            applySlidersToPendulum()
            return
        end
    end
    if buttons.add and ui.hitButton(buttons.add, x, y) then
        addPendulum()
        buildSliders()
        return
    end
    if buttons.reset and ui.hitButton(buttons.reset, x, y) then
        resetPendulums()
        buildSliders()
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

function pendulum.keypressed(key)
    if key == "r" then
        resetPendulums()
        buildSliders()
    elseif key == "p" then
        simPaused = not simPaused
    end
end

function pendulum.wheelmoved(x, y)
    if y > 0 then
        scale = math.min(120, scale + 5)
    else
        scale = math.max(20, scale - 5)
    end
end

function pendulum.mousemoved(x, y)
    if draggingSlider and sliders[draggingSlider] then
        ui.sliderFromMouse(sliders[draggingSlider], x)
        applySlidersToPendulum()
    end
end

return pendulum
