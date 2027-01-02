--!nocheck
-- Try the melee effects: press Play, then 1 to 6 for a weapon and click to swing. Without a click it swings by itself. Not part of the game.
local RunService, UIS = game:GetService("RunService"), game:GetService("UserInputService")
local kit = game:GetService("ReplicatedStorage"):WaitForChild("MeleeFx")
local Hands, Art = require(kit.Hands), require(kit.SlashArt)
local stage = workspace:WaitForChild("Melee effects")
local cam = workspace.CurrentCamera
local ORDER = { "pitchfork", "broadsword", "battleaxe", "hedgefang", "katana", "backfire" }
local NAMES = { pitchfork = "Field Axe", broadsword = "Broadsword", battleaxe = "Battle Axe", hedgefang = "Hedgefang", katana = "Katana", backfire = "Backfire" }
local RATE = { pitchfork = 0.6, broadsword = 0.72, battleaxe = 0.95, hedgefang = 0.28, katana = 0.46, backfire = 0.38 }
local EYE = stage.Eye.CFrame

local gui = Instance.new("ScreenGui")
gui.ResetOnSpawn, gui.IgnoreGuiInset = false, true
local text = Instance.new("TextLabel")
text.AnchorPoint, text.Position, text.Size, text.BackgroundTransparency = Vector2.new(0.5, 0), UDim2.fromScale(0.5, 0.05), UDim2.fromOffset(900, 44), 1
text.Font, text.TextSize, text.TextColor3, text.TextStrokeTransparency, text.Parent = Enum.Font.GothamBold, 26, Color3.new(1, 1, 1), 0.3, gui
gui.Parent = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")

local function arm()
	local p = Instance.new("Part")
	p.Size, p.Color, p.Material, p.Anchored, p.CanCollide, p.CastShadow = Hands.ArmSize, Color3.fromRGB(86, 74, 60), Enum.Material.SmoothPlastic, true, false, false
	p.Parent = cam
	return p
end
local arms = { arm(), arm() }
local held, rel, now = nil, nil, 1
local function pick(i)
	now = i
	local id = ORDER[i]
	if held then held:Destroy() end
	held = kit.Weapons[id]:Clone()
	-- from the hand to each piece, the way Client.Night does it
	local back = Hands.base(id) * CFrame.new(Hands.motions[id].zero):Inverse() * held:GetPivot():Inverse()
	rel = {}
	for _, p in held:GetDescendants() do if p:IsA("BasePart") then
		rel[p] = { back * p.CFrame, p.Name:find("left") and "off" or nil, p.Name:find("piston") ~= nil }
	end end
	held.Parent = cam
	Hands.set(id)
	text.Text = ("%d  %s      keys 1 to 6: weapon      click: swing"):format(i, NAMES[id])
end
local zombies = stage.Zombies:GetChildren()
local homes, knock = {}, {}
for _, z in zombies do homes[z], knock[z] = z:GetPivot(), { p = Vector3.zero, v = Vector3.zero } end
local target = stage.Zombies.Front

local blow, busy, lastClick = 0, 0, -99
local stick, shake, zoom = 0, Vector3.zero, 0
local BITE = { pitchfork = 0.45, broadsword = 0.6, battleaxe = 1, hedgefang = 0.3, katana = 0.5, backfire = 0.7 }
local function swing()
	if os.clock() < busy then return end
	local id = ORDER[now]
	blow = blow % Hands.blows() + 1
	local n, last = blow, blow == Hands.blows()
	local lands = Hands.swing(n)
	local b = Hands.blow(id, n)
	busy = os.clock() + RATE[id] * (last and (id == "hedgefang" or id == "backfire") and 2 or 1)
	local sides = b.who == "both" and { 1, -1 } or { b.who == "left" and -1 or 1 }
	for _, side in sides do Art.swing(id, n, lands, side, function() return EYE end) end
	task.delay(lands, function()
		local side = sides[1]
		local way = Hands.path(id, n, b.hit + 0.02, 3, 0, side) - Hands.path(id, n, b.hit - 0.02, 3, 0, side)
		way = EYE:VectorToWorldSpace(way.Unit)
		if id == "backfire" then way = EYE.LookVector end
		local home = homes[target].Position
		local at = home + Vector3.new(0, 3.6, 0) - EYE.LookVector * 0.9
		Art.hit(id, at, way, EYE, last, home)
		local w = BITE[id] * (last and 1.4 or 1)
		stick = 0.02 + w * 0.045
		zoom = -1 - w * 2
		Hands.stick(stick)
		shake = Vector3.new(way.X, way.Y, 0) * w * 0.1
		for _, z in id == "hedgefang" and { target } or zombies do
			knock[z].v += (way * 0.5 + EYE.LookVector) * Vector3.new(1, 0, 1) * (z == target and 1 or 0.5) * (6 + w * 9)
		end
	end)
end
UIS.InputBegan:Connect(function(i)
	local k = i.KeyCode.Value - Enum.KeyCode.One.Value + 1
	if k >= 1 and k <= #ORDER then pick(k) blow = 0 busy = 0 lastClick = os.clock() end
	if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then lastClick = os.clock() swing() end
end)
pick(1)
kit:SetAttribute("Pick", 1)
kit:GetAttributeChangedSignal("Pick"):Connect(function() pick(kit:GetAttribute("Pick")) blow = 0 end)
RunService.PreRender:Connect(function(dt)
	if os.clock() - lastClick > 6 or kit:GetAttribute("Auto") then
		swing()
	elseif UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) then swing() end
	cam.CameraType, cam.FieldOfView = Enum.CameraType.Scriptable, 70 + zoom
	zoom *= math.exp(-12 * dt)
	shake *= math.exp(-14 * dt)
	local look = EYE * CFrame.new(shake) * CFrame.Angles(shake.Y * 0.1, -shake.X * 0.1, 0)
	cam.CFrame = look
	local id = ORDER[now]
	local q = { run = false, walk = 0, sway = Vector2.zero, draw = 0, aim = 0 }
	local gun, parts, lh, rh = Hands.step(dt, q)
	for p, r in rel do
		local move = r[3] and (r[2] and parts.off_ram or parts.ram) or r[2] and parts.off or CFrame.identity
		p.CFrame = look * gun * move * r[1]
	end
	arms[1].CFrame, arms[2].CFrame = look * lh, look * rh
	for z, k in knock do
		k.v += (-k.p * 60 - k.v * 9) * dt
		k.p += k.v * dt
		z:PivotTo(homes[z] * CFrame.new(homes[z]:VectorToObjectSpace(k.p)) * CFrame.Angles(k.p.Z * 0.12, 0, -k.p.X * 0.12))
	end
end)
