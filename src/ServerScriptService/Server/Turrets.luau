-- Plant turrets: placing, upgrading, targeting and firing.
local RS = game:GetService("ReplicatedStorage")
local C = require(RS.Shared.Config)
local Data = require(script.Parent.Data)
local Farm = require(script.Parent.Farm)
local Z = require(script.Parent.Zombies)
local State = RS.State
local Net = RS.Net

local T = { list = {} }
local folder = Instance.new("Folder")
folder.Name = "Turrets"
folder.Parent = workspace

function T.cap() return C.Tree.turretCap + (State:GetAttribute("TreeLevel") - 1) * C.Tree.capPerLevel end
function T.maxHP(t) return t.def.hp * C.TurretLevelScale[t.level] end

local function show(t)
	t.model:SetAttribute("HP", t.hp / T.maxHP(t))
	t.model:SetAttribute("Level", t.level)
	local day = State:GetAttribute("Phase") == "Day"
	if t.level < C.TurretMaxLevel then
		t.up.ActionText = "Upgrade: " .. t.def.need .. " " .. C.Crops[t.id].name .. " + " .. t.def.coins * t.level .. "c"
	end
	t.up.Enabled = t.level < C.TurretMaxLevel
	t.fix.ActionText = t.hp < T.maxHP(t) - 1 and "Repair (1 " .. C.Crops[t.id].name .. ")" or "Pack up"
	t.fix.Enabled = day or t.hp < T.maxHP(t) - 1
end
function T.refresh() State:SetAttribute("Turrets", #T.list) State:SetAttribute("TurretCap", T.cap()) for _, t in T.list do show(t) end end

local function remove(t)
	local i = table.find(T.list, t)
	if i then table.remove(T.list, i) end
	t.gone = true
	t.model:Destroy()
	State:SetAttribute("Turrets", #T.list)
end

function T.add(id: string, pos: Vector3, yaw: number, level: number, hp: number?)
	local def = C.Turrets[id]
	local m = RS.Assets["T_" .. id:upper()]:Clone()
	Farm.anchor(m, true)
	local _, size = m:GetBoundingBox()
	if not m:GetAttribute("KeepPivot") then m.WorldPivot = m:GetBoundingBox() end
	m:PivotTo(CFrame.new(pos.X, C.Ground + size.Y / 2, pos.Z) * CFrame.Angles(0, yaw, 0))
	m.Name = id
	m:SetAttribute("Id", id)
	local t = { id = id, def = def, pos = Vector3.new(pos.X, C.Ground, pos.Z), yaw = yaw, level = level, model = m, next = 0, height = size.Y }
	t.hp = hp or T.maxHP(t)
	local base = m:FindFirstChild("base") and m.base:FindFirstChildWhichIsA("BasePart", true) or m:FindFirstChildWhichIsA("BasePart", true)
	local function prompt(key, pad, hold, offset)
		local p = Instance.new("ProximityPrompt")
		p.ObjectText, p.KeyboardKeyCode, p.GamepadKeyCode = def.name, key, pad
		p.HoldDuration, p.MaxActivationDistance, p.RequiresLineOfSight = hold, 8, false
		p.Exclusivity = Enum.ProximityPromptExclusivity.OneGlobally
		p.UIOffset = Vector2.new(0, offset)
		p.Exclusivity = Enum.ProximityPromptExclusivity.OnePerButton
		p.Parent = base
		return p
	end
	t.up = prompt(Enum.KeyCode.E, Enum.KeyCode.ButtonX, 0.3, 0)
	t.fix = prompt(Enum.KeyCode.F, Enum.KeyCode.ButtonY, 0.5, -75)
	t.up.Triggered:Connect(function(plr)
		if t.gone or t.level >= C.TurretMaxLevel then return end
		local coins = def.coins * t.level
		local p = Data.get(plr)
		if not p then return end
		if Data.count(plr, id) < def.need or p.coins < coins then
			return Data.toast(plr, "Needs " .. def.need .. " " .. C.Crops[id].name .. " and " .. coins .. " coins", "bad")
		end
		Data.take(plr, id, def.need)
		Data.spend(plr, coins)
		t.level += 1
		t.hp = T.maxHP(t)
		show(t)
		Net.Fx:FireAllClients("LevelUp", t.pos)
	end)
	t.fix.Triggered:Connect(function(plr)
		if t.gone then return end
		if t.hp < T.maxHP(t) - 1 then
			if not Data.take(plr, id, 1) then return Data.toast(plr, "Needs 1 " .. C.Crops[id].name, "bad") end
			t.hp = math.min(T.maxHP(t), t.hp + T.maxHP(t) * 0.5)
			show(t)
		elseif State:GetAttribute("Phase") == "Day" then
			remove(t)
			Data.give(plr, id, math.ceil(def.need * t.level * 0.75))
			Data.coins(plr, def.coins * 0.5)
			Data.toast(plr, "Packed up. Most of the parts were returned")
		end
	end)
	m.Parent = folder
	table.insert(T.list, t)
	show(t)
	State:SetAttribute("Turrets", #T.list)
	return t
end

function T.place(plr, id, pos: Vector3, yaw: number)
	local def = C.Turrets[id]
	local p = Data.get(plr)
	if not def or not p then return false end
	if #T.list >= T.cap() then return false, "Turret limit reached. Elder Sorrel can raise it" end
	local ok, why = C.canPlace(pos, Farm.eastOpen)
	if not ok then return false, why end
	for _, t in T.list do
		if (Vector3.new(pos.X, C.Ground, pos.Z) - t.pos).Magnitude < C.TurretSpacing then return false, "Too close to another turret" end
	end
	if Data.count(plr, id) < def.need then return false, "Needs " .. def.need .. " " .. C.Crops[id].name end
	if not Data.spend(plr, def.coins) then return false, "Needs " .. def.coins .. " coins" end
	Data.take(plr, id, def.need)
	T.add(id, pos, yaw, 1)
	return true, def.name .. " planted"
end

function T.nearest(pos, radius)
	local best, found = radius, nil
	for _, t in T.list do
		local d = (t.pos - Vector3.new(pos.X, C.Ground, pos.Z)).Magnitude
		if d < best then best, found = d, t end
	end
	return found
end

function T.hurt(t, n)
	if t.gone then return end
	t.hp -= n
	if t.hp <= 0 then
		Net.Fx:FireAllClients("Boom", t.pos, 6, C.Crops[t.id].color)
		Data.toast(nil, "A " .. t.def.name .. " was destroyed!", "bad")
		remove(t)
	else
		show(t)
	end
end
Z.turrets = T

local function fire(t, target, dist)
	local def = t.def
	local dmg = def.damage * C.TurretLevelScale[t.level]
	local at = target.pos
	Net.Fx:FireAllClients("Turret", t.model, t.id, at + Vector3.new(0, target.def.height * 0.55, 0))
	if def.mode == "dart" then
		task.delay(dist / 160, function() Z.damage(target, dmg, nil, {}) end)
	elseif def.mode == "slow" then
		task.delay(dist / 70, function()
			Z.splash(at, def.splash, dmg, nil, {}, function(z) z.slow, z.slowUntil = def.slow, os.clock() + 2.5 end)
		end)
	elseif def.mode == "lob" then
		task.delay(0.9, function() Z.splash(at, def.splash, dmg, nil, {}) end)
	elseif def.mode == "burn" then
		task.delay(0.6, function()
			Z.splash(at, def.splash, dmg, nil, {}, function(z)
				z.burn, z.burnUntil = def.dot * C.TurretLevelScale[t.level], os.clock() + 4
			end)
		end)
	elseif def.mode == "slam" then
		Z.splash(t.pos, def.splash, dmg, nil, {}, function(z) z.slow, z.slowUntil = 0.3, os.clock() + 1 end)
	else -- beam and cone hit everything in front
		local dir = (at - t.pos) * Vector3.new(1, 0, 1)
		dir = dir.Magnitude > 0.1 and dir.Unit or Vector3.zAxis
		for _, z in table.clone(Z.alive) do
			local to = (z.pos - t.pos) * Vector3.new(1, 0, 1)
			local along = to:Dot(dir)
			local off = (to - dir * along).Magnitude
			if along > 0 and along < def.range + 4 and off < (def.mode == "beam" and 3 or 2 + along * 0.45) then
				Z.damage(z, dmg, nil, {})
			end
		end
		if def.heal then
			for _, o in T.list do
				if o.hp < T.maxHP(o) and (o.pos - t.pos).Magnitude < 30 then
					o.hp = math.min(T.maxHP(o), o.hp + def.heal * t.level)
					show(o)
				end
			end
		end
	end
end

function T.start()
	task.spawn(function()
		while true do
			task.wait(0.1)
			if Z.count > 0 then
				local now = os.clock()
				for _, t in table.clone(T.list) do
					if now >= t.next then
						local best, found = t.def.range, nil
						for _, z in Z.alive do
							local d = ((z.pos - t.pos) * Vector3.new(1, 0, 1)).Magnitude
							if d < best then best, found = d, z end
						end
						if found then
							t.next = now + t.def.rate
							fire(t, found, best)
						end
					end
				end
			end
		end
	end)
end

function T.export(w)
	w.turrets = {}
	for _, t in T.list do table.insert(w.turrets, { t.id, math.floor(t.pos.X * 10) / 10, math.floor(t.pos.Z * 10) / 10, t.yaw, t.level, math.floor(t.hp) }) end
end
function T.import(w)
	for _, s in w.turrets or {} do T.add(s[1], Vector3.new(s[2], C.Ground, s[3]), s[4], s[5], s[6]) end
end

return T
