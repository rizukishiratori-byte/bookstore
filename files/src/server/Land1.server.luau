local Workspace = game:GetService("Workspace")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local yenSymbol = utf8.char(165)

for _, eventName in ipairs({"PlotClaimNotice", "Land1SoundEffect"}) do
	if not ReplicatedStorage:FindFirstChild(eventName) then
		local remoteEvent = Instance.new("RemoteEvent")
		remoteEvent.Name = eventName
		remoteEvent.Parent = ReplicatedStorage
	end
end

-- Soft pink atmospheric colors give the map a Japanese evening-sky palette.
local atmosphere = Lighting:FindFirstChild("JapaneseSkyAtmosphere")
if not atmosphere then
	atmosphere = Instance.new("Atmosphere")
	atmosphere.Name = "JapaneseSkyAtmosphere"
	atmosphere.Parent = Lighting
end
atmosphere.Color = Color3.fromRGB(255, 180, 211)
atmosphere.Decay = Color3.fromRGB(197, 126, 174)
atmosphere.Density = 0.32
atmosphere.Offset = 0.15
atmosphere.Glare = 0.18
atmosphere.Haze = 1.8

local skyColorCorrection = Lighting:FindFirstChild("JapaneseSkyColor")
if not skyColorCorrection then
	skyColorCorrection = Instance.new("ColorCorrectionEffect")
	skyColorCorrection.Name = "JapaneseSkyColor"
	skyColorCorrection.Parent = Lighting
end
skyColorCorrection.TintColor = Color3.fromRGB(255, 215, 232)
skyColorCorrection.Saturation = 0.01
skyColorCorrection.Contrast = 0.02

local sky = Lighting:FindFirstChildOfClass("Sky")
if not sky then
	sky = Instance.new("Sky")
	sky.Name = "JapanesePinkSky"
	sky.Parent = Lighting
end
sky.CelestialBodiesShown = true
sky.StarCount = 0

local terrain = Workspace.Terrain
local clouds = terrain:FindFirstChildOfClass("Clouds")
if not clouds then
	clouds = Instance.new("Clouds")
	clouds.Name = "JapanesePinkClouds"
	clouds.Parent = terrain
end
local dayCloudColor = Color3.fromRGB(255, 231, 239)
local nightCloudColor = Color3.fromRGB(190, 150, 185)
clouds.Color = dayCloudColor
clouds.Cover = 0.42
clouds.Density = 0.35

Lighting.ClockTime = 7.5
Lighting.Brightness = 2
Lighting.Ambient = Color3.fromRGB(116, 94, 117)
Lighting.OutdoorAmbient = Color3.fromRGB(151, 120, 145)

-- Day lasts 7 real minutes; night lasts 1 minute and 30 seconds.
local dayLengthSeconds = 7 * 60
local nightLengthSeconds = 90
Lighting:SetAttribute("DayNightClockTime", Lighting.ClockTime)
task.spawn(function()
	while true do
		task.wait(1)
		local currentTime = Lighting.ClockTime
		local hoursPerSecond
		if currentTime >= 6 and currentTime < 18 then
			hoursPerSecond = 12 / dayLengthSeconds
		else
			hoursPerSecond = 12 / nightLengthSeconds
		end
		Lighting.ClockTime = (currentTime + hoursPerSecond) % 24
		Lighting:SetAttribute("DayNightClockTime", Lighting.ClockTime)
		local daylight = math.clamp(math.sin((Lighting.ClockTime - 6) * math.pi / 12), 0, 1)
		sky.StarCount = math.floor((1 - daylight) * 3000)
		clouds.Color = nightCloudColor:Lerp(dayCloudColor, daylight)
		Lighting.Brightness = 0.55 + daylight * 1.65
		Lighting.Ambient = Color3.fromRGB(65, 55, 79):Lerp(Color3.fromRGB(137, 113, 132), daylight)
		Lighting.OutdoorAmbient = Color3.fromRGB(48, 44, 69):Lerp(Color3.fromRGB(171, 143, 159), daylight)
	end
end)

local mapName = "LandLayout"
local oldMap = Workspace:FindFirstChild(mapName)
if oldMap then
	oldMap:Destroy()
end

for _, name in ipairs({"RoadV", "RoadH", "MainRoad", "CrossRoad"}) do
	for _, part in ipairs(Workspace:GetChildren()) do
		if part.Name == name then
			part:Destroy()
		end
	end
end

local map = Instance.new("Folder")
map.Name = mapName
map:SetAttribute("Land1Ready", false)
map.Parent = Workspace

local function makePart(props, parent)
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = true
	for key, value in pairs(props) do
		part[key] = value
	end
	part.Parent = parent or map
	return part
end

local function canPlayerUsePlot(plotModel, player)
	local ownerUserId = plotModel:GetAttribute("OwnerUserId")
	if not ownerUserId or ownerUserId == 0 or ownerUserId == player.UserId then
		return true
	end
	local authorizedUserIds = plotModel:GetAttribute("AuthorizedUserIds") or ""
	for userIdText in string.gmatch(authorizedUserIds, "[^,]+") do
		if tonumber(userIdText) == player.UserId then
			return true
		end
	end
	return false
end

local function sendLand1SoundEffect(effectName, doorModel, player)
	local soundEvent = ReplicatedStorage:FindFirstChild("Land1SoundEffect")
	if not soundEvent then
		return
	end
	if player then
		soundEvent:FireClient(player, effectName, doorModel)
	else
		soundEvent:FireAllClients(effectName, doorModel)
	end
end

local function showLockedGateFeedback(player, doorModel)
	local noticeEvent = ReplicatedStorage:FindFirstChild("PlotClaimNotice")
	if noticeEvent then
		noticeEvent:FireClient(player, "Locked", 2)
	end
	sendLand1SoundEffect("Locked", doorModel, player)
end

local spawnLoc = Workspace:FindFirstChildOfClass("SpawnLocation")
if not spawnLoc then
	spawnLoc = Instance.new("SpawnLocation")
	spawnLoc.Size = Vector3.new(8, 0.5, 8)
	spawnLoc.Position = Vector3.new(0, 0.5, 0)
	spawnLoc.Parent = Workspace
end

local origin = spawnLoc:GetAttribute("LandLayoutOrigin")
if typeof(origin) ~= "Vector3" then
	origin = spawnLoc.Position
	spawnLoc:SetAttribute("LandLayoutOrigin", origin)
end
spawnLoc.Anchored = true
spawnLoc.Size = Vector3.new(8, 0.5, 8)
spawnLoc.Transparency = 1
spawnLoc.CanCollide = false
spawnLoc.CanTouch = false
spawnLoc.CanQuery = false
spawnLoc.Neutral = true
spawnLoc.Enabled = true
local spawnDecal = spawnLoc:FindFirstChildWhichIsA("Decal")
if not spawnDecal then
	spawnDecal = Instance.new("Decal")
	spawnDecal.Parent = spawnLoc
end
spawnDecal.Name = "SpawnMarkerDecal"
spawnDecal.Face = Enum.NormalId.Top
spawnDecal.Texture = "rbxasset://textures/SpawnLocation.png"
spawnDecal.Color3 = Color3.new(1, 1, 1)
spawnDecal.Transparency = 0
-- Keep the road-facing edge fixed and align the plot dimensions to the 2-stud grid.
-- The 2-stud outer-wall grid rows bring the full plot footprint to 64 by 68 studs.
local plotOuterWidth = 64
local plotOuterDepth = 68
local outerWallBuildGridWidth = 2
local plotWidth = plotOuterWidth - outerWallBuildGridWidth
local plotRoadExtension = 3
local plotDepth = plotOuterDepth - outerWallBuildGridWidth * 2
local roadWidth = 15
local mainRoadWidth = 30
local centralGapWidth = mainRoadWidth - plotRoadExtension * 2
local rowSpacing = plotDepth + roadWidth
local plotX = mainRoadWidth / 2 + plotWidth / 2 - plotRoadExtension
local plotZs = {-rowSpacing, 0, rowSpacing}
map:SetAttribute("LandOrigin", origin)
map:SetAttribute("Plot1Center", origin + Vector3.new(-plotX, 0, plotZs[3]))
map:SetAttribute("PlotWidth", plotWidth)
map:SetAttribute("PlotBoundaryX", plotX + plotWidth / 2)
local plotColor = Color3.fromRGB(190, 185, 170)
local plotWallColor = Color3.fromRGB(155, 157, 158)
local plotWallJointColor = Color3.fromRGB(125, 126, 122)
local roadColor = Color3.fromRGB(125, 125, 130)
local asphaltColor = Color3.fromRGB(72, 74, 72)
local sidewalkColor = Color3.fromRGB(158, 137, 130)
local edgeLineColor = Color3.fromRGB(190, 145, 25)
local roadTopOffset = -0.2
local roadThickness = 0.3
-- Preserve the original 3-stud sidewalks while widening the central lane.
local laneWidth = centralGapWidth - 6
local edgeLineWidth = 0.5
local sidewalkWidth = (centralGapWidth - laneWidth) / 2
local sidewalkHeight = 0.2
local lowWallHeight = 6.5
-- Match the one-cell (2-stud) footprint used by the plot grid and dividers.
local lowWallThickness = 2
local innerWallThickness = 4
local plotBarrierHeight = 18
local spaceClaimPrices = {
	[2] = 1000,
	[3] = 2500,
	[4] = 5000,
}
local lowWallCourseCount = 6
local lowWallJointHeight = 0.1
local lowWallCourseHeight = (lowWallHeight - (lowWallCourseCount - 1) * lowWallJointHeight) / lowWallCourseCount
local gateWidth = 4
local gateHeight = 6
local gatePostWidth = 0.75
local sideGateWidth = 4.5
local sideGateHeight = 5.6
local sideGatePostWidth = 0.65
local sideGateDepth = 1

local function makePlotLowWall(size, x, z, parent)
	local yOffset = 0
	local topCourse
	for course = 1, lowWallCourseCount do
		local coursePart = makePart({
			Name = "PlotLowWallCourse",
			Size = Vector3.new(size.X, lowWallCourseHeight, size.Z),
			Position = origin + Vector3.new(x, yOffset + lowWallCourseHeight / 2, z),
			Color = plotWallColor,
			Material = Enum.Material.Concrete,
		}, parent)
		if course == lowWallCourseCount then
			topCourse = coursePart
		end
		yOffset += lowWallCourseHeight

		if course < lowWallCourseCount then
			makePart({
				Name = "PlotLowWallJoint",
				Size = Vector3.new(size.X, lowWallJointHeight, size.Z),
				Position = origin + Vector3.new(x, yOffset + lowWallJointHeight / 2, z),
				Color = plotWallJointColor,
				Material = Enum.Material.Concrete,
			}, parent)
			yOffset += lowWallJointHeight
		end
	end
	return topCourse
end

local function makePlotUpperWallBarrier(size, x, z, parent)
	return makePart({
		Name = "PlotWallBarrier",
		Size = Vector3.new(size.X, plotBarrierHeight - lowWallHeight, size.Z),
		Position = origin + Vector3.new(x, (plotBarrierHeight + lowWallHeight) / 2, z),
		Transparency = 1,
		CanCollide = true,
		CanTouch = false,
		CanQuery = false,
	}, parent)
end

local function makePlotGateBarrier(size, x, z, parent)
	return makePart({
		Name = "PlotGateBarrier",
		Size = Vector3.new(size.X, plotBarrierHeight, size.Z),
		Position = origin + Vector3.new(x, plotBarrierHeight / 2, z),
		Transparency = 1,
		CanCollide = true,
		CanTouch = false,
		CanQuery = false,
	}, parent)
end

local function formatYen(amount)
	local formatted = tostring(math.floor(amount))
	while true do
		local updated, replacements = formatted:gsub("^(%d+)(%d%d%d)", "%1,%2")
		formatted = updated
		if replacements == 0 then
			break
		end
	end
	return yenSymbol .. formatted
end

local function addJapaneseSpaceSign(spaceModel, spaceNumber, wallTop)
	if spaceNumber < 2 or spaceNumber > 4 or spaceModel:FindFirstChild("JapaneseSpaceSign", true) then
		return spaceModel:FindFirstChild("JapaneseSpaceSign", true)
	end
	local runsAlongZ = wallTop.Size.Z > wallTop.Size.X
	local signHeight = 1.8
	local sign = makePart({
		Name = "JapaneseSpaceSign",
		Size = if runsAlongZ then Vector3.new(0.18, signHeight, 1.4) else Vector3.new(1.4, signHeight, 0.18),
		Position = wallTop.Position + Vector3.new(0, wallTop.Size.Y / 2 + signHeight / 2, 0),
		Color = Color3.fromRGB(55, 47, 43),
		Material = Enum.Material.Wood,
		CanCollide = false,
		CanTouch = false,
		CanQuery = false,
	}, spaceModel)

	local faces = if runsAlongZ
		then {Enum.NormalId.Left, Enum.NormalId.Right}
		else {Enum.NormalId.Front, Enum.NormalId.Back}
	for index, face in ipairs(faces) do
		local surface = Instance.new("SurfaceGui")
		surface.Name = "JapaneseSpaceSignFace" .. index
		surface.Face = face
		surface.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		surface.PixelsPerStud = 80
		surface.Parent = sign

		local label = Instance.new("TextLabel")
		label.Name = "JapaneseSpaceSignText"
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.BorderSizePixel = 0
		label.Font = Enum.Font.GothamBold
		label.Text = utf8.char(21306, 30011) .. "\n" .. tostring(spaceNumber)
		label.TextColor3 = Color3.fromRGB(255, 229, 198)
		label.TextScaled = true
		label.TextStrokeColor3 = Color3.fromRGB(92, 38, 43)
		label.TextStrokeTransparency = 0.25
		label.Parent = surface
	end
	return sign
end

local function addSpaceInteractionButton(spaceModel, spaceNumber, promptPart, plotModel)
	local displayNumber = spaceNumber + 1
	spaceModel.Name = "Space" .. displayNumber
	spaceModel:SetAttribute("WallNumber", spaceNumber)
	spaceModel:SetAttribute("ClaimedByUserId", 0)
	spaceModel:SetAttribute("ClaimedByName", "")
	local spaceSign = addJapaneseSpaceSign(spaceModel, displayNumber, promptPart)
	local interactionEvent = Instance.new("BindableEvent")
	interactionEvent.Name = "SpaceInteraction"
	interactionEvent.Parent = spaceModel

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "SpaceInteractionPrompt"
	local claimPrice = spaceClaimPrices[displayNumber] or 0
	prompt.ActionText = "Claim " .. formatYen(claimPrice)
	prompt.ObjectText = "Space " .. displayNumber
	prompt.HoldDuration = 0.25
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Enabled = spaceNumber == 1
	local function updateSpaceSignVisibility()
		if not spaceSign then
			return
		end
		spaceSign.Transparency = prompt.Enabled and 0 or 1
		for _, descendant in ipairs(spaceSign:GetDescendants()) do
			if descendant:IsA("SurfaceGui") then
				descendant.Enabled = prompt.Enabled
			end
		end
	end
	prompt:GetPropertyChangedSignal("Enabled"):Connect(updateSpaceSignVisibility)
	updateSpaceSignVisibility()
	local promptAnchor = Instance.new("Attachment")
	promptAnchor.Name = "SpaceInteractionPromptAnchor"
	promptAnchor.Position = Vector3.new(0, origin.Y + 3.25 - promptPart.Position.Y, 0)
	promptAnchor.Parent = promptPart
	prompt.Parent = promptAnchor
	prompt.Triggered:Connect(function(player)
		if player:GetAttribute("Land1ProgressReady") ~= true then
			return
		end
		local plotOwnerUserId = plotModel:GetAttribute("OwnerUserId")
		if not plotOwnerUserId or plotOwnerUserId == 0 or not canPlayerUsePlot(plotModel, player) then
			return
		end
		if spaceModel:GetAttribute("ClaimedByUserId") ~= 0 then
			return
		end
		local currentYen = tonumber(player:GetAttribute("Yen"))
		if claimPrice > 0 then
			if not currentYen then
				local notice = ReplicatedStorage:FindFirstChild("PlotClaimNotice")
				if notice then
					notice:FireClient(player, "Yen balance is unavailable.", 2)
				end
				return
			end
			if currentYen < claimPrice then
				local notice = ReplicatedStorage:FindFirstChild("PlotClaimNotice")
				if notice then
					notice:FireClient(player, "You need " .. formatYen(claimPrice) .. " to claim Space " .. displayNumber .. ".", 2)
				end
				return
			end
			player:SetAttribute("Yen", currentYen - claimPrice)
		end
		spaceModel:SetAttribute("ClaimedByUserId", player.UserId)
		spaceModel:SetAttribute("ClaimedByName", player.Name)
		if displayNumber <= 4 then
			local currentProgress = tonumber(plotModel:GetAttribute("Land1SpaceProgress")) or 0
			plotModel:SetAttribute("Land1SpaceProgress", math.max(currentProgress, displayNumber - 1))
		end
		prompt.ActionText = "Claimed"
		prompt.ObjectText = player.Name .. " claimed Space " .. displayNumber
		prompt.Enabled = false
		interactionEvent:Fire(player, displayNumber)
		local nextSpace = plotModel:FindFirstChild("Space" .. (displayNumber + 1))
		local nextPrompt = nextSpace and nextSpace:FindFirstChild("SpaceInteractionPrompt", true)
		-- Claiming Space4 clears Space5 too, so there is no Space5 prompt.
		if displayNumber ~= 4 and nextPrompt then
			nextPrompt.Enabled = true
		end
		local spacesToRemove = {spaceModel}
		if displayNumber == 4 and nextSpace then
			table.insert(spacesToRemove, nextSpace)
		end
		sendLand1SoundEffect("SpaceBreak", spacesToRemove)
		task.delay(1.25, function()
			for _, space in ipairs(spacesToRemove) do
				if space.Parent then
					space:Destroy()
				end
			end
		end)
	end)

	local templates = ServerStorage:FindFirstChild("Land1WallTemplates")
	if not templates then
		templates = Instance.new("Folder")
		templates.Name = "Land1WallTemplates"
		templates.Parent = ServerStorage
	end
	if templates:GetAttribute("InnerWallThickness") ~= innerWallThickness
		or templates:GetAttribute("PlotWidth") ~= plotWidth
		or templates:GetAttribute("PlotDepth") ~= plotDepth then
		templates:ClearAllChildren()
		templates:SetAttribute("InnerWallThickness", innerWallThickness)
		templates:SetAttribute("PlotWidth", plotWidth)
		templates:SetAttribute("PlotDepth", plotDepth)
	end
	local templateName = plotModel.Name .. "_Wall" .. spaceNumber
	if not templates:FindFirstChild(templateName) then
		local template = spaceModel:Clone()
		for _, descendant in ipairs(template:GetDescendants()) do
			if descendant.Name == "SpaceInteraction" or descendant.Name == "SpaceInteractionPrompt" or descendant.Name == "SpaceInteractionPromptAnchor" then
				descendant:Destroy()
			end
		end
		template.Name = templateName
		template.Parent = templates
	end

	if not plotModel:GetAttribute("PlotResetHookInstalled") then
		plotModel:SetAttribute("PlotResetHookInstalled", true)
		local resetEvent = Instance.new("BindableEvent")
		resetEvent.Name = "ResetPlotBuild"
		resetEvent.Parent = plotModel
		resetEvent.Event:Connect(function()
			local placedFurniture = plotModel:FindFirstChild("PlacedFurniture")
			if placedFurniture then
				placedFurniture:Destroy()
			end
			for wallNumber = 1, 4 do
				local existing = plotModel:FindFirstChild("Space" .. (wallNumber + 1))
				if existing then
					existing:Destroy()
				end
			end
			for wallNumber = 1, 4 do
				local template = templates:FindFirstChild(plotModel.Name .. "_Wall" .. wallNumber)
				if template then
					local restoredWall = template:Clone()
					restoredWall.Name = "Wall" .. wallNumber
					restoredWall.Parent = plotModel
					local highestCourse
					for _, descendant in ipairs(restoredWall:GetDescendants()) do
						if descendant:IsA("BasePart") and descendant.Name == "PlotLowWallCourse" and (not highestCourse or descendant.Position.Y > highestCourse.Position.Y) then
							highestCourse = descendant
						end
					end
					if highestCourse then
						addSpaceInteractionButton(restoredWall, wallNumber, highestCourse, plotModel)
					end
				end
			end
		end)
	end
end

local function makeInteractivePlotDoor(xSign, z, frontWallX, doorCenterZ, plotModel)
	local doorModel = Instance.new("Model")
	doorModel.Name = "InteractivePlotGate"
	doorModel.Parent = plotModel
	local gateBarrier = makePlotGateBarrier(
		Vector3.new(lowWallThickness, 0, gateWidth + gatePostWidth * 2),
		frontWallX,
		doorCenterZ,
		plotModel
	)

	local doorWood = Color3.fromRGB(75, 78, 81)
	local doorWoodAlt = Color3.fromRGB(65, 68, 71)
	local doorFrameColor = Color3.fromRGB(48, 51, 54)
	local hardwareColor = Color3.fromRGB(45, 47, 48)
	local gateScale = gateHeight / 6.1
	local hingeZ = doorCenterZ - xSign * gateWidth / 2
	local pivotPart = makePart({
		Name = "GateHingePivot",
		Size = Vector3.new(0.08, gateHeight, 0.08),
		Position = origin + Vector3.new(frontWallX, gateHeight / 2, hingeZ),
		Transparency = 1,
		CanCollide = false,
		CanTouch = false,
		CanQuery = false,
	}, doorModel)

	local function doorPart(name, size, x, y, partZ, color, material)
		return makePart({
			Name = name,
			Size = size,
			Position = origin + Vector3.new(x, y, partZ),
			Color = color,
			Material = material,
		}, doorModel)
	end

	-- Fixed posts and lintel frame the opening in the plot wall.
	local leftPostZ = doorCenterZ - xSign * (gateWidth / 2 + gatePostWidth / 2)
	local rightPostZ = doorCenterZ + xSign * (gateWidth / 2 + gatePostWidth / 2)
	local hingePost = makePart({
		Name = "PlotGatePost",
		Size = Vector3.new(1, gateHeight, gatePostWidth),
		Position = origin + Vector3.new(frontWallX, gateHeight / 2, leftPostZ),
		Color = doorFrameColor,
		Material = Enum.Material.Wood,
	}, doorModel)
	local rightPost = makePart({
		Name = "PlotGatePost",
		Size = Vector3.new(1, gateHeight, gatePostWidth),
		Position = origin + Vector3.new(frontWallX, gateHeight / 2, rightPostZ),
		Color = doorFrameColor,
		Material = Enum.Material.Wood,
	}, doorModel)
	-- Vertical boards make a solid lower half of the gate.
	local stileWidth = 0.4
	local innerWidth = gateWidth - stileWidth * 2
	local plankCount = 12
	local plankWidth = innerWidth / plankCount
	for plank = 0, plankCount - 1 do
		local plankZ = doorCenterZ - innerWidth / 2 + (plank + 0.5) * plankWidth
		doorPart("GateLowerBoard", Vector3.new(1, 3.25 * gateScale, plankWidth - 0.025), frontWallX, 1.625 * gateScale, plankZ, plank % 2 == 0 and doorWood or doorWoodAlt, Enum.Material.WoodPlanks)
	end

	for _, zSign in ipairs({-1, 1}) do
		doorPart("GateStile", Vector3.new(1, gateHeight, stileWidth), frontWallX, gateHeight / 2, doorCenterZ + zSign * (gateWidth / 2 - stileWidth / 2), doorFrameColor, Enum.Material.Wood)
	end
	for _, rail in ipairs({
		{0.13 * gateScale, 0.26 * gateScale},
		{3.35 * gateScale, 0.2 * gateScale},
		{gateHeight - 0.13 * gateScale, 0.26 * gateScale},
	}) do
		doorPart("GateRail", Vector3.new(1, rail[2], gateWidth), frontWallX, rail[1], doorCenterZ, doorFrameColor, Enum.Material.Wood)
	end

	-- Narrow vertical slats and rails form the open upper lattice.
	local latticeBottom = 3.45 * gateScale
	local latticeTop = gateHeight - 0.26 * gateScale
	local latticeHeight = latticeTop - latticeBottom
	for slat = 1, 13 do
		local slatZ = doorCenterZ - gateWidth / 2 + slat * gateWidth / 14
		doorPart("GateLatticeSlat", Vector3.new(1, latticeHeight, 0.1), frontWallX, (latticeBottom + latticeTop) / 2, slatZ, doorFrameColor, Enum.Material.Wood)
	end
	for _, railY in ipairs({3.75 * gateScale, 4.35 * gateScale, 4.95 * gateScale}) do
		doorPart("GateLatticeRail", Vector3.new(1, 0.1 * gateScale, gateWidth - 0.4), frontWallX, railY, doorCenterZ, doorFrameColor, Enum.Material.Wood)
	end

	-- Dark hinge plates and a simple handle sit on the road-facing side.
	local frontFaceX = frontWallX - xSign * 0.32
	for _, hingeY in ipairs({0.85 * gateScale, gateHeight - 0.95 * gateScale}) do
		doorPart("GateHinge", Vector3.new(0.12, 0.7, 0.18), frontFaceX, hingeY, hingeZ, hardwareColor, Enum.Material.Metal)
	end
	local handleZ = doorCenterZ + xSign * (gateWidth / 2 - 0.3)
	doorPart("GateHandle", Vector3.new(0.14, 0.55 * gateScale, 0.16), frontFaceX, 2.5 * gateScale, handleZ, hardwareColor, Enum.Material.Metal)

	doorModel.PrimaryPart = pivotPart
	local closedPivot = pivotPart.CFrame
	local openPivot = closedPivot * CFrame.Angles(0, math.rad(90), 0)
	local pivotValue = Instance.new("CFrameValue")
	pivotValue.Name = "GatePivotTween"
	pivotValue.Value = closedPivot
	pivotValue.Parent = doorModel
	pivotValue.Changed:Connect(function(value)
		doorModel:PivotTo(value)
	end)

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "PlotGatePrompt"
	prompt.ActionText = "Open"
	prompt.ObjectText = "Plot Gate"
	prompt.HoldDuration = 0.25
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Parent = rightPost

	local isOpen = false
	local isAnimating = false
	local resetBuildEvent = plotModel:FindFirstChild("ResetPlotBuild")
	if resetBuildEvent then
		resetBuildEvent.Event:Connect(function()
			isOpen = false
			isAnimating = false
			gateBarrier.CanCollide = true
			pivotValue.Value = closedPivot
			prompt.ActionText = "Open"
			prompt.Enabled = true
		end)
	end
	prompt.Triggered:Connect(function(player)
		if isAnimating then
			return
		end
		local ownerUserId = plotModel:GetAttribute("OwnerUserId")
		if not ownerUserId or ownerUserId == 0 or not canPlayerUsePlot(plotModel, player) then
			showLockedGateFeedback(player, doorModel)
			return
		end
		isAnimating = true
		isOpen = not isOpen
		gateBarrier.CanCollide = not isOpen
		sendLand1SoundEffect(isOpen and "DoorOpen" or "DoorClose", doorModel)
		prompt.Enabled = false
		local targetPivot = isOpen and openPivot or closedPivot
		local tween = TweenService:Create(pivotValue, TweenInfo.new(0.45, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {Value = targetPivot})
		tween.Completed:Connect(function()
			isAnimating = false
			prompt.ActionText = isOpen and "Close" or "Open"
			prompt.Enabled = true
		end)
		tween:Play()
	end)
end

local function makeJapanesePlotSign(xSign, frontWallX, doorCenterZ, number)
	local mailboxZ = doorCenterZ + xSign * 5.2
	local signZ = mailboxZ + xSign * 2.3
	local sign = makePart({
		Name = "JapanesePlotSign" .. number,
		Size = Vector3.new(0.35, 3.2, 2.4),
		Position = origin + Vector3.new(frontWallX - xSign * 0.24, 3.5, signZ),
		Color = Color3.fromRGB(58, 61, 65),
		Material = Enum.Material.Wood,
		CanCollide = false,
		CanTouch = false,
		CanQuery = false,
	})

	local surface = Instance.new("SurfaceGui")
	surface.Name = "JapanesePlotSignText"
	surface.Face = xSign == 1 and Enum.NormalId.Left or Enum.NormalId.Right
	surface.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	surface.PixelsPerStud = 80
	surface.Parent = sign

	local label = Instance.new("TextLabel")
	label.Name = "PlotSignLabel"
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.BorderSizePixel = 0
	label.Text = "区画\n" .. number
	label.TextColor3 = Color3.fromRGB(245, 241, 224)
	label.TextScaled = true
	label.Font = Enum.Font.SourceSansBold
	label.Parent = surface
end

local function makePlotMailbox(xSign, doorCenterZ, number)
	local mailbox = Instance.new("Model")
	mailbox.Name = "JapanesePlotMailbox" .. number
	mailbox.Parent = map

	local x = xSign * (laneWidth / 2 + sidewalkWidth / 2)
	local mailboxZ = doorCenterZ - xSign * 5.2
	local red = Color3.fromRGB(177, 39, 42)
	local redTop = Color3.fromRGB(197, 48, 50)
	local darkMetal = Color3.fromRGB(49, 51, 54)
	local mailPart = makePart({
		Name = "MailboxPost",
		Size = Vector3.new(0.45, 1.65, 0.45),
		Position = origin + Vector3.new(x, 0.825, mailboxZ),
		Color = darkMetal,
		Material = Enum.Material.Metal,
	}, mailbox)
	makePart({
		Name = "MailboxFoot",
		Size = Vector3.new(0.72, 0.18, 0.72),
		Position = origin + Vector3.new(x, 0.09, mailboxZ),
		Color = darkMetal,
		Material = Enum.Material.Metal,
	}, mailbox)
	makePart({
		Name = "MailboxBody",
		Size = Vector3.new(1.25, 1.75, 1.6),
		Position = origin + Vector3.new(x, 2.525, mailboxZ),
		Color = red,
		Material = Enum.Material.Metal,
	}, mailbox)
	makePart({
		Name = "MailboxCap",
		Size = Vector3.new(1.32, 0.2, 1.68),
		Position = origin + Vector3.new(x, 3.5, mailboxZ),
		Color = redTop,
		Material = Enum.Material.Metal,
	}, mailbox)

	local frontX = x - xSign * 0.65
	makePart({
		Name = "MailboxSlotTrim",
		Size = Vector3.new(0.05, 0.34, 1.15),
		Position = origin + Vector3.new(frontX, 2.98, mailboxZ),
		Color = Color3.fromRGB(205, 207, 202),
		Material = Enum.Material.Metal,
	}, mailbox)
	makePart({
		Name = "MailboxSlot",
		Size = Vector3.new(0.06, 0.07, 0.96),
		Position = origin + Vector3.new(frontX - xSign * 0.035, 2.99, mailboxZ),
		Color = darkMetal,
		Material = Enum.Material.Metal,
	}, mailbox)
	local labelFace = makePart({
		Name = "MailboxPostLabel",
		Size = Vector3.new(0.04, 0.72, 1.1),
		Position = origin + Vector3.new(frontX - xSign * 0.03, 2.15, mailboxZ),
		Color = red,
		Material = Enum.Material.SmoothPlastic,
	}, mailbox)
	local labelGui = Instance.new("SurfaceGui")
	labelGui.Name = "MailboxText"
	labelGui.Face = xSign == 1 and Enum.NormalId.Left or Enum.NormalId.Right
	labelGui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	labelGui.PixelsPerStud = 100
	labelGui.Parent = labelFace
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.BorderSizePixel = 0
	label.Text = "郵便\nPOST"
	label.TextColor3 = Color3.fromRGB(255, 245, 238)
	label.TextScaled = true
	label.Font = Enum.Font.SourceSansBold
	label.Parent = labelGui

	mailbox.PrimaryPart = mailPart
	return mailbox
end

local function makeInteractiveNarrowSideGate(xSign, z, sideWallZ, doorCenterX, plotModel)
	local doorModel = Instance.new("Model")
	doorModel.Name = "InteractivePlotSideGate"
	doorModel.Parent = plotModel
	local gateBarrier = makePlotGateBarrier(
		Vector3.new(sideGateWidth + sideGatePostWidth * 2, 0, sideGateDepth),
		doorCenterX,
		sideWallZ,
		plotModel
	)

	local woodColor = Color3.fromRGB(75, 78, 81)
	local woodAltColor = Color3.fromRGB(65, 68, 71)
	local frameColor = Color3.fromRGB(48, 51, 54)
	local hardwareColor = Color3.fromRGB(45, 47, 48)
	local hingeX = doorCenterX - xSign * sideGateWidth / 2
	local pivotPart = makePart({
		Name = "SideGateHingePivot",
		Size = Vector3.new(0.08, sideGateHeight, 0.08),
		Position = origin + Vector3.new(hingeX, sideGateHeight / 2, sideWallZ),
		Transparency = 1,
		CanCollide = false,
		CanTouch = false,
		CanQuery = false,
	}, doorModel)

	local function gatePart(name, size, x, y, color, material)
		return makePart({
			Name = name,
			Size = size,
			Position = origin + Vector3.new(x, y, sideWallZ),
			Color = color,
			Material = material,
		}, doorModel)
	end

	local innerPostX = doorCenterX - xSign * (sideGateWidth / 2 + sideGatePostWidth / 2)
	local outerPostX = doorCenterX + xSign * (sideGateWidth / 2 + sideGatePostWidth / 2)
	local hingePost = makePart({
		Name = "PlotSideGatePost",
		Size = Vector3.new(sideGatePostWidth, lowWallHeight, sideGateDepth),
		Position = origin + Vector3.new(innerPostX, lowWallHeight / 2, sideWallZ),
		Color = frameColor,
		Material = Enum.Material.Wood,
	}, doorModel)
	makePart({
		Name = "PlotSideGatePost",
		Size = Vector3.new(sideGatePostWidth, lowWallHeight, sideGateDepth),
		Position = origin + Vector3.new(outerPostX, lowWallHeight / 2, sideWallZ),
		Color = frameColor,
		Material = Enum.Material.Wood,
	}, doorModel)

	local plankCount = 8
	local plankWidth = sideGateWidth / plankCount
	for plank = 0, plankCount - 1 do
		local plankX = doorCenterX + xSign * (-sideGateWidth / 2 + (plank + 0.5) * plankWidth)
		gatePart("SideGateBoard", Vector3.new(plankWidth - 0.025, 3.2, 0.28), plankX, 1.6, plank % 2 == 0 and woodColor or woodAltColor, Enum.Material.WoodPlanks)
	end
	for _, xSignOffset in ipairs({-1, 1}) do
		gatePart("SideGateStile", Vector3.new(0.28, sideGateHeight, 0.32), doorCenterX + xSign * xSignOffset * (sideGateWidth / 2 - 0.14), sideGateHeight / 2, frameColor, Enum.Material.Wood)
	end
	gatePart("SideGateRail", Vector3.new(sideGateWidth, 0.22, 0.32), doorCenterX, 3.3, frameColor, Enum.Material.Wood)
	local latticeBottom = 3.42
	local latticeTop = sideGateHeight - 0.18
	for slat = 1, 7 do
		local slatX = doorCenterX + xSign * (-sideGateWidth / 2 + slat * sideGateWidth / 8)
		gatePart("SideGateLatticeSlat", Vector3.new(0.1, latticeTop - latticeBottom, 0.12), slatX, (latticeTop + latticeBottom) / 2, frameColor, Enum.Material.Wood)
	end
	for _, railY in ipairs({3.75, 4.45, 5.15}) do
		gatePart("SideGateLatticeRail", Vector3.new(sideGateWidth - 0.25, 0.1, 0.24), doorCenterX, railY, frameColor, Enum.Material.Wood)
	end
	gatePart("SideGateHandle", Vector3.new(0.16, 0.5, 0.14), doorCenterX + xSign * (sideGateWidth / 2 - 0.28), 2.5, hardwareColor, Enum.Material.Metal)

	doorModel.PrimaryPart = pivotPart
	local closedPivot = pivotPart.CFrame
	local openPivot = closedPivot * CFrame.Angles(0, math.rad(-90), 0)
	local pivotValue = Instance.new("CFrameValue")
	pivotValue.Name = "SideGatePivotTween"
	pivotValue.Value = closedPivot
	pivotValue.Parent = doorModel
	pivotValue.Changed:Connect(function(value)
		doorModel:PivotTo(value)
	end)

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "PlotSideGatePrompt"
	prompt.ActionText = "Open"
	prompt.ObjectText = "Side Gate"
	prompt.HoldDuration = 0.25
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Parent = hingePost

	local isOpen = false
	local isAnimating = false
	local activeGateTween
	local function isSideGateUnlocked()
		local ownerUserId = tonumber(plotModel:GetAttribute("OwnerUserId")) or 0
		local spaceProgress = tonumber(plotModel:GetAttribute("Land1SpaceProgress")) or 0
		return ownerUserId ~= 0 and spaceProgress >= 2
	end
	local function refreshGateLock()
		local unlocked = isSideGateUnlocked()
		if not unlocked and isOpen then
			if activeGateTween then
				activeGateTween:Cancel()
				activeGateTween = nil
			end
			isOpen = false
			isAnimating = false
			pivotValue.Value = closedPivot
		end
		gateBarrier.CanCollide = not (unlocked and isOpen)
		prompt.ActionText = unlocked and (isOpen and "Close" or "Open") or "Locked"
		prompt.ObjectText = unlocked and "Side Gate" or "Claim Space 3"
		prompt.Enabled = true
	end
	local resetBuildEvent = plotModel:FindFirstChild("ResetPlotBuild")
	if resetBuildEvent then
		resetBuildEvent.Event:Connect(function()
			if activeGateTween then
				activeGateTween:Cancel()
				activeGateTween = nil
			end
			isOpen = false
			isAnimating = false
			pivotValue.Value = closedPivot
			refreshGateLock()
		end)
	end
	plotModel:GetAttributeChangedSignal("Land1SpaceProgress"):Connect(refreshGateLock)
	plotModel:GetAttributeChangedSignal("OwnerUserId"):Connect(refreshGateLock)
	refreshGateLock()
	prompt.Triggered:Connect(function(player)
		if isAnimating then
			return
		end
		local ownerUserId = plotModel:GetAttribute("OwnerUserId")
		if not ownerUserId or ownerUserId == 0 or not canPlayerUsePlot(plotModel, player) then
			showLockedGateFeedback(player, doorModel)
			return
		end
		if not isSideGateUnlocked() then
			local notice = ReplicatedStorage:FindFirstChild("PlotClaimNotice")
			if notice then
				notice:FireClient(player, "Claim Space 3 to unlock this side gate.", 2)
			end
			sendLand1SoundEffect("Locked", doorModel, player)
			return
		end
		isAnimating = true
		isOpen = not isOpen
		gateBarrier.CanCollide = not isOpen
		sendLand1SoundEffect(isOpen and "DoorOpen" or "DoorClose", doorModel)
		prompt.Enabled = false
		local targetPivot = isOpen and openPivot or closedPivot
		activeGateTween = TweenService:Create(pivotValue, TweenInfo.new(0.4, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {Value = targetPivot})
		activeGateTween.Completed:Connect(function(playbackState)
			activeGateTween = nil
			if playbackState == Enum.PlaybackState.Completed then
				isAnimating = false
				refreshGateLock()
			end
		end)
		activeGateTween:Play()
	end)
	return doorModel
end

-- Three plots on each side of the central road.
local mailboxNumber = 0

local function makePlotFloatingLabel(number, x, z)
	local anchor = makePart({
		Name = "PlotLabelAnchor" .. number,
		Size = Vector3.new(0.2, 0.2, 0.2),
		Position = origin + Vector3.new(x, 10, z),
		Transparency = 1,
		CanCollide = false,
		CanTouch = false,
		CanQuery = false,
	})

	local billboard = Instance.new("BillboardGui")
	billboard.Name = "PlotFloatingLabel" .. number
	billboard.Adornee = anchor
	billboard.Size = UDim2.fromOffset(180, 54)
	billboard.AlwaysOnTop = true
	billboard.MaxDistance = 60
	billboard.Parent = anchor

	local avatar = Instance.new("ImageLabel")
	avatar.Name = "PlotOwnerAvatar"
	avatar.AnchorPoint = Vector2.new(0, 0.5)
	avatar.Position = UDim2.new(0, 4, 0.5, 0)
	avatar.Size = UDim2.fromOffset(48, 48)
	avatar.BackgroundTransparency = 1
	avatar.ImageTransparency = 0
	avatar.ScaleType = Enum.ScaleType.Crop
	avatar.Visible = false
	avatar.ZIndex = 1
	avatar.Parent = billboard
	local avatarCorner = Instance.new("UICorner")
	avatarCorner.CornerRadius = UDim.new(1, 0)
	avatarCorner.Parent = avatar

	local label = Instance.new("TextLabel")
	label.Name = "PlotName"
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.BorderSizePixel = 0
	label.Text = "Plot " .. number
	label.TextColor3 = Color3.fromRGB(255, 245, 225)
	label.TextStrokeColor3 = Color3.fromRGB(45, 43, 42)
	label.TextStrokeTransparency = 0.15
	label.TextScaled = true
	label.TextXAlignment = Enum.TextXAlignment.Center
	label.Font = Enum.Font.SourceSansBold
	label.ZIndex = 2
	label.Parent = billboard
end

for zIndex, z in ipairs(plotZs) do
	for _, xSign in ipairs({1, -1}) do
		-- Number from the spawn end, with the first plot on the player's left.
		local plotNumber = (3 - zIndex) * 2 + (xSign == -1 and 1 or 2)
		local plotModel = Instance.new("Model")
		plotModel.Name = "Land1Plot" .. plotNumber
		plotModel:SetAttribute("PlotXSign", xSign)
		plotModel:SetAttribute("PlotGateFrontX", xSign * (plotX - plotWidth / 2 - lowWallThickness / 2))
		plotModel:SetAttribute("PlotGateCenterZ", z - xSign * (plotDepth / 2 - gateWidth / 2 - 4))
		plotModel:SetAttribute("PlotGateWidth", gateWidth)
		plotModel:SetAttribute("PlotWallThickness", lowWallThickness)
		plotModel:SetAttribute("PlotInnerWallThickness", innerWallThickness)
		plotModel:SetAttribute("PlotCenterX", origin.X + xSign * plotX)
		plotModel:SetAttribute("PlotCenterZ", origin.Z + z)
		plotModel:SetAttribute("PlotWidth", plotWidth)
		plotModel:SetAttribute("PlotDepth", plotDepth)
		plotModel:SetAttribute("PlotOuterWallX", xSign * (plotX + plotWidth / 2))
		plotModel:SetAttribute("Land1SpaceProgress", 0)
		plotModel.Parent = map

		local rearGateModel
		local halfPlotWidth = plotWidth / 2
		local halfPlotDepth = plotDepth / 2
		local gateSideZSign = -xSign
		local squarePositions = {
			-- Start at the square beside the gate, then number inward with the gate side first.
			{xSign * (plotX - plotWidth / 4), z + gateSideZSign * plotDepth / 4},
			{xSign * (plotX + plotWidth / 4), z + gateSideZSign * plotDepth / 4},
			{xSign * (plotX - plotWidth / 4), z - gateSideZSign * plotDepth / 4},
			{xSign * (plotX + plotWidth / 4), z - gateSideZSign * plotDepth / 4},
		}
		for squareNumber, squarePosition in ipairs(squarePositions) do
			local displayFloorNumber = squareNumber == 2 and 3 or (squareNumber == 3 and 2 or squareNumber)
			local squareLocalX = squarePosition[1] - xSign * plotX
			local squareLocalZ = squarePosition[2] - z
			local extendsToOuterX = squareLocalX * xSign > 0
			local outerZSign = if squareLocalZ >= 0 then 1 else -1
			local square = Instance.new("Model")
			square.Name = "Square" .. squareNumber
			square:SetAttribute("SquareNumber", squareNumber)
			square.Parent = plotModel
			local floor = makePart({
				Name = "SquareFloor",
				Size = Vector3.new(
					halfPlotWidth + (extendsToOuterX and outerWallBuildGridWidth or 0),
					1,
					halfPlotDepth + outerWallBuildGridWidth
				),
				Position = origin + Vector3.new(
					squarePosition[1] + (extendsToOuterX and xSign * outerWallBuildGridWidth / 2 or 0),
					-0.5,
					squarePosition[2] + outerZSign * outerWallBuildGridWidth / 2
				),
				Color = plotColor,
				Material = Enum.Material.Concrete,
				Transparency = 0,
				CanCollide = true,
			}, square)
			floor:SetAttribute("BaseBuildFloorSize", Vector3.new(halfPlotWidth, 0, halfPlotDepth))
			floor:SetAttribute("BaseBuildFloorPosition", Vector3.new(
				origin.X + squarePosition[1],
				0,
				origin.Z + squarePosition[2]
			))

			local floorLabel = Instance.new("BillboardGui")
			floorLabel.Name = "Floor" .. displayFloorNumber .. "Label"
			floorLabel.Adornee = floor
			floorLabel.Size = UDim2.fromOffset(140, 38)
			floorLabel.StudsOffset = Vector3.new(0, 2, 0)
			floorLabel.AlwaysOnTop = true
			floorLabel.MaxDistance = 100
			floorLabel.Enabled = false
			floorLabel.Parent = square

			local floorLabelText = Instance.new("TextLabel")
			floorLabelText.Name = "FloorName"
			floorLabelText.BackgroundColor3 = Color3.fromRGB(48, 45, 40)
			floorLabelText.BackgroundTransparency = 0.2
			floorLabelText.BorderSizePixel = 0
			floorLabelText.Size = UDim2.fromScale(1, 1)
			floorLabelText.Font = Enum.Font.SourceSansBold
			floorLabelText.Text = "Floor " .. displayFloorNumber
			floorLabelText.TextColor3 = Color3.fromRGB(255, 245, 225)
			floorLabelText.TextScaled = true
			floorLabelText.TextStrokeColor3 = Color3.fromRGB(45, 43, 42)
			floorLabelText.TextStrokeTransparency = 0.35
			floorLabelText.Parent = floorLabel
		end
		makePlotFloatingLabel(plotNumber, xSign * plotX, z)

		-- The inner walls occupy two 2-stud grid rows. Offset the cross by
		-- half a grid cell so the wider walls stay aligned to the grid lines.
		local dividerX = xSign * (plotX + 1)
		local dividerZLength = plotDepth / 2
		local entranceSideZSign = -xSign
		for _, zSign in ipairs({-1, 1}) do
			local wallNumber = zSign == entranceSideZSign and 2 or 3
			local wall = Instance.new("Model")
			wall.Name = "Wall" .. wallNumber
			wall.Parent = plotModel
			local topCourse = makePlotLowWall(
				Vector3.new(innerWallThickness, 0, dividerZLength),
				dividerX,
				z + zSign * dividerZLength / 2,
				wall
			)
			makePlotUpperWallBarrier(
				Vector3.new(innerWallThickness, 0, dividerZLength),
				dividerX,
				z + zSign * dividerZLength / 2,
				wall
			)
			addSpaceInteractionButton(wall, wallNumber, topCourse, plotModel)
		end
		local dividerXMin = -plotWidth / 2
		local dividerXMax = plotWidth / 2
		local negativeDividerEnd = 1 - innerWallThickness / 2
		local positiveDividerStart = 1 + innerWallThickness / 2
		local dividerCenterZ = z + innerWallThickness / 2
		for _, xOffsetSign in ipairs({-1, 1}) do
			local wall = Instance.new("Model")
			wall.Parent = plotModel
			local wallNumber = xOffsetSign == -1 and 1 or 4
			local segmentStart = if xOffsetSign == -1 then dividerXMin else positiveDividerStart
			local segmentEnd = if xOffsetSign == -1 then negativeDividerEnd else dividerXMax
			local dividerXLength = segmentEnd - segmentStart
			local dividerSegmentCenterX = (segmentStart + segmentEnd) / 2
			local dividerSegmentWorldX = xSign * (plotX + dividerSegmentCenterX)
			local topCourse = makePlotLowWall(
				Vector3.new(dividerXLength, 0, innerWallThickness),
				dividerSegmentWorldX,
				dividerCenterZ,
				wall
			)
			makePlotUpperWallBarrier(
				Vector3.new(dividerXLength, 0, innerWallThickness),
				dividerSegmentWorldX,
				dividerCenterZ,
				wall
			)
			addSpaceInteractionButton(wall, wallNumber, topCourse, plotModel)
		end

		for _, sideSign in ipairs({-1, 1}) do
			-- Skip the plot's outer x edge because the tall perimeter wall is there.
			if sideSign ~= xSign then
				local doorCenterZ = z - xSign * (plotDepth / 2 - gateWidth / 2 - 4)
				mailboxNumber += 1
				local mailbox = makePlotMailbox(xSign, doorCenterZ, mailboxNumber)
				mailbox:SetAttribute("PlotNumber", plotNumber)
				mailbox.Parent = plotModel
			end
		end
		for _, sideSign in ipairs({-1, 1}) do
			local sideWallZ = z + sideSign * (plotDepth / 2 + lowWallThickness / 2)
			if sideSign == -xSign then
				rearGateModel = Instance.new("Model")
				rearGateModel.Name = "RearGateAndWall"
				rearGateModel.Parent = plotModel
				local wallStart = plotX - plotWidth / 2
				local wallEnd = plotX + plotWidth / 2
				local gateCenter = plotX + plotWidth / 2 - sideGateWidth / 2 - 3
				local gateGapHalf = sideGateWidth / 2 + sideGatePostWidth
				local beforeGateLength = gateCenter - gateGapHalf - wallStart
				local afterGateLength = wallEnd - (gateCenter + gateGapHalf)
				if beforeGateLength > 0 then
					local wallSize = Vector3.new(beforeGateLength, 0, lowWallThickness)
					local wallX = xSign * (wallStart + gateCenter - gateGapHalf) / 2
					makePlotLowWall(wallSize, wallX, sideWallZ, rearGateModel)
					makePlotUpperWallBarrier(wallSize, wallX, sideWallZ, rearGateModel)
				end
				if afterGateLength > 0 then
					local wallSize = Vector3.new(afterGateLength, 0, lowWallThickness)
					local wallX = xSign * (gateCenter + gateGapHalf + wallEnd) / 2
					makePlotLowWall(wallSize, wallX, sideWallZ, rearGateModel)
					makePlotUpperWallBarrier(wallSize, wallX, sideWallZ, rearGateModel)
				end
				local sideGate = makeInteractiveNarrowSideGate(xSign, z, sideWallZ, xSign * gateCenter, plotModel)
				sideGate.Parent = rearGateModel
			else
				local wallSize = Vector3.new(plotWidth, 0, lowWallThickness)
				local wallX = xSign * plotX
				makePlotLowWall(wallSize, wallX, sideWallZ, plotModel)
				makePlotUpperWallBarrier(wallSize, wallX, sideWallZ, plotModel)
			end
		end
	end
end

local function makeRoadEdges(length, centerZ, namePrefix)
	for _, sideSign in ipairs({-1, 1}) do
		makePart({
			Name = namePrefix .. "EdgeLine",
			Size = Vector3.new(edgeLineWidth, 0.04, length),
			Position = origin + Vector3.new(sideSign * (laneWidth / 2 - edgeLineWidth / 2), roadTopOffset + 0.02, centerZ),
			Color = edgeLineColor,
			Material = Enum.Material.SmoothPlastic,
		})
		makePart({
			Name = namePrefix .. "Sidewalk",
			Size = Vector3.new(sidewalkWidth, sidewalkHeight, length),
			Position = origin + Vector3.new(sideSign * (laneWidth / 2 + sidewalkWidth / 2), roadTopOffset + sidewalkHeight / 2, centerZ),
			Color = sidewalkColor,
			Material = Enum.Material.Pavement,
		})
	end
end

-- Asphalt lane with light edge lines and paved sidewalks.
local roadLength = plotDepth * 3 + roadWidth * 2
local tunnelApproachLength = roadWidth
local mainRoadLength = roadLength + tunnelApproachLength * 2
local tunnelLength = 20
local spawnTunnelLength = 40
-- Put the portal at the far end of the first left-hand cobblestone street from spawn.
map:SetAttribute("FurnituresPortalPosition", origin + Vector3.new(
	-(plotX + plotWidth / 2 - 4),
	-0.2,
	roadLength / 2 + roadWidth / 2
))
local spawnBaseHeight = 0.5
local spawnDeckHeight = 0.2
local spawnAreaOrigin = origin + Vector3.new(0, 0, roadLength / 2 + tunnelApproachLength + 8)
spawnLoc.Position = origin + Vector3.new(
	0,
	roadTopOffset - spawnLoc.Size.Y / 2,
	roadLength / 2 + tunnelApproachLength + spawnTunnelLength / 2
)
local mainRoad = makePart({
	Name = "MainRoad",
	Size = Vector3.new(laneWidth, roadThickness, mainRoadLength),
	Position = origin + Vector3.new(0, roadTopOffset - roadThickness / 2, 0),
	Color = asphaltColor,
	Material = Enum.Material.Asphalt,
})
makeRoadEdges(mainRoadLength, 0, "MainRoad")

makePart({
	Name = "ManholeCover",
	Shape = Enum.PartType.Cylinder,
	Size = Vector3.new(0.05, 2.2, 2.2),
	CFrame = CFrame.new(origin + Vector3.new(0, roadTopOffset + 0.025, 18)) * CFrame.Angles(0, 0, math.rad(90)),
	Color = Color3.fromRGB(130, 132, 130),
	Material = Enum.Material.Metal,
})

local function makeJapaneseRoadMarking(text, z)
	local marking = makePart({
		Name = "JapaneseRoadMarking",
		Size = Vector3.new(8, 0.05, 3),
		Position = origin + Vector3.new(0, roadTopOffset + 0.025, z),
		Transparency = 1,
		CanCollide = false,
		CanTouch = false,
		CanQuery = false,
	})
	local surface = Instance.new("SurfaceGui")
	surface.Name = "RoadText"
	surface.Face = Enum.NormalId.Top
	surface.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	surface.PixelsPerStud = 50
	surface.AlwaysOnTop = true
	surface.Parent = marking

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.BorderSizePixel = 0
	label.Text = text
	label.TextColor3 = Color3.fromRGB(245, 245, 235)
	label.TextStrokeColor3 = Color3.fromRGB(45, 45, 45)
	label.TextStrokeTransparency = 0.35
	label.TextScaled = true
	label.Font = Enum.Font.SourceSansBold
	label.Parent = surface
end

-- Repeat the warnings before each cross street.
for _, zSign in ipairs({-1, 1}) do
	makeJapaneseRoadMarking("徐行", zSign * 28)
	makeJapaneseRoadMarking("注意", zSign * 32)
end

local function makeStreetLight(sideSign, z, number, xOverride, baseHeightOffset, lightRange, lightBrightness, lightShadows)
	local lightModel = Instance.new("Model")
	lightModel.Name = "JapaneseStreetLight" .. number
	lightModel.Parent = map
	local x = xOverride or sideSign * (laneWidth / 2 + sidewalkWidth / 2)
	local yBase = baseHeightOffset or 0
	local darkStone = Color3.fromRGB(48, 50, 52)
	local warmLight = Color3.fromRGB(255, 218, 145)

	local function lightPart(name, size, xOffset, y, zOffset, color, material, parent)
		return makePart({
			Name = name,
			Size = size,
			Position = origin + Vector3.new(x + xOffset, yBase + y, z + zOffset),
			Color = color,
			Material = material,
		}, parent or lightModel)
	end

	-- Stone foot and tall square post.
	lightPart("StoneBase", Vector3.new(1.4, 0.5, 1.4), 0, 0.25, 0, darkStone, Enum.Material.Slate)
	lightPart("LanternPost", Vector3.new(0.65, 6, 0.65), 0, 3.5, 0, darkStone, Enum.Material.Slate)
	lightPart("LanternBracket", Vector3.new(1.7, 0.3, 1.7), 0, 6.65, 0, darkStone, Enum.Material.Slate)

	-- Warm glowing lantern with dark corner framing.
	local lanternY = 7.6
	local lanternHeight = 1.6
	local lanternWidth = 1.5
	for _, xSign in ipairs({-1, 1}) do
		for _, zSign in ipairs({-1, 1}) do
			lightPart("LanternFrame", Vector3.new(0.12, lanternHeight, 0.12), xSign * 0.69, lanternY, zSign * 0.69, darkStone, Enum.Material.Slate)
		end
	end
	for _, sideSign in ipairs({-1, 1}) do
		lightPart("LanternPane", Vector3.new(lanternWidth, 1.35, 0.05), 0, lanternY, sideSign * 0.68, warmLight, Enum.Material.Glass)
		lightPart("LanternPane", Vector3.new(0.05, 1.35, lanternWidth), sideSign * 0.68, lanternY, 0, warmLight, Enum.Material.Glass)
	end
	lightPart("LanternLowerFrame", Vector3.new(1.65, 0.15, 1.65), 0, 6.8, 0, darkStone, Enum.Material.Slate)
	lightPart("LanternUpperFrame", Vector3.new(1.65, 0.15, 1.65), 0, 8.4, 0, darkStone, Enum.Material.Slate)
	local bulb = lightPart("LanternGlow", Vector3.new(0.45, 0.85, 0.45), 0, lanternY, 0, warmLight, Enum.Material.Neon)
	local glow = Instance.new("PointLight")
	glow.Color = warmLight
	glow.Brightness = lightBrightness or 2
	glow.Range = lightRange or 10
	glow.Shadows = lightShadows ~= false
	glow.Parent = bulb

	-- Two stepped eaves and a raised cap give the lantern a Japanese roof silhouette.
	lightPart("LowerRoofEave", Vector3.new(2.5, 0.25, 2.5), 0, 8.525, 0, darkStone, Enum.Material.Slate)
	lightPart("UpperRoof", Vector3.new(1.8, 0.25, 1.8), 0, 8.775, 0, darkStone, Enum.Material.Slate)
	lightPart("RoofCap", Vector3.new(0.5, 0.35, 0.5), 0, 9.075, 0, darkStone, Enum.Material.Slate)
end

-- Place one lantern near the road-facing right corner of every plot.
local streetLightNumber = 0
for _, xSign in ipairs({-1, 1}) do
	for _, z in ipairs(plotZs) do
		streetLightNumber += 1
		local rightCornerZ = z + xSign * (plotDepth / 2 - 1.5)
		makeStreetLight(xSign, rightCornerZ, streetLightNumber)
	end
end

local function makeSpawnLantern()
	local lanternModel = Instance.new("Model")
	lanternModel.Name = "SpawnShojiLantern"
	lanternModel.Parent = map
	local x = 4.25
	local z = 4.25
	local baseY = roadTopOffset + spawnBaseHeight + spawnDeckHeight
	local woodColor = Color3.fromRGB(55, 57, 60)
	local paperColor = Color3.fromRGB(255, 205, 125)
	local bodyBottom = 0.8
	local bodyHeight = 3.4
	local bodyCenter = bodyBottom + bodyHeight / 2

	local function spawnLanternPart(name, size, xOffset, y, zOffset, color, material, canCollide)
		return makePart({
			Name = name,
			Size = size,
			Position = spawnAreaOrigin + Vector3.new(x + xOffset, baseY + y, z + zOffset),
			Color = color,
			Material = material,
			CanCollide = canCollide == true,
		}, lanternModel)
	end

	-- Short corner legs hold the broad lantern body above the spawn deck.
	for _, xSign in ipairs({-1, 1}) do
		for _, zSign in ipairs({-1, 1}) do
			spawnLanternPart("LanternLeg", Vector3.new(0.16, bodyBottom, 0.16), xSign * 1.08, bodyBottom / 2, zSign * 1.08, woodColor, Enum.Material.Wood, true)
			spawnLanternPart("LanternCornerPost", Vector3.new(0.16, bodyHeight, 0.16), xSign * 1.08, bodyCenter, zSign * 1.08, woodColor, Enum.Material.Wood, true)
		end
	end

	spawnLanternPart("LanternBottomFrame", Vector3.new(2.5, 0.18, 2.5), 0, bodyBottom - 0.09, 0, woodColor, Enum.Material.Wood, true)

	-- Warm paper panels sit behind the dark wooden shoji grid.
	for _, sideSign in ipairs({-1, 1}) do
		local frontPanel = spawnLanternPart("ShojiPanel", Vector3.new(2.05, bodyHeight - 0.2, 0.04), 0, bodyCenter, sideSign * 1.1, paperColor, Enum.Material.Glass, false)
		frontPanel.Transparency = 0.1
		local sidePanel = spawnLanternPart("ShojiPanel", Vector3.new(0.04, bodyHeight - 0.2, 2.05), sideSign * 1.1, bodyCenter, 0, paperColor, Enum.Material.Glass, false)
		sidePanel.Transparency = 0.1
	end

	-- Vertical dividers and paired horizontal bands recreate the reference grid.
	for _, sideSign in ipairs({-1, 1}) do
		for _, y in ipairs({1.5, 1.8, 2.1, 2.9, 3.2, 3.5}) do
			spawnLanternPart("ShojiCrossbar", Vector3.new(2.16, 0.07, 0.1), 0, y, sideSign * 1.13, woodColor, Enum.Material.Wood, false)
			spawnLanternPart("ShojiCrossbar", Vector3.new(0.1, 0.07, 2.16), sideSign * 1.13, y, 0, woodColor, Enum.Material.Wood, false)
		end
		for _, xOffset in ipairs({-0.55, 0, 0.55}) do
			spawnLanternPart("ShojiGridBar", Vector3.new(0.07, bodyHeight - 0.3, 0.1), xOffset, bodyCenter, sideSign * 1.13, woodColor, Enum.Material.Wood, false)
			spawnLanternPart("ShojiGridBar", Vector3.new(0.1, bodyHeight - 0.3, 0.07), sideSign * 1.13, bodyCenter, xOffset, woodColor, Enum.Material.Wood, false)
		end
	end

	spawnLanternPart("LanternTopFrame", Vector3.new(2.5, 0.18, 2.5), 0, bodyBottom + bodyHeight + 0.09, 0, woodColor, Enum.Material.Wood, true)
	local topPanel = spawnLanternPart("ShojiTopPanel", Vector3.new(2.1, 0.04, 2.1), 0, bodyBottom + bodyHeight + 0.2, 0, paperColor, Enum.Material.Glass, false)
	topPanel.Transparency = 0.1
	local bulb = spawnLanternPart("ShojiGlow", Vector3.new(0.65, 2.8, 0.65), 0, bodyCenter, 0, paperColor, Enum.Material.Neon, false)
	local glow = Instance.new("PointLight")
	glow.Color = Color3.fromRGB(255, 190, 105)
	glow.Brightness = 2
	glow.Range = 10
	glow.Shadows = true
	glow.Parent = bulb
end

local function makeSpawnBed()
	local bedModel = Instance.new("Model")
	bedModel.Name = "SmallJapaneseBed"
	bedModel.Parent = map
	local bedX = -4.3
	local bedZ = 3.4
	local wood = Color3.fromRGB(55, 57, 60)
	local futon = Color3.fromRGB(235, 232, 220)

	local function bedPart(name, size, xOffset, y, zOffset, color, material, transparency)
		local part = makePart({
			Name = name,
			Size = Vector3.new(size.Z, size.Y, size.X),
			Position = spawnAreaOrigin + Vector3.new(bedX + zOffset, y, bedZ - xOffset),
			Color = color,
			Material = material,
			CanCollide = true,
		}, bedModel)
		if transparency then
			part.Transparency = transparency
		end
		return part
	end

	-- A low wooden platform and layered futon.
	local platformHeight = 0.4
	local platformBottom = roadTopOffset + spawnBaseHeight + spawnDeckHeight
	local platformTop = platformBottom + platformHeight
	bedPart("BedPlatform", Vector3.new(7.2, platformHeight, 5.4), 0, platformBottom + platformHeight / 2, 0, wood, Enum.Material.WoodPlanks)
	bedPart("Futon", Vector3.new(6.7, 0.34, 4.9), 0, platformTop + 0.17, 0, futon, Enum.Material.Fabric)
	bedPart("FutonCover", Vector3.new(6, 0.08, 4.4), 0, platformTop + 0.38, 0.15, Color3.fromRGB(244, 241, 232), Enum.Material.Fabric)
	bedPart("Pillow", Vector3.new(1.05, 0.18, 2.3), -2.5, platformTop + 0.43, 0, Color3.fromRGB(248, 246, 238), Enum.Material.Fabric)

	-- A short, simple headboard replaces the taller screen.
	local headboardEnd = -3.35
	for _, sideSign in ipairs({-1, 1}) do
		bedPart("BedHeadboardPost", Vector3.new(0.18, 1.6, 0.18), headboardEnd, platformTop + 0.8, sideSign * 2.05, wood, Enum.Material.Wood)
	end
	for _, heightOffset in ipairs({0.55, 1.25}) do
		bedPart("BedHeadboardRail", Vector3.new(0.16, 0.2, 4.3), headboardEnd, platformTop + heightOffset, 0, wood, Enum.Material.Wood)
	end
end

-- Sign sits above the entrance to the tunnel containing the spawn.
for _, xSign in ipairs({-1, 1}) do
	makePart({
		Name = "SpawnSignPost",
		Size = Vector3.new(0.35, 1.6, 0.35),
		Position = origin + Vector3.new(xSign * 8, 23.6, roadLength / 2 + tunnelApproachLength - 0.75),
		Color = Color3.fromRGB(55, 57, 60),
		Material = Enum.Material.Slate,
	})
end

local spawnSign = makePart({
	Name = "SpawnSign",
	Size = Vector3.new(18, 2, 0.4),
	Position = origin + Vector3.new(0, 25.4, roadLength / 2 + tunnelApproachLength - 0.75),
	Color = Color3.fromRGB(55, 57, 60),
	Material = Enum.Material.Slate,
})
for _, face in ipairs({Enum.NormalId.Front, Enum.NormalId.Back}) do
	local surface = Instance.new("SurfaceGui")
	surface.Name = "SpawnSignText"
	surface.Face = face
	surface.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	surface.PixelsPerStud = 50
	surface.AlwaysOnTop = true
	surface.Parent = spawnSign

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.BorderSizePixel = 0
	label.Text = "Spawn 卵"
	label.TextColor3 = Color3.fromRGB(245, 225, 175)
	label.TextScaled = true
	label.Font = Enum.Font.SourceSansBold
	label.Parent = surface
end

-- The spawn-side tunnel is extended for the donation area.
local tunnelThickness = 2
local archSpringHeight = 8
local tunnelWidth = 36
local archInnerRadius = 14
local archOuterRadius = archInnerRadius + tunnelThickness
local archCenterRadius = (archInnerRadius + archOuterRadius) / 2
local archSegments = 24
local archSegmentWidth = 2 * archInnerRadius * math.tan(math.pi / (2 * archSegments)) * 0.9
local tunnelWallHeight = archSpringHeight - 0.08
local tunnelHeight = archSpringHeight + archOuterRadius

-- Continuous side walls and end walls close the land boundary around the tunnel mouths.
local wallHeight = 9
local wallThickness = 1
local boundaryX = plotX + plotWidth / 2
local boundaryZ = roadLength / 2 + tunnelApproachLength
local sideWallLength = boundaryZ * 2
local endWallLength = boundaryX - tunnelWidth / 2
local endWallHeight = wallHeight - roadTopOffset
local endWallCenterY = (wallHeight + roadTopOffset) / 2
local barrierHeight = 12

makePart({
	Name = "Land1MusicZone",
	Size = Vector3.new(boundaryX * 2, 1, boundaryZ * 2 + tunnelLength + spawnTunnelLength),
	Position = origin + Vector3.new(0, 0.5, (spawnTunnelLength - tunnelLength) / 2),
	Transparency = 1,
	CanCollide = false,
	CanTouch = false,
	CanQuery = false,
})

local function makeWallBarrier(size, position)
	makePart({
		Name = "InvisibleWallBarrier",
		Size = size,
		Position = position,
		Transparency = 1,
		CanCollide = true,
		CanTouch = false,
		CanQuery = false,
	})
end

for _, sideSign in ipairs({-1, 1}) do
	makePart({
		Name = "PlotBoundaryWall",
		Size = Vector3.new(wallThickness, endWallHeight, sideWallLength),
		Position = origin + Vector3.new(sideSign * (boundaryX + wallThickness / 2), endWallCenterY, 0),
		Color = plotWallColor,
		Material = Enum.Material.Concrete,
	})
	makeWallBarrier(
		Vector3.new(wallThickness, barrierHeight, sideWallLength),
		origin + Vector3.new(sideSign * (boundaryX + wallThickness / 2), wallHeight + barrierHeight / 2, 0)
	)
	for course = 1, 7 do
		makePart({
			Name = "PlotWallJoint",
			Size = Vector3.new(0.04, 0.08, sideWallLength),
			Position = origin + Vector3.new(sideSign * (boundaryX + wallThickness + 0.02), course * wallHeight / 8, 0),
			Color = plotWallJointColor,
			Material = Enum.Material.Concrete,
		})
		makePart({
			Name = "PlotWallJoint",
			Size = Vector3.new(0.04, 0.08, sideWallLength),
			Position = origin + Vector3.new(sideSign * (boundaryX - 0.02), course * wallHeight / 8, 0),
			Color = plotWallJointColor,
			Material = Enum.Material.Concrete,
		})
	end

	for _, endSign in ipairs({-1, 1}) do
		local endWallX = sideSign * (tunnelWidth / 2 + endWallLength / 2)
		makePart({
			Name = "PlotBoundaryWall",
			Size = Vector3.new(endWallLength, endWallHeight, wallThickness),
			Position = origin + Vector3.new(endWallX, endWallCenterY, endSign * (boundaryZ + wallThickness / 2)),
			Color = plotWallColor,
			Material = Enum.Material.Concrete,
		})
		makeWallBarrier(
			Vector3.new(endWallLength, barrierHeight, wallThickness),
			origin + Vector3.new(endWallX, wallHeight + barrierHeight / 2, endSign * (boundaryZ + wallThickness / 2))
		)
		for course = 1, 7 do
			makePart({
				Name = "PlotWallJoint",
				Size = Vector3.new(endWallLength, 0.08, 0.04),
				Position = origin + Vector3.new(endWallX, course * wallHeight / 8, endSign * (boundaryZ + wallThickness + 0.02)),
				Color = plotWallJointColor,
				Material = Enum.Material.Concrete,
			})
			makePart({
				Name = "PlotWallJoint",
				Size = Vector3.new(endWallLength, 0.08, 0.04),
				Position = origin + Vector3.new(endWallX, course * wallHeight / 8, endSign * (boundaryZ - 0.02)),
				Color = plotWallJointColor,
				Material = Enum.Material.Concrete,
			})
		end
	end
end

for _, endSign in ipairs({-1, 1}) do
	local tunnelStartZ = roadLength / 2 + tunnelApproachLength
	local currentTunnelLength = if endSign > 0 then spawnTunnelLength else tunnelLength
	local tunnelCenterZ = endSign * (tunnelStartZ + currentTunnelLength / 2)
	local tunnelShellLength = currentTunnelLength - tunnelThickness
	local tunnelShellCenterZ = endSign * (tunnelStartZ + tunnelShellLength / 2)
	local entranceZ = endSign * (tunnelStartZ - 0.75)
	local isSpawnTunnel = endSign > 0
	local tunnelFloorWidth = if isSpawnTunnel then archInnerRadius * 2 else laneWidth

	makePart({
		Name = "TunnelFloor",
		Size = Vector3.new(tunnelFloorWidth, roadThickness, currentTunnelLength),
		Position = origin + Vector3.new(0, roadTopOffset - roadThickness / 2, tunnelCenterZ),
		Color = if isSpawnTunnel then Color3.fromRGB(111, 105, 96) else asphaltColor,
		Material = if isSpawnTunnel then Enum.Material.Cobblestone else Enum.Material.Asphalt,
	})
	makePart({
		Name = "TunnelFoundation",
		Size = Vector3.new(tunnelWidth, roadThickness, currentTunnelLength),
		Position = origin + Vector3.new(0, roadTopOffset - roadThickness * 1.5, tunnelCenterZ),
		Color = Color3.fromRGB(65, 67, 71),
		Material = Enum.Material.Concrete,
	})
	if not isSpawnTunnel then
		makeRoadEdges(tunnelShellLength, tunnelShellCenterZ, "Tunnel")
	end

	for _, sideSign in ipairs({-1, 1}) do
		makePart({
			Name = "TunnelOuterWall",
			Size = Vector3.new((tunnelWidth - 2 * archOuterRadius) / 2, tunnelWallHeight, tunnelShellLength),
			Position = origin + Vector3.new(sideSign * (archOuterRadius + (tunnelWidth - 2 * archOuterRadius) / 4), tunnelWallHeight / 2, tunnelShellCenterZ),
			Color = Color3.fromRGB(70, 72, 78),
			Material = Enum.Material.Concrete,
		})
		makePart({
			Name = "TunnelSideWall",
			Size = Vector3.new(tunnelThickness, tunnelWallHeight, tunnelShellLength),
			Position = origin + Vector3.new(sideSign * (archInnerRadius + tunnelThickness / 2), tunnelWallHeight / 2, tunnelShellCenterZ),
			Color = Color3.fromRGB(58, 60, 65),
			Material = Enum.Material.Concrete,
		})

		-- Chunked stone pillars frame the arched entrance.
		makePart({
			Name = "TunnelPortalPillar",
			Size = Vector3.new((tunnelWidth - 2 * archOuterRadius) / 2, tunnelWallHeight, 1.5),
			Position = origin + Vector3.new(sideSign * (archOuterRadius + (tunnelWidth - 2 * archOuterRadius) / 4), tunnelWallHeight / 2, entranceZ),
			Color = Color3.fromRGB(185, 185, 180),
			Material = Enum.Material.Concrete,
		})
		makePart({
			Name = "TunnelPortalJamb",
			Size = Vector3.new(tunnelThickness, tunnelWallHeight, 1.5),
			Position = origin + Vector3.new(sideSign * (archInnerRadius + tunnelThickness / 2), tunnelWallHeight / 2, entranceZ),
			Color = Color3.fromRGB(190, 190, 185),
			Material = Enum.Material.Concrete,
		})
	end

	-- Curved ceiling and matching stone arch at the entrance.
	for segment = 1, archSegments do
		local angle = math.pi * (segment - 0.5) / archSegments
		local centerX = archCenterRadius * math.cos(angle)
		local centerY = archSpringHeight + archCenterRadius * math.sin(angle)
		local rotation = CFrame.Angles(0, 0, angle + math.pi / 2)
		local archColor = segment % 2 == 0 and Color3.fromRGB(190, 190, 185) or Color3.fromRGB(175, 177, 174)

		makePart({
			Name = "TunnelArchCeiling",
			Size = Vector3.new(archSegmentWidth, tunnelThickness, tunnelShellLength),
			CFrame = CFrame.new(origin + Vector3.new(centerX, centerY, tunnelShellCenterZ)) * rotation,
			Color = Color3.fromRGB(62, 64, 69),
			Material = Enum.Material.Concrete,
		})

		makePart({
			Name = "TunnelPortalArch",
			Size = Vector3.new(archSegmentWidth, tunnelThickness, 1.5),
			CFrame = CFrame.new(origin + Vector3.new(centerX, centerY, entranceZ)) * rotation,
			Color = archColor,
			Material = Enum.Material.Concrete,
		})
	end

	if isSpawnTunnel then
		local lightX = archInnerRadius - 1.5
		local entranceLightZ = tunnelStartZ + 4
		local endLightZ = tunnelStartZ + currentTunnelLength - 4
		makeStreetLight(-1, entranceLightZ, streetLightNumber + 1, -lightX, nil, 22, 2, false)
		makeStreetLight(1, endLightZ, streetLightNumber + 2, lightX, nil, 22, 2, false)
	end

	makePart({
		Name = "TunnelEndWall",
		Size = Vector3.new(tunnelWidth, tunnelHeight - roadTopOffset, tunnelThickness),
		Position = origin + Vector3.new(0, (tunnelHeight + roadTopOffset) / 2, endSign * (tunnelStartZ + currentTunnelLength - tunnelThickness / 2)),
		Color = Color3.fromRGB(50, 52, 57),
		Material = Enum.Material.Concrete,
	})
end

-- Cobblestone streets pass beside each tunnel entrance at the plot ends.
local endStreetStartX = centralGapWidth / 2
local endStreetLength = plotX + plotWidth / 2 - endStreetStartX
for _, endSign in ipairs({-1, 1}) do
	for _, sideSign in ipairs({-1, 1}) do
		makePart({
			Name = "StreetRoad",
			Size = Vector3.new(endStreetLength, 0.3, roadWidth),
			Position = origin + Vector3.new(sideSign * (endStreetStartX + endStreetLength / 2), -0.35, endSign * (roadLength / 2 + roadWidth / 2)),
			Color = roadColor,
			Material = Enum.Material.Cobblestone,
		})
	end
end

-- Each cross street is split at the central road. Edges meet exactly,
-- with no overlap between road parts.
for _, z in ipairs({-rowSpacing / 2, rowSpacing / 2}) do
	for _, xSign in ipairs({-1, 1}) do
		makePart({
			Name = "StreetRoad",
			Size = Vector3.new(plotWidth, 0.3, roadWidth),
			Position = origin + Vector3.new(xSign * plotX, -0.35, z),
			Color = roadColor,
			Material = Enum.Material.Cobblestone,
		})
	end
end

map:SetAttribute("Land1Ready", true)
print("6 plots and intersecting streets generated at spawn.")
