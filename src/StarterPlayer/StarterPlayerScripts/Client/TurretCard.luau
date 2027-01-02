-- The card with a turret's stats. It follows the mouse over the build list and over turrets that stand in the arena.
-- Build puts it beside its panel for a turret that was picked, so touch screens get the same card.
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local C = require(RS.Shared.Config)
local Look = require(RS.Shared.TurretLook)
local Kit = require(script.Parent.Kit)
local Hud = require(script.Parent.Hud)
local Day = require(script.Parent.Day)
local make, col = Kit.make, Kit.color
local V2, U, px = Vector2.new, UDim2.new, UDim2.fromOffset
local LEFT, RIGHT = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right
local T = {}

local WIDE = 292
local card = make("Frame", { Name = "TurretCard", Size = px(WIDE, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = Color3.fromRGB(24, 27, 33), BackgroundTransparency = 0.06, Round = 12, Line = col.gold, Visible = false, ZIndex = 60, Parent = Kit.gui })
local grow = make("UIScale", { Parent = card })
local face = make("Frame", { Position = px(10, 10), Size = px(52, 52), BackgroundTransparency = 1, Parent = card })
local name = make("TextLabel", { Position = px(70, 8), Size = px(WIDE - 80, 36), Font = Kit.head, TextSize = 18, TextWrapped = true, TextXAlignment = LEFT, Outline = 1.5, Parent = card })
local kind = make("TextLabel", { Position = px(70, 44), Size = px(WIDE - 80, 18), TextSize = 14, TextColor3 = col.dim, TextXAlignment = LEFT, Parent = card })
local rows = {}
for i = 1, 4 do
	local y = 70 + (i - 1) * 27
	local word = make("TextLabel", { Position = px(12, y), Size = px(150, 18), TextSize = 15, TextColor3 = col.dim, TextXAlignment = LEFT, Parent = card })
	local value = make("TextLabel", { Position = px(120, y), Size = px(WIDE - 132, 18), Font = Kit.head, TextSize = 16, RichText = true, TextXAlignment = RIGHT, Parent = card })
	local back = make("Frame", { Position = px(12, y + 19), Size = px(WIDE - 24, 4), BackgroundColor3 = Color3.fromRGB(52, 57, 66), Round = 2, Parent = card })
	local after = make("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = col.good, BackgroundTransparency = 0.35, Round = 2, Parent = back })
	rows[i] = { word, value, after, make("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = col.gold, Round = 2, ZIndex = 2, Parent = back }) }
end
local about = make("TextLabel", { Position = px(12, 182), Size = px(WIDE - 24, 0), AutomaticSize = Enum.AutomaticSize.Y, RichText = true, TextSize = 15, TextWrapped = true, TextXAlignment = LEFT, TextYAlignment = Enum.TextYAlignment.Top, Parent = card })
make("Frame", { Position = U(0, 0, 0, 0), Size = px(1, 10), BackgroundTransparency = 1, LayoutOrder = 9, Parent = about })
make("UIPadding", { PaddingBottom = UDim.new(0, 10), Parent = card })

local drawn = nil
local function draw(id: string, level: number?)
	local key = id .. (level or 0) .. C.shed("plating")
	if key == drawn then return end
	drawn = key
	local d = C.turret(id)
	local tone = d.mix and d.tier.color:Lerp(Color3.new(1, 1, 1), 0.35) or col.gold
	face:ClearAllChildren()
	Kit.turret(id, { Size = UDim2.fromScale(1, 1), Parent = face })
	name.Text, name.TextColor3 = d.name .. C.TurretRank[level or 1], tone
	card.UIStroke.Color = d.mix and d.tier.color or col.gold
	local up = level and level < C.TurretMaxLevel
	kind.Text = (C.bloom(id) and "Special pair" or d.mix and d.tier.name or "Regular") .. (level and (up and ", level " .. level .. " of " .. C.TurretMaxLevel or ", fully upgraded") or "")
	local now, later = C.turretStats(d, level), up and C.turretStats(d, level + 1)
	for i, q in now do
		local r = rows[i]
		local more = later and later[i][2] ~= q[2]
		r[1].Text = q[1]
		r[2].Text = q[2] .. (more and "  " .. C.tone("next " .. later[i][2], col.good) or "")
		r[4].Size, r[3].Size = UDim2.fromScale(q[3], 1), UDim2.fromScale(more and later[i][3] or 0, 1)
	end
	about.Text = d.mix and C.bonuses(d, true) or C.toned(d.desc)
end

local over, fixed, seen = nil, nil, nil -- over: a button in a list. fixed: beside the build panel. seen: a turret in the arena
-- a button that shows this turret while the mouse is on it
function T.on(b: GuiButton, id: string)
	b.MouseEnter:Connect(function() if UIS.PreferredInput == Enum.PreferredInput.KeyboardAndMouse then over = { b, id } end end)
	b.MouseMoved:Connect(function() if not over and UIS.PreferredInput == Enum.PreferredInput.KeyboardAndMouse then over = { b, id } end end)
	b.MouseLeave:Connect(function() if over and over[1] == b then over = nil end end)
end
-- beside: the panel it stands next to, or nothing to hide it
function T.beside(panel: GuiObject?, id: string?, level: number?) fixed = panel and id and { panel, id, level } or nil end
-- a turret in the arena that the mouse is on, or that was tapped. till: until when
function T.see(model: Model?, till: number?) seen = model and { model, till or os.clock() + 0.25 } or nil end
function T.seen(): Model? return seen and seen[1] or nil end

local Inset = game:GetService("GuiService")
RunService.PreRender:Connect(function()
	if over and (not over[1].Parent or not over[1]:IsDescendantOf(Kit.gui) or not over[1].Visible) then over = nil end
	if seen and (not seen[1].Parent or os.clock() > seen[2]) then seen = nil end
	local q = over or seen or fixed
	local on = q ~= nil and not Kit.armed() and Kit.gui.Enabled
	if on and q == fixed then on = fixed[1].Visible end
	card.Visible = on
	if not on then return end
	if q == over then draw(q[2]) elseif q == seen then draw(q[1]:GetAttribute("Id"), q[1]:GetAttribute("Level") or 1) else draw(q[2], q[3]) end
	local ui = Kit.gui:FindFirstChildOfClass("UIScale")
	local s = ui and ui.Scale or 1
	local touch = UIS.PreferredInput == Enum.PreferredInput.Touch
	local screen = Kit.gui.AbsoluteSize / s
	-- while a turret is being dragged on a touch screen, only its numbers show, under the health bar and clear of the buttons
	local small = touch and q == fixed and Day.placing()
	about.Visible = not small
	grow.Scale = small and 0.55 * Kit.zoom() or touch and math.min(0.68 * Kit.zoom(), (screen.Y - 40) / math.max(1, card.AbsoluteSize.Y / s / grow.Scale)) or 1
	local size = card.AbsoluteSize / s
	local x, y
	if q == fixed then
		local p = fixed[1]
		local at = (p.AbsolutePosition - Kit.gui.AbsolutePosition) / s
		if small then
			local h = Hud.health
			x, y = (h.AbsolutePosition.X - Kit.gui.AbsolutePosition.X) / s, (h.AbsolutePosition.Y - Kit.gui.AbsolutePosition.Y + h.AbsoluteSize.Y) / s + 8
		else -- beside the plate over the tray, with their lower edges in line
			x, y = touch and at.X - size.X - 8 or at.X + p.AbsoluteSize.X / s + 10, at.Y + p.AbsoluteSize.Y / s - size.Y
		end
	elseif touch then
		x, y = screen.X / 2 - size.X / 2, screen.Y - size.Y - 14
	else
		local m = (UIS:GetMouseLocation() - Inset:GetGuiInset() - Kit.gui.AbsolutePosition) / s
		x, y = m.X + 22, m.Y + 6
		-- it moves with the mouse, but never over the list it belongs to
		local list = q == over and Kit.gui:FindFirstChild("Build")
		if list and list.Visible and q == over and over[1]:IsDescendantOf(list) then x, y = m.X - size.X / 2, (list.AbsolutePosition.Y - Kit.gui.AbsolutePosition.Y) / s - size.Y - 10 end
		if x + size.X > screen.X - 8 then x = m.X - size.X - 16 end
	end
	card.Position = px(math.clamp(x, 6, math.max(6, screen.X - size.X - 6)), math.clamp(y, 6, math.max(6, screen.Y - size.Y - 8)))
end)
return T
