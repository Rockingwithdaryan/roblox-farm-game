-- Player weapons. Clients aim and report hits; the server checks and applies them.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local C = require(RS.Shared.Config)
local Flair = require(RS.Shared.Flair)
local Data = require(script.Parent.Data)
local Z = require(script.Parent.Zombies)
local State = RS.State
local Net = RS.Net

local W = { ammo = {} }

local function finite(v) return typeof(v) == "Vector3" and v == v and v.Magnitude < 5000 end

function W.setup(plr)
	local p = Data.get(plr)
	local set = {}
	for id in p.weapons do
		local d = C.Weapons[id]
		if d and not d.melee then set[id] = { mag = d.mag, reserve = C.reserve(id) } end
	end
	W.ammo[plr] = { guns = set, held = "popper", tokens = 0, last = os.clock() }
	W.push(plr)
end
function W.push(plr) if W.ammo[plr] then Net.Push:FireClient(plr, "Ammo", W.ammo[plr].guns) end end
function W.refill(plr)
	local a = W.ammo[plr]
	if not a then return end
	for id, g in a.guns do g.mag, g.reserve = C.Weapons[id].mag, C.reserve(id) end
	W.push(plr)
end
Z.refill = function() for _, plr in Players:GetPlayers() do W.refill(plr) end end

-- Zombies in the ruins sometimes carry spare rounds, because ammo only refills by itself at night.
function W.scavenge(plr)
	local a = W.ammo[plr]
	local g = a and a.guns[a.held]
	if not g then return end
	g.reserve = math.min(C.reserve(a.held), g.reserve + C.Weapons[a.held].mag)
	W.push(plr)
end

function W.grant(plr, id)
	local p = Data.get(plr)
	if not p.weapons[id] then p.weapons[id] = 0 end
	local d = C.Weapons[id]
	if W.ammo[plr] then W.ammo[plr].guns[id] = { mag = d.mag, reserve = C.reserve(id) } end
	Data.touch(plr)
	W.push(plr)
end

-- Shows the held weapon to other players.
function W.hold(plr, id)
	local char = plr.Character
	if not char then return end
	local old = char:FindFirstChild("HeldWeapon")
	if old then old:Destroy() end
	if not id then return end
	local hand = char:FindFirstChild("RightHand") or char:FindFirstChild("Right Arm")
	if not hand then return end
	local m = RS.Assets["W_" .. id:upper()]:Clone()
	m.Name = "HeldWeapon"
	local p = Data.get(plr)
	Flair.paint(m, p and p.wear.wrap)
	-- new models keep their pivot at the grip
	local grip = m:GetAttribute("KeepPivot")
	if not grip then m.WorldPivot = m:GetBoundingBox() end
	m:PivotTo(hand.CFrame * CFrame.new(0, grip and 0.35 or -0.3, grip and 0 or -0.8))
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored, d.CanCollide, d.CanQuery, d.Massless = false, false, false, true
			local w = Instance.new("WeldConstraint")
			w.Part0, w.Part1, w.Parent = hand, d, d
		end
	end
	m.Parent = char
end

function W.equip(plr, id)
	local p, a = Data.get(plr), W.ammo[plr]
	if not p or not a or not p.weapons[id] then return false end
	a.held, a.reloading = id, nil
	if W.armed(plr) then W.hold(plr, id) end
	return true
end

-- Weapons are always out at night. In the day each player draws or puts theirs away.
function W.armed(plr): boolean
	return State:GetAttribute("Phase") == "Night" or (W.ammo[plr] ~= nil and W.ammo[plr].drawn == true)
end
function W.draw(plr, on: boolean): boolean
	local a = W.ammo[plr]
	if not a then return false end
	a.drawn = on
	if State:GetAttribute("Phase") == "Day" then W.hold(plr, on and a.held or nil) end
	return true
end

function W.reload(plr)
	local p, a = Data.get(plr), W.ammo[plr]
	local d = a and C.Weapons[a.held]
	local g = a and a.guns[a.held]
	if not g or g.mag >= d.mag or g.reserve <= 0 or a.reloading then return false end
	local token = {}
	a.reloading = token
	task.delay(d.reload * (p.perks.quickpick and 0.6 or 1) * (g.mag > 0 and C.QuickReload or 1) - 0.08, function()
		if a.reloading ~= token then return end
		a.reloading = nil
		local n = math.min(d.mag - g.mag, g.reserve)
		g.mag += n
		g.reserve -= n
		if plr.Parent then W.push(plr) end
	end)
	return true
end

function W.start()
	Net.Shot.OnServerEvent:Connect(function(plr, origin, tip, hits)
		local p, a = Data.get(plr), W.ammo[plr]
		local char = plr.Character
		if not p or not a or not char or not W.armed(plr) then return end
		if not finite(origin) or not finite(tip) or type(hits) ~= "table" then return end
		local hum = char:FindFirstChildOfClass("Humanoid")
		if not hum or hum.Health <= 0 or (char:GetPivot().Position - origin).Magnitude > 18 then return end
		local d = C.Weapons[a.held]
		-- fire-rate budget: allows small network bunching, never sustained speed-ups
		local now = os.clock()
		a.tokens = math.min(3, a.tokens + (now - a.last) / d.rate)
		a.last = now
		if a.tokens < 0.8 then return end
		a.tokens -= 1
		local g = a.guns[a.held]
		if not d.melee then
			if not g or g.mag <= 0 or a.reloading then return W.push(plr) end
			g.mag -= 1
		end
		for _, other in Players:GetPlayers() do
			if other ~= plr then Net.Fx:FireClient(other, "Shot", plr, a.held, tip) end
		end
		local dmg = d.damage * C.WeaponUpgradeScale[p.weapons[a.held] or 0] * (plr:GetAttribute("Rested") or 1)
		if d.splash then
			if (tip - origin).Magnitude <= d.range + 10 then
				Z.splash(tip, d.splash, dmg, plr, {})
				Net.Fx:FireAllClients("Boom", tip, d.splash, d.color)
			end
			return
		end
		local max = (d.pellets or 1) * (d.pierce or 1) + (d.melee and 2 or 0)
		for i = 1, math.min(#hits, max) do
			local h = hits[i]
			if type(h) == "table" then
				local z = Z.alive[tostring(h[1])]
				if z and (z.pos - origin).Magnitude <= d.range + z.def.height + 8 then
					local head = h[2] == true and d.head
					Z.damage(z, dmg * (head or 1), plr, { head = head })
				end
			end
		end
	end)
end

return W
