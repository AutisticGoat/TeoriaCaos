-- Menú principal: selección de experimento.
local state = require "state"
local menu  = {}

local config
local buttons = {}
local fontTitle
local fontSub
local fontBtn

-- Datos de los experimentos (label + descripción corta + estado destino)
local experiments = {
    {
        label  = "Péndulo doble",
        desc   = "Caos determinista — pequeñas\nvariaciones divergen exponencialmente",
        target = "pendulum",
    },
    {
        label  = "Órbitas N-body",
        desc   = "Problema de los N cuerpos —\nórbitas gravitatorias impredecibles",
        target = "orbits",
    },
    {
        label  = "Billar dinámico",
        desc   = "Billar de Sinai — rebotes caóticos\nen mesa con obstáculo circular",
        target = "billiards",
    },
}

local BW = 270   -- ancho de cada botón
local BH = 72    -- alto de cada botón
local GAP = 20   -- separación horizontal

local function layoutButtons(w, h)
    local total = #experiments * BW + (#experiments - 1) * GAP
    local startX = (w - total) / 2
    local cy     = h * 0.52

    for i, exp in ipairs(experiments) do
        buttons[i] = buttons[i] or {}
        buttons[i].x      = startX + (i - 1) * (BW + GAP)
        buttons[i].y      = cy - BH / 2
        buttons[i].w      = BW
        buttons[i].h      = BH
        buttons[i].label  = exp.label
        buttons[i].desc   = exp.desc
        buttons[i].action = function() state.current = exp.target end
    end
end

function menu.load(cfg)
    config   = cfg
    fontTitle = love.graphics.newFont(30)
    fontSub   = love.graphics.newFont(13)
    fontBtn   = love.graphics.newFont(15)

    local w, h = love.graphics.getDimensions()
    layoutButtons(w, h)
end

function menu.update(dt)
    local w, h = love.graphics.getDimensions()
    layoutButtons(w, h)
end

function menu.draw()
    if not config then return end

    local w, h = love.graphics.getDimensions()
    love.graphics.clear(config.BG[1], config.BG[2], config.BG[3], config.BG[4])

    -- Título
    love.graphics.setFont(fontTitle)
    love.graphics.setColor(config.TEXT[1], config.TEXT[2], config.TEXT[3], 1)
    love.graphics.printf("Teoría del Caos", 0, h * 0.20, w, "center")

    -- Subtítulo
    love.graphics.setFont(fontSub)
    love.graphics.setColor(0.65, 0.65, 0.70, 1)
    love.graphics.printf("Elige un experimento     ·     ESC para salir", 0, h * 0.28, w, "center")

    -- Línea decorativa bajo el subtítulo
    local lw = 320
    love.graphics.setColor(config.ACCENT[1], config.ACCENT[2], config.ACCENT[3], 0.3)
    love.graphics.setLineWidth(1)
    love.graphics.line((w - lw) / 2, h * 0.32, (w + lw) / 2, h * 0.32)

    -- Botones
    local mx, my = love.mouse.getPosition()
    love.graphics.setFont(fontBtn)

    for i, btn in ipairs(buttons) do
        local hover = mx >= btn.x and mx <= btn.x + btn.w
                   and my >= btn.y and my <= btn.y + btn.h

        -- Fondo
        love.graphics.setColor(
            config.ACCENT[1] * 0.18,
            config.ACCENT[2] * 0.18,
            config.ACCENT[3] * 0.22, 1)
        love.graphics.rectangle("fill", btn.x, btn.y, btn.w, btn.h, 8, 8)

        -- Hover highlight
        if hover then
            love.graphics.setColor(config.ACCENT[1], config.ACCENT[2], config.ACCENT[3], 0.10)
            love.graphics.rectangle("fill", btn.x + 1, btn.y + 1, btn.w - 2, btn.h - 2, 7, 7)
        end

        -- Borde
        love.graphics.setColor(
            config.ACCENT[1],
            config.ACCENT[2],
            config.ACCENT[3],
            hover and 1.0 or 0.45)
        love.graphics.rectangle("line", btn.x, btn.y, btn.w, btn.h, 8, 8)

        -- Label principal
        love.graphics.setFont(fontBtn)
        love.graphics.setColor(config.TEXT[1], config.TEXT[2], config.TEXT[3], hover and 1 or 0.9)
        love.graphics.printf(btn.label, btn.x, btn.y + 10, btn.w, "center")

        -- Descripción
        love.graphics.setFont(fontSub)
        love.graphics.setColor(0.60, 0.60, 0.65, hover and 0.9 or 0.55)
        love.graphics.printf(btn.desc, btn.x + 8, btn.y + 34, btn.w - 16, "center")
    end
end

function menu.mousepressed(x, y, button)
    if button ~= 1 then return end
    for _, btn in ipairs(buttons) do
        if x >= btn.x and x <= btn.x + btn.w
        and y >= btn.y and y <= btn.y + btn.h then
            btn.action()
            return
        end
    end
end

function menu.keypressed(key)
    if key == "return" or key == "space" then
        buttons[1].action()
    end
end

return menu