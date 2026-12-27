-- Editor helper: files freshly generated meshes under ReplicatedStorage.Assets.
local A=game:GetService("ReplicatedStorage").Assets
local map={SHAMBLER="Z_SHAMBLER",RUNNER="Z_RUNNER",SPITTER="Z_SPITTER",KING="Z_KING",huge="Z_BRUTE",friendly="NPC_MARLA",BLACKSMITH="NPC_BRAM",CARPENTER="NPC_JUNIPER",APOTHECARY="NPC_OSRIC",INNKEEPER="NPC_PELL",DRUID="NPC_SORREL",carrot="T_CARROT",fantasy="W_HARROW",cozy="B_FARMHOUSE",HeartTreeRaw="HEARTTREE"}
local height={Z_SHAMBLER=6,Z_RUNNER=5.4,Z_SPITTER=6,Z_BRUTE=10,Z_KING=16,NPC_MARLA=5.6,NPC_BRAM=6.2,NPC_JUNIPER=5.7,NPC_OSRIC=6.3,NPC_PELL=5.6,NPC_SORREL=5.7,T_CARROT=5.4,B_FARMHOUSE=30,HEARTTREE=80,P_GRAVE=5}
local length={W_HARROW=4.2,W_PITCHFORK=5.6,W_POPPER=2.2,W_HUSKER=3.4,W_LONGSTALK=5,W_GOURD=3.8,W_SUNLANCE=4.2}
return function()
 local out={}
 for _,m in workspace:GetChildren() do if not m:HasTag("AssistantAIGeneratedAsset") then continue end
  local word=m.Name:match("^%S+") local key=map[word] or (word:match("^%u_%u+$") and word)
  if key and not m:IsDescendantOf(A) then
   local old=A:FindFirstChild(key)
   local h=height[key]
   if not h and old then local _,s=old:GetBoundingBox() h=s.Y end
   local _,s=m:GetBoundingBox()
   if length[key] then m:ScaleTo(m:GetScale()*length[key]/s.Z) elseif h then m:ScaleTo(m:GetScale()*h/s.Y) end
   for _,p in m:GetDescendants() do if p:IsA("BasePart") then p.Anchored=true p.CanCollide=false end end
   m.Name=key m:SetAttribute("Mesh",true) for _,t in m:GetTags() do m:RemoveTag(t) end
   if old then old:Destroy() end m.Parent=A
   local cf,s2=m:GetBoundingBox() m.WorldPivot=cf
   table.insert(out,key..string.format(" %.1f %.1f %.1f",s2.X,s2.Y,s2.Z))
  end
 end
 return table.concat(out,"\n")
end
