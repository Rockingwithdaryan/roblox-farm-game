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
-- Keep the Studio shortcuts off the phone layout.
gui.Enabled=not game:GetService("UserInputService").TouchEnabled
local function button(y,label)
 local b=Instance.new("TextButton")
 b.Size=UDim2.fromOffset(116,36)
 b.Position=UDim2.new(1,-380,0,y) -- left of the game's own side buttons, so those can be clicked
 b.BackgroundColor3=Color3.fromRGB(45,36,33)
 b.TextColor3=Color3.fromRGB(255,234,177)
 b.Font=Enum.Font.FredokaOne b.TextSize=13 b.Text=label
 Instance.new("UICorner",b).CornerRadius=UDim.new(0,10)
 local edge=Instance.new("UIStroke",b) edge.ApplyStrokeMode=Enum.ApplyStrokeMode.Border edge.Color=Color3.fromRGB(231,180,92)
 b.Parent=gui return b
end
local toggle=button(90,"Hacks • OFF")
local build=button(133,"Test turrets")
local mix=button(176,"Mix crops")
local horde=button(305,"12 zombies • V")
local arena=button(348,"Go to arena")
local boss=button(391,"Next mini boss • N")
local world=button(434,"Events and weather")
-- Flight and super speed, for looking around the map in Studio. Z flies, C is super speed.
local UIS=game:GetService("UserInputService")
local FLY,FLY_FAST,RUN=140,340,130
local fly=button(133,"Fly • Z")
local fast=button(176,"Speed • C")
local flying,running,push,turn=false,false,nil,nil
local function place(on) fly.Position=UDim2.new(1,-380,0,on and 219 or 133) fast.Position=UDim2.new(1,-380,0,on and 262 or 176) end
local function show()
 fly.Text=flying and "Fly • ON" or "Fly • Z"
 fast.Text=running and "Speed • ON" or "Speed • C"
 fly.BackgroundColor3=flying and Color3.fromRGB(29,113,76) or Color3.fromRGB(45,36,33)
 fast.BackgroundColor3=running and Color3.fromRGB(29,113,76) or Color3.fromRGB(45,36,33)
end
local function setFly(on)
 local ch=p.Character
 local root,hum=ch and ch:FindFirstChild("HumanoidRootPart"),ch and ch:FindFirstChildOfClass("Humanoid")
 if on and (not root or not hum or hum.Health<=0) then return end
 flying=on
 if push then push:Destroy() push=nil end
 if turn then turn:Destroy() turn=nil end
 if hum then hum.PlatformStand=on end
 if on then
  local at=root:FindFirstChild("RootAttachment") or Instance.new("Attachment",root)
  push=Instance.new("LinearVelocity") push.Attachment0=at push.MaxForce=math.huge push.VectorVelocity=Vector3.zero push.Parent=root
  turn=Instance.new("AlignOrientation") turn.Mode=Enum.OrientationAlignmentMode.OneAttachment turn.Attachment0=at turn.RigidityEnabled=true turn.CFrame=root.CFrame.Rotation turn.Parent=root
 elseif hum then hum:ChangeState(Enum.HumanoidStateType.Freefall) end
 show()
end
horde.Activated:Connect(function() event:FireServer("horde") end)
boss.Activated:Connect(function() event:FireServer("boss") end)
-- turrets can only stand in the arena, so this saves the walk
arena.Activated:Connect(function() if p.Character then p.Character:PivotTo(CFrame.lookAt(Vector3.new(70,8,20),Vector3.new(140,8,20))) end end)
local function setFast(on) running=on show() end
fly.Activated:Connect(function() setFly(not flying) end)
fast.Activated:Connect(function() setFast(not running) end)
UIS.InputBegan:Connect(function(input,used)
 if used or UIS:GetFocusedTextBox() then return end
 if input.KeyCode==Enum.KeyCode.Z then setFly(not flying) elseif input.KeyCode==Enum.KeyCode.C then setFast(not running) elseif input.KeyCode==Enum.KeyCode.V and p:GetAttribute("OrchardTesting") then event:FireServer("horde") elseif input.KeyCode==Enum.KeyCode.N and p:GetAttribute("OrchardTesting") then event:FireServer("boss") end
end)
p.CharacterRemoving:Connect(function() flying=false push=nil turn=nil show() end)
Run.PreSimulation:Connect(function()
 local hum=p.Character and p.Character:FindFirstChildOfClass("Humanoid")
 if not hum then return end
 if flying and push then
  local cam=workspace.CurrentCamera.CFrame
  -- the walking direction, tilted to where the camera looks
  local flat=cam.LookVector*Vector3.new(1,0,1)
  local move=hum.MoveDirection
  local dir=flat.Magnitude>0.01 and cam.LookVector*move:Dot(flat.Unit)+cam.RightVector*move:Dot(cam.RightVector) or move
  if not UIS:GetFocusedTextBox() then
   if UIS:IsKeyDown(Enum.KeyCode.Space) then dir+=Vector3.yAxis end
   if UIS:IsKeyDown(Enum.KeyCode.LeftControl) then dir-=Vector3.yAxis end
  end
  local quick=running or UIS:IsKeyDown(Enum.KeyCode.LeftShift)
  push.VectorVelocity=dir.Magnitude>0.05 and dir.Unit*(quick and FLY_FAST or FLY) or Vector3.zero
  if flat.Magnitude>0.05 then turn.CFrame=CFrame.lookAlong(Vector3.zero,flat) end
 end
end)
-- the game sets the walking speed every frame, so this puts the fast one back each time
local function keepFast(ch)
 local hum=ch:WaitForChild("Humanoid")
 local function set() if running and hum.WalkSpeed~=RUN then hum.WalkSpeed=RUN end end
 hum:GetPropertyChangedSignal("WalkSpeed"):Connect(set)
 Run.PreAnimation:Connect(function() if hum.Parent then set() end end)
end
p.CharacterAdded:Connect(keepFast)
if p.Character then task.spawn(keepFast,p.Character) end
local function update(on)
 skins(on)
 toggle.Text=on and "Hacks • ON" or "Hacks • OFF"
 toggle.BackgroundColor3=on and Color3.fromRGB(29,113,76) or Color3.fromRGB(45,36,33)
 build.Visible=on mix.Visible=on horde.Visible=on arena.Visible=on boss.Visible=on world.Visible=on place(on)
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
-- picks today's event, weather, market news or tonight's special night, and brings it at once
world.Activated:Connect(function()
 unarm()
 local Ev=require(RS.Shared.Events)
 local function list(title,what,order,from,back)
  menus.show("test",title,"Studio only. It starts right away.",function()
   for _,id in order do menus.row(from[id].icon or "*",from[id].name or id,from[id].say or from[id].desc or from[id].now or "",{{text="Start",w=100,fn=function() event:FireServer("world",{[what]=id}) menus.close() end}}) end
  end)
 end
 menus.show("test","Events and weather","Studio only.",function()
  menus.row("🗺️","Go to today's event","Takes you beside its mark",{{text="Go",w=100,fn=function() event:FireServer("world",{go=true}) menus.close() end}})
  menus.row("📦","Day event","",{{text="Pick",w=100,fn=function() list("Day event","kind",Ev.DayOrder,Ev.Day) end}})
  menus.row("⛅","Weather","",{{text="Pick",w=100,fn=function() list("Weather","weather",Ev.WeatherOrder,Ev.Weather) end}})
  menus.row("📈","Market news","",{{text="Pick",w=100,fn=function() list("Market","market",Ev.MarketOrder,Ev.Market) end}})
  menus.row("🌙","Tonight","",{{text="Pick",w=100,fn=function() list("Tonight","night",C.EventOrder,C.Events) end}})
 end)
end)
event.OnClientEvent:Connect(function(on)
 update(on)
 night.held="popper"
 kit.armedChanged:Fire()
end)
update(p:GetAttribute("OrchardTesting")==true)