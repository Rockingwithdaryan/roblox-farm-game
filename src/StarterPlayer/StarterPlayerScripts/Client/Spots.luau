-- Floating labels over the places a player can use, so nothing has to be found by accident. Also the missing planks at night and what each power-up does.
local RS = game:GetService("ReplicatedStorage")
local C = require(RS.Shared.Config)
local Loot = require(RS.Shared.Loot)
local Kit = require(script.Parent.Kit)
local make, col, State = Kit.make, Kit.color, Kit.State
local Spots = {}

local function label(at: BasePart?, icon: string?, name: string, sub: string, color: Color3?, far: number, up: number)
	local k = math.clamp(workspace.CurrentCamera.ViewportSize.Y / 640, 0.7, 1) -- smaller on a phone
	local b = make("BillboardGui", { Size = UDim2.fromOffset(300 * k, 46 * k), StudsOffsetWorldSpace = Vector3.new(0, up, 0), MaxDistance = far, ResetOnSpawn = false, Adornee = at, Parent = Kit.player:WaitForChild("PlayerGui") })
	make("UIScale", { Scale = k, Parent = b })
	if icon then Kit.picture(icon, { Position = UDim2.fromOffset(0, 4), Size = UDim2.fromOffset(38, 38), Parent = b }) end
	local x = icon and 44 or 0
	local align = icon and Enum.TextXAlignment.Left or Enum.TextXAlignment.Center
	local head = make("TextLabel", { Position = UDim2.fromOffset(x, 2), Size = UDim2.new(1, -x, 0, 24), Font = Kit.head, TextSize = 19, Text = name, TextColor3 = color or col.gold, TextXAlignment = align, Outline = 2, Parent = b })
	local under = make("TextLabel", { Position = UDim2.fromOffset(x, 25), Size = UDim2.new(1, -x, 0, 18), TextSize = 15, Text = Kit.say(sub), TextColor3 = col.text, TextXAlignment = align, Outline = 1.5, Parent = b })
	return b, head, under
end

function Spots.start()
	-- Far parts of the map are not loaded on the player's side, so nothing here may wait for a part. The loop below ties each label to its part once it is there.
	local function find(...)
		local at: Instance? = workspace:FindFirstChild("Farm")
		for _, name in { ... } do at = at and at:FindFirstChild(name) end
		return at
	end
	local list = {}
	-- when: "Day", "Night" or nil for always
	local function spot(name, icon, title, sub, far, up, when, color)
		table.insert(list, { gui = label(nil, icon, title, sub, color, far, up), when = when, name = name })
	end
	spot("Bin", "icon_sell", "Sell crops", "Turn your harvest into coins", 90, 13, "Day")
	spot("Mixer", "icon_cauldron", "Cauldron", "Mix crops into turrets", 90, 12, "Day", Color3.fromRGB(255, 170, 215))
	spot("Shed", "icon_scrap", "Workshop", "Spend scrap on upgrades for the farm", 90, 12, "Day")
	for i, f in C.Fields do if f.cost > 0 then spot("Field" .. i, "icon_seeds", "More farmland", "Clear this field for " .. f.cost .. " coins", 60, 14, "Day", Color3.fromRGB(150, 225, 120)) end end
	spot("Crate", "icon_weapon", "Mystery box", "Hold E by the box: " .. Loot.Box.cost .. " coins", 110, 20, nil, Color3.fromRGB(190, 160, 255))
	spot("Tree", "icon_tree", "Sunburst ready", "Hold E here to burn every zombie", 160, 8, "Night", Color3.fromRGB(255, 170, 205))

	-- missing planks
	local gates = {}
	for _, g in C.Gates do
		local gui, head, sub = label(nil, "icon_shield", g.name .. " gate", "", Color3.fromRGB(255, 170, 90), 150, -4)
		gates[g.name] = { gui = gui, sub = sub, head = head, name = g.name }
	end
	-- what a glowing orb does, before it is picked up
	local function orb(part)
		if part.Name == "AmmoDrop" then
			local gui = label(part, "icon_ammo", "Ammo", "Walk over it", Color3.fromRGB(255, 205, 120), 170, 4)
			part.Destroying:Once(function() gui:Destroy() end)
		end
		if part.Name ~= "PowerUp" then return end
		task.wait()
		local text = part:GetAttribute("Text") or ""
		local gui = label(part, nil, text:match("^[^:]+") or "Power-up", text:match(":%s*(.+)$") or "Walk over it to use it", part.Color:Lerp(Color3.new(1, 1, 1), 0.3), 160, 4)
		part.Destroying:Once(function() gui:Destroy() end)
	end
	workspace.ChildAdded:Connect(orb)

	task.spawn(function()
		while true do
			local hub, night, busy = Kit.hub(), Kit.night(), Kit.gui:GetAttribute("Placing") or Kit.gui:GetAttribute("Building")
			for _, s in list do
				s.gui.Adornee = find("Spots", s.name)
				s.gui.Enabled = not hub and not busy and (s.when == nil or (s.when == "Night") == night) and (s.name ~= "Tree" or Kit.fighting() and (State:GetAttribute("Sun") or 0) >= C.Tree.pulseNeed) and not (s.name:sub(1, 5) == "Field" and State:GetAttribute(s.name))
			end
			for name, g in gates do
				local model = find("Gates", name)
				g.gui.Adornee = find("Gates", name, "Blocker")
				local have = model and model:GetAttribute("Planks") or 0
				g.gui.Enabled = night and not hub and have < C.PlanksPerGate
				g.head.Text = have == 0 and g.name .. " gate is open!" or g.name .. " gate"
				g.sub.Text = Kit.say(have .. " of " .. C.PlanksPerGate .. " planks. Hold E here to repair it")
			end
			task.wait(0.4)
		end
	end)
end

return Spots
