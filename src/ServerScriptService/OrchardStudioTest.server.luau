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
local H=game.ServerScriptService.Server
local Data=require(H.Data)
local W=require(H.Combat)
local T=require(H.Turrets)
local Players=game:GetService("Players")
local backup={}
local originalCap=T.cap
local function clone(t)
 if type(t)~="table" then return t end
 local c={} for k,v in t do c[k]=clone(v) end return c
end
local function protect(plr)
 if Data.get(plr) then plr:SetAttribute("NoSave",true) end
end
local function refresh()
 local any=next(backup)~=nil
 skins(any)
 T.cap=any and function() return math.max(100,originalCap()) end or originalCap
 RS.State:SetAttribute("TurretCap",T.cap())
end
-- a dozen zombies that walk at the player, for trying weapons by day. They go away after a minute.
local Z=require(H.Zombies)
local function horde(plr)
 local char=plr.Character
 if not char then return end
 local at,look=char:GetPivot().Position,char:GetPivot().LookVector*Vector3.new(1,0,1)
 local side=Vector3.new(-look.Z,0,look.X)
 Z.drill=os.clock()+60
 local kinds={"shambler","crawler","shadow","shambler","brute","bloater"}
 for i=0,11 do
  local pos=at+look*(24+i//6*9)+side*((i%6-2.5)*6)-Vector3.new(0,3,0)
  local z=Z.make(kinds[i%6+1],3,pos,-look)
  z.roam=function() end
  task.spawn(function()
   local began=os.clock()
   while not z.dead and os.clock()-began<60 and plr.Parent and plr.Character do
    local dt=task.wait(0.1)
    if z.burnUntil>os.clock() then Z.damage(z,z.burn*dt,nil,{dot=true}) end
    local gap=(plr.Character:GetPivot().Position-z.pos)*Vector3.new(1,0,1)
    if Z.fuse(z,os.clock(),{{pos=plr.Character:GetPivot().Position}}) then continue end -- bloaters burst here too
    if gap.Magnitude>8 then z.pos+=gap.Unit*z.speed*0.5*(z.slowUntil>os.clock() and z.slow or 1)*dt end
    z.root.CFrame=CFrame.lookAlong(z.pos,gap.Magnitude>0.1 and gap.Unit or look)
   end
   if not z.dead then z.dead=true Z.alive[tostring(z.id)]=nil z.root:Destroy() end
  end)
 end
end
-- the next mini boss, walking about where you look. It fights like the ones out in the ruins, by day only
local Titans=require(H.Titans)
local nextBoss=0
local function boss(plr)
 local char=plr.Character
 if not char then return end
 for _,z in Titans.extra do if not z.dead then z.dead=true Z.alive[tostring(z.id)]=nil z.root:Destroy() end end
 table.clear(Titans.extra)
 nextBoss=nextBoss%#C.MiniOrder+1
 local at=char:GetPivot().Position+char:GetPivot().LookVector*Vector3.new(34,0,34)-Vector3.new(0,3,0)
 table.insert(Titans.extra,Titans.release(C.MiniOrder[nextBoss],at,1,function() end))
end
local Events=require(H.Events)
local event=Instance.new("RemoteEvent")
event.Name="OrchardStudioToggle"
event.OnServerEvent:Connect(function(plr,on,q)
 if on=="world" and type(q)=="table" and backup[plr] then
  if q.go then
   for _,m in game:GetService("HttpService"):JSONDecode(RS.State:GetAttribute("Marks") or "[]") do
    local hit=workspace:Raycast(Vector3.new(m.x,300,m.z-14),Vector3.new(0,-500,0))
    if plr.Character and hit then plr.Character:PivotTo(CFrame.new(hit.Position+Vector3.new(0,5,0))) end
   end
  else Events.test(q) end
  return
 end
 if on=="boss" and Run:IsStudio() and backup[plr] then boss(plr) return end
 if on=="horde" and Run:IsStudio() and backup[plr] then horde(plr) return end
 if not Run:IsStudio() or typeof(on)~="boolean" or (backup[plr]~=nil)==on then return end
 local p=Data.get(plr)
 if not p or not W.ammo[plr] then return end
 if on then
  for _,other in Players:GetPlayers() do protect(other) end
  local temp=clone(p)
  backup[plr]={profile=p,ammo=W.ammo[plr]}
  Data.profiles[plr]=temp
  temp.vault=clone(p.vault) temp.coins=999999
  for id in C.Weapons do temp.weapons[id]=temp.weapons[id] or 0 end
  for i,id in C.CropOrder do
   temp.items[id]=999
   temp.items["seed_"..id]=999
   temp.items["rare_"..id]=99
   local nxt=C.CropOrder[i%#C.CropOrder+1]
   temp.items[C.crossId(id,nxt)]=10 temp.items[C.crossId(nxt,id,C.CropOrder[(i+2)%#C.CropOrder+1])]=10
  end
  for id in previews do temp.items[id]=10 end
  for _,id in C.WildOrder do temp.items[id]=5 end -- the eight Wildbloom plants, first in the workbench list
  -- crates to open, petals to spend and one of the rarest plant, so every look can be tried
  for _,id in require(RS.Shared.Loot).CrateOrder do temp.items["crate_"..id]=50 end
  temp.items.mix_pumpkin_sunflower_6=1 temp.items.scrap=200 temp.petals=20000
  W.setup(plr)
  for _,g in W.ammo[plr].guns do g.reserve=9999 end
 else
  local b=backup[plr]
  Data.profiles[plr]=b.profile
  W.ammo[plr]=b.ammo
  backup[plr]=nil
 end
 refresh()
 local a=W.ammo[plr]
 a.drawn=false
 a.held=C.arsenal(Data.get(plr))[2]
 W.hold(plr,W.armed(plr) and a.held or nil)
 plr:SetAttribute("OrchardTesting",on)
 Data.push(plr)
 W.push(plr)
 event:FireClient(plr,on)
end)
Players.PlayerRemoving:Connect(function(plr) backup[plr]=nil refresh() end)
event.Parent=RS
local function attach(plr)
 local gui=plr:WaitForChild("PlayerGui")
 if not gui:FindFirstChild("OrchardControls") then local screen=Instance.new("ScreenGui") screen.Name="OrchardControls" screen.ResetOnSpawn=false screen.DisplayOrder=25 script.OrchardControls:Clone().Parent=screen screen.Parent=gui end
end
Players.PlayerAdded:Connect(attach)
for _,plr in Players:GetPlayers() do task.spawn(attach,plr) end