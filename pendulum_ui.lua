-- UI del péndulo doble: panel lateral con sliders y botones.
local M = {}

-- ── Constantes de layout ──────────────────────────────────────────────────────
local PANEL_W  = 260
local SLIDER_W = 220
local SLIDER_H = 10
local GRAB_R   = 8
local LINE_H   = 50    -- espacio vertical por slider (label + track + padding)
local MARGIN   = 16

local colors   -- recibe cfg completo en setColors()

-- ── API de layout (para que pendulum.lua no hardcodee valores) ────────────────
function M.getPanelWidth() return PANEL_W  end
function M.getMargin()     return MARGIN   end
function M.getLineH()      return LINE_H   end

function M.setColors(cfg)
    colors = cfg
end

-- ── Helpers de color ──────────────────────────────────────────────────────────
local function accent(a)
    local c = colors and colors.ACCENT or {0.35, 0.65, 0.95}
    love.graphics.setColor(c[1], c[2], c[3], a or 1)
end
local function txt(a)
    local c = colors and colors.TEXT or {0.9, 0.9, 0.95}
    love.graphics.setColor(c[1], c[2], c[3], a or 1)
end

-- ── Slider ────────────────────────────────────────────────────────────────────
function M.slider(x, y, value, minVal, maxVal, label, decimals)
    local norm = math.max(0, math.min(1, (value - minVal) / (maxVal - minVal)))
    return {
        x = x, y = y, w = SLIDER_W, h = SLIDER_H,
        grabR = GRAB_R,
        grabX = x + norm * SLIDER_W,
        min = minVal, max = maxVal, value = value,
        label = label, decimals = decimals or 2,
    }
end

function M.updateSlider(s, value)
    s.value = value
    local norm = math.max(0, math.min(1, (value - s.min) / (s.max - s.min)))
    s.grabX = s.x + norm * s.w
end

function M.sliderFromMouse(s, mx)
    local norm  = math.max(0, math.min(1, (mx - s.x) / s.w))
    s.grabX     = s.x + norm * s.w
    s.value     = s.min + norm * (s.max - s.min)
    return s.value
end

function M.drawSlider(s)
    local cy = s.y + s.h / 2

    -- Pista — fondo
    love.graphics.setColor(0.14, 0.14, 0.18, 1)
    love.graphics.rectangle("fill", s.x, cy - 3, s.w, 6, 3, 3)

    -- Pista — relleno activo
    local fillW = s.grabX - s.x
    if fillW > 1 then
        accent(0.55)
        love.graphics.rectangle("fill", s.x, cy - 3, fillW, 6, 3, 3)
    end

    -- Marca de cero en sliders bipolares (omega, theta)
    if s.min < 0 and s.max > 0 then
        local zeroX = s.x + (-s.min / (s.max - s.min)) * s.w
        love.graphics.setColor(0.5, 0.5, 0.55, 0.45)
        love.graphics.rectangle("fill", zeroX - 1, cy - 5, 2, 10)
    end

    -- Knob — sombra sutil
    love.graphics.setColor(0, 0, 0, 0.3)
    love.graphics.circle("fill", s.grabX + 1, cy + 1, s.grabR)

    -- Knob — relleno
    accent(1)
    love.graphics.circle("fill", s.grabX, cy, s.grabR)

    -- Knob — brillo interior
    love.graphics.setColor(1, 1, 1, 0.18)
    love.graphics.circle("line", s.grabX, cy, s.grabR - 1)

    -- Etiqueta (izquierda, tenue)
    txt(0.6)
    love.graphics.print(s.label, s.x, s.y - 20)

    -- Valor (derecha, lleno)
    local fmt = "%." .. s.decimals .. "f"
    txt(1)
    love.graphics.printf(string.format(fmt, s.value), s.x, s.y - 20, s.w, "right")
end

function M.hitSlider(s, mx, my)
    return mx >= s.x - s.grabR and mx <= s.x + s.w + s.grabR
       and my >= s.y - 22      and my <= s.y + s.h + 10
end

-- ── Separador de sección ──────────────────────────────────────────────────────
-- Dibuja una línea sutil con etiqueta uppercase para agrupar sliders visualmente.
function M.drawSection(label, x, y, w)
    love.graphics.setColor(0.28, 0.28, 0.34, 0.9)
    love.graphics.rectangle("fill", x, y + 7, w, 1)
    love.graphics.setColor(0.45, 0.45, 0.52, 1)
    love.graphics.print(label, x, y)
end

-- ── Botón ─────────────────────────────────────────────────────────────────────
function M.button(x, y, w, h, label)
    return { x = x, y = y, w = w, h = h, label = label }
end

function M.drawButton(btn, hover)
    local c = colors and colors.ACCENT or {0.35, 0.65, 0.95}
    local r, g, b = c[1], c[2], c[3]

    -- Fondo oscuro con tinte de acento
    love.graphics.setColor(r * 0.18, g * 0.18, b * 0.22, 1)
    love.graphics.rectangle("fill", btn.x, btn.y, btn.w, btn.h, 6, 6)

    -- Borde
    love.graphics.setColor(r, g, b, hover and 1 or 0.45)
    love.graphics.rectangle("line", btn.x, btn.y, btn.w, btn.h, 6, 6)

    -- Fondo hover
    if hover then
        love.graphics.setColor(r, g, b, 0.12)
        love.graphics.rectangle("fill", btn.x + 1, btn.y + 1, btn.w - 2, btn.h - 2, 5, 5)
    end

    -- Texto
    txt(hover and 1 or 0.8)
    love.graphics.printf(btn.label, btn.x + 2, btn.y + btn.h / 2 - 8, btn.w - 4, "center")
end

function M.hitButton(btn, mx, my)
    return mx >= btn.x and mx <= btn.x + btn.w
       and my >= btn.y and my <= btn.y + btn.h
end

return M