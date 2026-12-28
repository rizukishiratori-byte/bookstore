local Workspace = game:GetService("Workspace")
local Players = game:GetService("Players")
local UserService = game:GetService("UserService")
local TweenService = game:GetService("TweenService")
local MarketplaceService = game:GetService("MarketplaceService")
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DONATION_PRODUCT_ID = 3740955267
local donationPlayerStore = DataStoreService:GetDataStore("DonationPlayerTotals_v1")
local donationRankingStore = DataStoreService:GetOrderedDataStore("DonationTotals_v1")
local donationMaintenanceStore = DataStoreService:GetDataStore("DonationMaintenance_v1")

local map
repeat
	map = Workspace:WaitForChild("LandLayout")
	while map.Parent == Workspace and map:GetAttribute("Land1Ready") ~= true do
		task.wait(0.1)
	end
	task.wait()
until map.Parent == Workspace
	and Workspace:FindFirstChild("LandLayout") == map
	and map:GetAttribute("Land1Ready") == true

local origin = map:GetAttribute("LandOrigin")
if typeof(origin) ~= "Vector3" then
	warn("Land1 is missing the origin needed for the donation plot.")
	return
end

local spawnTunnelFloor
for _, descendant in ipairs(map:GetDescendants()) do
	if descendant.Name == "TunnelFloor"
		and descendant:IsA("BasePart")
		and descendant.Position.Z > origin.Z then
		spawnTunnelFloor = descendant
		break
	end
end
if not spawnTunnelFloor then
	warn("Could not find the spawn tunnel floor for the donation plot.")
	return
end

local oldDonationPlot = map:FindFirstChild("DonationPlot")
if oldDonationPlot then
	spawnTunnelFloor.Parent = map
	oldDonationPlot:Destroy()
end

local plot = Instance.new("Model")
plot.Name = "DonationPlot"
plot:SetAttribute("IsDonationPlot", true)
plot:SetAttribute("PlotCenterX", spawnTunnelFloor.Position.X)
plot:SetAttribute("PlotCenterZ", spawnTunnelFloor.Position.Z)
plot:SetAttribute("PlotWidth", spawnTunnelFloor.Size.X)
plot:SetAttribute("PlotDepth", spawnTunnelFloor.Size.Z)
plot:SetAttribute("PlotSize", spawnTunnelFloor.Size.X)
plot.Parent = map
spawnTunnelFloor.Parent = plot

local floorTopY = spawnTunnelFloor.Position.Y + spawnTunnelFloor.Size.Y / 2
local halfWidth = spawnTunnelFloor.Size.X / 2
local halfDepth = spawnTunnelFloor.Size.Z / 2
local borderThickness = 0.35
local borderHeight = 0.08
local borderColor = Color3.fromRGB(255, 190, 60)
local borderY = floorTopY + borderHeight / 2 + 0.02

local donationArea = Instance.new("Folder")
donationArea.Name = "DonationArea"
donationArea:SetAttribute("AreaType", "Donations")
donationArea:SetAttribute("AreaWidth", spawnTunnelFloor.Size.X)
donationArea:SetAttribute("AreaDepth", spawnTunnelFloor.Size.Z)
donationArea.Parent = plot

local function makeBorder(name, size, position)
	local border = Instance.new("Part")
	border.Name = name
	border.Size = size
	border.Position = position
	border.Anchored = true
	border.CanCollide = false
	border.CanTouch = false
	border.CanQuery = false
	border.Color = borderColor
	border.Material = Enum.Material.Neon
	border.Parent = donationArea
	return border
end

makeBorder(
	"DonationBorderLeft",
	Vector3.new(borderThickness, borderHeight, spawnTunnelFloor.Size.Z),
	spawnTunnelFloor.Position + Vector3.new(-halfWidth + borderThickness / 2, borderY - spawnTunnelFloor.Position.Y, 0)
)
makeBorder(
	"DonationBorderRight",
	Vector3.new(borderThickness, borderHeight, spawnTunnelFloor.Size.Z),
	spawnTunnelFloor.Position + Vector3.new(halfWidth - borderThickness / 2, borderY - spawnTunnelFloor.Position.Y, 0)
)
makeBorder(
	"DonationBorderEntrance",
	Vector3.new(spawnTunnelFloor.Size.X, borderHeight, borderThickness),
	spawnTunnelFloor.Position + Vector3.new(0, borderY - spawnTunnelFloor.Position.Y, -halfDepth + borderThickness / 2)
)
makeBorder(
	"DonationBorderEnd",
	Vector3.new(spawnTunnelFloor.Size.X, borderHeight, borderThickness),
	spawnTunnelFloor.Position + Vector3.new(0, borderY - spawnTunnelFloor.Position.Y, halfDepth - 2 - borderThickness / 2)
)

local boardCFrame = CFrame.new(
	spawnTunnelFloor.Position.X + halfWidth - 3,
	floorTopY + 3.7,
	spawnTunnelFloor.Position.Z
) * CFrame.Angles(0, math.rad(90), 0)

local boardModel = Instance.new("Model")
boardModel.Name = "DonationsLeaderboard"
boardModel.Parent = plot

local function makeBoardPart(name, size, offset, color, material)
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = boardCFrame * CFrame.new(offset)
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.Color = color
	part.Material = material
	part.Parent = boardModel
	return part
end

local darkWood = Color3.fromRGB(63, 34, 31)
local warmWood = Color3.fromRGB(105, 58, 43)
local gold = Color3.fromRGB(229, 177, 91)
makeBoardPart("LeftPost", Vector3.new(0.42, 7.4, 0.5), Vector3.new(-3.82, 0, 0), darkWood, Enum.Material.WoodPlanks)
makeBoardPart("RightPost", Vector3.new(0.42, 7.4, 0.5), Vector3.new(3.82, 0, 0), darkWood, Enum.Material.WoodPlanks)
makeBoardPart("LeftStandFoot", Vector3.new(0.72, 0.12, 1.25), Vector3.new(-3.82, -3.64, 0), warmWood, Enum.Material.WoodPlanks)
makeBoardPart("RightStandFoot", Vector3.new(0.72, 0.12, 1.25), Vector3.new(3.82, -3.64, 0), warmWood, Enum.Material.WoodPlanks)
makeBoardPart("TopBeam", Vector3.new(8.35, 0.48, 0.58), Vector3.new(0, 3.55, 0), darkWood, Enum.Material.WoodPlanks)
makeBoardPart("BottomBeam", Vector3.new(7.95, 0.34, 0.52), Vector3.new(0, -3.5, 0), darkWood, Enum.Material.WoodPlanks)
makeBoardPart("TopAccent", Vector3.new(8.7, 0.12, 0.62), Vector3.new(0, 3.85, 0), gold, Enum.Material.Wood)
makeBoardPart("LeftAccent", Vector3.new(0.1, 6.6, 0.56), Vector3.new(-3.53, 0, 0), warmWood, Enum.Material.Wood)
makeBoardPart("RightAccent", Vector3.new(0.1, 6.6, 0.56), Vector3.new(3.53, 0, 0), warmWood, Enum.Material.Wood)

local boardPanel = makeBoardPart(
	"TransparentSignFace",
	Vector3.new(7.2, 6.4, 0.06),
	Vector3.new(0, 0, 0.03),
	Color3.new(1, 1, 1),
	Enum.Material.SmoothPlastic
)
boardPanel.Transparency = 1

local donationPromptEvent = ReplicatedStorage:FindFirstChild("DonationPromptRequest")
if not donationPromptEvent then
	donationPromptEvent = Instance.new("RemoteEvent")
	donationPromptEvent.Name = "DonationPromptRequest"
	donationPromptEvent.Parent = ReplicatedStorage
end

local nearestLightPosition
local nearestLightDistance = math.huge
for _, descendant in ipairs(map:GetDescendants()) do
	if descendant:IsA("PointLight") and descendant.Parent:IsA("BasePart") then
		local lightPosition = descendant.Parent.Position
		local offset = Vector2.new(
			lightPosition.X - boardCFrame.Position.X,
			lightPosition.Z - boardCFrame.Position.Z
		)
		if offset.Magnitude < nearestLightDistance then
			nearestLightDistance = offset.Magnitude
			nearestLightPosition = lightPosition
		end
	end
end
if not nearestLightPosition then
	warn("Could not find a light to position the tip jar between it and the leaderboard.")
	return
end

local tableCenter = Vector3.new(
	(boardCFrame.Position.X + nearestLightPosition.X) / 2,
	floorTopY,
	(boardCFrame.Position.Z + nearestLightPosition.Z) / 2
)
local tipTable = Instance.new("Model")
tipTable.Name = "TipJarTable"
tipTable.Parent = plot

local tableWood = Color3.fromRGB(78, 43, 37)
local tableTrim = Color3.fromRGB(200, 145, 69)
local function makeTablePart(name, size, position, color, material, parent)
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Position = position
	part.Anchored = true
	part.CanCollide = true
	part.CanTouch = false
	part.CanQuery = false
	part.Color = color
	part.Material = material
	part.Parent = parent
	return part
end

local tableLength = 5.5
local tableWidth = 2.4
local tableHeight = 2.15
local tableTop = makeTablePart(
	"TableTop",
	Vector3.new(tableWidth, 0.3, tableLength),
	tableCenter + Vector3.new(0, tableHeight - 0.15, 0),
	tableWood,
	Enum.Material.WoodPlanks,
	tipTable
)
for _, xOffset in ipairs({-0.9, 0.9}) do
	for _, zOffset in ipairs({-2.1, 2.1}) do
		makeTablePart(
			"TableLeg",
			Vector3.new(0.3, tableHeight - 0.3, 0.3),
			tableCenter + Vector3.new(xOffset, (tableHeight - 0.3) / 2, zOffset),
			tableWood,
			Enum.Material.WoodPlanks,
			tipTable
		)
	end
end

makeTablePart(
	"TableFrontTrim",
	Vector3.new(tableWidth + 0.04, 0.08, 0.08),
	tableTop.Position + Vector3.new(0, 0.06, -tableLength / 2),
	tableTrim,
	Enum.Material.Metal,
	tipTable
)

local jarModel = Instance.new("Model")
jarModel.Name = "TipJar"
jarModel.Parent = tipTable
local tableTopY = tableTop.Position.Y + tableTop.Size.Y / 2
local jarCenter = Vector3.new(tableCenter.X, tableTopY + 0.625, tableCenter.Z)
local jarBody = makeTablePart(
	"GlassBody",
	Vector3.new(1, 1.25, 1),
	jarCenter,
	Color3.fromRGB(147, 207, 188),
	Enum.Material.Glass,
	jarModel
)
jarBody.Transparency = 0.25
jarBody.CanCollide = false
jarBody.CanQuery = true

makeTablePart(
	"JarLid",
	Vector3.new(1.08, 0.14, 1.08),
	jarCenter + Vector3.new(0, 0.7, 0),
	tableTrim,
	Enum.Material.Metal,
	jarModel
).CanCollide = false

local coinSlot = makeTablePart(
	"CoinSlot",
	Vector3.new(0.36, 0.025, 0.08),
	jarCenter + Vector3.new(0, 0.78, 0),
	Color3.fromRGB(44, 32, 29),
	Enum.Material.SmoothPlastic,
	jarModel
)
coinSlot.CanCollide = false

local jarPrompt = Instance.new("ProximityPrompt")
jarPrompt.Name = "TipPrompt"
jarPrompt.ActionText = "Donate"
jarPrompt.ObjectText = "Help Us!"
jarPrompt.KeyboardKeyCode = Enum.KeyCode.E
jarPrompt.HoldDuration = 0
jarPrompt.MaxActivationDistance = 10
jarPrompt.RequiresLineOfSight = false
jarPrompt.Parent = jarBody
jarPrompt.Triggered:Connect(function(player)
	donationPromptEvent:FireClient(player)
end)

local boardGui = Instance.new("SurfaceGui")
boardGui.Name = "TopDonatorSurface"
boardGui.Face = Enum.NormalId.Front
boardGui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
boardGui.PixelsPerStud = 60
boardGui.LightInfluence = 0
boardGui.AlwaysOnTop = true
boardGui.Parent = boardPanel

local boardBackground = Instance.new("Frame")
boardBackground.Name = "BoardBackground"
boardBackground.Size = UDim2.fromScale(1, 1)
boardBackground.BackgroundTransparency = 1
boardBackground.BorderSizePixel = 0
boardBackground.Parent = boardGui

local boardPadding = Instance.new("UIPadding")
boardPadding.PaddingTop = UDim.new(0, 14)
boardPadding.PaddingBottom = UDim.new(0, 10)
boardPadding.PaddingLeft = UDim.new(0, 18)
boardPadding.PaddingRight = UDim.new(0, 18)
boardPadding.Parent = boardBackground

local boardTitle = Instance.new("TextLabel")
boardTitle.Name = "Title"
boardTitle.Size = UDim2.new(1, 0, 0, 60)
boardTitle.BackgroundTransparency = 1
boardTitle.Font = Enum.Font.GothamBold
boardTitle.Text = "DONATIONS LEADERBOARD"
boardTitle.TextColor3 = Color3.fromRGB(255, 226, 172)
boardTitle.TextScaled = true
boardTitle.TextWrapped = true
boardTitle.Parent = boardBackground

local japaneseTitle = Instance.new("TextLabel")
japaneseTitle.Name = "JapaneseTitle"
japaneseTitle.Position = UDim2.new(0, 0, 0, 60)
japaneseTitle.Size = UDim2.new(1, 0, 0, 36)
japaneseTitle.BackgroundTransparency = 1
japaneseTitle.Font = Enum.Font.GothamMedium
japaneseTitle.Text = "寄付ランキング"
japaneseTitle.TextColor3 = gold
japaneseTitle.TextScaled = true
japaneseTitle.Parent = boardBackground

local boardRule = Instance.new("Frame")
boardRule.Name = "TitleRule"
boardRule.Position = UDim2.new(0, 0, 0, 101)
boardRule.Size = UDim2.new(1, 0, 0, 2)
boardRule.BackgroundColor3 = gold
boardRule.BorderSizePixel = 0
boardRule.Parent = boardBackground

local leaderboardRows = {}
local leaderboardRankColors = {
	Color3.fromRGB(255, 204, 72), -- Gold
	Color3.fromRGB(211, 220, 232), -- Silver
	Color3.fromRGB(205, 127, 50), -- Bronze
}
local leaderboardFrame = Instance.new("Frame")
leaderboardFrame.Name = "LeaderboardRows"
leaderboardFrame.Position = UDim2.new(0, 0, 0, 139)
leaderboardFrame.Size = UDim2.new(1, 0, 1, -139)
leaderboardFrame.BackgroundTransparency = 1
leaderboardFrame.Parent = boardBackground

local columnHeaders = Instance.new("Frame")
columnHeaders.Name = "ColumnHeaders"
columnHeaders.Position = UDim2.new(0, 0, 0, 108)
columnHeaders.Size = UDim2.new(1, 0, 0, 24)
columnHeaders.BackgroundTransparency = 1
columnHeaders.Parent = boardBackground

local function makeColumnHeader(name, text, position, size, alignment)
	local header = Instance.new("TextLabel")
	header.Name = name
	header.Position = position
	header.Size = size
	header.BackgroundTransparency = 1
	header.Font = Enum.Font.GothamBold
	header.Text = text
	header.TextColor3 = gold
	header.TextScaled = true
	header.TextXAlignment = alignment
	header.Parent = columnHeaders
	return header
end

makeColumnHeader("NameHeader", "Name", UDim2.new(0, 72, 0, 0), UDim2.new(0, 100, 1, 0), Enum.TextXAlignment.Left)
makeColumnHeader("UsernameHeader", "User", UDim2.new(0, 176, 0, 0), UDim2.new(0, 126, 1, 0), Enum.TextXAlignment.Left)
makeColumnHeader("DonatedPriceHeader", "Price", UDim2.new(0, 306, 0, 0), UDim2.new(1, -306, 1, 0), Enum.TextXAlignment.Right)

local rowsLayout = Instance.new("UIListLayout")
rowsLayout.Padding = UDim.new(0, 5)
rowsLayout.SortOrder = Enum.SortOrder.LayoutOrder
rowsLayout.Parent = leaderboardFrame

for rank = 1, 5 do
	local row = Instance.new("Frame")
	row.Name = "DonorRow" .. rank
	row.Size = UDim2.new(1, 0, 0, 42)
	row.BackgroundTransparency = 1
	row.LayoutOrder = rank
	row.Visible = false
	row.Parent = leaderboardFrame

	local rankLabel = Instance.new("TextLabel")
	rankLabel.Name = "Rank"
	rankLabel.Size = UDim2.new(0, 30, 1, 0)
	rankLabel.BackgroundTransparency = 1
	rankLabel.Font = Enum.Font.GothamBlack
	rankLabel.TextColor3 = leaderboardRankColors[rank] or Color3.fromRGB(230, 222, 210)
	rankLabel.TextStrokeColor3 = Color3.fromRGB(52, 31, 29)
	rankLabel.TextStrokeTransparency = 0.25
	rankLabel.TextScaled = false
	rankLabel.TextSize = 22
	rankLabel.Parent = row
	local rankGlowColor = leaderboardRankColors[rank]
	if rankGlowColor then
		local glow = Instance.new("UIStroke")
		glow.Name = "RankGlow"
		glow.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
		glow.Color = rankGlowColor
		glow.Thickness = 2
		glow.Transparency = 0.15
		glow.Parent = rankLabel
		TweenService:Create(
			glow,
			TweenInfo.new(1.1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
			{Transparency = 0.7}
		):Play()
	end

	local avatar = Instance.new("ImageLabel")
	avatar.Name = "DonorAvatar"
	avatar.Position = UDim2.new(0, 34, 0, 5)
	avatar.Size = UDim2.fromOffset(32, 32)
	avatar.BackgroundColor3 = Color3.fromRGB(76, 54, 49)
	avatar.BorderSizePixel = 0
	avatar.ScaleType = Enum.ScaleType.Crop
	avatar.Parent = row
	local avatarCorner = Instance.new("UICorner")
	avatarCorner.CornerRadius = UDim.new(1, 0)
	avatarCorner.Parent = avatar

	local function makeRowTextLabel(name, position, size, color, alignment)
		local label = Instance.new("TextLabel")
		label.Name = name
		label.Position = position
		label.Size = size
		label.BackgroundTransparency = 1
		label.Font = Enum.Font.GothamMedium
		label.TextColor3 = color
		label.TextXAlignment = alignment
		label.TextScaled = true
		label.TextTruncate = Enum.TextTruncate.AtEnd
		label.Parent = row
		return label
	end

	local displayNameLabel = makeRowTextLabel(
		"DonorDisplayName",
		UDim2.new(0, 72, 0, 0),
		UDim2.new(0, 100, 1, 0),
		Color3.fromRGB(255, 239, 213),
		Enum.TextXAlignment.Left
	)
	local usernameLabel = makeRowTextLabel(
		"DonorUsername",
		UDim2.new(0, 176, 0, 0),
		UDim2.new(0, 126, 1, 0),
		Color3.fromRGB(218, 201, 187),
		Enum.TextXAlignment.Left
	)

	local amountLabel = Instance.new("TextLabel")
	amountLabel.Name = "Amount"
	amountLabel.Position = UDim2.new(0, 306, 0, 0)
	amountLabel.Size = UDim2.new(1, -306, 1, 0)
	amountLabel.BackgroundTransparency = 1
	amountLabel.Font = Enum.Font.GothamBold
	amountLabel.TextColor3 = Color3.fromRGB(255, 215, 135)
	amountLabel.TextXAlignment = Enum.TextXAlignment.Right
	amountLabel.TextScaled = true
	amountLabel.Parent = row
	row:SetAttribute("DonorUserId", 0)
	leaderboardRows[rank] = row
end

local emptyState = Instance.new("TextLabel")
emptyState.Name = "EmptyState"
emptyState.Position = UDim2.new(0, 0, 0, 139)
emptyState.Size = UDim2.new(1, 0, 1, -139)
emptyState.BackgroundTransparency = 1
emptyState.Font = Enum.Font.GothamMedium
emptyState.Text = "No donations yet"
emptyState.TextColor3 = Color3.fromRGB(255, 239, 213)
emptyState.TextSize = 22
emptyState.TextWrapped = true
emptyState.Parent = boardBackground

plot:SetAttribute("TopDonatorUserId", 0)

local stageWidth = 4.2
local stageDepth = 4.2
local podiumLayout = {
	{Rank = 2, OffsetZ = -5, Height = 1.2},
	{Rank = 1, OffsetZ = 0, Height = 2.4},
	{Rank = 3, OffsetZ = 5, Height = 0.8},
}
local podiumsByRank = {}
local podiumRowCenterZ = spawnTunnelFloor.Position.Z - 11.5
local function makeDonatorPodium(rank, offsetZ, height)
	local podiumCenter = Vector3.new(
		spawnTunnelFloor.Position.X + halfWidth - 3.06,
		floorTopY + height / 2,
		podiumRowCenterZ + offsetZ
	)
	local model = Instance.new("Model")
	model.Name = rank == 1 and "TopDonatorStage" or ("DonatorStage" .. rank)
	model:SetAttribute("DonatorRank", rank)
	model.Parent = plot
	local function makeStagePart(name, size, position, color, material)
		local part = Instance.new("Part")
		part.Name = name
		part.Size = size
		part.Position = position
		part.Anchored = true
		part.CanCollide = true
		part.CanTouch = false
		part.CanQuery = false
		part.Color = color
		part.Material = material
		part.Parent = model
		return part
	end

	local topY = floorTopY + height
	local base = makeStagePart("WoodenStage", Vector3.new(stageWidth, height, stageDepth), podiumCenter, darkWood, Enum.Material.WoodPlanks)
	makeStagePart("GoldStageTrimFront", Vector3.new(stageWidth + 0.18, 0.12, 0.12), Vector3.new(podiumCenter.X, topY + 0.06, podiumCenter.Z - stageDepth / 2), gold, Enum.Material.Metal)
	makeStagePart("GoldStageTrimBack", Vector3.new(stageWidth + 0.18, 0.12, 0.12), Vector3.new(podiumCenter.X, topY + 0.06, podiumCenter.Z + stageDepth / 2), gold, Enum.Material.Metal)
	makeStagePart("GoldStageTrimLeft", Vector3.new(0.12, 0.12, stageDepth), Vector3.new(podiumCenter.X - stageWidth / 2, topY + 0.06, podiumCenter.Z), gold, Enum.Material.Metal)
	makeStagePart("GoldStageTrimRight", Vector3.new(0.12, 0.12, stageDepth), Vector3.new(podiumCenter.X + stageWidth / 2, topY + 0.06, podiumCenter.Z), gold, Enum.Material.Metal)

	local numberSign = makeStagePart(
		"RankNumberSign",
		Vector3.new(2.4, 1.5, 0.12),
		Vector3.new(podiumCenter.X - stageWidth / 2 - 0.08, floorTopY + height / 2, podiumCenter.Z),
		darkWood,
		Enum.Material.WoodPlanks
	)
	numberSign.CFrame *= CFrame.Angles(0, math.rad(-90), 0)
	for _, face in ipairs({Enum.NormalId.Front, Enum.NormalId.Back}) do
		local signGui = Instance.new("SurfaceGui")
		signGui.Name = "RankNumberSurface"
		signGui.Face = face
		signGui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		signGui.PixelsPerStud = 50
		signGui.Parent = numberSign
		local numberText = Instance.new("TextLabel")
		numberText.Name = "RankNumber"
		numberText.Size = UDim2.fromScale(1, 1)
		numberText.BackgroundTransparency = 1
		numberText.Font = Enum.Font.GothamBlack
		numberText.Text = tostring(rank)
		numberText.TextColor3 = leaderboardRankColors[rank]
		numberText.TextScaled = true
		numberText.TextStrokeColor3 = Color3.fromRGB(45, 28, 25)
		numberText.TextStrokeTransparency = 0.15
		numberText.Parent = signGui
	end

	local avatarDisplay = Instance.new("Model")
	avatarDisplay.Name = "TopDonatorAvatar"
	avatarDisplay.Parent = model
	local nameAnchor = Instance.new("Part")
	nameAnchor.Name = "NameLabelAnchor"
	nameAnchor.Size = Vector3.new(0.1, 0.1, 0.1)
	nameAnchor.Position = podiumCenter + Vector3.new(0, height / 2 + 7.5, 0)
	nameAnchor.Transparency = 1
	nameAnchor.Anchored = true
	nameAnchor.CanCollide = false
	nameAnchor.CanTouch = false
	nameAnchor.CanQuery = false
	nameAnchor.Parent = model
	local nameGui = Instance.new("BillboardGui")
	nameGui.Name = rank == 1 and "TopDonatorName" or ("DonatorName" .. rank)
	nameGui.Size = UDim2.fromOffset(200, 44)
	nameGui.AlwaysOnTop = true
	nameGui.MaxDistance = 100
	nameGui.Enabled = false
	nameGui.Adornee = nameAnchor
	nameGui.Parent = nameAnchor
	local nameLabel = Instance.new("TextLabel")
	nameLabel.Name = "PlayerName"
	nameLabel.Size = UDim2.fromScale(1, 1)
	nameLabel.BackgroundTransparency = 1
	nameLabel.BorderSizePixel = 0
	nameLabel.Font = Enum.Font.GothamBold
	nameLabel.TextColor3 = Color3.fromRGB(255, 226, 172)
	nameLabel.TextScaled = true
	nameLabel.TextWrapped = true
	nameLabel.Parent = nameGui
	return {
		Rank = rank,
		Model = model,
		Center = podiumCenter,
		Base = base,
		AvatarDisplay = avatarDisplay,
		NameGui = nameGui,
		NameLabel = nameLabel,
		RequestId = 0,
		UserId = 0,
	}
end

for _, podiumInfo in ipairs(podiumLayout) do
	podiumsByRank[podiumInfo.Rank] = makeDonatorPodium(podiumInfo.Rank, podiumInfo.OffsetZ, podiumInfo.Height)
end
local topPodium = podiumsByRank[1]
local stageCenter = topPodium.Center
local stageModel = topPodium.Model

local titleAnchor = Instance.new("Part")
titleAnchor.Name = "TopDonatorTitleAnchor"
titleAnchor.Size = Vector3.new(0.1, 0.1, 0.1)
titleAnchor.Position = Vector3.new(stageCenter.X, stageCenter.Y + 10, podiumRowCenterZ)
titleAnchor.Transparency = 1
titleAnchor.Anchored = true
titleAnchor.CanCollide = false
titleAnchor.CanTouch = false
titleAnchor.CanQuery = false
titleAnchor.Parent = stageModel

local titleGui = Instance.new("BillboardGui")
titleGui.Name = "TopDonatorFloatingLabel"
titleGui.Size = UDim2.fromOffset(280, 58)
titleGui.AlwaysOnTop = true
titleGui.MaxDistance = 150
titleGui.Adornee = titleAnchor
titleGui.Parent = titleAnchor

local titleText = Instance.new("TextLabel")
titleText.Name = "Title"
titleText.Size = UDim2.fromScale(1, 1)
titleText.BackgroundTransparency = 1
titleText.Font = Enum.Font.GothamBlack
titleText.Text = "Top Donators"
titleText.TextColor3 = Color3.new(1, 1, 1)
titleText.TextScaled = true
titleText.TextStrokeColor3 = Color3.fromRGB(42, 24, 28)
titleText.TextStrokeTransparency = 0.12
titleText.Parent = titleGui

local rainbow = Instance.new("UIGradient")
rainbow.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 70, 85)),
	ColorSequenceKeypoint.new(0.17, Color3.fromRGB(255, 174, 64)),
	ColorSequenceKeypoint.new(0.34, Color3.fromRGB(255, 239, 92)),
	ColorSequenceKeypoint.new(0.51, Color3.fromRGB(74, 235, 128)),
	ColorSequenceKeypoint.new(0.68, Color3.fromRGB(70, 205, 255)),
	ColorSequenceKeypoint.new(0.85, Color3.fromRGB(147, 105, 255)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 70, 185)),
})
rainbow.Parent = titleText
TweenService:Create(
	rainbow,
	TweenInfo.new(4, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1),
	{Rotation = 360}
):Play()

local donorUserInfoCache = {}
local function getDonorUserInfo(userId)
	local onlinePlayer = Players:GetPlayerByUserId(userId)
	if onlinePlayer then
		local result = {Username = onlinePlayer.Name, DisplayName = onlinePlayer.DisplayName}
		donorUserInfoCache[userId] = result
		return result
	end

	local cached = donorUserInfoCache[userId]
	if cached then
		return cached
	end

	local username
	local displayName
	local ok, infos = pcall(function()
		return UserService:GetUserInfosByUserIdsAsync({userId})
	end)
	local info = ok and infos[1] or nil
	if info then
		username = info.Username
		displayName = info.DisplayName
	end
	if type(username) ~= "string" or username == "" then
		local okName, result = pcall(function()
			return Players:GetNameFromUserIdAsync(userId)
		end)
		username = okName and result or ("Player " .. tostring(userId))
	end
	if type(displayName) ~= "string" or displayName == "" then
		displayName = username
	end
	local result = {Username = username, DisplayName = displayName}
	donorUserInfoCache[userId] = result
	return result
end

local function showDonatorOnPodium(podium, userId)
	if podium.UserId == userId and podium.NameGui.Enabled then
		return
	end
	podium.RequestId += 1
	local requestId = podium.RequestId
	podium.UserId = if typeof(userId) == "number" and userId > 0 then userId else 0
	podium.AvatarDisplay:ClearAllChildren()
	podium.NameGui.Enabled = false
	if podium.UserId == 0 then
		podium.NameLabel.Text = ""
		return
	end

	task.spawn(function()
		local ok, avatarOrError = pcall(function()
			local description = Players:GetHumanoidDescriptionFromUserIdAsync(podium.UserId)
			return Players:CreateHumanoidModelFromDescriptionAsync(description, Enum.HumanoidRigType.R15)
		end)
		if not ok then
			warn(("Could not load the rank %d donor avatar:"):format(podium.Rank), avatarOrError)
			return
		end

		local avatar = avatarOrError
		if requestId ~= podium.RequestId or podium.UserId ~= userId then
			avatar:Destroy()
			return
		end

		avatar.Name = "DonatorCharacter" .. podium.Rank
		avatar.Parent = podium.AvatarDisplay
		local humanoid = avatar:FindFirstChildOfClass("Humanoid")
		local animator
		if humanoid then
			humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
			animator = humanoid:FindFirstChildOfClass("Animator")
			if not animator then
				animator = Instance.new("Animator")
				animator.Parent = humanoid
			end
		end

		local avatarPosition = Vector3.new(
			podium.Center.X,
			podium.Base.Position.Y + podium.Base.Size.Y / 2 + 4,
			podium.Center.Z
		)
		local spawnLocation = Workspace:FindFirstChildOfClass("SpawnLocation")
		local facingTarget = if spawnLocation
			then Vector3.new(spawnLocation.Position.X, avatarPosition.Y, spawnLocation.Position.Z)
			else avatarPosition + Vector3.new(-1, 0, 1)
		local facing = CFrame.lookAt(avatarPosition, facingTarget)
		avatar:PivotTo(facing)
		local boundsCFrame, boundsSize = avatar:GetBoundingBox()
		local floorOffset = podium.Base.Position.Y + podium.Base.Size.Y / 2 - (boundsCFrame.Position.Y - boundsSize.Y / 2)
		avatar:PivotTo(facing + Vector3.new(0, floorOffset, 0))
		local rootPart = avatar:FindFirstChild("HumanoidRootPart")
		for _, descendant in ipairs(avatar:GetDescendants()) do
			if descendant:IsA("BasePart") then
				descendant.Anchored = descendant == rootPart
				descendant.CanCollide = false
				descendant.CanTouch = false
				descendant.CanQuery = false
			end
		end
		if animator then
			local dance = Instance.new("Animation")
			dance.Name = "PodiumDance"
			dance.AnimationId = "rbxassetid://507771019"
			dance.Parent = humanoid
			local danceOk, danceTrack = pcall(function()
				return animator:LoadAnimation(dance)
			end)
			if danceOk and danceTrack then
				danceTrack.Looped = true
				danceTrack.Priority = Enum.AnimationPriority.Action
				danceTrack:Play(0.35)
			else
				warn(("Could not start the rank %d donor dance:"):format(podium.Rank), danceTrack)
			end
		end

		if requestId ~= podium.RequestId or podium.UserId ~= userId then
			avatar:Destroy()
			return
		end
		podium.NameLabel.Text = getDonorUserInfo(userId).DisplayName
		podium.NameGui.Enabled = true
	end)
end

local function showTopDonator(userId)
	showDonatorOnPodium(topPodium, userId)
end

plot:GetAttributeChangedSignal("TopDonatorUserId"):Connect(function()
	showTopDonator(plot:GetAttribute("TopDonatorUserId"))
end)
showTopDonator(plot:GetAttribute("TopDonatorUserId"))

local leaderboardRefreshId = 0
local function refreshTopDonator()
	leaderboardRefreshId += 1
	local refreshId = leaderboardRefreshId
	local ok, pages = pcall(function()
		return donationRankingStore:GetSortedAsync(false, 5)
	end)
	if not ok then
		warn("Could not load the top donor ranking:", pages)
		return false
	end
	if refreshId ~= leaderboardRefreshId then
		return false
	end
	local entries = {}
	for _, entry in ipairs(pages:GetCurrentPage()) do
		if (tonumber(entry.value) or 0) > 0 then
			table.insert(entries, entry)
		end
	end
	emptyState.Visible = #entries == 0
	for rank, row in ipairs(leaderboardRows) do
		local entry = entries[rank]
		if entry then
			local userId = tonumber(entry.key) or 0
			local userInfo = getDonorUserInfo(userId)
			if refreshId ~= leaderboardRefreshId then
				return false
			end
			row.Visible = true
			row.Rank.Text = tostring(rank) .. "."
			row:SetAttribute("DonorUserId", userId)
			row.DonorDisplayName.Text = userInfo.DisplayName
			row.DonorUsername.Text = "@" .. userInfo.Username
			row.Amount.Text = tostring(math.floor(tonumber(entry.value) or 0)) .. " R$"
			row.DonorAvatar.Image = ""
			task.spawn(function()
				local okThumbnail, thumbnail = pcall(function()
					return Players:GetUserThumbnailAsync(
						userId,
						Enum.ThumbnailType.HeadShot,
						Enum.ThumbnailSize.Size100x100
					)
				end)
				if okThumbnail and row.Parent and row:GetAttribute("DonorUserId") == userId then
					row.DonorAvatar.Image = thumbnail
				end
			end)
		else
			row:SetAttribute("DonorUserId", 0)
			row.Visible = false
			row.DonorAvatar.Image = ""
		end
	end
	showDonatorOnPodium(podiumsByRank[2], entries[2] and tonumber(entries[2].key) or 0)
	showDonatorOnPodium(podiumsByRank[3], entries[3] and tonumber(entries[3].key) or 0)
	local topEntry = entries[1]
	if not topEntry then
		plot:SetAttribute("TopDonatorUserId", 0)
		plot:SetAttribute("TopDonatorAmount", 0)
		return true
	end
	plot:SetAttribute("TopDonatorAmount", tonumber(topEntry.value) or 0)
	plot:SetAttribute("TopDonatorUserId", tonumber(topEntry.key) or 0)
	return true
end

local function clearRhyzeeelOnce()
	local markerKey = "Cleared_rhyzeeel_donations_v1"
	local markerOk, alreadyCleared = pcall(function()
		return donationMaintenanceStore:GetAsync(markerKey)
	end)
	if not markerOk then
		warn("Could not check the one-time donor cleanup marker:", alreadyCleared)
		return false
	end
	if alreadyCleared == true then
		return true
	end

	local userIdOk, userId = pcall(function()
		return Players:GetUserIdFromNameAsync("rhyzeeel")
	end)
	if not userIdOk or type(userId) ~= "number" then
		warn("Could not resolve rhyzeeel for the one-time donor cleanup:", userId)
		return false
	end

	local recordOk, recordError = pcall(function()
		donationPlayerStore:UpdateAsync(tostring(userId), function(record)
			if type(record) == "table" then
				record.Total = 0
			end
			return record
		end)
	end)
	if not recordOk then
		warn("Could not clear rhyzeeel's saved donation total:", recordError)
		return false
	end

	local rankingOk, rankingError = pcall(function()
		donationRankingStore:RemoveAsync(tostring(userId))
	end)
	if not rankingOk then
		warn("Could not remove rhyzeeel from the donation ranking:", rankingError)
		return false
	end

	local markerSetOk, markerError = pcall(function()
		donationMaintenanceStore:SetAsync(markerKey, true)
	end)
	if not markerSetOk then
		warn("Could not save the one-time donor cleanup marker:", markerError)
		return false
	end
	print("Cleared rhyzeeel from the donation leaderboard.")
	return true
end

clearRhyzeeelOnce()
task.spawn(refreshTopDonator)

-- Previously sold category products now grant access automatically for everyone.
local retiredCategoryProducts = {
	[3740873592] = true,
	[3740732160] = true,
	[3740889192] = true,
}
local bookProducts = require(ReplicatedStorage:WaitForChild("BookTypeCatalog")).ById
MarketplaceService.ProcessReceipt = function(receiptInfo)
	local name = bookProducts[receiptInfo.ProductId]
	if name and receiptInfo.ProductId ~= DONATION_PRODUCT_ID and not retiredCategoryProducts[receiptInfo.ProductId] then
		local handler = script.Parent:FindFirstChild("GrantBookTypeReceipt")
		local player = Players:GetPlayerByUserId(receiptInfo.PlayerId)
		if handler and player and receiptInfo.PurchaseId then
			local ok, granted = pcall(function()
				return handler:Invoke(player, name, tostring(receiptInfo.PurchaseId))
			end)
			if ok and granted then return Enum.ProductPurchaseDecision.PurchaseGranted end
		end
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	if retiredCategoryProducts[receiptInfo.ProductId] then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	if type(receiptInfo) ~= "table" or receiptInfo.ProductId ~= DONATION_PRODUCT_ID then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local userId = tonumber(receiptInfo.PlayerId)
	local purchaseId = tostring(receiptInfo.PurchaseId or "")
	if not userId or userId <= 0 or purchaseId == "" then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	local amount = tonumber(receiptInfo.CurrencySpent)
	if not amount or amount <= 0 then
		local infoOk, productInfo = pcall(function()
			return MarketplaceService:GetProductInfo(DONATION_PRODUCT_ID, Enum.InfoType.Product)
		end)
		amount = infoOk and tonumber(productInfo.PriceInRobux) or nil
	end
	if not amount or amount <= 0 then
		warn("Could not determine the Robux amount for donation receipt " .. purchaseId)
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	local saveOk, recordOrError = pcall(function()
		return donationPlayerStore:UpdateAsync(tostring(userId), function(record)
			if type(record) ~= "table" then
				record = {Total = 0, Purchases = {}}
			end
			if type(record.Purchases) ~= "table" then
				record.Purchases = {}
			end
			if not record.Purchases[purchaseId] then
				record.Total = (tonumber(record.Total) or 0) + amount
				record.Purchases[purchaseId] = amount
			end
			return record
		end)
	end)
	if not saveOk or type(recordOrError) ~= "table" then
		warn("Could not save donation for user " .. tostring(userId) .. ":", recordOrError)
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	local total = tonumber(recordOrError.Total) or 0
	local rankSaveOk, rankSaveError = pcall(function()
		donationRankingStore:SetAsync(tostring(userId), total)
	end)
	if not rankSaveOk then
		warn("Could not update donation ranking for user " .. tostring(userId) .. ":", rankSaveError)
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	task.spawn(refreshTopDonator)
	return Enum.ProductPurchaseDecision.PurchaseGranted
end
