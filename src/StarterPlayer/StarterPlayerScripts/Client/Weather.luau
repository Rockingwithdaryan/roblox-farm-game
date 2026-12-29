-- What the weather and the special nights look and sound like. Which weather it is comes from State.Weather (Shared.Events lists them).
-- Client.Fx owns the light of day and night and asks W.look for what is different.
local RS = game:GetService("ReplicatedStorage")
local C = require(RS.Shared.Config)
local P = require(RS.Shared.Places)
local Kit = require(script.Parent.Kit)
local G = require(script.Parent.Glow)
local rgb, V = Color3.fromRGB, Vector3.new
local W = { changed = function() end }

-- light: Lighting, air: Atmosphere, grade: color correction, sky: clouds. lamps: how bright lamps are (1 is a normal night)
local DAY = {
	rain = { light = { Brightness = 1.3 }, air = { Density = 0.44, Haze = 2.8 } },
	heavy = { light = { Brightness = 1.3, OutdoorAmbient = rgb(124, 128, 134) }, air = { Density = 0.56, Haze = 4.5, Color = rgb(150, 156, 160), Decay = rgb(84, 90, 98) }, sky = { Cover = 0.95, Color = rgb(112, 116, 122) }, grade = { TintColor = rgb(226, 234, 244) }, lamps = 0.6 },
	fog = { light = { Brightness = 1.1 }, air = { Density = 0.66, Haze = 7, Color = rgb(196, 200, 196), Decay = rgb(140, 146, 144) }, sky = { Cover = 0.9, Color = rgb(180, 184, 182) }, grade = { TintColor = rgb(240, 244, 242), Saturation = -0.4 }, lamps = 0.6 },
	heat = { light = { Brightness = 2.7, ExposureCompensation = 0.12 }, air = { Density = 0.34, Haze = 3.6, Color = rgb(244, 190, 128), Decay = rgb(178, 112, 66) }, sky = { Cover = 0.32 }, grade = { TintColor = rgb(255, 226, 186), Saturation = -0.12 } },
	dust = { zoned = true, light = { Brightness = 1.2, OutdoorAmbient = rgb(140, 112, 82) }, air = { Density = 0.68, Haze = 9, Color = rgb(206, 158, 104), Decay = rgb(146, 100, 62) }, sky = { Cover = 0.95, Color = rgb(190, 146, 98) }, grade = { TintColor = rgb(255, 224, 184) } },
	thunder = { light = { Brightness = 1, OutdoorAmbient = rgb(106, 112, 130) }, air = { Density = 0.5, Haze = 4, Color = rgb(116, 122, 140), Decay = rgb(62, 66, 84) }, sky = { Cover = 1, Color = rgb(78, 82, 98) }, grade = { TintColor = rgb(214, 224, 250) }, lamps = 0.8 },
	toxic = { light = { Brightness = 1, OutdoorAmbient = rgb(96, 112, 74) }, air = { Density = 0.52, Haze = 4.6, Color = rgb(148, 176, 96), Decay = rgb(80, 104, 48) }, sky = { Cover = 0.95, Color = rgb(116, 138, 74) }, grade = { TintColor = rgb(228, 250, 198) } },
	aurora = { light = { Brightness = 1.2, OutdoorAmbient = rgb(98, 116, 128) }, air = { Density = 0.28, Haze = 1.2, Color = rgb(140, 176, 190), Decay = rgb(84, 92, 132) }, sky = { Cover = 0.3, Color = rgb(140, 170, 190) }, grade = { TintColor = rgb(222, 246, 255), Saturation = 0.05 }, lamps = 0.8 },
}
local NIGHT = {
	fog = { air = { Density = 0.66, Haze = 6, Color = rgb(112, 124, 118), Decay = rgb(60, 70, 66) } },
	blood = { light = { Ambient = rgb(112, 58, 60), OutdoorAmbient = rgb(136, 66, 68) }, air = { Color = rgb(150, 52, 50), Decay = rgb(70, 16, 18) } },
	gilded = { light = { OutdoorAmbient = rgb(124, 112, 88) } },
	shadow = { light = { Ambient = rgb(58, 52, 82), OutdoorAmbient = rgb(70, 62, 104), Brightness = 1.5 }, air = { Density = 0.46, Haze = 2.6, Color = rgb(66, 54, 100), Decay = rgb(26, 18, 46) } },
	crawl = { light = { OutdoorAmbient = rgb(82, 98, 78) }, air = { Density = 0.46, Haze = 3, Color = rgb(84, 104, 70), Decay = rgb(34, 46, 28) } },
	outbreak = { light = { Ambient = rgb(92, 70, 54), OutdoorAmbient = rgb(122, 84, 60) }, air = { Color = rgb(150, 92, 48), Decay = rgb(66, 32, 14) } },
	march = { light = { OutdoorAmbient = rgb(108, 98, 84) }, air = { Density = 0.44, Haze = 2.6, Color = rgb(120, 102, 78), Decay = rgb(52, 40, 28) } },
	siege = { light = { OutdoorAmbient = rgb(116, 86, 78) }, air = { Color = rgb(118, 70, 56), Decay = rgb(54, 24, 18) } },
	blackout = { light = { Ambient = rgb(44, 50, 66), OutdoorAmbient = rgb(50, 58, 78), Brightness = 1.2, ExposureCompensation = 0.2 }, air = { Density = 0.42, Color = rgb(46, 54, 72), Decay = rgb(14, 16, 24) }, lamps = 0.04 },
	eclipse = { light = { Ambient = rgb(64, 46, 74), OutdoorAmbient = rgb(84, 56, 92), Brightness = 1.2, ExposureCompensation = 0.25 }, air = { Density = 0.46, Haze = 3, Color = rgb(96, 50, 96), Decay = rgb(38, 12, 40) }, sky = { Cover = 0.2 }, lamps = 0.25 },
}
local TOWN = V(P.Town.X, 0, P.Town.Z)
-- the farm, the arena and the town lie sheltered
function W.sheltered(at: Vector3): boolean return C.inYard(at, 25) or C.inArena(at) or (V(at.X, 0, at.Z) - TOWN).Magnitude < 370 end
local shelter, roofed = true, false
local function now(): string return Kit.State:GetAttribute("Weather") or "clear" end
function W.look(night: boolean)
	local q = night and NIGHT[Kit.State:GetAttribute("Event") or ""] or not night and DAY[now()] or nil
	if not q or q.zoned and shelter then return {} end
	return q
end

local function emitter(parent, tex: string, props)
	local e = Instance.new("ParticleEmitter")
	e.Texture, e.Enabled = "rbxasset://textures/particles/" .. tex, false
	for k, v in props do e[k] = v end
	e.Parent = parent
	return e
end
function W.start()
	local box = Instance.new("Part")
	box.Name, box.Size, box.Transparency, box.Anchored, box.CanCollide, box.CanQuery, box.CanTouch, box.CastShadow = "Weather", V(90, 1, 90), 1, true, false, false, false, false
	box.Parent = workspace.CurrentCamera
	local side = box:Clone()
	side.Size, side.Parent = V(110, 40, 1), workspace.CurrentCamera
	local down = Enum.NormalId.Bottom
	local rain = emitter(box, "sparkles_main.dds", { Size = NumberSequence.new(0.5), Squash = NumberSequence.new(3), Orientation = Enum.ParticleOrientation.FacingCameraWorldUp, EmissionDirection = down, Speed = NumberRange.new(80), Lifetime = NumberRange.new(0.8), Transparency = NumberSequence.new(0.25) })
	-- ash drifts through the air on dry days
	local ash = emitter(box, "smoke_main.dds", { Color = ColorSequence.new(rgb(120, 112, 104)), Size = NumberSequence.new(0.16, 0.1), EmissionDirection = down, Speed = NumberRange.new(2, 5), Lifetime = NumberRange.new(7, 10), Acceleration = V(1.5, 0, 0.6), SpreadAngle = Vector2.new(60, 60), RotSpeed = NumberRange.new(-90, 90),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.15, 0.25), NumberSequenceKeypoint.new(0.85, 0.35), NumberSequenceKeypoint.new(1, 1) }) })
	local dust = emitter(side, "smoke_main.dds", { Color = ColorSequence.new(rgb(206, 162, 108)), Size = NumberSequence.new(9, 20), EmissionDirection = Enum.NormalId.Front, Speed = NumberRange.new(46, 70), Lifetime = NumberRange.new(1.6, 2.4), RotSpeed = NumberRange.new(-60, 60), Rotation = NumberRange.new(0, 360), LightInfluence = 1,
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.8), NumberSequenceKeypoint.new(0.7, 0.82), NumberSequenceKeypoint.new(1, 1) }) })
	-- ribbons of light across the sky
	local ribbons = {}
	for i = 1, 5 do
		local a, b = Instance.new("Attachment"), Instance.new("Attachment")
		a.Parent, b.Parent = box, box
		a.CFrame = CFrame.new(-520, 190 + i * 22, -420 + i * 70) * CFrame.Angles(0, math.rad(50 - i * 8), 0)
		b.CFrame = CFrame.new(520, 180 + i * 26, -380 + i * 50) * CFrame.Angles(0, math.rad(-45 + i * 9), 0)
		local beam = Instance.new("Beam")
		beam.Attachment0, beam.Attachment1, beam.Width0, beam.Width1, beam.Segments, beam.LightEmission, beam.LightInfluence, beam.FaceCamera = a, b, 150, 190, 30, 0.5, 0, true
		-- the soft blob, stretched over the whole ribbon, has no hard edges
		beam.Texture, beam.TextureMode, beam.TextureLength, beam.TextureSpeed, beam.Brightness = "rbxasset://textures/particles/smoke_main.dds", Enum.TextureMode.Stretch, 1, 0, 2
		beam.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, rgb(90, 255, 190)), ColorSequenceKeypoint.new(0.5, i % 2 == 0 and rgb(120, 190, 255) or rgb(110, 255, 170)), ColorSequenceKeypoint.new(1, rgb(196, 120, 255)) })
		beam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0.15), NumberSequenceKeypoint.new(0.8, 0.15), NumberSequenceKeypoint.new(1, 1) })
		beam.Enabled, beam.Parent = false, box
		ribbons[i] = beam
	end
	-- toxic rain on the skin: the edges of the screen turn green
	local veil = Kit.make("ImageLabel", { Name = "Toxic", Size = UDim2.fromScale(1, 1), BackgroundColor3 = rgb(120, 200, 40), BackgroundTransparency = 1, ZIndex = 0, Parent = Kit.gui })
	local told = 0
	Kit.player:GetAttributeChangedSignal("Toxic"):Connect(function()
		local on = Kit.player:GetAttribute("Toxic") == true
		Kit.tween(veil, 0.5, { BackgroundTransparency = on and 0.86 or 1 })
		if on and os.clock() - told > 25 then told = os.clock() require(script.Parent.Hud).toast("The toxic rain burns. Get under a roof!", "bad") end
	end)

	local loops = { rain = Kit.loop("9112853422"), wind = Kit.loop("9120698415") }
	local want = { rain = { rain = 0.22, heavy = 0.5, thunder = 0.45, toxic = 0.25 }, wind = { dust = 0.55, thunder = 0.2, fog = 0.08 } }
	local cover = RaycastParams.new()
	cover.FilterType, cover.FilterDescendantsInstances = Enum.RaycastFilterType.Include, { workspace:WaitForChild("Map"), workspace:WaitForChild("Farm") }
	local nextLook, nextBolt, low = 0, 0, nil
	local RATE = { rain = 420, heavy = 1100, thunder = 900, toxic = 420 }
	game:GetService("RunService").PreRender:Connect(function(dt)
		local cam, t = workspace.CurrentCamera.CFrame, os.clock()
		if box.Parent ~= workspace.CurrentCamera then box.Parent, side.Parent = workspace.CurrentCamera, workspace.CurrentCamera end
		local off = Kit.hub() or Kit.night()
		local id = off and "clear" or now()
		if t > nextLook then
			nextLook = t + 0.4
			local was = shelter
			shelter = W.sheltered(cam.Position)
			local hit = workspace:Raycast(cam.Position, V(0, 70, 0), cover)
			roofed = hit ~= nil and not hit.Instance:FindFirstAncestor("HeartTree")
			if was ~= shelter and DAY[id] and DAY[id].zoned then W.changed() end
			local share = (G.lowParticles and 0.22 or 1) * G.detail -- falls by itself on a slow device
			if RATE[id] then
				rain.Rate = RATE[id] * share
				rain.Color = ColorSequence.new(id == "toxic" and rgb(160, 230, 70) or rgb(170, 200, 230))
			end
			ash.Rate, dust.Rate = 60 * share, 26 * share
			rain.Enabled = RATE[id] ~= nil and not roofed
			ash.Enabled = not off and not RATE[id] and id ~= "dust"
			dust.Enabled = id == "dust" and not shelter and not roofed
			for _, r in ribbons do r.Enabled = now() == "aurora" and not Kit.hub() end -- it stays for the night
			for k, p in loops do
				local v = (want[k][id] or 0) * (roofed and 0.4 or 1)
				if k == "wind" and id == "dust" and shelter then v = 0.12 end
				if v > 0 and not p.IsPlaying then p:Play() elseif v == 0 and p.IsPlaying and p.Volume < 0.01 then p:Stop() end
				if math.abs(p.Volume - v) > 0.005 then Kit.tween(p, 1.2, { Volume = v }) end
			end
			if id == "thunder" and t > nextBolt then
				-- far away, only light and noise
				if nextBolt > 0 then
					G.white(0.16)
					task.delay(0.5 + math.random() * 2, function() Kit.sound("thunder", nil, 0.8 + math.random() * 0.2) end)
				end
				nextBolt = t + math.random(11, 24)
			end
		end
		if off and not ribbons[1].Enabled then return end
		box.CFrame = CFrame.new(cam.Position + V(0, RATE[id] and 34 or 22, 0))
		if dust.Enabled then side.CFrame = CFrame.lookAlong(cam.Position + V(-60, 8, -20), V(1, 0, 0.33).Unit) end
		if ribbons[1].Enabled then
			for i, r in ribbons do
				r.CurveSize0, r.CurveSize1 = 120 + math.sin(t * 0.13 + i) * 110, -120 + math.cos(t * 0.11 + i * 2) * 110
			end
		end
	end)
	Kit.State:GetAttributeChangedSignal("Weather"):Connect(function() W.changed() end)
end
return W
