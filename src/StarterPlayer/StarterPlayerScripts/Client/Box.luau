-- The mystery box's spin: the lid opens, weapons flick past and slow down, and the one the server rolled stays.
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local C = require(RS.Shared.Config)
local L = require(RS.Shared.Loot)
local Kit = require(script.Parent.Kit)
local Fx = require(script.Parent.Fx)
local G = require(script.Parent.Glow)
local make, col = Kit.make, Kit.color
local V2, U = Vector2.new, UDim2.new
local B = {}
local list = {}
for _, w in L.Box.weapons do list[w.id] = w end
local rng = Random.new()

-- THE CARD, for the player who spun -----------------------------------------------------
local card = make("Frame", { AnchorPoint = V2(1, 0.5), Position = U(1, -130, 0.5, -20), Size = UDim2.fromOffset(300, 462), BackgroundTransparency = 1, Visible = false, Active = true, ZIndex = 12, Parent = Kit.gui })
local grow = make("UIScale", { Scale = 0.86, Parent = card })
Kit.picture("tutorial_card", { Size = UDim2.fromScale(1, 1), Parent = card }, 0.85)
local rays = Kit.picture("fx_rays", { AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromOffset(150, 140), Size = UDim2.fromOffset(230, 230), ImageTransparency = 0.25, Parent = card })
local art = make("Frame", { Position = UDim2.fromOffset(45, 45), Size = UDim2.fromOffset(210, 190), BackgroundTransparency = 1, Parent = card })
local pill = Kit.picture("pill", { AnchorPoint = V2(0.5, 0), Position = UDim2.fromOffset(150, 230), Size = UDim2.fromOffset(136, 34), Parent = card }, 0.6)
local rank = make("TextLabel", { Size = UDim2.fromScale(1, 1), Font = Kit.head, TextSize = 18, Outline = 1.5, Parent = pill })
local name = make("TextLabel", { Position = UDim2.fromOffset(20, 268), Size = UDim2.fromOffset(260, 34), Font = Kit.head, TextSize = 27, TextScaled = false, Outline = 2, Parent = card })
local chance = make("TextLabel", { Position = UDim2.fromOffset(20, 302), Size = UDim2.fromOffset(260, 24), TextSize = 17, TextColor3 = col.dim, Parent = card })
local take = make("TextLabel", { Position = UDim2.fromOffset(20, 330), Size = UDim2.fromOffset(260, 26), Font = Kit.head, TextSize = 18, Text = "Hold to take it", Parent = card })
-- by day, or while building, it can be chosen from anywhere with these
local pick = make("Frame", { Position = UDim2.fromOffset(20, 394), Size = UDim2.fromOffset(260, 46), BackgroundTransparency = 1, Parent = card })
for i, q in { { "Equip it", "hand", col.leaf }, { "Inventory", "bag", col.sky } } do
	local b = Kit.button({ Position = UDim2.fromOffset((i - 1) * 134, 0), Size = UDim2.fromOffset(126, 46), Parent = pick }, q[3], q[1], 18)
	if i == 1 then Kit.guide(b, "box_equip") end
	b.Activated:Connect(function() Kit.sound("click") Kit.call("box", q[2]) end)
end
local fill, track = Kit.bar({ Position = UDim2.fromOffset(34, 366), Size = UDim2.fromOffset(232, 20), Parent = card }, col.gold)
local shown = 0
card:SetAttribute("Solid", true)
local function reveal(w, first: boolean?)
	shown += 1
	local mine = shown
	local d, r = C.Weapons[w.id], L.Rarity[w.rarity]
	art:ClearAllChildren()
	Kit.icon("W_" .. w.id:upper(), { Size = UDim2.fromScale(1, 1), Parent = art })
	rays.ImageColor3, pill.ImageColor3 = r.color, r.color
	rank.Text, name.Text = r.name:upper(), d.name
	local own = Kit.profile and Kit.profile.weapons[w.id] ~= nil
	chance.Text = own and "You own it: " .. L.Box.back .. " coins and full ammo" or first and "Your free spin" or "Chance " .. L.percent(L.boxChance(w))
	local keys = game:GetService("UserInputService").PreferredInput == Enum.PreferredInput.KeyboardAndMouse
	local function choice()
		pick.Visible = not Kit.armed() and not own
		take.Text = pick.Visible and "What do you want to do?" or keys and "Hold E by the box to " .. (own and "collect" or "take it") or "Hold the button by the box"
	end
	choice()
	card.Visible, grow.Scale = true, 0.5
	Kit.tween(grow, 0.35, { Scale = 0.86 }, Enum.EasingStyle.Back)
	local t = 0
	while t < L.Box.keep and mine == shown do
		t += RunService.RenderStepped:Wait()
		rays.Rotation += 0.4
		choice()
		fill.Size = U(1 - t / L.Box.keep, -2, 1, -2)
	end
	if mine == shown then card.Visible = false end
end

-- THE SPIN, seen by everyone --------------------------------------------------------------
local live, model, light = 0, nil, nil
local function box() return workspace.Farm:FindFirstChild("MysteryBox") end
local function lid(open: boolean)
	local b = box()
	local l = b and b:FindFirstChild("lid")
	if not l then return end
	local shut = l:GetAttribute("Shut")
	if not shut then shut = l:GetPivot() l:SetAttribute("Shut", shut) end
	local from, to, t = l:GetAttribute("Angle") or 0, open and 100 or 0, 0
	l:SetAttribute("Angle", to)
	task.spawn(function()
		while t < 1 and l.Parent and l:GetAttribute("Angle") == to do
			t = math.min(1, t + RunService.RenderStepped:Wait() / (open and 0.35 or 0.25))
			l:PivotTo(shut * CFrame.Angles(math.rad(from + (to - from) * (1 - (1 - t) ^ 3)), 0, 0))
		end
	end)
end
local function shine(color: Color3)
	local b = box()
	if not b then return end
	for _, d in b:GetDescendants() do if d.Name == "glow" and d:IsA("BasePart") then d.Color = color end end
	local s = b:FindFirstChild("shine")
	if s and s:FindFirstChild("Shine") then s.Shine.Color = color end
end
local BLUE = Color3.fromRGB(88, 204, 255)
local function clear() if model then model:Destroy() model = nil end end
local function put(id: string)
	clear()
	model = Kit.Assets["W_" .. id:upper()]:Clone()
	model.WorldPivot = model:GetBoundingBox()
	local _, s = model:GetBoundingBox()
	model:ScaleTo(model:GetScale() * math.min(1.6, 5.6 / math.max(s.X, s.Y, s.Z))) -- small guns stay small
	for _, d in model:GetDescendants() do if d:IsA("BasePart") then d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch, d.CastShadow = true, false, false, false, false end end
	model.Parent = Fx.bin
end

function Fx.on.Box(got: string, who: number, first: boolean?)
	live += 1
	local mine, b = live, box()
	local at = b and b:GetAttribute("Face")
	if not at then return end
	local win = list[got]
	lid(true)
	Kit.sound("thud", at.Position, 1.2)
	local t, nextAt, last = 0, 0.3, nil
	local rise = 0
	local conn
	conn = RunService.RenderStepped:Connect(function(dt)
		rise = math.min(1, rise + dt / (L.Box.spin - 0.6))
		if live ~= mine then conn:Disconnect() return end
		if model then
			local k = 1 - (1 - rise) ^ 2
			model:PivotTo(at * CFrame.new(0, 2.4 + k * 3.4 + math.sin(os.clock() * 2) * 0.12, -0.4) * CFrame.Angles(0, math.rad(90), 0))
		end
	end)
	while t < L.Box.spin - 0.35 do
		t += task.wait()
		if live ~= mine then return end
		if t >= nextAt then
			local u = t / L.Box.spin
			nextAt = t + 0.07 + u * u * u * 0.5
			-- every weapon gets a look early on. The slow ones at the end come up as often as they really do, so there are no staged near misses
			local w
			repeat w = u < 0.5 and L.Box.weapons[rng:NextInteger(1, #L.Box.weapons)] or L.rollBox(rng) until w.id ~= last
			last = w.id
			put(w.id)
			shine(L.Rarity[w.rarity].color)
			Kit.sound("click", at.Position, 0.8 + u * 0.7)
		end
	end
	if live ~= mine then return end
	local color = L.Rarity[win.rarity].color
	put(win.id)
	shine(color)
	local mid = at.Position + Vector3.new(0, 5.6, 0)
	local n = win.rarity
	G.emit(mid, 1, { tex = "box", color = Color3.new(1, 1, 1), size = { 6 + n, 9 + n }, life = { 0.66, 0.66 }, speed = { 0, 0.1 }, still = true })
	G.emit(mid, 4 + n * 2, { tex = "flare", color = Color3.new(1, 1, 1), to = color, size = { 1.1, 0 }, life = { 0.6, 1.3 }, speed = { 3, 9 }, fall = 3 })
	G.rays(mid, color, 7 + n * 1.5, 1.6)
	G.wave(mid, 1, 6 + n * 2, color, 0.5, at.LookVector)
	G.sparks(mid, color, 12 + n * 8, 14 + n * 3, 0.5)
	if n >= 4 then G.pillar(at.Position, color, 6, 90, 2) end
	Kit.sound("coin", mid, 1.2 - n * 0.1)
	Kit.sound("bell", mid, 1.6)
	if who == Kit.player.UserId then task.spawn(reveal, win, first) end
end
-- the prompt says so while a player's first spin is still free
task.spawn(function()
	while true do
		task.wait(0.5)
		local spots = workspace:FindFirstChild("Farm") and workspace.Farm:FindFirstChild("Spots")
		local spot = spots and spots:FindFirstChild("Crate")
		if spot and Kit.profile and L.firstBox(Kit.profile, rng) then
			for _, p in spot:GetChildren() do
				if p:IsA("ProximityPrompt") and p.ActionText:find("^Spin for") then p.ActionText = "Spin (first one is free)" end
			end
		end
	end
end)
function Fx.on.BoxShut()
	live += 1
	shown += 1
	card.Visible = false
	clear()
	lid(false)
	shine(BLUE)
	local b = box()
	if b then Kit.sound("thud", b:GetAttribute("Face").Position, 1.4) end
end
return B
