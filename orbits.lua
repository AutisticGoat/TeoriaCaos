-- Experimento: Órbitas N-body (problema de los N cuerpos / teoría del caos).
-- Añadir cuerpos, modificar masa, posición y velocidad.

local state = require "state"
local config
local physics = require "orbits_physics"
local ui = require "pendulum_ui"
local orbits = {}

local bodies = {}
local selectedIndex = 1
local trailLength = 150
local G = 100
local minDist = 5
local centerX, centerY
local simScale = 1.2   -- zoom
local simPaused = false
local verletInitialized = false

local palette = {
    { 0.3, 0.8, 0.95, 1 },
    { 0.95, 0.5, 0.25, 1 },
    { 0.5, 0.95, 0.4, 1 },
    { 0.95, 0.85, 0.3, 1 },
    { 0.7, 0.5, 0.95, 1 },
    { 0.35, 0.9, 0.85, 1 },
    { 0.95, 0.55, 0.75, 1 },
    { 0.6, 0.8, 0.35, 1 },
    { 0.9, 0.6, 0.4, 1 },
    { 0.4, 0.7, 0.95, 1 },
}

local function newBody(x, y, vx, vy, mass)
    return {
        x = x or 0, y = y or 0,
        vx = vx or 0, vy = vy or 0,
        mass = mass or 50,
        prevX = x or 0, prevY = y or 0,
        trail = {},
        color = palette[((#bodies) % #palette) + 1],
    }
end

-- Configuración inicial: 3 cuerpos en órbita (problema de los 3 cuerpos).
local function initThreeBodies()
    bodies = {}
    local d = 150
    -- Estrella central
    table.insert(bodies, newBody(0, 0, 0, 0, 200))
    -- Planeta 1
    table.insert(bodies, newBody(d, 0, 0, -2.2, 20))
    -- Planeta 2
    table.insert(bodies, newBody(-d * 0.7, d * 0.5, -1.2, -0.8, 15))
    -- Planeta 3
    table.insert(bodies, newBody(-d * 0.4, -d * 0.8, 1.5, -0.5, 10))
    verletInitialized = false
    selectedIndex = 1
end

local sliders = {}
local buttons = {}
local panelX, panelY
local draggingSlider = nil

local function buildSliders()
    sliders = {}
    local b = bodies[selectedIndex]
    if not b then return end
    local x, y = panelX + 12, panelY + 100
    sliders.mass = ui.slider(x, y, b.mass, 1, 500, "Masa", 1)
    y = y + 28
    sliders.x = ui.slider(x, y, b.x, -400, 400, "Pos. X", 0)
    y = y + 28
    sliders.y = ui.slider(x, y, b.y, -400, 400, "Pos. Y", 0)
    y = y + 28
    sliders.vx = ui.slider(x, y, b.vx, -15, 15, "Velocidad X", 2)
    y = y + 28
    sliders.vy = ui.slider(x, y, b.vy, -15, 15, "Velocidad Y", 2)
end

local function applySliders()
    local b = bodies[selectedIndex]
    if not b or not sliders.mass then return end
    b.mass = sliders.mass.value
    b.x = sliders.x.value
    b.y = sliders.y.value
    b.vx = sliders.vx.value
    b.vy = sliders.vy.value
    b.prevX = b.x - b.vx * 0.016
    b.prevY = b.y - b.vy * 0.016
end

local function syncSliders()
    local b = bodies[selectedIndex]
    if not b or not sliders.mass then return end
    ui.updateSlider(sliders.mass, b.mass)
    ui.updateSlider(sliders.x, b.x)
    ui.updateSlider(sliders.y, b.y)
    ui.updateSlider(sliders.vx, b.vx)
    ui.updateSlider(sliders.vy, b.vy)
end

function orbits.load(cfg)
    config = cfg
    G = cfg.ORBITS.G or 100
    minDist = cfg.ORBITS.MIN_DIST or 5
    trailLength = cfg.ORBITS.TRAIL_LENGTH or 150
    ui.setColors(cfg)
    initThreeBodies()
end

function orbits.update(dt)
    local w, h = love.graphics.getDimensions()
    centerX = w / 2
    centerY = h / 2
    panelX = w - ui.getPanelWidth() - 10
    panelY = 20

    if #bodies == 0 then return end
    if selectedIndex > #bodies then selectedIndex = #bodies end
    buildSliders()

    if draggingSlider then
        applySliders()
        verletInitialized = false
        return
    end

    if simPaused then return end

    if not verletInitialized then
        physics.initVerlet(bodies, G, 0.016, minDist)
        verletInitialized = true
    end

    physics.step(bodies, G, math.min(dt, 1/30), minDist)

    for _, b in ipairs(bodies) do
        local sx = centerX + b.x * simScale
        local sy = centerY + b.y * simScale
        b.trail[#b.trail + 1] = { sx, sy }
        while #b.trail > trailLength do
            table.remove(b.trail, 1)
        end
    end
end

function orbits.draw()
    local r, g, b, a = config.BG[1], config.BG[2], config.BG[3], config.BG[4]
    love.graphics.clear(r, g, b, a)

    love.graphics.setFont(love.graphics.newFont(14))
    love.graphics.setColor(config.TEXT[1], config.TEXT[2], config.TEXT[3], config.TEXT[4])
    love.graphics.print("Órbitas N-body (caos) — ESC: menú | R: reiniciar 3 cuerpos | P: pausa | +/-: zoom", 12, 8)

    -- Trails
    for _, b in ipairs(bodies) do
        if #b.trail >= 2 then
            for i = 1, #b.trail - 1 do
                local alpha = (i / #b.trail) * 0.5
                love.graphics.setColor(b.color[1], b.color[2], b.color[3], alpha)
                love.graphics.line(b.trail[i][1], b.trail[i][2], b.trail[i+1][1], b.trail[i+1][2])
            end
        end
    end

    -- Cuerpos (tamaño según masa)
    for i, b in ipairs(bodies) do
        local sx = centerX + b.x * simScale
        local sy = centerY + b.y * simScale
        local radius = 4 + math.sqrt(b.mass) * 0.5
        love.graphics.setColor(b.color[1], b.color[2], b.color[3], 1)
        love.graphics.circle("fill", sx, sy, radius)
        if i == selectedIndex then
            love.graphics.setColor(1, 1, 1, 0.8)
            love.graphics.circle("line", sx, sy, radius + 4)
        end
    end

    -- Panel UI
    local w, h = love.graphics.getDimensions()
    love.graphics.setColor(0.12, 0.12, 0.16, 0.95)
    love.graphics.rectangle("fill", panelX, panelY, ui.getPanelWidth(), h - 40, 8, 8)
    love.graphics.setColor(config.ACCENT[1], config.ACCENT[2], config.ACCENT[3], 0.6)
    love.graphics.rectangle("line", panelX, panelY, ui.getPanelWidth(), h - 40, 8, 8)

    love.graphics.setColor(config.TEXT[1], config.TEXT[2], config.TEXT[3], config.TEXT[4])
    love.graphics.print("Cuerpo " .. selectedIndex .. "/" .. #bodies, panelX + 12, panelY + 10)

    for _, s in pairs(sliders) do
        ui.drawSlider(s)
    end

    local by = panelY + 320
    local bw = (ui.getPanelWidth() - 36) / 2
    buttons.add = ui.button(panelX + 12, by, bw, 36, "+ Cuerpo")
    buttons.del = ui.button(panelX + 12 + bw + 12, by, bw, 36, "- Cuerpo")
    by = by + 44
    buttons.reset = ui.button(panelX + 12, by, ui.getPanelWidth() - 24, 32, "Reiniciar (3 cuerpos)")
    by = by + 40
    buttons.pause = ui.button(panelX + 12, by, ui.getPanelWidth() - 24, 32, simPaused and "Reanudar" or "Pausar")

    local mx, my = love.mouse.getPosition()
    for _, btn in pairs(buttons) do
        ui.drawButton(btn, ui.hitButton(btn, mx, my))
    end
end

function orbits.mousepressed(x, y, button)
    if button ~= 1 then return end
    if x < panelX then return end

    for name, s in pairs(sliders) do
        if ui.hitSlider(s, x, y) then
            draggingSlider = name
            ui.sliderFromMouse(s, x)
            applySliders()
            return
        end
    end

    if buttons.add and ui.hitButton(buttons.add, x, y) then
        if #bodies >= (config.ORBITS.MAX_BODIES or 10) then return end
        local nx = (math.random() - 0.5) * 200
        local ny = (math.random() - 0.5) * 200
        table.insert(bodies, newBody(nx, ny, (math.random() - 0.5) * 4, (math.random() - 0.5) * 4, 20 + math.random() * 30))
        selectedIndex = #bodies
        verletInitialized = false
        buildSliders()
        return
    end
    if buttons.del and ui.hitButton(buttons.del, x, y) then
        if #bodies <= 1 then return end
        table.remove(bodies, selectedIndex)
        if selectedIndex > #bodies then selectedIndex = #bodies end
        verletInitialized = false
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
    elseif key >= "1" and key <= "9" then
        local n = tonumber(key)
        if n <= #bodies then selectedIndex = n; buildSliders() end
    end
end

function orbits.wheelmoved(x, y)
    if y > 0 then
        simScale = math.min(3, simScale + 0.15)
    else
        simScale = math.max(0.3, simScale - 0.15)
    end
end

return orbits
