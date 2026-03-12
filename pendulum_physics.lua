-- Física del péndulo doble (Lagrange). Integración RK4.
-- Estado: theta1, theta2, omega1, omega2 (radianes).
-- Formulación: M * [θ1''; θ2''] = b, con M 2x2.

local M = {}

function M.derivatives(theta1, theta2, omega1, omega2, m1, m2, L1, L2, g)
    local d = theta1 - theta2
    local cd = math.cos(d)
    local sd = math.sin(d)
    local s1 = math.sin(theta1)
    local s2 = math.sin(theta2)

    local a11 = (m1 + m2) * L1 * L1
    local a12 = m2 * L1 * L2 * cd
    local a21 = m2 * L1 * L2 * cd
    local a22 = m2 * L2 * L2

    local b1 = -m2 * L1 * L2 * sd * omega2 * omega2 - (m1 + m2) * g * L1 * s1
    local b2 = m2 * L1 * L2 * sd * omega1 * omega1 - m2 * g * L2 * s2

    local det = a11 * a22 - a12 * a21
    if math.abs(det) < 1e-12 then
        det = 1e-12
    end
    local omega1_dot = (b1 * a22 - b2 * a12) / det
    local omega2_dot = (b2 * a11 - b1 * a21) / det

    return omega1, omega2, omega1_dot, omega2_dot
end

function M.step(theta1, theta2, omega1, omega2, m1, m2, L1, L2, g, dt)
    local function deriv(t1, t2, o1, o2)
        return M.derivatives(t1, t2, o1, o2, m1, m2, L1, L2, g)
    end

    local k1_o1, k1_o2, k1_a1, k1_a2 = deriv(theta1, theta2, omega1, omega2)
    local k2_o1, k2_o2, k2_a1, k2_a2 = deriv(
        theta1 + dt/2 * k1_o1, theta2 + dt/2 * k1_o2,
        omega1 + dt/2 * k1_a1, omega2 + dt/2 * k1_a2
    )
    local k3_o1, k3_o2, k3_a1, k3_a2 = deriv(
        theta1 + dt/2 * k2_o1, theta2 + dt/2 * k2_o2,
        omega1 + dt/2 * k2_a1, omega2 + dt/2 * k2_a2
    )
    local k4_o1, k4_o2, k4_a1, k4_a2 = deriv(
        theta1 + dt * k3_o1, theta2 + dt * k3_o2,
        omega1 + dt * k3_a1, omega2 + dt * k3_a2
    )

    local theta1_new = theta1 + (dt/6) * (k1_o1 + 2*k2_o1 + 2*k3_o1 + k4_o1)
    local theta2_new = theta2 + (dt/6) * (k1_o2 + 2*k2_o2 + 2*k3_o2 + k4_o2)
    local omega1_new = omega1 + (dt/6) * (k1_a1 + 2*k2_a1 + 2*k3_a1 + k4_a1)
    local omega2_new = omega2 + (dt/6) * (k1_a2 + 2*k2_a2 + 2*k3_a2 + k4_a2)

    return theta1_new, theta2_new, omega1_new, omega2_new
end

function M.positions(theta1, theta2, L1, L2, scale, ox, oy)
    local x1 = ox + L1 * scale * math.sin(theta1)
    local y1 = oy + L1 * scale * math.cos(theta1)
    local x2 = x1 + L2 * scale * math.sin(theta2)
    local y2 = y1 + L2 * scale * math.cos(theta2)
    return x1, y1, x2, y2
end

return M
