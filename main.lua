local config = require "config"
local state  = require "state"
local menu   = require "menu"

function love.load()
    state.current   = "menu"
    state.menu      = menu
    state.pendulum  = require "pendulum"
    state.orbits    = require "orbits"
    state.billiards = require "billiards"

    menu.load(config)
    state.pendulum.load(config)
    state.orbits.load(config)
    state.billiards.load(config)
end

function love.update(dt)
    if     state.current == "menu"      then menu.update(dt)
    elseif state.current == "pendulum"  then state.pendulum.update(dt)
    elseif state.current == "orbits"    then state.orbits.update(dt)
    elseif state.current == "billiards" then state.billiards.update(dt)
    end
end

function love.draw()
    if     state.current == "menu"      then menu.draw()
    elseif state.current == "pendulum"  then state.pendulum.draw()
    elseif state.current == "orbits"    then state.orbits.draw()
    elseif state.current == "billiards" then state.billiards.draw()
    end
end

function love.mousepressed(x, y, button)
    if     state.current == "menu"      then menu.mousepressed(x, y, button)
    elseif state.current == "pendulum"  then state.pendulum.mousepressed(x, y, button)
    elseif state.current == "orbits"    then state.orbits.mousepressed(x, y, button)
    elseif state.current == "billiards" then state.billiards.mousepressed(x, y, button)
    end
end

function love.mousereleased(x, y, button)
    if     state.current == "pendulum"  then state.pendulum.mousereleased(x, y, button)
    elseif state.current == "orbits"    then state.orbits.mousereleased(x, y, button)
    elseif state.current == "billiards" then state.billiards.mousereleased(x, y, button)
    end
end

function love.keypressed(key)
    if key == "escape" then
        if state.current == "menu" then
            love.event.quit()
        else
            state.current = "menu"
        end
        return
    end

    if     state.current == "menu"      then menu.keypressed(key)
    elseif state.current == "pendulum"  then state.pendulum.keypressed(key)
    elseif state.current == "orbits"    then state.orbits.keypressed(key)
    elseif state.current == "billiards" then state.billiards.keypressed(key)
    end
end

function love.wheelmoved(x, y)
    if     state.current == "pendulum"  then state.pendulum.wheelmoved(x, y)
    elseif state.current == "orbits"    then state.orbits.wheelmoved(x, y)
    elseif state.current == "billiards" then state.billiards.wheelmoved(x, y)
    end
end

function love.mousemoved(x, y)
    if     state.current == "pendulum"  and state.pendulum.mousemoved  then state.pendulum.mousemoved(x, y)
    elseif state.current == "orbits"    and state.orbits.mousemoved    then state.orbits.mousemoved(x, y)
    elseif state.current == "billiards" and state.billiards.mousemoved then state.billiards.mousemoved(x, y)
    end
end