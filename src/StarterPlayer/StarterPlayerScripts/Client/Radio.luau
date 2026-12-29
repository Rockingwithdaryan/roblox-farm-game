-- The morning radio: what today brings. A small notice after dawn, and the whole broadcast on a page (Y, the Radio button, or the set on the farmhouse porch).
-- The server writes the lines (State.News), so everyone on a farm hears the same.
local Http = game:GetService("HttpService")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local C = require(RS.Shared.Config)
local E = require(RS.Shared.Events)
local Kit = require(script.Parent.Kit)
local Hud = require(script.Parent.Hud)
local Menus = require(script.Parent.Menus)
local Atlas = require(script.Parent.Atlas)
local make, col = Kit.make, Kit.color
local State = Kit.State
local R = {}

local function lines()
	local ok, list = pcall(Http.JSONDecode, Http, State:GetAttribute("News") or "[]")
	return ok and list or {}
end
local function color(q): Color3
	return q.k == "event" and E.Rarities[q.r].color or q.hard and col.bad or q.k == "market" and col.good or q.k == "night" and Color3.fromRGB(176, 186, 255) or col.gold
end

function Menus.radio()
	if Menus.open() == "radio" then return Menus.close() end
	if Kit.hub() or Menus.talking() or Hud.busy then return end
	if Kit.night() then return Hud.toast("Nothing but noise at night. The next broadcast comes at dawn") end
	Kit.sound("static")
	R.hide()
	Menus.show("radio", "Emergency Radio", "Day " .. State:GetAttribute("Day") .. ". This is what the day brings. You choose what is worth your time.", function()
		local list = lines()
		if #list == 0 then Menus.row("📻", "Only noise", "The first broadcast comes tomorrow morning.", {}) end
		for _, q in list do
			local name = q.h
			if q.r then name ..= "  (" .. E.Rarities[q.r].name .. ")" end
			local text = q.t .. (q.todo and " " .. C.tone(q.todo .. ".", col.gold) or "")
			local m = q.at and Atlas.find(q.at)
			local buttons = {}
			if m then
				local on = Atlas.pin and Atlas.pin.id == m.id
				table.insert(buttons, { text = on and "Stop" or "Track", w = 104, color = on and col.wood or nil, fn = function() Atlas.track(m) Menus.redraw() end })
				table.insert(buttons, { text = "Map", w = 80, color = col.sky, fn = function() Atlas.open(m.id) end })
			elseif q.at then text ..= " " .. C.tone("Done for today.", col.good) end
			Menus.row(q.i, name, text, buttons)
		end
	end)
end

-- THE NOTICE: three short lines under the compass's right side, gone after a while
local card = make("TextButton", { Name = "Broadcast", AnchorPoint = Vector2.new(1, 0), Size = UDim2.fromOffset(318, 10), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, AutoButtonColor = false, Visible = false, ZIndex = 20, Parent = Kit.gui })
local size = make("UIScale", { Parent = card })
Kit.picture("hud_plate", { Size = UDim2.fromScale(1, 1), ImageTransparency = 0.05, ZIndex = 20, Parent = card }, 0.42)
local inside = make("Frame", { Position = UDim2.fromOffset(14, 9), Size = UDim2.fromOffset(290, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, ZIndex = 21, Parent = card }, { Kit.list(nil, 5) })
make("UIPadding", { PaddingBottom = UDim.new(0, 18), Parent = inside })
local shown = 0
function R.hide() shown += 1 card.Visible = false end
function R.notice()
	local list = lines()
	if #list == 0 then return end
	for _, c in inside:GetChildren() do if c:IsA("GuiObject") then c:Destroy() end end
	make("TextLabel", { LayoutOrder = 0, Size = UDim2.new(1, 0, 0, 22), Font = Kit.head, TextSize = 17, Text = "📻 Day " .. State:GetAttribute("Day") .. ": Emergency Broadcast", TextColor3 = col.gold, TextXAlignment = Enum.TextXAlignment.Left, Outline = 1.5, ZIndex = 22, Parent = inside })
	for i, q in list do
		if q.k ~= "next" and not (q.k == "weather" and State:GetAttribute("Weather") == "clear") then
			local r = make("Frame", { LayoutOrder = i, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, ZIndex = 21, Parent = inside })
			make("TextLabel", { Size = UDim2.fromOffset(26, 22), Text = q.i, TextSize = 19, ZIndex = 22, Parent = r })
			make("TextLabel", { Position = UDim2.fromOffset(30, 1), Size = UDim2.new(1, -30, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Text = q.k == "event" and q.h .. ". " .. q.t or q.k == "night" and q.h .. (q.hard and "!" or "") or q.t, TextSize = 15, TextWrapped = true, TextColor3 = color(q):Lerp(col.text, 0.45), TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Outline = 1.5, ZIndex = 22, Parent = r })
		end
	end
	make("TextLabel", { LayoutOrder = 99, Size = UDim2.new(1, 0, 0, 18), Text = UIS.PreferredInput == Enum.PreferredInput.Touch and "Tap for more" or UIS.PreferredInput == Enum.PreferredInput.Gamepad and "More at the radio on your porch" or "Press Y for more", TextSize = 14, TextColor3 = col.dim, TextXAlignment = Enum.TextXAlignment.Left, Outline = 1.5, ZIndex = 22, Parent = inside })
	local t = UIS.PreferredInput == Enum.PreferredInput.Touch
	size.Scale = t and 1.3 or 1
	shown += 1
	local mine = shown
	card.Position = UDim2.new(1, 340, 0, t and 92 or 118)
	card.Visible = true
	Kit.tween(card, 0.5, { Position = UDim2.new(1, -12, 0, t and 80 or 118) }, Enum.EasingStyle.Back)
	Kit.sound("static")
	task.spawn(function()
		local till = os.clock() + 18
		while os.clock() < till do
			task.wait(0.1)
			if shown ~= mine then return end
			if Menus.open() or Hud.busy or Kit.gui:GetAttribute("Building") then return R.hide() end -- never over a page
		end
		Kit.tween(card, 0.4, { Position = UDim2.new(1, 340, 0, card.Position.Y.Offset) }).Completed:Wait()
		if shown == mine then card.Visible = false end
	end)
end
card.Activated:Connect(function() Menus.radio() end)
function R.dawn()
	shown += 1
	if State:GetAttribute("Day") <= 1 then return end -- the first broadcast is on the second day
	local mine = shown
	-- after the banners of the morning
	task.delay(5.5, function()
		while (Hud.busy or Hud.newsUp or Menus.open() or Kit.gui:GetAttribute("Building")) and shown == mine do task.wait(0.5) end
		if shown == mine and not Kit.night() and not Hud.tutor then R.notice() end
	end)
end
State:GetAttributeChangedSignal("Phase"):Connect(function() if Kit.night() then R.hide() end end)
Kit.Inputs.Common:WaitForChild("Radio").Pressed:Connect(function() Menus.radio() end)
table.insert(Menus.extra, 1, { "Radio", "Y", col.honey, function() Menus.radio() end, "icon_radio" })

-- TRADERS ------------------------------------------------------------------------------------------
local function about(id: string): string
	if id:match("^rare_") then return "Add it to a mix at the cauldron for a bonus ability" end
	if id:match("^mix_") then return C.bonuses(C.turret(id)) end
	local seed = id:match("^seed_(.+)")
	if seed then return C.Crops[seed].days .. " watered nights to grow. Sells for " .. C.Crops[seed].sell .. " coins each" end
	if id == "scrap" then return "For projects in your workshop" end
	if id == "sunstone" then return "A gift Bram and Elder Sorrel love. Sells for " .. C.Forage.sunstone.sell .. " coins" end
	return "Fills up the guns you carry"
end
function Menus.trader()
	local ok, stock = pcall(Http.JSONDecode, Http, State:GetAttribute("Stock") or "")
	if not ok or type(stock) ~= "table" then return Hud.toast("The trader is gone") end
	local dark = false
	for _, q in lines() do if q.r == "epic" then dark = true end end
	Menus.show("trader", dark and "Black Market" or "Traveling Merchant", "One of each for every player. The trader leaves at nightfall.", function()
		local evt = Kit.profile.evt
		for i, q in stock do
			local id, n, cost = q[1], q[2], q[3]
			local had = evt and evt.id == State:GetAttribute("EventId") and evt.got["buy" .. i]
			Menus.row(id == "ammo" and "icon_ammo" or Kit.itemKey(id), (id == "ammo" and "Ammo" or C.itemName(id)) .. (n > 1 and "  x" .. n or ""), about(id), {
				{ text = had and "Bought" or "Buy", w = 110, cost = not had and cost or nil, off = had or Kit.profile.coins < cost, fn = function() Menus.ask("trade", i) end },
			})
		end
	end)
end

-- packing up a turret that was upgraded asks first
function Menus.packUp(model, name: string, lost: number, mixed: boolean?)
	Menus.show("pack", "Pack up " .. name .. "?", mixed and "The turret comes back at its first level." or "It is taken apart into crops.", function()
		Menus.row("icon_turret", "Pack it up", "Most of the crops come back. The " .. lost .. " coins spent on upgrades do not", {
			{ text = "Pack up", w = 130, color = col.berry, fn = function()
				local ok, why = Kit.call("turret", model, "pack", true)
				if why then Hud.toast(why, ok and "good" or "bad") end
				Menus.close()
			end } })
		Menus.row("icon_shield", "Keep it standing", "You can also move it. A moved turret keeps every upgrade", { { text = "Keep it", w = 130, fn = function() Menus.close() end } })
	end)
end

-- what an event paid
function R.paid(title: string, items)
	local parts, icon = {}, "icon_coin"
	for _, q in items do
		local id, n = q[1], q[2]
		table.insert(parts, id == "coins" and n .. " coins" or id == "ammo" and "ammo" or n .. " " .. C.itemName(id))
		if icon == "icon_coin" and id ~= "coins" and id ~= "ammo" then icon = id:match("^crate_") and id or Kit.itemKey(id) end
		if id:match("^rare_") or id:match("^mix_") then icon = Kit.itemKey(id) end
	end
	Hud.got({ head = title, icon = icon, name = "You got", text = table.concat(parts, ", ") .. ".", color = col.gold })
	Kit.sound("coin", nil, 0.8)
end
return R
