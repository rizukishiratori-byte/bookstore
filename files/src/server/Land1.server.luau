local Workspace = game:GetService("Workspace")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local yenSymbol = utf8.char(165)
local map

for _, eventName in ipairs({"PlotClaimNotice", "Land1SoundEffect"}) do
	if not ReplicatedStorage:FindFirstChild(eventName) then
		local remoteEvent = Instance.new("RemoteEvent")
		remoteEvent.Name = eventName
		remoteEvent.Parent = ReplicatedStorage
	end
end

local claimSpaceRemote = ReplicatedStorage:FindFirstChild("ClaimPlotSpaceFromComputer")
if not claimSpaceRemote then
	claimSpaceRemote = Instance.new("RemoteFunction")
	claimSpaceRemote.Name = "ClaimPlotSpaceFromComputer"
	claimSpaceRemote.Parent = ReplicatedStorage
elseif not claimSpaceRemote:IsA("RemoteFunction") then
	error("ClaimPlotSpaceFromComputer must be a RemoteFunction.")
end
local spaceClaimActions = setmetatable({}, {__mode = "k"})
claimSpaceRemote.OnServerInvoke = function(player, displayNumber)
	if type(displayNumber) ~= "number" or displayNumber % 1 ~= 0
		or displayNumber < 2 or displayNumber > 4 then
		return false, "Invalid plot space."
	end
	if player:GetAttribute("Land1PlotReady") ~= true then
		return false, "Plot progress is not ready."
	end
	local plotNumber = tonumber(player:GetAttribute("ClaimedPlot"))
	local plot = map and plotNumber and map:FindFirstChild("Land1Plot" .. tostring(plotNumber))
	if not plot or tonumber(plot:GetAttribute("OwnerUserId")) ~= player.UserId then
		return false, "Claim a plot before claiming more space."
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local placedFurniture = plot:FindFirstChild("PlacedFurniture")
	local computer = placedFurniture and placedFurniture:FindFirstChild("Computer Table")
	if not root or not root:IsA("BasePart") or not computer or not computer:IsA("Model")
		or (computer:GetPivot().Position - root.Position).Magnitude > 14 then
		return false, "Use the computer from beside it in your plot."
	end
	local plotActions = spaceClaimActions[plot]
	local claimAction = plotActions and plotActions[displayNumber]
	if not claimAction then
		return false, "That plot space is unavailable."
	end
	return claimAction(player)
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

-- One game hour passes every real minute.
local gameHoursPerRealSecond = 1 / 60
Lighting:SetAttribute("GameHoursPerSecond", gameHoursPerRealSecond)
local dayIndex = 1
local dayNames = {"Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"}
Lighting:SetAttribute("DayNightClockTime", Lighting.ClockTime)
Lighting:SetAttribute("DayNightDayIndex", dayIndex)
task.spawn(function()
	while true do
		local elapsed = task.wait(1)
		local currentTime = Lighting.ClockTime
		local nextTime = (currentTime + elapsed * gameHoursPerRealSecond) % 24
		if nextTime < currentTime then
			dayIndex = dayIndex % #dayNames + 1
			Lighting:SetAttribute("DayNightDayIndex", dayIndex)
		end
		Lighting.ClockTime = nextTime
		Lighting:SetAttribute("DayNightClockTime", nextTime)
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

map = Instance.new("Folder")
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
-- The 2-stud outer-wall grid rows bring the full plot footprint to 66 by 68 studs.
local plotOuterWidth = 66
local plotOuterDepth = 68
local outerWallBuildGridWidth = 2
local plotWidth = plotOuterWidth - outerWallBuildGridWidth
local plotDepth = plotOuterDepth - outerWallBuildGridWidth * 2
local roadWidth = 30 -- Width of each cobblestone StreetRoad
local laneWidth = 26
local sidewalkWidth = 8
local centralGapWidth = laneWidth + sidewalkWidth * 2
local rowSpacing = plotDepth + roadWidth
local plotX = (centralGapWidth + plotWidth) / 2
-- The last buildable row extends beyond the original plot on both road sides.
local boundaryX = plotX + plotWidth / 2 + outerWallBuildGridWidth
local plotCount = 6
local plotZs = {}
for row = 1, plotCount do
	plotZs[row] = (row - (plotCount + 1) / 2) * rowSpacing
end
map:SetAttribute("LandOrigin", origin)
map:SetAttribute("Plot1Center", origin + Vector3.new(-plotX, 0, plotZs[plotCount]))
map:SetAttribute("PlotWidth", plotWidth)
map:SetAttribute("PlotBoundaryX", boundaryX)
local plotColor = Color3.fromRGB(190, 185, 170)
local plotWallColor = Color3.fromRGB(155, 157, 158)
local plotWallJointColor = Color3.fromRGB(125, 126, 122)
local roadColor = Color3.fromRGB(125, 125, 130)
local asphaltColor = Color3.fromRGB(72, 74, 72)
local sidewalkColor = Color3.fromRGB(158, 137, 130)
local edgeLineColor = Color3.fromRGB(190, 145, 25)
local roadTopOffset = -0.2
local roadThickness = 0.3
local edgeLineWidth = 0.5
local sidewalkHeight = 0.2
local lowWallHeight = 6.5
-- Match the one-cell (2-stud) footprint used by the plot perimeter grid.
local lowWallThickness = 2
local innerWallThickness = 0.1
local plotBarrierHeight = 18
local spaceClaimPrices = {
	[2] = 25000,
	[3] = 45000,
	[4] = 65000,
}
local lowWallCourseCount = 6
local lowWallJointHeight = 0.1
local lowWallCourseHeight = (lowWallHeight - (lowWallCourseCount - 1) * lowWallJointHeight) / lowWallCourseCount
local gateWidth = 4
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
	local signHeight = 1.8
	local sign = makePart({
		Name = "JapaneseSpaceSign",
		Size = Vector3.new(0.18, signHeight, 1.4),
		Position = wallTop.Position + Vector3.new(0, wallTop.Size.Y / 2 + signHeight / 2, 0),
		Color = Color3.fromRGB(55, 47, 43),
		Material = Enum.Material.Wood,
		CanCollide = false,
		CanTouch = false,
		CanQuery = false,
	}, spaceModel)

	local plotModel = spaceModel.Parent
	while plotModel and not plotModel:GetAttribute("PlotXSign") do
		plotModel = plotModel.Parent
	end
	local plotXSign = plotModel and tonumber(plotModel:GetAttribute("PlotXSign")) or 1
	local roadFace = plotXSign == 1 and Enum.NormalId.Left or Enum.NormalId.Right
	local faces = {roadFace}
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

local function addSpaceClaimSign(spaceModel, spaceNumber, signAnchor, plotModel)
	local displayNumber = spaceNumber + 1
	spaceModel.Name = "Space" .. displayNumber
	spaceModel:SetAttribute("WallNumber", spaceNumber)
	spaceModel:SetAttribute("ClaimedByUserId", 0)
	spaceModel:SetAttribute("ClaimedByName", "")
	local sign = addJapaneseSpaceSign(spaceModel, displayNumber, signAnchor)
	local claimPrice = spaceClaimPrices[displayNumber] or 0
	local function claimSpace(player)
		if player:GetAttribute("Land1PlotReady") ~= true then
			return false, "Plot progress is not ready."
		end
		local plotOwnerUserId = plotModel:GetAttribute("OwnerUserId")
		if not plotOwnerUserId or plotOwnerUserId == 0 or not canPlayerUsePlot(plotModel, player) then
			return false, "You cannot claim space on this plot."
		end
		-- Progress counts purchased spaces after the starting space.
		local progress = tonumber(plotModel:GetAttribute("Land1SpaceProgress")) or 0
		local nextNumber = progress + 2
		if displayNumber < nextNumber or spaceModel:GetAttribute("ClaimedByUserId") ~= 0 then
			return false, "This space has already been claimed."
		end
		if displayNumber ~= nextNumber then
			return false, "Claim Space " .. nextNumber .. " first."
		end
		if spaceModel.Parent ~= plotModel then
			return false, "That plot space is unavailable."
		end
		local currentYen = tonumber(player:GetAttribute("Yen"))
		if claimPrice > 0 then
			if not currentYen then
				local notice = ReplicatedStorage:FindFirstChild("PlotClaimNotice")
				if notice then
					notice:FireClient(player, "Yen balance is unavailable.", 2)
				end
				return false, "Yen balance is unavailable."
			end
			if currentYen < claimPrice then
				local message = "You need " .. formatYen(claimPrice) .. " to claim Space " .. displayNumber .. "."
				local notice = ReplicatedStorage:FindFirstChild("PlotClaimNotice")
				if notice then
					notice:FireClient(player, message, 2)
				end
				return false, message
			end
			player:SetAttribute("Yen", currentYen - claimPrice)
		end
		spaceModel:SetAttribute("ClaimedByUserId", player.UserId)
		spaceModel:SetAttribute("ClaimedByName", player.Name)
		if sign then sign:Destroy() end
		plotModel:SetAttribute("Land1SpaceProgress", progress + 1)
		local nextSpace = plotModel:FindFirstChild("Space" .. (displayNumber + 1))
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
		return true, "Space " .. displayNumber .. " claimed."
	end
	spaceClaimActions[plotModel] = spaceClaimActions[plotModel] or {}
	spaceClaimActions[plotModel][displayNumber] = claimSpace

	local templates = ServerStorage:FindFirstChild("Land1WallTemplates")
	if not templates then
		templates = Instance.new("Folder")
		templates.Name = "Land1WallTemplates"
		templates.Parent = ServerStorage
	end
	if templates:GetAttribute("TemplateVersion") ~= 3
		or templates:GetAttribute("PlotCount") ~= plotCount
		or templates:GetAttribute("CentralGapWidth") ~= centralGapWidth
		or templates:GetAttribute("RowSpacing") ~= rowSpacing
		or templates:GetAttribute("InnerWallThickness") ~= innerWallThickness
		or templates:GetAttribute("PlotWidth") ~= plotWidth
		or templates:GetAttribute("PlotDepth") ~= plotDepth then
		templates:ClearAllChildren()
		templates:SetAttribute("TemplateVersion", 3)
		templates:SetAttribute("PlotCount", plotCount)
		templates:SetAttribute("CentralGapWidth", centralGapWidth)
		templates:SetAttribute("RowSpacing", rowSpacing)
		templates:SetAttribute("InnerWallThickness", innerWallThickness)
		templates:SetAttribute("PlotWidth", plotWidth)
		templates:SetAttribute("PlotDepth", plotDepth)
	end
	local templateName = plotModel.Name .. "_Wall" .. spaceNumber
	if not templates:FindFirstChild(templateName) then
		local template = spaceModel:Clone()
		for _, descendant in ipairs(template:GetDescendants()) do
			if descendant.Name == "SpaceInteraction" or descendant.Name == "SpaceInteractionPrompt"
				or descendant.Name == "SpaceInteractionPromptAnchor" or descendant.Name == "WallNameLabel" then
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
					local claimAnchor = restoredWall:FindFirstChild("SpaceClaimAnchor", true)
					if claimAnchor and claimAnchor:IsA("BasePart") then
						addSpaceClaimSign(restoredWall, wallNumber, claimAnchor, plotModel)
					end
				end
			end
		end)
	end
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
		Size = Vector3.new(0.54, 1.85, 0.54),
		Position = origin + Vector3.new(x, 0.925, mailboxZ),
		Color = darkMetal,
		Material = Enum.Material.Metal,
	}, mailbox)
	makePart({
		Name = "MailboxFoot",
		Size = Vector3.new(0.9, 0.18, 0.9),
		Position = origin + Vector3.new(x, 0.09, mailboxZ),
		Color = darkMetal,
		Material = Enum.Material.Metal,
	}, mailbox)
	makePart({
		Name = "MailboxBody",
		Size = Vector3.new(1.56, 2.1, 2.0),
		Position = origin + Vector3.new(x, 2.7, mailboxZ),
		Color = red,
		Material = Enum.Material.Metal,
	}, mailbox)
	makePart({
		Name = "MailboxCap",
		Size = Vector3.new(1.65, 0.25, 2.1),
		Position = origin + Vector3.new(x, 3.875, mailboxZ),
		Color = redTop,
		Material = Enum.Material.Metal,
	}, mailbox)

	local frontX = x - xSign * 0.81
	makePart({
		Name = "MailboxSlotTrim",
		Size = Vector3.new(0.06, 0.42, 1.44),
		Position = origin + Vector3.new(frontX, 3.25, mailboxZ),
		Color = Color3.fromRGB(205, 207, 202),
		Material = Enum.Material.Metal,
	}, mailbox)
	makePart({
		Name = "MailboxSlot",
		Size = Vector3.new(0.075, 0.09, 1.2),
		Position = origin + Vector3.new(frontX - xSign * 0.04, 3.26, mailboxZ),
		Color = darkMetal,
		Material = Enum.Material.Metal,
	}, mailbox)
	local labelFace = makePart({
		Name = "MailboxPostLabel",
		Size = Vector3.new(0.05, 0.9, 1.375),
		Position = origin + Vector3.new(frontX - xSign * 0.04, 2.25, mailboxZ),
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

local function makeStoreStatusSign(plotModel, xSign, doorCenterZ, number)
	local x = xSign * (laneWidth / 2 + sidewalkWidth / 2)
	local mailboxZ = doorCenterZ - xSign * 5.2
	local signZ = mailboxZ + xSign * 2.6
	local signModel = Instance.new("Model")
	signModel.Name = "StoreStatusSign" .. number
	signModel.Parent = plotModel

	local function makeDisplay(board, face)
		local display = Instance.new("SurfaceGui")
		display.Name = "StoreStatusDisplay"
		display.Face = face
		display.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		display.PixelsPerStud = 100
		display.Parent = board

		local panel = Instance.new("Frame")
		panel.Name = "SignPanel"
		panel.Position = UDim2.fromScale(0.06, 0.04)
		panel.Size = UDim2.fromScale(0.88, 0.92)
		panel.BackgroundColor3 = Color3.fromRGB(83, 40, 27)
		panel.BorderSizePixel = 0
		panel.Parent = display

		local title = Instance.new("TextLabel")
		title.Name = "StoreName"
		title.Position = UDim2.fromScale(0.04, 0.035)
		title.Size = UDim2.fromScale(0.92, 0.25)
		title.TextWrapped = true
		title.BackgroundTransparency = 1
		title.Font = Enum.Font.GothamBold
		title.Text = "BOOKSHOP"
		title.TextColor3 = Color3.fromRGB(255, 239, 218)
		title.TextScaled = true
		title.Parent = panel

		local portrait = Instance.new("ImageLabel")
		portrait.Name = "OwnerPortrait"
		portrait.AnchorPoint = Vector2.new(0.5, 0.5)
		portrait.Position = UDim2.fromScale(0.5, 0.5)
		portrait.Size = UDim2.fromScale(0.56, 0.36)
		portrait.BackgroundColor3 = title.TextColor3
		portrait.Parent = panel
		Instance.new("UICorner", portrait).CornerRadius = UDim.new(1, 0)
		Instance.new("UIAspectRatioConstraint", portrait)

		local status = Instance.new("TextLabel")
		status.Name = "StoreStatus"
		status.Position = UDim2.fromScale(0.08, 0.72)
		status.Size = UDim2.fromScale(0.84, 0.23)
		status.BackgroundTransparency = 1
		status.Font = Enum.Font.GothamBold
		status.TextScaled = true
		status.Parent = panel
		return status
	end

	local frontFace = if xSign == 1 then Enum.NormalId.Left else Enum.NormalId.Right
	local backFace = if xSign == 1 then Enum.NormalId.Right else Enum.NormalId.Left
	local frontBoard = makePart({
		Name = "StoreStatusFrontBoard",
		Size = Vector3.new(0.18, 3.6, 2.4),
		CFrame = CFrame.new(origin + Vector3.new(x - xSign * 0.37, 1.8, signZ))
			* CFrame.Angles(0, 0, math.rad(-12 * xSign)),
		Color = Color3.fromRGB(28, 31, 35),
		Material = Enum.Material.Metal,
		CanCollide = true,
		CanTouch = false,
		CanQuery = false,
	}, signModel)
	local backBoard = makePart({
		Name = "StoreStatusBackBoard",
		Size = Vector3.new(0.18, 3.6, 2.4),
		CFrame = CFrame.new(origin + Vector3.new(x + xSign * 0.37, 1.8, signZ))
			* CFrame.Angles(0, 0, math.rad(12 * xSign)),
		Color = Color3.fromRGB(28, 31, 35),
		Material = Enum.Material.Metal,
		CanCollide = true,
		CanTouch = false,
		CanQuery = false,
	}, signModel)
	local frontStatus = makeDisplay(frontBoard, frontFace)
	local backStatus = makeDisplay(backBoard, backFace)

	for _, zOffset in ipairs({-1, 1}) do
		makePart({
			Name = "AFrameFoot",
			Size = Vector3.new(1.55, 0.12, 0.16),
			Position = origin + Vector3.new(x, roadTopOffset + sidewalkHeight + 0.06, signZ + zOffset),
			Color = Color3.fromRGB(28, 31, 35),
			Material = Enum.Material.Metal,
			CanCollide = true,
			CanTouch = false,
			CanQuery = false,
		}, signModel)
	end

	local function refresh()
		local owner = tonumber(plotModel:GetAttribute("OwnerUserId")) or 0
		local claimed = owner ~= 0
		local open = claimed and plotModel:GetAttribute("ShopOpen") == true
		for _, status in ipairs({frontStatus, backStatus}) do
			local panel = status.Parent
			panel.StoreName.Text = claimed and plotModel:GetAttribute("BookstoreName") or "BOOKSHOP"
			panel.OwnerPortrait.Visible = claimed
			panel.OwnerPortrait.Image = claimed and ("rbxthumb://type=AvatarHeadShot&id=%d&w=150&h=150"):format(owner) or ""
			status.Text = open and "OPEN" or "CLOSED"
			status.TextColor3 = open and Color3.fromRGB(91, 231, 129) or Color3.fromRGB(255, 100, 110)
		end
	end
	plotModel:GetAttributeChangedSignal("ShopOpen"):Connect(refresh)
	plotModel:GetAttributeChangedSignal("BookstoreName"):Connect(refresh)
	plotModel:GetAttributeChangedSignal("OwnerUserId"):Connect(refresh)
	refresh()
	frontBoard:AddTag("BookstoreEditBoard")
end

	local function removedSideGate()
	local doorModel = Instance.new("Model")
	doorModel.Name = "InteractivePlotSideGate"
	doorModel:SetAttribute("Threshold", origin + Vector3.new(doorCenterX, 0, sideWallZ))
	doorModel:SetAttribute("ExitPosition", origin + Vector3.new(doorCenterX, roadTopOffset, sideWallZ - xSign * 4))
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
	}, plotModel)
	makePart({
		Name = "PlotSideGatePost",
		Size = Vector3.new(sideGatePostWidth, lowWallHeight, sideGateDepth),
		Position = origin + Vector3.new(outerPostX, lowWallHeight / 2, sideWallZ),
		Color = frameColor,
		Material = Enum.Material.Wood,
	}, plotModel)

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
		doorModel:SetAttribute("Open", isOpen)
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
	local function setSideGateOpen(shouldOpen)
		if isAnimating or not isSideGateUnlocked() then
			return false
		end
		if isOpen == shouldOpen then
			return true
		end
		isAnimating = true
		isOpen = shouldOpen
		doorModel:SetAttribute("Open", isOpen)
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
		return true
	end
	local openForCustomer = Instance.new("BindableFunction")
	openForCustomer.Name = "OpenForCustomer"
	openForCustomer.OnInvoke = function()
		return setSideGateOpen(true)
	end
	openForCustomer.Parent = doorModel
	local closeForCustomer = Instance.new("BindableFunction")
	closeForCustomer.Name = "CloseForCustomer"
	closeForCustomer.OnInvoke = function()
		return setSideGateOpen(false)
	end
	closeForCustomer.Parent = doorModel
	prompt.Triggered:Connect(function(player)
		if isAnimating or doorModel:GetAttribute("CustomerUsingDoor") then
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
		setSideGateOpen(not isOpen)
	end)
	return doorModel
end

-- Three plots on each side of the central road.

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
	billboard.MaxDistance = 200
	billboard.Enabled = true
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

local function makeVacantOne(center)
	local lot = Instance.new("Model")
	lot.Name = "Land1Vacant1"
	local side = plotDepth / 2
	local pathWidth = boundaryX - centralGapWidth / 2 - 2 * side
	makePart({
		Name = "GardenPath",
		Size = Vector3.new(pathWidth, 1, plotDepth),
		Position = center,
		Color = Color3.fromRGB(165, 150, 129),
		Material = Enum.Material.Pebble,
	}, lot)
	-- Vacant 1 is on the positive X side. Number inward from the road
	-- on the negative Z end, matching the adjacent shop grid convention.
	for index = 1, 4 do
		local square = Instance.new("Model")
		square.Name = "Square" .. index
		square:SetAttribute("SquareNumber", index)
		square.Parent = lot
		local x = if index % 2 == 1 then -1 else 1
		local z = if index <= 2 then -1 else 1
		local floor = makePart({
			Name = "SquareFloor",
			Size = Vector3.new(side, 1, side),
			Position = center + Vector3.new(x * (side + pathWidth) / 2, 0, z * side / 2),
			Color = if x == z then Color3.fromRGB(140, 166, 113) else Color3.fromRGB(128, 155, 102),
			Material = Enum.Material.Grass,
		}, square)
		if index == 1 then
			require(script.Parent:WaitForChild("CedarMachiya"))(floor)
		elseif index == 2 then
			require(script.Parent:WaitForChild("JapaneseHouse"))(floor)
		elseif index == 3 then
			require(script.Parent:WaitForChild("JapaneseTownhouse"))(floor)
		elseif index == 4 then
			require(script.Parent:WaitForChild("NorenHouse"))(floor)
		end
	end
	lot.Parent = map
end

local plotsBySide = {[-1] = {}, [1] = {}}
for zIndex, z in ipairs(plotZs) do
	-- Facing away from spawn, odd shops are on the left and even shops on the right.
	local plotNumber = #plotZs - zIndex + 1
	local shopSide = if plotNumber % 2 == 1 then -1 else 1
	for _, xSign in ipairs({1, -1}) do
		if xSign ~= shopSide then
			local center = origin + Vector3.new(xSign * (boundaryX + centralGapWidth / 2) / 2, -0.5, z)
			if plotNumber == 1 then
				makeVacantOne(center)
				continue
			end
			makePart({
				Name = "Land1Vacant" .. plotNumber,
				Size = Vector3.new(boundaryX - centralGapWidth / 2, 1, plotDepth),
				Position = center,
				Color = Color3.fromRGB(140, 166, 113),
				Material = Enum.Material.Grass,
			})
			continue
		end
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
		plotModel:SetAttribute("PlotOuterWallX", xSign * boundaryX)
		plotModel:SetAttribute("Land1SpaceProgress", 0)
		plotModel:SetAttribute("ShopOpen", false)
		plotModel.Parent = map
		plotsBySide[xSign][z] = plotModel

		local buildGrid = Instance.new("Folder")
		buildGrid.Name = "PlotBuildGrid"
		buildGrid.Parent = plotModel
		local gridSpacing = 2
		local gridThickness = 0.035
		local gridY = 0.03
		local gridMinX = if xSign < 0 then -boundaryX else plotX - plotWidth / 2
		local gridMaxX = if xSign > 0 then boundaryX else -plotX + plotWidth / 2
		local gridMinZ = z - plotDepth / 2 - outerWallBuildGridWidth
		local gridMaxZ = z + plotDepth / 2 + outerWallBuildGridWidth
		local gridWidth = gridMaxX - gridMinX
		local gridDepth = gridMaxZ - gridMinZ
		for gridX = gridMinX, gridMaxX + 0.001, gridSpacing do
			makePart({
				Name = "BuildGridLine",
				Size = Vector3.new(gridThickness, 0.02, gridDepth),
				Position = origin + Vector3.new(gridX - origin.X, gridY - origin.Y, (gridMinZ + gridMaxZ) / 2 - origin.Z),
				Color = Color3.fromRGB(255, 255, 255),
				Material = Enum.Material.SmoothPlastic,
				Transparency = 0.35,
				CanCollide = false,
				CanTouch = false,
				CanQuery = false,
			}, buildGrid)
		end
		for gridZ = gridMinZ, gridMaxZ + 0.001, gridSpacing do
			makePart({
				Name = "BuildGridLine",
				Size = Vector3.new(gridWidth, 0.02, gridThickness),
				Position = origin + Vector3.new((gridMinX + gridMaxX) / 2 - origin.X, gridY - origin.Y, gridZ - origin.Z),
				Color = Color3.fromRGB(255, 255, 255),
				Material = Enum.Material.SmoothPlastic,
				Transparency = 0.35,
				CanCollide = false,
				CanTouch = false,
				CanQuery = false,
			}, buildGrid)
		end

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
			local squareLocalX = (squarePosition[1] - xSign * plotX) * xSign
			local squareLocalZ = squarePosition[2] - z
			local outerZSign = if squareLocalZ >= 0 then 1 else -1
			local roomXSign = if squareLocalX >= 0 then 1 else -1
			local square = Instance.new("Model")
			square.Name = "Square" .. squareNumber
			square:SetAttribute("SquareNumber", squareNumber)
			square.Parent = plotModel
			local floor = makePart({
				Name = "SquareFloor",
				Size = Vector3.new(
					halfPlotWidth + outerWallBuildGridWidth,
					1,
					halfPlotDepth + outerWallBuildGridWidth
				),
				Position = origin + Vector3.new(
					squarePosition[1] + xSign * outerWallBuildGridWidth / 2,
					-0.5,
					squarePosition[2] + outerZSign * outerWallBuildGridWidth / 2
				),
				Color = plotColor,
				Material = Enum.Material.Concrete,
				Transparency = 0,
				CanCollide = true,
			}, square)
			floor:SetAttribute("BaseBuildFloorSize", Vector3.new(
				halfPlotWidth,
				0,
				halfPlotDepth
			))
			floor:SetAttribute("BaseBuildFloorPosition", Vector3.new(
				origin.X + squarePosition[1],
				0,
				origin.Z + squarePosition[2]
			))

		end
		makePlotFloatingLabel(plotNumber, xSign * plotX, z)

		-- Center the thin dividers on the grid intersection so all rooms stay equal.
		local entranceSideZSign = -xSign
		for _, zSign in ipairs({-1, 1}) do
			local wallNumber = zSign == entranceSideZSign and 2 or 3
			local wall = Instance.new("Model")
			wall.Name = "Wall" .. wallNumber
			wall.Parent = plotModel
			local targetSquare = wallNumber == 2 and squarePositions[2] or squarePositions[4]
			local claimAnchor = makePart({
				Name = "SpaceClaimAnchor",
				Size = Vector3.new(0.1, 0.1, 0.1),
				Position = origin + Vector3.new(targetSquare[1], 2.25, targetSquare[2]),
				Transparency = 1,
				CanCollide = false,
				CanTouch = false,
				CanQuery = false,
			}, wall)
			addSpaceClaimSign(wall, wallNumber, claimAnchor, plotModel)
		end
		for _, xOffsetSign in ipairs({-1, 1}) do
			local wall = Instance.new("Model")
			wall.Parent = plotModel
			local wallNumber = xOffsetSign == -1 and 1 or 4
			local targetSquare = wallNumber == 1 and squarePositions[3] or squarePositions[1]
			local claimAnchor = makePart({
				Name = "SpaceClaimAnchor",
				Size = Vector3.new(0.1, 0.1, 0.1),
				Position = origin + Vector3.new(targetSquare[1], 2.25, targetSquare[2]),
				Transparency = 1,
				CanCollide = false,
				CanTouch = false,
				CanQuery = false,
			}, wall)
			addSpaceClaimSign(wall, wallNumber, claimAnchor, plotModel)
		end

		for _, sideSign in ipairs({-1, 1}) do
			-- Skip the plot's outer x edge because the tall perimeter wall is there.
			if sideSign ~= xSign then
				local doorCenterZ = z - xSign * (plotDepth / 2 - gateWidth / 2 - 4)
				local mailbox = makePlotMailbox(xSign, doorCenterZ, plotNumber)
				mailbox:SetAttribute("PlotNumber", plotNumber)
				mailbox.Parent = plotModel
				makeStoreStatusSign(plotModel, xSign, doorCenterZ, plotNumber)
			end
		end
		for _, sideSign in ipairs({-1, 1}) do
			local sideWallZ = z + sideSign * (plotDepth / 2 + lowWallThickness / 2)
			if sideSign == -xSign then
				rearGateModel = Instance.new("Model")
				rearGateModel.Name = "RearGateAndWall"
				rearGateModel.Parent = plotModel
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
local roadLength = plotDepth * plotCount + roadWidth * (plotCount - 1)
local tunnelApproachLength = roadWidth
local mainRoadLength = roadLength + tunnelApproachLength * 2
local tunnelLength = 20
local spawnTunnelLength = 40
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
	glow.Range = lightRange or 30
	glow.Shadows = lightShadows ~= false
	glow.Parent = bulb

	-- Two stepped eaves and a raised cap give the lantern a Japanese roof silhouette.
	lightPart("LowerRoofEave", Vector3.new(2.5, 0.25, 2.5), 0, 8.525, 0, darkStone, Enum.Material.Slate)
	lightPart("UpperRoof", Vector3.new(1.8, 0.25, 1.8), 0, 8.775, 0, darkStone, Enum.Material.Slate)
	lightPart("RoofCap", Vector3.new(0.5, 0.35, 0.5), 0, 9.075, 0, darkStone, Enum.Material.Slate)
end

-- Place one lantern near the road-facing right corner of every plot.
local makePlotTrashCan = require(script.Parent.PlotTrashCan)
local streetLightNumber = 0
for _, xSign in ipairs({-1, 1}) do
	for _, z in ipairs(plotZs) do
		if not plotsBySide[xSign][z] then continue end
		streetLightNumber += 1
		local rightCornerZ = z + xSign * (plotDepth / 2 - 1.5)
		makeStreetLight(xSign, rightCornerZ, streetLightNumber)
		local binX = xSign * (laneWidth / 2 + sidewalkWidth / 2 + 0.7)
		local binBase = origin + Vector3.new(binX, roadTopOffset + sidewalkHeight, rightCornerZ - xSign * 1.8)
		local bin = Instance.new("ObjectValue")
		bin.Name = "TrashCan"
		bin.Value = makePlotTrashCan(makePart, map, binBase, streetLightNumber)
		bin.Parent = plotsBySide[xSign][z]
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
		makeStreetLight(-1, entranceLightZ, streetLightNumber + 1, -lightX, nil, 30, 2, false)
		makeStreetLight(1, endLightZ, streetLightNumber + 2, lightX, nil, 30, 2, false)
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
local endStreetLength = boundaryX - endStreetStartX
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
for row = 1, plotCount - 1 do
	local z = (plotZs[row] + plotZs[row + 1]) / 2
	for _, xSign in ipairs({-1, 1}) do
		makePart({
			Name = "StreetRoad",
			Size = Vector3.new(endStreetLength, 0.3, roadWidth),
			Position = origin + Vector3.new(xSign * (endStreetStartX + endStreetLength / 2), -0.35, z),
			Color = roadColor,
			Material = Enum.Material.Cobblestone,
		})
	end
end

map:SetAttribute("Land1Ready", true)
print(plotCount .. " shops and " .. plotCount .. " vacant lots generated along the main road.")
