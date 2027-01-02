-- The depot on the player's screen: its light, the group panel, the bay signs, the odds board and the bus ride.
local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local Http = game:GetService("HttpService")
local TeleportService = game:GetService("TeleportService")
local RS = game:GetService("ReplicatedStorage")
local C = require(RS.Shared.Config)
local L = require(RS.Shared.Loot)
local Kit = require(script.Parent.Kit)
local Hud = require(script.Parent.Hud)
local Menus = require(script.Parent.Menus)
local make, col, rgb = Kit.make, Kit.color, Color3.fromRGB
local V2, U = Vector2.new, UDim2.new
local State, player = Kit.State, Kit.player
local B = {}
local on, conns, loose = false, {}, {}
local function keep(c) table.insert(conns, c) end
local function mine(o) table.insert(loose, o) return o end

-- THE GROUP PANEL ------------------------------------------------------------------
local panel, slots, clock, ring, head, go, sizeText, friendB, friendL, tools, hint, play
local faces = {}
local function portrait(id: number): string
	if not faces[id] then faces[id] = "rbxthumb://type=AvatarHeadShot&id=" .. id .. "&w=150&h=150" end
	return faces[id]
end
local function info(): Configuration?
	local n = player:GetAttribute("Bay")
	return n and State:FindFirstChild("Bay" .. n)
end
local function read(b)
	local ok, ids = pcall(Http.JSONDecode, Http, b:GetAttribute("Ids") or "[]")
	local ok2, names = pcall(Http.JSONDecode, Http, b:GetAttribute("Names") or "[]")
	return ok and ids or {}, ok2 and names or {}
end
local function left(b): number return math.max(0, math.ceil((b:GetAttribute("At") or 0) - workspace:GetServerTimeNow())) end

local function build()
	panel = mine(make("Frame", { AnchorPoint = V2(0.5, 1), Position = U(0.5, 0, 1, -18), Size = UDim2.fromOffset(760, 346), BackgroundTransparency = 1, Visible = false, Active = true, ZIndex = 22, Parent = Kit.gui }))
	Kit.picture("party_panel", { Size = UDim2.fromScale(1, 1), Parent = panel }, 0.8)
	Kit.picture("party_emblem", { AnchorPoint = V2(0.5, 0.5), Position = U(0.5, 0, 0, 6), Size = UDim2.fromOffset(136, 72), ZIndex = 3, Parent = panel })
	local page = make("Frame", { Position = UDim2.fromOffset(44, 42), Size = U(1, -88, 1, -80), BackgroundTransparency = 1, ZIndex = 2, Parent = panel })
	panel:SetAttribute("Solid", true)
	make("UIScale", { Scale = game:GetService("UserInputService").TouchEnabled and 1 or 0.86, Parent = panel })
	head = make("TextLabel", { Position = UDim2.fromOffset(0, -8), Size = UDim2.fromOffset(440, 32), Font = Kit.head, TextSize = 25, Outline = 2, TextColor3 = col.gold, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Parent = page })
	ring = Kit.picture("countdown_ring", { AnchorPoint = V2(0.5, 0), Position = UDim2.fromOffset(566, 14), Size = UDim2.fromOffset(156, 156), Parent = page })
	clock = make("TextLabel", { AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.66, 0.4), Font = Kit.head, TextSize = 50, Outline = 2.5, TextColor3 = col.gold, Parent = ring })
	make("TextLabel", { AnchorPoint = V2(0.5, 0), Position = U(0.5, 0, 1, 0), Size = UDim2.fromOffset(200, 24), TextSize = 18, TextColor3 = col.dim, Text = "seconds to go", Name = "Under", Parent = ring })
	slots = {}
	for i = 1, C.Lobby.size do
		local f = make("Frame", { Position = UDim2.fromOffset((i - 1) * 112, 34), Size = UDim2.fromOffset(100, 180), BackgroundTransparency = 1, Parent = page })
		local art = Kit.picture("party_slot_empty", { Size = UDim2.fromScale(1, 1), Parent = f })
		local face = make("ImageLabel", { AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromOffset(50, 59), Size = UDim2.fromOffset(64, 64), BackgroundTransparency = 1, Round = 32, ZIndex = 2, Parent = f })
		local plus = Kit.picture("icon_plus", { AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromOffset(50, 59), Size = UDim2.fromOffset(40, 40), ImageTransparency = 0.45, ZIndex = 2, Parent = f })
		local name = make("TextLabel", { AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromOffset(50, 144), Size = UDim2.fromOffset(68, 24), TextSize = 15, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 2, Parent = f })
		local crown = Kit.picture("leader_crown", { AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromOffset(50, 10), Size = UDim2.fromOffset(44, 44), Visible = false, ZIndex = 3, Parent = f })
		local tick = Kit.picture("ready_tick", { AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromOffset(80, 88), Size = UDim2.fromOffset(30, 30), Visible = false, ZIndex = 3, Parent = f })
		slots[i] = { frame = f, art = art, tick = tick, face = face, plus = plus, name = name, crown = crown }
	end
	tools = make("Frame", { Position = UDim2.fromOffset(0, 222), Size = U(1, 0, 0, 48), BackgroundTransparency = 1, Parent = page })
	make("TextLabel", { Size = UDim2.fromOffset(60, 48), TextSize = 18, Text = "Group", TextXAlignment = Enum.TextXAlignment.Left, Parent = tools })
	local less = Kit.button({ Position = UDim2.fromOffset(60, 2), Size = UDim2.fromOffset(44, 46), Parent = tools }, col.wood, "-", 26)
	sizeText = make("TextLabel", { Position = UDim2.fromOffset(106, 0), Size = UDim2.fromOffset(40, 48), Font = Kit.head, TextSize = 26, Parent = tools })
	local more = Kit.button({ Position = UDim2.fromOffset(148, 2), Size = UDim2.fromOffset(44, 46), Parent = tools }, col.wood, "+", 24)
	friendB, friendL = Kit.button({ Position = UDim2.fromOffset(204, 2), Size = UDim2.fromOffset(186, 46), Parent = tools }, col.sky, "Anyone can join", 16)
	go = Kit.button({ AnchorPoint = V2(1, 0), Position = U(1, 0, 0, 0), Size = UDim2.fromOffset(150, 48), Parent = tools }, col.leaf, "Go now!", 21)
	hint = make("TextLabel", { Position = UDim2.fromOffset(0, 222), Size = U(1, -290, 0, 48), TextSize = 18, TextColor3 = col.inkDim, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, Visible = false, Parent = page })
	local out = Kit.button({ AnchorPoint = V2(1, 0), Position = U(1, -160, 0, 224), Size = UDim2.fromOffset(110, 46), Parent = page }, col.berry, "Leave", 18)
	local function size(d) local b = info() if b then Kit.call("size", (b:GetAttribute("Max") or 4) + d) Kit.sound("click") end end
	less.Activated:Connect(function() size(-1) end)
	more.Activated:Connect(function() size(1) end)
	friendB.Activated:Connect(function() local b = info() if b then Kit.call("friends", not b:GetAttribute("Friends")) Kit.sound("click") end end)
	go.Activated:Connect(function() Kit.call("go") Kit.sound("coin") end)
	out.Activated:Connect(function() Kit.call("leave") end)

	-- for anyone who doesn't want to look around: straight onto an empty bus
	play = mine(make("TextButton", { AnchorPoint = V2(0.5, 1), Position = U(0.5, 0, 1, -18), Size = UDim2.fromOffset(250, 76), BackgroundTransparency = 1, AutoButtonColor = false, Parent = Kit.gui }))
	Kit.picture("btn_play", { Size = UDim2.fromScale(1, 1), Parent = play }, 0.5)
	make("TextLabel", { Size = U(1, 0, 1, -8), Font = Kit.head, TextSize = 32, Outline = 2.5, Text = "PLAY NOW", Parent = play })
	play.Activated:Connect(function()
		local ok, why = Kit.call("quick")
		if ok then Kit.sound("coin") elseif why then Hud.toast(why, "bad") end
	end)
	-- what to bring along, and the way back into a run that isn't over
	local kit = mine(Kit.button({ AnchorPoint = V2(0.5, 1), Position = U(0.5, 0, 1, -100), Size = UDim2.fromOffset(250, 50), Parent = Kit.gui }, col.sky, "Your next run", 20))
	local back = mine(Kit.button({ AnchorPoint = V2(0.5, 1), Position = U(0.5, 0, 1, -156), Size = UDim2.fromOffset(250, 50), Parent = Kit.gui }, col.honey, "Back to your run", 20))
	kit.Activated:Connect(function() Menus.nextRun() end)
	back.Activated:Connect(function()
		local ok, why = Kit.call("rejoin")
		if not ok then Hud.toast(why or "The bus can't leave right now. Try again", "bad") end
	end)
	play:GetPropertyChangedSignal("Visible"):Connect(function() kit.Visible = play.Visible end)
	task.spawn(function() while on do back.Visible = play.Visible and Kit.profile ~= nil and Kit.profile.canRejoin == true task.wait(0.2) end end)
	-- coins and petals
	local purse = Kit.board({ Position = UDim2.fromOffset(14, 68), Size = UDim2.fromOffset(230, 56), Parent = Kit.gui })
	mine(purse)
	if game:GetService("UserInputService").TouchEnabled then -- clear of Roblox's own buttons, which take more of a small screen
		local ui = Kit.gui:FindFirstChildOfClass("UIScale")
		purse.Position = UDim2.fromOffset(14, math.max(68, 62 / (ui and ui.Scale or 1)))
	end
	Kit.coin({ Position = UDim2.fromOffset(16, 14), Parent = purse }, 28)
	Kit.picture("icon_petal", { Position = UDim2.fromOffset(126, 12), Size = UDim2.fromOffset(32, 32), Parent = purse })
	local a = make("TextLabel", { Position = UDim2.fromOffset(50, 0), Size = U(0, 74, 1, 0), Font = Kit.head, TextSize = 21, TextColor3 = col.gold, TextXAlignment = Enum.TextXAlignment.Left, Parent = purse })
	local b = make("TextLabel", { Position = UDim2.fromOffset(162, 0), Size = U(0, 66, 1, 0), Font = Kit.head, TextSize = 21, TextXAlignment = Enum.TextXAlignment.Left, Parent = purse })
	task.spawn(function() while on do if Kit.profile then a.Text, b.Text = C.StartCoins + Kit.profile.pack.coins, Kit.profile.petals end task.wait(0.3) end end)
end

local function refresh()
	if not on or not panel then return end
	local b = info()
	local shown = b ~= nil and Menus.open() == nil and not Hud.busy
	if shown and not panel.Visible then
		panel.Position = U(0.5, 0, 1, 360)
		Kit.tween(panel, 0.35, { Position = U(0.5, 0, 1, -18) }, Enum.EasingStyle.Back)
		Kit.sound("pop")
	end
	panel.Visible = shown
	play.Visible = not b and Menus.open() == nil and not Hud.busy
	if not b then return end
	local ids, names = read(b)
	local leading, leaving, max = ids[1] == player.UserId, b:GetAttribute("Phase") == "leaving", b:GetAttribute("Max")
	head.Text = "Bay " .. b.Name:sub(4) .. "  \u{00B7}  " .. (leading and "Your farm" or (names[1] or "") .. "'s farm")
	clock.Text = leaving and "GO" or tostring(left(b))
	clock.TextColor3 = (leaving or left(b) <= 5) and col.gold or col.text
	ring.Under.Text = leaving and "All aboard!" or "seconds to go"
	for i, s in slots do
		local id = ids[i]
		s.frame.Visible = i <= max
		s.face.Visible, s.plus.Visible, s.crown.Visible = id ~= nil, id == nil, i == 1 and id ~= nil
		if id and s.id ~= id then s.face.Image = portrait(id) end
		s.id = id
		s.name.Text = names[i] or "Open"
		s.name.TextColor3 = id and col.text or col.dim
		s.tick.Visible = id ~= nil and i > 1
		Kit.Art.apply(s.art, id and "party_slot_filled" or "party_slot_empty")
	end
	tools.Visible, hint.Visible = leading and not leaving, not (leading and not leaving)
	hint.Text = leaving and "Hold on, the bus is pulling out." or "You are riding to " .. (names[1] or "") .. "'s farm. You all start this run fresh, together."
	sizeText.Text = tostring(max)
	local only = b:GetAttribute("Friends")
	friendL.Text = only and "Friends only" or "Anyone can join"
	Kit.Art.apply(friendB.Face, only and "btn_purple" or "btn_blue", 0.5)
end

-- THE HALL -------------------------------------------------------------------------
local function signs(hall)
	for i = 1, State:GetAttribute("Bays") or 0 do
		local bay = hall:WaitForChild("Bays"):WaitForChild("Bay" .. i)
		local at = bay:WaitForChild("Pad")
		local arrow = mine(make("BillboardGui", { Size = UDim2.fromScale(4, 4.6), StudsOffsetWorldSpace = Vector3.new(0, 9, 0), MaxDistance = 260, ResetOnSpawn = false, Adornee = at, Parent = player.PlayerGui }))
		Kit.picture("tut_arrow", { Size = UDim2.fromScale(1, 1), Parent = arrow })
		local b = State:WaitForChild("Bay" .. i)
		keep(RunService.Heartbeat:Connect(function()
			local s = b:GetAttribute("Phase")
			arrow.Enabled = s ~= "leaving" and player:GetAttribute("Bay") == nil
			arrow.StudsOffsetWorldSpace = Vector3.new(0, 9 + math.sin(os.clock() * 4 + i) * 0.7, 0)
		end))
		local last = ""
		task.spawn(function()
			while on and bay.Parent do
				local sign = bay:FindFirstChild("Sign")
				local g = sign and sign:FindFirstChild("Words")
				if g then
					local ids, names = read(b)
					local s, max = b:GetAttribute("Phase"), b:GetAttribute("Max")
					g.Title.Text = s == "open" and "BAY " .. i or s == "leaving" and "LEAVING" or (names[1] or "") .. "   " .. #ids .. "/" .. max
					g.Info.Text = s == "open" and "Step on to start a group" or s == "leaving" and "Next bus in a moment" or #ids >= max and "Full. Leaves in " .. left(b) or (b:GetAttribute("Friends") and "Friends only. " or "Step on to join. ") .. "Leaves in " .. left(b)
					if last ~= s .. #ids and sign:FindFirstChild("Picture") then Kit.Art.apply(sign.Picture.Art, "bay_sign_" .. s).ScaleType = Enum.ScaleType.Stretch end
					local color = s == "open" and rgb(255, 190, 80) or s == "leaving" and rgb(242, 96, 80) or rgb(124, 210, 100)
					if last ~= s .. #ids then
						last = s .. #ids
						g.Title.TextColor3 = color
						for _, d in bay:GetChildren() do
							if d.Name == "Glow" then d.Color = color end
							local n = tonumber(d.Name:match("^Seat(%d)"))
							if n then d.Color = ids[n] and rgb(124, 210, 100) or rgb(80, 74, 70) end
						end
					end
				end
				task.wait(0.25)
			end
		end)
	end
	-- the odds of all three crates, from the table the server rolls with
	local board = hall:WaitForChild("Stores"):WaitForChild("OddsBoard"):WaitForChild("Words")
	board:ClearAllChildren()
	for i, id in L.CrateOrder do
		local crate, x = L.Crates[id], (i - 1) / 3 + 0.012
		local function text(t, y, h, color, right)
			make("TextLabel", { Position = UDim2.fromScale(x, y), Size = UDim2.fromScale(0.31, h), Font = Kit.head, TextScaled = true, TextColor3 = color, Text = t, Outline = 2, TextXAlignment = right and Enum.TextXAlignment.Right or right == false and Enum.TextXAlignment.Left or Enum.TextXAlignment.Center, Parent = board })
		end
		text(crate.name, 0.03, 0.13, crate.band:Lerp(Color3.new(1, 1, 1), 0.3))
		for k, r in L.Rarity do
			local y = 0.2 + (k - 1) * 0.128
			text(r.name, y + 0.012, 0.085, r.color:Lerp(Color3.new(1, 1, 1), 0.25), false)
			text(crate.odds[k] > 0 and L.percent(L.chance(id, k)) or "None", y + 0.012, 0.085, col.text, true)
		end
	end
end

local function light()
	Lighting.ClockTime = 17.6
	Lighting.Ambient, Lighting.OutdoorAmbient, Lighting.Brightness, Lighting.ExposureCompensation = rgb(128, 110, 98), rgb(120, 104, 94), 1.4, 0
	local a, g = Lighting:FindFirstChildOfClass("Atmosphere"), Lighting:FindFirstChild("Grade")
	if a then a.Density, a.Haze, a.Color, a.Decay = 0.3, 0, rgb(206, 170, 140), rgb(130, 100, 78) end
	if g then g.Saturation, g.Contrast, g.TintColor = -0.06, 0.08, rgb(255, 244, 230) end
end

-- THE RIDE: a screen that covers the teleport at both ends --------------------------------
function B.travel(to: string)
	Menus.close()
	local g = Instance.new("ScreenGui")
	g.Name, g.IgnoreGuiInset, g.ResetOnSpawn, g.DisplayOrder, g.ZIndexBehavior = "Travel", true, false, 60, Enum.ZIndexBehavior.Sibling
	-- no UIScale in here: Roblox leaves it out while it shows this screen between two servers, and the picture covered only part of it.
	-- Everything is sized for this screen at once instead
	local size = workspace.CurrentCamera.ViewportSize
	local k = math.clamp(math.min(size.X / 1280, size.Y / 720), 0.5, 1.5)
	g.ScreenInsets = Enum.ScreenInsets.None
	local back = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = rgb(16, 13, 18), BackgroundTransparency = 1, Parent = g })
	local art = Kit.picture("travel", { Size = UDim2.fromScale(1, 1), ImageTransparency = 1, Parent = g })
	art.ScaleType = Enum.ScaleType.Crop
	local low = make("Frame", { AnchorPoint = V2(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0.5), BackgroundColor3 = rgb(10, 8, 12), Parent = art }, { make("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(1, 0.1) }) })
	low.BackgroundTransparency = 0
	Kit.tween(art, 0.5, { ImageTransparency = 0 })
	local all = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 2, Parent = g })
	make("TextLabel", { AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.78), Size = UDim2.new(1, 0, 0, 70 * k), Font = Kit.head, TextSize = 52 * k, Outline = 3 * k, TextColor3 = col.gold, Text = to == "Farm" and "Riding to the farm" or "Back to the depot", Parent = all })
	make("TextLabel", { AnchorPoint = V2(0.5, 0), Position = U(0.5, 0, 0.78, 40 * k), Size = UDim2.new(1, 0, 0, 30 * k), TextSize = 22 * k, Outline = 1.5, TextColor3 = col.dim, Text = to == "Farm" and "Farm and explore while it is light. At nightfall you fight in the arena." or "Your farm is saved.", Parent = all })
	for i = 1, 3 do
		local d = make("Frame", { AnchorPoint = V2(0.5, 0.5), Position = U(0.5, (i - 2) * 34 * k, 0.78, 98 * k), Size = UDim2.fromOffset(16 * k, 16 * k), BackgroundColor3 = col.gold, Round = 12, Parent = all })
		game:GetService("TweenService"):Create(d, TweenInfo.new(0.45, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true, i * 0.15), { Size = UDim2.fromOffset(7 * k, 7 * k), BackgroundTransparency = 0.6 }):Play()
	end
	g.Parent = player.PlayerGui
	Kit.tween(back, 0.4, { BackgroundTransparency = 0 })
	pcall(function() TeleportService:SetTeleportGui(g) end)
	-- if the bus never leaves, give the screen back
	task.spawn(function()
		local role, t = State:GetAttribute("Role"), 0
		task.wait(1)
		while t < 50 and State:GetAttribute("Role") == role and player:GetAttribute("Moving") do t += task.wait(0.3) end
		g:Destroy()
	end)
end
-- arriving: the ride's screen stays until the world around the player is there
function B.arrive()
	local ok, g = pcall(function() return TeleportService:GetArrivingTeleportGui() end)
	if not ok or not g then return end
	g.Parent = player.PlayerGui
	task.spawn(function()
		local t = 0
		while t < 12 and not (player.Character and Kit.profile) do t += task.wait(0.2) end
		task.wait(1.2)
		g:Destroy()
	end)
end

-- the title screen's slow look around the hall
function B.view(t: number): CFrame
	return CFrame.lookAt(Vector3.new(math.sin(t * 0.1) * 12, 53 + math.sin(t * 0.17) * 2, -8957 + math.cos(t * 0.1) * 3), Vector3.new(0, 55, -9040))
end

function B.start()
	on = true
	light()
	build()
	local hall = workspace:WaitForChild("Depot")
	task.spawn(signs, hall)
	task.spawn(function() while on do refresh() task.wait(0.2) end end)
	keep(player:GetAttributeChangedSignal("Bay"):Connect(refresh))
end
function B.stop()
	on = false
	for _, c in conns do c:Disconnect() end
	for _, o in loose do o:Destroy() end
	table.clear(conns)
	table.clear(loose)
	panel = nil
end
return B
