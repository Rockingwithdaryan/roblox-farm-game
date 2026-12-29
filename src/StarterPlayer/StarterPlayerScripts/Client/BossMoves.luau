-- Body language for boss attacks that have no baked clip in Shared.BossTracks. It only needs six limbs (head, torso, two arms, two legs),
-- so it fits any boss model. Every move gives angles for the limbs and a movement for the whole body. The times match Server.Titans.
local rad = math.rad
local function turn(x: number?, y: number?, z: number?) return CFrame.Angles(rad(x or 0), rad(y or 0), rad(z or 0)) end
-- eased steps between values: k(t, time, value, time, value, ...)
local function k(t: number, ...): number
	local q = { ... }
	if t <= q[1] then return q[2] end
	for i = 3, #q, 2 do
		if t < q[i] then
			local f = (t - q[i - 2]) / (q[i] - q[i - 2])
			return q[i - 1] + (q[i + 1] - q[i - 1]) * f * f * (3 - 2 * f)
		end
	end
	return q[#q]
end
local function shiver(t: number, n: number): number return math.sin(t * 47) * n end

-- limbs: positive x lifts an arm forward and up. body: negative x leans forward
local M = {}
M.Leap = { long = 2.1, at = function(t)
	local air = math.clamp((t - 0.55) / 0.8, 0, 1)
	local up = 4 * air * (1 - air) * 17
	return {
		armL = turn(k(t, 0, 0, 0.5, -55, 0.8, 150, 1.25, 165, 1.38, 30, 2, 0), 0, -8), armR = turn(k(t, 0, 0, 0.5, -55, 0.8, 150, 1.25, 165, 1.38, 30, 2, 0), 0, 8),
		legL = turn(k(t, 0, 0, 0.5, 30, 0.75, -35, 1.3, 25, 1.7, 10, 2, 0)), legR = turn(k(t, 0, 0, 0.5, 30, 0.75, 20, 1.3, 25, 1.7, 10, 2, 0)),
		head = turn(k(t, 0, 0, 0.5, 20, 1.3, -15, 2, 0)),
	}, CFrame.new(0, up + k(t, 0, 0, 0.5, -2, 0.6, 0, 1.35, 0, 1.42, -2.4, 2, 0), 0) * turn(k(t, 0, 0, 0.5, -16, 0.75, 12, 1.3, -30, 1.5, -18, 2, 0))
end }
M.Flurry = { long = 2.1, at = function(t)
	local function jab(at) return k(t, at - 0.32, 0, at - 0.12, -40, at, 105, at + 0.14, 95, at + 0.34, 0) end
	local L, R = jab(1), math.max(jab(0.55), jab(1.45)) + math.min(0, jab(0.55), jab(1.45))
	return { armL = turn(L, k(t, 0.8, 0, 1, 30, 1.3, 0), -6), armR = turn(R, k(t, 0.35, 0, 0.55, -30, 0.9, 0, 1.25, 0, 1.45, -30, 1.8, 0), 6), legL = turn(18), legR = turn(-18), head = turn(-6) },
		CFrame.new(0, -0.8, 0) * turn(-12, k(t, 0.2, 0, 0.42, -26, 0.55, 24, 0.86, 28, 1, -26, 1.3, -28, 1.45, 24, 2, 0))
end }
M.Slam = { long = 1.9, at = function(t)
	local a = k(t, 0, 0, 0.65, 168, 0.76, 172, 0.88, 40, 1.3, 40, 1.9, 0)
	return { armL = turn(a, 0, 6), armR = turn(a, 0, -6), head = turn(k(t, 0, 0, 0.65, 25, 0.9, -20, 1.9, 0)) }, CFrame.new(0, k(t, 0.76, 0, 0.9, -1.6, 1.3, -1.6, 1.9, 0), 0) * turn(k(t, 0, 0, 0.65, 13, 0.88, -30, 1.3, -28, 1.9, 0))
end }
M.Vines = M.Slam
M.Star = { long = 3, at = function(t)
	local w = k(t, 0, 0, 0.7, 1, 2.4, 1, 3, 0)
	local beat = k(t, 0.85, 0, 1, 1, 1.4, 0, 1.75, 0, 1.9, 1, 2.3, 0)
	return { armL = turn(35 * w + 80 * beat, 0, -88 * w + 30 * beat), armR = turn(35 * w + 80 * beat, 0, 88 * w - 30 * beat), head = turn(28 * w - 20 * beat) },
		CFrame.new(0, 1.6 * w + shiver(t, 0.08) * w, 0) * turn(9 * w - 20 * beat, shiver(t, 1.5) * w)
end }
M.Charge = { long = 2.5, at = function(t)
	local run = k(t, 0.95, 0, 1.15, 1, 2.05, 1, 2.3, 0)
	local s = math.sin(t * 21) * run
	local paw = k(t, 0, 0, 0.25, 40, 0.4, -10, 0.6, 40, 0.8, -10, 1, 0)
	return { armL = turn(k(t, 0, 0, 0.8, -60, 1.1, 70, 2.1, 80, 2.5, 0), 0, -10), armR = turn(k(t, 0, 0, 0.8, -60, 1.1, 70, 2.1, 80, 2.5, 0), 0, 10), legL = turn(s * 48), legR = turn(paw - s * 48), head = turn(k(t, 0, 0, 0.8, -20, 1.1, 20, 2.5, 0)) },
		CFrame.new(0, math.abs(s) * 0.7 - k(t, 0, 0, 0.8, 1.2, 1.2, 0), k(t, 0, 0, 0.8, 2, 1.1, 0)) * turn(k(t, 0, 0, 0.8, 8, 1.1, -30, 2.1, -26, 2.3, 10, 2.5, 0))
end }
M.Quake = { long = 3.7, at = function(t)
	local a = k(t, 0, 0, 0.95, 170, 1.1, 172, 1.2, 25, 1.45, 30, 1.85, 172, 2, 25, 2.25, 30, 2.65, 172, 2.8, 25, 3.2, 25, 3.7, 0)
	local down = 1 - math.clamp((a - 25) / 145, 0, 1)
	local live = k(t, 0, 0, 0.4, 1, 3.2, 1, 3.7, 0)
	return { armL = turn(a, 0, 5), armR = turn(a, 0, -5), head = turn((12 - 30 * down) * live) }, CFrame.new(0, -1.8 * down * live, 0) * turn((10 - 38 * down) * live)
end }
M.Static = { long = 3.4, at = function(t)
	local w = k(t, 0, 0, 0.5, 1, 2.9, 1, 3.4, 0)
	local beat = math.abs(math.sin(t * 5.2))
	return { armL = turn(40 * w, 0, -40 * w), armR = turn((150 + beat * 22) * w, 0, shiver(t, 3) * w), head = turn((22 + shiver(t, 5)) * w, 0, shiver(t * 0.7, 9) * w) }, CFrame.new(0, 1.2 * w, 0) * turn(8 * w, 0, shiver(t, 1.4) * w)
end }
M.Storm = { long = 4.2, at = function(t)
	local w = k(t, 0, 0, 0.6, 1, 3.6, 1, 4.2, 0)
	return { armL = turn((160 + shiver(t, 6)) * w, 0, -18 * w), armR = turn((160 - shiver(t, 6)) * w, 0, 18 * w), head = turn(34 * w, 0, shiver(t, 6) * w), legL = turn(-14 * w), legR = turn(14 * w) }, CFrame.new(0, (4 + math.sin(t * 5) * 0.7) * w, 0) * turn(10 * w, math.sin(t * 3) * 22 * w)
end }
M.Meteors = { long = 2.6, at = function(t)
	local function toss(at) return k(t, at - 0.5, 0, at - 0.18, -70, at, 150, at + 0.2, 110, at + 0.55, 0) end
	return { armR = turn(toss(0.7), 0, 6), armL = turn(toss(1.25), 0, -6), head = turn(k(t, 0, 0, 0.5, 22, 1.4, 22, 2, 0)), legL = turn(14), legR = turn(-14) },
		turn(k(t, 0, 0, 0.5, 14, 0.75, -14, 1.05, 14, 1.3, -14, 2.2, 0), k(t, 0, 0, 0.5, -30, 0.75, 25, 1.05, 30, 1.3, -25, 2.2, 0))
end }
-- the three that throw balls of light
M.Volley = { long = 2.8, at = function(t)
	local up = k(t, 0, 0, 0.6, 1, 0.78, 0, 1.2, 0, 1.35, 0.7, 1.5, 0, 2.8, 0)
	local out = k(t, 0.7, 0, 0.82, 1, 1.15, 0.5, 1.4, 0.4, 1.52, 1, 2.2, 0.4, 2.8, 0)
	return { armL = turn(60 * up + 85 * out, 0, -80 * up - 34 * out), armR = turn(60 * up + 85 * out, 0, 80 * up + 34 * out), head = turn(20 * up - 10 * out) }, turn(14 * up - 16 * out, shiver(t, 1) * up)
end }
M.Salvo = { long = 3.2, at = function(t)
	local w = k(t, 0, 0, 0.6, 1, 2.6, 1, 3.2, 0)
	local n = (t - 0.7) / 0.32
	local beat = t > 0.7 and t < 2.9 and 1 - n % 1 or 0
	local left = n % 2 < 1
	return { armL = turn((70 + (left and beat * 42 or 0)) * w, 0, -10 * w), armR = turn((70 + (left and 0 or beat * 42)) * w, 0, 10 * w), legL = turn(16 * w), legR = turn(-16 * w), head = turn(-4 * w) },
		CFrame.new(0, -0.6 * w, 0) * turn(-6 * w + beat * 6 * w, (left and 10 or -10) * beat * w)
end }
M.Spiral = { long = 4.2, at = function(t)
	local w = k(t, 0, 0, 0.8, 1, 3.6, 1, 4.2, 0)
	return { armL = turn(12 * w, 0, -92 * w), armR = turn(12 * w, 0, 92 * w), head = turn(26 * w), legL = turn(-10 * w), legR = turn(10 * w) }, CFrame.new(0, (2.4 + math.sin(t * 6) * 0.4) * w, 0) * turn(0, k(t, 0.8, 0, 3.7, 720), 0)
end }
M.Eruption = { long = 2.6, at = function(t)
	local hug = k(t, 0, 0, 0.5, 1, 1.2, 1, 1.32, 0)
	local burst = k(t, 1.2, 0, 1.34, 1, 2, 1, 2.6, 0)
	return { armL = turn(70 * hug + 60 * burst, 55 * hug, -75 * burst), armR = turn(70 * hug + 60 * burst, -55 * hug, 75 * burst), head = turn(-30 * hug + 38 * burst) },
		CFrame.new(0, -2 * hug + shiver(t, 0.14) * hug + burst * 0.8, 0) * turn(-26 * hug + 16 * burst, shiver(t, 3) * hug)
end }
M.Roar = { long = 1.6, at = function(t)
	local w = k(t, 0, 0, 0.35, -0.5, 0.6, 1, 1.2, 1, 1.6, 0)
	return { armL = turn(40 * w, 0, -70 * w), armR = turn(40 * w, 0, 70 * w), head = turn(34 * w, shiver(t, 5) * w) }, CFrame.new(0, w * 0.6, 0) * turn(14 * w, shiver(t, 2) * w)
end }
M.Stagger = { long = 2, at = function(t)
	local w = k(t, 0, 0, 0.2, 1, 1.5, 1, 2, 0)
	return { armL = turn(-20 * w, 0, (-45 + math.sin(t * 7) * 14) * w), armR = turn(-20 * w, 0, (45 + math.sin(t * 7) * 14) * w), head = turn(26 * w, math.sin(t * 6) * 26 * w) }, turn((16 + math.sin(t * 5) * 5) * w, 0, math.sin(t * 4.4) * 9 * w)
end }

-- how strongly a move shows at time t: it fades in and out, so nothing snaps
function M.weight(m, t: number): number return math.clamp(math.min(t * 9, (m.long + 0.2 - t) * 5), 0, 1) end
return M
