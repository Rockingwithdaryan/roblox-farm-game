-- Build mode (B): every turret in a tray along the bottom. Click one, click the ground, and keep going.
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

-- the tray: the cards in the middle, the four buttons at its end. On a touch screen the buttons stand over it, with Place it beside them
local panel = make("Frame", { Name = "Build", AnchorPoint = V2(0.5, 1), Position = U(0.5, 72, 1, -14), Size = px(920, 126), BackgroundTransparency = 1, Visible = false, ZIndex = 12, Parent = Kit.gui })
local bigger = make("UIScale", { Parent = panel })
local function words(parent, text, x, y, w, h, size, color, align, plain)
	return make("TextLabel", { Position = px(x, y), Size = px(w, h), Font = not plain and Kit.head or nil, Text = text, TextSize = size, TextColor3 = color or col.text, TextXAlignment = align or LEFT, TextWrapped = true, Outline = not plain and 1.5 or nil, ZIndex = 4, Parent = parent })
end
local list = make("Frame", { Size = px(784, 126), BackgroundTransparency = 1, Parent = panel })
local strip = make("ScrollingFrame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Active = true, ScrollingDirection = Enum.ScrollingDirection.X, ScrollBarThickness = 9, ScrollBarImageColor3 = rgb(255, 190, 70), AutomaticCanvasSize = Enum.AutomaticSize.X, CanvasSize = UDim2.new(), ZIndex = 2, Parent = list }, { make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }), make("UIPadding", { PaddingLeft = UDim.new(0, 2), PaddingRight = UDim.new(0, 2), PaddingTop = UDim.new(0, 2) }) })
strip:SetAttribute("Solid", true)
-- says that there is more to the right
local more = make("TextLabel", { AnchorPoint = V2(1, 0.5), Position = U(1, 4, 0.5, -6), Size = px(24, 44), BackgroundColor3 = rgb(255, 198, 80), BackgroundTransparency = 0, Round = 9, Font = Kit.head, Text = "\u{25B6}", TextSize = 15, TextColor3 = rgb(38, 24, 14), Visible = false, ZIndex = 9, Parent = list })
local line = make("TextLabel", { AnchorPoint = V2(0, 1), Position = px(0, -8), Size = px(784, 22), Font = Kit.head, TextSize = 16, Outline = 2, Text = "", ZIndex = 4, Parent = panel })
-- what can be done with a turret that stands: over the tray
local foot = make("Frame", { AnchorPoint = V2(0.5, 1), Position = U(0.5, -66, 0, -12), Size = px(430, 104), BackgroundTransparency = 1, Active = true, Visible = false, ZIndex = 13, Parent = panel })
foot:SetAttribute("Solid", true)
Kit.pill({ Size = UDim2.fromScale(1, 1), BackgroundTransparency = 0.05, ZIndex = 1, Parent = foot })
local footIn = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 2, Parent = foot })
local tools = {}
for i, q in { { "close", "Close", col.berry, "icon_close" }, { "view", "From above", col.sky, "icon_target" }, { "mix", "Mix", col.plum, "icon_cauldron" }, { "special", "Special", col.honey, "icon_star" } } do
	local b = Kit.button({ Size = px(62, 58), ZIndex = 5, Parent = panel }, q[3], "", 12)
	local pic = Kit.picture(q[4], { AnchorPoint = V2(0.5, 0), Position = U(0.5, 0, 0, 7), Size = px(25, 25), ZIndex = 6, Parent = b })
	local text = make("TextLabel", { Position = U(0, 2, 0, 33), Size = U(1, -4, 0, 16), Font = Kit.head, TextSize = 12, TextScaled = true, Text = q[2], Outline = 1.5, ZIndex = 6, Parent = b }, { make("UITextSizeConstraint", { MaxTextSize = 12 }) })
	tools[q[1]] = { b = b, pic = pic, text = text, i = i }
end
local shut = tools.close.b
make("UIScale", { Scale = 0.68, Parent = Kit.key({ Position = px(-6, -7), ZIndex = 7, Parent = shut }, "B", "Left") })
Kit.guide(tools.mix.b, "mix_crops")
local function side()
	local t, z = UIS.PreferredInput == Enum.PreferredInput.Touch, Kit.zoom()
	local ui = Kit.gui:FindFirstChildOfClass("UIScale").Scale
	bigger.Scale = t and z or 1
	if t then
		local wide = (Kit.gui.AbsoluteSize.X > 100 and Kit.gui.AbsoluteSize.X or workspace.CurrentCamera.ViewportSize.X) / ui / z - 16
		panel.Position, panel.Size = U(0.5, 0, 1, -6 * z), px(wide, 156)
		local w = math.min(wide, 752)
		list.Position, list.Size = px((wide - w) / 2, 50), px(w, 106)
		for name, q in tools do
			local x = ({ mix = wide - 424, special = wide - 360, view = wide - 296, close = wide - 92 })[name]
			q.b.Position, q.b.Size = px(x, 0), px(name == "close" and 92 or 60, 44)
			q.pic.Visible = name ~= "close"
			q.pic.Position, q.pic.Size = U(0.5, 0, 0, 3), px(21, 21)
			q.text.Position, q.text.Size, q.text.UITextSizeConstraint.MaxTextSize = name == "close" and U(0, 2, 0, 9) or U(0, 2, 0, 25), U(1, -4, 0, name == "close" and 22 or 13), name == "close" and 17 or 11
			q.text.Text = ({ mix = "Mix", special = "Special", view = "Above", close = "Done" })[name]
		end
		line.Position, line.Size, line.TextSize = px(0, -4), px(wide, 20), 13
		foot.Position = U(0.5, 0, 0, -6)
	else
		panel.Position, panel.Size = U(0.5, 72, 1, -14), px(920, 126)
		list.Position, list.Size = px(0, 0), px(784, 126)
		for name, q in tools do
			q.b.Position, q.b.Size = px(794 + (q.i - 1) % 2 * 66, (q.i - 1) // 2 * 62), px(62, 58)
		end
		tools.view.text.Text = "From above"
		line.Position, line.Size = px(0, -8), px(784, 22)
		foot.Position = U(0.5, -66, 0, -12)
	end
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
local function press(x, y, w, color, text, off, fn)
	local b, label = Kit.button({ Position = px(x, y), Size = px(w, 40), Active = not off, ZIndex = 5, Parent = footIn }, off and col.dim or color, text, 16)
	label.TextColor3 = off and col.dim or col.text
	if not off then b.Activated:Connect(function() if busy then return end busy = true fn() busy = false end) end
	return b
end

local function drawFoot()
	footIn:ClearAllChildren()
	if picked and not picked.Parent then picked = nil end
	ring.Adornee, ring.Enabled = picked, picked ~= nil
	foot.Visible = picked ~= nil
	local touch = UIS.PreferredInput == Enum.PreferredInput.Touch
	-- its stats: for a turret that stands, and on a touch screen for the one in hand too
	local held = touch and Day.held() or nil
	if picked then Card.beside(foot, picked:GetAttribute("Id"), picked:GetAttribute("Level") or 1) else Card.beside(held and panel, held) end
	tools.view.b.Face.ImageColor3 = above and rgb(255, 220, 120) or rgb(255, 255, 255)
	line.Visible = not picked and not Day.placing()
	line.Text = not room() and "Turret limit reached. Elder Sorrel in Mossbrook can raise it"
		or not here() and FAR
		or (touch and "Tap" or "Click") .. " a turret below to build it, or one that stands to upgrade it"
	line.TextColor3 = (not room() or not here()) and col.bad:Lerp(col.text, 0.4) or col.text
	if not picked then return end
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
	words(footIn, d.name .. C.TurretRank[level], 14, 6, 400, 22, 17, col.gold).TextTruncate = Enum.TextTruncate.AtEnd
	local max = level >= C.TurretMaxLevel
	words(footIn, max and "Fully upgraded" or "Next level: " .. need .. " " .. crop .. " (have " .. C.tone(tostring(Kit.count(d.crop)), Kit.count(d.crop) >= need and col.good or col.bad) .. ") and " .. C.tone(coins .. " coins", Kit.profile.coins >= coins and col.gold or col.bad), 14, 28, 400, 20, 15, col.text, LEFT, true).RichText = true
	press(12, 54, 200, col.leaf, max and "Max" or "Upgrade", max or Kit.count(d.crop) < need or Kit.profile.coins < coins, function() act("up") end)
	press(218, 54, 200, col.berry, "Remove (half back)", false, function() act("pack") end)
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
	local touch = UIS.PreferredInput == Enum.PreferredInput.Touch
	local keep = strip.CanvasPosition
	for _, c in strip:GetChildren() do if c:IsA("GuiObject") then c:Destroy() end end
	-- what waits in the inventory comes first
	shown = Menus.mixes()
	for _, id in C.CropOrder do table.insert(shown, id) end
	local w, h = touch and 88 or 92, touch and 94 or 112
	local pic = touch and 52 or 60
	for i, id in shown do
		local d, ok, on = C.turret(id), B.can(id), Day.held() == id
		local color = d.mix and d.tier.color or col.gold
		local b = make("TextButton", { LayoutOrder = i, Size = px(w, h), BackgroundColor3 = on and rgb(58, 48, 26) or rgb(27, 31, 38), BackgroundTransparency = 0.05, AutoButtonColor = false, Round = 10, Line = on and col.gold or d.mix and color:Lerp(rgb(59, 65, 75), 0.45) or rgb(59, 65, 75), Parent = strip })
		if on then b.UIStroke.Thickness = 3 end
		local v = Kit.turret(id, { AnchorPoint = V2(0.5, 0), Position = U(0.5, 0, 0, 3), Size = px(pic, pic), ZIndex = 2, Parent = b })
		if not ok then v.ImageTransparency = 0.5 end
		local y = pic + 4
		words(b, d.name:gsub(" Turret$", ""), 3, y, w - 6, touch and 16 or 20, 13, ok and (d.mix and color:Lerp(col.text, 0.5) or col.text) or col.dim, CENTER).TextScaled = true
		make("UITextSizeConstraint", { MaxTextSize = touch and 12 or 14, MinTextSize = 8, Parent = b:FindFirstChildWhichIsA("TextLabel") })
		y += touch and 17 or 23
		if d.mix then
			words(b, "x" .. Kit.count(id) .. " ready", 0, y, w, 18, 13, col.good, CENTER)
		else
			-- what it takes, each part red while there is too little of it
			local r = make("Frame", { Position = px(0, y), Size = px(w, 18), BackgroundTransparency = 1, ZIndex = 3, Parent = b }, { Kit.list(Enum.FillDirection.Horizontal, 2, Enum.HorizontalAlignment.Center) })
			local function part(n, text, good)
				make("TextLabel", { LayoutOrder = n, Size = px(0, 18), AutomaticSize = Enum.AutomaticSize.X, Font = Kit.head, TextSize = 13, Text = text, TextColor3 = good and (n > 2 and col.gold or col.text) or col.bad, Outline = 1.5, ZIndex = 4, Parent = r })
			end
			Kit.picture("C_" .. id:upper(), { LayoutOrder = 1, Size = px(17, 17), ZIndex = 4, Parent = r })
			part(2, d.need .. " ", Kit.count(id) >= d.need)
			Kit.coin({ LayoutOrder = 3, ZIndex = 4, Parent = r }, 15)
			part(4, tostring(d.coins), Kit.profile.coins >= d.coins)
		end
		if i <= 8 and UIS.PreferredInput == Enum.PreferredInput.KeyboardAndMouse then words(b, tostring(i), 6, 2, 20, 16, 12, col.dim) end
		Card.on(b, id)
		if ok and not on then Kit.guide(b, "turret_" .. id) if d.mix then Kit.guide(b, "turret_mixed") end end
		b.Activated:Connect(function() B.pick(i) end)
	end
	strip.CanvasPosition = keep
	drawFoot()
end
shut.Activated:Connect(function() Kit.sound("click") B.show(false) end)
tools.view.b.Activated:Connect(function() Kit.sound("click") B.view(not above) end)
tools.mix.b.Activated:Connect(function() if busy then return end Kit.sound("click") Day.stop() Menus.mix() end)
tools.special.b.Activated:Connect(function() if busy then return end Kit.sound("click") Day.stop() Menus.special() end)
RunService.Heartbeat:Connect(function()
	if not panel.Visible then return end
	more.Visible = strip.AbsoluteCanvasSize.X - strip.AbsoluteWindowSize.X - strip.CanvasPosition.X > 20
end)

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
		panel.Position = home + px(0, 200)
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
	local i = B.on and id and table.find(shown, id)
	if i and Day.held() ~= id then B.pick(i) end
end
function Menus.building(): boolean return B.on end
local function toggle() B.show(not B.on) end
Menus.toggleBuild = toggle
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
-- the tray opens by itself before the first wave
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
