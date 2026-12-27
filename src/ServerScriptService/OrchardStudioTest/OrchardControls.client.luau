local Run=game:GetService("RunService")
if not Run:IsStudio() then return end
local RS=game:GetService("ReplicatedStorage")
local C=require(RS.Shared.Config)
local Look=require(RS.Shared.TurretLook)
local previews={
 mix_chili_tomato_5={"TR_DRAGONFRUIT","Dragonfruit"},
 mix_lettuce_cabbage_5={"TR_FROSTLOTUS","Frost Lotus"},
 mix_corn_chili_5={"TR_THUNDERORCHID","Thunder Orchid"},
 mix_sunflower_corn_5={"TR_SOLARBLOOM","Solar Bloom"},
 mix_pumpkin_sunflower_5={"TR_VOIDROSE","Void Rose"},
}
local original=Look.key
local names={}
local function skins(on)
 for id,pair in previews do
  local d=C.turret(id)
  if d then
   names[id]=names[id] or d.name
   d.name=on and (pair[2].." • Test") or names[id]
  end
 end
 Look.key=on and function(id)
  local entry=previews[id]
  if entry and RS.Assets:FindFirstChild(entry[1]) then return entry[1] end
  return original(id)
 end or original
end
local p=game.Players.LocalPlayer
local event=RS:WaitForChild("OrchardStudioToggle")
local gui=script.Parent
local function button(y,label)
 local b=Instance.new("TextButton")
 b.Size=UDim2.fromOffset(150,36)
 b.Position=UDim2.new(1,-163,0,y)
 b.BackgroundColor3=Color3.fromRGB(45,36,33)
 b.TextColor3=Color3.fromRGB(255,234,177)
 b.Font=Enum.Font.FredokaOne b.TextSize=16 b.Text=label
 Instance.new("UICorner",b).CornerRadius=UDim.new(0,10)
 local edge=Instance.new("UIStroke",b) edge.ApplyStrokeMode=Enum.ApplyStrokeMode.Border edge.Color=Color3.fromRGB(231,180,92)
 b.Parent=gui return b
end
local toggle=button(90,"Hacks • OFF")
local build=button(133,"Test turrets")
local mix=button(176,"Mix seeds")
local function update(on)
 skins(on)
 toggle.Text=on and "Hacks • ON" or "Hacks • OFF"
 toggle.BackgroundColor3=on and Color3.fromRGB(29,113,76) or Color3.fromRGB(45,36,33)
 build.Visible=on mix.Visible=on
end
local d=p:WaitForChild("PlayerScripts"):WaitForChild("Client")
local kit=require(d.Kit)
local menus=require(d.Menus)
local night=require(d.Night)
local function unarm()
 if kit.drawn then kit.draw(false) end
end
toggle.Activated:Connect(function()
 if not kit.profile then return end
 menus.close()
 unarm()
 event:FireServer(not p:GetAttribute("OrchardTesting"))
end)
build.Activated:Connect(function() unarm() menus.build() end)
mix.Activated:Connect(function() unarm() menus.mix() end)
event.OnClientEvent:Connect(function(on)
 update(on)
 night.held="popper"
 kit.armedChanged:Fire()
end)
update(p:GetAttribute("OrchardTesting")==true)