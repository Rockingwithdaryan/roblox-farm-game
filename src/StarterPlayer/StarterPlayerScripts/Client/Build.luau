-- Build mode (B): every turret in a panel on the left. Click one, click the ground, and keep going.
-- Clicking a turret that already stands lets you upgrade or remove it from anywhere in the arena.
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local C = require(RS.Shared.Config)
local Look = require(RS.Shared.TurretLook)
local Kit = require(script.Parent.Kit)
local Hud = require(script.Parent.Hud)
local Day = require(script.Parent.Day)
local Menus = require(script.Parent.Menus)
local Card = require(script.Parent.TurretCard)
local make, col, rgb = Kit.make, Kit.color, Color3.fromRGB
local V2, U, px = Vector2.new, UDim2.new, UDim2.fromOffset
local LEFT, RIGHT, CENTER = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right, Enum.TextXAlignment.Center

local B = { on = false }
local shown = {} -- the turrets in the list, in order
local picked = nil -- a turret that stands already
local above = false -- looking down from above
local busy = false

local panel = make("Frame", { Name = "Build", Position = px(12, 134), Size = px(304, 532), BackgroundTransparency = 1, Visible = false, Active = true, ZIndex = 12, Parent = Kit.gui })
panel:SetAttribute("Solid", true)
Kit.picture("card", { Size = UDim2.fromScale(1, 1), Parent = panel }, 0.6)
local function words(parent, text, x, y, w, h, size, color, align, plain)
	return make("TextLabel", { Position = px(x, y), Size = px(w, h), Font = not plain and Kit.head or nil, Text = text, TextSize = size, TextColor3 = color or col.text, TextXAlignment = align or LEFT, TextWrapped = true, Outline = not plain and 1.5 or nil, ZIndex = 4, Parent = parent })
end
Kit.picture("icon_turret", { Position = px(12, 9), Size = px(30, 30), ZIndex = 3, Parent = panel })
words(panel, "Build", 48, 6, 90, 34, 24, col.gold)
local tally = words(panel, "", 120, 8, 130, 32, 17, col.text, RIGHT)
local shut = Kit.button({ Position = px(260, 8), Size = px(34, 32), ZIndex = 5, Parent = panel }, col.berry, "", 18)
Kit.picture("close", { AnchorPoint = V2(0.5, 0.5), Position = U(0.5, 0, 0.5, -1), Size = px(16, 16), Parent = shut })
local bigger = make("UIScale", { Parent = panel })
local list = make("ScrollingFrame", { Position = px(8, 88), Size = px(290, 296), BackgroundTransparency = 1, ScrollBarThickness = 9, ScrollBarImageColor3 = col.wood, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), ZIndex = 2, Parent = panel }, { make("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }), make("UIPadding", { PaddingLeft = UDim.new(0, 2), PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 4) }) })
local foot = make("Frame", { Position = px(8, 390), Size = px(288, 134), BackgroundTransparency = 1, ZIndex = 3, Parent = panel })
-- on a phone the panel stands on the right, so the thumb that walks stays free
local function side()
	local t = UIS.PreferredInput == Enum.PreferredInput.Touch
	panel.AnchorPoint, panel.Position = V2(t and 1 or 0, 0), t and U(1, -12, 0, 8) or px(12, 134)
	-- and it is shorter and bigger there. The jump button is put away while building
	bigger.Scale = Kit.thumb()
	panel.Size, list.Size, foot.Position = px(304, t and 400 or 532), px(290, t and 166 or 296), px(8, t and 258 or 390)
end
UIS:GetPropertyChangedSignal("PreferredInput"):Connect(side)
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function() task.defer(side) end)
Kit.gui:GetAttributeChangedSignal("Building"):Connect(function()
	side()
	local t = Kit.player.PlayerGui:FindFirstChild("TouchGui")
	local jump = t and t:FindFirstChild("JumpButton", true)
	if jump then jump.Visible = not Kit.gui:GetAttribute("Building") end
end)
side()
local ring = make("Highlight", { FillTransparency = 0.75, FillColor = col.gold, OutlineColor = col.gold, Enabled = false, Parent = workspace })

-- two tabs: the regular turrets, built from one crop, and the mixed ones from the cauldron
local tab, tabs, hadMixed = "plain", {}, false
for i, q in { { "plain", "Regular", col.leaf }, { "mixed", "Mixed", col.plum } } do
	local b, l = Kit.button({ Position = px(8 + (i - 1) * 146, 46), Size = px(142, 36), ZIndex = 5, Parent = panel }, q[3], q[2], 17)
	tabs[q[1]] = { b, l, q[2] }
	b.Activated:Connect(function() Kit.sound("click") tab = q[1] list.CanvasPosition = Vector2.zero B.draw() end)
end
local function root(): BasePart? return Kit.player.Character and Kit.player.Character:FindFirstChild("HumanoidRootPart") end
local FAR = "Turrets stand in the arena, around the Heart Tree. Walk there to build"
local function here(): boolean local r = root() return r ~= nil and C.inArena(r.Position) end
local function room(): boolean return (Kit.State:GetAttribute("Turrets") or 0) < (Kit.State:GetAttribute("TurretCap") or 0) end
-- can one more of these go down right now?
function B.can(id: string): boolean
	if not room() then return false end
	local d = C.turret(id)
	if d.mix then return Kit.count(id) > 0 end
	return Kit.count(id) >= d.need and Kit.profile.coins >= d.coins
end
local function press(x, y, w, color, text, off, fn, parent)
	local b, label = Kit.button({ Position = px(x, y), Size = px(w, 38), Active = not off, ZIndex = 5, Parent = parent or foot }, off and col.dim or color, text, 16)
	label.TextColor3 = off and col.dim or col.text
	if not off then b.Activated:Connect(function() if busy then return end busy = true fn() busy = false end) end
	return b
end

local function drawFoot()
	foot:ClearAllChildren()
	if picked and not picked.Parent then picked = nil end
	ring.Adornee, ring.Enabled = picked, picked ~= nil
	-- its stats: for a turret that stands, and on a touch screen for the one in hand too
	local held = UIS.PreferredInput == Enum.PreferredInput.Touch and Day.held() or nil
	if picked then Card.beside(panel, picked:GetAttribute("Id"), picked:GetAttribute("Level") or 1) else Card.beside(held and panel, held) end
	if picked then
		local m = picked
		local id, level = m:GetAttribute("Id"), m:GetAttribute("Level") or 1
		local d = C.turret(id)
		local need, coins = C.turretUpgrade(d, level)
		local crop = C.Crops[d.crop].name
		local function act(what)
			if what == "pack" then picked = nil end -- the server asks first when upgrades would be lost
			local ok, why = Kit.call("turret", m, what)
			if why then Hud.toast(why, ok and "good" or "bad") end
			task.wait(0.1)
			B.draw()
		end
		words(foot, d.name .. C.TurretRank[level], 6, 0, 210, 22, 17, col.gold).TextTruncate = Enum.TextTruncate.AtEnd
		local max = level >= C.TurretMaxLevel
		words(foot, max and "Fully upgraded" or "Next: " .. need .. " " .. crop .. " (have " .. C.tone(tostring(Kit.count(d.crop)), Kit.count(d.crop) >= need and col.good or col.bad) .. ") and " .. C.tone(coins .. " coins", Kit.profile.coins >= coins and col.gold or col.bad), 6, 20, 280, 30, 14, col.text, LEFT, true).RichText = true
		press(0, 52, 288, col.honey, max and "Max" or "Upgrade", max or Kit.count(d.crop) < need or Kit.profile.coins < coins, function() act("up") end)
		press(0, 94, 288, col.berry, "Remove turret (half back)", false, function() act("pack") end)
		return
	end
	local touch = UIS.PreferredInput == Enum.PreferredInput.Touch
	local tip = not room() and "Turret limit reached. Elder Sorrel in Mossbrook can raise it."
		or not here() and FAR .. "."
		or Day.placing() and (touch and "Drag it into place, then press Place it." or "Click a spot, then press E or Place it.")
		or tab == "plain" and "Regular turrets are built from one crop. Pick one, choose a spot and place it." or "Pick a turret, choose a spot and place it. " .. (touch and "Tap" or "Click") .. " one that stands to upgrade it."

	words(foot, tip, 6, 2, 278, 46, 15, col.text, LEFT, true)
	Kit.guide(press(0, 52, 142, col.plum, "Mix crops", false, function() Day.stop() Menus.mix() end), "mix_crops")
	press(146, 52, 142, col.honey, "Special ones", false, function() Day.stop() Menus.special() end)
	press(0, 94, 288, above and col.honey or col.sky, above and "Normal view" or "View from above", false, function() B.view(not above) end)
end

function B.pick(i: number)
	local id = shown[i]
	if not id then return end
	picked = nil
	if Day.held() == id then Day.stop() return B.draw() end
	if not here() then Kit.sound("click", nil, 0.7) return Hud.toast(FAR, "bad") end
	if not B.can(id) then
		local d = C.turret(id)
		Kit.sound("click", nil, 0.7)
		Hud.toast(not room() and "Turret limit reached. Elder Sorrel in Mossbrook can raise it" or "Needs " .. d.need .. " " .. C.Crops[d.crop].name .. " and " .. d.coins .. " coins", "bad")
		return
	end
	Kit.sound("click")
	Day.place("turret", id)
	B.draw()
end

function B.draw()
	if not B.on or not Kit.profile then return end
	tally.Text = (Kit.State:GetAttribute("Turrets") or 0) .. " of " .. (Kit.State:GetAttribute("TurretCap") or 0) .. " placed"
	tally.TextColor3 = room() and col.text or col.bad
	local keep = list.CanvasPosition
	for _, c in list:GetChildren() do if c:IsA("GuiObject") then c:Destroy() end end
	local mixed = Menus.mixes()
	local n = Hud.stored()
	if tab == "mixed" and n == 0 and hadMixed then tab = "plain" end -- the last one was just placed
	hadMixed = n > 0
	tabs.mixed[2].Text = n > 0 and "Mixed (" .. n .. ")" or "Mixed"
	for id, q in tabs do
		if id == tab then q[1]:RemoveTag("Guide_tab_" .. id) else Kit.guide(q[1], "tab_" .. id) end
		q[1].Face.ImageTransparency, q[2].TextTransparency = id == tab and 0 or 0.55, id == tab and 0 or 0.25 end
	shown = tab == "mixed" and mixed or table.clone(C.CropOrder)
	if #shown == 0 then
		words(make("Frame", { Size = px(276, 120), BackgroundTransparency = 1, Parent = list }), "No mixed turrets yet. Press Mix crops below, or use the cauldron on the farm by day.\n\nRegular turrets need only one crop.", 8, 8, 260, 110, 16, col.text, CENTER, true)
	end
	for i, id in shown do
		local d, ok, on = C.turret(id), B.can(id), Day.held() == id
		local color = d.mix and d.tier.color or col.gold
		local b = make("TextButton", { LayoutOrder = i, Size = px(276, 62), BackgroundTransparency = 1, AutoButtonColor = false, Parent = list })
		Kit.picture(on and "card_selected" or "card", { Size = UDim2.fromScale(1, 1), Parent = b }, 0.5)
		if on then make("Frame", { Position = px(2, 2), Size = U(1, -4, 1, -4), BackgroundTransparency = 1, Round = 8, Line = col.gold, ZIndex = 5, Parent = b }) end
		local v = Kit.icon(Look.key(id), { Position = px(6, 4), Size = px(54, 54), ZIndex = 2, Parent = b })
		Kit.badge(id, { Position = px(40, 34), Size = px(26, 26), ZIndex = 3, Parent = b })
		if not ok then v.ImageTransparency = 0.5 end
		local name = words(b, d.mix and d.name:gsub(" Turret$", "") or d.name, 66, 5, 166, 24, 17, ok and (d.mix and color:Lerp(col.text, 0.35) or col.text) or col.dim)
		name.TextTruncate, name.TextWrapped = Enum.TextTruncate.AtEnd, false
		if d.mix then
			local what = words(b, "", 66, 27, 202, 30, 14, col.dim, LEFT, true)
			what.RichText, what.TextScaled, what.Text = true, true, "x" .. Kit.count(id) .. "  " .. C.bonuses(d)
			make("UITextSizeConstraint", { MaxTextSize = 14, MinTextSize = 9, Parent = what })
		else
			local have = Kit.count(id)
			Kit.picture("C_" .. id:upper(), { Position = px(66, 32), Size = px(20, 20), ZIndex = 3, Parent = b })
			words(b, have .. "/" .. d.need, 90, 31, 60, 22, 15, have >= d.need and col.good or col.bad)
			Kit.coin({ Position = px(152, 33), ZIndex = 3, Parent = b }, 18)
			words(b, tostring(d.coins), 176, 31, 60, 22, 15, Kit.profile.coins >= d.coins and col.good or col.bad)
		end
		if i <= 8 and UIS.PreferredInput == Enum.PreferredInput.KeyboardAndMouse then words(b, tostring(i), 238, 4, 28, 22, 15, col.dim, RIGHT) end
		Card.on(b, id)
		if ok and not on then Kit.guide(b, "turret_" .. id) if d.mix then Kit.guide(b, "turret_mixed") end end
		b.Activated:Connect(function() B.pick(i) end)
	end
	list.CanvasPosition = keep
	drawFoot()
end

-- LOOKING DOWN FROM ABOVE: the camera hangs over the player, who still walks with the same keys
local high = 120
-- the tree's crown would hide half the arena, so it fades while looking down
local function crown(clear: number)
	for _, d in workspace.Farm.HeartTree:GetDescendants() do
		if d:IsA("BasePart") then d.LocalTransparencyModifier = d:FindFirstAncestor("Blossom") and clear or clear * 0.8
		elseif d:IsA("ParticleEmitter") then d.LocalTransparencyModifier = clear end
	end
end
function B.view(on: boolean)
	if above == on then return end
	above = on
	crown(on and 1 or 0)
	local cam = workspace.CurrentCamera
	if on then
		cam.CameraType = Enum.CameraType.Scriptable
		RunService:BindToRenderStep("BuildView", Enum.RenderPriority.Camera.Value + 5, function()
			local r = root()
			if not r then return end
			local at = r.Position
			cam.CameraType = Enum.CameraType.Scriptable
			cam.CFrame = cam.CFrame:Lerp(CFrame.lookAt(at + Vector3.new(0, high, high * 0.45), at), 0.2)
		end)
	else
		RunService:UnbindFromRenderStep("BuildView")
		cam.CameraType = Enum.CameraType.Custom
	end
	if B.on then drawFoot() end
end
UIS.InputChanged:Connect(function(i, used)
	if above and i.UserInputType == Enum.UserInputType.MouseWheel and not Kit.overUi(UIS:GetMouseLocation()) then high = math.clamp(high - i.Position.Z * 14, 50, 260) end
end)

function B.show(on: boolean)
	if on and (Kit.hub() or Menus.talking() or Hud.busy) then return end
	if on and not C.canBuild() then return Hud.toast("Turrets are locked while a wave is on. You can build again when it is cleared", "bad") end
	if on == B.on then return end
	B.on = on
	Kit.gui:SetAttribute("Building", on)
	if on then
		Menus.close()
		Kit.draw(false)
		panel.Visible = true
		side()
		local home = panel.Position
		panel.Position = home + px(panel.AnchorPoint.X == 1 and 330 or -330, 0)
		Kit.tween(panel, 0.2, { Position = home })
		B.draw()
	else
		Day.stop()
		B.view(false)
		picked, ring.Enabled, ring.Adornee = nil, false, nil
		Card.beside()
		panel.Visible = false
	end
	Hud.goals()
end
-- opened from the inventory, it can start with one turret already in hand
function Menus.build(id: string?)
	if Kit.hub() then return end
	B.show(true)
	if B.on and id then tab = C.turret(id).mix and "mixed" or "plain" B.draw() end -- the tab it is listed in
	local i = B.on and id and table.find(shown, id)
	if i and Day.held() ~= id then B.pick(i) end
end
function Menus.building(): boolean return B.on end
local function toggle() B.show(not B.on) end
Menus.toggleBuild = toggle
shut.Activated:Connect(function() Kit.sound("click") B.show(false) end)
Kit.Inputs.Common.Build.Pressed:Connect(toggle)

-- a click on a turret that stands already
function Day.touched(at: Vector2?): boolean
	if not B.on then
		-- not building: a tap or a click still shows its stats for a while
		local m = Day.turretAt(at, true)
		Card.see(m, os.clock() + 6)
		return m ~= nil
	end
	local m = Day.turretAt(at)
	if m == picked then return m ~= nil end
	picked = m
	if m then Kit.sound("click") end
	drawFoot()
	return true
end
function Day.changed() if B.on then task.defer(B.draw) end end

UIS.InputBegan:Connect(function(i, used)
	-- a gamepad steps through what can be built
	if not B.on or used or i.KeyCode ~= Enum.KeyCode.ButtonR1 then return end
	local now = table.find(shown, Day.held() or "") or 0
	for k = 1, #shown do
		local n = (now + k - 1) % #shown + 1
		if B.can(shown[n]) and n ~= now then return B.pick(n) end
	end
end)
-- the mouse on a turret in the arena
task.spawn(function()
	while true do
		task.wait(0.12)
		if UIS.PreferredInput ~= Enum.PreferredInput.KeyboardAndMouse or Kit.hub() or Kit.armed() or Day.placing() or Menus.open() ~= nil or Menus.talking() or Hud.busy then continue end
		local r = root()
		if not r or not C.inArena(r.Position) or Kit.overUi(UIS:GetMouseLocation()) then continue end
		local m = Day.turretAt(nil, true)
		if m and m ~= picked then Card.see(m) end
	end
end)
local dirty = false
function B.refresh() dirty = true end
for _, n in { "Turrets", "TurretCap" } do Kit.State:GetAttributeChangedSignal(n):Connect(B.refresh) end
local function leave() if Kit.armed() or Kit.hub() then B.show(false) end end
Kit.State:GetAttributeChangedSignal("Phase"):Connect(leave)
Kit.State:GetAttributeChangedSignal("Role"):Connect(leave)
Kit.armedChanged.Event:Connect(leave)
-- the build panel opens by itself before the first wave
Kit.State:GetAttributeChangedSignal("Phase"):Connect(function()
	if not Kit.night() then return end
	task.wait(4) -- the screen is dark and the banner is up
	if Kit.night() and Kit.State:GetAttribute("Building") and not B.on and not Kit.drawn and Menus.open() == nil then B.show(true) end
end)
task.spawn(function()
	local was = nil
	while true do
		task.wait(0.2)
		if B.on then
			panel.Visible = Menus.open() == nil and not Menus.talking() and not Hud.busy
			-- Roblox shows its jump button again after a menu
			local t = Kit.player.PlayerGui:FindFirstChild("TouchGui")
			local jump = t and t:FindFirstChild("JumpButton", true)
			if jump and jump.Visible then jump.Visible = false end
			local r = root()
			local arena = r ~= nil and C.inArena(r.Position)
			if dirty or arena ~= was then dirty, was = false, arena if not busy then B.draw() end end
		end
	end
end)
return B
