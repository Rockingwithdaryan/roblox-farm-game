-- The mystery box in the arena: hold E, it spins, and it gives one weapon.
-- What is inside and the odds are in Shared.Loot (L.Box). Client.Box draws the spin.
local RS = game:GetService("ReplicatedStorage")
local C = require(RS.Shared.Config)
local L = require(RS.Shared.Loot)
local Data = require(script.Parent.Data)
local Ledger = require(script.Parent.Ledger)
local W = require(script.Parent.Combat)
local Net = RS.Net
local V, CF, rgb, M = Vector3.new, CFrame.new, Color3.fromRGB, Enum.Material
local Box = {}
local rng = Random.new()
local GLOW = rgb(88, 204, 255)

local function part(p, name, size, cf, color, mat, extra)
	local o = Instance.new("Part")
	o.Name, o.Size, o.CFrame, o.Color, o.Material, o.Anchored = name, size, cf, color, mat, true
	o.TopSurface, o.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	for k, v in extra or {} do o[k] = v end
	o.Parent = p
	return o
end
local function label(g, text, y, h, color, font, x, w, align)
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency, t.TextScaled, t.Text, t.TextColor3, t.Font = 1, true, text, color, font or Enum.Font.FredokaOne
	t.Position, t.Size = UDim2.fromScale(x or 0.05, y), UDim2.fromScale(w or 0.9, h)
	if align then t.TextXAlignment = align end
	local s = Instance.new("UIStroke")
	s.Thickness, s.Color, s.Parent = 2, rgb(16, 14, 20), t
	t.Parent = g
end
local function face(b, side, pps)
	local g = Instance.new("SurfaceGui")
	g.Face, g.SizingMode, g.PixelsPerStud, g.LightInfluence, g.MaxDistance = side, Enum.SurfaceGuiSizingMode.PixelsPerStud, pps, 0.2, 160
	g.Parent = b
	return g
end

-- A stand-in made of planks, used until Assets has a model named MB_BOX
local function planks(m, cf)
	local dark, wood, iron = rgb(58, 40, 30), rgb(116, 78, 48), rgb(78, 82, 90)
	part(m, "base", V(9, 2.8, 4), cf * CF(0, 1.4, 0), wood, M.WoodPlanks)
	for _, x in { -4.3, 0, 4.3 } do part(m, "base", V(0.5, 2.9, 4.2), cf * CF(x, 1.45, 0), iron, M.CorrodedMetal) end
	part(m, "base", V(9.2, 0.4, 4.2), cf * CF(0, 0.2, 0), dark, M.Wood)
	part(m, "glow", V(8.2, 0.1, 3.2), cf * CF(0, 2.82, 0), GLOW, M.Neon, { CanCollide = false })
	for _, x in { -2.2, 2.2 } do
		local p = part(m, "base", V(2.2, 2.2, 0.1), cf * CF(x, 1.5, -2.06), dark, M.Wood)
		label(face(p, Enum.NormalId.Front, 40), "?", 0, 1, GLOW, nil, 0, 1)
	end
	local lid = Instance.new("Model")
	lid.Name = "lid"
	part(lid, "top", V(9.2, 0.8, 4.2), cf * CF(0, 3.2, 0), wood, M.WoodPlanks, { CanCollide = false })
	for _, x in { -4.3, 0, 4.3 } do part(lid, "band", V(0.5, 0.95, 4.35), cf * CF(x, 3.2, 0), iron, M.CorrodedMetal, { CanCollide = false }) end
	lid.WorldPivot = cf * CF(0, 2.8, 2.05)
	lid.Parent = m
end
-- The painted model. Its lid pieces go in a model that turns on the back hinge
local function painted(m, cf)
	local a = RS.Assets.MB_BOX:Clone()
	a:PivotTo(cf)
	local lid = a:FindFirstChild("lid")
	if not (lid and lid:IsA("Model")) then
		lid = Instance.new("Model")
		lid.Name = "lid"
	end
	for _, d in a:GetDescendants() do
		if d:IsA("BasePart") then
			local name = d.Name:lower()
			d.Anchored = true
			if name:find("glow") then
				d.Material, d.Color, d.CanCollide = M.Neon, GLOW, false
				if d:IsA("MeshPart") then d.TextureID = "" end
				local sa = d:FindFirstChildOfClass("SurfaceAppearance")
				if sa then sa:Destroy() end
				d.Name = "glow"
			end
			if name:find("lid") and not d:IsDescendantOf(lid) then d.CanCollide = false d.Parent = lid
			elseif not d:IsDescendantOf(lid) then d.Parent = m end
		end
	end
	lid.WorldPivot = cf * CF(0, 2.75, 1.91)
	lid.Parent = m
	a:Destroy()
end

local function build(at: Vector3): Model
	local m = Instance.new("Model")
	m.Name = "MysteryBox"
	m.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	local cf = CFrame.lookAlong(V(at.X, C.Ground, at.Z), V(at.X, 0, at.Z).Unit) -- its front looks away from the tree
	part(m, "slab", V(13, 0.6, 9), cf * CF(0, 0.1, 0), rgb(84, 82, 84), M.Concrete)
	if RS.Assets:FindFirstChild("MB_BOX") then painted(m, cf * CF(0, 0.4, 0)) else planks(m, cf * CF(0, 0.4, 0)) end
	-- the board behind it, with every chance written out
	for _, x in { -5.4, 5.4 } do part(m, "post", V(0.7, 15, 0.7), cf * CF(x, 7.5, 4), rgb(98, 76, 56), M.Wood) end
	local board = part(m, "board", V(11.6, 8.6, 0.5), cf * CF(0, 10.6, 4), rgb(34, 32, 40), M.WoodPlanks)
	for _, y in { -4.4, 4.4 } do part(m, "glow", V(12, 0.3, 0.7), cf * CF(0, 10.6 + y, 4), GLOW, M.Neon, { CanCollide = false }) end
	local g = face(board, Enum.NormalId.Front, 50)
	label(g, "MYSTERY BOX", 0.02, 0.17, GLOW)
	label(g, "First spin: free, always Common. After that " .. L.Box.cost .. " coins, real odds:", 0.18, 0.08, rgb(255, 238, 208))
	local rows, relics = {}, {}
	for _, w in L.Box.weapons do
		if w.relic then relics[w.rarity] = (relics[w.rarity] or 0) + 1 else table.insert(rows, { C.Weapons[w.id].name, L.percent(L.boxChance(w)), L.Rarity[w.rarity].color }) end
	end
	for r = 1, #L.Rarity do if relics[r] then table.insert(rows, { relics[r] .. " " .. L.Rarity[r].name .. ", each", L.percent(L.Box.relics[r] / L.Total * 100), L.Rarity[r].color }) end end
	-- two columns, best on the right
	local half = math.ceil(#rows / 2)
	local h = 0.7 / half
	for i, q in rows do
		local x, y = i > half and 0.52 or 0.08, -- the posts cover both edges
			 0.28 + ((i - 1) % half) * h
		label(g, q[1], y, h * 0.86, q[3], nil, x, 0.27, Enum.TextXAlignment.Left)
		label(g, q[2], y, h * 0.86, rgb(255, 238, 208), nil, x + 0.275, 0.125, Enum.TextXAlignment.Right)
	end
	label(face(board, Enum.NormalId.Back, 50), "MYSTERY BOX", 0.3, 0.4, GLOW)
	-- a shaft of light, so it can be found from anywhere in the arena
	local beam = part(m, "shaft", V(90, 2.6, 2.6), cf * CF(0, 45, 6) * CFrame.Angles(0, 0, math.rad(90)), GLOW, M.Neon, { Shape = Enum.PartType.Cylinder, Transparency = 0.86, CanCollide = false, CanQuery = false, CastShadow = false })
	local light = Instance.new("PointLight")
	light.Name, light.Color, light.Range, light.Brightness = "Shine", GLOW, 22, 0.9
	light.Parent = part(m, "shine", V(1, 1, 1), cf * CF(0, 5, -1), GLOW, M.SmoothPlastic, { Transparency = 1, CanCollide = false, CanQuery = false })
	beam.CanTouch = false
	m:SetAttribute("Face", cf)
	m.Parent = workspace.Farm
	return m
end

function Box.leave(_plr) end
function Box.setup(prompt)
	local spot = workspace.Farm.Spots.Crate
	build(spot.Position)
	spot.Position = V(spot.Position.X, 5, spot.Position.Z)
	local state, owner, prize, turn = "idle", nil, nil, 0
	local spin, odds
	local function rest()
		state, owner, prize = "idle", nil, nil
		spin.ActionText, spin.ObjectText, spin.HoldDuration, spin.Enabled = "Spin for " .. L.Box.cost .. " coins", "Mystery Box", 0.8, true
		if odds then odds.ActionText, odds.ObjectText = "See every weapon", "Exact odds" end
	end
	-- inHand: the player took it instead of the gun they were holding. Otherwise it goes to their inventory
	local function hand(inHand: boolean)
		if state ~= "ready" then return end
		local plr, w = owner, prize
		turn += 1
		Net.Fx:FireAllClients("BoxShut")
		rest()
		local p = plr.Parent and Data.get(plr)
		if not p then return end
		local had = p.weapons[w.id] ~= nil
		if had then
			Data.coins(plr, L.Box.back, "box duplicates")
			W.refill(plr)
		else
			W.grant(plr, w.id)
			local was = inHand and W.take(plr, w.id)
			if was then Data.toast(plr, "Your " .. C.Weapons[was].name .. " is in your inventory (I)") end
		end
		Net.Push:FireClient(plr, "BoxTaken", w.id, C.slotOf(p, w.id) and "hand" or "bag", had)
	end
	-- from the card on the screen, wherever the player is by then
	function Box.choose(plr, inHand: boolean): boolean
		if state ~= "ready" or plr ~= owner then return false end
		hand(inHand)
		return true
	end
	spin = prompt(spot, "", "Mystery Box", 0.8, function(plr)
		if state == "ready" then
			if plr == owner then hand(true) else Data.toast(plr, "That one belongs to " .. owner.DisplayName, "bad") end
			return
		end
		if state ~= "idle" or not Data.get(plr) then return end
		local gift = L.firstBox(Data.get(plr), rng)
		if gift then Data.get(plr).boxed = true Data.touch(plr)
		elseif not Data.spend(plr, L.Box.cost, "mystery box") then return Data.toast(plr, "A spin costs " .. L.Box.cost .. " coins", "bad") end
		Ledger.did(plr, "box spin")
		-- decided here, before anything is shown
		state, owner, prize = "spinning", plr, gift or L.rollBox(rng)
		turn += 1
		local mine = turn
		spin.Enabled = false
		Net.Fx:FireAllClients("Box", prize.id, plr.UserId, gift ~= nil)
		task.wait(L.Box.spin)
		if turn ~= mine then return end
		state = "ready"
		spin.ActionText, spin.ObjectText, spin.HoldDuration, spin.Enabled = "Take it", C.Weapons[prize.id].name, 0.3, true
		local p = Data.get(plr)
		if p and p.weapons[prize.id] == nil then odds.ActionText, odds.ObjectText = "Send it to my inventory", C.Weapons[prize.id].name end
		if prize.rarity >= 4 then Data.toast(nil, plr.DisplayName .. " got the " .. C.Weapons[prize.id].name .. " from the mystery box!", "gold") end
		task.wait(L.Box.keep)
		if turn == mine then hand(false) end
	end)
	rest()
	-- whoever leaves in the middle of a spin still gets what they paid for
	function Box.leave(plr)
		if owner ~= plr or not prize or state == "idle" then return end
		local w, p = prize, Data.get(plr)
		turn += 1
		if p then if p.weapons[w.id] ~= nil then Data.coins(plr, L.Box.back, "box duplicates") else W.grant(plr, w.id) end end
		Net.Fx:FireAllClients("BoxShut")
		rest()
	end
	odds = Instance.new("ProximityPrompt")
	odds.ActionText, odds.ObjectText, odds.KeyboardKeyCode, odds.GamepadKeyCode = "See every weapon", "Exact odds", Enum.KeyCode.F, Enum.KeyCode.ButtonY
	odds.UIOffset, odds.MaxActivationDistance, odds.RequiresLineOfSight, odds.Parent = Vector2.new(0, -75), 12, false, spot
	odds.Triggered:Connect(function(plr)
		if state == "ready" and plr == owner then return hand(false) end
		Net.Push:FireClient(plr, "Open", "mystery")
	end)
end
return Box
