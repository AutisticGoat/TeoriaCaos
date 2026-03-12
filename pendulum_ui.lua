-- UI del péndulo doble: panel lateral con sliders y botones.
local M = {}

local panelW = 260
local lineH = 28
local sliderW = 180
local sliderH = 12
local margin = 12
local colors

function M.setColors(cfg)
    colors = cfg
end

function M.getPanelWidth()
    return panelW
end

-- Crea un control deslizante (valor entre min y max).
function M.slider(x, y, value, minVal, maxVal, label, decimals)
    decimals = decimals or 2
    local norm = (value - minVal) / (maxVal - minVal)
    norm = math.max(0, math.min(1, norm))
    local grabX = x + norm * sliderW
    local grabR = 8
    return {
        x = x, y = y, w = sliderW, h = sliderH,
        grabR = grabR, grabX = grabX,
        min = minVal, max = maxVal, value = value,
        label = label, decimals = decimals,
    }
end

function M.updateSlider(s, value)
    s.value = value
    local norm = (value - s.min) / (s.max - s.min)
    norm = math.max(0, math.min(1, norm))
    s.grabX = s.x + norm * s.w
end

function M.sliderFromMouse(s, mx)
    local norm = (mx - s.x) / s.w
    norm = math.max(0, math.min(1, norm))
    s.grabX = s.x + norm * s.w
    s.value = s.min + norm * (s.max - s.min)
    return s.value
end

function M.drawSlider(s)
    love.graphics.setColor(0.25, 0.25, 0.3, 1)
    love.graphics.rectangle("fill", s.x, s.y + s.h/2 - 2, s.w, 4, 2, 2)
    love.graphics.setColor(colors and colors.ACCENT or {0.3, 0.6, 0.9, 1})
    love.graphics.circle("fill", s.grabX, s.y + s.h/2, s.grabR)
    love.graphics.setColor(colors and colors.TEXT or {0.9, 0.9, 0.95, 1})
    local fmt = "%." .. (s.decimals or 0) .. "f"
    love.graphics.print(s.label .. ": " .. string.format(fmt, s.value), s.x, s.y - 16)
end

function M.button(x, y, w, h, label)
    return { x = x, y = y, w = w, h = h, label = label }
end

function M.drawButton(btn, hover)
    local r, g, b = (colors and colors.ACCENT or {0.3, 0.6, 0.9})[1], (colors and colors.ACCENT or {0.3, 0.6, 0.9})[2], (colors and colors.ACCENT or {0.3, 0.6, 0.9})[3]
    love.graphics.setColor(r, g, b, hover and 0.5 or 0.35)
    love.graphics.rectangle("fill", btn.x, btn.y, btn.w, btn.h, 6, 6)
    love.graphics.setColor(r, g, b, 1)
    love.graphics.rectangle("line", btn.x, btn.y, btn.w, btn.h, 6, 6)
    love.graphics.setColor(colors and colors.TEXT or {0.9, 0.9, 0.95, 1})
    love.graphics.printf(btn.label, btn.x, btn.y + btn.h/2 - 8, btn.w, "center")
end

function M.hitSlider(s, mx, my)
    return mx >= s.x - s.grabR and mx <= s.x + s.w + s.grabR and my >= s.y - 4 and my <= s.y + s.h + 4
end

function M.hitButton(btn, mx, my)
    return mx >= btn.x and mx <= btn.x + btn.w and my >= btn.y and my <= btn.y + btn.h
end

return M
