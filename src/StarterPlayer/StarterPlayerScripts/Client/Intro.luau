-- The title screen, and Juniper's tutorial for new players.
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local RS = game:GetService("ReplicatedStorage")
local C = require(RS.Shared.Config)
local N = require(RS.Shared.Npcs)
local Kit = require(script.Parent.Kit)
local Hud = require(script.Parent.Hud)
local Day = require(script.Parent.Day)
local Menus = require(script.Parent.Menus)
local Pointer = require(script.Parent.Pointer)
local make, col, rgb = Kit.make, Kit.color, Color3.fromRGB
local V2, U = Vector2.new, UDim2.new
local I = {}
local player = Kit.player

local function root() return player.Character and player.Character:FindFirstChild("HumanoidRootPart") end
local function flat(a: Vector3, b: Vector3): number return ((a - b) * Vector3.new(1, 0, 1)).Magnitude end

-- TITLE SCREEN, in the depot. view(t) gives the camera --------------------------------------------------------------------
local function title(view)
	local gui = Instance.new("ScreenGui")
	gui.Name, gui.IgnoreGuiInset, gui.ResetOnSpawn, gui.DisplayOrder = "Title", true, false, 20
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	local size = Instance.new("UIScale")
	size.Parent = gui
	local cam = workspace.CurrentCamera
	Kit.gui.Enabled = false
	local shade = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = rgb(10, 9, 14), Parent = gui })
	make("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(0.45, 1), NumberSequenceKeypoint.new(1, 0.1) }), Parent = shade })
	local logo = Kit.picture("logo", { AnchorPoint = V2(0.5, 0.5), Position = U(0.5, 0, 0.31, 0), Size = UDim2.fromOffset(600, 385), Parent = gui })
	local line = make("TextLabel", { AnchorPoint = V2(0.5, 0), Position = U(0.5, 0, 0.31, 192), Size = UDim2.fromOffset(700, 30), TextSize = 22, Outline = 2, Text = "Grow by day. Fight by night. Keep the last tree alive.", Parent = gui })
	-- Modal frees the mouse, even in first person
	local play = make("TextButton", { AnchorPoint = V2(0.5, 1), Position = U(0.5, 0, 1, -104), Size = UDim2.fromOffset(300, 92), BackgroundTransparency = 1, AutoButtonColor = false, Modal = true, Parent = gui })
	local face = Kit.picture("btn_play", { AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), Parent = play }, 0.6)
	Kit.picture("icon_play", { AnchorPoint = V2(0, 0.5), Position = U(0, 40, 0.5, -4), Size = UDim2.fromOffset(50, 50), Parent = face })
	local label = make("TextLabel", { Position = UDim2.fromOffset(84, 0), Size = U(1, -104, 1, -8), Font = Kit.head, TextSize = 44, Outline = 3, Text = "PLAY", Parent = face })
	local info = make("TextLabel", { AnchorPoint = V2(0.5, 1), Position = U(0.5, 0, 1, -62), Size = UDim2.fromOffset(700, 26), TextSize = 19, TextColor3 = col.dim, Outline = 2, Text = "Loading your save...", Parent = gui })
	gui.Parent = player.PlayerGui

	local open, t = true, 0
	local loop = RunService.RenderStepped:Connect(function(dt)
		t += dt
		local s = cam.ViewportSize
		size.Scale = math.clamp(math.min(s.X / 1280, s.Y / 720), 0.5, 1.5)
		cam.CameraType = Enum.CameraType.Scriptable
		cam.CFrame = view(t)
		cam.FieldOfView = 60
		logo.Rotation = math.sin(t * 0.8) * 1.2
		local k = 1 + math.sin(t * 3) * 0.025
		face.Size = UDim2.fromScale(k, k)
		local p = Kit.profile
		if p then info.Text = C.learning(p) and "New survivor" or (p.best > 0 and "Best run: night " .. p.best .. "   \u{00B7}   " or "") .. p.nights .. " nights survived" end
	end)
	local done = Instance.new("BindableEvent")
	local function go()
		if not open or not Kit.profile then return end
		open = false
		Kit.sound("coin", nil, 0.7)
		done:Fire()
	end
	play.Activated:Connect(go)
	local keys = UIS.InputBegan:Connect(function(i)
		if i.KeyCode == Enum.KeyCode.Return or i.KeyCode == Enum.KeyCode.Space or i.KeyCode == Enum.KeyCode.ButtonA then go() end
	end)
	done.Event:Wait()
	keys:Disconnect()
	-- fade through black, back to the player
	local black = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = rgb(10, 9, 14), BackgroundTransparency = 1, ZIndex = 10, Parent = gui })
	Kit.tween(black, 0.45, { BackgroundTransparency = 0 }).Completed:Wait()
	loop:Disconnect()
	for _, o in { shade, logo, line, play, info } do o:Destroy() end
	cam.CameraType = Enum.CameraType.Custom
	cam.FieldOfView = 70
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if hum then cam.CameraSubject = hum end
	local r = root()
	if r then cam.CFrame = CFrame.lookAt(r.Position - r.CFrame.LookVector * 14 + Vector3.new(0, 6, 0), r.Position + Vector3.new(0, 3, 0)) end
	Kit.gui.Enabled = true
	Kit.call("play")
	Kit.tween(black, 0.8, { BackgroundTransparency = 1 }).Completed:Once(function() gui:Destroy() end)
end

-- JUNIPER'S SPEECH CARD ------------------------------------------------------------------
local card = make("Frame", { AnchorPoint = V2(0.5, 1), Position = U(0.5, 0, 1, -112), Size = UDim2.fromOffset(760, 180), BackgroundTransparency = 1, Visible = false, Active = true, ZIndex = 24, Parent = Kit.gui })
Kit.picture("speech_panel", { Size = UDim2.fromScale(1, 1), Parent = card }, 0.74)
local sheet = make("Frame", { Position = UDim2.fromOffset(18, 18), Size = U(1, -40, 1, -36), BackgroundTransparency = 1, ZIndex = 2, Parent = card })
card:SetAttribute("Solid", true)
make("UIScale", { Scale = Kit.tall() > 1 and 1 or 0.9, Parent = card })
local faceBox = make("Frame", { Position = UDim2.fromOffset(3, 4), Size = U(0, 112, 1, -8), BackgroundColor3 = rgb(72, 88, 92), Round = 10, ClipsDescendants = true, Parent = sheet })
make("TextLabel", { Position = UDim2.fromOffset(150, 2), Size = U(1, -300, 0, 28), Font = Kit.head, TextSize = 23, TextColor3 = col.gold, TextXAlignment = Enum.TextXAlignment.Left, Text = "Juniper Vale", Parent = sheet })
-- one lamp for each part of the lesson
local lamps = {}
for i = 1, 6 do lamps[i] = Kit.picture("step_dot_off", { AnchorPoint = V2(1, 0), Position = U(1, -6 - (6 - i) * 24, 0, 4), Size = UDim2.fromOffset(22, 22), Parent = sheet }) end
local function part(n: number) for i, l in lamps do Kit.Art.apply(l, i <= n and "step_dot_on" or "step_dot_off") end end
local said = make("TextLabel", { Position = UDim2.fromOffset(150, 32), Size = U(1, -160, 0, 68), TextSize = 19, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Parent = sheet })
local nextB, nextL = Kit.button({ AnchorPoint = V2(1, 1), Position = U(1, -6, 1, -2), Size = UDim2.fromOffset(130, 42), Parent = sheet }, col.leaf, "Next", 18)
local skipB = Kit.button({ AnchorPoint = V2(1, 1), Position = U(1, -146, 1, -2), Size = UDim2.fromOffset(130, 42), Parent = sheet }, col.wood, RunService:IsStudio() and "Skip (Studio)" or "Skip", 15)
local showing, pressed = false, Instance.new("BindableEvent")
local skipped = false
nextB.Activated:Connect(function() pressed:Fire() end)
skipB.Activated:Connect(function() skipped = true pressed:Fire() end)
local function portrait()
	if faceBox:FindFirstChildOfClass("ViewportFrame") then return end
	local v = Kit.icon(N.List.juniper.asset, { Size = UDim2.fromScale(1, 1), Parent = faceBox })
	make("UICorner", { CornerRadius = UDim.new(0, 10), Parent = v })
	local model = v:FindFirstChildOfClass("Model")
	local head = model and model:FindFirstChild("head")
	if head then
		local cf = head:GetBoundingBox()
		v.CurrentCamera.CFrame = CFrame.lookAt(cf.Position + Vector3.new(-1.6, 0.4, -7), cf.Position - Vector3.new(0, 0.5, 0))
	end
end
local talkN = 0
-- text can be a list of short pages. The button says Next on every page but the last
local pages = {}
local function say(text: any, button: string?)
	pages = {}
	if type(text) == "table" then
		for i = 2, #text do table.insert(pages, { text[i], i == #text and button or nil }) end
		text = text[1]
		if #pages > 0 then button = "Next" end
	end
	portrait()
	talkN += 1
	local mine = talkN
	text = Kit.say(text)
	said.Text, said.MaxVisibleGraphemes = text, 0
	nextL.Text = button or "Got it"
	showing = true
	Kit.sound("pop", nil, 0.9)
	task.spawn(function()
		for i = 1, utf8.len(text) :: number do
			if mine ~= talkN then return end
			said.MaxVisibleGraphemes = i
			task.wait(0.014)
		end
	end)
end
-- with a controller the button has to be picked before it can be pressed
local GuiService = game:GetService("GuiService")
local function reach(b) if UIS.PreferredInput == Enum.PreferredInput.Gamepad then GuiService.SelectedObject = b end end
card:GetPropertyChangedSignal("Visible"):Connect(function()
	if card.Visible then reach(nextB) elseif GuiService.SelectedObject == nextB then GuiService.SelectedObject = nil end
end)
-- turns to the next page. false: that was the last one
local function turn(): boolean
	if #pages == 0 then return false end
	local rest = pages
	local q = table.remove(rest, 1)
	say(q[1], #rest > 0 and "Next" or q[2])
	pages = rest
	return true
end
local function hush() showing = false pages = {} talkN += 1 end

-- THE TRAIL: a glowing line along the ground and an arrow over the place to go ---------------
local from, to, tip = Instance.new("Attachment"), Instance.new("Attachment"), Instance.new("Attachment")
from.Name, to.Name, tip.Name = "TrailFrom", "TrailTo", "TrailTip"
from.Parent, to.Parent, tip.Parent = workspace.Terrain, workspace.Terrain, workspace.Terrain
local beam = Instance.new("Beam")
beam.Attachment0, beam.Attachment1, beam.FaceCamera, beam.Width0, beam.Width1, beam.Enabled = from, to, true, 2, 3.4, false
beam.Color = ColorSequence.new(rgb(255, 190, 70), rgb(255, 140, 190))
beam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.15, 0.25), NumberSequenceKeypoint.new(1, 0.1) })
beam.LightEmission, beam.LightInfluence, beam.Parent = 0.8, 0, workspace.Terrain
local arrow = make("BillboardGui", { Size = UDim2.fromOffset(90, 104), AlwaysOnTop = true, MaxDistance = 4000, Enabled = false, ResetOnSpawn = false, Adornee = tip, Parent = player.PlayerGui })
local arrowArt = Kit.picture("arrow_marker", { Size = UDim2.fromOffset(66, 66), Position = UDim2.fromOffset(12, 0), Parent = arrow })
local arrowTag = Kit.picture("distance_tag", { AnchorPoint = V2(0.5, 0), Position = UDim2.fromOffset(45, 74), Size = UDim2.fromOffset(170, 32), Parent = arrow }, 0.55)
local arrowText = make("TextLabel", { Size = UDim2.fromScale(1, 1), Font = Kit.head, TextSize = 17, TextColor3 = col.gold, Outline = 1.5, Parent = arrowTag })
local dusk = false -- the lesson about building, on the first night
local goalAt: Vector3?, goalName = nil, ""
local function lead(at: Vector3?, name: string?) goalAt, goalName = at, name or "" end
RunService.Heartbeat:Connect(function()
	local r = root()
	local busy = Menus.open() ~= nil or Menus.talking() or Kit.night() and not (dusk and C.canBuild()) or Hud.busy or Day.placing()
	card.Visible = showing and not busy
	-- above the build tray while that is open
	local tray = Kit.gui:GetAttribute("Building") and Kit.gui:FindFirstChild("Build")
	local up = tray and (UIS.PreferredInput == Enum.PreferredInput.Touch and (tray.Size.Y.Offset + 6) * Kit.zoom() + 8 or tray.Size.Y.Offset + 48) or 112
	if card.Position.Y.Offset ~= -up then card.Position = U(0.5, 0, 1, -up) end
	if not r or not goalAt or Kit.night() and not (dusk and C.canBuild()) then beam.Enabled, arrow.Enabled = false, false return end
	local at = goalAt
	-- the farm has one way in and out, under the arch. The arena has four gates, and the one that makes the shortest way is used
	local hedge = flat(r.Position, Vector3.zero) < C.WallRadius - 4
	if C.inYard(r.Position) ~= C.inYard(at) and not (hedge and C.inYard(at)) then
		at = C.Yard.gate + Vector3.new(0, 0, C.inYard(r.Position) and 12 or -12)
	elseif hedge ~= (flat(at, Vector3.zero) < C.WallRadius) then
		local best, least = nil, 1e9
		for _, g in C.Gates do
			local way = flat(r.Position, g.dir * C.WallRadius) + flat(g.dir * C.WallRadius, goalAt)
			if way < least then best, least = g.dir, way end
		end
		at = best * (C.WallRadius + (hedge and 6 or -14)) + Vector3.new(0, C.Ground, 0)
	end
	local far = flat(r.Position, at)
	beam.Enabled, arrow.Enabled = far > 12, true
	local dir = (at - r.Position) * Vector3.new(1, 0, 1)
	local low = r.Position - Vector3.new(0, 2.4, 0)
	if dir.Magnitude > 1 then
		from.WorldPosition = low + dir.Unit * 2
		local e = low + dir.Unit * math.min(far, 60)
		to.WorldPosition = far <= 60 and Vector3.new(e.X, math.min(at.Y, low.Y + 4), e.Z) or e
	end
	tip.WorldPosition = Vector3.new(at.X, at.Y + 9, at.Z)
	arrowArt.Position = UDim2.fromOffset(12, math.sin(os.clock() * 5) * 6)
	arrowText.Text = goalName .. "  " .. math.floor(flat(r.Position, goalAt) / 3) .. "m"
end)

-- PICTURE CARDS: the shape of a day, and the ways to use one ------------------------------
local DAY = {
	{ name = "Farm", art = "pic_plant", color = col.leaf, text = "Plant seeds and water them. They grow overnight. Keep some of the harvest for turrets and sell the rest." },
	{ name = "Explore", art = "pic_explore", color = col.honey, text = "Ruined places all around hold a stash of loot, a letter and scrap. Visit the town too." },
	{ name = "Get ready", art = "pic_home", color = col.sky, text = "Build turrets in the arena from the crops you keep. At 9 PM everyone is taken there." },
	{ name = "Survive", art = "pic_turret", color = col.berry, text = "Keep the Heart Tree standing until dawn. Then you wake up back on the farm." },
}
local WAYS = {
	{ id = "explore", name = "Explore", art = "pic_explore", color = col.honey, text = "Eighteen ruined places wait outside. Every one has a stash, a note and trouble." },
	{ id = "sell", name = "Visit the town", art = "pic_sell", color = col.leaf, text = "Follow the road east. Mossbrook pays more for crops, and every shop does something different." },
}
-- Shows the cards and waits. Returns the id of the card picked, or "rest" for the button below them.
local function cards(headline: string, sub: string, list, rest: string, restColor: Color3, did): string
	local picked, stop = nil, nil
	did = did or {}
	local back = make("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = rgb(8, 8, 12), BackgroundTransparency = 0.35, AutoButtonColor = false, ZIndex = 28, Parent = Kit.gui })
	back:SetAttribute("Solid", true)
	make("TextLabel", { AnchorPoint = V2(0.5, 0), Position = U(0.5, 0, 0.5, -276), Size = UDim2.fromOffset(1000, 46), Font = Kit.head, TextSize = 38, Outline = 3, TextColor3 = col.gold, Text = headline, Parent = back })
	make("TextLabel", { AnchorPoint = V2(0.5, 0), Position = U(0.5, 0, 0.5, -230), Size = UDim2.fromOffset(1000, 28), TextSize = 20, Outline = 2, Text = sub, Parent = back })
	local event = Instance.new("BindableEvent")
	for i, w in list do
		local c = make("Frame", { AnchorPoint = V2(0.5, 0), Position = U(0.5, (i - (#list + 1) / 2) * 268, 0.5, -190), Size = UDim2.fromOffset(258, w.id and 366 or 322), BackgroundTransparency = 1, Parent = back })
		local s = make("UIScale", { Scale = 0.6, Parent = c })
		Kit.tween(s, 0.3 + i * 0.08, { Scale = 1 }, Enum.EasingStyle.Back)
		Kit.picture("tutorial_card", { Size = UDim2.fromScale(1, 1), Parent = c }, 0.6)
		local art = Kit.picture(w.art, { AnchorPoint = V2(0.5, 0), Position = U(0.5, 0, 0, 20), Size = UDim2.fromOffset(212, 159), Parent = c })
		make("UICorner", { CornerRadius = UDim.new(0, 6), Parent = art })
		if did[w.id or ""] then Kit.picture("ready_tick", { Position = UDim2.fromOffset(196, 14), Size = UDim2.fromOffset(44, 44), ZIndex = 3, Parent = c }) end
		make("TextLabel", { Position = UDim2.fromOffset(16, 184), Size = U(1, -32, 0, 30), Font = Kit.head, TextSize = 25, TextColor3 = w.color:Lerp(Color3.new(1, 1, 1), 0.3), Text = w.name, Parent = c })
		make("TextLabel", { Position = UDim2.fromOffset(24, 216), Size = U(1, -48, 0, 82), TextSize = 17, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, Text = w.text, Parent = c })
		if w.id then
			local b = Kit.button({ AnchorPoint = V2(0.5, 1), Position = U(0.5, 0, 1, -22), Size = UDim2.fromOffset(170, 46), Name = w.id, Parent = c }, w.color, did[w.id] and "Again" or "Show me", 19)
			b.Activated:Connect(function() picked = w.id event:Fire() end)
		end
	end
	local done = Kit.button({ AnchorPoint = V2(0.5, 0), Position = U(0.5, 0, 0.5, list[1].id and 192 or 152), Size = UDim2.fromOffset(300, 54), Name = "rest", Modal = true, Parent = back }, restColor, rest, 20)
	if not list[1].id then Kit.guide(done, "card_rest") end
	done.Activated:Connect(function() picked = "rest" event:Fire() end)
	stop = Kit.State:GetAttributeChangedSignal("Phase"):Connect(function() picked = "rest" event:Fire() end)
	Hud.busy = true
	Hud.cover(true)
	Kit.sound("coin", nil, 0.8)
	reach(back:FindFirstChild(list[1].id or "rest", true) or done)
	if not picked then event.Event:Wait() end
	stop:Disconnect()
	Hud.busy = false
	Hud.cover(false)
	back:Destroy()
	return picked
end

-- THE LESSON ----------------------------------------------------------------------------
-- FIELD is the middle of the four squares in the bottom right corner of the first field (seen on the map)
local CORNER = C.tilePos(1, C.Fields[1].cols, C.Fields[1].rows)
local FIELD, BIN, MARKET, MIXER = CORNER - Vector3.new(C.TileSize / 2, 0, C.TileSize / 2), Vector3.new(403, 5, -144), N.List.pell.home, Vector3.new(345, 5, -165)
local GATE, BOX, SHED = Vector3.new(105, 3, 8), Vector3.new(-80, 5, -80), Vector3.new(350, 6, -319)
local ARENA, WRECK, FUEL, STASH, RADIO = Vector3.new(215, 3, 24), Vector3.new(406, 5, 19), Vector3.new(660, 6, 340), Vector3.new(679, 8, 354), Vector3.new(-445, 8, 690)
local running, saves, finished = false, true, false
local again = false -- someone who knows the game asked for the whole lesson, the first night too
-- WHAT TO PRESS: aim says which button the arrow points at in this step, ground what is marked in the world.
-- Juniper's own Next button has no arrow (the owner's wish).
local aim, ground = nil, nil
Pointer.to(function() return running and not Hud.busy and aim and aim() or nil end)
Pointer.ground(function() return running and not Hud.busy and ground and ground() or nil end)
-- The four squares of the lesson: the bottom right corner of the first field, where the trail ends. Plots are always taken in the same order,
-- counted from that corner, so an arrow never moves to another square while its own still needs something.
local function rows(test, most: number): { BasePart }
	local all = {}
	for _, p in workspace.Farm.Plots:GetChildren() do if test(p) then table.insert(all, p) end end
	table.sort(all, function(a, b)
		local x, y = flat(a.Position, CORNER), flat(b.Position, CORNER)
		return if math.abs(x - y) > 0.01 then x < y else a.Name < b.Name
	end)
	return table.move(all, 1, math.min(#all, most), 1, {})
end
local function over4(plots: { BasePart }, up: number): { Vector3 }
	local at = {}
	for _, p in plots do table.insert(at, p.Position + Vector3.new(0, up, 0)) end
	return at
end
local function practice(): boolean return Kit.State:GetAttribute("Practice") == true end
local function count(what: string, base): number return (Hud.steps[what] or 0) - (base[what] or 0) end
local function over(): boolean
	if dusk then return skipped or not Kit.night() or Kit.fighting() end
	return skipped or Kit.night()
end
local function press()
	local hit = false
	local c = pressed.Event:Connect(function() if not turn() then hit = true end end)
	while not hit and not over() do task.wait(0.05) end
	c:Disconnect()
end
local function TOUCH(): boolean return UIS.PreferredInput == Enum.PreferredInput.Touch end
-- waits for test() while keeping the checklist fresh. A press on the card hides it, and skipping ends the lesson.
local function untilDone(list, test, where, marks): boolean
	aim, ground = where, marks
	local click = pressed.Event:Connect(function() if not turn() then hush() end end)
	while not over() do
		Hud.checklist(list())
		if test() then break end
		task.wait(0.15)
	end
	click:Disconnect()
	aim, ground = nil, nil
	if over() then return false end
	Hud.checklist(list())
	Kit.sound("coin", nil, 1.1)
	task.wait(0.7)
	return true
end
local function reach(n: number) if saves then task.spawn(Kit.call, "tutorial", n) end end

local function near(at: Vector3, r: number): boolean local p = root() return p ~= nil and flat(p.Position, at) < r end
-- crops waiting for water
local function thirsty(): number
	local n = 0
	for _, p in workspace.Farm.Plots:GetChildren() do if p:GetAttribute("Crop") and not p:GetAttribute("Wet") and not p:GetAttribute("Ripe") then n += 1 end end
	return n
end
-- nothing growing and no seeds left: there is no harvest to wait for
local function barren(): boolean
	for _, p in workspace.Farm.Plots:GetChildren() do if p:GetAttribute("Crop") then return false end end
	for _, id in C.CropOrder do if Kit.count("seed_" .. id) > 0 then return false end end
	return true
end
local function opened(id: string): boolean return Kit.profile ~= nil and Kit.profile.chests ~= nil and Kit.profile.chests[id] == true end

-- A trip to a ruined place and its stash. Returns false when the lesson was ended.
local function trip(id: string, name: string, place: Vector3, stash: Vector3): boolean
	local before = opened(id)
	return untilDone(function()
		local there = near(place, 70)
		lead(there and stash or place, there and "Stash" or name)
		return { "Explore the ruins", { "Travel to " .. name, there or opened(id) and not before }, { before and "You already emptied its stash" or "Open the survivor's stash", opened(id) } }
	end, function() return before and near(place, 40) or not before and opened(id) end)
end

local function lesson(at: number)
	local begun = table.clone(Hud.steps) -- the first crops can ripen while others are still being watered, and those harvests count too
	-- 1: the shape of a day, hello, and the walk to the field
	if at < 1 then
		part(1)
		Hud.checklist({ "Getting started", { "Meet Juniper", false } })
		cards("Farm by day. Survive by night.", "This is how every day goes.", DAY, "Next", col.leaf)
		if over() then return end
		say({ "You made it! I'm Juniper, and this is our farm.", "See the pink tree over the hedge? That is the Heart Tree, the last one alive. By night the dead come for it, and we protect it.", "First, let's plant something. Follow the glowing trail to the field. " .. (UIS.PreferredInput == Enum.PreferredInput.Touch and "Tap the running figure to sprint, and tap it again to walk." or UIS.PreferredInput == Enum.PreferredInput.Gamepad and "Sprint to get there faster." or "Hold Left Shift to run.") })
		lead(FIELD, "Field")
		if not untilDone(function() return { "Getting started", { "Meet Juniper", true }, { TOUCH() and "Tap the running figure to sprint" or "Hold Left Shift to run", Kit.sprinting() or near(FIELD, 40) }, { "Walk to the field", near(FIELD, 16) } } end, function() return near(FIELD, 16) or count("till", {}) > 0 end) then return end
		reach(1)
	end
	-- 2: dig and plant, then water
	if at < 2 then
		part(2)
		local base = table.clone(Hud.steps)
		Hud.pick("carrot")
		say(TOUCH() and "Tap a square under an arrow to dig it, then tap it again to plant a carrot. Do all four!" or "Click a square under an arrow to dig it, then click it again to plant a carrot. Do all four!")
		local four = rows(function(p) return not p:GetAttribute("Crop") end, 4)
		if not untilDone(function()
			lead(not near(FIELD, 50) and FIELD or nil, "Field")
			local a, b = count("till", base), count("plant", base)
			return { "Plant your first crops", { "Dig 4 patches of soil  " .. math.min(a, 4) .. "/4", a >= 4 }, { "Plant 4 seeds  " .. math.min(b, 4) .. "/4", b >= 4 } }
		end, function() return count("plant", base) >= 4 or barren() end, nil, function()
			-- each square keeps its arrow until it is planted
			local left = {}
			for _, p in four do if not p:GetAttribute("Crop") then table.insert(left, p) end end
			return over4(left, 1.2)
		end) then return end
		say(TOUCH() and "A blue drop means a crop is thirsty. Tap the drop and it is watered for the whole day. You can also drag your finger from crop to crop." or UIS.PreferredInput == Enum.PreferredInput.Gamepad and "A blue drop means a crop is thirsty. Aim at it and press once, and it is watered for the whole day." or "A blue drop means a crop is thirsty. Click the drop and it is watered for the whole day. Hold the button to do a whole row.")
		if not untilDone(function()
			lead(not near(FIELD, 50) and FIELD or nil, "Field")
			local dry = thirsty()
			return { "Water your crops", { dry > 0 and (TOUCH() and "Tap the blue drops  " or "Click the blue drops  ") .. dry .. " left" or "Water the thirsty crops", dry == 0 } }
		end, function() return thirsty() == 0 end, nil, function() return over4(rows(function(p) return p:GetAttribute("Crop") and not p:GetAttribute("Wet") and not p:GetAttribute("Ripe") end, 4), 5.2) end) then return end
		reach(2)
	end
	-- 3: harvest, and why not to sell everything
	if at < 5 then
		part(3)
		local base, since = begun, os.clock()
		say(not saves and "Your crops need a night or more. A green tick over a crop means it is ripe. " .. (TOUCH() and "Tap" or "Click") .. " it to harvest." or "Look at them go! These first ones are in a hurry. A green tick over a crop means it is ripe. " .. (TOUCH() and "Tap" or "Click") .. " it to harvest.")
		if not untilDone(function()
			lead(not near(FIELD, 50) and FIELD or nil, "Field")
			local b, dry = count("harvest", base), thirsty()
			return { "Your first harvest", { dry > 0 and b < 4 and "Water the dry crops  " .. dry .. " left" or "Crops are watered", dry == 0 or b >= 4 }, { "Harvest 4 crops  " .. math.min(b, 4) .. "/4", b >= 4 } }
		end, function() return count("harvest", base) >= 4 or barren() or not saves and os.clock() - since > 9 end, nil, function()
			local ripe = rows(function(p) return p:GetAttribute("Ripe") end, 4)
			if #ripe > 0 then return over4(ripe, 6.4) end
			return over4(rows(function(p) return p:GetAttribute("Crop") and not p:GetAttribute("Wet") end, 4), 5.2)
		end) then return end
		reach(5)
	end
	if at < 6 then
		lead(nil)
		Hud.checklist({ "Before nightfall", { "Listen to Juniper", false } })
		if not saves then
			say({ "Don't sell every crop! Turrets are built from crops, and the dead come at 9 PM.", "Regular turrets need one crop and are built right in the arena. The cauldron mixes two crops into a stronger one.", "Build in the arena at any time, except during a wave. At 9 PM everyone is taken there. Press Ready to start the first wave. Good luck out there!" }, "Got it")
			press()
			finished = true
			return
		end
		say({ "Don't sell these! Turrets are built from crops, and the dead come at 9 PM. Keep some every day.", "Here are a few cabbages and a jar of Essence for tonight. From tomorrow, crops grow overnight if you watered them.", "Now let me show you where we fight. Follow the trail through the arch to the arena." })
		if not untilDone(function()
			lead(ARENA, "Arena")
			return { "Before nightfall", { "Walk to the arena", root() ~= nil and C.inArena(root().Position) } }
		end, function() return root() ~= nil and C.inArena(root().Position) end) then return end
		-- the first spin of the mystery box is free
		if Kit.profile and not Kit.profile.boxed then
			local spins = table.clone(Hud.steps)
			say({ "This is the arena, and that is the Heart Tree. If it dies, the run is over.", "See the big box on the other side? The mystery box holds new weapons. Your first spin is free!", "Later spins cost coins, and the sign shows their real odds. Go and try it!" })
			local since = nil
			if not untilDone(function()
				lead(BOX, "Mystery box")
				local spun = Kit.profile.boxed == true
				return { "A new weapon", { "Walk to the mystery box", near(BOX, 14) or spun }, { TOUCH() and "Hold the button to spin it" or "Hold E to spin it", spun }, { "Press Equip it on the card", count("box", spins) > 0 } }
			end, function()
				if Kit.profile.boxed then since = since or os.clock() end
				return count("box", spins) > 0 or since ~= nil and os.clock() - since > 40
			end, function() return "box_equip" end) then return end
			lead(nil)
			while Hud.newsUp and not over() do task.wait(0.2) end
		end
		lead(nil)
		Hud.checklist({ "Before nightfall", { "Tell Juniper you are ready", false } })
		say({ "Your weapons are your backup. Aim for the head: headshots do about double damage, and aiming makes your shots go straight.", "But turrets do most of the work, and we build those now. " .. (practice() and "Let's do a practice night first. It doesn't count, and the tree can't die. Ready?" or "Ready for your first night?") }, "I'm ready")
		press()
		if over() then return end
		hush()
		Hud.checklist(nil)
		reach(6)
		return -- the night has its own lesson, and the rest follows in the morning
	end
	if practice() then return end -- the practice night comes first
	-- 5: the second day. Selling, and then the choice is theirs
	part(5)
	lead(nil)
	if #Menus.goods() > 0 then
		local base = table.clone(Hud.steps)
		say({ (Kit.State:GetAttribute("Day") or 1) < 2 and "Well done! That was only practice. From tonight it counts: if the Heart Tree dies, the run is over." or "You made it through your first night! The Heart Tree heals a little every night you survive.", "Now some money. Crops sell at the shipping bin beside the field. Sell a few, but keep some for tonight's turrets." })
		if not untilDone(function()
			lead(Menus.open() == nil and BIN or nil, "Sell here")
			return { "Sell some crops", { "Walk to the shipping bin", near(BIN, 14) or count("sell", base) > 0 }, { "Sell at least one crop", count("sell", base) > 0 } }
		end, function() return count("sell", base) > 0 or #Menus.goods() == 0 end, function() return "sell" end) then return end
		Hud.sold = true
	end
	-- the shed: what scrap is for
	if saves and at < C.Tutorial.Shed then
		local base = table.clone(Hud.steps)
		reach(C.Tutorial.Shed)
		say({ "One more thing on the farm: the shed. Here is some scrap. You strip it from old wrecks, and zombies drop it too.", "Scrap pays for upgrades in the workshop inside: stronger gates, stronger turrets, crops that water themselves and more ammo. Go and buy your first one!" })
		local had = false
		local done = function()
			for _, id in C.ShedOrder do if (Kit.State:GetAttribute("Shed_" .. id) or 0) > 0 then return true end end
			had = had or Kit.count("scrap") >= 8
			return count("shed", base) > 0 or had and Kit.count("scrap") < 8 -- sold instead: that is fine too
		end
		if not untilDone(function()
			lead(Menus.open() == nil and SHED or nil, "Workshop")
			return { "The workshop", { "Walk to the shed", near(SHED, 16) or done() }, { "Buy an upgrade with scrap", done() } }
		end, done, function() return Menus.open() == "shed" and "shed" or Menus.open() and "menu_close" or nil end) then return end
		aim = function() return Menus.open() and "menu_close" or nil end
		while Menus.open() and not over() do task.wait(0.2) end
		aim = nil
	end
	hush()
	local did = {}
	while not over() do
		hush()
		lead(nil)
		-- let them finish shopping or placing first
		while (Menus.open() or Menus.talking()) and not over() do task.wait(0.2) end
		if over() then break end
		Day.stop()
		local any = next(did) ~= nil
		local way = cards(any and "What next?" or "The day is yours", any and "Try the other way, or go on by yourself." or "Pick one to try first. You can do both, every day.", WAYS, any and "Got it" or "I'll work it out myself", any and col.leaf or col.wood, did)
		if way == "rest" or over() then break end
		local base = table.clone(Hud.steps)
		local ok
		if way == "explore" then
			local scrap, beside = Kit.count("scrap"), 0
			say({ "The ruins hold treasure, seeds, scrap and jars of Essence. Look for anything that glitters and search it.", "Go out under the arch and strip the old wreck on the road first. Scrap pays for upgrades in the workshop." })
			ok = untilDone(function()
				lead(WRECK, "Wreck")
				return { "Explore the ruins", { "Walk out under the arch", root() ~= nil and not C.inYard(root().Position) }, { "Strip a wreck for scrap", Kit.count("scrap") > scrap } }
			end, function()
				-- a friend may have stripped it already
				beside = near(WRECK, 16) and beside + 0.15 or beside
				return Kit.count("scrap") > scrap or beside > 12 or near(FUEL, 70)
			end)
			if ok then
				say("Follow the trail to Last Stop Fuel and open the stash. Zombies roam the ruins even by day. " .. (TOUCH() and "Tap Weapon to draw your gun." or UIS.PreferredInput == Enum.PreferredInput.Gamepad and "Draw your weapon before you enter." or "Press G to draw your weapon."))
				ok = trip("SiteFuel", "Last Stop Fuel", FUEL, STASH)
			end
			if ok then
				say({ "That's exploring! There are eighteen places like this, and farther ones hold better loot. Press M to see them all on the map.", "You don't have to hurry home either. At 9 PM everyone is taken to the arena, wherever they are." })
				press()
			end
		else
			say("Take the east road to Mossbrook. The market pays a quarter more than the bin beside the field.")
			lead(MARKET, "Market")
			ok = untilDone(function() return { "Visit Mossbrook", { "Follow the road to Mossbrook", near(MARKET, 60) } } end, function() return near(MARKET, 60) end)
			if ok then
				local function met(id) return count("talk_" .. id, base) > 0 end
				say({ "The sign over each stand shows what it does. Marla sells seeds, and Bram makes your weapons hit harder.", "Say hello each day and bring gifts they like, and their prices drop. Talk to someone!" })
				ok = untilDone(function()
					local me, best, name = root(), nil, nil
					local rows, any = { "Meet the town" }, false
					for _, id in N.Order do
						local d = N.List[id]
						if met(id) then any = true end
						local at = workspace.Npcs:FindFirstChild(id)
						at = at and at.Position or d.home
						if me and not met(id) and (not best or flat(me.Position, at) < flat(me.Position, best)) then best, name = at, d.name end
					end
					table.insert(rows, { "Talk to someone who lives here", any })
					lead(best, name)
					return rows
				end, function() for _, id in N.Order do if met(id) then return not Menus.talking() and Menus.open() == nil end end return false end)
				lead(nil)
			end
		end
		if not ok then return end
		did[way] = true
	end
	if over() then return end
	part(6)
	lead(nil)
	Hud.checklist({ "Good luck", { "Listen to Juniper", false } })
	finished = true
	say({ "One last thing. Done with a day? Sleep in the bed in your house to go straight to nightfall. The earlier you sleep, the bigger the bonus. Water your crops first!", saves and "Here is a crate and 100 coins to start you off. Open Crates to see what you got. I'll be right here by the plaza if you need a tip. Good luck!" or "I'll be right here by the plaza if you need a tip. Good luck out there!" }, "Got it")
	press()
end

-- THE FIRST NIGHT: mixing, placing and pressing Ready, while there is time to build
local function firstNight()
	local p = Kit.profile
	if not p or not again and (not C.learning(p) or p.tutorial >= C.Tutorial.Built) then return end
	local replay = again
	again = false
	while running do task.wait(0.1) end
	task.wait(4.5) -- the screen fades and the banner is up
	if not Kit.night() or Kit.fighting() then return end
	running, skipped, saves, dusk = true, false, not replay, true
	skipB.Visible = replay or RunService:IsStudio()
	part(4)
	local start = table.clone(Hud.steps)
	local function mixed(): boolean
		for id, n in Kit.profile.items do if n > 0 and id:match("^mix_") then return true end end
		return false
	end
	-- can some pair of crops be mixed with what the player has?
	local function able(): boolean
		for _, a in C.CropOrder do
			for _, b in C.CropOrder do
				if a ~= b then
					local x, y, coins = C.mixCost(a, b)
					if Kit.count(a) >= x and Kit.count(b) >= y and Kit.profile.coins >= coins then return true end
				end
			end
		end
		return false
	end
	-- a turret in hand: the button that puts it down, once a spot is chosen
	local function putDown() return Day.ready() and "place_it" or nil end
	-- a circle on the ground shows a good spot near the gate. It stays there until something stands on it
	local function circle()
		for _, z in { 32, -32, 46, -46, 60, -60 } do -- clear of the lamps along the road
			local at = Vector3.new(126, C.Ground + 0.6, z)
			local free = C.canPlace(at)
			for _, m in workspace.Turrets:GetChildren() do free = free and flat(m:GetPivot().Position, at) > C.TurretSpacing + 1 end
			if free then return { circle = at } end
		end
		return nil
	end
	-- first a regular turret, straight from the list
	local plain = Kit.count("carrot") >= C.Turrets.carrot.need and Kit.profile.coins >= C.Turrets.carrot.coins
	if plain and count("place_turret", start) == 0 then
		say({ "It's time to build! Tonight they come through the east gate, so follow the trail there. The marks under the compass always show which gates to guard.", "Regular turrets are built from one crop. " .. (TOUCH() and "Pick the Carrot Turret at the bottom of the screen, drag it into the glowing circle and press Place it." or "Pick the Carrot Turret at the bottom of the screen, click inside the glowing circle, then press E.") })
		untilDone(function()
			local done = count("place_turret", start) > 0
			local there = near(GATE, 45) or done
			lead(not there and GATE or nil, "East gate")
			return { "Build your first turret", { "Walk to the east gate", there }, { "Pick a turret at the bottom", Day.placing() or done }, { "Place it in the glowing circle", done } }
		end, function() return count("place_turret", start) > 0 end, function()
			if Day.placing() then return putDown() end
			return near(GATE, 45) and (Menus.open() and "menu_close" or { "turret_carrot", "side_build" }) or nil
		end, circle)
		lead(nil)
		if count("place_turret", start) > 0 then reach(C.Tutorial.Built) end
	end
	local before = count("place_turret", start)
	if not over() and able() and not mixed() then
		say({ "Now a stronger one! The cauldron mixes two different crops. The first is the body, which gives a bonus. The second is the gun, which decides how it attacks.", "Press Mix, then pick a cabbage body and a carrot gun. If you add an Essence, it gets one more ability." })
		untilDone(function() return { "Mix a turret", { (TOUCH() and "Tap" or "Press") .. " Mix, at the end of the tray", Menus.open() == "mix" or count("mix", start) > 0 }, { "Pick a body and a gun, then mix", count("mix", start) > 0 } } end, function() return count("mix", start) > 0 or not able() end, function()
			local page = Menus.open()
			if page == "mix" then return { "mix_go", "mix_body", "mix_gun", "tab_crops" } end
			return page and "menu_close" or { "mix_crops", "side_build" }
		end)
		aim = function() return Menus.open() and { "place_now", "menu_close" } or nil end
		while Menus.open() and not over() do task.wait(0.2) end
		aim = nil -- let them read what they made
	end
	if not over() and mixed() then
		say("Mixed turrets come first in the build tray. Place this one in the glowing circle too.")
		untilDone(function()
			local done = count("place_turret", start) > before
			return { "Place your mixed turret", { "Pick it at the bottom", Day.placing() or done }, { "Place it in the glowing circle", done } }
		end, function() return count("place_turret", start) > before or not mixed() end, function()
			if Day.placing() then return putDown() end
			return Menus.open() and "menu_close" or { "turret_mixed", "side_build" }
		end, circle)
	end
	if count("place_turret", start) > 0 then reach(C.Tutorial.Built) end
	if not over() then
		Hud.checklist({ "Get ready", { "Your turrets are on guard", count("place_turret", start) > 0 }, { "Build more, or press Ready", false } })
		say({ "Zombies never attack turrets. They want you and the tree.", "In a wave you fight in first person. " .. (TOUCH() and "Your gun fires by itself when you point at a zombie, so aim for the head. Hold the button at a broken gate to repair it." or "Aim for the head, and hold the right mouse button to shoot straighter. Hold E at a broken gate to repair it."), "Kills fill the Heart Tree with light. When it is full, hold E at the tree to release a Sunburst that burns every zombie.", "After each wave you get time to build again, and you can build by day too. Press Ready when you want to start!" })
		press()
		hush()
		aim = function() return not Day.placing() and not Menus.open() and not player:GetAttribute("Ready") and "ready" or nil end
		while not over() do task.wait(0.2) end
		aim = nil
	end
	hush()
	Hud.checklist(nil)
	dusk, running = false, false
end
Kit.State:GetAttributeChangedSignal("Phase"):Connect(function() if Kit.night() and not Kit.hub() then firstNight() end end)

-- (finished is set by the last page of the lesson)
local function run(at: number)
	if running then return end
	running, skipped, finished = true, false, false
	-- the first time through can't be skipped. Studio can, to test the rest of the game
	skipB.Visible = not saves or RunService:IsStudio()
	lesson(at)
	running = false
	hush()
	lead(nil)
	Hud.checklist(nil)
	-- nightfall in the middle of it, or the wait for the first night: it goes on the next morning
	if skipped then again = false end
	if not finished and not skipped then return end
	reach(C.Tutorial.Done)
	if saves and not Kit.night() then Hud.banner(skipped and "Good luck" or "You're ready", "The day is yours. At " .. C.clock(C.DuskHour) .. " you are taken to the arena", col.gold, 3.4) end
end
-- From the Quests menu, for anyone who wants it again. Gives nothing and saves nothing.
function Menus.guide(all: boolean?)
	if running or Kit.night() then return end
	saves = false
	again = all == true
	task.spawn(run, 0)
end

-- Juniper calls out a tip whenever someone comes near, never the same one twice in a row
task.spawn(function()
	local bubble, text, root, last
	local nextAt, away = 0, true
	local bag = {}
	while true do
		task.wait(0.4)
		if not root or not root.Parent then root = workspace.Npcs:FindFirstChild("juniper") end
		local me = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		local d = root and me and (me.Position - root.Position).Magnitude or 1e9
		local quiet = running or Kit.night() or Menus.open() ~= nil or Menus.talking() or Kit.hub()
		if d > 40 then away = true end
		if bubble and bubble.Enabled and (quiet or d > 34 or os.clock() > nextAt - 14) then bubble.Enabled = false end
		if not quiet and d < 24 and (away or os.clock() > nextAt) and os.clock() > nextAt - 10 then
			away, nextAt = false, os.clock() + 24
			if #bag == 0 then
				bag = table.clone(N.Tips)
				for i = #bag, 2, -1 do local j = math.random(i) bag[i], bag[j] = bag[j], bag[i] end
				if bag[#bag] == last then bag[1], bag[#bag] = bag[#bag], bag[1] end
			end
			last = table.remove(bag)
			if not bubble then
				bubble = make("BillboardGui", { Size = UDim2.fromOffset(340, 116), StudsOffsetWorldSpace = Vector3.new(0, 8.6, 0), SizeOffset = V2(0, 0.5), AlwaysOnTop = true, MaxDistance = 60, ResetOnSpawn = false, Parent = player.PlayerGui })
				local plate = make("Frame", { AnchorPoint = V2(0.5, 1), Position = UDim2.fromScale(0.5, 1), Size = UDim2.new(1, -8, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = col.note, Round = 14, Line = col.gold, Parent = bubble })
				make("UIPadding", { PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14), PaddingTop = UDim.new(0, 9), PaddingBottom = UDim.new(0, 10), Parent = plate })
				text = make("TextLabel", { Size = U(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true, TextSize = 18, TextColor3 = col.pen, Parent = plate })
				make("UIScale", { Name = "Pop", Parent = plate })
			end
			bubble.Adornee, text.Text, bubble.Enabled = root, Kit.say(last), true
			local pop = text.Parent.Pop
			pop.Scale = 0.3
			Kit.tween(pop, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
			Kit.sound("pop", root.Position, 0.9)
		end
	end
end)

-- The morning after the first night
function I.dawn()
	task.delay(6, function()
		local p = Kit.profile
		if p and saves and not running and C.learning(p) then task.spawn(run, p.tutorial or 0) return end
		if not p or p.nights ~= 1 or I.told then return end
		I.told = true
		say({ "You did it! You are back on the farm until dark. Nights earn crates: open them in your inventory.", "Quests, in the Menu, shows your next job. Elder Sorrel in Mossbrook, down the east road, has a story for you. And if you need a tip, ask me here by the plaza." })
		repeat pressed.Event:Wait() until not turn()
		hush()
	end)
end

function I.title(view)
	local ok, err = pcall(title, view)
	if not ok then -- never leave someone stuck on the title screen
		warn("Title screen:", err)
		if player.PlayerGui:FindFirstChild("Title") then player.PlayerGui.Title:Destroy() end
		Kit.gui.Enabled = true
		workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
		Kit.call("play")
	end
end
-- On the farm: the lesson for new players, or a welcome
function I.farm()
	while not Kit.profile do task.wait(0.1) end
	while not Kit.call("play") do task.wait(0.5) end
	if Kit.night() then return end
	if C.learning(Kit.profile) then
		task.wait(1)
		run(Kit.profile.tutorial or 0)
	else
		Hud.banner("Welcome back", "Day " .. Kit.State:GetAttribute("Day"), col.gold, 3)
		-- a new run: the lesson is there for anyone who wants it again
		if Kit.State:GetAttribute("Day") == 1 then
			task.wait(3)
			if not Kit.night() and not running and not Menus.open() then Menus.lesson() end
		end
	end
end
return I
