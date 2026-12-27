-- Shared client helpers: interface building, sounds, tweens and local state.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")

local Kit = { player = Players.LocalPlayer, profile = nil, ammo = {}, State = RS.State, Net = RS.Net, Assets = RS.Assets, Inputs = RS:WaitForChild("Inputs") }
local rgb = Color3.fromRGB
Kit.color = {
	bg = rgb(38, 29, 25), panel = rgb(56, 43, 35), slot = rgb(77, 59, 46), line = rgb(128, 94, 62),
	text = rgb(248, 238, 217), dim = rgb(196, 176, 148), gold = rgb(255, 203, 96), good = rgb(134, 200, 98), bad = rgb(238, 104, 84), heart = rgb(255, 122, 140),
	-- wood and parchment, for frames and menus
	wood = rgb(166, 108, 62), bark = rgb(70, 42, 28), paper = rgb(247, 233, 206), card = rgb(255, 246, 226), edge = rgb(214, 184, 138), ink = rgb(76, 48, 34), inkDim = rgb(134, 100, 72),
	leaf = rgb(104, 158, 72), berry = rgb(204, 86, 100), honey = rgb(222, 150, 48),
}
Kit.head = Enum.Font.FredokaOne
Kit.body = Font.fromEnum(Enum.Font.BuilderSansMedium)

Kit.gui = Instance.new("ScreenGui")
Kit.gui.Name, Kit.gui.ResetOnSpawn, Kit.gui.IgnoreGuiInset = "GameUi", false, true
Kit.gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
Kit.gui.Parent = Kit.player:WaitForChild("PlayerGui")
local scale = Instance.new("UIScale")
scale.Parent = Kit.gui
local function rescale()
	local s = workspace.CurrentCamera.ViewportSize
	scale.Scale = math.clamp(math.min(s.X / 1280, s.Y / 720), 0.55, 1.5)
end
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)
rescale()

-- make("TextLabel", {props}, {children})
function Kit.make(class: string, props, children)
	local o = Instance.new(class)
	if o:IsA("GuiObject") then
		o.BorderSizePixel = 0
		o.BackgroundColor3 = Kit.color.panel
		if o:IsA("TextLabel") or o:IsA("TextButton") then
			o.FontFace, o.TextColor3, o.TextSize, o.Text = Kit.body, Kit.color.text, 18, ""
			if o:IsA("TextLabel") then o.BackgroundTransparency = 1 end
		end
		if o:IsA("GuiButton") then o.AutoButtonColor = true end
	end
	local parent = props.Parent
	for k, v in props do
		if k == "Round" then
			local c = Instance.new("UICorner")
			c.CornerRadius, c.Parent = UDim.new(0, v), o
		elseif k == "Line" then
			local s = Instance.new("UIStroke")
			s.Color, s.Thickness, s.ApplyStrokeMode, s.Parent = v, 2, Enum.ApplyStrokeMode.Border, o
		elseif k == "Outline" then
			local s = Instance.new("UIStroke")
			s.Color, s.Thickness, s.Transparency, s.Parent = rgb(24, 17, 14), v, 0.25, o
		elseif k == "Pad" then
			local p = Instance.new("UIPadding")
			p.PaddingLeft, p.PaddingRight, p.PaddingTop, p.PaddingBottom = UDim.new(0, v), UDim.new(0, v), UDim.new(0, v), UDim.new(0, v)
			p.Parent = o
		elseif k ~= "Parent" then
			o[k] = v
		end
	end
	for _, c in children or {} do c.Parent = o end
	o.Parent = parent
	return o
end

function Kit.list(dir, gap, align)
	return Kit.make("UIListLayout", { FillDirection = dir or Enum.FillDirection.Vertical, Padding = UDim.new(0, gap or 6), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = align or Enum.HorizontalAlignment.Left, VerticalAlignment = Enum.VerticalAlignment.Center })
end

function Kit.tween(o, t, props, style, dir)
	local tw = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end

-- Uploaded interface art: name = Roblox image id. Anything left out falls back to drawn shapes.
Kit.images = {
	panel = 121666316498628, button = 106975992158642, slot = 114218899351404, slotOn = 93791431951249,
	coin = 94362068524622, bag = 113243978490910, weapon = 87373504968942, sun = 123336040830573, moon = 93092032551692, heart = 133784581756292,
	tree = 120062219519248, close = 119760775059687, key = 116902606654279,
}
local slices = { panel = Rect.new(112, 112, 656, 339), button = Rect.new(72, 72, 440, 148), slot = Rect.new(56, 56, 200, 200), slotOn = Rect.new(56, 56, 200, 200), key = Rect.new(100, 100, 156, 156) }
function Kit.picture(name: string, props, scale: number?)
	local id = Kit.images[name]
	if not id then return nil end
	props.Image, props.BackgroundTransparency = "rbxassetid://" .. id, 1
	if slices[name] then props.ScaleType, props.SliceCenter, props.SliceScale = Enum.ScaleType.Slice, slices[name], scale or 0.4
	else props.ScaleType = Enum.ScaleType.Fit end
	return Kit.make("ImageLabel", props)
end

-- Darkens an object toward its bottom edge.
function Kit.shade(o, amount: number?)
	local v = 255 * (1 - (amount or 0.25))
	return Kit.make("UIGradient", { Rotation = 90, Color = ColorSequence.new(rgb(255, 255, 255), rgb(v, v, v)), Parent = o })
end

-- A wooden frame around an inner panel. Returns both; put contents in the inner one.
function Kit.board(props, inside: Color3?, edge: number?)
	local e = edge or 7
	if inside == Kit.color.paper and Kit.images.panel then
		props.BackgroundTransparency, props.Round = 1, nil
		local outer = Kit.make("Frame", props)
		Kit.picture("panel", { Size = UDim2.fromScale(1, 1), Parent = outer }, 0.5)
		return outer, Kit.make("Frame", { Name = "Inside", Position = UDim2.fromOffset(18, 18), Size = UDim2.new(1, -36, 1, -36), BackgroundTransparency = 1, Parent = outer })
	end
	props.BackgroundColor3, props.Round, props.Line = Kit.color.wood, props.Round or 18, Kit.color.bark
	local outer = Kit.make("Frame", props)
	Kit.shade(outer, 0.35)
	local inner = Kit.make("Frame", { Name = "Inside", Position = UDim2.fromOffset(e, e), Size = UDim2.new(1, -e * 2, 1, -e * 2), BackgroundColor3 = inside or Kit.color.bg, Round = props.Round and math.max(6, props.Round - e + 2), Line = Kit.color.bark, Parent = outer })
	return outer, inner
end

-- A chunky button with a lip along the bottom. Returns the button and its label.
function Kit.button(props, color: Color3, text: string, size: number?)
	if color == Kit.color.leaf and Kit.images.button then
		props.BackgroundTransparency, props.AutoButtonColor, props.Round = 1, false, nil
		local b = Kit.make("TextButton", props)
		local art = Kit.picture("button", { Name = "Face", Size = UDim2.fromScale(1, 1), Parent = b }, 0.3)
		local label = Kit.make("TextLabel", { Name = "Label", Size = UDim2.new(1, -14, 1, 0), Position = UDim2.fromOffset(7, 0), Font = Kit.head, TextSize = size or 18, Text = text, TextWrapped = true, Parent = b })
		b.MouseEnter:Connect(function() art.ImageColor3 = rgb(255, 255, 255) b.ZIndex += 1 Kit.tween(art, 0.1, { Size = UDim2.new(1, 6, 1, 6), Position = UDim2.fromOffset(-3, -3) }) end)
		b.MouseLeave:Connect(function() art.ImageColor3 = rgb(255, 255, 255) b.ZIndex -= 1 Kit.tween(art, 0.12, { Size = UDim2.fromScale(1, 1), Position = UDim2.new() }) end)
		b.MouseButton1Down:Connect(function() art.ImageColor3 = rgb(205, 205, 205) end)
		b.MouseButton1Up:Connect(function() art.ImageColor3 = rgb(255, 255, 255) end)
		return b, label
	end
	local round = props.Round or 12
	props.Round, props.Line, props.BackgroundColor3, props.AutoButtonColor = round, Kit.color.bark, color:Lerp(Color3.new(), 0.38), false
	local b = Kit.make("TextButton", props)
	local top = Kit.make("Frame", { Name = "Face", Size = UDim2.new(1, 0, 1, -5), BackgroundColor3 = color, Round = round, Parent = b })
	Kit.shade(top, 0.14)
	local label = Kit.make("TextLabel", { Name = "Label", Size = UDim2.new(1, -8, 1, -5), Position = UDim2.fromOffset(4, 0), Font = Kit.head, TextSize = size or 18, Text = text, TextWrapped = true, Parent = b })
	b.MouseEnter:Connect(function() Kit.tween(top, 0.1, { BackgroundColor3 = color:Lerp(Color3.new(1, 1, 1), 0.16) }) end)
	b.MouseLeave:Connect(function() Kit.tween(top, 0.15, { BackgroundColor3 = color, Position = UDim2.new() }) end)
	b.MouseButton1Down:Connect(function() top.Position, label.Position = UDim2.fromOffset(0, 4), UDim2.fromOffset(4, 4) end)
	b.MouseButton1Up:Connect(function() top.Position, label.Position = UDim2.new(), UDim2.fromOffset(4, 0) end)
	return b, label
end

-- A keyboard key picture. It follows the device in use, and hides on touch screens.
local UIS = game:GetService("UserInputService")
function Kit.key(props, key: string, pad: string)
	props.BackgroundColor3, props.Round, props.Size, props.AutomaticSize = rgb(188, 164, 130), 7, UDim2.fromOffset(28, 30), Enum.AutomaticSize.X
	local cap = Kit.make("Frame", props)
	local art = Kit.picture("key", { Position = UDim2.fromOffset(-4, -4), Size = UDim2.new(1, 8, 1, 8), Parent = cap }, 0.16)
	if art then cap.BackgroundTransparency = 1 end
	local top = Kit.make("TextLabel", { Size = UDim2.fromOffset(28, 26), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = art and 1 or 0, BackgroundColor3 = Kit.color.card, TextColor3 = Kit.color.ink, Font = Kit.head, TextSize = 17, Round = 7, Parent = cap })
	Kit.make("UIPadding", { PaddingLeft = UDim.new(0, 7), PaddingRight = UDim.new(0, 7), Parent = top })
	local function show()
		cap.Visible = UIS.PreferredInput ~= Enum.PreferredInput.Touch
		top.Text = UIS.PreferredInput == Enum.PreferredInput.Gamepad and pad or key
	end
	UIS:GetPropertyChangedSignal("PreferredInput"):Connect(show)
	show()
	return cap
end

function Kit.coin(props, size: number)
	props.Size = UDim2.fromOffset(size, size)
	if Kit.images.coin then return Kit.picture("coin", props) end
	props.BackgroundColor3, props.Round = rgb(255, 200, 74), size / 2
	local c = Kit.make("Frame", props)
	Kit.make("UIStroke", { Color = rgb(150, 92, 24), Thickness = 2, Parent = c })
	Kit.shade(c, 0.22)
	local ring = Kit.make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.56, 0.56), BackgroundTransparency = 1, Round = size, Parent = c })
	Kit.make("UIStroke", { Color = rgb(196, 128, 36), Thickness = 2, Parent = ring })
	return c
end

-- The model behind a picture: an asset's name, crate_<id>, or the id of a look.
local Flair = require(RS.Shared.Flair)
local Loot = require(RS.Shared.Loot)
function Kit.source(key: string): Model?
	local src = Kit.Assets:FindFirstChild(key)
	if src then return src:Clone() end
	local crate = key:match("^crate_(.+)")
	if crate then return Flair.crate(crate) end
	local k = Loot.look[key]
	if not k then return nil end
	if k.kind == "wrap" then
		local m = Kit.Assets.W_HUSKER:Clone()
		Flair.paint(m, key)
		return m
	end
	local m = Instance.new("Model")
	local function add(size, cf, color, shape)
		local p = Instance.new("Part")
		p.Size, p.CFrame, p.Color, p.Material, p.Anchored = size, cf, color, Enum.Material.Neon, true
		if shape then p.Shape = shape end
		if k.rainbow then p:AddTag("Rainbow") end
		p.Parent = m
	end
	local ball, two = Enum.PartType.Ball, k.color2 or k.color:Lerp(Color3.new(1, 1, 1), 0.5)
	if k.kind == "aura" then
		for i = 0, 17 do
			local a = i / 18 * math.pi * 2
			add(Vector3.one * (0.5 + i % 3 * 0.25), CFrame.new(math.cos(a) * 2.4, math.sin(a * 3) * 0.7, math.sin(a) * 2.4), i % 2 == 0 and k.color or two, ball)
		end
		add(Vector3.one * 1.8, CFrame.new(), k.color, ball)
	elseif k.kind == "kill" then
		for i = 0, 11 do
			local n = i % 2 == 0 and 3 or 1.9
			add(Vector3.new(0.45, n, 0.45), CFrame.Angles(0, 0, math.rad(i * 30)) * CFrame.new(0, n / 2 + 0.6, 0), i % 2 == 0 and k.color or two)
		end
		add(Vector3.one * 1.6, CFrame.new(), two, ball)
	else
		local t = Kit.Assets.T_CARROT:Clone()
		local box, size = t:GetBoundingBox()
		t:PivotTo(t:GetPivot() - box.Position)
		t.Parent = m
		add(Vector3.new(0.4, size.X * 1.5, size.X * 1.5), CFrame.new(0, -size.Y / 2, 0) * CFrame.Angles(0, 0, math.rad(90)), k.color, Enum.PartType.Cylinder)
	end
	return m
end

-- A slowly turning 3D picture of any asset.
function Kit.icon(key: string, props)
	local v = Kit.make("ViewportFrame", props)
	v.BackgroundTransparency = props.BackgroundTransparency or 1
	v.Ambient, v.LightColor, v.LightDirection = rgb(190, 180, 170), rgb(255, 245, 225), Vector3.new(-1, -1.4, 0.8)
	local m = Kit.source(key)
	if m then
		local _, size = m:GetBoundingBox()
		m.WorldPivot = m:GetBoundingBox()
		m:PivotTo(CFrame.new())
		m.Parent = v
		local cam = Instance.new("Camera")
		cam.FieldOfView = 30
		local dist = size.Magnitude / 2 / math.tan(math.rad(15)) * 0.92
		local from = (key:sub(1, 2) == "W_" or key:sub(1, 5) == "wrap_") and Vector3.new(1, 0.15, -0.25) or Vector3.new(-0.5, 0.35, -1)
		if key == "W_PITCHFORK" then from, dist = Vector3.new(0.5, 1, -0.3), dist * 0.85 end -- show the prongs
		cam.CFrame = CFrame.lookAt(from.Unit * dist, Vector3.zero)
		cam.Parent = v
		v.CurrentCamera = cam
	end
	return v
end

function Kit.itemKey(id: string): string
	if id == "scrap" then return "F_SCRAP" end
	if id:match("^crate_") or Loot.look[id] then return id end
	if id:match("^mix_") then return require(RS.Shared.TurretLook).key(id) end
	local rare = id:match("^rare_(.+)")
	if rare then return "C_" .. rare:upper() end
	local seed = id:match("^seed_(.+)")
	if seed then return "C_" .. seed:upper() end
	local d = id:match("^decor_(.+)")
	if d then return "D_" .. d:upper() end
	return (Kit.Assets:FindFirstChild("C_" .. id:upper()) and "C_" or "F_") .. id:upper()
end

-- Sounds: pitched variations of the sounds that ship with Roblox.
local files = {
	pop = { "action_jump.mp3", 2.4, 0.25 }, dig = { "action_jump_land.mp3", 1, 0.5 }, water = { "impact_water.mp3", 1.5, 0.3 }, coin = { "volume_slider.ogg", 1.6, 0.6 },
	click = { "volume_slider.ogg", 1.1, 0.4 }, boom = { "impact_explosion_03.mp3", 1, 0.5 }, shot = { "impact_explosion_03.mp3", 3.4, 0.22 }, thud = { "action_jump_land.mp3", 0.7, 0.8 },
	hurt = { "ouch.ogg", 0.9, 0.4 }, groan = { "action_falling.ogg", 0.4, 0.12 }, swing = { "action_jump.mp3", 1.3, 0.35 }, bell = { "volume_slider.ogg", 0.35, 1 },
}
function Kit.sound(name: string, at: Vector3?, pitch: number?)
	local f = files[name]
	local player = Instance.new("AudioPlayer")
	player.Asset = "rbxasset://sounds/" .. f[1]
	player.PlaybackSpeed, player.Volume = f[2] * (pitch or 1) * (0.94 + math.random() * 0.12), f[3]
	local holder: Instance = SoundService
	local out
	if at then
		local p = Instance.new("Part")
		p.Size, p.Transparency, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Position = Vector3.one, 1, true, false, false, false, at
		p.Parent = workspace
		out, holder = Instance.new("AudioEmitter"), p
	else
		out = Instance.new("AudioDeviceOutput")
	end
	local w = Instance.new("Wire")
	w.SourceInstance, w.TargetInstance = player, out
	player.Parent, w.Parent = holder, player
	out.Parent = at and holder or player
	player:Play()
	task.delay(3, function() if at then holder:Destroy() else player:Destroy() end end)
end

function Kit.night(): boolean return Kit.State:GetAttribute("Phase") == "Night" end
-- Weapons are always out at night, and can be drawn in the day too.
Kit.drawn = false
Kit.armedChanged = Instance.new("BindableEvent")
function Kit.armed(): boolean return Kit.night() or Kit.drawn end
function Kit.draw(on: boolean)
	if Kit.drawn == on or Kit.night() then return end
	Kit.drawn = on
	Kit.armedChanged:Fire()
	task.spawn(Kit.call, "draw", on)
end
Kit.State:GetAttributeChangedSignal("Phase"):Connect(function() Kit.drawn = false end)
function Kit.count(id: string): number return Kit.profile and Kit.profile.items[id] or 0 end
function Kit.call(...) return Kit.Net.Call:InvokeServer(...) end

-- True while the pointer is on a button or panel, so clicks do not also use a tool.
function Kit.overUi(pos: Vector2): boolean
	for _, o in Kit.player.PlayerGui:GetGuiObjectsAtPosition(pos.X, pos.Y) do
		if o:IsA("GuiButton") or o:GetAttribute("Solid") then return true end
	end
	return false
end

return Kit
