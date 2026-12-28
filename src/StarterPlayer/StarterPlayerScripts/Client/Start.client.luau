-- Starts the client and routes messages from the server.
local StarterGui = game:GetService("StarterGui")
local UIS = game:GetService("UserInputService")
local RS = game:GetService("ReplicatedStorage")
local C = require(RS:WaitForChild("Shared"):WaitForChild("Config"))
local State = RS:WaitForChild("State")
if not State:GetAttribute("Phase") then State:GetAttributeChangedSignal("Phase"):Wait() end
local Client = script.Parent
local Kit = require(Client:WaitForChild("Kit"))
local Hud = require(Client:WaitForChild("Hud"))
local Fx = require(Client:WaitForChild("Fx"))
local Puppets = require(Client:WaitForChild("Puppets"))
local Day = require(Client:WaitForChild("Day"))
local Night = require(Client:WaitForChild("Night"))
local Menus = require(Client:WaitForChild("Menus"))
local Rewards = require(Client:WaitForChild("Rewards"))
local Intro = require(Client:WaitForChild("Intro"))
local Lobby = require(Client:WaitForChild("Lobby"))
local Barrier = require(Client:WaitForChild("Barrier"))
require(Client:WaitForChild("Box"))
require(Client:WaitForChild("Bag"))
require(Client:WaitForChild("TitanFx"))
require(Client:WaitForChild("Atlas"))
local Compass = require(Client:WaitForChild("Compass"))
local Build = require(Client:WaitForChild("Build"))
local make, col = Kit.make, Kit.color

pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false) end)
pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false) end)

local push = {}
function push.Profile(p)
	local gained = Kit.profile and p.coins - Kit.profile.coins or 0
	Kit.profile = p
	local glow = require(Client.Glow)
	glow.calm = p.calm == true
	glow.lowParticles = p.lowParticles == true
	glow.bloodOff = p.bloodOff == true
	if gained > 0 and not Kit.night() then Kit.sound("coin") end
	Hud.refresh()
	Menus.refresh()
	Build.refresh()
	Rewards.refresh()
	Night.refresh()
	Puppets.refreshHearts()
end
function push.Ammo(a)
	Kit.ammo = a
	if Kit.armed() then Hud.gun(Night.held, false) end
end
function push.Toast(text, kind) Hud.toast(text, kind) end
function push.Gain(id, n, pos) Hud.gain("+" .. n .. " " .. C.itemName(id), pos) end
function push.Rare(crop, pos)
	local r = C.RareSeeds[crop]
	Hud.banner(r.name .. "!", "A rare seed. Mix two at the cauldron on the farm", r.color, 4)
	Hud.gain("+1 " .. r.name, pos + Vector3.new(0, 2, 0), r.color)
	Fx.ring(pos + Vector3.new(0, 0.6, 0), 10, r.color, 0.9)
	Fx.burst(pos + Vector3.new(0, 2, 0), r.color, 22, 30, 0.6)
	Kit.sound("coin", nil, 0.7)
end
function push.TreeAlarm(side)
	Compass.alarm(side)
	Hud.toast("Zombies are attacking the Heart Tree from the " .. side:lower() .. "!", "bad")
	Kit.sound("bell", nil, 1.4)
end
function push.Open(name) Menus[name]() end
function push.Talk(id, line) Menus.talk(id, line) end
local chain, chainAt = 0, 0
function push.Coins(n)
	if os.clock() - chainAt > 1.5 then chain = 0 end
	chain, chainAt = chain + n, os.clock()
	Hud.toastCoins(chain)
end
push.Travel = Lobby.travel
function push.Warn()
	Hud.banner("Dusk is near", "At eight everyone is taken to the arena. Place your turrets there now", Color3.fromRGB(255, 160, 90))
	Kit.sound("bell")
end
function push.Homeward()
	Hud.fade(2.8)
end
-- a weapon taken from the mystery box goes straight into your hands during a fight
function push.BoxTaken(id)
	task.spawn(function()
		for _ = 1, 12 do -- the new loadout arrives a moment later
			task.wait(0.1)
			if Kit.armed() and table.find(Night.owned(), id) then
				if Night.held ~= id then Night.equip(id) end
				return
			end
		end
	end)
end
function push.Slept()
	Hud.fade(3.6)
	task.delay(0.8, function() Hud.banner("Sleeping", "The day passes while you rest", Color3.fromRGB(190, 205, 255), 1.8) end)
end
function push.Rested(n, percent)
	task.delay(6, function()
		Hud.toast("You slept early: +" .. n .. " coins", "gold")
		Hud.toast("Well rested: +" .. percent .. "% weapon damage tonight", "good")
		Kit.sound("coin", nil, 0.8)
	end)
end
function push.Dusk(day)
	Kit.sound("bell")
	Hud.fade(3.2)
	task.delay(0.7, function() Hud.banner("Night " .. day, C.threat(day), col.bad, 5) end)
	task.delay(6, Hud.stay)
end
function push.Dawn(day)
	Intro.dawn()
	Hud.banner("Day " .. day, State:GetAttribute("Weather") == "Rain" and "Back on the farm, and rain waters every crop" or "Back on the farm. Grow, trade, explore or build up the arena", col.gold)
	Kit.sound("coin", nil, 0.6)
	local e = C.Events[State:GetAttribute("Event") or ""]
	if e then task.delay(4, function() Hud.banner("Tonight: " .. e.name, e.desc, e.color, 3.6) end) end
end
function push.Wave(w, total, names, boss)
	Hud.banner(boss or "Wave " .. w, "From the " .. table.concat(names, ", "):lower() .. (#names > 1 and " gates" or " gate"), boss and col.bad or col.text)
	Kit.sound("groan", nil, 0.8)
end
function push.Lair(name, place)
	Hud.banner(name, "Walks in " .. place .. ". Beat it for a crate", col.bad, 4)
	Kit.sound("groan", nil, 0.6)
end
function push.WaveClear(w) Hud.banner("Wave " .. w .. " cleared", "Repair the gates, restock or try the mystery box", col.good, 2.2) end
function push.NightOver(won, day, n)
	if won then Hud.banner("You survived night " .. day, "+" .. n .. " coins", col.gold, 4)
	else Hud.banner("The Heart Tree fell dark", n .. " crops withered. It will recover by morning", col.bad, 4) end
end
function push.Sunburst() Fx.sunburst() Hud.banner("Sunburst!", nil, col.gold, 1.6) end
function push.Power(text, color) Hud.toast(text, "gold") Hud.banner(text:match("^[^:]+"), nil, color, 1.8) Kit.sound("coin", nil, 0.7) end

local pop = make("TextLabel", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0.5, 40, 0.5, 34), Size = UDim2.fromOffset(160, 30), Font = Kit.head, TextSize = 26, TextColor3 = col.gold, TextTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left, Outline = 2, Parent = Kit.gui })
pop.UIStroke.Transparency = 1
function Hud.toastCoins(n)
	pop.Text = "+" .. n
	pop.TextTransparency, pop.UIStroke.Transparency = 0, 0.25
	Kit.tween(pop.UIStroke, 1, { Transparency = 1 }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
	Kit.tween(pop, 1, { TextTransparency = 1 }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
end

Fx.on.Hurt = function() Hud.hurt() Kit.sound("hurt") end

Rewards.push = {}
Kit.Net.Push.OnClientEvent:Connect(function(name, ...)
	local fn = push[name] or Rewards.push[name]
	if fn then fn(...) end
end)
Hud.equip = Night.equip
Hud.start()
require(Client:WaitForChild("Glow")).start()
Fx.start()
Puppets.start()
Night.start()
Day.start()
Menus.start()
Rewards.start()
Rewards.refresh()
Barrier.start()
local function hello() task.spawn(function() while not Kit.call("hello") do task.wait(0.5) end end) end
hello()
Lobby.arrive()
task.spawn(function()
	if Kit.hub() then
		Lobby.start()
		Intro.title(Lobby.view)
		-- a real ride ends in another server. Only a Studio test goes on from here
		while Kit.hub() do State:GetAttributeChangedSignal("Role"):Wait() end
		Lobby.stop()
		hello()
	end
	Intro.farm()
end)

-- Shared keys
local common = Kit.Inputs:WaitForChild("Common")
for i = 1, 8 do
	common["Slot" .. i].Pressed:Connect(function()
		if Kit.armed() then Night.slot(i) elseif Build.on then Build.pick(i) elseif C.CropOrder[i] then Hud.pick(C.CropOrder[i]) end
	end)
end
game:GetService("RunService").Heartbeat:Connect(function()
	local hum = Kit.player.Character and Kit.player.Character:FindFirstChildOfClass("Humanoid")
	if hum then
		local speed = common.Sprint:GetState() and (Kit.armed() and 27 or 38) or 18
		if Night.aiming then speed = 11 end
		if Kit.profile and Kit.profile.perks.swiftsap then speed *= 1.2 end
		if (Kit.player:GetAttribute("SlowUntil") or 0) > workspace:GetServerTimeNow() then speed *= 0.55 end -- in Belladonna's spores
		if hum.WalkSpeed ~= speed then hum.WalkSpeed = speed end
	end
end)

common.Draw.Pressed:Connect(function() Kit.draw(not Kit.drawn) end)

-- Touch buttons, shown only while touch is the preferred input
local touch = make("Frame", { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -24, 1, -170), Size = UDim2.fromOffset(250, 170), BackgroundTransparency = 1, Parent = Kit.gui })
local function pad(art, x, y, size, context, action)
	local b = make("TextButton", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(size, size), BackgroundColor3 = col.bg, BackgroundTransparency = 0.45, Round = size / 2, Parent = touch })
	Kit.picture("touch_button", { Size = UDim2.fromScale(1, 1), Parent = b })
	Kit.picture(art, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.6, 0.6), Parent = b })
	Kit.Inputs[context][action].Touch.UIButton = b
	return b
end
local nightPads = { pad("icon_target", 150, 60, 96, "Night", "Fire"), pad("icon_reload", 66, 86, 70, "Night", "Reload"), pad("icon_swap", 166, 0, 58, "Night", "Swap"), pad("crosshair", 92, 18, 58, "Night", "Aim") }
local dayPads = { pad("icon_turn", 166, 0, 58, "Day", "Rotate"), pad("icon_close", 98, 0, 58, "Day", "Cancel") }
pad("icon_run", 0, 100, 60, "Common", "Sprint")
local function pads()
	touch.Visible = UIS.PreferredInput == Enum.PreferredInput.Touch and not Kit.hub()
	for _, b in nightPads do b.Visible = Kit.armed() end
	local placing = Kit.gui:GetAttribute("Placing") == true
	for _, b in dayPads do b.Visible = placing and not Kit.armed() end
	touch.Position = UDim2.new(1, placing and -124 or -24, 1, -170)
end
Kit.gui:GetAttributeChangedSignal("Placing"):Connect(pads)
UIS:GetPropertyChangedSignal("PreferredInput"):Connect(pads)
State:GetAttributeChangedSignal("Phase"):Connect(pads)
State:GetAttributeChangedSignal("Role"):Connect(pads)
Kit.armedChanged.Event:Connect(pads)
pads()
