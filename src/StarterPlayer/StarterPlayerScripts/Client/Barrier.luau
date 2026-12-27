-- What the night barrier looks like: a shimmer on the wall when you come near, and a ripple where you touch it.
local RunService = game:GetService("RunService")
local C = require(game:GetService("ReplicatedStorage").Shared.Config)
local Kit = require(script.Parent.Kit)
local Hud = require(script.Parent.Hud)
local G = require(script.Parent.Glow)
local B = {}
local FLAT = Vector3.new(1, 0, 1)
local PINK = Color3.fromRGB(255, 120, 200)
local R, COUNT, WIDE, HIGH, SEEN = C.WallRadius + 1, 13, 12, 72, 58

function B.start()
	local bin = Instance.new("Folder")
	bin.Name = "BarrierLook"
	local panes = {}
	for i = 1, COUNT do
		local p = Instance.new("Part")
		p.Size, p.Anchored, p.Transparency = Vector3.new(WIDE + 0.1, HIGH, 0.1), true, 1
		p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
		local t = Instance.new("Texture")
		t.Texture, t.Face, t.StudsPerTileU, t.StudsPerTileV, t.Transparency = Kit.Art.SHEETS.w, Enum.NormalId.Front, 18, 18, 1
		t.ZIndex, t.Parent = 2, p
		p.Parent = bin
		panes[i] = { part = p, look = t }
	end
	local shown, touched = false, 0
	RunService.PreRender:Connect(function()
		local root = Kit.player.Character and Kit.player.Character:FindFirstChild("HumanoidRootPart")
		local pos = root and root.Position * FLAT
		local gap = pos and R - pos.Magnitude or 999
		local near = Kit.night() and not Kit.hub() and gap < SEEN and pos.Magnitude > 1
		if not near then
			if shown then shown = false bin.Parent = nil end
			return
		end
		if not shown then shown = true bin.Parent = workspace end
		local now = os.clock()
		local step = WIDE / R
		-- the panes keep to fixed places on the ring, so the pattern stands still while the player moves
		local mid = math.floor(math.atan2(pos.Z, pos.X) / step + 0.5)
		for i, q in panes do
			local k = mid + i - (COUNT + 1) / 2
			local a = k * step
			local at = Vector3.new(math.cos(a) * R, 0, math.sin(a) * R)
			q.part.CFrame = CFrame.lookAlong(at + Vector3.new(0, C.Ground + HIGH / 2 - 3, 0), -at)
			local clear = math.clamp((at - pos).Magnitude / (SEEN + 12), 0, 1)
			q.look.Transparency = 1 - (1 - clear) ^ 1.6 * (0.75 + math.sin(now * 2.4 + k * 0.8) * 0.16)
			q.look.OffsetStudsU, q.look.OffsetStudsV = k * WIDE % 18, now * 1.2 % 18
		end
		if gap < 5 and now - touched > 0.9 then
			touched = now
			local out = pos.Unit
			G.wave(out * (R - 0.4) + Vector3.new(0, root.Position.Y, 0), 0.6, 11, PINK, 0.8, -out, 0.8)
			Kit.sound("bell", nil, 2.4)
			Hud.stay()
		end
	end)
end
return B
