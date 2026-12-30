"""Checks every edit against src/ (each old text must occur exactly once) and writes edits.luau, to be run in Studio's Edit mode.
Run from the repo root: python -I drafts/powers/make_edits.py"""
import io, os
C='StarterPlayer/StarterPlayerScripts/Client/'; S='ServerScriptService/Server/'; R='ReplicatedStorage/Shared/'
P={C:'game.StarterPlayer.StarterPlayerScripts.Client.',S:'game.ServerScriptService.Server.',R:'game.ReplicatedStorage.Shared.'}
E=[
(R,'Config',[(
'''	d.relic, d.rarity, d.price = true, Loot.relic[id].rarity, 0
	C.Weapons[id] = d
end
''','''	d.relic, d.rarity, d.price = true, Loot.relic[id].rarity, 0
	C.Weapons[id] = d
end
-- Right click does an ability on these instead of aiming (Whiteout, the sniper, keeps its scope). It uses no ammo. cool: seconds until the next one.
-- The damage is in Server.Powers, the pictures are in Client.PowersFx. Bloodmoon's and Stormbell's are older and live in Arcana.
for id, q in {
	basilisk = { "Stone Gaze", 12 }, ripsaw = { "Saw Ring", 14 }, leviathan = { "Tidal Wave", 12 }, requiem = { "Grand Chord", 14 }, cindermaw = { "Fireball", 10 },
	eventide = { "Dark Step", 12 }, sunfall = { "Phoenix", 14 }, encore = { "Bass Drop", 12 }, hivequeen = { "Swarm", 14 },
	bloodmoon = { "Crescent Throw", C.Weapons.bloodmoon.cool }, stormbell = { "Thunder Leap", C.Weapons.stormbell.cool },
} do C.Weapons[id].alt = { name = q[1], cool = q[2] } end
''')]),
(S,'Combat',[(
'Net.Shot.OnServerEvent:Connect(function(plr, origin, tip, hits, x)','Net.Shot.OnServerEvent:Connect(function(plr, origin, tip, hits, x, alt)'),(
'''		if d.act and x and (d.melee or x < 0) then
''','''		if alt == true then -- the right click ability of a crate weapon. Each weapon cools down by itself, also while another is in hand
			local power = d.alt and Arcana.alt[d.act]
			local way = tip - origin
			if not power or way.Magnitude < 1 then return end
			a.alts = a.alts or {}
			if os.clock() < (a.alts[a.held] or 0) then return end
			a.alts[a.held] = os.clock() + d.alt.cool - 0.4
			if way.Magnitude > 110 then tip = origin + way.Unit * 110 end
			return power(plr, d, origin, tip, d.damage * mult)
		end
		if d.act and x and (d.melee or x < 0) then
''')]),
(S,'Arcana',[(
'local hive = { till = os.clock() + 10,','local hive = { at = tip, till = os.clock() + 10,'),(
'A.act = act\n','''A.act = act
-- the right click abilities
A.alt = require(script.Parent.Powers)({ near = near, burn = burn, slow = slow, pool = pool, floor = floor, own = own, where = where })
''')]),
(C,'Puppets',[(
'local Glow = require(script.Parent.Glow)\n','local Glow = require(script.Parent.Glow)\nlocal Impact = require(script.Parent.Impact)\n'),(
'''		if not z.swallowed then
''','''		if not z.swallowed then
			if not z.def.prop then Impact.killed(z) end
''')]),
(C,'Night',[(
'local Glow = require(script.Parent.Glow)\n','local Glow = require(script.Parent.Glow)\nlocal Impact = require(script.Parent.Impact)\n'),(
'''		Glow.shot(from, cam.LookVector, d.color, math.min(1, 0.2 + d.recoil * 0.16))
		for _ = 1, d.pellets or 1 do
''','''		Glow.shot(from, cam.LookVector, d.color, math.min(1.1, 0.25 + d.recoil * 0.19))
		Impact.muzzle(from, cam.LookVector, d.color, d.recoil)
		local weight = math.clamp(d.recoil * 0.26, 0.2, 1) * (d.pellets and 0.5 or 1)
		for pellet = 1, d.pellets or 1 do
'''),(
'''Glow.hit(stop, d.color, 0.1) Fx.burst(stop, r.Instance:IsA("Terrain") and Color3.fromRGB(110, 90, 60) or r.Instance.Color, 2, 10, 0.25) end''',
'''Impact.surface(r, d.color, weight) end'''),(
'''					puppet.flinch, puppet.bled = 1, os.clock()
''','''					puppet.flinch, puppet.bled = 1 + weight * 0.8, os.clock()
					Impact.push(puppet, dir, 8 + d.recoil * 6)
					Impact.blink(puppet.rig.model, head and Color3.fromRGB(255, 214, 90) or Color3.new(1, 1, 1), head and 1 or weight)
'''),(
'head and 0.9 or 0.25)\n','head and 1.1 or 0.25 + weight * 0.4)\n'),(
'''			Fx.beam(from, stop, d.color, d.splash and 0.4 or 0.1 + d.recoil * 0.03, 0.12)
''','''			if d.splash then Fx.beam(from, stop, d.color, 0.4, 0.12) elseif pellet <= 6 then Impact.tracer(from, stop, d.color, 0.14 + d.recoil * 0.05) end
'''),(
'''						z.bled = os.clock()
						Glow.blood(''','''						z.bled = os.clock()
						Impact.push(z, from.LookVector, d.relic and 30 or 20)
						Glow.blood('''),(
'''function act.send(tip: Vector3, hits, x: number?)''','''-- the right click ability: told to the server, and felt in the hands
function act.alt(tip: Vector3)
	Kit.Net.Shot:FireServer(workspace.CurrentCamera.CFrame.Position, tip, {}, nil, true)
	kick, climb, lastShot = math.min(3, kick + 1.8), climb + 1.6, os.clock()
end
function act.send(tip: Vector3, hits, x: number?)'''),(
'and not Night.free and not d.melee and not reloading and not Night.blocked\n','and not Night.free and not d.melee and not d.alt and not reloading and not Night.blocked\n'),(
'free and queued, free and actions.Aim:GetState(), free) end\n','free and queued, free and (actions.Aim:GetState() or Night.altTap == true), free) end\n\t\tNight.altTap = false\n')]),
(C,'Arcana',[(
'require(script.Parent.ArcanaFx)\n','require(script.Parent.ArcanaFx)\nlocal PowersFx = require(script.Parent.PowersFx)\n'),(
'local hold, streak, again, cool, wasAim = 0, 0, 0, 0, false\n','local hold, streak, again, wasAim = 0, 0, 0, false\nlocal cools, want = {}, 0 -- cools: weapon -> when its ability is ready. want: until when a press of the ability still counts\n'),(
'''	local left = cool - os.clock()
	show(left > 0 and 1 - left / d.cool or 0, d.color)
''','''	local left = A.cooling(current)
'''),(
'		cool = os.clock() + d.cool\n','		cools[current] = os.clock() + d.cool\n'),(
'local function special(d, act, aim, go)\n','''-- seconds until the weapon's ability can be used again
function A.cooling(id: string?): number return math.max(0, (cools[id or ""] or 0) - os.clock()) end
-- DARK STEP: where a blink of up to 30 studs ends. It stops at walls, needs a floor, and stays inside the arena at night and out of the tree
local function landing(root): Vector3?
	local params = RaycastParams.new()
	local skip = { root.Parent, workspace.CurrentCamera }
	for _, name in { "Fx", "Glow", "Puppets", "Zombies" } do local q = workspace:FindFirstChild(name) if q then table.insert(skip, q) end end
	params.FilterDescendantsInstances, params.RespectCanCollide = skip, true
	local look = workspace.CurrentCamera.CFrame.LookVector * V(1, 0, 1)
	if look.Magnitude < 0.05 then return nil end
	look = look.Unit
	local from = root.Position
	local under = workspace:Raycast(from, V(0, -12, 0), params)
	local high = under and from.Y - under.Position.Y or 3
	local wall = workspace:Spherecast(from, 1.4, look * 30, params)
	local far = wall and wall.Distance - 1 or 30
	while far > 6 do
		local at = from + look * far
		local out = (at * V(1, 0, 1)).Magnitude
		local floor = workspace:Raycast(at + V(0, 3, 0), V(0, -high - 9, 0), params)
		if floor and out > C.TreeRadius + 3 and not (Kit.night() and C.inArena(from) and out > C.WallRadius - 6) then return V(at.X, floor.Position.Y + high + 0.2, at.Z) end
		far -= 3
	end
	return nil
end
local function power(d, act)
	local cam = workspace.CurrentCamera.CFrame
	local root = Kit.player.Character and Kit.player.Character:FindFirstChild("HumanoidRootPart")
	if not root then return end
	local to
	if d.act == "orb" then
		to = landing(root)
		if not to then return Kit.sound("click", nil, 0.6) end -- nowhere to go: nothing is used up
	end
	cools[current] = os.clock() + d.alt.cool
	act.alt(d.act == "breath" and (act.trace(110, 1)) or cam.Position + cam.LookVector * 40)
	if to then
		local from = root.Position
		PowersFx.step(from, to)
		-- the server hears of it first, so that the black hole opens where the player stood
		task.delay(0.05, function()
			if not root.Parent then return end
			root.Parent:PivotTo(CFrame.new(to) * root.CFrame.Rotation)
			root.AssemblyLinearVelocity = Vector3.zero
		end)
	end
end
local function special(d, act, aim, go)
'''),(
'	on[d.act](d, act, dt, held, pressed, aim)\n','''	if d.alt and not d.melee then
		if aim and not wasAim then want = os.clock() + 0.35 end
		wasAim = aim
		if want > os.clock() and free and A.cooling(current) <= 0 and act.ready() then
			want = 0
			power(d, act)
		end
	end
	on[d.act](d, act, dt, held, pressed, aim)
''')]),
]
STUDIO=[(C+'Start.client.luau','game.StarterPlayer.StarterPlayerScripts.Client.Start',[(
'nightPads[4].Activated:Connect(function() Night.aimTap = not Night.aimTap end)\n','''-- on the crate weapons with an ability the same button uses it
nightPads[4].Activated:Connect(function()
	if C.Weapons[Night.held].alt then Night.altTap, Night.aimTap = true, false else Night.aimTap = not Night.aimTap end
end)
require(script.Parent.AltBadge).start(nightPads[4], nightPads[4]:FindFirstChild("Sight"), function() return Night.held end)
'''),(
'	Kit.picture(art, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.6, 0.6), Parent = b })\n',
'	Kit.picture(art, { Name = "Sight", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.6, 0.6), Parent = b })\n')])]
jobs=[]
for f,n,l in E:
    p=next(q for q in (n+'.luau',n+'.server.luau') if os.path.exists('src/'+f+q)); jobs.append((f+p,P[f]+n,l))
jobs+=STUDIO
out=io.StringIO(); bad=0
out.write('-- Made by make_edits.py. Run in Edit mode after the four new modules are in place and _G.E is defined.\nlocal out = {}\n')
for p,path,l in jobs:
    s=open('src/'+p,encoding='utf-8').read().replace('\r\n','\n')
    for i,(o,n) in enumerate(l,1):
        k=s.count(o)
        if k!=1: bad+=1; print('BAD',p,i,k,o[:70].strip())
        else: s=s.replace(o,n)
    assert ']==]' not in ''.join(a+b for a,b in l)
    out.write('table.insert(out, _G.E(%s, {\n'%path+''.join('\t{ [==[\n%s]==], [==[\n%s]==] },\n'%q for q in l)+'}))\n')
out.write('return table.concat(out, "\\n")\n')
if bad: raise SystemExit(f'{bad} edits do not fit')
open('drafts/powers/edits.luau','w',encoding='utf-8',newline='\n').write(out.getvalue()); print('all edits fit', sum(len(l) for *_,l in jobs))
