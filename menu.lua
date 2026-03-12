local state = require "state"
local menu = {}

local config
local buttons = {}
local font

function menu.load(cfg)
    config = cfg
    font = love.graphics.getFont() or love.graphics.newFont(14)
    love.graphics.setFont(font)

    local w, h = love.graphics.getDimensions()
    local bw = 280
    local bh = 56
    local gap = 24
    local total = bw * 2 + gap
    local startX = (w - total) / 2 + bw / 2 + gap / 2
    local cy = h / 2

    buttons[1] = {
        x = startX - gap - bw,
        y = cy - bh / 2,
        w = bw,
        h = bh,
        label = "Péndulo doble",
        action = function() state.current = "pendulum" end,
    }
    buttons[2] = {
        x = startX,
        y = cy - bh / 2,
        w = bw,
        h = bh,
        label = "Órbitas (N cuerpos)",
        action = function() state.current = "orbits" end,
    }
end

function menu.update(dt)
    local w, h = love.graphics.getDimensions()
    local bw = 280
    local bh = 56
    local gap = 24
    local total = bw * 2 + gap
    local startX = (w - total) / 2 + bw / 2 + gap / 2
    local cy = h / 2
    buttons[1].x = startX - gap - bw
    buttons[1].y = cy - bh / 2
    buttons[2].x = startX
    buttons[2].y = cy - bh / 2
end

function menu.draw()
    if not config then return end

    local r, g, b, a = config.BG[1], config.BG[2], config.BG[3], config.BG[4]
    love.graphics.clear(r, g, b, a)

    local w, h = love.graphics.getDimensions()
    love.graphics.setFont(love.graphics.newFont(28))
    love.graphics.setColor(config.TEXT[1], config.TEXT[2], config.TEXT[3], config.TEXT[4])
    love.graphics.printf("Teoría del Caos", 0, h * 0.22, w, "center")

    love.graphics.setFont(love.graphics.newFont(14))
    love.graphics.setColor(0.7, 0.7, 0.75, 1)
    love.graphics.printf("Elige un experimento (ESC para salir)", 0, h * 0.28, w, "center")

    for i, btn in ipairs(buttons) do
        love.graphics.setColor(config.ACCENT[1], config.ACCENT[2], config.ACCENT[3], 0.35)
        love.graphics.rectangle("fill", btn.x, btn.y, btn.w, btn.h, 8, 8)
        love.graphics.setColor(config.ACCENT[1], config.ACCENT[2], config.ACCENT[3], 1)
        love.graphics.rectangle("line", btn.x, btn.y, btn.w, btn.h, 8, 8)
        love.graphics.setColor(config.TEXT[1], config.TEXT[2], config.TEXT[3], config.TEXT[4])
        love.graphics.printf(btn.label, btn.x, btn.y + btn.h / 2 - 10, btn.w, "center")
    end
end

function menu.mousepressed(x, y, button)
    if button ~= 1 then return end
    for _, btn in ipairs(buttons) do
        if x >= btn.x and x <= btn.x + btn.w and y >= btn.y and y <= btn.y + btn.h then
            btn.action()
            break
        end
    end
end

function menu.keypressed(key)
    -- Enter / espacio en primer botón
    if key == "return" or key == "space" then
        buttons[1].action()
    end
end

return menu
