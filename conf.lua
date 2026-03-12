-- Configuración del proyecto Love2D - Teoría del Caos
function love.conf(t)
    t.identity = "teoria_caos"
    t.version = "11.4"
    t.console = false

    t.window.title = "Teoría del Caos - Péndulo doble y Órbitas"
    t.window.width = 1280
    t.window.height = 720
    t.window.resizable = true
    t.window.minwidth = 800
    t.window.minheight = 600
    t.window.vsync = 1
    t.window.msaa = 4

    t.modules.audio = false
    t.modules.physics = false
    t.modules.thread = false
    t.modules.video = false
end
