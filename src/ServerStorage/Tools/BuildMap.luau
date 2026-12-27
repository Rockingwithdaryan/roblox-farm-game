-- Editor helper: places every building, tree and prop. Re-run after changing ReplicatedStorage.Assets.
local RS=game:GetService("ReplicatedStorage")
local A=RS.Assets
local V,rgb,M=Vector3.new,Color3.fromRGB,Enum.Material
return function()
 local rng=Random.new(7)
 local function folder(p,n) local f=p:FindFirstChild(n) if f then f:Destroy() end f=Instance.new("Folder") f.Name=n f.Parent=p return f end
 for _,a in A:GetChildren() do a.WorldPivot=CFrame.new() local cf=a:GetBoundingBox() a.WorldPivot=cf end
 local farm,map=folder(workspace,"Farm"),folder(workspace,"Map") folder(workspace,"Zombies") folder(workspace,"Npcs")
 local rp=RaycastParams.new() rp.FilterType=Enum.RaycastFilterType.Include rp.FilterDescendantsInstances={workspace.Terrain}
 local function ground(x,z) local r=workspace:Raycast(V(x,400,z),V(0,-600,0),rp) if r then return r.Position.Y,r.Material,r.Normal end return 0,M.Water,V(0,1,0) end
 local function part(p,name,size,cf,col,mat,shape) local b=Instance.new("Part") b.Name=name b.Size=size b.CFrame=cf b.Color=col or rgb(150,150,150) b.Material=mat or M.SmoothPlastic b.Anchored=true b.TopSurface=0 b.BottomSurface=0 if shape then b.Shape=shape end b.Parent=p return b end
 local function put(p,key,x,z,yaw,scale,collide,sink,y) local c=A[key]:Clone() if scale and scale~=1 then c:ScaleTo(c:GetScale()*scale) end local _,s=c:GetBoundingBox() y=y or ground(x,z)
  c:PivotTo(CFrame.new(x,y+s.Y/2-(sink or 0),z)*CFrame.Angles(0,yaw or 0,0)) for _,d in c:GetDescendants() do if d:IsA("BasePart") then d.Anchored=true d.CanCollide=collide~=false d.CastShadow=true end end c.Parent=p return c,s end
 local function facing(x,z,tx,tz) return math.atan2(x-tx,z-tz) end
 local function lamp(p,x,z) local l=put(p,"D_LANTERN",x,z,0,1,true,0) local q=part(l,"Glow",V(.5,.5,.5),CFrame.new(l:GetPivot().Position+V(0,4,0))) q.Transparency=1 q.CanCollide=false local li=Instance.new("PointLight") li.Color=rgb(255,200,120) li.Range=34 li.Brightness=1.3 li.Parent=q return l end
 -- FARM
 local tree=put(farm,"HEARTTREE",0,0,0,1,false,1.5,2) tree.Name="HeartTree"
 local trunk=part(farm,"TreeTrunk",V(40,17,17),CFrame.new(0,21,0)*CFrame.Angles(0,0,math.rad(90)),nil,nil,Enum.PartType.Cylinder) trunk.Transparency=1
 local glow=part(farm,"TreeGlow",V(1,1,1),CFrame.new(0,30,0)) glow.Transparency=1 glow.CanCollide=false local gl=Instance.new("PointLight") gl.Color=rgb(255,220,120) gl.Range=60 gl.Brightness=1.5 gl.Parent=glow
 local dome=part(farm,"Barrier",V(306,306,306),CFrame.new(0,2,0),rgb(255,214,110),M.ForceField,Enum.PartType.Ball) dome.Transparency=.2 dome.CanCollide=false dome.CanQuery=false dome.CanTouch=false dome.CastShadow=false
 local wall=folder(farm,"Hedge")
 for q=0,3 do for i=0,13 do local a=math.rad(q*90+4.4+(i+.5)*81.2/14) local p=V(math.cos(a)*150,0,math.sin(a)*150) local cf=CFrame.lookAt(p,V(0,0,0))
  part(wall,"Hedge",V(15.9,8.6,4.4),cf*CFrame.new(0,6.4,0),rgb(66+(i%3)*8,122+(i%2)*8,56),M.Grass) part(wall,"Base",V(16,2,5.4),cf*CFrame.new(0,2.6,0),rgb(138,136,140),M.Cobblestone)
  if i%3==1 then part(wall,"Rune",V(1.4,2.6,.4),cf*CFrame.new(0,5,-2.5),rgb(255,214,110),M.Neon) end end end
 local gates=folder(farm,"Gates")
 for _,g in {{"East",V(1,0,0)},{"West",V(-1,0,0)},{"North",V(0,0,-1)},{"South",V(0,0,1)}} do local mo=Instance.new("Model") mo.Name=g[1] local cf=CFrame.lookAlong(g[2]*150,g[2])
  for _,x in {-11,11} do part(mo,"Pillar",V(4,15,5),cf*CFrame.new(x,9,0),rgb(150,148,152),M.Cobblestone) part(mo,"Cap",V(5,1.2,6),cf*CFrame.new(x,17,0),rgb(118,116,122),M.Slate) local f=part(mo,"Flame",V(1.6,2.2,1.6),cf*CFrame.new(x,18.6,0),rgb(255,180,80),M.Neon) local li=Instance.new("PointLight") li.Color=rgb(255,180,90) li.Range=40 li.Brightness=1.6 li.Parent=f end
  part(mo,"Beam",V(24,1.6,2.4),cf*CFrame.new(0,15.6,0),rgb(98,64,42),M.Wood)
  for i=1,6 do local pl=part(mo,"Plank"..i,V(18.6,1.35,.6),cf*CFrame.new(0,2.2+i*1.5,(i%2-.5)*.7)*CFrame.Angles(0,0,math.rad((i*37%7)-3)),rgb(150+i*4,104,64),M.WoodPlanks) pl.Transparency=1 pl.CanCollide=false pl.CanQuery=false end
  local b=part(mo,"Blocker",V(18,16,2),cf*CFrame.new(0,9,0)) b.Transparency=1 b.CanCollide=false b.CanQuery=false mo.Parent=gates end
 put(farm,"B_FARMHOUSE",84,-84,facing(84,-84,0,0),1,true,.4,2) put(farm,"B_BARN",-84,-84,facing(-84,-84,0,0),1,true,.2,2)
 local spots=folder(farm,"Spots") local function spot(n,x,z,reach,y) local p=part(spots,n,V(1,1,1),CFrame.new(x,y or 5,z)) p.Transparency=1 p.CanCollide=false p.CanQuery=false if reach then p:SetAttribute("Reach",reach) end end
 put(farm,"P_BIN",40,-98,facing(40,-98,20,-60),1.2,true,0,2) spot("Bin",40,-98,14)
 put(farm,"P_WORKBENCH",-40,-98,facing(-40,-98,-20,-60),1.2,true,0,2) spot("Bench",-40,-98,14)
 put(farm,"P_CRATE",-26,-26,facing(-26,-26,-60,-60),1,true,0,2) spot("Crate",-26,-26,11)
 put(farm,"P_AMMO",-26,26,0,1,true,0,2) spot("Ammo",-26,26,10)
 local bell=Instance.new("Model") bell.Name="DuskBell" for _,x in {-2.2,2.2} do part(bell,"Post",V(.7,9,.7),CFrame.new(26+x,6.5,-26),rgb(98,64,42),M.Wood) end part(bell,"Top",V(6,.8,1.2),CFrame.new(26,11,-26),rgb(98,64,42),M.Wood) part(bell,"Bell",V(2.8,2.6,2.6),CFrame.new(26,8.8,-26)*CFrame.Angles(0,0,math.rad(90)),rgb(214,166,72),M.Metal,Enum.PartType.Cylinder) part(bell,"Lip",V(.4,3.4,3.4),CFrame.new(26,7.4,-26)*CFrame.Angles(0,0,math.rad(90)),rgb(190,140,56),M.Metal,Enum.PartType.Cylinder) bell.Parent=farm spot("Bell",26,-26,10)
 spot("Tree",0,0,25,6) spot("EastField",76,38,14)
 for _,f in {{-103,"west"},{52,"east"}} do for i=0,9 do for _,z in {40,90} do if i%10~=4 then part(farm,"FencePost",V(.7,3.4,.7),CFrame.new(f[1]+i*6,3.4,z),rgb(150,102,62),M.Wood) if i<9 and i~=4 and i~=3 then for _,y in {3.2,4.4} do local r=part(farm,"Rail",V(6,.35,.3),CFrame.new(f[1]+i*6+3,y,z),rgb(170,120,76),M.Wood) r.CanCollide=false end end end end end end
 local weeds=Instance.new("Model") weeds.Name="EastWeeds" weeds.Parent=farm for i=1,24 do put(weeds,i%4==0 and "N_ROCK" or "N_BUSH",55+rng:NextNumber()*48,46+rng:NextNumber()*38,rng:NextNumber()*6,.5+rng:NextNumber()*.4,true,.3,2) end
 for _,g in {{1,0},{-1,0},{0,1},{0,-1}} do for _,d in {60,110,136} do for _,s in {-11,11} do lamp(farm,g[1]*d+g[2]*s,g[2]*d+g[1]*s) end end
  for d=26,144,6 do for _,s in {-2.5,2.5} do local sp=part(farm,"PathStone",V(4.4+rng:NextNumber(),.4,4),CFrame.new(g[1]*d+g[2]*s+rng:NextNumber(-.6,.6),2.05,g[2]*d+g[1]*s+rng:NextNumber(-.6,.6))*CFrame.Angles(0,rng:NextNumber()*6,0),rgb(158,150,140),M.Cobblestone) end end end
 task.wait()
 -- TOWN
 local town=folder(map,"Town") local cx,cz=560,0
 local function th(x,z,k,s) local X,Z=cx+x,cz+z return put(town,k,X,Z,facing(X,Z,cx,cz),s or 1,true,.4) end
 part(town,"Plaza",V(1,84,84),CFrame.new(cx,7.75,cz)*CFrame.Angles(0,0,math.rad(90)),rgb(176,164,148),M.Cobblestone,Enum.PartType.Cylinder)
 put(town,"D_FOUNTAIN",cx,cz,0,1.6,true,0,8.2)
 th(0,-74,"B_SEEDSHOP") th(66,-62,"B_SMITHY") th(90,4,"B_INN") th(64,68,"B_TONIC") th(0,76,"B_WORKSHOP") th(-62,-72,"B_COTTAGE") th(-66,70,"B_COTTAGE",.95) th(-104,-52,"B_COTTAGE",.9) th(-106,50,"B_COTTAGE",1.05) th(44,-112,"B_COTTAGE") th(38,114,"B_COTTAGE",.9)
 th(-30,-34,"P_STALL") th(-32,34,"P_STALL") for _,p in {{24,-26},{-24,-24},{24,26},{-24,24},{-60,-10},{-60,10},{-96,-10},{-96,10},{40,-14},{40,18}} do lamp(town,cx+p[1],cz+p[2]) end
 for _,p in {{-16,-20},{16,20},{18,-18},{-18,18}} do th(p[1],p[2],"D_BENCH") end for _,p in {{-12,-58},{12,-58},{40,-48},{34,52},{-12,60},{12,60},{70,-14},{70,20}} do th(p[1],p[2],"D_FLOWERPOT",1.1) end
 -- bridge
 local br=Instance.new("Model") br.Name="Bridge" br.Parent=map do local x0,x1=287,373 local y0,y1=(ground(x0,-3)),(ground(x1,-3)) local n=29 for i=0,n-1 do local u=(i+.5)/n local x=x0+(x1-x0)*u local y=y0+(y1-y0)*u+math.sin(u*math.pi)*3 part(br,"Deck",V((x1-x0)/n+.25,.8,15),CFrame.new(x,y-.3,-3)*CFrame.Angles(0,0,math.rad((i%3-1)*.6)),rgb(150+(i%3)*8,106,68),M.WoodPlanks) if i%4==0 then for _,z in {-10,4} do part(br,"Post",V(1,5,1),CFrame.new(x,y+2,z),rgb(98,64,42),M.Wood) end end for _,z in {-10,4} do part(br,"Rail",V((x1-x0)/n+.3,.5,.5),CFrame.new(x,y+3.6,z),rgb(120,80,50),M.Wood) end end for _,x in {305,330,355} do for _,z in {-9,3} do part(br,"Leg",V(2,24,2),CFrame.new(x,-7,z),rgb(98,64,42),M.Wood) end end end
 -- LANDMARKS
 local marks=folder(map,"Landmarks")
 put(marks,"B_RUIN",-540,0,facing(-540,0,0,0),1,true,1) put(marks,"B_CRYPT",0,572,facing(0,572,0,0),1,true,.6)
 local wy=ground(190,-330) local wm=put(marks,"B_WINDMILL",190,-330,facing(190,-330,0,0),1,true,1.5) wm.Name="Windmill"
 for i=1,46 do local a,r=rng:NextNumber()*6.28,18+rng:NextNumber()*78 local x,z=math.cos(a)*r,540+math.sin(a)*r if math.abs(x)>9 and (z<554 or math.abs(x)>18) then put(marks,"P_GRAVE",x,z,math.pi+rng:NextNumber(-.2,.2),.8+rng:NextNumber()*.4,true,.4) end end
 for i=1,34 do local a,r=rng:NextNumber()*6.28,28+rng:NextNumber()*70 local x,z=math.cos(a)*r,-560+math.sin(a)*r if math.abs(x)>10 or z<-560 then local c=put(marks,"N_CRYSTAL",x,z,rng:NextNumber()*6,.5+rng:NextNumber()*1.3,true,1) if i%3==0 then local li=Instance.new("PointLight") li.Color=rgb(130,150,255) li.Range=36 li.Brightness=1.4 li.Parent=c:FindFirstChildWhichIsA("BasePart",true) end end end
 for i=0,13 do part(marks,"Dock",V(4.2,.6,9),CFrame.new(206+i*4,2.3,430),rgb(150+(i%3)*8,106,68),M.WoodPlanks) if i%4==1 then for _,z in {426,434} do part(marks,"Pile",V(1,16,1),CFrame.new(206+i*4,-3,z),rgb(98,64,42),M.Wood) end end end lamp(marks,204,424)
 task.wait()
 -- NATURE
 local nat=folder(map,"Nature") local placed=0
 local function scatter(key,count,fn,smin,smax,trunkR) local done,tries=0,0 while done<count and tries<count*12 do tries+=1 local x,z=fn() local y,mat,nrm=ground(x,z) local d0=math.sqrt(x*x+z*z) local dt=math.sqrt((x-560)^2+z*z)
  if d0>182 and dt>142 and y>2.2 and y<95 and nrm.Y>.72 and mat~=M.Ground and mat~=M.Water and mat~=M.Sand and math.sqrt(x*x+(z-540)^2)>104 and math.sqrt(x*x+(z+560)^2)>100 and math.sqrt((x+540)^2+z*z)>34 and math.sqrt((x-190)^2+(z+330)^2)>26 and not (math.abs(x)<24 or math.abs(z)<20) then
   local s=smin+rng:NextNumber()*(smax-smin) local c,sz=put(nat,key,x,z,rng:NextNumber()*6.28,s,false,.8) done+=1
   if trunkR then local t=part(c,"Trunk",V(16,trunkR*2*s,trunkR*2*s),CFrame.new(x,y+8,z)*CFrame.Angles(0,0,math.rad(90)),nil,nil,Enum.PartType.Cylinder) t.Transparency=1 t.CastShadow=false elseif key=="N_ROCK" then for _,d in c:GetDescendants() do if d:IsA("BasePart") then d.CanCollide=true end end end
   placed+=1 if placed%40==0 then task.wait() end end end end
 local function any() return rng:NextNumber(-720,720),rng:NextNumber(-720,720) end
 local function west() return rng:NextNumber(-720,-235),rng:NextNumber(-700,700) end
 scatter("N_PINE",190,west,.8,1.5,1.3) scatter("N_OAK",60,west,.8,1.3,1.6) scatter("N_OAK",120,any,.8,1.4,1.6) scatter("N_PINE",60,any,.8,1.4,1.3) scatter("N_ROCK",90,any,.5,1.7) scatter("N_BUSH",130,any,.7,1.3)
 for i=1,26 do local a,r=rng:NextNumber()*6.28,60+rng:NextNumber()*60 local x,z=math.cos(a)*r,540+math.sin(a)*r if math.abs(x)>16 then put(nat,"N_DEADTREE",x,z,rng:NextNumber()*6,.8+rng:NextNumber()*.5,false,1) end end
 -- FORAGE AND CHESTS
 local fs=folder(map,"ForageSpots") local function fsp(kind,n,fn) local k,t=0,0 while k<n and t<n*20 do t+=1 local x,z=fn() local y,mat,nrm=ground(x,z) if y>2 and nrm.Y>.7 and mat~=M.Water and math.sqrt(x*x+z*z)>175 then local p=part(fs,kind,V(1,1,1),CFrame.new(x,y,z)) p.Transparency=1 p.CanCollide=false p.CanQuery=false p:SetAttribute("Kind",kind) k+=1 end end end
 local function ring(x0,z0,r0,r1) return function() local a,r=rng:NextNumber()*6.28,rng:NextNumber(r0,r1) return x0+math.cos(a)*r,z0+math.sin(a)*r end end
 fsp("berry",26,west) fsp("berry",10,any) fsp("glowcap",22,ring(0,-560,20,110)) fsp("moonpetal",12,ring(0,540,30,110)) fsp("moonpetal",10,ring(330,430,132,170)) fsp("sunstone",8,ring(-540,0,20,60)) fsp("sunstone",10,ring(190,-330,20,120))
 local ch=folder(map,"Chests") for i,p in {{-540,6},{0,-610},{14,596},{190,-300},{250,430},{-560,-520},{-600,560},{600,-430},{560,500}} do local c=put(ch,"P_CHEST",p[1],p[2],facing(p[1],p[2],0,0),1,true,.2) c.Name="Chest"..i if i==5 then c:PivotTo(CFrame.new(250,4.6,430)*CFrame.Angles(0,math.rad(90),0)) end local li=Instance.new("PointLight") li.Color=rgb(255,210,110) li.Range=16 li.Brightness=1.5 li.Parent=c:FindFirstChildWhichIsA("BasePart",true) end
 -- the dome and tree are drawn from anywhere, so they never stream out
 local keep=Instance.new("Model") keep.Name="Dome" keep.ModelStreamingMode=Enum.ModelStreamingMode.Persistent dome.Parent=keep glow.Parent=keep keep.Parent=farm tree.ModelStreamingMode=Enum.ModelStreamingMode.Persistent
 local sp=workspace:FindFirstChild("SpawnLocation") or Instance.new("SpawnLocation") sp.Size=V(8,.4,8) sp.CFrame=CFrame.lookAlong(V(0,2.1,30),V(0,0,1)) sp.Anchored=true sp.Transparency=1 sp.CanCollide=false sp.Neutral=true sp.Duration=0 for _,d in sp:GetChildren() do d:Destroy() end sp.Parent=workspace
 local n=0 for _,d in workspace:GetDescendants() do if d:IsA("BasePart") then n+=1 end end return "parts "..n.." nature "..placed
end
