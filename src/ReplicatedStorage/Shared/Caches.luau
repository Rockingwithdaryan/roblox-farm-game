-- The loot caches in the ruins: which look each chest gets, and how each one opens. The lids are moved by Client.Caches.
local RS = game:GetService("ReplicatedStorage")
local Caches = {}

Caches.Scale = 1.5
-- Chests built by Sites and Outskirts are named "Site" and the place. The rest are Chest1 to Chest12.
Caches.Look = {
	SiteFuel = "LASTSTOP", SiteMotel = "LASTSTOP", SiteStore = "LASTSTOP", SiteDrive = "LASTSTOP",
	SiteCamp = "HALDEN", SiteCrash = "HALDEN", SiteConvoy = "HALDEN", SiteHospital = "HALDEN", SiteWestClinic = "HALDEN",
	SiteFreight = "NORTHLINE", SiteShip = "NORTHLINE", SiteStation = "NORTHLINE", SiteHeights = "NORTHLINE",
	SiteRadio = "SWITCHYARD", SiteCity = "SWITCHYARD", SiteWestTower = "SWITCHYARD",
	SiteTwin = "FOUNDERS", SiteSchool = "FOUNDERS", SiteFair = "FOUNDERS", Chest1 = "FOUNDERS", Chest2 = "FOUNDERS", Chest3 = "FOUNDERS",
}
-- Sound ids for each look, once they are uploaded. While one is missing, Client.Caches uses sounds that ship with Roblox.
Caches.Sounds = {}
Caches.Dust = "rbxassetid://88814223646555" -- a 4 by 4 flipbook
-- Where the lid turns, and where the latch turns on the lid, at scale 1
Caches.Hinge, Caches.Latch = Vector3.new(0, 1.481, 1.124), Vector3.new(0, 0.195, -2.259)
-- Degrees, 24 for each second
Caches.Tracks = {
	SWITCHYARD = {
		lid = { 0, 0, 0, 0, 0, 0, 1.3, 4.9, 10.5, 17.7, 26.2, 35.6, 45.5, 55.5, 65.4, 74.8, 83.3, 90.5, 96.1, 99.7, 101, 100, 98, 97, 97.3, 97.7, 98, 98, 98, 98, 98, 98, 98 },
		latch = { 0, 0, 0, 17.6, 50.4, 68, 66.2, 62, 57, 52.7, 49.1, 46.1, 43.3, 40.6, 37.6, 34.2, 30.1, 25, 19.1, 14.1, 12, 13.6, 16.4, 18, 17.9, 17.7, 17.5, 17.2, 16.8, 16.5, 16.3, 16.1, 16 },
	},
	FOUNDERS = {
		lid = { 0, 0, 0, 0, 0, 0, 0.8, 3, 6.5, 11.1, 16.7, 23.1, 30.1, 37.7, 45.5, 53.5, 61.5, 69.3, 76.9, 83.9, 90.3, 95.9, 100.5, 104, 106.2, 107, 106, 104, 103, 103.3, 103.7, 104, 104 },
		latch = { 0, 0, 0, 17.6, 50.4, 68, 66.2, 61.9, 57, 52.9, 49.8, 47.4, 45.7, 44.4, 43.5, 42.6, 41.6, 40.5, 38.9, 36.7, 33.8, 29.9, 25, 19.2, 14.1, 12, 13.6, 16.4, 18, 17.7, 17, 16.3, 16 },
	},
	NORTHLINE = {
		lid = { 0, 0, 0, 0, 0, 0, 0.9, 3.6, 7.8, 13.3, 19.8, 27.2, 35.3, 43.8, 52.5, 61.2, 69.7, 77.8, 85.2, 91.7, 97.2, 101.4, 104.1, 105, 104, 102, 101, 101.3, 101.7, 102, 102, 102, 102 },
		latch = { 0, 0, 0, 17.6, 50.4, 68, 66.2, 61.9, 57, 52.9, 49.7, 47.3, 45.4, 43.8, 42.3, 40.8, 39, 36.7, 33.8, 29.9, 25, 19.2, 14.1, 12, 13.6, 16.4, 18, 17.9, 17.5, 17, 16.5, 16.1, 16 },
	},
	LASTSTOP = {
		lid = { 0, 0, 0, 0, 0, 0, 1.7, 6.3, 13.4, 22.4, 32.7, 43.8, 55.2, 66.3, 76.6, 85.6, 92.7, 97.3, 99, 98, 96, 95, 95.3, 95.7, 96, 96, 96, 96, 96, 96, 96, 96, 96 },
		latch = { 0, 0, 0, 17.6, 50.4, 68, 66.3, 62.1, 57, 52.2, 47.9, 43.8, 39.6, 35.3, 30.5, 25, 19, 14.1, 12, 13.6, 16.4, 18, 18, 17.8, 17.6, 17.4, 17.1, 16.9, 16.6, 16.4, 16.2, 16, 16 },
	},
	ORCHARD = {
		lid = { 0, 0, 0, 0, 0, 0, 1, 3.9, 8.4, 14.3, 21.3, 29.1, 37.6, 46.5, 55.5, 64.4, 72.9, 80.7, 87.7, 93.6, 98.1, 101, 102, 101, 99, 98, 98.3, 98.7, 99, 99, 99, 99, 99 },
		latch = { 0, 0, 0, 17.6, 50.4, 68, 66.2, 61.9, 57, 52.9, 49.6, 47.1, 45, 43.1, 41.3, 39.3, 36.9, 33.8, 29.9, 25, 19.2, 14.1, 12, 13.6, 16.4, 18, 17.9, 17.6, 17.2, 16.8, 16.4, 16.1, 16 },
	},
	HALDEN = {
		lid = { 0, 0, 0, 0, 0, 0, 1.2, 4.5, 9.6, 16.2, 24.1, 32.9, 42.3, 52, 61.7, 71.1, 79.9, 87.7, 94.4, 99.5, 102.8, 104, 103, 101, 100, 100.3, 100.7, 101, 101, 101, 101, 101, 101 },
		latch = { 0, 0, 0, 17.6, 50.4, 68, 66.2, 61.9, 57, 52.8, 49.4, 46.7, 44.3, 42.1, 39.8, 37.1, 33.9, 30, 25, 19.2, 14.1, 12, 13.6, 16.4, 18, 17.9, 17.7, 17.4, 17, 16.6, 16.3, 16.1, 16 },
	},
}
Caches.Length = 32 / 24

-- The angles of the lid and the latch, t seconds after opening.
function Caches.pose(look: string, t: number): (number, number)
	local q = Caches.Tracks[look] or Caches.Tracks.ORCHARD
	local at = math.clamp(t * 24, 0, 32)
	local i = math.min(31, math.floor(at))
	local u = at - i
	return q.lid[i + 1] + (q.lid[i + 2] - q.lid[i + 1]) * u, q.latch[i + 1] + (q.latch[i + 2] - q.latch[i + 1]) * u
end

-- Puts one down with the middle of its underside at `at`. loot: which entry of the list in Server.Farm.
function Caches.make(name: string, at: CFrame, loot: number, parent: Instance): Model
	local look = Caches.Look[name] or "ORCHARD"
	local source = RS.Assets:FindFirstChild("CC_" .. look)
	if not source then look = "HALDEN" source = RS.Assets.CC_HALDEN end -- the Switchyard cache is not in the place yet
	local m = source:Clone()
	m:ScaleTo(m:GetScale() * Caches.Scale)
	m:PivotTo(at)
	m.Name = name
	m.ModelStreamingMode = Enum.ModelStreamingMode.Atomic -- all of it arrives at once, so the lid can be posed
	m:SetAttribute("Loot", loot)
	m:SetAttribute("Look", look)
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then d.Anchored, d.CanCollide, d.CanTouch = true, d.Name == "base", false end
	end
	-- a weak lamp glow, only enough to notice it in a dark room
	local l = Instance.new("PointLight")
	l.Color, l.Brightness, l.Range, l.Parent = Color3.fromRGB(255, 214, 160), 0.7, 12, m.base
	m:AddTag("Cache")
	m.Parent = parent
	return m
end

return Caches
