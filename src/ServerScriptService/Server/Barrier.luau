-- The night barrier: from nightfall to dawn no player can leave the arena. Zombies, shots and the camera pass through it.
local Players = game:GetService("Players")
local C = require(game:GetService("ReplicatedStorage").Shared.Config)
local Data = require(script.Parent.Data)
local B = { on = false }
local FLAT = Vector3.new(1, 0, 1)
local R, SIDES, HIGH = C.WallRadius + 3, 60, 300
local walls = {}

function B.setup()
	local all = Instance.new("Folder")
	all.Name = "NightWall"
	local wide = 2 * (R + 2) * math.tan(math.pi / SIDES) + 0.6
	for i = 1, SIDES do
		local a = i / SIDES * math.pi * 2
		local p = Instance.new("Part")
		p.Name, p.Size, p.Anchored, p.Transparency = "Wall", Vector3.new(wide, HIGH, 4), true, 1
		p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
		local at = Vector3.new(math.cos(a) * R, C.Ground + HIGH / 2 - 20, math.sin(a) * R)
		p.CFrame = CFrame.lookAlong(at, -at * FLAT)
		p.Parent = all
		walls[i] = p
	end
	all.Parent = workspace
end

-- The way back in for anyone found outside: through the nearest gate
local function home(pos: Vector3): Vector3
	local best = C.Gates[1]
	for _, g in C.Gates do if g.dir:Dot(pos) > best.dir:Dot(pos) then best = g end end
	return best.dir * (C.WallRadius - 40) + Vector3.new(0, C.Ground + 4, 0)
end
function B.set(on: boolean)
	B.on = on
	for _, p in walls do p.CanCollide = on end
	local posts = workspace.Farm:FindFirstChild("BarrierPosts")
	if posts then for _, l in posts:GetDescendants() do if l:IsA("Light") then l.Enabled = on end end end
	if not on then return end
	task.spawn(function()
		while B.on do
			for _, plr in Players:GetPlayers() do
				local char = plr.Character
				local pos = char and char:GetPivot().Position
				if pos and (pos * FLAT).Magnitude > R + 6 then
					local at = home(pos)
					pcall(function() plr:RequestStreamAroundAsync(at, 2) end)
					if B.on and char.Parent then
						char:PivotTo(CFrame.lookAlong(at, -at * FLAT))
						Data.toast(plr, "The barrier brought you back to the arena. It opens again at dawn")
					end
				end
			end
			task.wait(0.5)
		end
	end)
end
return B
