-- Máquina de estados: mantiene el estado actual y referencias a los módulos.
return {
    current   = "menu",   -- "menu" | "pendulum" | "orbits" | "billiards"
    menu      = nil,
    pendulum  = nil,
    orbits    = nil,
    billiards = nil,
}