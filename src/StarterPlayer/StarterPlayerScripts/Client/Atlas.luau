-- The map (M): the whole world from above, every place in it, and where everyone is. Any place can be tracked on the compass.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local C = require(RS.Shared.Config)
local P = require(RS.Shared.Places)
local E = require(RS.Shared.Events)
local Scav = require(RS.Shared.Scav)
local Q = require(RS.Shared.Quests)
local Kit = require(script.Parent.Kit)
local Hud = require(script.Parent.Hud)
local Menus = require(script.Parent.Menus)
local make, col, rgb = Kit.make, Kit.color, Color3.fromRGB
local V2, U, px = Vector2.new, UDim2.new, UDim2.fromOffset
local LEFT, RIGHT, CENTER = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right, Enum.TextXAlignment.Center

local A = { pin = nil } -- pin: the place being tracked, { id, name, x, z }
local HALF, SIDE, MOST = P.Map.size, 584, 4
local zoom, mid = 1, V2(0.5, 0.5) -- mid: the point of the map in the middle of the window, 0 to 1
local chosen = nil
local sheet, view, people, marks, side, rows = nil, nil, {}, {}, nil, {}

-- EVERY PLACE ----------------------------------------------------------------------------
local all, byId = {}, {}
for _, m in P.Map.marks do table.insert(all, table.clone(m)) end
for _, q in P.Points do table.insert(all, { id = q.id, name = q.name, sub = q.sub, icon = "icon_pin", x = q.x, z = q.z, danger = q.danger, chest = q.chest, note = Q.Notes[q.id] ~= nil }) end
for _, m in all do
	byId[m.id] = m
	for _, l in C.Lairs do if math.abs(l.x - m.x) < 130 and math.abs(l.z - m.z) < 130 then m.boss = C.Zombies[l.kind] end end
end
local RISK = { rgb(150, 214, 110), rgb(255, 181, 46), rgb(242, 96, 80) }
-- an event this player has taken everything from
local function finished(q): boolean
	local keys = q.kind and E.Keys[q.kind]
	local evt = Kit.profile and Kit.profile.evt
	if not keys or not evt or evt.id ~= Kit.State:GetAttribute("EventId") then return false end
	for _, k in keys do if not evt.got[k] then return false end end
	return true
end
-- today's event and what else the server marks (State.Marks). They come and go, and some of them move
local function refreshLive()
	for i = #all, 1, -1 do if all[i].live then byId[all[i].id] = nil table.remove(all, i) end end
	local ok, list = pcall(game:GetService("HttpService").JSONDecode, game:GetService("HttpService"), Kit.State:GetAttribute("Marks") or "[]")
	for _, q in ok and list or {} do
		local m = { id = q.id, name = q.name, sub = q.sub, x = q.x, z = q.z, glyph = q.icon, tone = Color3.fromHex(q.color), icon = "icon_target", live = true, kind = q.kind }
		if finished(q) then continue end
		table.insert(all, m)
		byId[m.id] = m
	end
	if A.pin and A.pin.live then
		local m = byId[A.pin.id]
		if m then A.pin.name, A.pin.x, A.pin.z = m.name, m.x, m.z else A.pin = nil end
	end
end
function A.find(id: string) return byId[id] end
function A.live()
	local m = all[#all]
	if m.live and finished(m) then refreshLive() m = all[#all] end -- also lets go of it when it was tracked
	return m.live and m or nil
end
local function face(m, props)
	if m.glyph then
		props.ImageColor3 = nil
		props.Text, props.TextScaled = m.glyph, true
		return make("TextLabel", props)
	end
	return Kit.picture(m.danger and "icon_skull" or m.icon, props)
end
local function tint(m): Color3 if m.tone then return m.tone end return m.danger and RISK[m.danger] or col.gold end

local function root(): BasePart? return Kit.player.Character and Kit.player.Character:FindFirstChild("HumanoidRootPart") end
local function spot(x: number, z: number): (number, number) return (x + HALF) / HALF / 2, (z + HALF) / HALF / 2 end
local WAYS = { "north", "northeast", "east", "southeast", "south", "southwest", "west", "northwest" }
-- how far away a place is, and which way
local function away(m): (number, string)
	local r = root()
	if not r then return 0, "" end
	local dx, dz = m.x - r.Position.X, m.z - r.Position.Z
	return math.sqrt(dx * dx + dz * dz), WAYS[math.floor(math.deg(math.atan2(dx, -dz)) / 45 + 0.5) % 8 + 1]
end
function A.track(m)
	if not m or A.pin and A.pin.id == m.id then A.pin = nil else A.pin = { id = m.id, name = m.name, x = m.x, z = m.z, live = m.live } end
	Kit.sound("click")
end

local function lay()
	local half = 0.5 / zoom
	mid = V2(math.clamp(mid.X, half, 1 - half), math.clamp(mid.Y, half, 1 - half))
	local s = SIDE * zoom
	sheet.Size, sheet.Position = px(s, s), px(SIDE / 2 - mid.X * s, SIDE / 2 - mid.Y * s)
	for _, b in marks do b.label.TextSize = b.m.icon ~= "icon_pin" and 16 or (zoom >= 1.4 or b.over) and 15 or UIS.PreferredInput == Enum.PreferredInput.Touch and 15 or 12 end
end
-- keeps the point under the pointer where it is
local function magnify(by: number, at: Vector2?)
	local old = zoom
	zoom = math.clamp(zoom * by, 1, MOST)
	if at then
		local off = (at - view.AbsolutePosition) / view.AbsoluteSize - V2(0.5, 0.5)
		mid += off / old - off / zoom
	end
	lay()
end

local function words(parent, text, x, y, w, h, size, color, align, plain)
	return make("TextLabel", { Position = px(x, y), Size = px(w, h), Font = not plain and Kit.head or nil, Text = text, TextSize = size, TextColor3 = color or col.text, TextXAlignment = align or LEFT, TextWrapped = true, Outline = not plain and 1.5 or nil, ZIndex = 4, Parent = parent })
end
local function chip(x, y, w, art, text, color)
	local b = make("Frame", { Position = px(x, y), Size = px(w, 28), BackgroundColor3 = col.slot, Round = 14, ZIndex = 3, Parent = side })
	Kit.picture(art, { Position = px(6, 4), Size = px(20, 20), ZIndex = 4, Parent = b })
	words(b, text, 31, 0, w - 36, 27, 15, color)
end
local function detail()
	side:ClearAllChildren()
	Kit.picture("choice_card", { Size = UDim2.fromScale(1, 1), Parent = side }, 0.5)
	local m = byId[chosen]
	if not m then
		words(side, "Pick a place", 20, 26, 400, 34, 26, col.gold, CENTER)
		words(side, Kit.say("Click") .. " any mark on the map, or a name below. Track it and the compass shows you the way.", 40, 66, 360, 60, 18, col.text, CENTER, true)
		return
	end
	Kit.picture("portrait_frame", { Position = px(14, 14), Size = px(66, 66), ZIndex = 2, Parent = side })
	if m.glyph then face(m, { Position = px(27, 27), Size = px(40, 40), ZIndex = 3, Parent = side }) else Kit.picture(m.icon, { Position = px(27, 27), Size = px(40, 40), ZIndex = 3, Parent = side }) end
	words(side, m.name, 92, 14, 334, 30, 25, tint(m))
	words(side, m.sub, 92, 44, 334, 42, 17, col.text, LEFT, true).TextYAlignment = Enum.TextYAlignment.Top
	local far, way = away(m)
	local p = Kit.profile
	chip(16, 94, 200, "icon_signpost", far < 60 and "You are here" or string.format("%d m %s", far / 3, way), col.text)
	if m.danger then
		chip(224, 94, 200, "icon_skull", ({ "Low danger", "Dangerous", "Very dangerous" })[m.danger], tint(m))
		local got = p and p.chests[m.chest]
		chip(16, 128, 200, got and "icon_check" or "icon_key", got and "Stash emptied" or "Stash not found yet", got and col.good or col.gold)
		if m.note then
			local read = p and p.notes[m.id]
			chip(224, 128, 200, read and "icon_check" or "icon_story", read and "Note found" or "A note is hidden here", read and col.good or col.gold)
		end
	end
	local list = m.danger and Scav.list(m.id) or {}
	if #list > 0 then
		-- how much is left to search today, and what kind of things
		local full, goods, seen = 0, {}, {}
		for _, q in list do
			if Scav.wait(p, q.key) == 0 then full += 1 end
			local g = Scav.Goods[Scav.Kinds[q.kind].loot]
			if g then seen[g] = (seen[g] or 0) + 1 if seen[g] == 1 then table.insert(goods, g) end end
		end
		table.sort(goods, function(a, b) if seen[a] ~= seen[b] then return seen[a] > seen[b] end return a < b end)
		chip(16, 162, 200, full > 0 and "icon_scrap" or "icon_check", full > 0 and full .. " of " .. #list .. " left to search" or "All searched for now", full > 0 and col.gold or col.good)
		local crop = Scav.Crops[m.id]
		if crop then table.insert(goods, 1, C.Crops[crop[1]].name:lower()) end -- what still grows or lies there
		local what = table.concat(goods, ", ", 1, math.min(3, #goods))
		chip(224, 162, 200, "icon_bag", what:sub(1, 1):upper() .. what:sub(2), col.text)
		local room = Scav.Puzzles[m.id]
		if room then
			local open = Kit.State:GetAttribute("Solved_" .. m.id)
			chip(16, 196, 200, open and "icon_check" or "icon_key", room.name .. (open and " is open" or " is locked"), open and col.good or col.gold)
		end
	end
	if m.boss then chip(m.danger and 224 or 224, m.danger and 196 or 94, 200, "icon_skull", m.boss.name .. (m.danger and " walks here" or ""), m.boss.tint) end
	local on = A.pin ~= nil and A.pin.id == m.id
	local b = Kit.button({ Position = px(122, m.danger and 230 or 160), Size = px(196, 40), ZIndex = 5, Parent = side }, on and col.wood or col.leaf, on and "Stop tracking" or "Track it", 19)
	b.Activated:Connect(function() A.track(m) detail() A.pins() end)
end
function A.pins()
	for _, b in marks do b.flag.Visible = A.pin ~= nil and A.pin.id == b.m.id end
	for id, r in rows do r.on.Visible = id == chosen r.flag.Visible = A.pin ~= nil and A.pin.id == id end
end
local function choose(id: string, go: boolean?)
	chosen = id
	Kit.sound("click")
	if go then
		zoom = math.max(zoom, 2)
		mid = V2(spot(byId[id].x, byId[id].z))
	end
	lay()
	detail()
	A.pins()
end

local function person(plr)
	local me = plr == Kit.player
	local f = make("Frame", { AnchorPoint = V2(0.5, 0.5), Size = px(40, 40), BackgroundTransparency = 1, ZIndex = me and 9 or 8, Parent = sheet })
	local ring = make("Frame", { AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = px(20, 20), BackgroundTransparency = 1, Round = 40, Line = me and rgb(90, 220, 255) or col.good, Parent = f })
	-- an arrowhead that points the way they face
	local turn = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 2, Parent = f })
	for i, q in { { "\u{25B2}", 30, rgb(16, 22, 30) }, { "\u{25B2}", 22, me and rgb(90, 220, 255) or col.good } } do
		make("TextLabel", { AnchorPoint = V2(0.5, 0.5), Position = U(0.5, 0, 0.5, i == 1 and -1 or 0), Size = px(40, 40), Text = q[1], TextSize = q[2], TextColor3 = q[3], ZIndex = i + 1, Parent = turn })
	end
	make("TextLabel", { AnchorPoint = V2(0.5, 0), Position = U(0.5, 0, 0, -10), Size = px(140, 16), Font = Kit.head, TextSize = 14, Text = me and "You" or plr.DisplayName, TextColor3 = me and rgb(150, 235, 255) or col.good, Outline = 2, ZIndex = 3, Parent = f })
	return { f = f, turn = turn, ring = ring }
end

local function draw(page)
	people, marks, rows = {}, {}, {}
	Kit.picture("card", { Position = px(20, 38), Size = px(SIDE + 12, SIDE + 12), Parent = page }, 0.5)
	view = make("TextButton", { Position = px(26, 44), Size = px(SIDE, SIDE), BackgroundColor3 = rgb(24, 22, 20), ClipsDescendants = true, AutoButtonColor = false, ZIndex = 2, Parent = page })
	sheet = make("Frame", { BackgroundTransparency = 1, Parent = view })
	for i, id in P.Map.tiles do
		make("ImageLabel", { BackgroundTransparency = 1, Position = UDim2.fromScale((i - 1) % 2 * 0.5, i > 2 and 0.5 or 0), Size = U(0.5, 1, 0.5, 1), Image = id, Parent = sheet })
	end
	for _, m in all do
		local x, y = spot(m.x, m.z)
		local big = m.icon ~= "icon_pin"
		local b = make("TextButton", { AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(x, y), Size = px(big and 36 or 28, big and 36 or 28), BackgroundColor3 = rgb(27, 31, 37), BackgroundTransparency = 0.15, Round = 18, Line = tint(m), ZIndex = big and 5 or 4, Parent = sheet })
		face(m, { AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.7, 0.7), ImageColor3 = m.danger and tint(m):Lerp(Color3.new(1, 1, 1), 0.45) or Color3.new(1, 1, 1), ZIndex = 2, Parent = b })
		if m.boss then
			local s = make("Frame", { Position = U(1, -10, 0, -8), Size = px(18, 18), BackgroundColor3 = m.boss.tint, Round = 9, ZIndex = 3, Parent = b })
			Kit.picture("leader_crown", { AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = px(14, 14), Parent = s })
		end
		local p = Kit.profile
		if m.chest and p and p.chests[m.chest] and (not m.note or p.notes[m.id]) then Kit.picture("check_done", { Position = U(1, -10, 1, -10), Size = px(15, 15), ZIndex = 3, Parent = b }) end
		local label = make("TextLabel", { AnchorPoint = V2(0.5, 0), Position = U(x, 0, y, big and 19 or 14), Size = px(170, 17), Font = Kit.head, TextSize = big and 16 or 12, Text = m.name, TextColor3 = big and col.text or tint(m):Lerp(col.text, 0.5), Outline = 2, ZIndex = 7, Parent = sheet })
		local flag = Kit.picture("map_marker", { AnchorPoint = V2(0.5, 1), Position = U(0.5, 0, 0, 6), Size = px(34, 34), Visible = false, ZIndex = 4, Parent = b })
		local it = { m = m, label = label, flag = flag, b = b, big = big }
		table.insert(marks, it)
		b.MouseEnter:Connect(function() it.over = true b.ZIndex, label.ZIndex = 8, 8 lay() end)
		b.MouseLeave:Connect(function() it.over = false b.ZIndex, label.ZIndex = big and 5 or 4, 7 lay() end)
		b.Activated:Connect(function() choose(m.id) end)
	end
	-- which way is which
	for _, q in { { "N", 0.5, 0 }, { "E", 1, 0.5 }, { "S", 0.5, 1 }, { "W", 0, 0.5 } } do
		make("TextLabel", { AnchorPoint = V2(q[2], q[3]), Position = U(q[2], q[2] == 0 and 6 or q[2] == 1 and -6 or 0, q[3], q[3] == 0 and 2 or q[3] == 1 and -4 or 0), Size = px(30, 32), Font = Kit.head, TextSize = 28, Text = q[1], TextColor3 = q[1] == "N" and rgb(255, 110, 90) or col.gold, Outline = 2.5, ZIndex = 10, Parent = view })
	end
	for i, q in { { "icon_plus", 1.5 }, { "icon_minus", 1 / 1.5 } } do
		local b = Kit.button({ Position = px(6, SIDE - 148 + i * 46), Size = px(42, 42), ZIndex = 11, Parent = view }, col.wood, "", 20)
		Kit.picture(q[1], { AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.48), Size = px(22, 22), ZIndex = 3, Parent = b })
		b.Activated:Connect(function() Kit.sound("click") magnify(q[2]) end)
	end
	local here = Kit.button({ Position = px(6, SIDE - 148), Size = px(42, 42), ZIndex = 11, Parent = view }, col.sky, "", 20)
	Kit.picture("icon_target", { AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.48), Size = px(24, 24), ZIndex = 3, Parent = here })
	here.Activated:Connect(function()
		local r = root()
		if not r then return end
		Kit.sound("click")
		zoom, mid = math.max(zoom, 2.2), V2(spot(r.Position.X, r.Position.Z))
		lay()
	end)
	-- drag to look around, scroll or pinch to zoom
	local grab, was, fingers = nil, nil, {}
	view.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then grab, was = i, i.Position end
		if i.UserInputType == Enum.UserInputType.Touch then fingers[i] = i.Position end
	end)
	view.InputChanged:Connect(function(i) if i.UserInputType == Enum.UserInputType.MouseWheel then magnify(i.Position.Z > 0 and 1.25 or 0.8, V2(i.Position.X, i.Position.Y)) end end)
	local moved = UIS.InputChanged:Connect(function(i)
		if fingers[i] then
			local other = nil
			for f, at in fingers do if f ~= i then other = at end end
			if other then
				local before, now = (fingers[i] - other).Magnitude, (i.Position - other).Magnitude
				fingers[i], was = i.Position, i.Position
				if before > 5 then magnify(now / before, V2((i.Position.X + other.X) / 2, (i.Position.Y + other.Y) / 2)) end
				return
			end
			fingers[i] = i.Position
		end
		if not grab or i.UserInputType ~= Enum.UserInputType.MouseMovement and i ~= grab then return end
		local d = i.Position - was
		was = i.Position
		mid -= V2(d.X, d.Y) / view.AbsoluteSize / zoom
		lay()
	end)
	local ended = UIS.InputEnded:Connect(function(i)
		fingers[i] = nil
		if i == grab or i.UserInputType == Enum.UserInputType.MouseButton1 then grab = nil end
	end)
	view.Destroying:Once(function() moved:Disconnect() ended:Disconnect() end)

	side = make("Frame", { Position = px(636, 44), Size = px(440, 280), BackgroundTransparency = 1, ZIndex = 2, Parent = page })
	local list = make("ScrollingFrame", { Position = px(636, 332), Size = px(446, 300), BackgroundTransparency = 1, ScrollBarThickness = 8, ScrollBarImageColor3 = col.wood, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), ZIndex = 2, Parent = page }, { make("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }) })
	local near = table.clone(all)
	table.sort(near, function(a, b) if a.live ~= b.live then return a.live == true end return away(a) < away(b) end)
	for i, m in near do
		local far, way = away(m)
		local b = make("TextButton", { LayoutOrder = i, Size = px(430, 42), BackgroundColor3 = col.slot, Round = 9, Parent = list })
		local on = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Round = 9, Line = col.gold, Visible = false, Parent = b })
		face(m, { Position = px(9, 7), Size = px(28, 28), ImageColor3 = m.danger and tint(m):Lerp(Color3.new(1, 1, 1), 0.45) or Color3.new(1, 1, 1), ZIndex = 2, Parent = b })
		words(b, m.name, 46, 0, 220, 41, 18, m.danger and tint(m):Lerp(col.text, 0.55) or col.text)
		words(b, far < 60 and "Here" or string.format("%d m %s", far / 3, way), 254, 0, 146, 41, 15, col.dim, RIGHT, true)
		local flag = Kit.picture("map_marker", { Position = px(403, 9), Size = px(24, 24), Visible = false, ZIndex = 3, Parent = b })
		rows[m.id] = { on = on, flag = flag }
		b.Activated:Connect(function() choose(m.id, true) end)
	end
	detail()
	lay()
	A.pins()
end

RunService.RenderStepped:Connect(function()
	if Menus.open() ~= "map" or not sheet or not sheet.Parent then return end
	for _, plr in Players:GetPlayers() do
		-- someone far away isn't loaded on this screen. The server says where they are (At: x, heading, z)
		local r = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
		local at = not r and plr:GetAttribute("At")
		if (r or at) and not people[plr] then people[plr] = person(plr) end
		local f = people[plr]
		if f then
			f.f.Visible = r ~= nil or at ~= nil
			if r or at then
				local p = r and r.Position or at
				f.f.Position = UDim2.fromScale(spot(math.clamp(p.X, -HALF, HALF), math.clamp(p.Z, -HALF, HALF)))
				local look = r and r.CFrame.LookVector
				f.turn.Rotation = look and math.deg(math.atan2(look.X, -look.Z)) or at.Y
				local t = os.clock() % 1.4 / 1.4
				f.ring.Size = px(16 + 34 * t, 16 + 34 * t)
				f.ring.UIStroke.Transparency = t
			end
		end
	end
	for plr, f in people do if not plr.Parent then f.f:Destroy() people[plr] = nil end end
end)

function Menus.map()
	if Menus.open() == "map" then return Menus.close() end
	if Kit.hub() or Menus.talking() or Hud.busy then return end
	if Kit.night() then return Hud.toast("No time for the map at night. Follow the compass at the top") end
	Menus.show("map", "Map", "", draw, V2(1106, 654))
end
function A.open(id: string)
	if Menus.open() ~= "map" then Menus.map() end
	if Menus.open() == "map" and byId[id] then choose(id, true) end
end
Kit.State:GetAttributeChangedSignal("Marks"):Connect(function()
	local before = {}
	for _, m in all do if m.live then before[m.id] = true end end
	refreshLive()
	if Menus.open() ~= "map" then return end
	local same = true
	for _, m in all do if m.live then same = same and before[m.id] == true before[m.id] = nil end end
	if not same or next(before) then return Menus.redraw() end
	for _, it in marks do
		if it.m.live then
			it.m = byId[it.m.id]
			local x, y = spot(it.m.x, it.m.z)
			it.b.Position, it.label.Position = UDim2.fromScale(x, y), U(x, 0, y, 19)
		end
	end
end)
refreshLive()
Kit.Inputs.Common.Map.Pressed:Connect(Menus.map)
-- the picture is fetched ahead, so the map is there the first time it opens
task.delay(8, function()
	local set = {}
	for i, id in P.Map.tiles do set[i] = make("ImageLabel", { Image = id }) end
	game:GetService("ContentProvider"):PreloadAsync(set)
end)
return A
