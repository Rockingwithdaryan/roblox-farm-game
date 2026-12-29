-- Opens the loot caches on this player's own screen: the latch, the lid, a puff of dust and the sound. Everyone opens their own, so a chest
-- one player has emptied is still shut for the others.
local RunService = game:GetService("RunService")
local Tags = game:GetService("CollectionService")
local RS = game:GetService("ReplicatedStorage")
local Look = require(RS.Shared.Caches)
local Kit = require(script.Parent.Kit)
local V, CF, rad = Vector3.new, CFrame.new, math.rad
local Caches = {}

local known = {} -- [model] = its parts, where they sit when shut, and how far open it is

local function pose(k, t: number)
	local lid, latch = Look.pose(k.look, t)
	local s = k.scale
	local turned = k.home * CF(Look.Hinge * s) * CFrame.Angles(rad(lid), 0, 0)
	k.lid.CFrame = turned * k.lidRest
	k.latch.CFrame = turned * CF(Look.Latch * s) * CFrame.Angles(rad(latch), 0, 0) * k.latchRest
end
local function learn(model: Model)
	local base = model:WaitForChild("base", 10)
	local holder = model:WaitForChild("lid", 10)
	local lid, latch = holder and holder:WaitForChild("lid", 10), holder and holder:WaitForChild("latch", 10)
	if not base or not lid or not latch or not model:IsDescendantOf(workspace) then return end
	local home, s = model:GetPivot(), model:GetScale()
	local hinge = home * CF(Look.Hinge * s)
	known[model] = { look = model:GetAttribute("Look"), scale = s, home = home, base = base, lid = lid, latch = latch, fresh = true,
		lidRest = hinge:ToObjectSpace(lid.CFrame), latchRest = (hinge * CF(Look.Latch * s)):ToObjectSpace(latch.CFrame) }
end

local function dust(k)
	local a = Instance.new("Attachment")
	a.WorldCFrame = k.home * CF(0, 1.75 * k.scale, -0.5 * k.scale)
	local p = Instance.new("ParticleEmitter")
	p.Enabled, p.Texture = false, Look.Dust
	p.FlipbookLayout, p.FlipbookMode = Enum.ParticleFlipbookLayout.Grid4x4, Enum.ParticleFlipbookMode.OneShot
	p.Color = ColorSequence.new(Color3.fromRGB(196, 178, 150))
	p.Size = NumberSequence.new(2.2 * k.scale, 4 * k.scale)
	p.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(0.6, 0.6), NumberSequenceKeypoint.new(1, 1) })
	p.Lifetime, p.Speed, p.SpreadAngle = NumberRange.new(0.65, 0.95), NumberRange.new(0.3, 1.4), Vector2.new(60, 60)
	p.Rotation, p.LightEmission, p.LightInfluence = NumberRange.new(0, 360), 0, 1
	p.Parent = a
	a.Parent = workspace.Terrain
	p:Emit(3)
	task.delay(2, a.Destroy, a)
end
local function sound(k)
	local at, id = k.home.Position, Look.Sounds[k.look]
	if id then
		local s = Instance.new("Sound")
		s.SoundId, s.Volume, s.RollOffMaxDistance, s.Parent = id, 0.8, 70, k.base
		s:Play()
		s.Ended:Once(function() s:Destroy() end)
		return
	end
	Kit.sound("click", at, 0.7)
	task.delay(0.12, Kit.sound, "thud", at, 2.2)
	task.delay(0.8, Kit.sound, "thud", at, 1.1)
end

local function open(k)
	k.opening = os.clock()
	sound(k)
	task.delay(0.25, dust, k)
end
local function after(k, shown: boolean)
	local prompt, light = k.base:FindFirstChildWhichIsA("ProximityPrompt"), k.base:FindFirstChildWhichIsA("PointLight")
	-- nothing left inside: no prompt and no light on this screen
	if prompt then prompt.Enabled = not shown end
	if light then light.Enabled = not shown end
end

function Caches.start()
	-- the dust has to be there before the first lid opens
	task.spawn(function()
		local p = Instance.new("ParticleEmitter")
		p.Texture = Look.Dust
		game:GetService("ContentProvider"):PreloadAsync({ p })
	end)
	for _, m in Tags:GetTagged("Cache") do task.spawn(learn, m) end
	Tags:GetInstanceAddedSignal("Cache"):Connect(learn)
	Tags:GetInstanceRemovedSignal("Cache"):Connect(function(m) known[m] = nil end)
	RunService.PreRender:Connect(function()
		for _, k in known do
			if k.opening then
				local t = os.clock() - k.opening
				pose(k, t)
				if t >= Look.Length then k.opening = nil end
			end
		end
	end)
	task.spawn(function()
		while true do
			local done = Kit.profile and Kit.profile.chests
			if done then
				for m, k in known do
					local now = done[m.Name] == true
					if now ~= k.open or k.fresh then
						-- one that was emptied earlier is already open when it comes into view
						if now and not k.fresh then open(k) else k.opening = nil pose(k, now and Look.Length or 0) end
						k.open, k.fresh = now, false
					end
					after(k, now)
				end
			end
			task.wait(0.1)
		end
	end)
end

return Caches
