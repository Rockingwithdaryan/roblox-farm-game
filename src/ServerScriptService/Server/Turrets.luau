-- Plant turrets: placing, upgrading, targeting and firing.
local RS = game:GetService("ReplicatedStorage")
local C = require(RS.Shared.Config)
local Data = require(script.Parent.Data)
local Farm = require(script.Parent.Farm)
local Z = require(script.Parent.Zombies)
local Look = require(RS.Shared.TurretLook)
local State = RS.State
local Net = RS.Net

local T = { list = {} }
local Ledger = require(script.Parent.Ledger)
local folder = Instance.new("Folder")
folder.Name = "Turrets"
folder.Parent = workspace

function T.cap() return C.Tree.turretCap + (State:GetAttribute("TreeLevel") - 1) * C.Tree.capPerLevel end

local LOCKED = "Turrets are built from 9 PM and between waves"
local function show(t)
	t.model:SetAttribute("Level", t.level)
	local open = C.canBuild() -- locked while a wave is on
	t.up.ObjectText = t.def.name .. C.TurretRank[t.level]
	t.fix.ObjectText = t.up.ObjectText
	if t.level < C.TurretMaxLevel then
		local need, coins = C.turretUpgrade(t.def, t.level)
		t.up.ActionText = "Upgrade: " .. need .. " " .. C.Crops[t.def.crop].name .. " + " .. coins .. "c"
	end
	t.up.Enabled = open and t.level < C.TurretMaxLevel
	t.fix.ActionText, t.fix.Enabled = "Pack up", open
end
function T.refresh() State:SetAttribute("Turrets", #T.list) State:SetAttribute("TurretCap", T.cap()) for _, t in T.list do show(t) end end

local function remove(t)
	local i = table.find(T.list, t)
	if i then table.remove(T.list, i) end
	t.gone = true
	t.model:Destroy()
	State:SetAttribute("Turrets", #T.list)
end

function T.add(id: string, pos: Vector3, yaw: number, level: number, owner: number?)
	local def = C.turret(id)
	if not def then return warn("Unknown turret", id) end
	local crop = def.crop
	local m, size = Look.make(id)
	Farm.anchor(m, true)
	for _, n in { "TierRing", "PowerRing" } do if m:FindFirstChild(n) then m[n].CanCollide = false end end
	m:PivotTo(CFrame.new(pos.X, C.Ground + size.Y / 2, pos.Z) * CFrame.Angles(0, yaw, 0))
	m.Name = id
	m:SetAttribute("Id", id)
	Look.gear(m, id, level)
	local t = { id = id, def = def, pos = Vector3.new(pos.X, C.Ground, pos.Z), yaw = yaw, level = level, model = m, next = 0, height = size.Y, owner = owner }
	local base = m:FindFirstChild("base") and m.base:FindFirstChildWhichIsA("BasePart", true) or m:FindFirstChildWhichIsA("BasePart", true)
	local acts = {}
	t.acts = acts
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
	function acts.up(plr)
		if t.gone or t.level >= C.TurretMaxLevel or not Data.get(plr) then return end
		if not C.canBuild() then return Data.toast(plr, LOCKED, "bad") end
		local need, coins = C.turretUpgrade(def, t.level)
		local p = Data.get(plr)
		if not p then return end
		if Data.count(plr, crop) < need or p.coins < coins then
			return Data.toast(plr, "Needs " .. need .. " " .. C.Crops[crop].name .. " and " .. coins .. " coins", "bad")
		end
		Data.take(plr, crop, need)
		Data.spend(plr, coins, "turret upgrades")
		t.level += 1
		Look.gear(t.model, id, t.level)
		show(t)
		Data.toast(plr, def.name .. " is now" .. C.TurretRank[t.level], "good")
		Data.note(plr, "turretup", id)
		Net.Fx:FireAllClients("LevelUp", t.pos)
		return true
	end
	function acts.pack(plr, sure)
		if t.gone or not Data.get(plr) then return end
		if C.canBuild() then
			if t.level > 1 and not sure then
				-- upgrades are not paid back, so ask first
				local lost = 0
				for l = 1, t.level - 1 do local _, c = C.turretUpgrade(def, l) lost += c end
				Net.Push:FireClient(plr, "AskPack", t.model, def.name .. C.TurretRank[t.level], lost, def.mix ~= nil)
				return false
			end
			remove(t)
			local by = plr
			plr = Farm.keeper(t.owner, plr) -- it goes back to whoever planted it
			if by ~= plr then Data.toast(by, def.name .. " went back to " .. plr.DisplayName) end
			if def.mix then
				Data.give(plr, id, 1, t.owner ~= nil and t.owner ~= plr.UserId)
				if t.level > 1 then Data.give(plr, crop, math.ceil(def.need * (t.level - 1) * 0.75)) end
				Data.toast(plr, def.name .. " is back in your bag")
			else
				Data.give(plr, id, math.ceil(def.need * t.level * 0.75))
				Data.coins(plr, def.coins * 0.5, "turrets packed up")
				Data.toast(plr, "Packed up. Most of the parts were returned")
			end
		end
		return true
	end
	t.up.Triggered:Connect(function(plr) acts.up(plr) end)
	t.fix.Triggered:Connect(function(plr) acts.pack(plr) end)
	m.Parent = folder
	t.by = { turret = t } -- goes with its damage, so the morning report knows which turret did it
	t.work = { dealt = 0, kills = 0, held = 0, healed = 0 } -- tonight
	table.insert(T.list, t)
	show(t)
	State:SetAttribute("Turrets", #T.list)
	return t
end

function T.place(plr, id, pos: Vector3, yaw: number)
	local def = C.turret(id)
	local p = Data.get(plr)
	if not def or not p then return false end
	if not C.canBuild() then return false, LOCKED end
	if #T.list >= T.cap() then return false, "Turret limit reached. Elder Sorrel in Mossbrook Hall can raise it" end
	local ok, why = C.canPlace(pos)
	if not ok then return false, why end
	for _, t in T.list do
		if (Vector3.new(pos.X, C.Ground, pos.Z) - t.pos).Magnitude < C.TurretSpacing then return false, "Too close to another turret" end
	end
	if def.mix then
		if not Data.take(plr, id, 1) then return false, "You don't have one" end
		T.add(id, pos, yaw, 1, plr.UserId)
		Net.Fx:FireAllClients("Planted", Vector3.new(pos.X, C.Ground, pos.Z), id)
		Ledger.did(plr, "turret", id)
		Data.note(plr, "turret", id)
		return true, def.name .. " planted"
	end
	if Data.count(plr, id) < def.need then return false, "Needs " .. def.need .. " " .. C.Crops[id].name end
	if not Data.spend(plr, def.coins, "turrets") then return false, "Needs " .. def.coins .. " coins" end
	Data.take(plr, id, def.need)
	Ledger.did(plr, "turret", id)
	T.add(id, pos, yaw, 1, plr.UserId)
	Net.Fx:FireAllClients("Planted", Vector3.new(pos.X, C.Ground, pos.Z), id)
	Data.note(plr, "turret", id)
	return true, def.name .. " planted"
end

-- Build mode: what can be done to a turret that stands already. what: up, pack or move
function T.manage(plr, model, what: string, pos: Vector3?, yaw: number?)
	local t = nil
	for _, o in T.list do if o.model == model then t = o end end
	if not t then return false end
	if not C.canBuild() then return false, LOCKED end
	if what == "up" then return t.acts.up(plr) == true end
	if what == "pack" then return t.acts.pack(plr, pos == true) == true end
	if what ~= "move" or typeof(pos) ~= "Vector3" or pos ~= pos or type(yaw) ~= "number" or not (math.abs(yaw) < 1e4) then return false end
	yaw %= 2 * math.pi
	local ok, why = C.canPlace(pos)
	if not ok then return false, why end
	for _, o in T.list do
		if o ~= t and (Vector3.new(pos.X, C.Ground, pos.Z) - o.pos).Magnitude < C.TurretSpacing then return false, "Too close to another turret" end
	end
	remove(t)
	T.add(t.id, pos, yaw, t.level, t.owner).work = t.work
	return true, t.def.name .. " moved"
end

-- WHAT EACH TURRET DID TONIGHT, for the morning report: damage, kills, seconds it held zombies back, healing
function T.fresh() for _, t in T.list do t.work = { dealt = 0, kills = 0, held = 0, healed = 0 } end end
function T.report()
	local best, sum = nil, { dealt = 0, kills = 0, held = 0, healed = 0 }
	for _, t in T.list do
		for k, n in t.work do sum[k] += n end
		if t.work.dealt > 0 and (not best or t.work.dealt > best.work.dealt) then best = t end
	end
	return sum, best
end
local function slowed(t, z) z.slowBy, z.slowMark = t, z.slowUntil end
local function mend(t, n)
	if State:GetAttribute("TreeHP") < Z.treeMax() then t.work.healed += n end
	Z.healTree(n)
end

-- how strong one ability is on this turret, or nil. Mixes hold a number, the old tiers one strength for all
local function has(t, power): number?
	local v = t.def.powers and t.def.powers[power]
	return v == true and t.def.tier.power or v or nil
end


-- Damages one zombie, then adds whatever powers a mixed turret has.
local function strike(t, z, dmg, near)
	if z.dead then return end
	local def, P = t.def, C.Powers
	if not def.mix then return Z.damage(z, dmg, nil, t.by) end
	local n = has(t, "lettuce")
	if n and not (z.slowUntil > os.clock() and z.slow < P.slow) then z.slow, z.slowUntil = P.slow, os.clock() + P.slowTime * n slowed(t, z) end
	n = has(t, "tomato")
	if n then
		-- a fast gun must not cancel a stronger poison that is still working
		local burn = dmg * P.venom * n / 4 / math.max(def.rate, 0.25)
		if z.burnUntil < os.clock() or burn >= z.burn then z.burn, z.burnUntil, z.burnBy = burn, os.clock() + 4, t end
	end
	-- slow guns grip more often, so every body gets the same use out of it
	n = has(t, "pumpkin")
	if n and not z.def.boss and not z.def.treeOnly and math.random() < P.grip * n * math.clamp(def.rate, 0.2, 2) then z.rootUntil = os.clock() + P.gripTime end
	Z.damage(z, dmg, nil, t.by)
	n = has(t, "cabbage")
	if n and not near then
		for _, o in table.clone(Z.alive) do
			if o ~= z and (o.pos - z.pos).Magnitude < P.blastRadius then Z.damage(o, dmg * P.blast * n, nil, t.by) end
		end
	end
	n = has(t, "chili")
	if z.dead and n then
		Net.Fx:FireAllClients("Boom", z.pos + Vector3.new(0, 3, 0), P.wildfireRadius, C.RareSeeds.chili.color)
		Z.splash(z.pos, P.wildfireRadius, z.max * P.wildfire * n, nil, t.by)
	end
end
local function burst(t, at, radius, dmg, each)
	if has(t, "cabbage") then radius *= 1 + C.Powers.blast * math.min(1.2, has(t, "cabbage")) end -- Blast widens attacks that already hit an area
	for _, z in table.clone(Z.alive) do
		local d = ((z.pos - at) * Vector3.new(1, 0, 1)).Magnitude
		if d < radius then
			strike(t, z, dmg * (1 - 0.5 * d / radius), true)
			if each and not z.dead then each(z) end
		end
	end
end

local function wildAttack(t,target,dmg)
	local name,now=t.def.wild,os.clock()
	local points,roots={},{}
	local aim=target.pos
	local function hit(z,n)
		table.insert(points,z.pos+Vector3.yAxis*z.def.height*0.5)
		Z.damage(z,n,nil, t.by)
	end
	local function ordinary(z) return not z.def.treeOnly and not z.def.boss end
	local function control(z)
		if not ordinary(z) or now < (z.controlReady or 0) then return false end
		z.controlReady=now+4
		return true
	end
	if name=="Brassbloom" then
		table.insert(points,aim+Vector3.yAxis*target.def.height*0.5)
		task.delay((aim-t.pos).Magnitude/160,function() if not target.dead then Z.damage(target,dmg,nil, t.by) end end)
	elseif name=="Haymaker" then
		t.right=not t.right
		local v=aim-t.pos
		if not t.right and v.Magnitude>0.1 and control(target) then Z.shove(target,v.Unit*5) end
		hit(target,dmg)
	elseif name=="Snapjaw" then
		local swallow=target.kind=="shambler" and target.hp<=target.max*0.45
		if swallow then
			t.next=now+4
			target.root:SetAttribute("SwallowedAt",t.pos+Vector3.yAxis*3)
			t.model:SetAttribute("DigestUntil",workspace:GetServerTimeNow()+4)
		end
		hit(target,swallow and target.hp or dmg)
	elseif name=="Tempest" then
		local seen={}
		local z=target
		for i=1,3+t.level do
			if not z then break end
			seen[z]=true
			local last=z.pos
			hit(z,dmg*0.83^(i-1))
			z=nil
			local best=17
			for _,o in Z.alive do
				local distance=(o.pos-last).Magnitude
				if distance<best and not seen[o] then best,z=distance,o end
			end
		end
	else
		local v=aim-t.pos
		local dir=v.Magnitude>0.01 and v.Unit or Vector3.zAxis
		for _,z in table.clone(Z.alive) do
			local dist=(z.pos-aim).Magnitude
			local delta=z.pos-t.pos
			if name=="Pyrodrake" then
				if delta.Magnitude<=t.def.range+1 and delta:Dot(dir)>=delta.Magnitude*0.88 then
					if z.burnUntil<now or z.burn<=dmg then z.burn,z.burnUntil,z.burnBy=dmg,now+2,t end
					Z.damage(z,dmg,nil, t.by)
				end
			elseif dist<=10+t.level then
				if name=="Briarlock" and control(z) then
					z.rootUntil=now+1.4
					table.insert(roots,z.pos)
				elseif name=="Rimebell" then
					if dist<6 and control(z) then z.rootUntil=now+0.7 end
					z.slow,z.slowUntil=0.48,now+2.1 slowed(t,z)
				elseif name=="Eclipse" and dist>0.2 and control(z) then
					local pull=(aim-z.pos).Unit*math.min(7,dist*0.78)/5
					for j=1,5 do task.delay(j*0.08,function() Z.shove(z,pull) end) end
				end
				hit(z,dmg)
			end
		end
	end
	Net.Fx:FireAllClients("Wild",t.model,t.id,aim,points,roots,t.right)
end

local function fire(t, target, dist, share)
	local def = t.def
	local dmg = def.damage * C.TurretLevelScale[t.level] * (1 + C.shed("plating")) * (share or 1)
	if def.wild then return wildAttack(t,target,dmg) end
	local at = target.pos
	Net.Fx:FireAllClients("Turret", t.model, t.id, at + Vector3.new(0, target.def.height * 0.55, 0))
	if def.mode == "dart" then
		task.delay(dist / 160, function() strike(t, target, dmg) end)
	elseif def.mode == "slow" then
		task.delay(dist / 70, function()
			burst(t, at, def.splash, dmg, function(z) z.slow, z.slowUntil = def.slow, os.clock() + 2.5 slowed(t, z) end)
		end)
	elseif def.mode == "lob" then
		task.delay(0.9, function() burst(t, at, def.splash, dmg) end)
	elseif def.mode == "burn" then
		task.delay(0.6, function()
			burst(t, at, def.splash, dmg, function(z)
				z.burn, z.burnUntil, z.burnBy = def.dot * C.TurretLevelScale[t.level], os.clock() + 4, t -- burning still counts as the turret's work
			end)
		end)
	elseif def.mode == "slam" then
		burst(t, t.pos, def.splash * (def.mix and def.tier.range or 1), dmg, function(z) z.slow, z.slowUntil = 0.3, os.clock() + 1 slowed(t, z) end)
	else -- beam and cone hit everything in front
		local dir = (at - t.pos) * Vector3.new(1, 0, 1)
		dir = dir.Magnitude > 0.1 and dir.Unit or Vector3.zAxis
		for _, z in table.clone(Z.alive) do
			local to = (z.pos - t.pos) * Vector3.new(1, 0, 1)
			local along = to:Dot(dir)
			local off = (to - dir * along).Magnitude
			if along > 0 and along < def.range + 4 and off < (def.mode == "beam" and 3 or 2 + along * 0.45) then
				strike(t, z, dmg, true)
			end
		end
		if def.heal then mend(t, def.heal * t.level) end
	end
end

function T.start()
	task.spawn(function()
		while true do
			task.wait(0.1)
			if Z.count > 0 or os.clock() < (Z.drill or 0) then -- drill: the Studio panel's test zombies, by day
				local now = os.clock()
				for _, t in table.clone(T.list) do
					local ok, err = pcall(function()
					if now >= t.next then
						local best, found = t.def.range, nil
						for _, z in Z.alive do
							local d = ((z.pos - t.pos) * Vector3.new(1, 0, 1)).Magnitude
							if d < best then best, found = d, z end
						end
						if found then
							t.next = now - t.next < 0.2 and t.next + t.def.rate or now + t.def.rate -- counted from when it was due, so none is lost to the clock
							fire(t, found, best)
							local twin, sun = has(t, "carrot"), has(t, "sunflower")
							if twin then
								-- the twin shot looks for a different zombie
								local reach, other = t.def.range, nil
								for _, z in Z.alive do
									local d = ((z.pos - t.pos) * Vector3.new(1, 0, 1)).Magnitude
									if z ~= found and d < reach then reach, other = d, z end
								end
								if other then fire(t, other, reach, math.min(1, C.Powers.twin * twin)) end
							end
							if sun then
								local n = sun * t.def.rate
								mend(t, C.Powers.treeHeal * n)
							end
						end
					end
					end)
					if not ok then t.next = now + 2 warn("turret error", err) end
				end
			end
		end
	end)
end

function T.export(w)
	w.turrets = {}
	for _, t in T.list do table.insert(w.turrets, { t.id, math.floor(t.pos.X * 10) / 10, math.floor(t.pos.Z * 10) / 10, t.yaw, t.level, t.owner }) end
end
function T.import(w)
	for _, s in w.turrets or {} do T.add(s[1], Vector3.new(s[2], C.Ground, s[3]), tonumber(s[4]) and math.abs(s[4]) < 1e4 and s[4] or 0, s[5], s[6]) end
end

return T
