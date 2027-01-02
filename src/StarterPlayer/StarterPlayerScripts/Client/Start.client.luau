-- Starts the client and routes messages from the server.
local StarterGui = game:GetService("StarterGui")
local UIS = game:GetService("UserInputService")
local RS = game:GetService("ReplicatedStorage")
local C = require(RS:WaitForChild("Shared"):WaitForChild("Config"))
local Loot = require(game:GetService("ReplicatedStorage").Shared.Loot)
local Events = require(RS.Shared.Events)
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
local Allies = require(Client:WaitForChild("Allies"))
local Scavenge = require(Client:WaitForChild("Scavenge"))
local Radio = require(Client:WaitForChild("Radio"))
local make, col = Kit.make, Kit.color

pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false) end)
pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false) end)

local push = {}
function push.Profile(p)
	local gained = Kit.profile and p.coins - Kit.profile.coins or 0
	Kit.profile = p
	local glow = require(Client.Glow)
	glow.calm = p.calm == true
	Night.autofire = not p.noAutofire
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
function push.Purse(n)
	local p = Kit.profile
	if not p then return end
	if n > p.coins and not Kit.night() then Kit.sound("coin") end
	p.coins = n
	Hud.refresh()
	Menus.refresh()
	Build.refresh()
end
function push.Ammo(a)
	Night.counted(a)
end
function push.Toast(text, kind) Hud.toast(text, kind) end
function push.Gain(id, n, pos) Hud.gain("+" .. n .. " " .. C.itemName(id), pos) end
function push.Rare(crop, pos)
	local r = C.RareSeeds[crop]
	Hud.got({ head = "Essence found!", icon = "E_" .. crop:upper(), name = r.name, color = r.color,
		text = "A rare find, hiding in your " .. C.Crops[crop].name:lower() .. "! Add it to a mix at the cauldron: " .. r.desc })
	Hud.gain("+1 " .. r.name, pos + Vector3.new(0, 2, 0), r.color)
	Fx.ring(pos + Vector3.new(0, 0.6, 0), 10, r.color, 0.9)
	Fx.burst(pos + Vector3.new(0, 2, 0), r.color, 22, 30, 0.6)
	Kit.sound("coin", nil, 0.7)
end
function push.TreeAlarm(side)
	Compass.alarm(side)
	Hud.treeAlarm(side)
	Kit.sound("bell", nil, 1.4)
end
function push.Open(name) Menus[name]() end
function push.Talk(id, line) Menus.talk(id, line) end
function push.Down(head) if Kit.armed() then Hud.down(head) end end
local chain, chainAt = 0, 0
function push.Coins(n)
	if os.clock() - chainAt > 1.5 then chain = 0 end
	chain, chainAt = chain + n, os.clock()
	Hud.toastCoins(chain)
end
push.Travel = Lobby.travel
function push.Warn()
	Hud.banner("It is getting late", "Night falls at " .. C.clock(C.DuskHour) .. ". Get your turrets ready in the arena", Color3.fromRGB(255, 160, 90), 4)
	Kit.sound("bell")
	local have, cap = State:GetAttribute("Turrets") or 0, State:GetAttribute("TurretCap") or 0
	if have < cap then task.delay(4.4, Hud.toast, "You have " .. have .. (have == 1 and " turret" or " turrets") .. " and room for " .. cap - have .. " more", have == 0 and "bad" or nil) end
end
function push.LastWarn()
	Hud.banner("One hour until night", "At " .. C.clock(C.DuskHour) .. " everyone is taken to the arena to defend the Heart Tree", Color3.fromRGB(255, 104, 72), 5)
	Kit.sound("bell")
	task.delay(0.6, function() Kit.sound("bell", nil, 0.8) end)
end
push.AskSleep = Menus.sleep
function push.AskPack(...) Menus.packUp(...) end
function push.Trader() Menus.trader() end
function push.Radio() Menus.radio() end
push.EventPaid = Radio.paid
-- a stash or a treasure chest. items: { { name, icon, count } }
function push.Stash(n, items, rare, look)
	local list = { { "coins", n } }
	for _, q in items do table.insert(list, q) end
	task.wait(1) -- the lid comes up first
	Hud.got({ head = "Stash opened!", icon = "CC_" .. look, name = "You found", items = list, color = col.good, hold = 5, walk = true })
	if rare then Hud.toast("You found an Essence! Add it to a mix at the cauldron for a bonus ability", "gold") end
end
function push.Searched(...) Scavenge.found(...) end
function push.Homeward()
	Hud.fade(2.8)
end
-- a weapon taken from the mystery box goes straight into your hands during a fight
function push.PowerDrop(text)
	Hud.toast("Power-up! " .. text:match("^[^:]+") .. ". Walk into the glowing ball before it fades", "gold")
	Kit.sound("coin", nil, 1.3)
end
function push.BoxTaken(id, where, had)
	local w = C.Weapons[id]
	Hud.did("box")
	Hud.got({ head = had and "You already own this" or "New weapon!", icon = "W_" .. id:upper(), name = w.name, color = Loot.Rarity[w.rarity] and Loot.Rarity[w.rarity].color,
		text = had and "You got " .. Loot.Box.back .. " coins back and full ammo." or where == "bag" and "It is in your inventory." or C.calm() and "It is equipped. At night it comes out by itself." or "It is in your hands now. Your weapons are at the bottom left: press 1, 2, 3 or Q to switch.",
		button = not had and where == "bag" and C.calm() and { "Equip now", function()
			if Kit.call("loadout", w.melee and "melee" or "two", id) then Hud.toast(w.name .. " equipped", "good") else Hud.toast("Weapons can be changed by day", "bad") end
		end } or nil })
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
function push.Slept(voted)
	Hud.fade(3.6)
	if voted then task.delay(0.8, function() Hud.banner("Night falls", "Get ready to build your defenses", Color3.fromRGB(190, 205, 255), 2.4) end) return end
	task.delay(0.8, function() Hud.banner("Sleeping", "The day passes while you rest. You will wake up in the arena", Color3.fromRGB(190, 205, 255), 2.4) end)
end
function push.Rested(n, percent)
	task.delay(6, function()
		Hud.toast("You slept early: +" .. n .. " coins", "gold")
		Hud.toast("Well rested: +" .. percent .. "% weapon damage tonight", "good")
		Kit.sound("coin", nil, 0.8)
	end)
end
-- at nightfall the camera looks where the character was turned to: at the gate on the first night
Kit.State:GetAttributeChangedSignal("Phase"):Connect(function()
	if Kit.State:GetAttribute("Phase") ~= "Night" then return end
	task.wait(0.5)
	local root = nil
	for _ = 1, 40 do -- until the server has put the character in the arena, which can take a moment
		root = Kit.player.Character and Kit.player.Character:FindFirstChild("HumanoidRootPart")
		if root and C.inArena(root.Position) then break end
		task.wait(0.1)
	end
	task.wait(0.15)
	if root and root.Parent and not Kit.fighting() then
		local at = root.Position + Vector3.new(0, 2, 0)
		workspace.CurrentCamera.CFrame = CFrame.lookAt(at - root.CFrame.LookVector * 13 + Vector3.new(0, 4, 0), at)
	end
end)
function push.Dusk(day)
	Kit.sound("bell")
	Hud.fade(3.2)
	if day == 0 then task.delay(0.7, function() Hud.banner("Night 0: practice", "This one doesn't count, and the Heart Tree can't die. Try everything!", col.gold, 4.5) end) return end
	task.delay(0.7, function() Hud.banner("Night " .. day, "Build your turrets before the zombies come. " .. C.threat(day), col.bad, 4) end)
end
function push.Dawn(day)
	Intro.dawn()
	Hud.banner("Day " .. (State:GetAttribute("Practice") and 0 or day), Events.wet() and "You are back on the farm, and rain waters every crop today" or (State:GetAttribute("Ripe") or 0) > 0 and "You are back on the farm. " .. State:GetAttribute("Ripe") .. (State:GetAttribute("Ripe") == 1 and " crop is" or " crops are") .. " ripe and ready to harvest" or "You are back on the farm. Plant, water, shop or explore", col.gold)
	Kit.sound("coin", nil, 0.6)
	Radio.dawn()
	local e = C.Events[State:GetAttribute("Event") or ""]
	if C.canPause(day) and State:GetAttribute("CanPause") then task.delay(9, Hud.toast, "Your group can pause the run today and go on another day: Quests, Back to the depot", "gold") end
	if e then task.delay(4, function() Hud.banner("Tonight: " .. e.name, e.desc, e.color, 3.6) end) end
end
-- who is coming, drawn under the tree's bar until the wave is well under way
function push.NextWave(w, total, kinds, names)
	Hud.nextWave(w, total, kinds, w == 1 and "First wave" or w == total and "Last wave" or "Next: wave " .. w, 320, names)
end
function push.Wave(w, total, names, boss, kinds)
	if w == 1 then task.delay(4, Hud.stay) end
	if kinds then Hud.nextWave(w, total, kinds, "Wave " .. w .. " of " .. total, 9) end
	Hud.banner(boss or "Wave " .. w, "From the " .. table.concat(names, ", "):lower() .. (#names > 1 and " gates" or " gate"), boss and col.bad or col.text)
	Kit.sound("groan", nil, 0.8)
end
function push.Lair(name, place)
	Hud.banner(name, "Walks in " .. place .. ". Beat it for a crate", col.bad, 4)
	Kit.sound("groan", nil, 0.6)
end
-- the practice night is over
function push.Practiced()
	Kit.sound("coin", nil, 0.6)
	Hud.banner("Practice done!", "Your turrets stay. Now the real thing starts: day 1", col.good, 4)
end
function push.WaveClear(w) Hud.banner("Wave " .. w .. " cleared", "Two minutes to build, upgrade and repair the gates. Press Ready to go on sooner", col.good, 2.2) end
function push.NightOver(won, day, n, all)
	if all then Hud.banner("YOU SURVIVED ALL " .. day .. " NIGHTS", "The Heart Tree still stands. From here on the nights are endless. How far can you go?", col.gold, 9)
	elseif won then Hud.banner("You survived night " .. day, "+" .. n .. " coins", col.gold, 4)
	else Hud.banner("GAME OVER", "You reached night " .. day .. ". " .. "The run is over. Looks, crates, rare turrets and legendary weapons stay with you", col.bad, 8) end
end
function push.Sunburst() Fx.sunburst() Hud.banner("Sunburst!", "The tree's stored sunlight burns and slows every zombie in the arena", col.gold, 3) end
function push.Power(text, color) Hud.banner(text:match("^[^:]+"), text:match(":%s*(.+)$"), color, 3) Kit.sound("coin", nil, 0.7) end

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
Allies.start()
Day.start()
Menus.start()
Rewards.start()
Rewards.refresh()
Barrier.start()
require(Client:WaitForChild("Spots")).start()
-- on their own, so none of them can hold up the title screen and the depot below
for _, name in { "Caches", "Scavenge", "EventFx", "Life" } do task.spawn(function() require(Client:WaitForChild(name)).start() end) end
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
		-- the feet follow any speed (Client.Body), but the walk, the run and the sprint were made for about 9, 16 and 26
		local speed = Kit.sprinting() and (Kit.armed() and 26 or 34) or 16
		if Night.aiming then speed = 10 end
		if Kit.profile and Kit.profile.perks.swiftsap then speed *= 1.2 end
		if (Kit.player:GetAttribute("SlowUntil") or 0) > workspace:GetServerTimeNow() then speed *= 0.55 end -- in Belladonna's spores
		if hum.WalkSpeed ~= speed then hum.WalkSpeed = speed end
	end
end)

common.Draw.Pressed:Connect(function() Kit.draw(not Kit.drawn) end)

-- Touch buttons, shown only while touch is the preferred input
local touch = make("Frame", { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -24, 1, -170), Size = UDim2.fromOffset(250, 170), BackgroundTransparency = 1, Parent = Kit.gui })
make("UIScale", { Scale = 1.3, Parent = touch })
local function pad(art, x, y, size, context, action)
	local b = make("TextButton", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(size, size), BackgroundColor3 = col.bg, BackgroundTransparency = 0.45, Round = size / 2, Parent = touch })
	Kit.picture("touch_button", { Size = UDim2.fromScale(1, 1), Parent = b })
	Kit.picture(art, { Name = "Sight", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.6, 0.6), Parent = b })
	Kit.Inputs[context][action].Touch.UIButton = b
	return b
end
local nightPads = { pad("icon_target", 150, 60, 96, "Night", "Fire"), pad("icon_reload", 66, 86, 70, "Night", "Reload"), pad("icon_swap", 166, 0, 58, "Night", "Swap"), pad("crosshair", 92, 18, 58, "Night", "Aim") }
local dayPads = { pad("icon_turn", 166, 0, 58, "Day", "Rotate"), pad("icon_close", 98, 0, 58, "Day", "Cancel") }
local runPad = pad("icon_run", 0, 100, 60, "Common", "Sprint")
Kit.Inputs.Common.Sprint.Touch.UIButton = nil
-- Aim is a switch on a phone: one tap aims, the next lets go
Kit.Inputs.Night.Aim.Touch.UIButton = nil
local aimGlow = make("UIStroke", { Color = col.gold, Thickness = 4, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Enabled = false, Parent = nightPads[4] })
-- on the crate weapons with an ability the same button uses it
nightPads[4].Activated:Connect(function()
	if C.Weapons[Night.held].alt then Night.altTap, Night.aimTap = true, false else Night.aimTap = not Night.aimTap end
end)
require(script.Parent.AltBadge).start(nightPads[4], nightPads[4]:FindFirstChild("Sight"), function() return Night.held end)
local runGlow = make("UIStroke", { Color = col.gold, Thickness = 4, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Enabled = false, Parent = runPad })
runPad.Activated:Connect(function() Kit.running = not Kit.running end)
game:GetService("RunService").Heartbeat:Connect(function() if runGlow.Enabled ~= Kit.running then runGlow.Enabled = Kit.running end if aimGlow.Enabled ~= (Night.aimTap == true) then aimGlow.Enabled = Night.aimTap == true end end)
-- A thumb on the fire button also turns the view, so aiming and shooting take one thumb
local thumb, thumbAt
nightPads[1].InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.Touch then thumb, thumbAt, Night.thumb = input, input.Position, true end
end)
-- so does a thumb on the aim button, without firing
nightPads[4].InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.Touch and not thumb then thumb, thumbAt = input, input.Position end
end)
UIS.TouchMoved:Connect(function(input)
	if input ~= thumb then return end
	local d = input.Position - thumbAt
	thumbAt = input.Position
	Night.look(d.X, d.Y)
end)
UIS.InputEnded:Connect(function(input) if input == thumb then thumb, Night.thumb = nil, false end end)
local function pads()
	touch.Visible = UIS.PreferredInput == Enum.PreferredInput.Touch and not Kit.hub()
	for _, b in nightPads do b.Visible = Kit.armed() end
	for _, b in dayPads do b.Visible = false end -- the bar in Client.Day has these buttons now
	-- by day it sits beside the jump button, clear of the side buttons and the talk box
	runPad.Position = Kit.armed() and UDim2.fromOffset(0, 100) or UDim2.fromOffset(68, 166)
	-- Roblox's jump button is bigger and higher on a tablet
	local v = workspace.CurrentCamera.ViewportSize
	touch.Position = UDim2.new(1, -24, 1, Kit.armed() and math.min(v.X, v.Y) > 500 and -232 or -170)
end
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(pads)
Kit.gui:GetAttributeChangedSignal("Placing"):Connect(pads)
Kit.gui:GetAttributeChangedSignal("Building"):Connect(pads)
UIS:GetPropertyChangedSignal("PreferredInput"):Connect(pads)
State:GetAttributeChangedSignal("Phase"):Connect(pads)
State:GetAttributeChangedSignal("Role"):Connect(pads)
Kit.armedChanged.Event:Connect(pads)
pads()
