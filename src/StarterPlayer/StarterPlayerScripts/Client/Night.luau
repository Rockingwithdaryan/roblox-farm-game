-- First-person fighting, at night or with a weapon drawn in the day: weapon in hand, aiming, firing, reloading and swapping.
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local C = require(RS.Shared.Config)
local Kit = require(script.Parent.Kit)
local Flair = require(game:GetService("ReplicatedStorage").Shared.Flair)
local Hud = require(script.Parent.Hud)
local Fx = require(script.Parent.Fx)
local Puppets = require(script.Parent.Puppets)
local Arcana = require(script.Parent.Arcana)
local Glow = require(script.Parent.Glow)
local Impact = require(script.Parent.Impact)
local Hands = require(script.Parent.Hands)

local Night = { held = "popper", slash = require(script.Parent.SlashFx) }
local rad = math.rad
local view, nextShot, reloadStart, reloadEnd = nil, 0, 0, 0
local kick, swing, draw, bob, sway = 0, -9, 0, 0, Vector2.zero
local run, aim, climb, lastShot, combo = 0, 0, 0, -9, 0
local reload -- the reload being played: its tracks and sounds
local actions = Kit.Inputs:WaitForChild("Night")
local queued = false

-- SCOPES: these rifles are aimed through the glass. The gun goes out of sight and a lens fills the screen
local SCOPED = { longspur = true, longstalk = true, lookout = true, whiteout = true }
local lens
local function scope(on: boolean)
	if not lens then
		if not on then return end
		lens = Kit.make("ScreenGui", { Name = "Scope", IgnoreGuiInset = true, DisplayOrder = -5, ResetOnSpawn = false, Enabled = false, Parent = Kit.player:WaitForChild("PlayerGui") })
		local glass = Kit.make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.9, 0.9), SizeConstraint = Enum.SizeConstraint.RelativeYY, BackgroundTransparency = 1, Parent = lens })
		Kit.make("UICorner", { CornerRadius = UDim.new(1, 0), Parent = glass })
		Kit.make("UIStroke", { Thickness = 2200, Color = Color3.fromRGB(8, 9, 11), Parent = glass })
		-- a softer rim inside the black
		local rim = Kit.make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -16, 1, -16), BackgroundTransparency = 1, Parent = glass })
		Kit.make("UICorner", { CornerRadius = UDim.new(1, 0), Parent = rim })
		Kit.make("UIStroke", { Thickness = 10, Color = Color3.fromRGB(8, 9, 11), Transparency = 0.5, Parent = rim })
		for _, q in { { 0.5, 0.21, 0, 2 }, { 0.5, 0.79, 0, 2 }, { 0.21, 0.5, 2, 0 }, { 0.79, 0.5, 2, 0 } } do
			Kit.make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(q[1], q[2]), Size = UDim2.new(q[3] > 0 and 0.4 or 0, q[4], q[4] > 0 and 0.4 or 0, q[3]), BackgroundColor3 = Color3.fromRGB(8, 9, 11), BorderSizePixel = 0, Parent = glass })
		end
	end
	lens.Enabled = on
end

local function alive()
	local hum = Kit.player.Character and Kit.player.Character:FindFirstChildOfClass("Humanoid")
	return hum and hum.Health > 0
end

-- ANIMATION TRACKS ------------------------------------------------------------
-- Everything is in gun space: the middle of the gun is 0, the barrel points to -Z.
-- A track is a list of { time from 0 to 1, Vector3, CFrame or number }.
local V, CF = Vector3.new, CFrame.new
local function turn(x, y, z) return CFrame.Angles(rad(x), rad(y), rad(z)) end
local function track(keys, t: number)
	for i = 2, #keys do
		if t < keys[i][1] then
			local a, b = keys[i - 1], keys[i]
			local u = math.clamp((t - a[1]) / (b[1] - a[1]), 0, 1)
			if typeof(a[2]) == "number" then return a[2] + (b[2] - a[2]) * u * u * (3 - 2 * u) end
			return a[2]:Lerp(b[2], u * u * (3 - 2 * u))
		end
	end
	return keys[#keys][2]
end

-- the pieces of a gun that move on their own. Each is a part of the W_ model with that name
local moves = { mag = "mag", slide = "slide", pump = "pump", drum = "drum", round = "round", bolt = "bolt", lever = "lever", barrel = "barrel", arrow = "arrow", string = "string", blade = "blade", harpoon = "harpoon",
	claw_top = "claw_top", claw_bottom = "claw_bottom", claw_glow_top = "claw_top", claw_glow_bottom = "claw_bottom", bee = "bee", bee_eye_glow = "bee", mag_glow = "mag", barrel_glow = "barrel", barrel_front = "barrel",
	left = "off", left_glow = "off", left_piston = "off_ram", right_piston = "ram" } -- of a pair, the right one is the gun itself
local rackedAt = -9 -- when the slide was last let go
-- the drum turned out on its hinge. n: 0 shut, 1 open
local function swung(hinge: Vector3, n: number) return CF(hinge) * turn(0, 0, 78 * n) * CF(-hinge) end

-- how each gun is loaded
local style = {
	popper = "pistol", husker = "rifle", sunlance = "rifle", harrow = "shells", longstalk = "bolt", gourd = "drum",
	latch = "pistol", switchback = "pistol", deputy = "cylinder", marshal = "cylinder", cutdown = "break", gatekeeper = "shells", copperline = "shells", longspur = "bolt", lookout = "bolt",
	rattle = "rifle", ranger = "rifle", kestrel = "rifle", undertow = "rifle", breach = "rifle", ox = "rifle",
	-- crate weapons. Those without a loose magazine borrow the movement
	whiteout = "bolt", basilisk = "rifle", ripsaw = "rifle", leviathan = "rifle", requiem = "rifle", cindermaw = "rifle", eventide = "rifle", encore = "rifle", hivequeen = "rifle", sunfall = "bow",
}
-- guns with tall pieces near the eye are carried further out
local carry = { marshal = V(0, 0.1, -0.1), sunfall = V(-0.2, 0.12, -1.15), leviathan = V(0.2, -0.35, -1.6), encore = V(0.15, -0.3, -1.5) }
local LONG, HEAVY = V(0.05, -0.1, -0.7), V(0.15, -0.3, -1.35) -- rifles, and the big crate weapons
local STILL = CF()
-- turning a weapon over in the hands to look at it
local INSPECT = { { 0, STILL }, { 0.18, CF(-0.4, 0.3, 0.1) * turn(10, 46, -26) }, { 0.42, CF(-0.42, 0.32, 0.12) * turn(12, 56, -34) }, { 0.6, CF(-0.45, 0.32, 0.15) * turn(6, -36, 32) }, { 0.82, CF(-0.45, 0.34, 0.15) * turn(4, -44, 40) }, { 1, STILL } }
local inspectAt = -9
Night.flare = 0 -- how brightly a skin is lit up right now, on top of its slow pulse

-- Builds the hand and gun movement for one reload. empty: the magazine ran dry, so the gun is racked at the end.
-- The gun's own pieces move with the hand: o.mag is when the magazine is held, o.rack when the slide or handle is pulled.
local function makeReload(id: string, empty: boolean, shells: number)
	local v, g, at, box = view, view.grip, view.at, view.box
	local rest, right = v.left.Position, v.right.Position
	local away = V(g.X - 0.35, g.Y - 2.4, g.Z + 0.5) -- down at the belt, out of sight
	local kind = style[id]
	local o = { gun = {}, left = {}, sounds = {} }
	if kind == "bow" then
		-- the bow sinks a little while the hand is at the quiver. The hand and the arrow are moved by bowstring, below
		local down = CF(0.05, -0.2, 0.05) * turn(-8, 0, 6)
		o.gun = { { 0, STILL }, { 0.25, down }, { 0.55, down }, { 0.8, STILL } }
		o.left = { { 0, rest } }
	elseif kind == "rifle" or kind == "pistol" then
		local small = kind == "pistol"
		-- the hand wraps the lower half of the magazine
		local m, s = at.mag or g + V(0, -0.5, small and 0.1 or -0.8), box.mag or V(0.2, 0.6, 0.4)
		local well = small and m + V(-0.02, -0.2, 0) or m + V(-0.05, -s.Y * 0.24, -0.04)
		local slide = at.slide and at.slide + V(-box.slide.X / 2 - (small and 0 or 0.08), small and 0.08 or 0, small and box.slide.Z * 0.36 or 0) or g + V(-0.2, 0.3, -0.4)
		local up = small and CF(0.03, 0.62, -0.2) * turn(20, 11, -22) or CF(0.08, 0.5, -0.1) * turn(14, 9, -26) -- raised but kept to the side, magazine toward the free hand
		local k = empty and 1 or 1.3 -- without the rack, the rest fills the time
		local out = well + V(-0.03, small and -0.75 or -0.62, 0.06) -- clear of the gun
		o.mag, o.well = { 0.2 * k, 0.63 * k }, well
		o.gun = { { 0, STILL }, { 0.13 * k, up }, { 0.2 * k, up }, { 0.24 * k, up * turn(-6, 0, 5) }, { 0.32 * k, up * turn(3, -3, -3) }, { 0.52 * k, up * turn(2, -2, -4) }, { 0.59 * k, up * CF(0, 0.11, 0) * turn(6, 0, 0) }, { 0.63 * k, up * CF(0, 0.02, 0) }, { 0.67 * k, up } }
		o.left = { { 0, rest }, { 0.14 * k, well }, { 0.2 * k, well }, { 0.28 * k, out }, { 0.37 * k, away }, { 0.44 * k, away }, { 0.53 * k, out + V(0, 0.08, 0) }, { 0.59 * k, well }, { 0.64 * k, well } }
		o.sounds = { { 0.12 * k, "swing", 1.2 }, { 0.21 * k, "click", 0.7 }, { 0.57 * k, "thud", 2.2 }, { 0.59 * k, "click", 1.1 } }
		if empty then
			local tilt = CF(-0.12, 0.1, 0.18) * turn(8, 10, 22)
			for _, q in { { 0.76, tilt }, { 0.82, tilt * CF(0, 0, 0.14) * turn(4, 0, 0) }, { 0.86, tilt * CF(0, 0, -0.07) }, { 0.9, tilt } } do table.insert(o.gun, q) end
			for _, q in { { 0.75, slide }, { 0.81, slide + V(0, 0, 0.32) }, { 0.85, slide + V(-0.12, 0.08, 0.36) } } do table.insert(o.left, q) end
			o.rack, o.pull, o.locked = { 0.75, 0.82 }, slide, small and 0.28 or 0
			table.insert(o.sounds, { 0.79, "click", 0.6 })
			table.insert(o.sounds, { 0.83, "click", 1.5 })
		end
	elseif kind == "shells" then
		-- roll the gun over and thumb shells in one at a time, then pump
		local over = CF(-0.35, 0.5, 0.1) * turn(14, 18, -58)
		local port = g + V(-0.04, -0.34, -0.72)
		o.shell = {}
		o.gun, o.left = { { 0, STILL }, { 0.1, over } }, { { 0, rest } }
		local span = 0.72 / shells
		for i = 0, shells - 1 do
			local a = 0.1 + i * span
			for _, q in { { a + span * 0.3, port + V(-0.12, -1.6, 0.45) }, { a + span * 0.7, port - V(0, 0.12, -0.12) }, { a + span * 0.86, port + V(0, 0.06, -0.18) } } do table.insert(o.left, q) end
			table.insert(o.gun, { a + span * 0.68, over })
			table.insert(o.gun, { a + span * 0.86, over * CF(0, 0.04, -0.03) * turn(3, 0, 2) })
			table.insert(o.sounds, { a + span * 0.8, "click", 0.9 + i * 0.05 })
			table.insert(o.shell, { a + span * 0.3, a + span * 0.86 }) -- held from the belt until it is in the tube
		end
		for _, q in { { 0.88, rest }, { 0.92, rest + V(0, 0, 0.45) }, { 0.96, rest } } do table.insert(o.left, q) end
		for _, q in { { 0.88, CF(0, 0.05, 0.05) * turn(8, 4, -6) }, { 0.92, CF(0, 0, 0.14) * turn(5, 2, -8) } } do table.insert(o.gun, q) end
		o.rack, o.pull, o.locked = { 0.88, 0.96 }, rest, 0
		table.insert(o.sounds, { 0.9, "click", 0.55 })
		table.insert(o.sounds, { 0.95, "click", 0.8 })
	elseif kind == "bolt" then
		-- the trigger hand works the bolt while the other hand swaps the magazine
		local up = CF(-0.5, 0.85, -0.35) * turn(20, 26, -46)
		local m = at.mag or g + V(0, -0.1, -0.65)
		local well, handle = m + V(-0.03, -0.2, 0), g + V(0.2, 0.08, -0.35)
		local out = well + V(-0.03, -0.6, 0.05)
		o.mag, o.well = { 0.36, 0.7 }, well
		o.gun = { { 0, STILL }, { 0.1, CF(0, 0.08, 0.1) * turn(6, 4, 12) }, { 0.2, CF(0, 0.05, 0.2) * turn(9, 4, 14) }, { 0.31, up }, { 0.36, up }, { 0.4, up * turn(-5, 0, 4) }, { 0.5, up * turn(3, -2, -3) }, { 0.6, up }, { 0.66, up * CF(0, 0.1, 0) * turn(5, 0, 0) }, { 0.7, up }, { 0.78, CF(0, 0.06, 0.18) * turn(8, 4, 14) }, { 0.86, CF(0, 0.05, 0) * turn(4, 3, 10) } }
		o.right = { { 0, right }, { 0.08, handle }, { 0.12, handle + V(0, 0.16, 0) }, { 0.2, handle + V(0, 0.16, 0.6) }, { 0.3, right }, { 0.7, right }, { 0.77, handle + V(0, 0.16, 0.6) }, { 0.84, handle + V(0, 0.16, 0) }, { 0.88, handle }, { 0.96, right } }
		o.left = { { 0, rest }, { 0.24, rest }, { 0.32, well }, { 0.36, well }, { 0.42, out }, { 0.5, away }, { 0.54, away }, { 0.61, out }, { 0.66, well }, { 0.71, well }, { 0.84, rest } }
		o.sounds = { { 0.11, "click", 0.8 }, { 0.19, "click", 0.6 }, { 0.37, "click", 0.7 }, { 0.65, "thud", 2.1 }, { 0.83, "click", 0.7 }, { 0.87, "click", 1.2 } }
	elseif kind == "break" then
		-- tip the barrels down, drop two shells in, snap it shut
		local open = CF(-0.35, 0.42, 0.05) * turn(20, 16, -14)
		local b = at.barrel or g + V(0, 0.4, -1.6)
		local back = (box.barrel or V(0.5, 0.4, 2)).Z / 2
		o.breech, o.tip = b + V(0, -0.2, back), { { 0, 0 }, { 0.14, 0 }, { 0.26, 1 }, { 0.8, 1 }, { 0.88, 0 } }
		local port = o.breech + V(0, 0.42, 0.1)
		o.gun = { { 0, STILL }, { 0.14, open }, { 0.26, open * turn(-7, 0, 0) }, { 0.32, open }, { 0.7, open }, { 0.75, open * CF(0, -0.05, 0) * turn(-3, 0, 0) }, { 0.8, open }, { 0.88, CF(0, 0.12, 0) * turn(12, 5, -4) } }
		o.left = { { 0, rest }, { 0.16, rest }, { 0.28, rest + V(0, -0.35, 0.1) }, { 0.4, away }, { 0.46, away }, { 0.62, port + V(-0.05, 0.1, 0.8) }, { 0.72, port }, { 0.8, port + V(-0.3, -0.5, 0) }, { 0.87, rest } }
		o.shell = { { 0.42, 0.72 } }
		o.sounds = { { 0.15, "click", 0.7 }, { 0.25, "thud", 1.7 }, { 0.7, "click", 1 }, { 0.73, "click", 0.85 }, { 0.87, "thud", 2 } }
	else
		-- swing the drum out to the side, drop the spent rounds, feed fresh ones in from behind, flick it shut
		local open = CF(-0.5, 0.42, -0.1) * turn(24, 30, -20)
		local d = at.drum or g + V(0, 0.17, -0.93)
		local small = kind == "cylinder" -- a revolver
		local grab = d + (small and V(-0.36, -0.14, 0.05) or V(-0.62, -0.12, 0.1))
		if small then o.shell = {} end
		o.hinge, o.drum = d + (small and V(-0.17, -0.2, 0) or V(-0.5, -0.36, 0)), { { 0, 0 }, { 0.12, 0 }, { 0.19, 1 }, { 0.82, 1 }, { 0.88, 0 } }
		o.rounds = {}
		o.gun, o.left = { { 0, STILL }, { 0.12, open }, { 0.2, open * turn(-10, 0, -14) }, { 0.25, open } }, { { 0, rest }, { 0.11, grab }, { 0.19, grab + V(-0.45, -0.2, 0) }, { 0.25, away } }
		table.insert(o.sounds, { 0.12, "click", 0.6 })
		table.insert(o.sounds, { 0.2, "thud", 1.6 })
		local span = 0.54 / shells
		for i = 1, shells do
			local a = 0.25 + (i - 1) * span
			local n = 6 - shells + i
			local seat = (swung(o.hinge, 1) * CF((at["round" .. n] or d) + V(0, -0.05, 0.5))).Position -- the hand's place when round n is home
			for _, q in { { a + span * 0.2, away }, { a + span * 0.62, seat + V(-0.1, -0.12, 0.8) }, { a + span * 0.92, seat } } do table.insert(o.left, q) end
			table.insert(o.gun, { a + span * 0.7, open })
			table.insert(o.gun, { a + span * 0.92, open * CF(0, 0.02, -0.05) * turn(2, 0, 0) })
			table.insert(o.sounds, { a + span * 0.88, "thud", 1.9 })
			o.rounds[n] = { a + span * 0.2, a + span * 0.92, seat }
			if small then table.insert(o.shell, { a + span * 0.2, a + span * 0.92 }) end
		end
		for _, q in { { 0.82, grab + V(-0.45, -0.2, 0) }, { 0.88, grab } } do table.insert(o.left, q) end
		table.insert(o.gun, { 0.82, open })
		table.insert(o.gun, { 0.88, open * turn(4, -6, 16) })
		table.insert(o.sounds, { 0.87, "click", 1.1 })
	end
	table.insert(o.gun, { 1, STILL })
	table.insert(o.left, { 1, rest })
	if o.right then table.insert(o.right, { 1, right }) end
	return o
end

-- THE AXE ---------------------------------------------------------------------
-- An axe pose, seen from the camera: where the hands are, where the head points, and which way the edge faces.
local function hold(at: Vector3, head: Vector3, edge: Vector3) return CF(at) * CFrame.lookAlong(Vector3.zero, head, -edge) end
local UPRIGHT = hold(V(0.95, -1.5, -2.6), V(-0.1, 1, -0.12), V(-0.1, 0, -1))
-- Three blows that follow one another: right to left, left to right, then straight down from overhead.
-- Each is drawn back to the first pose, struck through the second into the third, then brought upright again.
local chops = {
	{ hold(V(1.25, -0.95, -2.1), V(0.86, 0.5, 0.15), V(-0.15, 0, -1)), hold(V(0.35, -0.8, -2.5), V(0.1, 0.16, -1), V(-1, -0.1, -0.1)), hold(V(-0.75, -1, -2.2), V(-0.92, -0.05, -0.3), V(-0.3, -0.1, 0.92)) },
	{ hold(V(-0.7, -0.95, -2.1), V(-0.86, 0.5, 0.15), V(0.15, 0, -1)), hold(V(0.2, -0.8, -2.5), V(-0.1, 0.16, -1), V(1, -0.1, -0.1)), hold(V(1.15, -1, -2.2), V(0.92, -0.05, -0.3), V(0.3, -0.1, 0.92)) },
	{ hold(V(0.2, -0.25, -1.9), V(0.05, 0.75, 0.66), V(0, 0.66, -0.75)), hold(V(0.15, -0.45, -2.4), V(0, 0.5, -0.86), V(0, -0.86, -0.5)), hold(V(0.1, -0.9, -2.45), V(0, -0.22, -0.975), V(0, -0.975, 0.22)) },
}
-- Long crate weapons are held lower and further out. smash: only the overhead blow
local heavy = { bloodmoon = { ready = hold(V(1.5, -2, -3.4), V(-0.28, 1, -0.3), V(-0.75, 0.1, -0.65)), far = V(0, -0.25, -0.9) }, stormbell = { ready = hold(V(2, -2.7, -4.3), V(-0.2, 1, -0.22), V(-0.35, 0, -1)), far = V(0, -0.2, -0.8), smash = true } }
-- turns a weapon whose handle runs up and down the way the axe lies: head toward -Z, edge down
local LAID = CFrame.fromMatrix(Vector3.zero, V(1, 0, 0), V(0, 0, 1), V(0, -1, 0))
local axeFrom, axeNow = UPRIGHT, UPRIGHT -- the pose a swing started from, and the current one
local function chopPose(keys, t: number)
	if t < 0.26 then
		local u = t / 0.26
		return axeFrom:Lerp(keys[1], u * u * (3 - 2 * u))
	elseif t < 0.52 then
		-- one unbroken, quickening stroke
		local u = ((t - 0.26) / 0.26) ^ 1.6
		if u < 0.5 then return keys[1]:Lerp(keys[2], u * 2) end
		return keys[2]:Lerp(keys[3], u * 2 - 1)
	elseif t < 0.62 then return keys[3] end
	local u = (t - 0.62) / 0.38
	return keys[3]:Lerp(view and view.ready or UPRIGHT, u * u * (3 - 2 * u))
end
local CHOP = 0.58 -- seconds
local BITE = 0.4 -- share of the swing when the blade lands

-- What the hands carry in a reload: shells, rounds, cases. Each is a few cylinders { radius, back end, front end, aside, up, color, metal }
local RED, BRASS, DARK = Color3.fromRGB(176, 40, 34), Color3.fromRGB(202, 162, 78), Color3.fromRGB(50, 50, 55)
local CARRIED = {
	shell = { { 0.085, -0.08, 0.2, 0, 0, RED }, { 0.09, -0.17, -0.08, 0, 0, BRASS, true } },
	round = { { 0.055, -0.17, 0.1, 0, 0, BRASS, true }, { 0.035, 0.1, 0.2, 0, 0, DARK, true } },
	case = { { 0.055, -0.13, 0.13, 0, 0, BRASS, true } },
	loader = { { 0.19, -0.1, 0, 0, 0, DARK } },
	orb = { { 0.3, -0.3, 0.3, 0, 0, Color3.fromRGB(140, 60, 255), Enum.Material.Neon, true } }, -- the last one: a ball
	note = { { 0.17, -0.32, -0.22, 0, 0, BRASS, true }, { 0.13, -0.22, 0.22, 0, 0, Color3.fromRGB(215, 120, 255), Enum.Material.Neon }, { 0.17, 0.22, 0.32, 0, 0, BRASS, true } },
	comb = {}, bundle = {},
}
for i = 1, 6 do table.insert(CARRIED.loader, { 0.05, 0, 0.3, 0.115 * math.cos(i * math.pi / 3), 0.115 * math.sin(i * math.pi / 3), BRASS, true }) end
for _, q in { { 0, 0 }, { 0.27, 0 }, { -0.27, 0 }, { 0.135, 0.235 }, { -0.135, 0.235 }, { 0.135, -0.235 }, { -0.135, -0.235 } } do table.insert(CARRIED.comb, { 0.15, -0.1, 0.1, q[1], q[2], Color3.fromRGB(255, 176, 40), Enum.Material.Neon }) end
for _, q in { { 0, 0 }, { 0.135, 0.235 }, { -0.135, -0.235 } } do table.insert(CARRIED.comb, { 0.1, -0.13, 0.13, q[1], q[2], Color3.fromRGB(150, 100, 50) }) end
for _, q in { { 0, 0 }, { 0.08, 0.05 }, { -0.08, 0.05 }, { 0.05, -0.08 }, { -0.05, -0.08 } } do
	table.insert(CARRIED.bundle, { 0.022, -0.7, 1.4, q[1], q[2], Color3.fromRGB(160, 114, 70) })
	table.insert(CARRIED.bundle, { 0.05, 1.4, 1.62, q[1], q[2], Color3.fromRGB(230, 190, 90), true })
	table.insert(CARRIED.bundle, { 0.06, -0.7, -0.35, q[1], q[2], Color3.fromRGB(255, 160, 60), Enum.Material.Neon })
end
-- list: from Hands.step, { name, place seen from the camera } by number. Things not in it are put out of sight
local function showProps(props, list, model: Model, eye: CFrame)
	for i, p in list or {} do
		if not props[i] then
			local made = {}
			for _, q in CARRIED[p[1]] or {} do
				local c = Instance.new("Part")
				c.Shape, c.Size, c.Color, c.Material = q[8] and Enum.PartType.Ball or Enum.PartType.Cylinder, V(q[3] - q[2], q[1] * 2, q[1] * 2), q[6], q[7] == true and Enum.Material.Metal or q[7] or Enum.Material.SmoothPlastic
				c.Anchored, c.CanCollide, c.CanQuery, c.CanTouch, c.CastShadow = true, false, false, false, false
				c.Parent = model
				table.insert(made, { c, CF(q[4], q[5], -(q[2] + q[3]) / 2) * turn(0, 90, 0) })
			end
			props[i] = made
		end
	end
	for i, made in props do
		local p = list and list[i]
		for _, q in made do
			q[1].LocalTransparencyModifier = p and 0 or 1
			if p then q[1].CFrame = eye * p[2] * q[2] end
		end
	end
end
-- the clicks and knocks of a reload, by how hard each one is
local function knock(n: number)
	if n > 55 then Kit.sound("thud", nil, 2.1) Kit.sound("click", nil, 1.1) else Kit.sound("click", nil, 0.6 + n * 0.012) end
end
local function clearView()
	if view then view.model:Destroy() view = nil end
	reload = nil
	workspace.CurrentCamera.FieldOfView = 70
end
-- Copies the arms off the player's character. Returns { right = { { part, offset }, ... }, left = ... }
-- very light skin glows this close to the eye, so it is held a little darker
local function soft(c: Color3): Color3
	local top = math.max(c.R, c.G, c.B)
	return top > 0.62 and Color3.new(c.R * 0.62 / top, c.G * 0.62 / top, c.B * 0.62 / top) or c
end
-- long: the arms Client.Hands moves, which are one piece each
local function ownArms(view: Model, long: boolean?)
	local character = Kit.player.Character
	local arms = { right = {}, left = {} }
	local m = Instance.new("Model")
	m.Name = "Arms"
	-- clothes only show on a model that has a Humanoid
	local hum = Instance.new("Humanoid")
	hum.DisplayDistanceType, hum.HealthDisplayType = Enum.HumanoidDisplayDistanceType.None, Enum.HumanoidHealthDisplayType.AlwaysOff
	hum.RequiresNeck, hum.BreakJointsOnDeath, hum.EvaluateStateMachine = false, false, false
	hum.Parent = m
	for _, class in { "Shirt", "BodyColors" } do
		local worn = character and character:FindFirstChildOfClass(class)
		if worn then
			local c = worn:Clone()
			if class == "BodyColors" then c.LeftArmColor3, c.RightArmColor3 = soft(c.LeftArmColor3), soft(c.RightArmColor3) end
			c.Parent = m
		end
	end
	for group, side in { right = "Right", left = "Left" } do
		local chain = {}
		for _, name in { "Hand", "LowerArm", "UpperArm" } do
			local p = character and character:FindFirstChild(side .. name)
			if p and p:IsA("BasePart") then table.insert(chain, p) end
		end
		local whole = character and character:FindFirstChild(side .. " Arm")
		if #chain < 3 then chain = { whole } end
		if not chain[1] then
			-- the character hasn't loaded: a plain arm until it has
			local plain = Instance.new("Part")
			plain.Name, plain.Size, plain.Color = side .. " Arm", V(1, 2, 1), Color3.fromRGB(214, 164, 128)
			chain = { plain }
		end
		local n = 0.5 / math.max(0.4, chain[math.min(2, #chain)].Size.X) -- as wide as a hand should look beside these guns
		local at = CF()
		for i, p in chain do
			if i > 1 then
				-- laid out straight along the wrist and the elbow
				local joint = i == 2 and side .. "WristRigAttachment" or side .. "ElbowRigAttachment"
				local a, b = chain[i - 1]:FindFirstChild(joint), p:FindFirstChild(joint)
				at *= a and b and CF(a.Position) * CF(-b.Position) or CF(0, (chain[i - 1].Size.Y + p.Size.Y) / 2, 0)
			elseif #chain == 1 then at = CF(0, p.Size.Y * 0.36, 0) end
			local c = p:Clone()
			c.Color = soft(c.Color)
			for _, d in c:GetDescendants() do
				if d:IsA("JointInstance") or d:IsA("Constraint") or d:IsA("Attachment") or d:IsA("LuaSourceContainer") or d:IsA("Sound") or d:IsA("TouchTransmitter") then d:Destroy() end
			end
			local mesh = c:FindFirstChildOfClass("SpecialMesh")
			if mesh and mesh.MeshType == Enum.MeshType.FileMesh then mesh.Scale *= n end
			c.Size = long and Hands.ArmSize or c.Size * n
			c.Transparency = 0
			c.Parent = m
			table.insert(arms[group], { c, long and CF() or turn(90, 0, 0) * CF(at.Position * n) })
		end
	end
	m.Parent = view
	return arms
end
-- THE BOW. The hand draws the string and the arrow back together, lets go, takes the next arrow from a quiver behind the
-- shoulder and puts it on the string. t (0 to 1) is how far along that is, nil while an arrow is on the string.
local FETCH = { { 0.12, "swing", 1.5 }, { 0.42, "click", 0.7 }, { 0.5, "swing", 1.9 }, { 0.92, "click", 1.3 } }
-- returns where the hand is, where the arrow is (false: none) and how far back the string is, all in the bow's own space
local function bowstring(b, cf: CFrame, cam: CFrame, t: number?, since: number, stocked: boolean)
	local onString = b.nock + V(0, -0.1, 0.03)
	local far = 0.85 * (1 - (1 - Arcana.drawn) ^ 2)
	if not t then
		b.last, b.heard = far, 0
		return onString + V(0, 0, far), stocked and CF(0, 0, far), far
	end
	for _, q in FETCH do if t >= q[1] and b.heard < q[1] and (stocked or q[1] < 0.2) then Kit.sound(q[2], nil, q[3]) end end
	b.heard = t
	local quiver = cf:PointToObjectSpace(cam * V(1.45, 0.1, 0.25))
	local by = cf:PointToObjectSpace(cam * V(1.7, -0.5, -1.45)) -- out to the side on the way, so the hand never fills the view
	local let = onString + V(0, 0, b.last)
	local hand = track({ { 0, let }, { 0.1, let + V(0.06, -0.04, 0.22) }, { 0.24, by }, { 0.36, quiver }, { 0.42, quiver - V(0, 0.12, 0) }, { 0.48, quiver }, { 0.62, by }, { 0.82, onString + V(0.08, 0.14, 0.3) }, { 0.94, onString }, { 1, onString } }, t)
	local arrow: any = false
	if t > 0.42 and stocked then
		-- it hangs point down in the quiver, and swings level on its way to the string
		local hang = cf.Rotation:Inverse() * cam.Rotation * turn(-88, 0, 0) * cam.Rotation:Inverse() * cf.Rotation
		local u = math.clamp((t - 0.46) / 0.36, 0, 1)
		arrow = CF(hand + V(0, 0.1, -0.03)) * hang:Lerp(STILL, u * u * (3 - 2 * u)) * CF(-b.nock)
	end
	-- the string snaps forward and trembles out
	return hand, arrow, b.last * math.exp(-since * 26) * math.cos(since * 70)
end
local function buildView(id)
	clearView()
	local model = RS.Assets["W_" .. id:upper()]:Clone()
	Flair.paint(model, Kit.profile and Kit.profile.wear.wrap, not Glow.lowParticles)
	Night.flare, inspectAt = 1, -9
	local center, size = model:GetBoundingBox()
	local big = heavy[id]
	if big then center *= LAID end
	local kept = model:GetAttribute("KeepPivot") and center:PointToObjectSpace(model:GetPivot().Position)
	local parts, offsets, groups, where, box = {}, {}, {}, {}, {}
	local bow
	local function add(p, offset, group)
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		table.insert(parts, p)
		table.insert(offsets, offset)
		table.insert(groups, group)
	end
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			local moving = moves[(d.Name:gsub("%d", ""))]
			add(d, center:Inverse() * d.CFrame, moving and (d.Name:find("%d") and d.Name or moving) or "gun")
			local half = d.Name:match("^string(%d)")
			if half then
				-- each half of a bow's string runs from a tip of the bow to the arrow
				local o = center:Inverse() * d.CFrame
				bow = bow or { last = 0, heard = 0, push = 0 }
				bow["tip" .. half], bow.nock = o * V(0, 0, -d.Size.Z / 2), o * V(0, 0, d.Size.Z / 2)
			end
			-- where each moving piece sits
			local at = d:GetAttribute("At")
			if at then where[d.Name], box[d.Name] = center:PointToObjectSpace(model:GetPivot() * at), d:GetAttribute("Box") end
		end
	end
	-- the player's own arms, with their own skin and sleeves. Each hand moves on its own.
	-- In a hand's space the hand is 0, the arm runs back along +Z and the thumb side is +Y.
	local mine = Hands.set(id) -- the new motion, for the guns that have it
	local arms = ownArms(model, mine)
	local function arm(group, x, z, y)
		for _, q in arms[group] do add(q[1], q[2], group) end
		return CF(x, y or -0.42, z)
	end
	local melee = C.Weapons[id].melee
	local left, right
	-- the pivot of a weapon is where the right hand holds it, and the attribute Left is where the other hand goes from there
	local g = kept or V(0, 0, size.Z * 0.2)
	local other = model:GetAttribute("Left")
	local small = not melee and size.Z <= 2.6
	if style[id] == "bow" then
		-- one hand on the bow, the other on the string
		left = arm("left", g.X, g.Z + 0.05, g.Y - 0.12)
		right = arm("right", g.X, g.Z + 1.12, g.Y - 0.1)
	elseif big then
		right = arm("right", g.X, g.Z - 0.35, g.Y)
		left = arm("left", g.X, g.Z + 0.75, g.Y)
	elseif melee then
		-- both hands around the lower half of the handle
		right = arm("right", g.X, g.Z - 0.42, g.Y)
		left = arm("left", g.X, g.Z + 0.42, g.Y)
	elseif kept then
		right = arm("right", g.X, g.Z, g.Y)
		if other then left = arm("left", g.X + other.X - 0.1, g.Z + other.Z, g.Y + other.Y - 0.1)
		else left = arm("left", g.X - 0.16, g.Z - 0.06, g.Y - 0.15) end -- a second hand steadies the pistol
		g += V(0, small and 0 or 0.3, -0.12) -- what a reload is measured from
	else
		right = arm("right", 0.05, size.Z * 0.2)
		left = arm("left", -0.15, -size.Z * 0.16)
	end
	-- a pistol magazine is hidden inside the grip, so only its foot belongs to the model. This is the rest of it
	if where.mag and style[id] == "pistol" then
		local tube = Instance.new("Part")
		tube.Material, tube.Color, tube.Size, tube.Parent = Enum.Material.Metal, Color3.fromRGB(58, 60, 66), V(0.17, 0.62, 0.24), model
		add(tube, CF(where.mag + V(0, 0.33, -0.13)) * turn(-20, 0, 0), "mag")
		where.mag += V(0, 0.2, -0.08)
	end
	-- brass ends for the launcher's rounds, hidden inside the drum until it opens
	for i = 1, 6 do
		if where["round" .. i] then
			for k, q in { { 0.34, 0.05, Color3.fromRGB(202, 162, 78) }, { 0.12, 0.06, Color3.fromRGB(120, 60, 40) } } do
				local cap = Instance.new("Part")
				cap.Shape, cap.Size, cap.Color, cap.Material, cap.Parent = Enum.PartType.Cylinder, V(q[2], q[1], q[1]), q[3], Enum.Material.Metal, model
				add(cap, CF(where["round" .. i] + V(0, 0, box["round" .. i].Z / 2 + 0.01 * k)) * turn(0, 90, 0), "round" .. i)
			end
		end
	end
	-- the shotgun shell carried during a reload: red case, brass base
	if style[id] == "cylinder" then
		local shell = Instance.new("Part")
		shell.Shape, shell.Size, shell.Color, shell.Material, shell.Parent = Enum.PartType.Cylinder, V(0.24, 0.11, 0.11), Color3.fromRGB(202, 162, 78), Enum.Material.Metal, model
		add(shell, turn(0, 90, 0), "shell")
	elseif style[id] == "break" or style[id] == "shells" then
		for i, q in { { V(0.3, 0.17, 0.17), Color3.fromRGB(176, 40, 34), 0 }, { V(0.1, 0.185, 0.185), Color3.fromRGB(202, 162, 78), 0.18 } } do
			local shell = Instance.new("Part")
			shell.Shape, shell.Size, shell.Color, shell.Material, shell.Parent = Enum.PartType.Cylinder, q[1], q[2], i == 1 and Enum.Material.SmoothPlastic or Enum.Material.Metal, model
			add(shell, CF(0, 0, q[3]) * turn(0, 90, 0), "shell")
		end
	end
	model.Name = "View"
	local eye, nose = model:FindFirstChild("sight"), model:GetAttribute("Nose")
	eye = eye and center:PointToObjectSpace(eye.Position)
	nose = nose and center:PointToObjectSpace(model:GetPivot() * nose)
	-- glowing pieces light up the dark a little
	if C.Weapons[id].relic and parts[1] then
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Parent = C.Weapons[id].color, 9, 0.45, parts[1]
	end
	if C.Weapons[id].relic and parts[1] then Glow.wear(parts[1], C.Weapons[id].color, 9, 0.16) end
	model.Parent = workspace.CurrentCamera
	local hands
	if mine then
		-- origin: from the middle of the model to where the motion is measured from
		local origin = center:Inverse() * model:GetPivot() * CF(Hands.motions[id].zero) * Hands.base(id):Inverse()
		hands = { origin = origin, back = origin:Inverse(), eye = eye and Hands.file(origin:PointToObjectSpace(eye)), far = model:GetAttribute("Eye") or 2.1, props = {} }
	end
	view = { hands = hands, model = model, out = kept and (melee and 0.3 or 0.75) or 0, low = kept and not melee and 0.14 or 0, parts = parts, offsets = offsets, groups = groups, size = size, id = id, left = left, right = right, grip = g, at = where, box = box, ready = big and big.ready, held = g, eye = eye and V(-eye.X, -eye.Y, -eye.Z - (model:GetAttribute("Eye") or 2.1)), nose = nose, spin = 0, bow = bow, far = big and big.far or Vector3.zero, tilt = style[id] == "bow" and turn(0, 0, -58) or STILL }
	axeFrom, axeNow = view.ready or UPRIGHT, view.ready or UPRIGHT
	draw = 1
end

function Night.equip(id: string)
	if not Kit.profile or not Kit.profile.weapons[id] then return end
	Night.aimTap = false
	Night.held, combo = id, 0
	reloadEnd, reload = 0, nil
	if Kit.armed() then buildView(id) end
	Arcana.reset(Kit.armed() and id)
	Hud.gun(id, false)
	Kit.sound(C.Weapons[id].melee and "click" or "mag")
	task.spawn(Kit.call, "equip", id)
end

function Night.owned()
	return C.arsenal(Kit.profile)
end
function Night.slot(i: number) local id = Night.owned()[i] if id and id ~= Night.held then Night.equip(id) end end

-- The server fills the gun as well, but its answer takes a moment to travel here. Without filling it on this side at once,
-- the gun was still empty when its reload was over, and it reloaded a second time.
local refill, filled = nil, nil
local function settle()
	local q = refill
	if not q or os.clock() < q.at then return end
	refill = nil
	local d, a = C.Weapons[q.id], Kit.ammo[q.id]
	if Night.held ~= q.id or not a then return end
	if a.mag ~= q.mag then return Hud.gun(q.id, false) end -- the answer was here first. The screen still said "Reloading" until the next shot
	local n = math.min(d.mag - a.mag, a.reserve)
	a.mag += n
	a.reserve -= n
	filled = { id = q.id, at = os.clock() }
	Hud.gun(q.id, false)
end
-- ammo from the server. A count sent before the last shots were fired must not put them back
function Night.counted(guns)
	local mine = filled and os.clock() - filled.at < 1.5 and Kit.ammo[filled.id]
	local new = mine and guns[filled.id]
	if new and new.mag > mine.mag then new.mag = mine.mag end
	local was, now = Kit.ammo[Night.held], guns[Night.held]
	Kit.ammo = guns
	if Kit.armed() then
		Hud.gun(Night.held, os.clock() < reloadEnd)
		-- the gun had run dry and rounds were found: it loads by itself
		if was and now and was.mag + was.reserve <= 0 and now.mag <= 0 and now.reserve > 0 then task.defer(Night.reload) end
	end
end
local function empty(id: string) local a = Kit.ammo[id] if Night.held == id and a and a.mag <= 0 then Night.reload() end end

function Night.reload()
	settle()
	local d, a = C.Weapons[Night.held], Kit.ammo[Night.held]
	if d.melee or not a or a.mag >= d.mag or a.reserve <= 0 or os.clock() < reloadEnd then return end
	reloadStart = os.clock()
	reloadEnd = reloadStart + C.reloadTime(d, a) * (Kit.profile.perks.quickpick and 0.6 or 1)
	refill = { id = Night.held, mag = a.mag, at = reloadEnd }
	if view and view.hands then
		reload = { last = 0 }
		Hands.reload(reloadEnd - reloadStart, a.mag > 0, math.min(d.mag - a.mag, a.reserve))
	elseif view then
		reload = makeReload(Night.held, a.mag <= 0, math.clamp(math.min(d.mag - a.mag, a.reserve), 1, 6))
		reload.last = 0
	end
	Hud.gun(Night.held, true)
	task.spawn(Kit.call, "reload")
end

-- What a shot passes through. The night barrier and the doorways of the gates are solid while they are up, and a solid part always stops a ray
-- (CanQuery only counts on parts that can be walked through), so they have to be named here.
local function ghosts()
	local out = { Kit.player.Character }
	for _, q in { workspace.CurrentCamera, workspace:FindFirstChild("Fx") or false, workspace:FindFirstChild("NightWall") or false } do if q then table.insert(out, q) end end
	local gates = workspace:FindFirstChild("Farm") and workspace.Farm:FindFirstChild("Gates")
	for _, g in gates and gates:GetChildren() or {} do
		local b = g:FindFirstChild("Blocker")
		if b then table.insert(out, b) end
	end
	-- friends don't stop bullets either
	for _, plr in game:GetService("Players"):GetPlayers() do if plr ~= Kit.player and plr.Character then table.insert(out, plr.Character) end end
	return out
end

local function zombieOf(part)
	local m = part
	while m and m.Parent ~= Puppets.folder do m = m.Parent end
	return m and m:GetAttribute("Id")
end

local function muzzle()
	local cam = workspace.CurrentCamera.CFrame
	if view and view.nose and view.cf and not (SCOPED[view.id] and aim > 0.82) then return view.cf * view.nose end
	return view and (cam * CFrame.new(0.7 * (1 - aim), -0.55 + aim * 0.3, -1.6 - view.out - view.size.Z * 0.5)).Position or cam.Position
end

local function shoot()
	settle()
	local now = os.clock()
	local d, a = C.Weapons[Night.held], Kit.ammo[Night.held]
	if now < nextShot or now < reloadEnd or not alive() then return end
	if not d.melee then
		if not a then return end
		if a.mag <= 0 then return Night.reload() end
		a.mag -= 1
	end
	nextShot = now + d.rate
	local cam = workspace.CurrentCamera.CFrame
	local origin = cam.Position
	local hits, tip = {}, origin + cam.LookVector * d.range
	local headshot = false
	if d.melee then
		local used = Night.held
		swing, combo, axeFrom = now, now - swing < 1.3 and combo % (Hands.blows() or d.relic and 2 or #chops) + 1 or 1, axeNow
		local blow = combo
		if d.beats then nextShot = now + d.rate * d.beats[blow] end -- some blows of a combo take longer
		local lands = Hands.swing(combo) or CHOP * BITE
		Kit.sound("swing", nil, d.relic and 0.6 or Night.slash.pitch(used))
		if view then Night.slash.swing(view.model, used, blow, lands) end
		task.delay(lands, function()
			if not Kit.armed() or not alive() or Night.held ~= used then return end
			local from = workspace.CurrentCamera.CFrame
			local struck, bitten = {}, {}
			local way = not d.relic and Night.slash.way(used, blow, from) -- which way the blade goes through them
			for _, z in Puppets.live do
				if z.zombie and not z.died then
					local to = z.cf.Position + Vector3.new(0, z.rig.size.Y * 0.5, 0) - from.Position
					if to.Magnitude < d.range + z.rig.size.X * 0.4 and to.Unit:Dot(from.LookVector) > (d.arc or d.cleave and 0.2 or 0.45) and #struck < (d.cleave or 3) then
						table.insert(struck, { tonumber(z.root.Name), false })
						table.insert(bitten, z)
						z.bled = os.clock()
						Impact.push(z, from.LookVector, d.relic and 30 or d.shove and 34 or 20)
						Glow.blood(z.cf.Position + Vector3.new(0, z.rig.size.Y * 0.6, 0), way or from.RightVector * (combo % 2 == 0 and 0.8 or -0.8) + from.LookVector * 0.4, 2)
					end
				end
			end
			if d.relic then Fx.relic(used, from.Position, from.LookVector, from.Position + from.LookVector * d.range) climb -= 1.5 end
			local last = d.finish and blow == d.finish.after
			if not d.relic then Night.slash.hit(used, blow, from, bitten, last) end
			if #struck > 0 then
				Glow.shake(0.2 + math.min(0.3, #struck * 0.05))
				if d.relic then for _, z in Puppets.live do if z.zombie then for _, h in struck do if tonumber(z.root.Name) == h[1] then Glow.hit(z.cf.Position + Vector3.new(0, z.rig.size.Y * 0.6, 0), d.color, 0.9) end end end end end
				Hud.hit(false)
				Kit.sound("thud", nil, 1.5)
				climb -= 1.2
			end
			Kit.Net.Shot:FireServer(from.Position, from.Position + from.LookVector * d.range, struck, last and 1 or nil)
		end)
		return
	else
		kick = math.min(kick + d.recoil * 0.4 * (1 - aim * 0.4), 3)
		climb += math.min(2.4, d.recoil * 0.4)
		lastShot = now
		Hands.shot(d.rate, aim, a and a.mag)
		Hud.spread = math.min(26, Hud.spread + 5 + d.recoil * 3)
		Kit.shot(d)
		local from = muzzle()
		local used = Night.held
		Glow.case(view, style[used], d)
		Impact.fire(from, cam.LookVector, d, aim, function() return view and view.id == used and aim < 0.82 and muzzle() or nil end)
		local weight = math.clamp(d.recoil * 0.26, 0.2, 1) * (d.pellets and 0.5 or 1)
		for pellet = 1, d.pellets or 1 do
			local s = d.spread * (1 - aim * (d.pellets and 0.45 or 0.92))
			local dir = (cam * CFrame.Angles(rad((math.random() - 0.5) * s), rad((math.random() - 0.5) * s), 0)).LookVector
			local params = RaycastParams.new()
			local skip = ghosts()
			params.FilterDescendantsInstances = skip
			local at, left = origin, d.pierce or 1
			local stop = origin + dir * d.range
			while left > 0 do
				local r = workspace:Raycast(at, stop - at, params)
				if not r then break end
				local id = zombieOf(r.Instance)
				if not id then
					stop = r.Position
					if not d.splash then Impact.surface(r, d.color, weight) end
					break
				end
				local head = r.Instance:GetAttribute("Limb") == "head"
				headshot = headshot or head
				table.insert(hits, { id, head })
				local puppet = Puppets.live[workspace.Zombies:FindFirstChild(tostring(id))]
				if puppet then
					puppet.hitSide = math.clamp(puppet.cf.RightVector:Dot(dir) * 14, -12, 12)
					puppet.flinch, puppet.bled = 1 + weight * 0.8, os.clock()
					Impact.push(puppet, dir, 8 + d.recoil * 6, head)
					Impact.blink(puppet.rig.model, head and Color3.fromRGB(255, 214, 90) or Color3.new(1, 1, 1), head and 1 or weight)
				end
				Impact.flesh(r.Position, dir, head, d, weight)
				left -= 1
				if left == 0 or d.splash then stop = r.Position break end
				local model = r.Instance
				while model.Parent ~= Puppets.folder do model = model.Parent end
				table.insert(skip, model)
				params.FilterDescendantsInstances = skip
				at = r.Position
			end
			tip = stop
			Impact.tracer(from, stop, d, pellet)
		end
	end
	if #hits > 0 then Hud.hit(headshot) end
	if headshot then Night.flare = math.max(Night.flare, 0.6) end
	Kit.Net.Shot:FireServer(origin, tip, hits)
	Hud.gun(Night.held, false)
	if a and a.mag <= 0 and a.reserve > 0 then task.delay(d.rate + 0.1, empty, Night.held) end
end

-- What Client.Arcana needs to fire a crate weapon that has its own way of attacking.
local act = { muzzle = muzzle }
Fx.muzzle = muzzle
function act.ready(): boolean settle() return os.clock() >= nextShot and os.clock() >= reloadEnd and alive() end
function act.ammo(): number return Kit.ammo[Night.held] and Kit.ammo[Night.held].mag or 0 end
function act.spend(n: number, quiet: boolean?): boolean
	local d, a = C.Weapons[Night.held], Kit.ammo[Night.held]
	if not act.ready() or not a then return false end
	if a.mag < n then Night.reload() return false end
	a.mag -= n
	nextShot, lastShot = os.clock() + d.rate, os.clock()
	kick = math.min(kick + d.recoil * 0.4, 3)
	climb += math.min(2.4, d.recoil * 0.4)
	Hands.shot(d.rate, aim, a and a.mag)
	if not quiet then Glow.shot(muzzle(), workspace.CurrentCamera.CFrame.LookVector, d.color, math.min(1.6, 0.4 + d.recoil * 0.28)) end
	if not quiet then Kit.sound("shot", nil, d.recoil > 3 and 0.55 or 0.8) end
	Hud.gun(Night.held, false)
	if a.mag <= 0 and a.reserve > 0 then task.delay(d.rate + 0.1, empty, Night.held) end
	return true
end
-- What lies along the view: the point it stops at and up to most zombies on the way.
function act.trace(range: number, most: number)
	local cam = workspace.CurrentCamera.CFrame
	local skip = ghosts()
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = skip
	local at, stop, hits, head = cam.Position, cam.Position + cam.LookVector * range, {}, false
	while true do
		local r = workspace:Raycast(at, stop - at, params)
		if not r then break end
		local id = zombieOf(r.Instance)
		if not id then stop = r.Position break end
		local up = r.Instance:GetAttribute("Limb") == "head"
		head = head or up
		table.insert(hits, { id, up })
		if #hits >= most then stop = r.Position break end
		local model = r.Instance
		while model.Parent ~= Puppets.folder do model = model.Parent end
		table.insert(skip, model)
		params.FilterDescendantsInstances = skip
		at = r.Position
	end
	if #hits > 0 then Hud.hit(head) end
	return stop, hits
end
-- the right click ability: told to the server, and felt in the hands
function act.alt(tip: Vector3)
	Kit.Net.Shot:FireServer(workspace.CurrentCamera.CFrame.Position, tip, {}, nil, true)
	kick, climb, lastShot = math.min(3, kick + 1.8), climb + 1.6, os.clock()
end
function act.send(tip: Vector3, hits, x: number?) Kit.Net.Shot:FireServer(workspace.CurrentCamera.CFrame.Position, tip, hits, x) end

local function phase()
	local night = Kit.armed()
	actions.Enabled = night
	Kit.Inputs.Day.Enabled = not night
	Kit.player.CameraMode = night and Enum.CameraMode.LockFirstPerson or Enum.CameraMode.Classic
	if night then
		-- the loadout may have changed. The first gun comes out
		if Kit.profile and not table.find(Night.owned(), Night.held) then Night.held = Night.owned()[2] end
		-- the server is told every time, so that the gun on screen is always the gun that fires
		if Kit.profile then task.spawn(Kit.call, "equip", Night.held) end
		buildView(Night.held)
		Arcana.reset(Night.held)
		Hud.gun(Night.held, false)
		Kit.player.CameraMinZoomDistance = 0.5
	else
		clearView()
		Arcana.reset(nil)
		-- step the camera back out to third person
		Kit.player.CameraMinZoomDistance = 18
		task.delay(0.3, function() if not Kit.armed() then Kit.player.CameraMinZoomDistance = 6 end end)
	end
end

-- the weapon in hand was swapped for another
function Night.refresh()
	if view and Kit.armed() and not table.find(Night.owned(), Night.held) then phase() end
end

-- TOUCH: the thumb on the fire button turns the view, and the gun fires by itself at a zombie in the crosshair
Night.autofire, Night.thumb = true, false
local lookX, lookY = 0, 0
function Night.look(x: number, y: number) lookX += x lookY += y end
local function onZombie(d): boolean
	local cam = workspace.CurrentCamera.CFrame
	if d.melee then
		for _, z in Puppets.live do
			if z.zombie and not z.died then
				local to = z.cf.Position + Vector3.new(0, z.rig.size.Y * 0.5, 0) - cam.Position
				if to.Magnitude < d.range + z.rig.size.X * 0.4 and to.Unit:Dot(cam.LookVector) > 0.6 then return true end
			end
		end
		return false
	end
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = ghosts()
	local r = workspace:Spherecast(cam.Position, 0.35, cam.LookVector * math.min(d.range, 160), params)
	return r ~= nil and zombieOf(r.Instance) ~= nil
end

function Night.start()
	actions.Fire.Pressed:Connect(function() queued = true end)
	actions.Aim.Pressed:Connect(function() if Kit.armed() then Night.altTap = true end end) -- a quick click can be over before the next frame
	actions.Reload.Pressed:Connect(function() if Kit.armed() then Night.reload() end end)
	actions.Inspect.Pressed:Connect(function() if view and os.clock() > reloadEnd then inspectAt = os.clock() if view.hands and not Hands.doing() then Hands.look() end end end)
	-- the glow of the painted skins breathes, and flares up when a gun is drawn or takes a head
	local glows = {}
	for _, k in require(RS.Shared.Loot).Looks do
		local v = k.variant and k.pulse and game:GetService("MaterialService"):FindFirstChild(k.variant)
		if v then table.insert(glows, { v, k.pulse }) end
	end
	local nextGlow = 0
	RunService.Heartbeat:Connect(function(dt)
		Night.flare = math.max(0, Night.flare - dt * 1.3)
		local now = os.clock()
		if now < nextGlow then return end
		nextGlow = now + 0.05
		for _, q in glows do q[1].EmissiveStrength = Glow.calm and 0.9 or 0.95 + 0.55 * math.sin(now / q[2] * math.pi * 2) + Night.flare * 2.5 end
	end)
	actions.Swap.Pressed:Connect(function()
		local list = Night.owned()
		local i = table.find(list, Night.held) or 1
		Night.equip(list[i % #list + 1])
	end)
	UIS.InputChanged:Connect(function(input, used)
		if used or not Kit.armed() or input.UserInputType ~= Enum.UserInputType.MouseWheel then return end
		local list = Night.owned()
		local i = table.find(list, Night.held) or 1
		Night.equip(list[(i - 1 - math.sign(input.Position.Z)) % #list + 1])
	end)
	Kit.State:GetAttributeChangedSignal("Phase"):Connect(phase)
	Kit.armedChanged.Event:Connect(phase)
	phase()
	-- Hold Ctrl to free the mouse in first person. A Modal button does that; letting go locks the view again
	local freeing = Kit.make("TextButton", { Name = "FreeMouse", Size = UDim2.fromOffset(1, 1), BackgroundTransparency = 1, Text = "", Modal = true, Visible = false, Parent = Kit.gui })
	local lastLook = workspace.CurrentCamera.CFrame.LookVector
	local nodX, nodY = 0, 0 -- how far a shot or a step has turned the camera
	local aimed = 0 -- how much climb has been applied to the camera
	RunService:BindToRenderStep("NightView", Enum.RenderPriority.Camera.Value + 2, function(dt)
		Hud.spread = math.max(0, Hud.spread - dt * 50)
		Night.free = Kit.armed() and not UIS:GetFocusedTextBox() and (UIS:IsKeyDown(Enum.KeyCode.LeftControl) or UIS:IsKeyDown(Enum.KeyCode.RightControl))
		if freeing.Visible ~= Night.free then freeing.Visible = Night.free end
		-- no arrow over the crosshair while a weapon is out
		local pointer = not Kit.armed() or Night.free or Hud.busy == true
		if UIS.MouseIconEnabled ~= pointer then UIS.MouseIconEnabled = pointer end
		if not view then
			scope(false)
			queued, Night.aiming, Night.aimTap = false, false, false
			Arcana.reset(nil)
			climb, aimed, run, aim = 0, 0, 0, 0
			return
		end
		if not alive() then
			for _, p in view.parts do p.LocalTransparencyModifier = 1 end
			scope(false)
			queued = false
			return
		end
		local now = os.clock()
		local cam = workspace.CurrentCamera
		local d = C.Weapons[Night.held]
		local root = Kit.player.Character:FindFirstChild("HumanoidRootPart")
		local speed = root and (root.AssemblyLinearVelocity * V(1, 0, 1)).Magnitude or 0
		settle()
		local reloading = now < reloadEnd and reload
		local aiming = (actions.Aim:GetState() or Night.aimTap) and not Night.free and not d.melee and not d.alt and not reloading and not Night.blocked
		-- running lowers the gun, and it can't fire until it is back up
		local running = Kit.sprinting() and speed > 20 and not aiming
		run += ((running and 1 or 0) - run) * math.min(1, dt * (running and 9 or 13))
		aim += ((aiming and 1 or 0) - aim) * math.min(1, dt * 14)
		Night.running, Night.aiming = running, aiming
		Hud.focus(d.melee and 1 or 1 - math.max(run, reloading and 0.75 or 0))
		cam.FieldOfView = 70 + run * 7 - aim * (d.zoom or Night.held == "longstalk" and 38 or 18)

		if lookX ~= 0 or lookY ~= 0 then
			local turnBy = rad(0.32) * (1 - aim * 0.45)
			local pitch, yaw = cam.CFrame:ToOrientation()
			cam.CFrame = CF(cam.CFrame.Position) * CFrame.fromOrientation(math.clamp(pitch - lookY * turnBy, rad(-78), rad(78)), yaw - lookX * turnBy, 0)
			lookX, lookY = 0, 0
		end
		if Night.free then queued = false end -- a click is for the screen, not the gun
		local held = not Night.free and (actions.Fire:GetState() or Night.thumb)
		if not held and not d.act and Night.autofire and UIS.PreferredInput == Enum.PreferredInput.Touch and now > nextShot and onZombie(d) then queued = true end
		if held or queued or aiming then Kit.running = false end
		local ready = d.melee or (not running and run < 0.3)
		local free = ready and not Night.blocked
		if d.act then Arcana.step(d, act, dt, free and held, free and queued, free and (actions.Aim:GetState() or Night.altTap == true), free) end
		Night.altTap = false
		if free and not (d.act and not d.melee) and now > Arcana.gone and Hands.doing() ~= "special" and (queued or (held and (d.auto or d.melee))) then shoot() end
		queued = false
		if not view then return end

		-- recoil pushes the view up, then lets most of it settle
		climb = climb > 0 and math.max(0, climb - dt * (2 + climb * 5)) or math.min(0, climb + dt * 9)
		local push = climb - aimed
		aimed = climb
		if math.abs(push) > 0.001 then cam.CFrame *= CFrame.Angles(rad(push), 0, 0) end

		kick = math.max(0, kick - dt * (4 + kick * 6))
		draw = math.max(0, draw - dt * 3.4)
		local look = cam.CFrame:VectorToObjectSpace(lastLook)
		lastLook = cam.CFrame.LookVector
		sway = sway:Lerp(Vector2.new(math.clamp(look.X, -0.1, 0.1), math.clamp(look.Y, -0.1, 0.1)), math.min(1, dt * 12))
		bob += dt * speed * (0.55 - run * 0.14)
		local walk = math.min(1, speed / 16) * (1 - aim * 0.85) * (1 - run)
		local calm = 1 - aim * 0.8
		local hip = V(0.75, -0.78 - view.low, -1.5 - view.out - view.size.Z * 0.12) + (carry[Night.held] or d.relic and HEAVY or view.size.Z > 2.6 and LONG or Vector3.zero)
		local sight = view.eye or V(0, -view.size.Y * 0.5 - 0.06, -1.25 - view.size.Z * 0.42)
		local at = d.melee and Vector3.zero or hip:Lerp(sight, aim)
		local cf = cam.CFrame * CF(at + V(math.sin(bob) * 0.05 * walk + sway.X * 2 * calm, -math.abs(math.cos(bob)) * 0.06 * walk + sway.Y * 2 * calm - draw * draw * 1.4 + math.sin(now * 1.6) * 0.012 * calm, kick * 0.16 + Arcana.pull * 0.22) + (Arcana.pull > 0.95 and V(math.random() - 0.5, math.random() - 0.5, 0) * 0.02 or Vector3.zero))
		cf *= CFrame.Angles(rad(kick * 5 * (1 - aim * 0.6) - draw * draw * 50), rad(2) * (1 - aim) + sway.X * calm, rad(sway.X * 60 * calm + draw * 20))
		if view.tilt ~= STILL then cf *= view.tilt:Lerp(turn(0, 0, -78), aim) end
		local through = SCOPED[Night.held] == true and aim > 0.82
		scope(through)
		if through then cf *= CF(0, -40, 0) end
		if run > 0.01 and not d.melee then
			-- tucked across the chest, swinging with each stride
			local stride, step = math.sin(bob), math.abs(math.cos(bob))
			local tuck
			if view.size.Z < 2.6 then tuck = CF(-0.18 + stride * 0.07, 0.1 - step * 0.1, 0.5) * turn(52 + stride * 5, 16, -8 + stride * 5)
			else tuck = CF(-0.32 + stride * 0.13, -0.2 - step * 0.13, 0.42 + stride * 0.05) * turn(-10 + step * 7, 50 + stride * 6, 14 + stride * 7) end
			cf *= STILL:Lerp(tuck, reloading and run * 0.25 or run)
		end

		local new = view.hands
		if new then
			if aiming or running or reloading or now - lastShot < 0.1 then Hands.stop("look") end
			local a = Kit.ammo[Night.held]
			local glb, pieces, la, ra, head, props = Hands.step(dt, { run = running, walk = math.min(1, speed / 16), aim = aim, eye = new.eye, far = new.far, sway = sway, draw = draw, dry = style[Night.held] == "pistol" and a and a.mag <= 0, pull = view.bow and Arcana.drawn or Arcana.pull, left = a and a.mag }, knock)
			-- pitch and yaw stay in the camera, so only the change is added. It forgets a roll and a step aside by itself
			local pitch, yaw = head[2].X, head[2].Y
			cam.CFrame *= CF(head[1]) * CFrame.Angles(rad(pitch - nodX), rad(yaw - nodY), rad(-head[2].Z))
			nodX, nodY = pitch, yaw
			local eye = cam.CFrame
			cf = eye * glb * new.back
			if through then cf *= CF(0, -40, 0) end
			view.cf = cf
			local frames = table.create(#view.parts)
			local bow = view.bow
			local nock = bow and bow.nock + (pieces.string and new.origin:VectorToWorldSpace(pieces.string.Position) or Vector3.zero)
			for i, o in view.offsets do
				local g = view.groups[i]
				local tip = bow and (g == "string1" and bow.tip1 or g == "string2" and bow.tip2)
				if tip then
					-- each half of the string runs from a tip of the bow to the arrow
					local p = view.parts[i]
					p.Size = V(p.Size.X, p.Size.Y, (tip - nock).Magnitude)
					frames[i] = cf * CFrame.lookAt((tip + nock) / 2, tip)
					continue
				end
				local own = pieces[g]
				if own == nil and g:find("^round") then own = pieces.drum end
				if g == "shell" then own = false end
				frames[i] = (g == "left" and eye * la or g == "right" and eye * ra or cf * (own and new.origin * own * new.back or STILL)) * o
				view.parts[i].LocalTransparencyModifier = (own == false or through and g ~= "gun" or g == "gun" and now < Arcana.gone) and 1 or 0
			end
			workspace:BulkMoveTo(view.parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
			showProps(new.props, not through and props, view.model, eye)
			return
		end
		nodX, nodY = 0, 0

		local left, right = view.left, view.right
		-- where each moving piece is, in gun space. false hides it
		local piece: any = { mag = STILL, slide = STILL, pump = STILL, drum = STILL, bolt = STILL, lever = STILL, barrel = STILL, shell = false, harpoon = STILL }
		-- the lever swings down round its front end, and the hand goes with it
		local function levered(n: number)
			local p = view.at.lever + V(0, view.box.lever.Y / 2 - 0.05, 0.08 - view.box.lever.Z / 2)
			local by = CF(p) * turn(46 * n, 0, 0) * CF(-p)
			piece.lever = by
			right = CF(by * right.Position) * right.Rotation
		end
		if now - inspectAt < 2.6 then
			if reloading or aiming or running or lastShot > inspectAt or swing > inspectAt then inspectAt = -9
			else cf *= track(INSPECT, (now - inspectAt) / 2.6) end
		end
		local since = now - lastShot
		if view.at.blade then
			-- the saw turns slowly in the hand and screams while it cuts
			view.spin += dt * (since < d.rate + 0.15 and 34 or 3)
			piece.blade = CF(view.at.blade) * CFrame.Angles(-view.spin % (math.pi * 2), 0, 0) * CF(-view.at.blade)
		end
		if view.at.harpoon and not reloading then
			-- the harpoon is gone until the next one slides into the jaws
			local a, back = Kit.ammo[Night.held], math.clamp(since / math.max(0.3, d.rate * 0.9), 0, 1)
			piece.harpoon = a and a.mag > 0 and back > 0.45 and CF(0, 0, 0.9 * (1 - (back - 0.45) / 0.55)) or false
		end
		local pistol = style[Night.held] == "pistol"
		if pistol or style[Night.held] == "rifle" then
			-- the slide kicks back with each shot, and a pistol's stays back when it runs dry
			local a = Kit.ammo[Night.held]
			local dry = pistol and a and a.mag <= 0 and lastShot > rackedAt
			local back = dry and since > 0.03 and 1 or math.max(0, 1 - math.abs(since / 0.045 - 1))
			piece.slide = CF(0, 0, back * (pistol and 0.28 or 0.24))
		end
		if reloading then
			local t = (now - reloadStart) / (reloadEnd - reloadStart)
			cf *= track(reload.gun, t)
			local hand = track(reload.left, t)
			left = CF(hand) * left.Rotation
			if reload.right then right = CF(track(reload.right, t)) * right.Rotation end
			local m = reload.mag
			if m and t > m[1] and t < m[2] then
				-- the magazine goes where the hand goes, tipping as it leaves the gun
				local off = hand - reload.well
				local mid = view.at.mag or reload.well
				piece.mag = CF(off + mid) * STILL:Lerp(turn(-16, 0, 10), math.clamp(off.Magnitude / 0.8, 0, 1)) * CF(-mid)
			end
			if reload.rack and t > reload.rack[1] then
				local held = t < reload.rack[2]
				local pulled = CF(0, 0, held and math.clamp(hand.Z - reload.pull.Z, reload.locked, 0.5) or 0)
				piece.slide, piece.pump = pulled, pulled
				if view.at.lever then levered(math.clamp(pulled.Z / 0.4, 0, 1)) end
				if not held then rackedAt = now end
			end
			for _, q in reload.shell or {} do if t > q[1] and t < q[2] then piece.shell = CF(hand + V(0.03, 0.27, -0.1)) end end
			if style[Night.held] == "bolt" then piece.bolt = CF(0, 0, 0.55 * math.clamp(math.min((t - 0.12) / 0.08, (0.84 - t) / 0.07), 0, 1)) end
			if reload.tip then piece.barrel = CF(reload.breech) * turn(-40 * track(reload.tip, t), 0, 0) * CF(-reload.breech) end
			if reload.drum then
				local n = track(reload.drum, t)
				piece.drum = swung(reload.hinge, n)
				local seated = piece.drum * CF(0, 0, 0.12 * n) -- the rounds stand proud of the open drum
				for i = 1, 6 do
					local q = reload.rounds[i]
					local key = "round" .. i
					if not q or t > q[2] or t < 0.19 then piece[key] = seated
					elseif t < 0.27 and t < q[1] then piece[key] = seated * CF(0, -((t - 0.19) * 16) ^ 2, (t - 0.19) * 14) -- spent rounds drop out of the back
					elseif t > q[1] then piece[key] = CF(hand - q[3]) * seated
					else piece[key] = false end
				end
			end
			for _, q in reload.sounds or {} do if t >= q[1] and reload.last < q[1] then Kit.sound(q[2], nil, q[3]) end end
			reload.last = t
		elseif style[Night.held] == "shells" or style[Night.held] == "bolt" then
			-- pump the shotgun or work the bolt after each shot
			local t = (now - lastShot - 0.14) / math.min(0.5, d.rate - 0.2)
			if t > 0 and t < 1 then
				local back = math.sin(t * math.pi)
				if view.at.lever then levered(back)
				elseif style[Night.held] == "shells" then left, piece.pump = CF(left.Position + V(0, 0, 0.45 * back)) * left.Rotation, CF(0, 0, 0.45 * back)
				else piece.bolt = CF(0, 0, 0.55 * back) right = CF(right.Position:Lerp(view.grip + V(0.2, 0.24, -0.35 + 0.6 * back), math.min(1, back * 2.2))) * right.Rotation end
				cf *= CF(0, -0.03 * back, 0.08 * back) * turn(4 * back, 0, -9 * back)
				if not view.cycled then view.cycled = true Kit.sound("click", nil, 0.6) end
			elseif t >= 1 then view.cycled = false end
		end
		local bow = view.bow
		if bow then
			local a = Kit.ammo[Night.held]
			local stocked = reloading or a ~= nil and a.mag > 0
			local t = nil
			if reloading then t = math.clamp((now - reloadStart) / (reloadEnd - reloadStart), 0, 1)
			elseif since < d.rate + (stocked and 0 or 0.15) then t = stocked and since / d.rate or math.min(0.1, since / d.rate) end -- after the last arrow the hand waits for the reload
			bow.push += ((t and 0 or Arcana.drawn) * 0.4 - bow.push) * math.min(1, dt * 14)
			cf *= CF(0, 0, -bow.push) -- the other arm straightens
			local hand, arrow, far = bowstring(bow, cf, cam.CFrame, t, since, stocked)
			right, piece.arrow = CF(hand) * right.Rotation, arrow
			local nock = bow.nock + V(0, 0, far)
			for i, g in view.groups do
				local tip = g == "string1" and bow.tip1 or g == "string2" and bow.tip2
				if tip then
					local p = view.parts[i]
					p.Size = V(p.Size.X, p.Size.Y, (tip - nock).Magnitude)
					piece[g] = CFrame.lookAt((tip + nock) / 2, tip) * view.offsets[i]:Inverse()
				end
			end
		end
		if d.melee then
			local t = (now - swing) / CHOP
			local ready = view.ready or UPRIGHT
			if t < 1 and chops[combo] then
				axeNow = chopPose(chops[combo], t)
				axeNow = CF(view.far * math.sin(math.min(1, t) * math.pi)) * axeNow
			else
				-- upright in both hands, laid back over the shoulder while running
				local stride, step = math.sin(bob), math.abs(math.cos(bob))
				axeNow = ready:Lerp(hold(V(0.85 + stride * 0.08, -1.5 - step * 0.12, -2.3), V(0.42 + stride * 0.05, 0.9, 0.25), V(-0.3, 0.2, -1)), run)
			end
			cf *= axeNow * CF(-view.held)
		end
		view.cf = cf
		-- each arm runs from the hand to its own shoulder, below the view
		local function reach(hand: CFrame, shoulder: Vector3)
			local p = cf * hand.Position
			return CFrame.lookAlong(p, p - cam.CFrame * shoulder, d.melee and cf.LookVector or cf.UpVector)
		end
		local whole = { gun = cf, left = reach(left, V(-0.9, -2.2, -0.3)), right = reach(right, V(0.95, -2.2, -0.3)) }
		local frames = table.create(#view.parts)
		for i, o in view.offsets do
			local g = view.groups[i]
			local own = piece[g]
			if own == nil then own = piece.drum end -- rounds sit in the drum
			frames[i] = (whole[g] or cf * (own or STILL)) * o
			view.parts[i].LocalTransparencyModifier = (own == false or g == "gun" and now < Arcana.gone) and 1 or 0
		end
		workspace:BulkMoveTo(view.parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end)
end

-- the arms are drawn again once the character has its own skin and clothes
Kit.player.CharacterAppearanceLoaded:Connect(function() if view and os.clock() > reloadEnd then buildView(view.id) end end)

return Night
