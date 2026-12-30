-- What a player sees of the things that can be searched: a glint while something is inside, a shake and a sound while searching,
-- the lid or door open and the glint gone once it is empty. All of it is this player's own view.
local Tags = game:GetService("CollectionService")
local Prompts = game:GetService("ProximityPromptService")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local S = require(RS.Shared.Scav)
local State = game:GetService("ReplicatedStorage").State
local C = require(RS.Shared.Config)
local Kit = require(script.Parent.Kit)
local Hud = require(script.Parent.Hud)
local M = {}
local known = {} -- [model] = { parts, glint, empty }
local busy

local function learn(m: Model)
	local kind = S.Kinds[m:GetAttribute("Kind")]
	if not known[m] and kind and m:IsDescendantOf(workspace) then known[m] = { kind = kind } end
end
-- its parts come and go with the distance. True while they are here
local function here(m: Model, k): boolean
	local core = m.PrimaryPart
	if core and core == k.core then return true end
	if not core and not k.core then return false end
	k.core, k.empty, k.glint, k.shut = core, nil, nil, nil
	if core then k.at, k.home = core.Position, m:GetPivot() end
	return core ~= nil
end
-- a slow rising glint. Made only for things close by
local function glint(k): ParticleEmitter
	local p = Instance.new("ParticleEmitter")
	p.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	local tint = k.kind.secure and Color3.fromRGB(255, 190, 70) or Color3.fromRGB(255, 226, 150)
	p.Color = ColorSequence.new(tint)
	p.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 0.95), NumberSequenceKeypoint.new(1, 0) })
	p.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.25, 0.1), NumberSequenceKeypoint.new(1, 1) })
	p.Lifetime, p.Rate, p.Speed = NumberRange.new(1.1, 1.8), k.kind.secure and 14 or 9, NumberRange.new(0.8, 2.4)
	p.SpreadAngle, p.LightEmission, p.LightInfluence = Vector2.new(50, 50), 1, 0
	p.Rotation, p.RotSpeed = NumberRange.new(0, 360), NumberRange.new(-60, 60)
	p.Parent = k.core
	return p
end
-- loose pieces are named loot, a lid or door is a model named door with its pivot on the hinge
local function look(m: Model, k, empty: boolean)
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") and d.Name == "loot" then d.LocalTransparencyModifier = empty and 1 or 0 end
	end
	local door = m:FindFirstChild("door")
	if door and door:IsA("Model") then
		k.shut = k.shut or door:GetPivot()
		local t = door:GetAttribute("Swing") or Vector3.new(0, 95, 0)
		door:PivotTo(empty and k.shut * CFrame.Angles(math.rad(t.X), math.rad(t.Y), math.rad(t.Z)) or k.shut)
	end
end
local function puff(at: Vector3)
	local a = Instance.new("Attachment")
	a.WorldPosition = at
	local p = Instance.new("ParticleEmitter")
	p.Enabled, p.Texture, p.Color = false, "rbxasset://textures/particles/smoke_main.dds", ColorSequence.new(Color3.fromRGB(176, 160, 134))
	p.Size, p.Transparency = NumberSequence.new(1, 3), NumberSequence.new(0.55, 1)
	p.Lifetime, p.Speed, p.SpreadAngle = NumberRange.new(0.5, 0.9), NumberRange.new(1, 4), Vector2.new(180, 180)
	p.Parent = a
	a.Parent = workspace.Terrain
	p:Emit(9)
	task.delay(1.5, a.Destroy, a)
end

function M.start()
	for _, m in Tags:GetTagged("Scav") do task.spawn(learn, m) end
	Tags:GetInstanceAddedSignal("Scav"):Connect(learn)
	Tags:GetInstanceRemovedSignal("Scav"):Connect(function(m) known[m] = nil end)

	Prompts.PromptButtonHoldBegan:Connect(function(prompt)
		local m = prompt:FindFirstAncestorWhichIsA("Model")
		local k = m and known[m]
		if k and here(m, k) then busy = { m = m, k = k, prompt = prompt, next = 0 } end
	end)
	local function stop(prompt)
		if busy and busy.prompt == prompt then
			busy.m:PivotTo(busy.k.home)
			busy = nil
		end
	end
	Prompts.PromptButtonHoldEnded:Connect(stop)
	Prompts.PromptHidden:Connect(stop)
	RunService.PreRender:Connect(function()
		if not busy then return end
		if not busy.m.Parent then busy = nil return end
		local t = os.clock()
		busy.m:PivotTo(busy.k.home * CFrame.Angles(math.sin(t * 34) * 0.012, 0, math.sin(t * 27) * 0.02))
		if t > busy.next then
			busy.next = t + 0.3
			Kit.sound(busy.k.kind.sound, busy.k.at, 1.5)
		end
	end)

	task.spawn(function()
		while true do
			task.wait(0.25)
			local p, eye = Kit.profile, workspace.CurrentCamera.CFrame.Position
			if p then
				local day = not Kit.night()
				for m, k in known do
					if not here(m, k) then continue end
					local empty = S.wait(p, m.Name) > 0
					if k.empty ~= empty and not (busy and busy.m == m) then
						k.empty = empty
						look(m, k, empty)
					end
					local prompt = k.core:FindFirstChildOfClass("ProximityPrompt")
					local room = m:GetAttribute("Behind")
					local can = not empty and (not room or State:GetAttribute("Solved_" .. room) == true)
					if prompt and prompt.Enabled ~= can then prompt.Enabled = can end
					local show = can and day and (k.at - eye).Magnitude < S.Glint
					if show and not k.glint then k.glint = glint(k) elseif not show and k.glint then k.glint:Destroy() k.glint = nil end
				end
			end
		end
	end)
end

-- what came out, one line after another above the thing itself
function M.found(_key: string, at: Vector3, items)
	puff(at)
	if #items == 0 then
		Kit.sound("click", at, 0.7)
		return Hud.gain("Empty", at, Color3.fromRGB(190, 180, 165))
	end
	local list = {}
	for _, q in items do if q[1] ~= "ammo" and q[1] ~= "bandage" then table.insert(list, q) end end
	Hud.loot(list)
	for i, q in items do
		if q[1] ~= "ammo" and q[1] ~= "bandage" then task.delay((i - 1) * 0.25, Kit.sound, "coin", nil, 1 + i * 0.1) continue end
		task.delay((i - 1) * 0.35, function()
			Kit.sound("coin", nil, 1 + i * 0.1)
			local text = q[1] == "ammo" and "Spare ammo" or q[1] == "bandage" and "Bandages: +" .. S.Bandage .. " health until morning" or "+" .. q[2] .. " " .. C.itemName(q[1])
			Hud.gain(text, at + Vector3.new(0, (i - 1) * 1.2, 0), q[1]:match("^rare_") and Color3.fromRGB(255, 200, 90) or nil)
		end)
	end
end
return M
