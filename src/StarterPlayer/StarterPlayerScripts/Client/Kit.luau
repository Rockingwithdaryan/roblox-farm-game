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

-- A slowly turning 3D picture of any asset.
function Kit.icon(key: string, props)
	local v = Kit.make("ViewportFrame", props)
	v.BackgroundTransparency = props.BackgroundTransparency or 1
	v.Ambient, v.LightColor, v.LightDirection = rgb(190, 180, 170), rgb(255, 245, 225), Vector3.new(-1, -1.4, 0.8)
	local src = Kit.Assets:FindFirstChild(key)
	if src then
		local m = src:Clone()
		local _, size = m:GetBoundingBox()
		m:PivotTo(CFrame.new())
		m.Parent = v
		local cam = Instance.new("Camera")
		cam.FieldOfView = 30
		local dist = size.Magnitude / 2 / math.tan(math.rad(15)) * 0.92
		local from = key:sub(1, 2) == "W_" and Vector3.new(1, 0.15, -0.25) or Vector3.new(-0.5, 0.35, -1)
		cam.CFrame = CFrame.lookAt(from.Unit * dist, Vector3.zero)
		cam.Parent = v
		v.CurrentCamera = cam
	end
	return v
end

function Kit.itemKey(id: string): string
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
