-- Shared client helpers: interface building, sounds, tweens and local state.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")

local Kit = { player = Players.LocalPlayer, profile = nil, ammo = {}, State = RS.State, Net = RS.Net, Assets = RS.Assets, Inputs = RS:WaitForChild("Inputs") }
local rgb = Color3.fromRGB
Kit.color = {
	bg = rgb(27, 31, 37), panel = rgb(38, 44, 52), slot = rgb(44, 51, 60), line = rgb(98, 110, 122),
	text = rgb(255, 243, 220), dim = rgb(185, 195, 203), gold = rgb(255, 181, 46), good = rgb(124, 210, 100), bad = rgb(242, 96, 80), heart = rgb(255, 122, 140),
	-- steel, for frames and menus. paper is also the marker for the big window frame
	wood = rgb(98, 108, 120), bark = rgb(14, 17, 21), paper = rgb(255, 243, 219), card = rgb(42, 50, 59), edge = rgb(82, 94, 106), ink = rgb(255, 243, 220), inkDim = rgb(185, 195, 203),
	leaf = rgb(82, 176, 72), berry = rgb(218, 70, 62), honey = rgb(240, 160, 44), sky = rgb(60, 142, 210), plum = rgb(142, 86, 206),
	-- the parchment notes
	note = rgb(234, 218, 184), pen = rgb(58, 36, 21), rust = rgb(168, 84, 24),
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
	scale.Scale = math.clamp(math.min(s.X / 1280, s.Y / 720), 0.5, 1.5)
end
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)
rescale()

-- EVERY LIST THAT SCROLLS gets a thick golden bar on a dark track, and a bouncing arrow at the bottom while there is more below
function Kit.scroll(s: ScrollingFrame)
	if not s.Parent or s.ScrollingDirection == Enum.ScrollingDirection.X then return end
	s.ScrollBarThickness, s.ScrollBarImageColor3, s.ScrollBarImageTransparency = 12, rgb(255, 190, 70), 0
	s.VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar
	if s.Parent:FindFirstChildOfClass("UIListLayout") then return end
	local track = Instance.new("Frame")
	track.Name, track.BackgroundColor3, track.BackgroundTransparency, track.BorderSizePixel, track.ZIndex = "ScrollTrack", rgb(18, 13, 11), 0.35, 0, s.ZIndex
	Instance.new("UICorner", track).CornerRadius = UDim.new(1, 0)
	local more = Instance.new("TextLabel")
	more.Name, more.Font, more.Text, more.TextSize, more.TextColor3 = "ScrollMore", Kit.head, "\u{25BC}  More below", 15, rgb(38, 24, 14)
	more.BackgroundColor3, more.BorderSizePixel, more.ZIndex, more.AnchorPoint, more.Size = rgb(255, 198, 80), 0, s.ZIndex + 20, Vector2.new(0.5, 1), UDim2.fromOffset(126, 24)
	Instance.new("UICorner", more).CornerRadius = UDim.new(1, 0)
	local function lay()
		local p = s.Position - UDim2.new(s.Size.X.Scale * s.AnchorPoint.X, s.Size.X.Offset * s.AnchorPoint.X, s.Size.Y.Scale * s.AnchorPoint.Y, s.Size.Y.Offset * s.AnchorPoint.Y)
		track.Size = UDim2.new(0, 12, s.Size.Y.Scale, s.Size.Y.Offset)
		track.Position = UDim2.new(p.X.Scale + s.Size.X.Scale, p.X.Offset + s.Size.X.Offset - 12, p.Y.Scale, p.Y.Offset)
		local long = s.AbsoluteCanvasSize.Y - s.AbsoluteWindowSize.Y
		track.Visible = s.Visible and long > 2
		more.Visible = s.Visible and long - s.CanvasPosition.Y > 12
		more.Position = UDim2.new(p.X.Scale + s.Size.X.Scale / 2, p.X.Offset + s.Size.X.Offset / 2, p.Y.Scale + s.Size.Y.Scale, p.Y.Offset + s.Size.Y.Offset + 15 - math.abs(math.sin(os.clock() * 3)) * 4)
	end
	-- behind the bar, which a list draws itself
	track.Parent, more.Parent = s.Parent, s.Parent
	if track.ZIndex == s.ZIndex then s.ZIndex += 1 end
	task.spawn(function() while s.Parent do lay() task.wait(s.Visible and 0.03 or 0.25) end track:Destroy() more:Destroy() end)
end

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
	if class == "ScrollingFrame" then task.defer(Kit.scroll, o) end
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

function Kit.tween(o, t, props, style, dir, wait: number?)
	local tw = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out, 0, false, wait or 0), props)
	tw:Play()
	return tw
end

-- Interface art. Kit.picture takes a piece's name from Shared.UIArt, or one of these short names.
local Art = require(RS.Shared.UIArt)
Kit.Art = Art
Kit.images = { coin = "icon_coin", bag = "icon_bag", weapon = "icon_weapon", sun = "icon_sun", moon = "icon_moon", heart = "icon_heart", tree = "icon_tree", close = "icon_close", key = "key_badge", slot = "slot", slotOn = "slot_selected" }
function Kit.picture(name: string, props, scale: number?)
	name = Kit.images[name] or name
	if not Art.ITEMS[name] then return nil end
	props.BackgroundTransparency = 1
	local parent = props.Parent
	props.Parent = nil
	local o = Art.apply(Kit.make("ImageLabel", props), name, scale)
	o.Parent = parent
	return o
end
-- A bar with a coloured filling. Returns the filling (set its Size and ImageColor3) and the track.
function Kit.bar(props, color: Color3)
	local track = Kit.picture("bar_track", props, 0.5)
	return Kit.picture("bar_fill", { Position = UDim2.fromOffset(1, 1), Size = UDim2.new(1, -2, 1, -2), ImageColor3 = color, Parent = Kit.make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = track }) }, 0.5), track
end

-- Darkens an object toward its bottom edge.
function Kit.shade(o, amount: number?)
	local v = 255 * (1 - (amount or 0.25))
	return Kit.make("UIGradient", { Rotation = 90, Color = ColorSequence.new(rgb(255, 255, 255), rgb(v, v, v)), Parent = o })
end

-- A steel frame. Returns the frame and an inner one to put contents in.
-- inside = color.paper gives the big window, color.note gives parchment, anything else the small plate.
function Kit.board(props, inside: Color3?, edge: number?)
	local kind = inside == Kit.color.paper and "panel" or inside == Kit.color.note and "note" or "hud_plate"
	local e = kind == "hud_plate" and (edge or 7) or 18
	props.BackgroundTransparency, props.Round = 1, nil
	local outer = Kit.make("Frame", props)
	Kit.picture(kind, { Name = "Art", Size = UDim2.fromScale(1, 1), Parent = outer }, kind == "panel" and 0.6 or 0.5)
	return outer, Kit.make("Frame", { Name = "Inside", Position = UDim2.fromOffset(e, e), Size = UDim2.new(1, -e * 2, 1, -e * 2), BackgroundTransparency = 1, Parent = outer })
end

-- A chunky button. The colour picks the nearest painted one. Returns the button and its label.
local paints = { { "btn_green", "leaf" }, { "btn_amber", "honey" }, { "btn_red", "berry" }, { "btn_blue", "sky" }, { "btn_purple", "plum" } }
function Kit.button(props, color: Color3, text: string, size: number?)
	local piece = "btn_slate"
	local hue, sat = color:ToHSV()
	if sat > 0.3 then
		local best = 9
		for _, q in paints do
			local d = math.abs(Kit.color[q[2]]:ToHSV() - hue)
			d = math.min(d, 1 - d)
			if d < best then best, piece = d, q[1] end
		end
	end
	props.BackgroundTransparency, props.AutoButtonColor, props.Round = 1, false, nil
	local b = Kit.make("TextButton", props)
	local art = Kit.picture(piece, { Name = "Face", Size = UDim2.fromScale(1, 1), Parent = b }, 0.5)
	local label = Kit.make("TextLabel", { Name = "Label", Size = UDim2.new(1, -14, 1, -6), Position = UDim2.fromOffset(7, 1), Font = Kit.head, TextSize = size or 18, Text = text, TextWrapped = true, Outline = 1.5, Parent = b })
	b.MouseEnter:Connect(function() if b.Active then Kit.tween(art, 0.1, { Size = UDim2.new(1, 6, 1, 6), Position = UDim2.fromOffset(-3, -3) }) end end)
	b.MouseLeave:Connect(function() art.ImageColor3 = rgb(255, 255, 255) Kit.tween(art, 0.12, { Size = UDim2.fromScale(1, 1), Position = UDim2.new() }) end)
	b.MouseButton1Down:Connect(function() art.ImageColor3 = rgb(196, 196, 196) end)
	b.MouseButton1Up:Connect(function() art.ImageColor3 = rgb(255, 255, 255) end)
	return b, label
end

-- A keyboard key picture. It follows the device in use, and hides on touch screens.
local UIS = game:GetService("UserInputService")
function Kit.key(props, key: string, pad: string)
	props.BackgroundColor3, props.Round, props.Size, props.AutomaticSize = rgb(188, 164, 130), 7, UDim2.fromOffset(28, 30), Enum.AutomaticSize.X
	local cap = Kit.make("Frame", props)
	local art = Kit.picture("key", { Position = UDim2.fromOffset(-4, -4), Size = UDim2.new(1, 8, 1, 8), Parent = cap }, 0.4)
	if art then cap.BackgroundTransparency = 1 end
	local top = Kit.make("TextLabel", { Size = UDim2.fromOffset(28, 26), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = art and 1 or 0, BackgroundColor3 = Kit.color.card, TextColor3 = rgb(44, 40, 38), Font = Kit.head, TextSize = 17, Round = 7, Parent = cap })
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

-- A tablet's screen is nearly square, so the width decides how big everything is and there is height to spare: pieces of the screen grow by this much there
function Kit.tall(): number
	local v = workspace.CurrentCamera.ViewportSize
	return UIS.PreferredInput == Enum.PreferredInput.Touch and v.X / v.Y < 1.62 and 1.18 or 1
end

-- How much bigger a small panel has to be on this touch screen, so its buttons fit a thumb: 1 on a computer, about 1.7 on a phone
function Kit.thumb(): number
	return UIS.PreferredInput == Enum.PreferredInput.Touch and math.clamp(0.92 / scale.Scale, 1.15, 1.7) or 1
end
-- The pieces of the screen on a touch screen are drawn in the sizes of a phone 390 high, and bigger on a tablet. This is what one of its pixels is here
function Kit.zoom(): number
	return UIS.PreferredInput == Enum.PreferredInput.Touch and math.max(1 / scale.Scale, 1.35) or 1
end
-- A plain dark plate with a thin edge: what the day, the waves and the counters stand on
function Kit.pill(props, round: number?)
	props.BackgroundColor3, props.BackgroundTransparency = props.BackgroundColor3 or rgb(21, 24, 30), props.BackgroundTransparency or 0.12
	props.Round, props.Line = round or 12, props.Line or rgb(75, 81, 92)
	return Kit.make("Frame", props)
end
-- A thin bar with round ends. Returns the filling (set its Size) and the track
function Kit.line(props, color: Color3)
	props.ClipsDescendants = false
	local track = Kit.pill(props, 40)
	track.BackgroundColor3, track.BackgroundTransparency = rgb(12, 14, 18), 0.1
	local fill = Kit.make("Frame", { Name = "Fill", Size = UDim2.fromScale(1, 1), BackgroundColor3 = color, Round = 40, Parent = track })
	Kit.shade(fill, 0.26)
	return fill, track
end
-- Words that name a key, reworded for a touch screen
local TAPS = {
	{ "By day press I, then double click it", "By day tap Bag, then tap it twice" }, { "[Pp]ress K for your crates", "tap Menu, then Crates" }, { "Press K to open it", "Tap Menu, then Crates to open it" }, { " %(press J%)", " (tap Menu, then Quests)" },
	{ "Press I for", "Tap Bag for" }, { "Press M for", "Tap Map for" }, { "Press B to build", "Tap Build" }, 
	{ "press B to build", "tap Build" }, { "[Pp]ress E to place it", "tap Place it" }, { "hold E at", "hold the button at" }, { "Hold E here", "Hold the button here" }, { "Hold E by", "Hold the button by" }, { "Hold E at", "Hold the button at" }, { "Hold E to", "Hold the button to" }, { " %(%u%)", "" }, { "Right click", "The ability button" }, { "Click", "Tap" }, { "click", "tap" },
}
function Kit.say(text: string): string
	if UIS.PreferredInput ~= Enum.PreferredInput.Touch then return text end
	for _, q in TAPS do text = text:gsub(q[1], q[2]) end
	return text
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
	if Art.ITEMS[key] then return Kit.picture(key, props) end -- it has a drawn picture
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
		if m:GetAttribute("Off") then from = Vector3.new(0.75, 0.5, -0.65) end -- a pair, seen from the front corner so that one doesn't hide the other
		cam.CFrame = CFrame.lookAt(from.Unit * dist, Vector3.zero)
		cam.Parent = v
		v.CurrentCamera = cam
	end
	return v
end

-- The turret itself as a picture: a mix shows its own body and gun
function Kit.turret(id: string, props)
	if not id:match("^mix_") then return Kit.icon(require(RS.Shared.TurretLook).key(id), props) end
	local v = Kit.make("ViewportFrame", props)
	v.BackgroundTransparency = 1
	v.Ambient, v.LightColor, v.LightDirection = rgb(190, 180, 175), rgb(255, 246, 228), Vector3.new(-0.8, -1, 1)
	local m = require(RS.Shared.TurretLook).make(id)
	local box, size = m:GetBoundingBox()
	m.WorldPivot = box
	m:PivotTo(CFrame.Angles(0, math.rad(25), 0))
	m.Parent = v
	local cam = Instance.new("Camera")
	cam.FieldOfView = 30
	cam.CFrame = CFrame.lookAt(Vector3.new(0, 0.42, -1).Unit * size.Magnitude / 2 / math.tan(math.rad(15)) * 0.9, Vector3.zero)
	cam.Parent = v
	v.CurrentCamera = cam
	return v
end
-- The corner of a mixed turret's picture: the crop it shoots, or the tier of an old find
function Kit.badge(id: string, props)
	local crop = id:match("^mix_%a+_(%a+)_x")
	if crop then return Kit.picture("C_" .. crop:upper(), props) end
	local tier = not id:match("^mix_wild") and id:match("^mix_.+_(%d)$")
	return tier and Kit.picture("TIER_" .. tier, props)
end

function Kit.itemKey(id: string): string
	if id == "scrap" then return "F_SCRAP" end
	if id:match("^crate_") or Loot.look[id] then return id end
	local weapon = id:match("^weapon_(.+)")
	if weapon then return "W_" .. weapon:upper() end
	if id:match("^mix_") then return require(RS.Shared.TurretLook).key(id) end
	local rare = id:match("^rare_(.+)")
	if rare then return "E_" .. rare:upper() end
	local seed = id:match("^seed_(.+)")
	if seed then return "S_" .. seed:upper() end
	return (Kit.Assets:FindFirstChild("C_" .. id:upper()) and "C_" or "F_") .. id:upper()
end

-- Sounds: pitched variations of the sounds that ship with Roblox.
local files = {
	pop = { "action_jump.mp3", 2.4, 0.25 }, dig = { "action_jump_land.mp3", 1, 0.5 }, water = { "impact_water.mp3", 1.5, 0.3 }, coin = { "volume_slider.ogg", 1.6, 0.6 },
	click = { "volume_slider.ogg", 1.1, 0.4 }, boom = { "impact_explosion_03.mp3", 1, 0.5 }, shot = { "impact_explosion_03.mp3", 3.4, 0.22 }, thud = { "action_jump_land.mp3", 0.7, 0.8 },
	hurt = { "ouch.ogg", 0.9, 0.4 }, groan = { "action_falling.ogg", 0.4, 0.12 }, swing = { "action_jump.mp3", 1.3, 0.35 }, bell = { "volume_slider.ogg", 0.35, 1 },
	-- from the Creator Store (Pro Sound Effects, free to use). The fourth number is how long it is kept
	thunder = { "9120018411", 1, 0.7, 10 }, caw = { "9114009761", 1, 0.3, 5 }, static = { "9118027586", 1, 0.4, 3 }, voice = { "9125774615", 1, 0.3, 7 },
	anvil = { "9113447467", 1, 0.3, 3 }, creak = { "9116638731", 0.8, 0.22, 9 },
	-- a list of files means one of them at random
	pistol = { { "9117402631", "9117397684" }, 1, 0.4, 0.8 }, rifle = { { "9118173739", "9118173992", "9118173988" }, 1, 0.42, 0.8 },
	zombie = { { "9114628321", "9114628598", "9114628620", "9114628818", "9114630281" }, 1.1, 0.34, 2.1 }, mag = { "9113104176", 1, 0.3, 1.2 },
}
local moans = 0 -- zombies heard at the same moment
local playing, MOST = 0, 26 -- a big fight could ask for hundreds at once
local function asset(id: string): string return id:match("^%d+$") and "rbxassetid://" .. id or "rbxasset://sounds/" .. id end
-- a sound that goes on: wind, rain, crickets. Turn it up and down with its Volume
function Kit.loop(id: string, speed: number?)
	local player = Instance.new("AudioPlayer")
	player.Asset, player.Looping, player.Volume, player.PlaybackSpeed = asset(id), true, 0, speed or 1
	local out, w = Instance.new("AudioDeviceOutput"), Instance.new("Wire")
	w.SourceInstance, w.TargetInstance = player, out
	out.Parent, w.Parent, player.Parent = player, player, SoundService
	return player
end
function Kit.sound(name: string, at: Vector3?, pitch: number?)
	local f = files[name]
	-- sounds of the player's own hands and gun (no place) still get through when a fight fills the list
	if playing >= (at and MOST or MOST + 14) or at and (at - workspace.CurrentCamera.CFrame.Position).Magnitude > 320 then return end
	if name == "zombie" then
		if moans >= 4 then return end
		moans += 1
		task.delay(f[4], function() moans -= 1 end)
	end
	playing += 1
	local player = Instance.new("AudioPlayer")
	player.Asset = asset(type(f[1]) == "table" and f[1][math.random(#f[1])] or f[1])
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
	task.delay(f[4] or 3, function() playing -= 1 if at then holder:Destroy() else player:Destroy() end end)
end

-- the shot of a gun: each class has its own. Lasers, launchers and crate weapons keep the drawn-up one
local SHOTS = { pistol = { "pistol", 1 }, smg = { "pistol", 1.25 }, rifle = { "rifle", 1.1 }, sniper = { "rifle", 0.75 }, shotgun = { "rifle", 0.6 }, heavy = { "rifle", 0.85 } }
function Kit.shot(d, at: Vector3?)
	local s = not d.relic and not d.splash and d.rate >= 0.07 and SHOTS[d.class]
	if d.class == "smg" and not d.relic then s = SHOTS.smg end
	if s then Kit.sound(s[1], at, s[2] * (d.class == "pistol" and d.recoil > 2 and 0.8 or 1)) else Kit.sound("shot", at, d.recoil > 3 and 0.55 or d.recoil > 1 and 0.75 or 1.1) end
end

function Kit.night(): boolean return Kit.State:GetAttribute("Phase") == "Night" end
-- A wave is on: first person, weapons out, turrets locked. Before the first wave and between waves it is building time.
function Kit.fighting(): boolean return Kit.night() and not Kit.State:GetAttribute("Building") end
-- Weapons are always out during a wave, and can be drawn at other times too.
Kit.drawn = false
-- Running: held on a keyboard or gamepad, switched on and off by a tap on a phone, so the thumb stays free to look around
Kit.running = false
function Kit.sprinting(): boolean return Kit.running or Kit.Inputs.Common.Sprint:GetState() == true end
Kit.armedChanged = Instance.new("BindableEvent")
function Kit.armed(): boolean return Kit.fighting() or Kit.drawn end
-- True in the depot, the lobby everyone joins before a farm.
function Kit.hub(): boolean return Kit.State:GetAttribute("Role") == "Lobby" end
function Kit.draw(on: boolean)
	if Kit.drawn == on or Kit.fighting() or Kit.hub() then return end
	Kit.drawn = on
	Kit.armedChanged:Fire()
	task.spawn(Kit.call, "draw", on)
end
Kit.State:GetAttributeChangedSignal("Phase"):Connect(function() Kit.drawn = false end)
Kit.State:GetAttributeChangedSignal("Building"):Connect(function() Kit.drawn = false Kit.armedChanged:Fire() end)
function Kit.count(id: string): number return Kit.profile and Kit.profile.items[id] or 0 end
function Kit.call(...) return Kit.Net.Call:InvokeServer(...) end

-- True while the pointer is on a button or panel, so clicks do not also use a tool.
-- gives a button a name the tutorial's arrow can find (Client.Pointer)
function Kit.guide(b: GuiObject, name: string) b:AddTag("Guide_" .. name) return b end
function Kit.overUi(pos: Vector2): boolean
	pos -= game:GetService("GuiService"):GetGuiInset() -- mouse positions count from under the top bar here
	for _, o in Kit.player.PlayerGui:GetGuiObjectsAtPosition(pos.X, pos.Y) do
		if o:IsA("GuiButton") or o:GetAttribute("Solid") then return true end
	end
	return false
end

return Kit
