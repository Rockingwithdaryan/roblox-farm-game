-- One run: what starts fresh, what stays, and what a player brings along.
-- profile.run = { id, at, host, weapon, turret, built, left }: the run they are in. id is the farm server's id, at the last time it was saved. left: they rode away, so it is over for them.
-- profile.vault = { weapons, turrets }: legendary weapons and rare turrets they own for good. profile.bring = { weapon, turret }: the two picked in the depot.
-- profile.pack = { coins, items, weapons }: things won in the depot, handed over when the next run starts.
-- profile.old: the farm from before there were runs. Nothing reads it, and nothing deletes it.
local C = require(game:GetService("ReplicatedStorage").Shared.Config)
local R = {}

-- anything that is kept for good and was found in a run goes in the vault
function R.sweep(p)
	for id in p.weapons do if C.keptWeapon(id) then p.vault.weapons[id] = true end end

end

-- Takes away everything that belongs to a run. Crates stay.
function R.strip(p)
	R.sweep(p)
	local keep = {}
	for id, n in p.items do if C.keptItem(id) then keep[id] = n end end
	p.items, p.coins, p.world, p.run = keep, 0, nil, nil
	p.weapons, p.kit = { pitchfork = 0, popper = 0 }, { melee = "pitchfork", one = "popper" }
	p.perks, p.chests, p.hunt, p.gifted = {}, {}, {}, {}
	for id in p.talked do p.talked[id] = 0 end -- they still know this player, and can be talked to on day 1
end

function R.begin(p, id: string)
	R.strip(p)
	local w, t = p.bring.weapon, p.bring.turret
	-- weapon and turret: what this run lets them buy from Bram and make at the cauldron. built: how many of that turret they made
	p.run = { id = id, at = os.time(), built = 0, weapon = w and p.vault.weapons[w] and C.Weapons[w] and w or nil, turret = t and p.vault.turrets[t] and C.turret(t) and t or nil }
	p.coins = C.StartCoins + p.pack.coins
	for q, n in C.StartItems do p.items[q] = (p.items[q] or 0) + n end
	for q, n in p.pack.items do p.items[q] = (p.items[q] or 0) + n end
	for w in p.pack.weapons do if C.Weapons[w] then p.weapons[w] = 0 end end
	p.pack = { coins = 0, items = {}, weapons = {} }

end

-- may this player go back into the run they were in? Only after losing the connection, and not for long
function R.open(p): boolean return p.run ~= nil and p.world ~= nil and not p.run.left and os.time() - p.run.at <= C.Rejoin end

-- a save from before there were runs: the farm is put aside, the rest becomes the vault
function R.adopt(p, new: boolean)
	if not p.vault then
		p.vault, p.bring, p.pack = { weapons = {}, turrets = {} }, {}, { coins = 0, items = {}, weapons = {} }
		if not new then
			p.old = { coins = p.coins, items = table.clone(p.items), weapons = p.weapons, kit = p.kit, perks = p.perks, chests = p.chests, hunt = p.hunt, world = p.world }
			p.run = { id = "", at = 0, host = true }
			for _, t in p.world and p.world.turrets or {} do
				if C.keptTurret(t[1]) and (t[6] == nil or t[6] == p.uid) then p.vault.turrets[t[1]] = true end
			end
			for id, n in p.items do if n > 0 and C.keptTurret(id) then p.vault.turrets[id] = true end end
			R.strip(p)
		end
	end
end
return R
