local Workspace = game:GetService("Workspace")
local TweenService = game:GetService("TweenService")

local mapName = "Land2Layout"
local oldMap = Workspace:FindFirstChild(mapName)
if oldMap then
	oldMap:Destroy()
end

local map = Instance.new("Folder")
map.Name = mapName
map:SetAttribute("Land2Ready", false)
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

local spawnLoc
local land1Origin
repeat
	spawnLoc = Workspace:FindFirstChildOfClass("SpawnLocation")
	land1Origin = spawnLoc and spawnLoc:GetAttribute("LandLayoutOrigin")
	if typeof(land1Origin) ~= "Vector3" then
		task.wait()
	end
until typeof(land1Origin) == "Vector3"

-- Keep Land2 separated from Land1, with a clear gap beyond both tunnel ends.
local land2OffsetZ = -(2 * ((60 * 3 + 15 * 2) / 2 + 15) + 2 * 20 + 200)
local origin = land1Origin + Vector3.new(0, 0, land2OffsetZ)
map:SetAttribute("LandOrigin", origin)

local plotWidth = 45
local plotRoadExtension = 5
local plotDepth = 60
local roadWidth = 15
local mainRoadWidth = 30
local centralGapWidth = mainRoadWidth - plotRoadExtension * 2
local rowSpacing = plotDepth + roadWidth
local plotX = mainRoadWidth / 2 + plotWidth / 2 - plotRoadExtension
local plotZs = {-rowSpacing, 0, rowSpacing}
map:SetAttribute("Plot1Center", origin + Vector3.new(plotX, 0, plotZs[3]))
local plotColor = Color3.fromRGB(190, 185, 170)
local plotWallColor = Color3.fromRGB(155, 157, 158)
local plotWallJointColor = Color3.fromRGB(125, 126, 122)
local roadColor = Color3.fromRGB(125, 125, 130)
local asphaltColor = Color3.fromRGB(72, 74, 72)
local sidewalkColor = Color3.fromRGB(158, 137, 130)
local edgeLineColor = Color3.fromRGB(190, 145, 25)
local roadTopOffset = -0.2
local roadThickness = 0.3
local laneWidth = 20
local edgeLineWidth = 0.5
local sidewalkWidth = (centralGapWidth - laneWidth) / 2
local sidewalkHeight = 0.2
local lowWallHeight = 6.5
local lowWallThickness = 0.6
local lowWallCourseCount = 6
local lowWallJointHeight = 0.1
local lowWallCourseHeight = (lowWallHeight - (lowWallCourseCount - 1) * lowWallJointHeight) / lowWallCourseCount
local gateWidth = 4
local gateHeight = 6
local gatePostWidth = 0.75
local sideGateWidth = 4.5
local sideGateHeight = 5.6
local sideGatePostWidth = 0.65

local function makePlotLowWall(size, x, z)
	local yOffset = 0
	for course = 1, lowWallCourseCount do
		makePart({
			Name = "PlotLowWallCourse",
			Size = Vector3.new(size.X, lowWallCourseHeight, size.Z),
			Position = origin + Vector3.new(x, yOffset + lowWallCourseHeight / 2, z),
			Color = plotWallColor,
			Material = Enum.Material.Concrete,
		})
		yOffset += lowWallCourseHeight

		if course < lowWallCourseCount then
			makePart({
				Name = "PlotLowWallJoint",
				Size = Vector3.new(size.X, lowWallJointHeight, size.Z),
				Position = origin + Vector3.new(x, yOffset + lowWallJointHeight / 2, z),
				Color = plotWallJointColor,
				Material = Enum.Material.Concrete,
			})
			yOffset += lowWallJointHeight
		end
	end
end

local function makeInteractivePlotDoor(xSign, z, frontWallX, doorCenterZ)
	local doorModel = Instance.new("Model")
	doorModel.Name = "InteractivePlotGate"
	doorModel.Parent = map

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
	})
	local rightPost = makePart({
		Name = "PlotGatePost",
		Size = Vector3.new(1, gateHeight, gatePostWidth),
		Position = origin + Vector3.new(frontWallX, gateHeight / 2, rightPostZ),
		Color = doorFrameColor,
		Material = Enum.Material.Wood,
	})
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
	prompt.Triggered:Connect(function()
		if isAnimating then
			return
		end
		isAnimating = true
		isOpen = not isOpen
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
end

local function makeInteractiveNarrowSideGate(xSign, z, sideWallZ, doorCenterX)
	local doorModel = Instance.new("Model")
	doorModel.Name = "InteractivePlotSideGate"
	doorModel.Parent = map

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
		Size = Vector3.new(sideGatePostWidth, lowWallHeight, lowWallThickness),
		Position = origin + Vector3.new(innerPostX, lowWallHeight / 2, sideWallZ),
		Color = frameColor,
		Material = Enum.Material.Wood,
	})
	makePart({
		Name = "PlotSideGatePost",
		Size = Vector3.new(sideGatePostWidth, lowWallHeight, lowWallThickness),
		Position = origin + Vector3.new(outerPostX, lowWallHeight / 2, sideWallZ),
		Color = frameColor,
		Material = Enum.Material.Wood,
	})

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
	prompt.Triggered:Connect(function()
		if isAnimating then
			return
		end
		isAnimating = true
		isOpen = not isOpen
		prompt.Enabled = false
		local targetPivot = isOpen and openPivot or closedPivot
		local tween = TweenService:Create(pivotValue, TweenInfo.new(0.4, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {Value = targetPivot})
		tween.Completed:Connect(function()
			isAnimating = false
			prompt.ActionText = isOpen and "Close" or "Open"
			prompt.Enabled = true
		end)
		tween:Play()
	end)
end

-- Three plots on each side of the central road.
local mailboxNumber = 0
local function makePlotFloatingLabel(number, x, z)
	local anchor = makePart({
		Name = "PlotLabelAnchor" .. number,
		Size = Vector3.new(0.2, 0.2, 0.2),
		Position = origin + Vector3.new(x, number == 1 and 18 or 10, z),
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
	label.Font = Enum.Font.SourceSansBold
	label.Parent = billboard
end

for zIndex, z in ipairs(plotZs) do
	for _, xSign in ipairs({1, -1}) do
		local plotNumber = (3 - zIndex) * 2 + (xSign == 1 and 1 or 2)
		makePart({
			Name = "Plot",
			Size = Vector3.new(plotWidth, 1, plotDepth),
			Position = origin + Vector3.new(xSign * plotX, -0.5, z),
			Color = plotNumber == 1 and Color3.fromRGB(128, 128, 128) or plotColor,
			Material = Enum.Material.Concrete,
		})
		makePlotFloatingLabel(plotNumber, xSign * plotX, z)

		for _, sideSign in ipairs({-1, 1}) do
			-- Skip the plot's outer x edge because the tall perimeter wall is there.
			if sideSign ~= xSign then
				local doorCenterZ = z - xSign * (plotDepth / 2 - gateWidth / 2 - 4)
				mailboxNumber += 1
				makePlotMailbox(xSign, doorCenterZ, mailboxNumber)
			end
		end
		for _, sideSign in ipairs({-1, 1}) do
			local sideWallZ = z + sideSign * (plotDepth / 2 - lowWallThickness / 2)
			if sideSign == -xSign then
				local wallStart = plotX + lowWallThickness / 2 - (plotWidth - lowWallThickness) / 2
				local wallEnd = plotX + lowWallThickness / 2 + (plotWidth - lowWallThickness) / 2
				local gateCenter = plotX + plotWidth / 2 - sideGateWidth / 2 - 3
				local gateGapHalf = sideGateWidth / 2 + sideGatePostWidth
				local beforeGateLength = gateCenter - gateGapHalf - wallStart
				local afterGateLength = wallEnd - (gateCenter + gateGapHalf)
				if beforeGateLength > 0 then
					makePlotLowWall(Vector3.new(beforeGateLength, 0, lowWallThickness),
						xSign * (wallStart + gateCenter - gateGapHalf) / 2, sideWallZ)
				end
				if afterGateLength > 0 then
					makePlotLowWall(Vector3.new(afterGateLength, 0, lowWallThickness),
						xSign * (gateCenter + gateGapHalf + wallEnd) / 2, sideWallZ)
				end
				makeInteractiveNarrowSideGate(xSign, z, sideWallZ, xSign * gateCenter)
			else
				makePlotLowWall(Vector3.new(plotWidth - lowWallThickness, 0, lowWallThickness),
					xSign * (plotX + lowWallThickness / 2), sideWallZ)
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

local function makeStreetLight(sideSign, z, number, xOverride, baseHeightOffset)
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
	glow.Brightness = 2
	glow.Range = 10
	glow.Shadows = true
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

-- Short dead-end tunnels continue from both ends of the central road.
local tunnelLength = 20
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

local function makeTownTunnelLabel(z)
	local anchor = makePart({
		Name = "TownTunnelLabelAnchor",
		Size = Vector3.new(0.2, 0.2, 0.2),
		Position = origin + Vector3.new(0, tunnelHeight + 3, z),
		Transparency = 1,
		CanCollide = false,
		CanTouch = false,
		CanQuery = false,
	})

	local billboard = Instance.new("BillboardGui")
	billboard.Name = "TownTunnelFloatingLabel"
	billboard.Adornee = anchor
	billboard.Size = UDim2.fromOffset(260, 64)
	billboard.AlwaysOnTop = true
	billboard.MaxDistance = 400
	billboard.Parent = anchor

	local label = Instance.new("TextLabel")
	label.Name = "TownName"
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.BorderSizePixel = 0
	label.Text = "Town 街"
	label.TextColor3 = Color3.fromRGB(255, 238, 190)
	label.TextStrokeColor3 = Color3.fromRGB(45, 43, 42)
	label.TextStrokeTransparency = 0.1
	label.TextScaled = true
	label.Font = Enum.Font.SourceSansBold
	label.Parent = billboard
end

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
	Name = "Land2Zone",
	Size = Vector3.new(boundaryX * 2, 1, boundaryZ * 2 + tunnelLength * 2),
	Position = origin,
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
	local tunnelCenterZ = endSign * (tunnelStartZ + tunnelLength / 2)
	local tunnelShellLength = tunnelLength - tunnelThickness
	local tunnelShellCenterZ = endSign * (tunnelStartZ + tunnelShellLength / 2)
	local entranceZ = endSign * (tunnelStartZ - 0.75)
	if endSign == 1 then
		makeTownTunnelLabel(entranceZ)
	end

	makePart({
		Name = "TunnelFloor",
		Size = Vector3.new(laneWidth, roadThickness, tunnelLength),
		Position = origin + Vector3.new(0, roadTopOffset - roadThickness / 2, tunnelCenterZ),
		Color = asphaltColor,
		Material = Enum.Material.Asphalt,
	})
	makePart({
		Name = "TunnelFoundation",
		Size = Vector3.new(tunnelWidth, roadThickness, tunnelLength),
		Position = origin + Vector3.new(0, roadTopOffset - roadThickness * 1.5, tunnelCenterZ),
		Color = Color3.fromRGB(65, 67, 71),
		Material = Enum.Material.Concrete,
	})
	makeRoadEdges(tunnelShellLength, tunnelShellCenterZ, "Tunnel")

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

	makePart({
		Name = "TunnelEndWall",
		Size = Vector3.new(tunnelWidth, tunnelHeight - roadTopOffset, tunnelThickness),
		Position = origin + Vector3.new(0, (tunnelHeight + roadTopOffset) / 2, endSign * (tunnelStartZ + tunnelLength - tunnelThickness / 2)),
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

map:SetAttribute("Land2Ready", true)
print("Land2 plots and intersecting streets generated beside Land1.")
