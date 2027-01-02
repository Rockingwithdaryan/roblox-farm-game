-- The right click ability on screen: its picture, the ring that fills while it cools down, and the seconds left.
-- On a computer it stands beside the weapon slots, on a phone it is the aim button itself.
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local C = require(RS.Shared.Config)
local Art = require(RS.Shared.EffectArt)
local Kit = require(script.Parent.Kit)
local Glow = require(script.Parent.Glow)
local Arcana = require(script.Parent.Arcana)
local make, col = Kit.make, Kit.color
local B = {}
local PICTURE = { basilisk = "light_rays", ripsaw = "spark_arc", leviathan = "shockwave", requiem = "lens_flare", cindermaw = "bh_burst", eventide = "bh_ring", sunfall = "hit_feather", encore = "hit_pulse", hivequeen = "hit_honey", bloodmoon = "hit_petal", stormbell = "spark_glint" }

-- a ring made of two halves, each shown through a window of half the width. Returns set(share, color)
local function dial(parent, thick: number)
	local half = {}
	for i = 0, 1 do
		local window = make("Frame", { Position = UDim2.fromScale(i * 0.5, 0), Size = UDim2.fromScale(0.5, 1), BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = 4, Parent = parent })
		local disc = make("Frame", { AnchorPoint = Vector2.new(i, 0.5), Position = UDim2.new(i == 1 and 1 or 0, i == 1 and -thick or thick, 0.5, 0), Size = UDim2.new(2, -thick * 2, 1, -thick * 2), BackgroundTransparency = 1, Round = 400, ZIndex = 4, Parent = window })
		local line = make("UIStroke", { Thickness = thick, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = disc })
		local g = Instance.new("UIGradient")
		g.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(0.501, 1), NumberSequenceKeypoint.new(1, 1) })
		g.Parent = line
		half[i] = { line = line, grad = g }
	end
	return function(n: number, color: Color3)
		local a = math.clamp(n, 0, 1) * 360
		half[1].grad.Rotation = math.min(a, 180) -- the right half fills first, from the top down
		half[0].grad.Rotation = 180 + math.clamp(a - 180, 0, 180)
		for i = 0, 1 do half[i].line.Color = color end
	end
end
local function face(parent, scale: number)
	local art = Glow.art("bh_ring", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(scale, scale), ZIndex = 3, Visible = false, Parent = parent })
	local left = make("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 0.5), TextSize = 20, Font = Kit.head, Outline = 2, ZIndex = 5, Text = "", Visible = false, Parent = parent })
	local ring = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 4, Visible = false, Parent = parent })
	return { art = art, left = left, ring = ring, set = dial(ring, 4) }
end
local function draw(f, id: string?, d)
	local on = d ~= nil and d.alt ~= nil
	f.art.Visible, f.left.Visible, f.ring.Visible = on, on, on
	if not on then f.id = nil return end
	if f.id ~= id then
		f.id, f.wait = id, false
		f.art.Image = Art[PICTURE[id] or "bh_ring"]
	end
	local left = Arcana.cooling(id)
	local ready = left <= 0
	f.set(ready and 1 or 1 - left / d.alt.cool, ready and col.gold or d.color)
	f.art.ImageColor3 = ready and d.color:Lerp(Color3.new(1, 1, 1), 0.25) or Color3.fromRGB(90, 90, 90)
	f.left.Text = ready and "" or tostring(math.ceil(left))
	if ready and f.wait then Kit.sound("bell", nil, 2.4) end -- it can be used again
	f.wait = not ready
end

-- pad: the phone's aim button. sight: the crosshair picture on it. held(): the weapon in hand
function B.start(pad, sight, held)
	local box = make("Frame", { Name = "AltBadge", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 458, 1, -10), Size = UDim2.fromOffset(58, 58), BackgroundColor3 = col.bg, BackgroundTransparency = 0.35, Round = 40, Visible = false, Parent = Kit.gui })
	local name = make("TextLabel", { Position = UDim2.new(1, 8, 0, 8), Size = UDim2.fromOffset(220, 20), Font = Kit.head, TextSize = 16, TextXAlignment = Enum.TextXAlignment.Left, Outline = 2, Parent = box })
	local key = make("TextLabel", { Position = UDim2.new(1, 8, 0, 28), Size = UDim2.fromOffset(220, 18), TextSize = 13, TextColor3 = col.dim, TextXAlignment = Enum.TextXAlignment.Left, Outline = 1.5, Text = "Right click", Parent = box })
	local pc, phone = face(box, 0.72), face(pad, 0.62)
	game:GetService("RunService").Heartbeat:Connect(function()
		local id = Kit.armed() and held() or nil
		local d = id and C.Weapons[id]
		local has = d ~= nil and d.alt ~= nil
		local touch = UIS.PreferredInput == Enum.PreferredInput.Touch
		if sight then sight.Visible = not has end
		box.Visible = has and not touch
		if touch then draw(phone, id, d) else
			draw(phone, nil, nil)
			draw(pc, id, d)
			if has then
				name.Text, name.TextColor3 = d.alt.name, d.color:Lerp(Color3.new(1, 1, 1), 0.35)
				key.Text = UIS.PreferredInput == Enum.PreferredInput.Gamepad and "Left trigger" or "Right click"
			end
		end
	end)
end
return B
