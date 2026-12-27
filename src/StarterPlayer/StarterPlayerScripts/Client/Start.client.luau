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
local make, col = Kit.make, Kit.color

pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false) end)
pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false) end)

local push = {}
function push.Profile(p)
	local gained = Kit.profile and p.coins - Kit.profile.coins or 0
	Kit.profile = p
	if gained > 0 and not Kit.night() then Kit.sound("coin") end
	Hud.refresh()
	Menus.refresh()
	Rewards.refresh()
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
	Hud.banner(r.name .. "!", "A rare seed. Mix two at the cauldron west of the Heart Tree", r.color, 4)
	Hud.gain("+1 " .. r.name, pos + Vector3.new(0, 2, 0), r.color)
	Fx.ring(pos + Vector3.new(0, 0.6, 0), 10, r.color, 0.9)
	Fx.burst(pos + Vector3.new(0, 2, 0), r.color, 22, 30, 0.6)
	Kit.sound("coin", nil, 0.7)
end
function push.TreeAlarm(side)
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
function push.Warn()
	Hud.banner("Dusk is near", "The Heart Tree is running out of sunlight", Color3.fromRGB(255, 160, 90))
	Kit.sound("bell")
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
	task.delay(0.7, function() Hud.banner("Night " .. day, "The barrier is down. Protect the Heart Tree", col.bad, 4) end)
end
function push.Dawn(day)
	Hud.banner("Day " .. day, State:GetAttribute("Weather") == "Rain" and "Rain waters every crop today" or "The barrier shines again", col.gold)
	Kit.sound("coin", nil, 0.6)
	local e = C.Events[State:GetAttribute("Event") or ""]
	if e then task.delay(4, function() Hud.banner("Tonight: " .. e.name, e.desc, e.color, 3.6) end) end
end
function push.Wave(w, total, names, boss)
	Hud.banner(boss or "Wave " .. w, "From the " .. table.concat(names, ", "):lower() .. (#names > 1 and " gates" or " gate"), boss and col.bad or col.text)
	Kit.sound("groan", nil, 0.8)
end
function push.WaveClear(w) Hud.banner("Wave " .. w .. " cleared", "Repair the gates and restock", col.good, 2.2) end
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
Fx.start()
Puppets.start()
Night.start()
Day.start()
Menus.start()
Rewards.start()
Rewards.refresh()
task.spawn(function() while not Kit.call("hello") do task.wait(0.5) end end)

-- Shared keys
local common = Kit.Inputs:WaitForChild("Common")
for i = 1, 8 do
	common["Slot" .. i].Pressed:Connect(function()
		if Kit.armed() then Night.slot(i) elseif C.CropOrder[i] then Hud.pick(C.CropOrder[i]) end
	end)
end
game:GetService("RunService").Heartbeat:Connect(function()
	local hum = Kit.player.Character and Kit.player.Character:FindFirstChildOfClass("Humanoid")
	if hum then
		local speed = common.Sprint:GetState() and (Kit.armed() and 27 or 38) or 18
		if Night.aiming then speed = 11 end
		if Kit.profile and Kit.profile.perks.swiftsap then speed *= 1.2 end
		if hum.WalkSpeed ~= speed then hum.WalkSpeed = speed end
	end
end)

common.Draw.Pressed:Connect(function() Kit.draw(not Kit.drawn) end)

-- Touch buttons, shown only while touch is the preferred input
local touch = make("Frame", { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -24, 1, -170), Size = UDim2.fromOffset(250, 170), BackgroundTransparency = 1, Parent = Kit.gui })
local function pad(text, x, y, size, context, action)
	local b = make("TextButton", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(size, size), Text = text, Font = Kit.head, TextSize = 18, BackgroundColor3 = col.bg, BackgroundTransparency = 0.3, Round = size / 2, Line = col.line, Parent = touch })
	Kit.Inputs[context][action].Touch.UIButton = b
	return b
end
local nightPads = { pad("Fire", 150, 60, 96, "Night", "Fire"), pad("Reload", 66, 86, 70, "Night", "Reload"), pad("Swap", 166, 0, 58, "Night", "Swap"), pad("Aim", 92, 18, 58, "Night", "Aim") }
local dayPads = { pad("Turn", 166, 0, 58, "Day", "Rotate"), pad("Stop", 98, 0, 58, "Day", "Cancel") }
pad("Run", 0, 100, 60, "Common", "Sprint")
local function pads()
	touch.Visible = UIS.PreferredInput == Enum.PreferredInput.Touch
	for _, b in nightPads do b.Visible = Kit.armed() end
	for _, b in dayPads do b.Visible = not Kit.armed() end
end
UIS:GetPropertyChangedSignal("PreferredInput"):Connect(pads)
State:GetAttributeChangedSignal("Phase"):Connect(pads)
Kit.armedChanged.Event:Connect(pads)
pads()
