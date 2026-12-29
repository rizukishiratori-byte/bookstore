local Workspace = game:GetService("Workspace")
local floatingTextMaxDistance = 200
local AssetService = game:GetService("AssetService")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BookPrint = require(ReplicatedStorage:WaitForChild("BookPrint"))
local HttpService = game:GetService("HttpService")
local cleanedStarterItemsStore = DataStoreService:GetDataStore("Land1CleanedStarterItems_v1")
local plotBuildStore = DataStoreService:GetDataStore("Land1PlacedFurniture_v1")
local startingPlotStore = DataStoreService:GetDataStore("Land1StartingPlot_v1")
local cleanedStarterItemsByUserId = {}
local persistPlotBuild

local resetCleanedItemsFunction = Instance.new("BindableFunction")
resetCleanedItemsFunction.Name = "ResetSavedCleanedStarterItems"
resetCleanedItemsFunction.OnInvoke = function(player)
	local ok, err
	for attempt = 1, 3 do
		ok, err = pcall(function()
			cleanedStarterItemsStore:RemoveAsync(tostring(player.UserId))
		end)
		if ok then
			cleanedStarterItemsByUserId[player.UserId] = {}
			return true
		end
		if attempt < 3 then
			task.wait(1)
		end
	end
	warn("Could not reset cleaned starter items for " .. player.Name .. " after 3 attempts:", err)
	return false, tostring(err)
end
resetCleanedItemsFunction.Parent = ReplicatedStorage

local placeBuildShelfFunction = ReplicatedStorage:FindFirstChild("PlaceBuildShelf")
if not placeBuildShelfFunction then
	placeBuildShelfFunction = Instance.new("RemoteFunction")
	placeBuildShelfFunction.Name = "PlaceBuildShelf"
	placeBuildShelfFunction.Parent = ReplicatedStorage
end

local deleteBuildObjectFunction = ReplicatedStorage:FindFirstChild("DeleteBuildObject")
if not deleteBuildObjectFunction then
	deleteBuildObjectFunction = Instance.new("RemoteFunction")
	deleteBuildObjectFunction.Name = "DeleteBuildObject"
	deleteBuildObjectFunction.Parent = ReplicatedStorage
end

local closeWindowForMoveEvent = ReplicatedStorage:FindFirstChild("CloseWindowForMove")
if not closeWindowForMoveEvent then
	closeWindowForMoveEvent = Instance.new("RemoteEvent")
	closeWindowForMoveEvent.Name = "CloseWindowForMove"
	closeWindowForMoveEvent.Parent = ReplicatedStorage
end
local land1SoundEvent = ReplicatedStorage:WaitForChild("Land1SoundEffect")

local land = Workspace:WaitForChild("LandLayout")
while land:GetAttribute("Land1Ready") ~= true do
	land:GetAttributeChangedSignal("Land1Ready"):Wait()
end

local origin = land:GetAttribute("LandOrigin")
local plot1Center = land:GetAttribute("Plot1Center")
local plotBoundaryX = land:GetAttribute("PlotBoundaryX")
assert(typeof(origin) == "Vector3" and typeof(plot1Center) == "Vector3" and typeof(plotBoundaryX) == "number", "Land1 layout is missing Furnitures placement data")

local oldFurnitureLand = Workspace:FindFirstChild("Furnitures")
if oldFurnitureLand then
	oldFurnitureLand:Destroy()
end
local oldBookProductsArea = Workspace:FindFirstChild("Book Products Area")
if oldBookProductsArea then
	oldBookProductsArea:Destroy()
end

local furnitureLand = Instance.new("Model")
furnitureLand.Name = "Furnitures"
furnitureLand:SetAttribute("GeneratedByLand1", true)
furnitureLand.Parent = Workspace

local oldShelfPreviewModels = ReplicatedStorage:FindFirstChild("ShelfPreviewModels")
if oldShelfPreviewModels then
	oldShelfPreviewModels:Destroy()
end
local shelfPreviewModels = Instance.new("Folder")
shelfPreviewModels.Name = "ShelfPreviewModels"
shelfPreviewModels.Parent = ReplicatedStorage

local floorSize = Vector3.new(100, 1, 100)
local furnitureAreaOffsetX = 1000
local floor = Instance.new("Part")
floor.Name = "GrayFloor"
floor.Anchored = true
floor.Size = floorSize
floor.Position = origin + Vector3.new(
	-(plotBoundaryX + 10 + floorSize.X / 2 + furnitureAreaOffsetX),
	-0.5,
	plot1Center.Z - origin.Z
)
floor.Color = Color3.fromRGB(128, 130, 134)
floor.Material = Enum.Material.Concrete
floor.Parent = furnitureLand
furnitureLand.PrimaryPart = floor

local furnitureGridFolder = Instance.new("Folder")
furnitureGridFolder.Name = "FurnitureAreaGrid"
furnitureGridFolder.Parent = furnitureLand
local showroomPlacedFurniture = Instance.new("Folder")
showroomPlacedFurniture.Name = "PlacedFurniture"
showroomPlacedFurniture.Parent = furnitureLand
local furnitureGridCellSize = 2
local furnitureGridLineThickness = 0.035
local furnitureGridLineY = floor.Size.Y / 2 + 0.035
local furnitureGridHalfX = floor.Size.X / 2
local furnitureGridHalfZ = floor.Size.Z / 2
local function addFurnitureGridLine(size, localX, localZ)
	local line = Instance.new("Part")
	line.Name = "FurnitureGridLine"
	line.Anchored = true
	line.CanCollide = false
	line.CanTouch = false
	line.CanQuery = false
	line.Material = Enum.Material.Neon
	line.Color = Color3.fromRGB(238, 255, 250)
	line.Transparency = 1
	line.Size = size
	line.CFrame = floor.CFrame * CFrame.new(localX, furnitureGridLineY, localZ)
	line.Parent = furnitureGridFolder
end

for x = -furnitureGridHalfX, furnitureGridHalfX, furnitureGridCellSize do
	addFurnitureGridLine(Vector3.new(furnitureGridLineThickness, 0.025, floor.Size.Z), x, 0)
end
for z = -furnitureGridHalfZ, furnitureGridHalfZ, furnitureGridCellSize do
	addFurnitureGridLine(Vector3.new(floor.Size.X, 0.025, furnitureGridLineThickness), 0, z)
end

local bookProductsArea = Instance.new("Model")
bookProductsArea.Name = "Book Products Area"
bookProductsArea.Parent = Workspace

local bookProductsFloor = Instance.new("Part")
bookProductsFloor.Name = "GrayFloor"
bookProductsFloor.Anchored = true
bookProductsFloor.Size = floorSize
bookProductsFloor.Position = floor.Position + Vector3.new(0, 0, 120)
bookProductsFloor.Color = floor.Color
bookProductsFloor.Material = floor.Material
bookProductsFloor.Parent = bookProductsArea
bookProductsArea.PrimaryPart = bookProductsFloor

local bookProductsGrid = Instance.new("Folder")
bookProductsGrid.Name = "FurnitureAreaGrid"
bookProductsGrid.Parent = bookProductsArea

local bookProductsPlacedFurniture = Instance.new("Folder")
bookProductsPlacedFurniture.Name = "PlacedFurniture"
bookProductsPlacedFurniture.Parent = bookProductsArea

local function addBookProductsGridLine(size, localX, localZ)
	local line = Instance.new("Part")
	line.Name = "FurnitureGridLine"
	line.Anchored = true
	line.CanCollide = false
	line.CanTouch = false
	line.CanQuery = false
	line.Material = Enum.Material.Neon
	line.Color = Color3.fromRGB(238, 255, 250)
	line.Transparency = 1
	line.Size = size
	line.CFrame = bookProductsFloor.CFrame * CFrame.new(localX, furnitureGridLineY, localZ)
	line.Parent = bookProductsGrid
end

for x = -furnitureGridHalfX, furnitureGridHalfX, furnitureGridCellSize do
	addBookProductsGridLine(Vector3.new(furnitureGridLineThickness, 0.025, bookProductsFloor.Size.Z), x, 0)
end
for z = -furnitureGridHalfZ, furnitureGridHalfZ, furnitureGridCellSize do
	addBookProductsGridLine(Vector3.new(bookProductsFloor.Size.X, 0.025, furnitureGridLineThickness), 0, z)
end

local bookProductsWalkway = Instance.new("Part")
bookProductsWalkway.Name = "BookProductsAreaWalkway"
bookProductsWalkway.Anchored = true
bookProductsWalkway.Size = Vector3.new(20, floor.Size.Y, 20)
bookProductsWalkway.Position = floor.Position + Vector3.new(0, 0, 60)
bookProductsWalkway.Color = floor.Color
bookProductsWalkway.Material = floor.Material
bookProductsWalkway.Parent = bookProductsArea

local japaneseBookCarton = Instance.new("Model")
japaneseBookCarton.Name = "JapaneseBookCarton"
japaneseBookCarton.Parent = bookProductsArea

local cartonPaper = Color3.fromRGB(244, 231, 204)
local cartonInk = Color3.fromRGB(58, 43, 48)
local cartonRed = Color3.fromRGB(179, 28, 33)
local cartonPlum = Color3.fromRGB(129, 45, 78)
local cartonOrigin = bookProductsFloor.CFrame
	* CFrame.new(9, bookProductsFloor.Size.Y / 2 + 0.06, -43)

local cartonWallThickness = 0.08
local cartonInsideWidth = 2
local cartonGridCellWidth = 0.15
local cartonGridColumns = 12
local cartonGridRows = 2
local cartonWallCenterOffset = cartonInsideWidth / 2 + cartonWallThickness / 2
local cartonGridLineY = 0.075
local cartonGridLineThickness = 0.018
japaneseBookCarton:SetAttribute("GridColumns", cartonGridColumns)
japaneseBookCarton:SetAttribute("GridRows", cartonGridRows)
japaneseBookCarton:SetAttribute("GridCellCount", cartonGridColumns * cartonGridRows)
local function addCartonGridLine(name, size, localPosition)
	local line = Instance.new("Part")
	line.Name = name
	line.Anchored = true
	line.CanCollide = false
	line.CanTouch = false
	line.CanQuery = false
	line.CastShadow = false
	line.Material = Enum.Material.SmoothPlastic
	line.Color = Color3.new(1, 1, 1)
	line.Transparency = 1
	line:SetAttribute("IsCartonGridVisual", true)
	line.Size = size
	line.CFrame = cartonOrigin * CFrame.new(localPosition)
	line.Parent = japaneseBookCarton
end

local cartonGridWidth = cartonGridColumns * cartonGridCellWidth
for column = 1, cartonGridColumns - 1 do
	local z = -cartonGridWidth / 2 + cartonGridCellWidth * column
	addCartonGridLine(
		"CartonGridColumnLine" .. column,
		Vector3.new(cartonInsideWidth, 0.02, cartonGridLineThickness),
		Vector3.new(0, cartonGridLineY, z)
	)
end
for row = 1, 1 do
	local x = -cartonInsideWidth / 2 + cartonInsideWidth * row / 2
	addCartonGridLine(
		"CartonGridRowLine" .. row,
		Vector3.new(cartonGridLineThickness, 0.02, cartonGridWidth),
		Vector3.new(x, cartonGridLineY, 0)
	)
end

local function makeCartonPart(name, size, localCFrame)
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.Size = size
	part.CFrame = cartonOrigin * localCFrame
	part.Color = Color3.fromRGB(190, 159, 116)
	part.Material = Enum.Material.SmoothPlastic
	part.CanCollide = true
	part.CanTouch = false
	part.CanQuery = false
	part.Parent = japaneseBookCarton
	return part
end

local cartonBase = makeCartonPart("CartonBase", Vector3.new(2, 0.12, 2), CFrame.new())
cartonBase.CanQuery = true
japaneseBookCarton.PrimaryPart = cartonBase
local cartonFrontWall = makeCartonPart("CartonFrontWall", Vector3.new(2, 0.88, cartonWallThickness), CFrame.new(0, 0.5, -cartonWallCenterOffset))
local cartonBackWall = makeCartonPart("CartonBackWall", Vector3.new(2, 0.88, cartonWallThickness), CFrame.new(0, 0.5, cartonWallCenterOffset))
local cartonLeftWall = makeCartonPart("CartonLeftWall", Vector3.new(cartonWallThickness, 0.88, 2 + cartonWallThickness * 2), CFrame.new(-cartonWallCenterOffset, 0.5, 0))
local cartonRightWall = makeCartonPart("CartonRightWall", Vector3.new(cartonWallThickness, 0.88, 2 + cartonWallThickness * 2), CFrame.new(cartonWallCenterOffset, 0.5, 0))

local function addCartonSurface(part, face, surfaceName, pixelWidth, pixelHeight)
	local surface = Instance.new("SurfaceGui")
	surface.Name = surfaceName
	surface.Adornee = part
	surface.Face = face
	-- These labels are authored in pixel offsets. Use a matching fixed canvas so
	-- the print fills the carton face consistently on every client.
	surface.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	surface.CanvasSize = Vector2.new(pixelWidth, pixelHeight)
	surface.LightInfluence = 0.1
	surface.Parent = part

	local page = Instance.new("Frame")
	page.Name = "PackagePrint"
	page.Size = UDim2.fromScale(1, 1)
	page.BackgroundColor3 = cartonPaper
	page.BorderSizePixel = 0
	page.Parent = surface
	return page
end

local function addCartonPrint(parent, name, text, position, size, color, fontSize)
	local label = Instance.new("TextLabel")
	label.Name = name
	label.Position = position
	label.Size = size
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.SourceSansBold
	label.Text = text
	label.TextColor3 = color
	label.TextSize = fontSize
	label.TextScaled = true
	label.TextWrapped = true
	label.TextXAlignment = Enum.TextXAlignment.Center
	label.TextYAlignment = Enum.TextYAlignment.Center
	label.Parent = parent
	return label
end

local function addCartonBlock(parent, name, position, size, color)
	local block = Instance.new("Frame")
	block.Name = name
	block.Position = position
	block.Size = size
	block.BackgroundColor3 = color
	block.BorderSizePixel = 0
	block.Parent = parent
	return block
end

local cartonFront = addCartonSurface(cartonFrontWall, Enum.NormalId.Front, "FrontJapaneseShippingLabel", 120, 53)
addCartonBlock(cartonFront, "RedHeaderBand", UDim2.fromOffset(0, 0), UDim2.new(1, 0, 0, 12), cartonRed)
addCartonPrint(cartonFront, "HeaderText", utf8.char(0x66F8, 0x5E97, 0x304B, 0x3089, 0x306E, 0x304A, 0x5C4A, 0x3051),
	UDim2.fromOffset(5, 1), UDim2.new(1, -10, 0, 10), Color3.new(1, 1, 1), 9)
addCartonPrint(cartonFront, "BookPackageTitle", utf8.char(0x65E5, 0x672C, 0x66F8, 0x7C4D),
	UDim2.fromOffset(5, 14), UDim2.new(1, -10, 0, 18), cartonInk, 18)
addCartonPrint(cartonFront, "CareInstructions", utf8.char(0x4E01, 0x5BE7, 0x306B, 0x304A, 0x5C4A, 0x3051),
	UDim2.fromOffset(5, 34), UDim2.new(0.72, -5, 0, 11), cartonPlum, 9)
local cartonSeal = addCartonBlock(cartonFront, "BookstoreSeal", UDim2.fromOffset(95, 31), UDim2.fromOffset(20, 20), cartonRed)
local cartonSealCorner = Instance.new("UICorner")
cartonSealCorner.CornerRadius = UDim.new(1, 0)
cartonSealCorner.Parent = cartonSeal
addCartonPrint(cartonFront, "SealCharacter", utf8.char(0x66F8), UDim2.fromOffset(95, 31), UDim2.fromOffset(20, 20), Color3.new(1, 1, 1), 14)

local cartonSide = addCartonSurface(cartonRightWall, Enum.NormalId.Right, "SideJapaneseHandlingLabel", 110, 53)
addCartonBlock(cartonSide, "SidePlumBand", UDim2.fromOffset(0, 0), UDim2.new(0, 12, 1, 0), cartonPlum)
addCartonPrint(cartonSide, "SideBookstoreName", utf8.char(0x65E5, 0x672C, 0x66F8, 0x5E97),
	UDim2.fromOffset(17, 6), UDim2.new(1, -22, 0, 12), cartonInk, 10)
addCartonPrint(cartonSide, "SideUpDirection", utf8.char(0x2191, 0x3000, 0x4E0A),
	UDim2.fromOffset(17, 21), UDim2.new(1, -22, 0, 12), cartonRed, 10)
addCartonPrint(cartonSide, "SideHandleWithCare", utf8.char(0x53D6, 0x6271, 0x6CE8, 0x610F),
	UDim2.fromOffset(17, 37), UDim2.new(1, -22, 0, 11), cartonPlum, 8)

local cartonLeft = addCartonSurface(cartonLeftWall, Enum.NormalId.Left, "OtherSideJapaneseLabel", 110, 53)
addCartonBlock(cartonLeft, "LeftRedBand", UDim2.fromOffset(0, 0), UDim2.new(1, 0, 0, 7), cartonRed)
addCartonPrint(cartonLeft, "LeftLabelTitle", utf8.char(0x65E5, 0x672C, 0x306E, 0x672C),
	UDim2.fromOffset(5, 11), UDim2.new(1, -10, 0, 16), cartonInk, 12)
addCartonPrint(cartonLeft, "LeftCareText", utf8.char(0x4E01, 0x5BE7, 0x306B),
	UDim2.fromOffset(5, 30), UDim2.new(1, -10, 0, 12), cartonPlum, 9)

local cartonBack = addCartonSurface(cartonBackWall, Enum.NormalId.Back, "BackJapanesePackageLabel", 120, 53)
addCartonBlock(cartonBack, "BackRedRule", UDim2.fromOffset(5, 7), UDim2.new(1, -10, 0, 2), cartonRed)
addCartonPrint(cartonBack, "BackBookstoreName", utf8.char(0x65E5, 0x672C, 0x66F8, 0x5E97),
	UDim2.fromOffset(5, 14), UDim2.new(1, -10, 0, 15), cartonInk, 12)
addCartonPrint(cartonBack, "BackShippingText", utf8.char(0x672C, 0x3092, 0x304A, 0x5C4A, 0x3051),
	UDim2.fromOffset(5, 32), UDim2.new(1, -10, 0, 12), cartonPlum, 9)

local bookProductsSign = Instance.new("Part")
bookProductsSign.Name = "BookProductsAreaSign"
bookProductsSign.Anchored = true
bookProductsSign.CanCollide = false
bookProductsSign.Size = Vector3.new(20, 7, 0.8)
bookProductsSign.Position = bookProductsFloor.Position + Vector3.new(-29, 4, -44)
bookProductsSign.Color = Color3.fromRGB(102, 59, 64)
bookProductsSign.Material = Enum.Material.Wood
bookProductsSign.Parent = bookProductsArea

local bookProductsSignGui = Instance.new("SurfaceGui")
bookProductsSignGui.Name = "BookProductsAreaSignGui"
bookProductsSignGui.Face = Enum.NormalId.Front
bookProductsSignGui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
bookProductsSignGui.PixelsPerStud = 40
bookProductsSignGui.Parent = bookProductsSign

local bookProductsSignText = Instance.new("TextLabel")
bookProductsSignText.Name = "AreaName"
bookProductsSignText.Size = UDim2.fromScale(1, 1)
bookProductsSignText.BackgroundTransparency = 1
bookProductsSignText.Font = Enum.Font.GothamBold
bookProductsSignText.Text = "BOOK PRODUCTS AREA"
bookProductsSignText.TextColor3 = Color3.fromRGB(255, 235, 204)
bookProductsSignText.TextScaled = true
bookProductsSignText.Parent = bookProductsSignGui

local bookProductsDirections = {
	{Text = "UP  " .. utf8.char(0x2191), Position = Vector3.new(0, 6, -42), Size = UDim2.fromOffset(180, 48), IsCategory = false},
	{Text = "DOWN  " .. utf8.char(0x2193), Position = Vector3.new(0, 6, 42), Size = UDim2.fromOffset(180, 48), IsCategory = false},
	{Text = "LEFT  " .. utf8.char(0x2190), Position = Vector3.new(-42, 6, 0), Size = UDim2.fromOffset(180, 48), IsCategory = false},
	{Text = "RIGHT  " .. utf8.char(0x2192), Position = Vector3.new(42, 6, 0), Size = UDim2.fromOffset(180, 48), IsCategory = false},
	{Text = "Periodicals", Position = Vector3.new(0, 8, -26), Size = UDim2.fromOffset(240, 48), IsCategory = true},
	{Text = "Age-Specific & Format", Position = Vector3.new(32, 8, -7), Size = UDim2.fromOffset(280, 48), IsCategory = true},
	{Text = "Fiction & Literature", Position = Vector3.new(-32, 8, -7), Size = UDim2.fromOffset(280, 48), IsCategory = true},
	{Text = "Non-Fiction & Practical", Position = Vector3.new(0, 8, 27), Size = UDim2.fromOffset(280, 48), IsCategory = true},
}

for index, direction in ipairs(bookProductsDirections) do
	local anchor = Instance.new("Part")
	anchor.Name = "BookProductsDirectionAnchor" .. index
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanTouch = false
	anchor.CanQuery = false
	anchor.Transparency = 1
	anchor.Size = Vector3.new(0.1, 0.1, 0.1)
	anchor.Position = bookProductsFloor.Position + Vector3.new(
		direction.Position.X,
		bookProductsFloor.Size.Y / 2 + direction.Position.Y,
		direction.Position.Z
	)
	anchor.Parent = bookProductsArea

	local billboard = Instance.new("BillboardGui")
	billboard.Name = "BookProductsDirectionLabel" .. index
	billboard.Adornee = anchor
	billboard.Size = direction.Size
	billboard.AlwaysOnTop = true
	billboard.MaxDistance = floatingTextMaxDistance
	billboard.Parent = bookProductsArea

	local label = Instance.new("TextLabel")
	label.Name = "Label"
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.GothamBold
	label.Text = direction.Text
	label.TextColor3 = direction.IsCategory and Color3.fromRGB(255, 230, 75) or Color3.new(1, 1, 1)
	label.TextScaled = true
	label.TextStrokeColor3 = Color3.fromRGB(45, 47, 50)
	label.TextStrokeTransparency = 0.1
	label.Parent = billboard
end

local periodicalsMagazine = Instance.new("Model")
periodicalsMagazine.Name = "Japanese Periodicals Magazine"
periodicalsMagazine.Parent = bookProductsArea

local magazineCover = Instance.new("Part")
magazineCover.Name = "MagazineCover"
magazineCover.Anchored = true
magazineCover.CanCollide = true
magazineCover.CanTouch = false
magazineCover.CanQuery = false
magazineCover.Size = Vector3.new(1, 1.5, 0.1)
magazineCover.Position = bookProductsFloor.Position + Vector3.new(
	1,
	bookProductsFloor.Size.Y / 2 + magazineCover.Size.Y / 2,
	-27
)
local paperColor = Color3.fromRGB(223, 216, 202)
magazineCover.Color = paperColor
magazineCover.Material = Enum.Material.Fabric
magazineCover.Parent = periodicalsMagazine

local function createMagazineCoverFace(face, isBack)
	local surfaceGui = Instance.new("SurfaceGui")
	surfaceGui.Name = if isBack then "MagazineBackCover" else "MagazineFrontCover"
	surfaceGui.Face = face
	surfaceGui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	surfaceGui.PixelsPerStud = 100
	surfaceGui.LightInfluence = 1
	surfaceGui.Parent = magazineCover

	local page = Instance.new("Frame")
	page.Name = "CoverArt"
	page.Size = UDim2.fromScale(1, 1)
	page.BackgroundColor3 = Color3.fromRGB(250, 247, 240)
	page.BorderSizePixel = 0
	page.Parent = surfaceGui

	local topBand = Instance.new("Frame")
	topBand.Name = "RedHeaderBand"
	topBand.Size = UDim2.new(1, 0, 0, 19)
	topBand.BackgroundColor3 = Color3.fromRGB(198, 31, 47)
	topBand.BorderSizePixel = 0
	topBand.Parent = page

	local topLine = Instance.new("TextLabel")
	topLine.Name = "MagazineMasthead"
	topLine.Position = UDim2.new(0, 8, 0, 1)
	topLine.Size = UDim2.new(1, -16, 0, 17)
	topLine.BackgroundTransparency = 1
	topLine.Font = Enum.Font.GothamBold
	topLine.Text = if isBack then "週刊マガジン　 WEEKLY MAGAZINE" else "最新のトレンド・ライフスタイル・エンタメ　|　No.582"
	topLine.TextColor3 = Color3.new(1, 1, 1)
	topLine.TextSize = 10
	topLine.TextXAlignment = Enum.TextXAlignment.Left
	topLine.Parent = topBand

	local title = Instance.new("TextLabel")
	title.Name = "CoverTitle"
	title.Position = UDim2.new(0, 9, 0, 20)
	title.Size = UDim2.new(if isBack then 0.62 else 0.95, -18, 0, 37)
	title.BackgroundTransparency = 1
	title.Font = Enum.Font.GothamBold
	title.Text = if isBack then "今を知る。未来をつくる。" else "週刊マガジン"
	title.TextColor3 = Color3.fromRGB(194, 28, 43)
	title.TextSize = if isBack then 16 else 22
	title.TextWrapped = true
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.TextYAlignment = Enum.TextYAlignment.Center
	title.Parent = page

	local redRule = Instance.new("Frame")
	redRule.Name = "CoverRule"
	redRule.Position = UDim2.new(0, 9, 0, 58)
	redRule.Size = UDim2.new(1, -18, 0, 2)
	redRule.BackgroundColor3 = Color3.fromRGB(198, 31, 47)
	redRule.BorderSizePixel = 0
	redRule.Parent = page

	local feature = Instance.new("TextLabel")
	feature.Name = "FeatureLine"
	feature.Position = UDim2.new(0, 10, 0, 63)
	feature.Size = UDim2.new(if isBack then 0.76 else 0.95, -20, 0, 26)
	feature.BackgroundTransparency = 1
	feature.Font = Enum.Font.GothamBold
	feature.Text = if isBack then "日本の四季と暮らし" else "日本の魅力　〜もっと好きになる日本〜"
	feature.TextColor3 = Color3.fromRGB(39, 36, 33)
	feature.TextSize = if isBack then 15 else 13
	feature.TextWrapped = true
	feature.TextXAlignment = Enum.TextXAlignment.Left
	feature.TextYAlignment = Enum.TextYAlignment.Center
	feature.Parent = page

	if isBack then
		local barcode = Instance.new("Frame")
		barcode.Name = "BarcodeBlock"
		barcode.Position = UDim2.new(1, -79, 0, 25)
		barcode.Size = UDim2.fromOffset(68, 29)
		barcode.BackgroundColor3 = Color3.new(1, 1, 1)
		barcode.BorderSizePixel = 0
		barcode.Parent = page
		for index = 1, 17 do
			local bar = Instance.new("Frame")
			bar.Name = "BarcodeLine" .. index
			bar.Position = UDim2.new(0, index * 3, 0, 2)
			bar.Size = UDim2.new(0, if index % 3 == 0 then 2 else 1, 0, 20)
			bar.BackgroundColor3 = Color3.fromRGB(28, 26, 24)
			bar.BorderSizePixel = 0
			bar.Parent = barcode
		end
	else
		local issue = Instance.new("TextLabel")
		issue.Name = "IssueDate"
		issue.Position = UDim2.new(1, -72, 0, 23)
		issue.Size = UDim2.fromOffset(64, 33)
		issue.BackgroundTransparency = 1
		issue.Font = Enum.Font.GothamBold
		issue.Text = "2025\n12月号"
		issue.TextColor3 = Color3.fromRGB(198, 31, 47)
		issue.TextSize = 9
		issue.TextXAlignment = Enum.TextXAlignment.Right
		issue.Parent = page
	end

	local blossoms = Instance.new("TextLabel")
	blossoms.Name = "CherryBlossomMotif"
	blossoms.AnchorPoint = Vector2.new(1, 1)
	blossoms.Position = UDim2.new(1, -7, 1, -2)
	blossoms.Size = UDim2.fromOffset(72, 31)
	blossoms.BackgroundTransparency = 1
	blossoms.Font = Enum.Font.GothamBold
	blossoms.Text = "✿　✿\n　✿　✿"
	blossoms.TextColor3 = Color3.fromRGB(235, 126, 151)
	blossoms.TextSize = 15
	blossoms.TextXAlignment = Enum.TextXAlignment.Right
	blossoms.Parent = page

	-- Rebuild the cover at the magazine's compact 100 by 150 pixel face size.
	for _, child in ipairs(page:GetChildren()) do
		child:Destroy()
	end
	local red = Color3.fromRGB(205, 24, 40)
	local ink = Color3.fromRGB(30, 28, 27)
	local pink = Color3.fromRGB(241, 145, 169)
	local function addBlock(name, position, size, color, parent)
		local block = Instance.new("Frame")
		block.Name = name
		block.Position = position
		block.Size = size
		block.BackgroundColor3 = color
		block.BorderSizePixel = 0
		block.Parent = parent or page
		return block
	end
	local function addText(name, text, position, size, color, textSize, alignment)
		local label = Instance.new("TextLabel")
		label.Name = name
		label.Position = position
		label.Size = size
		label.BackgroundTransparency = 1
		label.Font = Enum.Font.GothamBold
		label.Text = text
		label.TextColor3 = color
		label.TextSize = textSize
		label.TextWrapped = true
		label.TextXAlignment = alignment or Enum.TextXAlignment.Left
		label.TextYAlignment = Enum.TextYAlignment.Center
		label.Parent = page
		return label
	end

	if isBack then
		addText("BackMasthead", "週刊マガジン", UDim2.fromOffset(5, 4), UDim2.fromOffset(52, 9), red, 8)
		addText("BackEnglishMasthead", "WEEKLY MAGAZINE", UDim2.fromOffset(5, 12), UDim2.fromOffset(53, 7), red, 5)
		addText("MagazineReading", "週刊マガジン (Shūkan Magajin)", UDim2.fromOffset(5, 19), UDim2.fromOffset(56, 6), red, 4)
		local barcode = addBlock("BarcodeBlock", UDim2.new(1, -35, 0, 4), UDim2.fromOffset(30, 17), Color3.new(1, 1, 1))
		for index = 1, 15 do
			local bar = addBlock("BarcodeLine" .. index, UDim2.new(0, index * 2, 0, 0), UDim2.new(0, if index % 4 == 0 then 2 else 1, 1, -4), ink, barcode)
		end
		addText("BarcodeNumber", "9772977000582", UDim2.new(1, -38, 0, 21), UDim2.fromOffset(35, 6), ink, 4, Enum.TextXAlignment.Center)
		addBlock("TopRule", UDim2.fromOffset(5, 29), UDim2.new(1, -10, 0, 1), red)
		addText("DateLine", "2025年12月12日（金）", UDim2.fromOffset(5, 21), UDim2.fromOffset(55, 7), ink, 4)
		addText("BackSakura", "✿ ✿ ✿\n ✿ ✿", UDim2.new(1, -49, 0, 34), UDim2.fromOffset(45, 32), pink, 13, Enum.TextXAlignment.Right)
		addText("BackSlogan", "今を知る。\n未来をつくる。", UDim2.fromOffset(17, 68), UDim2.fromOffset(68, 34), ink, 12, Enum.TextXAlignment.Center)
		local brush = addBlock("RedBrushStroke", UDim2.fromOffset(49, 105), UDim2.fromOffset(44, 2), red)
		brush.Rotation = -5
		addText("LowerSakura", "✿ ✿\n ✿ ✿", UDim2.fromOffset(4, 112), UDim2.fromOffset(47, 32), pink, 12)
		addBlock("LowerRedCorner", UDim2.new(1, -48, 1, -18), UDim2.fromOffset(48, 18), red)
		addText("BackFooter", "ともに、つくる\nあしたの日本", UDim2.new(1, -47, 1, -17), UDim2.fromOffset(44, 14), Color3.new(1, 1, 1), 5, Enum.TextXAlignment.Center)
	else
		local header = addBlock("RedHeaderBand", UDim2.fromOffset(0, 0), UDim2.new(1, 0, 0, 14), red)
		addText("FrontMasthead", "最新のトレンド・ライフスタイル", UDim2.fromOffset(4, 1), UDim2.new(1, -8, 0, 11), Color3.new(1, 1, 1), 5)
		addText("CoverTitle", "週刊マガジン", UDim2.fromOffset(4, 15), UDim2.new(1, -8, 0, 24), red, 19)
		addText("WeeklySubtitle", "WEEKLY MAGAZINE · 週刊マガジン (Shūkan Magajin)", UDim2.fromOffset(5, 38), UDim2.new(1, -10, 0, 9), red, 4, Enum.TextXAlignment.Center)
		addBlock("CoverRule", UDim2.fromOffset(5, 48), UDim2.new(1, -10, 0, 1), red)
		addText("IssueDate", "2025\n12月号", UDim2.fromOffset(6, 51), UDim2.fromOffset(20, 27), red, 9)
		addText("FeatureTitle", "日本の魅力", UDim2.fromOffset(27, 52), UDim2.fromOffset(68, 15), ink, 11)
		addText("FeatureSubtitle", "〜もっと好きになる日本〜", UDim2.fromOffset(27, 66), UDim2.fromOffset(69, 9), ink, 5)
		addText("FeatureList", "■ 観光スポット\n■ グルメ特集\n■ 最新トレンド", UDim2.fromOffset(6, 81), UDim2.fromOffset(42, 25), ink, 5)
		local sun = addBlock("RisingSun", UDim2.fromOffset(42, 83), UDim2.fromOffset(46, 46), Color3.fromRGB(229, 38, 53))
		local sunCorner = Instance.new("UICorner")
		sunCorner.CornerRadius = UDim.new(1, 0)
		sunCorner.Parent = sun
		addText("MountFuji", "▲", UDim2.fromOffset(38, 91), UDim2.fromOffset(60, 40), Color3.fromRGB(86, 119, 163), 47, Enum.TextXAlignment.Center)
		addText("CherryBlossoms", "✿  ✿\n ✿  ✿", UDim2.fromOffset(3, 108), UDim2.fromOffset(45, 25), pink, 10)
		addText("SeasonFeature", "日本の四季\n〜春・夏・秋・冬〜", UDim2.fromOffset(5, 124), UDim2.fromOffset(66, 20), ink, 6)
		addBlock("LowerRedCorner", UDim2.new(1, -30, 1, -9), UDim2.fromOffset(30, 9), red)
	end
	local imprintName = if isBack then "BackMasthead" else "FrontMasthead"
	local imprint = page:FindFirstChild(imprintName)
	if imprint and imprint:IsA("TextLabel") then
		imprint.Text = "Japan Life · 日本ライフ (Nihon Life)"
	end
end

createMagazineCoverFace(Enum.NormalId.Front, false)
createMagazineCoverFace(Enum.NormalId.Back, true)

local periodicalsNewspaper = Instance.new("Model")
periodicalsNewspaper.Name = "Japanese Periodicals Newspaper"
periodicalsNewspaper.Parent = bookProductsArea

local newspaper = Instance.new("Part")
newspaper.Name = "Newspaper"
newspaper.Anchored = true
newspaper.CanCollide = true
newspaper.CanTouch = false
newspaper.CanQuery = false
newspaper.Size = magazineCover.Size
newspaper.Position = bookProductsFloor.Position + Vector3.new(
	1,
	bookProductsFloor.Size.Y / 2 + newspaper.Size.Y / 2,
	-25
)
newspaper.Color = paperColor
newspaper.Material = Enum.Material.Fabric
newspaper.Parent = periodicalsNewspaper

local function createNewspaperFace(face, isBack)
	local surfaceGui = Instance.new("SurfaceGui")
	surfaceGui.Name = if isBack then "NewspaperBackPage" else "NewspaperFrontPage"
	surfaceGui.Face = face
	surfaceGui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	surfaceGui.PixelsPerStud = 100
	surfaceGui.LightInfluence = 1
	surfaceGui.Parent = newspaper

	local page = Instance.new("Frame")
	page.Name = "NewspaperLayout"
	page.Size = UDim2.fromScale(1, 1)
	page.BackgroundColor3 = Color3.fromRGB(246, 244, 237)
	page.BorderSizePixel = 0
	page.Parent = surfaceGui

	local function block(name, pos, size, color, parent)
		local item = Instance.new("Frame")
		item.Name = name
		item.Position = pos
		item.Size = size
		item.BackgroundColor3 = color
		item.BorderSizePixel = 0
		item.Parent = parent or page
		return item
	end
	local function label(name, text, pos, size, color, fontSize, alignment, font)
		local item = Instance.new("TextLabel")
		item.Name = name
		item.Position = pos
		item.Size = size
		item.BackgroundTransparency = 1
		item.Font = font or Enum.Font.GothamBold
		item.Text = text
		item.TextColor3 = color
		item.TextSize = fontSize
		item.TextWrapped = true
		item.TextXAlignment = alignment or Enum.TextXAlignment.Left
		item.TextYAlignment = Enum.TextYAlignment.Center
		item.Parent = page
		return item
	end

	local black = Color3.fromRGB(24, 24, 23)
	local gray = Color3.fromRGB(155, 153, 148)
	local darkGray = Color3.fromRGB(75, 75, 72)
	local red = Color3.fromRGB(179, 28, 33)
	label("PaperDate", if isBack then "2025年12月12日（金）" else "日本の今を伝える　 2025年12月12日（金）", UDim2.fromOffset(5, 3), UDim2.new(1, -10, 0, 9), black, 5)
	block("MastheadRule", UDim2.fromOffset(4, 13), UDim2.new(1, -8, 0, 1), if isBack then red else black)
	label("NewspaperMasthead", "Morning Sun Newspaper\n朝日新聞 (Asahi Shimbun)", UDim2.fromOffset(5, 15), UDim2.new(1, -10, 0, 27), black, 10, Enum.TextXAlignment.Center)
	if isBack then
		label("EditionNumber", "第10432号", UDim2.new(1, -38, 0, 3), UDim2.fromOffset(33, 8), black, 5, Enum.TextXAlignment.Right)
		label("BackHeadline", "つなぐ、つくる、\nよりよい社会", UDim2.fromOffset(6, 44), UDim2.new(1, -12, 0, 27), black, 11, Enum.TextXAlignment.Center)
		label("BackSubheadline", "— みんなの力で、未来をつくる —", UDim2.fromOffset(5, 71), UDim2.new(1, -10, 0, 9), black, 5, Enum.TextXAlignment.Center)
	else
		block("AsahiRedBanner", UDim2.fromOffset(8, 41), UDim2.new(1, -16, 0, 9), red)
		label("EnglishMasthead", "THE ASAHI SHIMBUN", UDim2.fromOffset(8, 41), UDim2.new(1, -16, 0, 9), Color3.new(1, 1, 1), 6, Enum.TextXAlignment.Center)
		block("SecondRule", UDim2.fromOffset(4, 52), UDim2.new(1, -8, 0, 1), black)
		label("FrontHeadline", "日本、さらなる未来へ", UDim2.fromOffset(5, 54), UDim2.new(1, -10, 0, 17), black, 12, Enum.TextXAlignment.Center)
		label("FrontSubheadline", "— 経済・社会の新たな一歩 —", UDim2.fromOffset(5, 71), UDim2.new(1, -10, 0, 9), black, 5, Enum.TextXAlignment.Center)
	end

	local photoTop = if isBack then 83 else 83
	local photo = block("JapanNewsPhoto", UDim2.fromOffset(6, photoTop), UDim2.new(1, -12, 0, 42), gray)
	local sky = block("PhotoSky", UDim2.fromScale(0, 0), UDim2.fromScale(1, 0.65), Color3.fromRGB(190, 190, 186), photo)
	local sun = block("MountFujiSnow", UDim2.new(0.29, 0, 0.2, 0), UDim2.fromScale(0.42, 0.55), Color3.fromRGB(225, 224, 220), photo)
	sun.Rotation = 45
	local mountain = block("MountFujiSilhouette", UDim2.new(0.22, 0, 0.43, 0), UDim2.fromScale(0.56, 0.4), darkGray, photo)
	mountain.Rotation = 45
	local pagoda = block("PagodaSilhouette", UDim2.new(0.73, 0, 0.26, 0), UDim2.fromScale(0.19, 0.63), black, photo)
	block("PhotoGround", UDim2.new(0, 0, 0.84, 0), UDim2.new(1, 0, 0.16, 0), darkGray, photo)
	if isBack then
		label("WeatherHeader", "きょうの天気", UDim2.fromOffset(7, 128), UDim2.fromOffset(41, 9), Color3.new(1, 1, 1), 6)
		block("WeatherPanel", UDim2.fromOffset(6, 127), UDim2.fromOffset(42, 18), Color3.fromRGB(70, 70, 68))
		label("WeatherRows", "東京　☀ 12°\n大阪　☁ 14°", UDim2.fromOffset(7, 136), UDim2.fromOffset(41, 13), black, 5)
		label("WorldHeader", "海外の動き", UDim2.fromOffset(53, 128), UDim2.fromOffset(41, 9), Color3.new(1, 1, 1), 6)
		block("WorldPanel", UDim2.fromOffset(52, 127), UDim2.fromOffset(42, 18), Color3.fromRGB(70, 70, 68))
		label("WorldMap", "◌  ◌\n世界が注目する日本の力", UDim2.fromOffset(53, 136), UDim2.fromOffset(41, 13), black, 5)
		block("BackFooter", UDim2.fromOffset(5, 148), UDim2.new(1, -10, 0, 2), red)
	else
		label("ArticleColumns", "経済　　国際　　社会\n日本経済、世界とつながる\n暮らしを支える新たな取り組み", UDim2.fromOffset(6, 127), UDim2.new(1, -12, 0, 19), black, 5)
		block("BottomRule", UDim2.fromOffset(6, 148), UDim2.new(1, -12, 0, 1), red)
	end
end

createNewspaperFace(Enum.NormalId.Front, false)
createNewspaperFace(Enum.NormalId.Back, true)

local function addProductFloatingLabel(adornee, guiName, text)
	local billboard = Instance.new("BillboardGui")
	billboard.Name = guiName
	billboard.Adornee = adornee
	billboard.Size = UDim2.fromOffset(240, 56)
	billboard.StudsOffset = Vector3.new(0, adornee.Size.Y / 2 + 0.45, 0)
	billboard.AlwaysOnTop = true
	billboard.MaxDistance = floatingTextMaxDistance
	billboard.Parent = adornee

	local background = Instance.new("Frame")
	background.Name = "LabelBackground"
	background.Size = UDim2.fromScale(1, 1)
	background.BackgroundColor3 = Color3.fromRGB(102, 59, 64)
	background.BackgroundTransparency = 1
	background.BorderSizePixel = 0
	background.Parent = billboard

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = background

	local label = Instance.new("TextLabel")
	label.Name = "ProductName"
	label.Size = UDim2.new(1, -12, 1, -8)
	label.Position = UDim2.fromOffset(6, 4)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBold
	label.Text = text
	label.TextColor3 = Color3.fromRGB(255, 247, 231)
	label.TextStrokeColor3 = Color3.fromRGB(55, 38, 43)
	label.TextStrokeTransparency = 0.25
	label.TextSize = 17
	label.TextWrapped = true
	label.TextXAlignment = Enum.TextXAlignment.Center
	label.TextYAlignment = Enum.TextYAlignment.Center
	label.Parent = background
end

addProductFloatingLabel(
	magazineCover,
	"MagazineFloatingLabel",
	"Japan Life\n日本ライフ (Nihon Life)"
)
addProductFloatingLabel(
	newspaper,
	"NewspaperFloatingLabel",
	"Morning Sun Newspaper\n朝日新聞 (Asahi Shimbun)"
)

local tokyoTimesModel = periodicalsNewspaper:Clone()
tokyoTimesModel.Name = "Tokyo Times Newspaper"
tokyoTimesModel.Parent = bookProductsArea

local function buildTokyoTimesPage(surfaceGui)
	local isFrontPage = surfaceGui.Name == "NewspaperFrontPage"
	surfaceGui:ClearAllChildren()
	surfaceGui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	surfaceGui.PixelsPerStud = 100

	local page = Instance.new("Frame")
	page.Name = "TokyoTimesPage"
	page.Size = UDim2.fromScale(1, 1)
	page.BackgroundColor3 = Color3.fromRGB(248, 246, 239)
	page.BorderSizePixel = 0
	page.ClipsDescendants = true
	page.Parent = surfaceGui

	local black = Color3.fromRGB(24, 24, 23)
	local darkGray = Color3.fromRGB(70, 70, 68)
	local midGray = Color3.fromRGB(155, 154, 149)
	local lightGray = Color3.fromRGB(211, 210, 205)
	local red = Color3.fromRGB(181, 25, 31)
	local function block(name, pos, size, color, parent)
		local item = Instance.new("Frame")
		item.Name = name
		item.Position = pos
		item.Size = size
		item.BackgroundColor3 = color
		item.BorderSizePixel = 0
		item.Parent = parent or page
		return item
	end
	local function text(name, value, pos, size, color, fontSize, alignment, font)
		local item = Instance.new("TextLabel")
		item.Name = name
		item.Position = pos
		item.Size = size
		item.BackgroundTransparency = 1
		item.Font = font or Enum.Font.GothamBold
		item.Text = value
		item.TextColor3 = color
		item.TextSize = fontSize
		item.TextWrapped = true
		item.TextXAlignment = alignment or Enum.TextXAlignment.Left
		item.TextYAlignment = Enum.TextYAlignment.Center
		item.Parent = page
		return item
	end

	text("TokyoTimesDate", isFrontPage and "日本の今を伝える     2025年12月12日（金）" or "TOKYO TIMES     2025年12月12日（金）     第7842号", UDim2.fromOffset(5, 2), UDim2.new(1, -10, 0, 9), black, 5)
	block("TokyoTimesHeaderRule", UDim2.fromOffset(4, 12), UDim2.new(1, -8, 0, 1), red)
	if isFrontPage then
		text("TokyoTimesMasthead", "東京タイムズ", UDim2.fromOffset(4, 14), UDim2.new(1, -8, 0, 25), black, 20, Enum.TextXAlignment.Center)
		text("TokyoTimesEnglishTitle", "T O K Y O   T I M E S", UDim2.fromOffset(5, 39), UDim2.new(1, -10, 0, 8), black, 6, Enum.TextXAlignment.Center)
		block("TokyoTimesRedBanner", UDim2.fromOffset(5, 49), UDim2.new(1, -10, 0, 9), red)
		text("TokyoTimesBannerText", "経済・社会・世界の今を、わかりやすく", UDim2.fromOffset(6, 49), UDim2.new(1, -12, 0, 9), Color3.new(1, 1, 1), 5, Enum.TextXAlignment.Center)
		text("TokyoTimesFrontHeadline", "日本、さらなる成長へ", UDim2.fromOffset(5, 59), UDim2.new(1, -10, 0, 17), black, 12, Enum.TextXAlignment.Center)
		text("TokyoTimesFrontSubheadline", "〜 未来をつくる新たな一歩 〜", UDim2.fromOffset(5, 76), UDim2.new(1, -10, 0, 9), black, 6, Enum.TextXAlignment.Center)
	else
		text("TokyoTimesMasthead", "東京タイムズ", UDim2.fromOffset(4, 14), UDim2.new(1, -8, 0, 25), black, 19, Enum.TextXAlignment.Center)
		text("TokyoTimesEnglishTitle", "東京から、世界へ", UDim2.fromOffset(5, 39), UDim2.new(1, -10, 0, 8), black, 7, Enum.TextXAlignment.Center)
		text("TokyoTimesBackHeadline", "東京の今、\nそして未来へ", UDim2.fromOffset(5, 48), UDim2.new(0.9, 0, 0, 19), black, 8, Enum.TextXAlignment.Center)
	end

	local photo = block("TokyoTimesCityPhoto", UDim2.fromOffset(5, 87), UDim2.new(1, -10, 0, 37), midGray)
	block("TokyoTimesPhotoSky", UDim2.fromScale(0, 0), UDim2.fromScale(1, 0.7), Color3.fromRGB(190, 190, 186), photo)
	text("TokyoTimesMountFuji", "▲", UDim2.fromScale(0.12, 0.03), UDim2.fromScale(0.55, 0.8), Color3.fromRGB(104, 105, 101), 31, Enum.TextXAlignment.Center)
	for index = 1, 9 do
		local buildingHeight = 7 + (index * 7 % 15)
		block("TokyoTimesBuilding" .. index, UDim2.new((index - 1) * 0.105, 0, 1, -buildingHeight - 1), UDim2.new(0.075, 0, 0, buildingHeight), if index % 2 == 0 then darkGray else Color3.fromRGB(104, 104, 100), photo)
	end
	local tower = block("TokyoTower", UDim2.new(0.75, 0, 0, 5), UDim2.fromOffset(3, 30), red, photo)
	tower.Rotation = 1
	block("TokyoTowerTop", UDim2.new(0.74, 0, 0, 3), UDim2.fromOffset(5, 5), red, photo)
	block("TokyoTimesPhotoGround", UDim2.new(0, 0, 1, -3), UDim2.new(1, 0, 0, 3), darkGray, photo)

	if isFrontPage then
		for index, columnTitle in ipairs({"国内", "国際", "スポーツ"}) do
			local x = 5 + (index - 1) * 31
			block("TokyoTimesColumnRule" .. index, UDim2.fromOffset(x, 126), UDim2.fromOffset(28, 1), lightGray)
			block("TokyoTimesColumnTag" .. index, UDim2.fromOffset(x, 128), UDim2.fromOffset(13, 6), red)
			text("TokyoTimesColumnTitle" .. index, columnTitle, UDim2.fromOffset(x, 128), UDim2.fromOffset(13, 6), Color3.new(1, 1, 1), 4, Enum.TextXAlignment.Center)
		end
		text("TokyoTimesFrontArticles", "地域の未来を創る    世界とつながる    日本、世界へ\n地方創生の取り組み    国際協力を強化    さらなる挑戦", UDim2.fromOffset(5, 135), UDim2.new(1, -10, 0, 12), black, 4)
		block("TokyoTimesFrontFooter", UDim2.fromOffset(5, 148), UDim2.new(1, -10, 0, 2), red)
		text("TokyoTimesFrontFooterText", "つながる社会、広がる未来", UDim2.fromOffset(5, 145), UDim2.new(1, -10, 0, 5), red, 4, Enum.TextXAlignment.Center)
	else
		block("TokyoTimesSocietyTag", UDim2.fromOffset(6, 126), UDim2.fromOffset(24, 7), red)
		text("TokyoTimesSocietyTitle", "社会", UDim2.fromOffset(6, 126), UDim2.fromOffset(24, 7), Color3.new(1, 1, 1), 5, Enum.TextXAlignment.Center)
		text("TokyoTimesSocietyStory", "安心のまちづくり\n防災・防犯対策を強化", UDim2.fromOffset(6, 134), UDim2.fromOffset(43, 12), black, 5)
		block("TokyoTimesLifeTag", UDim2.fromOffset(52, 126), UDim2.fromOffset(24, 7), red)
		text("TokyoTimesLifeTitle", "生活", UDim2.fromOffset(52, 126), UDim2.fromOffset(24, 7), Color3.new(1, 1, 1), 5, Enum.TextXAlignment.Center)
		text("TokyoTimesLifeStory", "暮らしをもっと豊かに\n新しいサービスが登場", UDim2.fromOffset(52, 134), UDim2.fromOffset(42, 12), black, 5)
		block("TokyoTimesBackFooter", UDim2.fromOffset(5, 148), UDim2.new(1, -10, 0, 2), red)
		text("TokyoTimesBackFooterText", "東京タイムズ   Tokyo Times", UDim2.fromOffset(5, 144), UDim2.new(1, -10, 0, 6), red, 5, Enum.TextXAlignment.Center)
	end
end

local function buildMainichiPage(surfaceGui)
	local isFrontPage = surfaceGui.Name == "NewspaperFrontPage"
	surfaceGui:ClearAllChildren()
	surfaceGui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	surfaceGui.PixelsPerStud = 100

	local page = Instance.new("Frame")
	page.Name = "MainichiNewsPage"
	page.Size = UDim2.fromScale(1, 1)
	page.BackgroundColor3 = Color3.fromRGB(250, 248, 241)
	page.BorderSizePixel = 0
	page.ClipsDescendants = true
	page.Parent = surfaceGui

	local ink = Color3.fromRGB(23, 23, 22)
	local red = Color3.fromRGB(190, 22, 30)
	local blue = Color3.fromRGB(79, 142, 196)
	local paleBlue = Color3.fromRGB(181, 213, 234)
	local gray = Color3.fromRGB(120, 120, 116)
	local pink = Color3.fromRGB(246, 167, 183)
	local function block(name, pos, size, color, parent)
		local item = Instance.new("Frame")
		item.Name = name
		item.Position = pos
		item.Size = size
		item.BackgroundColor3 = color
		item.BorderSizePixel = 0
		item.Parent = parent or page
		return item
	end
	local function label(name, value, pos, size, color, textSize, align, font)
		local item = Instance.new("TextLabel")
		item.Name = name
		item.Position = pos
		item.Size = size
		item.BackgroundTransparency = 1
		item.Font = font or Enum.Font.GothamBold
		item.Text = value
		item.TextColor3 = color
		item.TextSize = textSize
		item.TextWrapped = true
		item.TextXAlignment = align or Enum.TextXAlignment.Left
		item.TextYAlignment = Enum.TextYAlignment.Center
		item.Parent = page
		return item
	end

	label("MainichiDate", isFrontPage and "つなぐ、未来へ。  2025年12月12日（金）" or "2025年12月12日（金）   第12648号", UDim2.fromOffset(5, 2), UDim2.new(1, -10, 0, 9), ink, 5)
	block("MainichiRedRule", UDim2.fromOffset(4, 12), UDim2.new(1, -8, 0, 1), red)
	local mainichiMasthead = label("MainichiMasthead", "毎日新聞", UDim2.fromOffset(4, 14), UDim2.new(1, -8, 0, 24), ink, 20, Enum.TextXAlignment.Center)
	if isFrontPage then
		mainichiMasthead.Position = UDim2.fromOffset(30, 14)
		mainichiMasthead.Size = UDim2.new(1, -34, 0, 24)
		mainichiMasthead.TextSize = 17
		label("MainichiEnglishTitle", "M A I N I C H I   S H I M B U N", UDim2.fromOffset(6, 38), UDim2.new(1, -12, 0, 8), ink, 5, Enum.TextXAlignment.Center)
		block("MainichiMastheadRule", UDim2.fromOffset(4, 47), UDim2.new(1, -8, 0, 1), red)
		local crest = block("MainichiSakuraCrest", UDim2.fromOffset(6, 17), UDim2.fromOffset(23, 23), red)
		local crestCorner = Instance.new("UICorner")
		crestCorner.CornerRadius = UDim.new(1, 0)
		crestCorner.Parent = crest
		label("MainichiCrestFlower", "✿", UDim2.fromOffset(7, 18), UDim2.fromOffset(21, 21), Color3.new(1, 1, 1), 15, Enum.TextXAlignment.Center)
		label("MainichiFrontHeadline", "日本、さらなる飛躍へ", UDim2.fromOffset(4, 49), UDim2.new(1, -8, 0, 18), ink, 12, Enum.TextXAlignment.Center)
		label("MainichiFrontSubheadline", "— 経済・社会の新たな一歩 —", UDim2.fromOffset(5, 67), UDim2.new(1, -10, 0, 9), ink, 5, Enum.TextXAlignment.Center)
		local photo = block("MainichiFujiPhoto", UDim2.fromOffset(5, 77), UDim2.new(1, -10, 0, 39), blue)
		block("MainichiPhotoSky", UDim2.fromScale(0, 0), UDim2.fromScale(1, 0.7), paleBlue, photo)
		label("MainichiMountFuji", "▲", UDim2.fromScale(0.31, 0.16), UDim2.fromScale(0.43, 0.68), Color3.fromRGB(245, 245, 240), 42, Enum.TextXAlignment.Center)
		label("MainichiCherryBranches", "✿  ✿\n  ✿  ✿", UDim2.fromScale(0.01, 0.02), UDim2.fromScale(0.32, 0.72), pink, 12, Enum.TextXAlignment.Center)
		block("MainichiPhotoWater", UDim2.new(0, 0, 0.86, 0), UDim2.new(1, 0, 0.14, 0), Color3.fromRGB(91, 153, 187), photo)
		for index, title in ipairs({"経済", "国際", "くらし"}) do
			local x = 5 + (index - 1) * 31
			block("MainichiStoryTag" .. index, UDim2.fromOffset(x, 118), UDim2.fromOffset(16, 7), red)
			label("MainichiStoryTagText" .. index, title, UDim2.fromOffset(x, 118), UDim2.fromOffset(16, 7), Color3.new(1, 1, 1), 5, Enum.TextXAlignment.Center)
		end
		label("MainichiFrontStories", "成長戦略で未来を創る\n世界とつながる日本の役割\nよりよい生活をすべての人に", UDim2.fromOffset(5, 126), UDim2.new(1, -10, 0, 17), ink, 5)
		block("MainichiFrontFooter", UDim2.fromOffset(5, 145), UDim2.new(1, -10, 0, 5), red)
		label("MainichiFrontFooterText", "毎日新聞   Mainichi Shimbun", UDim2.fromOffset(6, 144), UDim2.new(1, -12, 0, 7), Color3.new(1, 1, 1), 5, Enum.TextXAlignment.Center)
	else
		label("MainichiBackSubmasthead", "つなぐ、未来へ。", UDim2.fromOffset(5, 38), UDim2.new(1, -10, 0, 8), ink, 6, Enum.TextXAlignment.Center)
		block("MainichiBackRule", UDim2.fromOffset(4, 47), UDim2.new(1, -8, 0, 1), red)
		label("MainichiBackHeadline", "世界が注目する\n日本の力", UDim2.fromOffset(5, 50), UDim2.new(0.62, 0, 0, 25), ink, 11)
		label("MainichiBackSubheadline", "— 伝統と革新が生み出す未来 —", UDim2.fromOffset(5, 75), UDim2.new(1, -10, 0, 8), ink, 5)
		local pagodaPhoto = block("MainichiPagodaPhoto", UDim2.new(1, -34, 0, 50), UDim2.fromOffset(29, 29), paleBlue)
		block("MainichiPagodaBuilding", UDim2.fromScale(0.1, 0.4), UDim2.fromScale(0.8, 0.4), red, pagodaPhoto)
		block("MainichiPagodaRoof", UDim2.fromScale(0, 0.3), UDim2.fromScale(1, 0.12), ink, pagodaPhoto)
		label("MainichiPagodaBlossoms", "✿ ✿", UDim2.fromScale(0, 0), UDim2.fromScale(0.45, 0.35), pink, 9, Enum.TextXAlignment.Center)
		local map = block("MainichiWorldMapPanel", UDim2.fromOffset(5, 86), UDim2.fromOffset(51, 27), Color3.fromRGB(210, 210, 206))
		label("MainichiWorldMapText", "WORLD\n◦  ◦  ◦", UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), gray, 9, Enum.TextXAlignment.Center)
		block("MainichiInternationalTag", UDim2.fromOffset(59, 86), UDim2.fromOffset(35, 7), red)
		label("MainichiInternationalTitle", "国際社会の中の日本", UDim2.fromOffset(59, 86), UDim2.fromOffset(35, 7), Color3.new(1, 1, 1), 4, Enum.TextXAlignment.Center)
		label("MainichiInternationalStories", "■ 平和への貢献\n■ 経済の安定\n■ 国際協力の推進", UDim2.fromOffset(59, 94), UDim2.fromOffset(36, 20), ink, 5)
		block("MainichiWeatherHeader", UDim2.fromOffset(5, 118), UDim2.fromOffset(41, 7), ink)
		label("MainichiWeatherTitle", "きょうの天気", UDim2.fromOffset(6, 118), UDim2.fromOffset(39, 7), Color3.new(1, 1, 1), 5)
		label("MainichiWeatherRows", "東京 ☀ 12°  大阪 ☁ 14°\n名古屋 ☀ 13°  福岡 ☂ 16°", UDim2.fromOffset(5, 126), UDim2.fromOffset(54, 17), ink, 4)
		block("MainichiFocusHeader", UDim2.fromOffset(61, 118), UDim2.fromOffset(34, 7), red)
		label("MainichiFocusTitle", "今週の注目", UDim2.fromOffset(61, 118), UDim2.fromOffset(34, 7), Color3.new(1, 1, 1), 5)
		label("MainichiFocusStories", "■ 年末の経済動向\n■ 冬の観光シーズン", UDim2.fromOffset(61, 126), UDim2.fromOffset(35, 17), ink, 4)
		block("MainichiBackFooter", UDim2.fromOffset(5, 145), UDim2.new(1, -10, 0, 5), red)
		label("MainichiBackFooterText", "毎日新聞   Mainichi Shimbun", UDim2.fromOffset(6, 144), UDim2.new(1, -12, 0, 7), Color3.new(1, 1, 1), 5, Enum.TextXAlignment.Center)
	end
end

local tokyoTimesNewspaper = tokyoTimesModel:FindFirstChild("Newspaper")
if tokyoTimesNewspaper and tokyoTimesNewspaper:IsA("BasePart") then
	tokyoTimesNewspaper.Position = newspaper.Position + Vector3.new(2, 0, 0)
	for _, descendant in ipairs(tokyoTimesNewspaper:GetDescendants()) do
		if descendant:IsA("BillboardGui") and descendant.Name == "NewspaperFloatingLabel" then
			descendant.Adornee = tokyoTimesNewspaper
			local label = descendant:FindFirstChild("LabelBackground")
				and descendant.LabelBackground:FindFirstChild("ProductName")
			if label and label:IsA("TextLabel") then
				label.Text = "Tokyo Times\n東京タイムズ (Tokyo Taimuzu)"
			end
		elseif descendant:IsA("SurfaceGui") then
			buildTokyoTimesPage(descendant)
		end
	end
end
local mainichiNewsModel = periodicalsNewspaper:Clone()
mainichiNewsModel.Name = "Mainichi News Newspaper"
mainichiNewsModel.Parent = bookProductsArea

local mainichiNewspaper = mainichiNewsModel:FindFirstChild("Newspaper")
if mainichiNewspaper and mainichiNewspaper:IsA("BasePart") then
	mainichiNewspaper.Name = "MainichiNewspaper"
	mainichiNewspaper.Position = newspaper.Position + Vector3.new(4, 0, 0)
	for _, descendant in ipairs(mainichiNewspaper:GetDescendants()) do
		if descendant:IsA("BillboardGui") and descendant.Name == "NewspaperFloatingLabel" then
			descendant.Name = "MainichiNewsFloatingLabel"
			descendant.Adornee = mainichiNewspaper
			local label = descendant:FindFirstChild("LabelBackground")
				and descendant.LabelBackground:FindFirstChild("ProductName")
			if label and label:IsA("TextLabel") then
				label.Text = "Mainichi News\n毎日新聞 (Mainichi Shimbun)"
			end
		elseif descendant:IsA("SurfaceGui") then
			buildMainichiPage(descendant)
		end
	end
end

local function addBookSpineDesign(bookPart, title, backgroundColor, accentColor, textColor)
	local side = Instance.new("SurfaceGui")
	side.Name = "BookRightSpine"
	side.Face = Enum.NormalId.Left
	side.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	side.PixelsPerStud = 100
	side.LightInfluence = 1
	side.Parent = bookPart

	local spine = Instance.new("Frame")
	spine.Name = "SpineDesign"
	spine.Size = UDim2.fromScale(1, 1)
	spine.BackgroundColor3 = backgroundColor
	spine.BorderSizePixel = 0
	spine.Parent = side

	local topStripe = Instance.new("Frame")
	topStripe.Name = "SpineAccent"
	topStripe.Size = UDim2.new(1, 0, 0, 4)
	topStripe.BackgroundColor3 = accentColor
	topStripe.BorderSizePixel = 0
	topStripe.Parent = spine

	local titleLabel = Instance.new("TextLabel")
	titleLabel.Name = "SpineTitle"
	titleLabel.Position = UDim2.new(0, 0, 0, 6)
	titleLabel.Size = UDim2.new(1, 0, 1, -12)
	titleLabel.BackgroundTransparency = 1
	titleLabel.Font = Enum.Font.GothamBold
	titleLabel.Text = title
	titleLabel.TextColor3 = textColor
	titleLabel.TextScaled = true
	titleLabel.TextWrapped = true
	titleLabel.Parent = spine
end

addBookSpineDesign(
	magazineCover,
	utf8.char(0x65E5) .. "\n" .. utf8.char(0x672C) .. "\n" .. utf8.char(0x30E9) .. "\n" .. utf8.char(0x30A4) .. "\n" .. utf8.char(0x30D5),
	Color3.fromRGB(205, 24, 40),
	Color3.fromRGB(241, 145, 169),
	Color3.fromRGB(255, 247, 231)
)
addBookSpineDesign(
	newspaper,
	utf8.char(0x671D) .. "\n" .. utf8.char(0x65E5) .. "\n" .. utf8.char(0x65B0) .. "\n" .. utf8.char(0x805E),
	Color3.fromRGB(248, 246, 239),
	Color3.fromRGB(179, 28, 33),
	Color3.fromRGB(35, 35, 33)
)
if tokyoTimesNewspaper then
	addBookSpineDesign(
		tokyoTimesNewspaper,
		utf8.char(0x6771) .. "\n" .. utf8.char(0x4EAC) .. "\n" .. utf8.char(0x30BF) .. "\n" .. utf8.char(0x30A4) .. "\n" .. utf8.char(0x30E0) .. "\n" .. utf8.char(0x30BA),
		Color3.fromRGB(248, 246, 239),
		Color3.fromRGB(181, 25, 31),
		Color3.fromRGB(24, 24, 23)
	)
end
if mainichiNewspaper then
	addBookSpineDesign(
		mainichiNewspaper,
		utf8.char(0x6BCE) .. "\n" .. utf8.char(0x65E5) .. "\n" .. utf8.char(0x65B0) .. "\n" .. utf8.char(0x805E),
		Color3.fromRGB(250, 248, 241),
		Color3.fromRGB(190, 22, 30),
		Color3.fromRGB(23, 23, 22)
	)
end

local journeyJapan, gourmetNippon
do
	local template = magazineCover
	local rgb = Color3.fromRGB
	local wine, ink, paper = rgb(128, 4, 40), rgb(24, 19, 23), rgb(255, 250, 246)
	local pink, blush, scarlet = rgb(255, 139, 166), rgb(255, 203, 214), rgb(214, 41, 24)

	-- Layout in 200 x 300 print coordinates, shared by the physical issue and previews.
	local function draw(parent, back, source)
		local page = Instance.new("Frame")
		page.Name = source .. "Art"
		page.Size = UDim2.fromScale(1, 1)
		page.BackgroundColor3 = paper
		page.BorderSizePixel = 0
		page.ClipsDescendants = true
		page.ZIndex = if parent:IsA("GuiObject") then parent.ZIndex else 1
		page.Parent = parent

		local function printBlock(name, x, y, w, h, color, text, angle)
			local item = Instance.new(if text then "TextLabel" else "Frame")
			item.Name = name
			item.Position = UDim2.fromScale(x / 200, y / 300)
			item.Size = UDim2.fromScale(w / 200, h / 300)
			item.Rotation = angle or 0
			item.BorderSizePixel = 0
			item.ZIndex = page.ZIndex
			if text then
				item.BackgroundTransparency = 1
				item.Text = text
				item.Font = Enum.Font.GothamBold
				item.TextScaled = true
				item.TextColor3 = color
			else
				item.BackgroundColor3 = color
			end
			item.Parent = page
			return item
		end
		local function branch(x, y, direction)
			printBlock("Branch", x, y, 69, 2, rgb(88, 39, 46), nil, direction * 14)
			for i = 0, 6 do
				local size = 12 + (i % 3) * 4
				local px = x + i * 9
				local py = y + direction * (i - 3) * 2.3 - size / 2 + (i % 2 * 10 - 5)
				printBlock("Sakura", px, py, size, size, if i % 2 == 0 then pink else blush, "✿", i * 25)
				printBlock("Stamen", px + size * 0.33, py + size * 0.33, size * 0.34, size * 0.34, wine, "✳")
			end
		end
		if source == "GourmetNippon" then
			local blue, red, gold = rgb(4, 48, 112), rgb(181, 13, 28), rgb(247, 177, 48)
			local function oval(name, x, y, w, h, color)
				local shape = printBlock(name, x, y, w, h, color)
				local corner = Instance.new("UICorner")
				corner.CornerRadius = UDim.new(0.5, 0)
				corner.Parent = shape
			end
			if back then
				printBlock("Title", 7, 6, 66, 17, blue, "グルメ日本")
				printBlock("RomanTitle", 7, 24, 68, 7, red, "GOURMET NIPPON")
				printBlock("Rule", 80, 19, 51, 1, blue)
				for i = 0, 22 do
					printBlock("Barcode", 144 + i * 2, 7, 0.6 + i * 3 % 5 * 0.25, 19, ink)
				end
				printBlock("IssueCode", 140, 26, 53, 6, ink, "9 772367 003674")
				branch(81, 63, -1)
				branch(126, 69, 1)
				branch(126, 91, -1)
				printBlock("Tagline", 25, 112, 150, 22, ink, "日本の“おいしい”")
				printBlock("Tagline", 30, 137, 140, 21, ink, "をもっと身近に。")
				printBlock("Brush", 34, 165, 126, 3, red, nil, -4)
				for _, p in ipairs({{6, 45}, {25, 37}, {1, 186}, {22, 199}, {2, 213}, {169, 187}}) do
					printBlock("Maple", p[1], p[2], 28, 28, if p[1] > 20 then gold else red, "✷", p[2])
				end
				for i = 1, 7 do
					printBlock("Petal", 8 + i * 63 % 174, 178 + i * 29 % 68, 9, 6, pink, "◆", -32)
				end
				for i = 1, 6 do
					printBlock("GoldWave", 23 + i * 22, 271 - i * 9, 42, 42, gold, "◎")
				end
			else
				printBlock("Banner", 0, 0, 200, 21, blue)
				printBlock("Topics", 6, 4, 141, 12, paper, "グルメ・レシピ・カフェ・食のトレンド")
				printBlock("IssueBox", 155, 0, 45, 21, red)
				printBlock("Issue", 159, 4, 37, 12, paper, "No.367")
				printBlock("Title", 4, 23, 192, 50, blue, "グルメ日本")
				printBlock("RomanTitle", 8, 74, 184, 12, red, "──  G O U R M E T   N I P P O N  ──")
				printBlock("Year", 10, 91, 30, 11, blue, "2025")
				printBlock("Month", 8, 101, 34, 27, red, "12")
				printBlock("IssueMonth", 14, 129, 22, 9, blue, "月号")
				printBlock("Rule", 50, 93, 1, 44, red)
				printBlock("Feature", 60, 90, 91, 25, ink, "日本の味")
				printBlock("Underline", 59, 116, 94, 2, gold, nil, -3)
				printBlock("Deck", 57, 122, 104, 10, ink, "～全国の美味しいもの～")
				local sky = printBlock("Sky", 0, 134, 200, 70, paper)
				local gradient = Instance.new("UIGradient")
				gradient.Rotation = 90
				gradient.Color = ColorSequence.new(Color3.new(1, 1, 1), rgb(110, 181, 230))
				gradient.Parent = sky
				for i = 0, 10 do
					printBlock("Fuji", 95 - i * 5, 140 + 4 * i, 9 + i * 10, 5,
						if i < 3 then paper else rgb(103 - i * 5, 175 - i * 6, 239 - i * 5))
				end
				for i, line in ipairs({"ご当地グルメ", "人気の和食", "話題のスイーツ"}) do
					printBlock("Bullet", 10, 136 + i * 12, 6, 6, ({red, blue, gold})[i])
					printBlock("Contents", 19, 134 + i * 12, 52, 10, ink, line).TextXAlignment = Enum.TextXAlignment.Left
				end
				branch(125, 94, -1)
				printBlock("Shop", 145, 144, 55, 73, rgb(110, 55, 29))
				for i = 0, 5 do printBlock("Timber", 145 + i * 10, 143, 3, 69, ink) end
				printBlock("Roof", 125, 128, 78, 10, ink, nil, -32)
				printBlock("Curtain", 155, 153, 25, 34, red)
				printBlock("ShopSign", 157, 157, 21, 25, paper, "食")
				oval("Lantern", 184, 144, 15, 28, gold)
				printBlock("Table", 0, 208, 200, 33, rgb(191, 127, 83))
				oval("Bowl", 74, 192, 72, 57, blue)
				oval("Rim", 64, 186, 91, 44, paper)
				oval("Broth", 67, 189, 85, 38, rgb(186, 82, 21))
				for i = 0, 3 do
					printBlock("Noodles", 77, 193 + i * 6, 65, 7, gold, "～～～～～～")
				end
				oval("Egg", 82, 204, 21, 14, paper)
				oval("Yolk", 87, 206, 11, 9, gold)
				printBlock("Scallions", 103, 196, 22, 16, rgb(91, 143, 32), "✿✿")
				printBlock("FishCake", 124, 205, 14, 13, blush, "◎")
				oval("Tray", 2, 215, 78, 25, ink)
				for i = 0, 1 do
					oval("Rice", 15 + i * 27, 218 + i * 4, 28, 14, paper)
					oval("Sushi", 12 + i * 27, 213 + i * 4, 32, 12, if i == 0 then scarlet else rgb(255, 133, 62))
				end
				oval("Cup", 162, 210, 29, 25, paper)
				oval("GreenTea", 164, 212, 25, 8, rgb(127, 132, 42))
				oval("Saucer", 123, 242, 67, 17, paper)
				oval("MatchaRoll", 136, 226, 45, 28, rgb(119, 145, 37))
				oval("Cream", 141, 232, 22, 20, paper)
				printBlock("Strawberry", 145, 235, 14, 15, red, "♥")
				printBlock("Badge", 8, 241, 27, 11, red)
				printBlock("Special", 10, 242, 23, 9, paper, "特集")
				printBlock("Headline", 7, 253, 96, 17, ink, "和のグルメ旅")
				printBlock("Subtitle", 7, 271, 93, 9, ink, "～食でめぐる日本の魅力～")
			end
			for i = 0, 12 do
				local y = 296 - i * (if back then 4.2 else 2.2)
				printBlock("Ribbon", 44 + i * 12, y, 12, 300 - y, blue)
				printBlock("Trim", 44 + i * 12, y + 5, 12, 2, gold)
				if y < 292 then printBlock("Band", 44 + i * 12, y + 7, 12, 293 - y, red) end
			end
			return page
		end
		if back then
			printBlock("Title", 6, 6, 57, 17, wine, "旅の日本")
			printBlock("RomanTitle", 6, 24, 63, 6, wine, "TABINO NIPPON")
			printBlock("Rule", 73, 19, 56, 1, wine)
			for i = 0, 22 do
				printBlock("Barcode", 144 + 2 * i, 7, 0.6 + (i * 7 % 5) * 0.25, 19, ink)
			end
			printBlock("IssueCode", 140, 26, 53, 6, ink, "9 772941 002945")
			branch(126, 62, 1)
			branch(77, 64, -1)
			branch(127, 87, -1)
			printBlock("Travel", 31, 113, 132, 24, ink, "旅で出会う、")
			printBlock("Japan", 43, 142, 127, 23, ink, "日本の魅力。")
			printBlock("Brush", 43, 172, 112, 3, scarlet, nil, -4)
			branch(3, 227, 1)
			branch(2, 258, -1)
			for _, point in ipairs({{16, 68}, {174, 129}, {13, 171}, {149, 193}, {93, 224}, {64, 204}}) do
				printBlock("Petal", point[1], point[2], 10, 6, pink, "◆", -36)
			end
		else
			printBlock("Banner", 0, 0, 200, 21, wine)
			printBlock("Topics", 7, 4, 129, 12, paper, "旅・観光・絶景・グルメ・文化")
			printBlock("Divider", 157, 3, 1, 15, paper)
			printBlock("Issue", 161, 4, 35, 12, paper, "No.294")
			printBlock("Title", 4, 21, 192, 52, wine, "旅の日本")
			printBlock("RomanTitle", 5, 74, 190, 12, wine, "──  T A B I N O   N I P P O N  ──")
			printBlock("Year", 10, 94, 30, 10, wine, "2025")
			printBlock("Month", 8, 104, 34, 24, wine, "12")
			printBlock("IssueMonth", 14, 129, 22, 9, wine, "月号")
			printBlock("Rule", 50, 94, 1, 44, wine)
			printBlock("Feature", 61, 92, 110, 26, ink, "日本の旅")
			printBlock("Deck", 57, 120, 117, 10, ink, "～見つける、まだ知らない日本～")
			local sky = printBlock("Sky", 0, 142, 200, 80, paper)
			local gradient = Instance.new("UIGradient")
			gradient.Rotation = 90
			gradient.Color = ColorSequence.new(Color3.new(1, 1, 1), rgb(112, 187, 251))
			gradient.Parent = sky
			-- Widen the snowy summit into layered blue foothills.
			for i = 0, 15 do
				local half = 5 + i * 5.5
				local color = if i < 3 then paper else rgb(103 - i * 4, 174 - i * 4, 240 - i * 4)
				printBlock("Fuji", 111 - half, 157 + i * 3.6, half * 2, 4, color)
			end
			for i = 1, 5 do
				printBlock("Snow", 90 + i * 7, 162, 2, 13 + i % 3 * 4, paper, nil, (3 - i) * 18)
			end
			for i, line in ipairs({"おすすめの旅行先", "絶景スポット", "ご当地グルメ"}) do
				printBlock("Bullet", 10, 137 + i * 11, 5, 5, wine)
				printBlock("Contents", 19, 135 + i * 11, 60, 9, ink, line).TextXAlignment = Enum.TextXAlignment.Left
			end
			printBlock("Shore", 0, 211, 200, 10, rgb(36, 100, 88))
			local lake = printBlock("Lake", 0, 221, 200, 34, paper)
			local water = Instance.new("UIGradient")
			water.Rotation = 90
			water.Color = ColorSequence.new(rgb(63, 153, 224), Color3.new(1, 1, 1))
			water.Parent = lake
			for i = 0, 9 do
				printBlock("Ripple", 12 + i * 16, 224 + i * 7 % 23, 14, 0.8, paper)
			end
			for _, x in ipairs({78, 106}) do
				printBlock("GatePost", x, 203, 5, 34, scarlet)
				printBlock("Foot", x, 232, 5, 5, ink)
			end
			printBlock("Lintel", 70, 210, 49, 3, scarlet)
			printBlock("Crossbar", 69, 202, 51, 4, scarlet)
			printBlock("Cap", 67, 200, 55, 2, ink)
			printBlock("Shrine", 163, 197, 37, 42, paper)
			for x = 164, 196, 10 do printBlock("Pillar", x, 197, 4, 42, scarlet) end
			printBlock("Eaves", 150, 193, 50, 6, scarlet)
			printBlock("Roof", 146, 181, 52, 10, ink, nil, -19)
			printBlock("Railing", 151, 231, 49, 4, scarlet)
			branch(125, 145, -1)
			branch(0, 203, -1)
			branch(128, 249, 1)
			printBlock("Badge", 10, 238, 26, 11, wine)
			printBlock("Special", 12, 239, 22, 9, paper, "特集")
			printBlock("Seasons", 8, 251, 93, 16, ink, "四季の絶景")
			printBlock("Subtitle", 8, 268, 103, 9, ink, "～日本の美しい風景をめぐる～")
		end
		for i = 0, 6 do
			printBlock("Wave", i * 23, 279, 29, 27, blush, "◎")
		end
		for i = 0, 12 do
			local y = 294 - i * (if back then 4 else 2.3)
			printBlock("Ribbon", 57 + i * 11, y, 11, 300 - y, wine)
			printBlock("Trim", 57 + i * 11, y + 6, 11, 2, paper)
		end
		return page
	end

	local function createIssue(title, source, offset)
		local model = Instance.new("Model")
		model.Name = title .. " Magazine"
		local part = template:Clone()
		part:ClearAllChildren()
		part.Name = source
		part.Position = template.Position + Vector3.new(offset, 0, 0)
		part.Parent = model
		-- A cosmetic failure must never interrupt showroom setup.
		local ok, err = pcall(function()
			for _, face in ipairs({Enum.NormalId.Front, Enum.NormalId.Back}) do
				local gui = Instance.new("SurfaceGui")
				gui.Name = "Magazine" .. face.Name .. "Cover"
				gui.Face = face
				gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
				gui.PixelsPerStud = 100
				gui.LightInfluence = 1
				draw(gui, face == Enum.NormalId.Back, source)
				gui.Parent = part
			end

			-- Publish the finished artwork so the UI needs no separate cover module.
			local preview = part.MagazineFrontCover[source .. "Art"]:Clone()
			preview.Name = source .. "Preview"
			preview.AnchorPoint = Vector2.new(0.5, 0.5)
			preview.Position = UDim2.fromScale(0.5, 0.5)
			local ratio = Instance.new("UIAspectRatioConstraint")
			ratio.AspectRatio = 2 / 3
			ratio.Parent = preview
			preview.Parent = ReplicatedStorage
		end)
		if not ok then warn("Could not draw " .. title, err) end
		model.Parent = template.Parent.Parent
		return part
	end
	journeyJapan = createIssue("Journey Japan", "JourneyJapan", 2)
	gourmetNippon = createIssue("Gourmet Nippon", "GourmetNippon", 4)
end
addProductFloatingLabel(journeyJapan, "JourneyJapanFloatingLabel", "Journey Japan\n旅の日本 (Tabi no Nippon)")
addBookSpineDesign(journeyJapan, "旅\nの\n日\n本", Color3.fromRGB(129, 4, 39),
	Color3.fromRGB(255, 177, 193), Color3.fromRGB(255, 249, 244))

addProductFloatingLabel(gourmetNippon, "GourmetNipponFloatingLabel", "Gourmet Nippon\nグルメ日本")
addBookSpineDesign(gourmetNippon, "グ\nル\nメ\n日\n本", Color3.fromRGB(7, 51, 116),
	Color3.fromRGB(246, 175, 46), Color3.fromRGB(255, 250, 242))

-- Shade across the book's thickness with two broad seams for small canvases.
local paperBands = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
	ColorSequenceKeypoint.new(0.29, Color3.fromRGB(163, 156, 145)),
	ColorSequenceKeypoint.new(0.38, Color3.new(1, 1, 1)),
	ColorSequenceKeypoint.new(0.66, Color3.fromRGB(175, 169, 158)),
	ColorSequenceKeypoint.new(0.75, Color3.new(1, 1, 1)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(228, 223, 213)),
})

-- Build once per title. Both ends share the spine trim and recessed paper shading.
local function pageBlock(book)
	local spine = book:FindFirstChild("BookRightSpine")
	local design = spine and spine:FindFirstChild("SpineDesign")
	local trim = if design then design.BackgroundColor3 else book.Color
	local ivory = Color3.fromRGB(255, 249, 231)
	local shadow = Color3.fromRGB(171, 149, 120)
	return ColorSequence.new({
		ColorSequenceKeypoint.new(0, trim),
		ColorSequenceKeypoint.new(0.07, trim),
		ColorSequenceKeypoint.new(0.09, shadow),
		ColorSequenceKeypoint.new(0.16, ivory),
		ColorSequenceKeypoint.new(0.35, book.Color),
		ColorSequenceKeypoint.new(0.38, ivory),
		ColorSequenceKeypoint.new(0.62, book.Color),
		ColorSequenceKeypoint.new(0.65, ivory),
		ColorSequenceKeypoint.new(0.84, ivory),
		ColorSequenceKeypoint.new(0.91, shadow),
		ColorSequenceKeypoint.new(0.93, trim),
		ColorSequenceKeypoint.new(1, trim),
	})
end

local function addBookPaperEdge(bookPart, face, colors)
	local edgeGui = Instance.new("SurfaceGui")
	edgeGui.Name = "BookPaperEdge" .. face.Name
	edgeGui.Face = face
	edgeGui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	edgeGui.PixelsPerStud = 100
	edgeGui.LightInfluence = 1
	edgeGui.Parent = bookPart

	local paper = Instance.new("Frame")
	paper.Name = "PaperEdge"
	paper.Size = UDim2.fromScale(1, 1)
	paper.BackgroundColor3 = if face == Enum.NormalId.Right then bookPart.Color else Color3.new(1, 1, 1)
	paper.BorderSizePixel = 0
	paper.Parent = edgeGui

	local bands = Instance.new("UIGradient")
	bands.Color = colors
	bands.Rotation = if face == Enum.NormalId.Right then 0 else 90
	bands.Parent = paper
end

local function addBookPaperEdges(book)
	local ends = pageBlock(book)
	addBookPaperEdge(book, Enum.NormalId.Right, paperBands)
	addBookPaperEdge(book, Enum.NormalId.Top, ends)
	addBookPaperEdge(book, Enum.NormalId.Bottom, ends)
end

for _, bookPart in ipairs({magazineCover, newspaper, tokyoTimesNewspaper, mainichiNewspaper, journeyJapan, gourmetNippon}) do
	if bookPart and bookPart:IsA("BasePart") then
		addBookPaperEdges(bookPart)
	end
end

do
	local titles = require(script.Parent.BookCarry).AgeSpecificBooks
	for index, title in ipairs(titles) do
		local model = Instance.new("Model")
		model.Name = title.Name
		local book = Instance.new("Part")
		book.Name = title.Source
		book.Size = magazineCover.Size
		book.Material = Enum.Material.Fabric
		book.Color = paperColor
		book.Anchored = true
		book.CanTouch = false
		book:SetAttribute("BlankCover", title.BlankCover)
		book:SetAttribute("CoverImage", title.ImageAssetId)
		book.CFrame = bookProductsFloor.CFrame * CFrame.new(
			32 + ((index - 1) % 3 - 1) * 4,
			(bookProductsFloor.Size.Y + book.Size.Y) / 2, -7 + math.floor((index - 1) / 3) * 4
		)
		book.Parent = model
		model.PrimaryPart = book
		if title.Spine then
			book:SetAttribute("CoverSource", title.Source)
			book:AddTag("AdventureBookCover")
			local workbook = title.Source == "ICanDoItWorkBook"
			addBookSpineDesign(book, title.Spine,
				if title.SpineColor then Color3.fromHex(title.SpineColor) elseif workbook then Color3.fromRGB(27, 94, 182) else Color3.fromRGB(118, 55, 150),
				if title.Trim then Color3.fromHex(title.Trim) elseif workbook then Color3.fromRGB(255, 202, 45) else Color3.fromRGB(251, 99, 160),
				Color3.fromRGB(255, 250, 225))
		elseif title.Source == "SeaCreaturesEncyclopedia" or title.Source == "PlantEncyclopedia" then
			book:SetAttribute("CoverSource", title.Source)
			book:AddTag("AdventureBookCover")
			local sea = title.Source == "SeaCreaturesEncyclopedia"
			addBookSpineDesign(book, if sea then "う\nみ\nの\nい\nき\nも\nの\nず\nか\nん" else "し\nょ\nく\nぶ\nつ\nず\nか\nん",
				if sea then Color3.fromRGB(25, 90, 179) else Color3.fromRGB(61, 136, 46),
				if sea then Color3.fromRGB(247, 59, 133) else Color3.fromRGB(255, 203, 52),
				Color3.fromRGB(255, 250, 225))
		elseif title.Source == "AnimalEncyclopedia" then
			book:SetAttribute("CoverSource", title.Source)
			book:AddTag("AdventureBookCover")
			addBookSpineDesign(book, "ど\nう\nぶ\nつ\nず\nか\nん", Color3.fromRGB(37, 139, 65),
				Color3.fromRGB(255, 149, 24), Color3.fromRGB(255, 250, 225))
		elseif title.Source == "DreamAdventure" or title.Source == "MyAdventureJourney" or title.Source == "StrawberryForest" then
			-- The tag follows physical copies into shelves, tools and deliveries.
			book:SetAttribute("CoverSource", title.Source)
			book:AddTag("AdventureBookCover")
			local journey = title.Source == "MyAdventureJourney"
			local forest = title.Source == "StrawberryForest"
			local spine = if forest then "ゆ\nめ\nみ\nる\nい\nち\nご\nの\n森"
				elseif journey then "ぼ\nく\nの\nぼ\nう\nけ\nん\nの\n旅" else "ゆ\nめ\nを\nか\nな\nえ\nる"
			addBookSpineDesign(book, spine, if forest then Color3.fromRGB(219, 36, 114) else Color3.fromRGB(105, 35, 130),
				if forest then Color3.fromRGB(160, 209, 73) elseif journey then Color3.fromRGB(108, 203, 255) else Color3.fromRGB(255, 201, 75),
				Color3.fromRGB(255, 249, 231))
		end
		addBookPaperEdges(book)
		addProductFloatingLabel(book, "AgeSpecificBookLabel", title.Name)
		local label = book.AgeSpecificBookLabel
		label.Size = UDim2.fromScale(3.8, 1)
		label.LabelBackground.ProductName.TextScaled = true
		model.Parent = bookProductsArea
	end
end

local function buildBlocked(plot)
	if plot:GetAttribute("ShopOpen") ~= false then
		return "Close the shop at the computer before building."
	end
	if (plot:GetAttribute("ActiveCustomerVisits") or 0) > 0 then
		return "Wait for customers to leave or use Empty Shop at the computer."
	end
	return nil
end

local function isFurnitureShowroomArea(area)
	return area == furnitureLand or area == bookProductsArea
end

-- Rotate the area's compass so its DOWN edge points toward Land1 (+X).
local furnitureOrientation = CFrame.Angles(0, math.rad(90), 0)
local function orientOffset(offset)
	return furnitureOrientation:VectorToWorldSpace(offset)
end

local woodenDoorSlidingPartNames = {
	WoodenDoorLeaf = true,
	WoodenDoorLeafStile = true,
	WoodenDoorLeafRail = true,
	WoodenDoorShojiPaper = true,
	WoodenDoorLowerPanel = true,
	WoodenDoorGridVertical = true,
	WoodenDoorGridHorizontal = true,
}

local boundWindowAnimationModels = setmetatable({}, {__mode = "k"})
local closeWindowForMoveCallbacks = setmetatable({}, {__mode = "k"})
local refreshWindowAnimationCallbacks = setmetatable({}, {__mode = "k"})

local function bindWindowSlideAnimation(windowModel)
	if boundWindowAnimationModels[windowModel] then
		local refreshAnimation = refreshWindowAnimationCallbacks[windowModel]
		if refreshAnimation then
			refreshAnimation()
		end
		return
	end
	local movingSide = tonumber(windowModel:GetAttribute("WindowSlideMovingSide")) or -1
	local slideDistance = tonumber(windowModel:GetAttribute("WindowSlideDistance")) or 1.5
	local movableParts = {}
	local modelPivot = windowModel:GetPivot()
	for _, descendant in ipairs(windowModel:GetDescendants()) do
		if descendant:IsA("BasePart") then
			descendant.CanTouch = true
			local direction = descendant:GetAttribute("WindowSlideDirection")
			local closedLocalCFrame = descendant:GetAttribute("WindowSlideClosedLocalCFrame")
			if windowModel.Name == "Wooden Door" and woodenDoorSlidingPartNames[descendant.Name] then
				closedLocalCFrame = modelPivot:ToObjectSpace(descendant.CFrame)
				direction = if closedLocalCFrame.Position.X < 0 then 1 else -1
				descendant:SetAttribute("WindowSlideDirection", direction)
				descendant:SetAttribute("WindowSlideClosedLocalCFrame", closedLocalCFrame)
			end
			if typeof(direction) == "number" then
				local closedCFrame = if typeof(closedLocalCFrame) == "CFrame"
					then modelPivot * closedLocalCFrame
					else descendant.CFrame
				descendant.CFrame = closedCFrame
				table.insert(movableParts, {
					Part = descendant,
					Direction = direction,
					ClosedCFrame = closedCFrame,
				})
			end
		end
	end
	if #movableParts == 0 then
		return
	end
	boundWindowAnimationModels[windowModel] = true
	local isOpen = false
	local nextSideToOpen = movingSide
	local openSide = nil
	local lastTouchTime = 0
	local slideTweenInfo = TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local activeSlideTweens = {}
	local function cancelSlideTween(part)
		local activeTween = activeSlideTweens[part]
		if activeTween then
			activeSlideTweens[part] = nil
			activeTween:Cancel()
		end
	end
	local function tweenSlidePart(movingPart, targetCFrame)
		local part = movingPart.Part
		cancelSlideTween(part)
		local tween = TweenService:Create(part, slideTweenInfo, {CFrame = targetCFrame})
		activeSlideTweens[part] = tween
		tween.Completed:Connect(function()
			if activeSlideTweens[part] == tween then
				activeSlideTweens[part] = nil
			end
		end)
		tween:Play()
	end
	refreshWindowAnimationCallbacks[windowModel] = function()
		local currentPivot = windowModel:GetPivot()
		for _, movingPart in ipairs(movableParts) do
			local closedLocalCFrame = movingPart.Part:GetAttribute("WindowSlideClosedLocalCFrame")
			if typeof(closedLocalCFrame) == "CFrame" then
				cancelSlideTween(movingPart.Part)
				movingPart.ClosedCFrame = currentPivot * closedLocalCFrame
				movingPart.Part.CFrame = movingPart.ClosedCFrame
			end
		end
		isOpen = false
		nextSideToOpen = movingSide
		openSide = nil
		windowModel:SetAttribute("Open", false)
		windowModel:SetAttribute("OpenSide", nil)
	end
	windowModel:SetAttribute("Open", false)
	windowModel:SetAttribute("OpenSide", nil)
	local function openWindow(hit, requestedSide, isCustomer)
		local player
		local ancestor = hit
		while ancestor and not player do
			if ancestor:IsA("Model") then
				player = Players:GetPlayerFromCharacter(ancestor)
			end
			ancestor = ancestor.Parent
		end
		local now = os.clock()
		if not isCustomer and (not player or now - lastTouchTime < 0.9
			or windowModel:GetAttribute("CustomerUsingDoor")) then
			return
		end
		lastTouchTime = now
		if isOpen then
			closeWindowForMoveCallbacks[windowModel](true)
			return
		end

		openSide = if typeof(requestedSide) == "number" then requestedSide else nextSideToOpen
		isOpen = true
		land1SoundEvent:FireAllClients("DoorOpen", windowModel)
		if windowModel.Name == "Wooden Door" then
			windowModel:SetAttribute("DoorOpenReadyAt", os.clock() + slideTweenInfo.Time)
		end
		windowModel:SetAttribute("Open", true)
		windowModel:SetAttribute("OpenSide", openSide)
		for _, movingPart in ipairs(movableParts) do
			if movingPart.Direction == openSide then
				local depthOffset = tonumber(windowModel:GetAttribute("WindowSlideDepthOffset")) or -0.12
				local horizontalSlide = if windowModel.Name == "Wooden Door"
					then openSide * slideDistance
					else -openSide * slideDistance
				local localSlideOffset = Vector3.new(horizontalSlide, 0, depthOffset)
				local worldSlideOffset = windowModel:GetPivot():VectorToWorldSpace(localSlideOffset)
				local targetCFrame = movingPart.ClosedCFrame + worldSlideOffset
				tweenSlidePart(movingPart, targetCFrame)
			end
		end
	end

	closeWindowForMoveCallbacks[windowModel] = function(animateClosed)
		if not isOpen then
			return
		end
		if animateClosed then
			land1SoundEvent:FireAllClients("DoorClose", windowModel)
		end
		local sideToClose = openSide
		for _, movingPart in ipairs(movableParts) do
			if movingPart.Direction == sideToClose then
				if animateClosed then
					tweenSlidePart(movingPart, movingPart.ClosedCFrame)
				else
					cancelSlideTween(movingPart.Part)
					movingPart.Part.CFrame = movingPart.ClosedCFrame
				end
			end
		end
		isOpen = false
		nextSideToOpen = -sideToClose
		openSide = nil
		windowModel:SetAttribute("Open", false)
		windowModel:SetAttribute("OpenSide", nil)
	end
	local openForCustomer = Instance.new("BindableFunction")
	openForCustomer.Name = "OpenForCustomer"
	-- Placed clones bind their own callbacks. Cloning a BindableFunction
	-- would leave an unbound duplicate that never returns from Invoke.
	openForCustomer.Archivable = false
	openForCustomer.OnInvoke = function(rootPart, requestedSide)
		if isOpen then
			return true
		end
		openWindow(rootPart, requestedSide, true)
		return isOpen
	end
	openForCustomer.Parent = windowModel
	local closeForCustomer = Instance.new("BindableFunction")
	closeForCustomer.Name = "CloseForCustomer"
	closeForCustomer.Archivable = false
	closeForCustomer.OnInvoke = function()
		closeWindowForMoveCallbacks[windowModel](true)
		return true
	end
	closeForCustomer.Parent = windowModel

	for _, descendant in ipairs(windowModel:GetDescendants()) do
		if descendant:IsA("BasePart") then
			local isMovableWindowPart = typeof(descendant:GetAttribute("WindowSlideDirection")) == "number"
			local isMovableDoorPart = windowModel.Name == "Wooden Door" and woodenDoorSlidingPartNames[descendant.Name]
			if isMovableWindowPart or isMovableDoorPart then
				local clickedPart = descendant
				local clickDetectorName = if windowModel.Name == "Wooden Door"
					then "WoodenDoorClickDetector"
					else "WindowPanelClickDetector"
				local clickDetector = descendant:FindFirstChild(clickDetectorName)
				if not clickDetector then
					clickDetector = Instance.new("ClickDetector")
					clickDetector.Name = clickDetectorName
					clickDetector.MaxActivationDistance = 18
					clickDetector.Parent = descendant
				end
				clickDetector.MouseClick:Connect(function(player)
					local character = player.Character
					local rootPart = character and character:FindFirstChild("HumanoidRootPart")
					if rootPart then
						openWindow(rootPart, clickedPart:GetAttribute("WindowSlideDirection"))
					end
				end)
			end
		end
	end
	for _, movingPart in ipairs(movableParts) do
		movingPart.Part.CanTouch = true
	end
end

closeWindowForMoveEvent.OnServerEvent:Connect(function(player, windowModel)
	if typeof(windowModel) ~= "Instance" or not windowModel:IsA("Model")
		or (windowModel.Name ~= "Wooden Grid Door" and windowModel.Name ~= "Wooden Sliding Glass Window" and windowModel.Name ~= "Wooden Door") then
		return
	end
	local placedFurniture = windowModel:FindFirstAncestor("PlacedFurniture")
	if not placedFurniture then
		return
	end
	local area = placedFurniture.Parent
	if not area or (not isFurnitureShowroomArea(area) and buildBlocked(area)) then return end
	local character = player.Character
	local rootPart = character and character:FindFirstChild("HumanoidRootPart")
	local boundsCFrame = windowModel:GetBoundingBox()
	if rootPart and (rootPart.Position - boundsCFrame.Position).Magnitude <= 60 then
		local closeWindow = closeWindowForMoveCallbacks[windowModel]
		if closeWindow then
			closeWindow()
		end
	end
end)

local function makeWindowSlideOnTouch(windowModel, movableParts, movingSide, slideDistance)
	windowModel:SetAttribute("WindowSlideMovingSide", movingSide)
	windowModel:SetAttribute("WindowSlideDistance", slideDistance)
	local modelPivot = windowModel:GetPivot()
	for _, movingPart in ipairs(movableParts) do
		movingPart.Part:SetAttribute("WindowSlideDirection", movingPart.Direction)
		movingPart.Part:SetAttribute("WindowSlideDistance", slideDistance)
		movingPart.Part:SetAttribute("WindowSlideClosedLocalCFrame", modelPivot:ToObjectSpace(movingPart.Part.CFrame))
	end
	bindWindowSlideAnimation(windowModel)
end

local directions = {
	{Text = "UP  â†‘", Offset = Vector3.new(0, 10, -39)},
	{Text = "Shelves", Offset = Vector3.new(36, 20, -39)},
	{Text = "Lights", Offset = Vector3.new(-36, 20, -39)},
	{Text = "Walls & Floor", Offset = Vector3.new(-36, 20, 0)},
	{Text = "Doors & Windows", Offset = Vector3.new(-36, 20, 39)},
	{Text = "Unclaimed Plot Items", Offset = Vector3.new(36, 20, 0)},
	{Text = "Starter Items", Offset = Vector3.new(0, 20, 28)},
	{Text = "DOWN  â†“", Offset = Vector3.new(0, 10, 39)},
	{Text = "â†  LEFT", Offset = Vector3.new(-36, 10, 0)},
	{Text = "RIGHT  â†’", Offset = Vector3.new(36, 10, 0)},
}
for _, direction in ipairs(directions) do
	local anchor = Instance.new("Part")
	anchor.Name = direction.Text:gsub("[^%w]", "") .. "TextAnchor"
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanTouch = false
	anchor.CanQuery = false
	anchor.Transparency = 1
	anchor.Size = Vector3.new(0.1, 0.1, 0.1)
	anchor.Position = floor.Position + orientOffset(Vector3.new(direction.Offset.X, floor.Size.Y / 2 + direction.Offset.Y, direction.Offset.Z))
	anchor.Parent = furnitureLand

	local billboard = Instance.new("BillboardGui")
	billboard.Name = direction.Text:gsub("[^%w]", "") .. "FloatingText"
	billboard.Adornee = anchor
	billboard.Size = (direction.Text == "Unclaimed Plot Items" or direction.Text == "Walls & Floor" or direction.Text == "Starter Items" or direction.Text == "Doors & Windows") and UDim2.fromOffset(260, 48) or UDim2.fromOffset(180, 48)
	billboard.AlwaysOnTop = true
	billboard.MaxDistance = floatingTextMaxDistance
	billboard.Parent = furnitureLand

	local label = Instance.new("TextLabel")
	label.Name = direction.Text:gsub("[^%w]", "")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.GothamBold
	label.Text = direction.Text
	label.TextColor3 = (direction.Text == "Shelves" or direction.Text == "Lights" or direction.Text == "Walls & Floor" or direction.Text == "Doors & Windows" or direction.Text == "Unclaimed Plot Items" or direction.Text == "Starter Items") and Color3.fromRGB(255, 230, 75) or Color3.fromRGB(255, 255, 255)
	label.TextScaled = true
	label.TextStrokeColor3 = Color3.fromRGB(45, 47, 50)
	label.TextStrokeTransparency = 0.1
	label.Parent = billboard
end

local function addUnclaimedPlotItem(assetId, itemName, localOffsetZ, targetSize, localOffsetX, displayName, targetGridCellCount)
	local loadOk, loadError = pcall(function()
	local loadedAsset = AssetService:LoadAssetAsync(assetId)
	local unclaimedPlotItem
	if loadedAsset:IsA("Model") then
		unclaimedPlotItem = loadedAsset
	else
		unclaimedPlotItem = Instance.new("Model")
		loadedAsset.Parent = unclaimedPlotItem
	end

	if assetId == 16085915741 then
		for _, descendant in ipairs(unclaimedPlotItem:GetDescendants()) do
			local normalizedName = string.lower(descendant.Name):gsub("[%s%p]", "")
			if (descendant:IsA("Model") or descendant:IsA("Folder"))
				and string.find(normalizedName, "bottletrash", 1, true) then
				print("Removing nested dumpster asset object:", descendant:GetFullName())
				descendant:Destroy()
			end
		end
	end

	for _, descendant in ipairs(unclaimedPlotItem:GetDescendants()) do
		if descendant:IsA("Script") or descendant:IsA("LocalScript") or descendant:IsA("ModuleScript") then
			descendant:Destroy()
		elseif descendant:IsA("BasePart") then
			descendant.Anchored = true
			descendant.CanCollide = true
			descendant.CanTouch = false
			descendant.CanQuery = false
		end
	end

	local _, sourceSize = unclaimedPlotItem:GetBoundingBox()
	local largestDimension = math.max(sourceSize.X, sourceSize.Y, sourceSize.Z)
	if largestDimension <= 0 then
		error("Unclaimed plot item asset has no measurable size")
	end
	if not unclaimedPlotItem:FindFirstChildWhichIsA("BasePart", true) then
		error("Unclaimed plot item asset contains no visible parts")
	end
	unclaimedPlotItem:ScaleTo(targetSize / largestDimension)
	local targetCellsX, targetCellsZ
	if targetGridCellCount then
		local _, scaledSize = unclaimedPlotItem:GetBoundingBox()
		local bestScaleFactor = nil
		local bestDistance = math.huge
		for cellsX = 1, targetGridCellCount do
			if targetGridCellCount % cellsX == 0 then
				local cellsZ = targetGridCellCount / cellsX
				local minFactor = math.max(
					(cellsX - 1) * furnitureGridCellSize / scaledSize.X,
					(cellsZ - 1) * furnitureGridCellSize / scaledSize.Z
				)
				local maxFactor = math.min(
					cellsX * furnitureGridCellSize / scaledSize.X,
					cellsZ * furnitureGridCellSize / scaledSize.Z
				)
				if minFactor < maxFactor then
					local candidateFactor = math.clamp(1, minFactor + 0.001, maxFactor - 0.001)
					local distance = math.abs(candidateFactor - 1)
					if distance < bestDistance then
						bestScaleFactor = candidateFactor
						bestDistance = distance
					end
				end
			end
		end
		if bestScaleFactor then
			unclaimedPlotItem:ScaleTo(unclaimedPlotItem:GetScale() * bestScaleFactor)
			local _, fittedSize = unclaimedPlotItem:GetBoundingBox()
			targetCellsX = math.max(1, math.ceil(fittedSize.X / furnitureGridCellSize - 0.001))
			targetCellsZ = math.max(1, math.ceil(fittedSize.Z / furnitureGridCellSize - 0.001))
		else
			warn(itemName .. " cannot fit exactly into " .. tostring(targetGridCellCount) .. " grid cells without changing its proportions")
		end
	end
	unclaimedPlotItem.Name = itemName
	local boundsCFrame, boundsSize = unclaimedPlotItem:GetBoundingBox()
	local floorTopY = floor.Position.Y + floor.Size.Y / 2
	local snappedLocalX = localOffsetX or 36
	local snappedLocalZ = localOffsetZ
	if targetCellsX and targetCellsZ then
		local function snapFootprintCenter(value, cellCount)
			local centerOffset = if cellCount % 2 == 0 then 0 else furnitureGridCellSize / 2
			return centerOffset + math.round((value - centerOffset) / furnitureGridCellSize) * furnitureGridCellSize
		end
		snappedLocalX = snapFootprintCenter(snappedLocalX, targetCellsX)
		snappedLocalZ = snapFootprintCenter(snappedLocalZ, targetCellsZ)
	end
	local horizontalPosition = floor.Position + orientOffset(Vector3.new(snappedLocalX, 0, snappedLocalZ))
	local targetCenter = Vector3.new(horizontalPosition.X, floorTopY + boundsSize.Y / 2, horizontalPosition.Z)
	unclaimedPlotItem:PivotTo(unclaimedPlotItem:GetPivot() + (targetCenter - boundsCFrame.Position))
	unclaimedPlotItem.Parent = furnitureLand

	local labelAdornee = unclaimedPlotItem:FindFirstChildWhichIsA("BasePart", true)
	if labelAdornee then
		local itemLabel = Instance.new("BillboardGui")
		itemLabel.Name = itemName .. "FloatingName"
		itemLabel.Adornee = labelAdornee
		itemLabel.Size = UDim2.fromOffset(190, 36)
		itemLabel.StudsOffset = Vector3.new(0, boundsSize.Y / 2 + 0.35, 0)
		itemLabel.AlwaysOnTop = true
		itemLabel.MaxDistance = floatingTextMaxDistance
		itemLabel.Parent = unclaimedPlotItem

		local itemLabelText = Instance.new("TextLabel")
		itemLabelText.Name = itemName .. "Text"
		itemLabelText.BackgroundTransparency = 1
		itemLabelText.Size = UDim2.fromScale(1, 1)
		itemLabelText.Font = Enum.Font.GothamBold
		itemLabelText.Text = displayName or itemName
		itemLabelText.TextColor3 = Color3.fromRGB(255, 255, 255)
		itemLabelText.TextScaled = true
		itemLabelText.TextStrokeColor3 = Color3.fromRGB(55, 35, 22)
		itemLabelText.TextStrokeTransparency = 0.15
		itemLabelText.Parent = itemLabel
	end
	print("Loaded " .. itemName .. " asset " .. tostring(assetId) .. " at ", targetCenter)
end)
	if not loadOk then
		warn("Could not load " .. itemName .. " asset " .. tostring(assetId) .. ": " .. tostring(loadError))
	end
end

-- Showroom props can arrive after shelves and shop services are ready.
task.defer(addUnclaimedPlotItem, 96257169, "Dumpster", -15, 7, 36)
task.defer(addUnclaimedPlotItem, 16085915741, "Dumpster2", -5, 9, 36, "Garbage Dump")
task.defer(addUnclaimedPlotItem, 16058547817, "Trash1", 5, 7, 36, "Trash")
task.defer(addUnclaimedPlotItem, 13349422796, "Trashcans1", 15, 14, 36, "Trash Cans")
task.defer(addUnclaimedPlotItem, 9709506883, "Dirt1", 0, 7, 36, "Dirt")
task.defer(addUnclaimedPlotItem, 71682090051513, "DirtyBasket", 8, 7, 36)

-- Build helpers ship alongside this script. Missing helpers must never block
-- creation of the shelf, shop and customer services later in this file.
local function loadBuildHelper(name)
	local source = script.Parent:FindFirstChild(name)
	if not source or not source:IsA("ModuleScript") then
		warn("Build helper missing from ServerScriptService: " .. name)
		return nil
	end
	local ok, helper = pcall(require, source)
	if not ok then
		warn("Could not load " .. name .. ": " .. tostring(helper))
		return nil
	end
	local copy = source:Clone()
	copy.Name = "Build" .. name
	copy.Parent = ReplicatedStorage
	return helper
end
local WoodGrain = loadBuildHelper("WallGrain") or {
	apply = function() end,
	syncWall = function() end,
}

local cashRegister = Instance.new("Model")
cashRegister.Name = "Checkout Counter"
cashRegister.Parent = furnitureLand
local cashRegisterBase = floor.Position + orientOffset(Vector3.new(8, floor.Size.Y / 2, 39))
local registerBodyColor = Color3.fromRGB(196, 164, 128)
local registerDarkColor = Color3.fromRGB(20, 22, 28)
local registerTrimColor = Color3.fromRGB(222, 224, 222)
local function addCashRegisterPart(name, size, offset, color, material, transparency, canCollide)
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.Size = size
	part.Position = cashRegisterBase + offset
	part.Color = color
	part.Material = material or Enum.Material.SmoothPlastic
	part.Transparency = transparency or 0
	part.CanCollide = canCollide ~= false
	part.CanTouch = false
	part.CanQuery = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	WoodGrain.apply(part)
	part.Parent = cashRegister
	return part
end

local registerBodyHeight = 2.4
addCashRegisterPart("LeftCounterCabinet", Vector3.new(3.35, registerBodyHeight, 3.65), Vector3.new(-1.325, registerBodyHeight / 2, 0), registerBodyColor, Enum.Material.Wood)
addCashRegisterPart("FrontCounterPanel", Vector3.new(2.05, 1.65, 0.28), Vector3.new(1.375, 1.42, 1.82), registerBodyColor, Enum.Material.Wood)
addCashRegisterPart("RightSupportPanel", Vector3.new(0.6, registerBodyHeight, 3.7), Vector3.new(2.7, registerBodyHeight / 2, 0), registerBodyColor, Enum.Material.Wood)
addCashRegisterPart("CounterTop", Vector3.new(6, 0.2, 4), Vector3.new(0, 2.5, 0), registerTrimColor)
addCashRegisterPart("CheckoutBelt", Vector3.new(2.8, 0.035, 3.45), Vector3.new(-1.42, 2.618, 0.12), registerDarkColor, Enum.Material.SmoothPlastic)

-- A compact monitor fits in the unused front-right area of the checkout counter.
local monitorX, monitorZ = 1.5, 0.48
addCashRegisterPart("MonitorStandBase", Vector3.new(0.72, 0.06, 0.42), Vector3.new(monitorX, 2.64, monitorZ), registerDarkColor, Enum.Material.SmoothPlastic)
addCashRegisterPart("MonitorStandNeck", Vector3.new(0.14, 0.38, 0.14), Vector3.new(monitorX, 2.85, monitorZ), registerTrimColor, Enum.Material.Metal)
addCashRegisterPart("MonitorFrame", Vector3.new(1.65, 1.15, 0.12), Vector3.new(monitorX, 3.57, monitorZ), registerDarkColor, Enum.Material.SmoothPlastic)
local checkoutMonitorScreen = addCashRegisterPart(
	"MonitorScreen",
	Vector3.new(1.45, 0.93, 0.025),
	Vector3.new(monitorX, 3.57, monitorZ + 0.073),
	Color3.fromRGB(100, 158, 185),
	Enum.Material.SmoothPlastic,
	0,
	false
)
local checkoutMonitorSurface = Instance.new("SurfaceGui")
checkoutMonitorSurface.Name = "CheckoutMonitorSurface"
checkoutMonitorSurface.Face = Enum.NormalId.Back
checkoutMonitorSurface.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
checkoutMonitorSurface.PixelsPerStud = 180
checkoutMonitorSurface.LightInfluence = 0
checkoutMonitorSurface.Parent = checkoutMonitorScreen

local checkoutMonitorDisplay = Instance.new("Frame")
checkoutMonitorDisplay.Name = "MonitorDisplay"
checkoutMonitorDisplay.Size = UDim2.fromScale(1, 1)
checkoutMonitorDisplay.BackgroundColor3 = Color3.fromRGB(12, 22, 25)
checkoutMonitorDisplay.BorderSizePixel = 0
checkoutMonitorDisplay.Parent = checkoutMonitorSurface

local checkoutMonitorHeader = Instance.new("TextLabel")
checkoutMonitorHeader.Name = "CheckoutMonitorHeader"
checkoutMonitorHeader.Position = UDim2.fromScale(0.04, 0.08)
checkoutMonitorHeader.Size = UDim2.new(0.92, 0, 0.24, 0)
checkoutMonitorHeader.BackgroundTransparency = 1
checkoutMonitorHeader.Font = Enum.Font.GothamBold
checkoutMonitorHeader.Text = "TOTAL"
checkoutMonitorHeader.TextColor3 = Color3.fromRGB(190, 218, 202)
checkoutMonitorHeader.TextScaled = true
checkoutMonitorHeader.TextXAlignment = Enum.TextXAlignment.Left
checkoutMonitorHeader.Parent = checkoutMonitorDisplay

local checkoutMonitorTotal = Instance.new("TextLabel")
checkoutMonitorTotal.Name = "CheckoutMonitorTotal"
checkoutMonitorTotal.Position = UDim2.fromScale(0.04, 0.31)
checkoutMonitorTotal.Size = UDim2.new(0.92, 0, 0.45, 0)
checkoutMonitorTotal.BackgroundTransparency = 1
checkoutMonitorTotal.Font = Enum.Font.GothamBold
checkoutMonitorTotal.Text = utf8.char(165) .. "0"
checkoutMonitorTotal.TextColor3 = Color3.fromRGB(152, 255, 190)
checkoutMonitorTotal.TextScaled = true
checkoutMonitorTotal.TextXAlignment = Enum.TextXAlignment.Left
checkoutMonitorTotal.Parent = checkoutMonitorDisplay

local checkoutMonitorStatus = Instance.new("TextLabel")
checkoutMonitorStatus.Name = "CheckoutMonitorStatus"
checkoutMonitorStatus.Position = UDim2.fromScale(0.04, 0.79)
checkoutMonitorStatus.Size = UDim2.new(0.92, 0, 0.16, 0)
checkoutMonitorStatus.BackgroundTransparency = 1
checkoutMonitorStatus.Font = Enum.Font.GothamMedium
checkoutMonitorStatus.Text = "READY"
checkoutMonitorStatus.TextColor3 = Color3.fromRGB(190, 218, 202)
checkoutMonitorStatus.TextScaled = true
checkoutMonitorStatus.TextXAlignment = Enum.TextXAlignment.Left
checkoutMonitorStatus.Parent = checkoutMonitorDisplay

local registerAssetLoadOk, registerAssetLoadError = pcall(function()
	local loadedAsset = AssetService:LoadAssetAsync(4633815418)
	local registerDevice
	if loadedAsset:IsA("Model") then
		registerDevice = loadedAsset
	else
		registerDevice = Instance.new("Model")
		loadedAsset.Parent = registerDevice
	end
	registerDevice.Name = "RegisterDevice_4633815418"
	for _, descendant in ipairs(registerDevice:GetDescendants()) do
		if descendant:IsA("Script") or descendant:IsA("LocalScript") or descendant:IsA("ModuleScript") then
			descendant:Destroy()
		elseif descendant:IsA("BasePart") then
			descendant.Anchored = true
			descendant.CanCollide = true
			descendant.CanTouch = false
			descendant.CanQuery = true
		end
	end
	if not registerDevice:FindFirstChildWhichIsA("BasePart", true) then
		error("Cash register accessory contains no visible parts")
	end
	local _, sourceSize = registerDevice:GetBoundingBox()
	local fitScale = math.min(
		1,
		1.5 / math.max(sourceSize.X, 0.001),
		1.5 / math.max(sourceSize.Z, 0.001),
		1.2 / math.max(sourceSize.Y, 0.001)
	)
	if fitScale < 1 then
		registerDevice:ScaleTo(registerDevice:GetScale() * fitScale)
	end
	registerDevice:PivotTo(registerDevice:GetPivot() * CFrame.Angles(0, math.rad(-90), 0))
	local _, boundsSize = registerDevice:GetBoundingBox()
	local counterTop = cashRegister:FindFirstChild("CounterTop")
	if not counterTop or not counterTop:IsA("BasePart") then
		error("Checkout counter top is unavailable")
	end
	local targetCenter = counterTop.CFrame:PointToWorldSpace(Vector3.new(
		1.75,
		counterTop.Size.Y / 2 + boundsSize.Y / 2,
		-1.18
	))
	local boundsCFrame = registerDevice:GetBoundingBox()
	registerDevice:PivotTo(registerDevice:GetPivot() + (targetCenter - boundsCFrame.Position))
	registerDevice.Parent = cashRegister
end)
if not registerAssetLoadOk then
	warn("Could not load Cash Register asset 4633815418:", registerAssetLoadError)
end
cashRegister.PrimaryPart = cashRegister:FindFirstChild("CounterTop")

local registerLabel = Instance.new("BillboardGui")
registerLabel.Name = "CheckoutCounterFloatingName"
registerLabel.Adornee = cashRegister:FindFirstChild("CounterTop")
registerLabel.Size = UDim2.fromOffset(180, 36)
registerLabel.StudsOffset = Vector3.new(0, 0.5, 0)
registerLabel.AlwaysOnTop = true
registerLabel.MaxDistance = floatingTextMaxDistance
registerLabel.Parent = cashRegister
local registerLabelText = Instance.new("TextLabel")
registerLabelText.Name = "CheckoutCounterText"
registerLabelText.BackgroundTransparency = 1
registerLabelText.Size = UDim2.fromScale(1, 1)
registerLabelText.Font = Enum.Font.GothamBold
registerLabelText.Text = "Checkout Counter"
registerLabelText.TextColor3 = Color3.fromRGB(255, 255, 255)
registerLabelText.TextScaled = true
registerLabelText.TextStrokeColor3 = Color3.fromRGB(35, 35, 40)
registerLabelText.TextStrokeTransparency = 0.15
registerLabelText.Parent = registerLabel

task.defer(addUnclaimedPlotItem, 96617131292779, "Hammer", 39, 3, -8)

local drawerTable = Instance.new("Model")
drawerTable.Name = "Computer Table"
drawerTable.Parent = furnitureLand
local drawerTableBase = floor.Position + orientOffset(Vector3.new(0, floor.Size.Y / 2, 39))
local drawerTableWood = Color3.fromRGB(167, 140, 110)
local drawerTableDarkWood = drawerTableWood
local function addDrawerTablePart(name, size, localOffset, color)
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.Size = size
	part.Position = drawerTableBase + localOffset
	part.Color = color or drawerTableWood
	-- Keep the warm wood color without Roblox's built-in grain pattern.
	part.Material = Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	WoodGrain.apply(part)
	part.Parent = drawerTable
	return part
end

local drawerTableHeight = 3
local drawerTableTopThickness = 0.3
local drawerTableTop = addDrawerTablePart(
	"TableTop",
	Vector3.new(6, drawerTableTopThickness, 4),
	Vector3.new(0, drawerTableHeight - drawerTableTopThickness / 2, 0)
)
local deskPanelHeight = drawerTableHeight - drawerTableTopThickness
addDrawerTablePart("LeftCabinetOuterSide", Vector3.new(0.14, deskPanelHeight, 4), Vector3.new(-2.91, deskPanelHeight / 2, 0), drawerTableDarkWood)
addDrawerTablePart("LeftCabinetInnerSide", Vector3.new(0.14, deskPanelHeight, 4), Vector3.new(-1.16, deskPanelHeight / 2, 0), drawerTableDarkWood)
addDrawerTablePart("LeftCabinetBack", Vector3.new(1.9, deskPanelHeight, 0.14), Vector3.new(-2.04, deskPanelHeight / 2, -1.93), drawerTableDarkWood)
addDrawerTablePart("RightSidePanel", Vector3.new(0.18, deskPanelHeight, 4), Vector3.new(2.91, deskPanelHeight / 2, 0), drawerTableDarkWood)
addDrawerTablePart("BackApron", Vector3.new(4.05, 0.5, 0.16), Vector3.new(0.89, 2.38, -1.91), drawerTableDarkWood)
addDrawerTablePart("DrawerBox", Vector3.new(1.72, 0.42, 1.55), Vector3.new(-2.04, 2.3, 1.02), drawerTableDarkWood)
addDrawerTablePart("DrawerFront", Vector3.new(1.72, 0.48, 0.12), Vector3.new(-2.04, 2.3, 1.91))
addDrawerTablePart("CabinetDoor", Vector3.new(1.72, 1.75, 0.12), Vector3.new(-2.04, 1.12, 1.91))
for _, knobInfo in ipairs({
	{ Name = "DrawerKnob", Position = Vector3.new(-2.62, 2.3, 1.92) },
	{ Name = "CabinetKnob", Position = Vector3.new(-1.36, 1.58, 1.92) },
}) do
	local knob = Instance.new("Part")
	knob.Name = knobInfo.Name
	knob.Shape = Enum.PartType.Ball
	knob.Anchored = true
	knob.Size = Vector3.new(0.16, 0.16, 0.16)
	knob.Position = drawerTableBase + knobInfo.Position
	knob.Color = Color3.fromRGB(90, 89, 78)
	knob.Material = Enum.Material.Metal
	knob.Parent = drawerTable
end
drawerTable.PrimaryPart = drawerTableTop

local computerUsePrompt = Instance.new("ProximityPrompt")
computerUsePrompt.Name = "BookProductsUsePrompt"
computerUsePrompt.ActionText = "Use"
computerUsePrompt.ObjectText = "Computer"
computerUsePrompt.KeyboardKeyCode = Enum.KeyCode.E
computerUsePrompt.GamepadKeyCode = Enum.KeyCode.ButtonX
computerUsePrompt.HoldDuration = 0
computerUsePrompt.MaxActivationDistance = 10
computerUsePrompt.RequiresLineOfSight = false
computerUsePrompt.UIOffset = Vector2.new(0, -28)
computerUsePrompt.Parent = drawerTableTop

local computerAssetLoadOk, computerAssetLoadError = pcall(function()
	local loadedAsset = AssetService:LoadAssetAsync(8471668468)
	local computerTopAsset
	if loadedAsset:IsA("Model") then
		computerTopAsset = loadedAsset
	else
		computerTopAsset = Instance.new("Model")
		loadedAsset.Parent = computerTopAsset
	end
	computerTopAsset.Name = "ComputerAsset_8471668468"
	for _, descendant in ipairs(computerTopAsset:GetDescendants()) do
		if descendant:IsA("Script") or descendant:IsA("LocalScript") or descendant:IsA("ModuleScript") then
			descendant:Destroy()
		elseif descendant:IsA("BasePart") then
			descendant.Anchored = true
			descendant.CanCollide = true
			descendant.CanTouch = false
			descendant.CanQuery = false
		end
	end
	if not computerTopAsset:FindFirstChildWhichIsA("BasePart", true) then
		error("Computer table asset contains no visible parts")
	end
	local _, assetSize = computerTopAsset:GetBoundingBox()
	local fitScale = math.min(
		1,
		2.8 / math.max(assetSize.X, 0.001),
		2.8 / math.max(assetSize.Z, 0.001),
		2.5 / math.max(assetSize.Y, 0.001)
	)
	if fitScale < 1 then
		computerTopAsset:ScaleTo(computerTopAsset:GetScale() * fitScale)
	end
	computerTopAsset:PivotTo(computerTopAsset:GetPivot() * CFrame.Angles(0, math.rad(180), 0))
	local assetBoundsCFrame, fittedAssetSize = computerTopAsset:GetBoundingBox()
	local assetTopCenter = Vector3.new(
		drawerTableBase.X,
		drawerTableBase.Y + drawerTableHeight + fittedAssetSize.Y / 2 + 0.02,
		drawerTableBase.Z
	)
	computerTopAsset:PivotTo(computerTopAsset:GetPivot() + (assetTopCenter - assetBoundsCFrame.Position))
	computerTopAsset.Parent = drawerTable
end)
if not computerAssetLoadOk then
	warn("Could not load Computer Table asset 8471668468:", computerAssetLoadError)
end

local drawerTableLabel = Instance.new("BillboardGui")
drawerTableLabel.Name = "ComputerTableFloatingName"
drawerTableLabel.Adornee = drawerTableTop
drawerTableLabel.Size = UDim2.fromOffset(190, 36)
drawerTableLabel.StudsOffset = Vector3.new(0, 1.8, 0)
drawerTableLabel.AlwaysOnTop = true
drawerTableLabel.MaxDistance = floatingTextMaxDistance
drawerTableLabel.Parent = drawerTable
local drawerTableLabelText = Instance.new("TextLabel")
drawerTableLabelText.Name = "ComputerTableText"
drawerTableLabelText.BackgroundTransparency = 1
drawerTableLabelText.Size = UDim2.fromScale(1, 1)
drawerTableLabelText.Font = Enum.Font.GothamBold
drawerTableLabelText.Text = "Computer Table"
drawerTableLabelText.TextColor3 = Color3.fromRGB(255, 255, 255)
drawerTableLabelText.TextScaled = true
drawerTableLabelText.TextStrokeColor3 = Color3.fromRGB(55, 35, 22)
drawerTableLabelText.TextStrokeTransparency = 0.15
drawerTableLabelText.Parent = drawerTableLabel

local productAreaComputer = drawerTable:Clone()
productAreaComputer.Name = "Computer Table"
productAreaComputer.Parent = bookProductsArea
local productAreaComputerTop = productAreaComputer:FindFirstChild("TableTop")
if productAreaComputerTop and productAreaComputerTop:IsA("BasePart") then
	productAreaComputer.PrimaryPart = productAreaComputerTop
	productAreaComputer:PivotTo(CFrame.new(
		bookProductsFloor.Position
			+ Vector3.new(-13, bookProductsFloor.Size.Y / 2 + drawerTableHeight - drawerTableTopThickness / 2, -44)
	))
end

local floor1StarterItems = {
}
local floor2StarterItems = {
}
local floor3StarterItems = {
}
local floor4StarterItems = {
}
local cleanableStarterItems = {}
for _, itemInfo in ipairs(floor1StarterItems) do
	table.insert(cleanableStarterItems, itemInfo)
end
for _, itemInfo in ipairs(floor2StarterItems) do
	table.insert(cleanableStarterItems, itemInfo)
end
for _, itemInfo in ipairs(floor3StarterItems) do
	table.insert(cleanableStarterItems, itemInfo)
end
for _, itemInfo in ipairs(floor4StarterItems) do
	table.insert(cleanableStarterItems, itemInfo)
end
local function loadCleanedStarterItems(player)
	local cached = cleanedStarterItemsByUserId[player.UserId]
	if cached then
		return cached
	end
	local ok, savedItems = pcall(function()
		return cleanedStarterItemsStore:GetAsync(tostring(player.UserId))
	end)
	if not ok then
		warn("Could not load cleaned starter items for " .. player.Name .. ":", savedItems)
		return nil
	end
	local cleanedItems = {}
	if type(savedItems) == "table" then
		for _, itemInfo in ipairs(cleanableStarterItems) do
			local cleanKey = itemInfo.CleanKey or itemInfo.Name
			cleanedItems[cleanKey] = savedItems[cleanKey] == true
		end
	end
	cleanedStarterItemsByUserId[player.UserId] = cleanedItems
	return cleanedItems
end

local function saveCleanedStarterItem(player, itemName)
	if not loadCleanedStarterItems(player) then
		return false
	end
	local ok, updatedItems = pcall(function()
		return cleanedStarterItemsStore:UpdateAsync(tostring(player.UserId), function(current)
			local merged = {}
			if type(current) == "table" then
				for _, itemInfo in ipairs(cleanableStarterItems) do
					local cleanKey = itemInfo.CleanKey or itemInfo.Name
					merged[cleanKey] = current[cleanKey] == true
				end
			end
			merged[itemName] = true
			return merged
		end)
	end)
	if not ok then
		warn("Could not save cleaned starter item " .. itemName .. " for " .. player.Name .. ":", updatedItems)
		return false
	end
	cleanedStarterItemsByUserId[player.UserId] = updatedItems
	return true
end

local function applyCleanedStarterItems(plot, player)
	local cleanedItems = loadCleanedStarterItems(player)
	if not cleanedItems then
		return false
	end
	for _, floorName in ipairs({"Square1", "Square3", "Square2", "Square4"}) do
		local floor = plot:FindFirstChild(floorName)
		if not floor then
			return false
		end
		local folderName = floorName == "Square1" and "Floor1StarterItems"
			or (floorName == "Square3" and "Floor2StarterItems"
			or (floorName == "Square2" and "Floor3StarterItems" or "Floor4StarterItems"))
		local itemsFolder = floor:WaitForChild(folderName, 60)
		if not itemsFolder then
			return false
		end
		for _, item in ipairs(itemsFolder:GetChildren()) do
			local cleanKey = item:GetAttribute("CleanKey")
			if cleanKey and cleanedItems[cleanKey] then
				item:Destroy()
			end
		end
	end
	return true
end

local function canPlayerCleanPlotItem(plot, player)
	local ownerUserId = plot:GetAttribute("OwnerUserId")
	return ownerUserId ~= nil and ownerUserId ~= 0 and ownerUserId == player.UserId
end

local function addCleanInteraction(item, plot, itemInfo, floorNumber)
	local cleanKey = itemInfo.CleanKey or itemInfo.Name
	item:SetAttribute("CleanKey", cleanKey)
	local promptPart = item:FindFirstChildWhichIsA("BasePart", true)
	if not promptPart then
		return
	end
	local cleanPrompt = Instance.new("ProximityPrompt")
	cleanPrompt.Name = "CleanPrompt"
	cleanPrompt.ActionText = "Clean"
	cleanPrompt.ObjectText = itemInfo.Label
	cleanPrompt.HoldDuration = 0.35
	cleanPrompt.MaxActivationDistance = 10
	cleanPrompt.RequiresLineOfSight = false
	cleanPrompt.Enabled = true
	cleanPrompt:SetAttribute("RequiredSpaceProgress", math.max(0, (floorNumber or 1) - 1))
	cleanPrompt.Parent = promptPart
	cleanPrompt.Triggered:Connect(function(player)
		local requiredProgress = tonumber(cleanPrompt:GetAttribute("RequiredSpaceProgress")) or 0
		local spaceProgress = tonumber(plot:GetAttribute("Land1SpaceProgress")) or 0
		if item.Parent and not item:GetAttribute("CleaningInProgress")
			and canPlayerCleanPlotItem(plot, player)
			and spaceProgress >= requiredProgress then
			item:SetAttribute("CleaningInProgress", true)
			cleanPrompt.Enabled = false
			land1SoundEvent:FireAllClients("Clean", item)
			local cleanedItems = loadCleanedStarterItems(player)
			if not cleanedItems then
				cleanedItems = {}
				cleanedStarterItemsByUserId[player.UserId] = cleanedItems
			end
			cleanedItems[cleanKey] = true
			task.spawn(saveCleanedStarterItem, player, cleanKey)
			task.delay(1.2, function()
				if item.Parent then
					item:Destroy()
				end
			end)
		end
	end)
end

local function resetFloor1StarterItems(plot)
	local floor1 = plot:FindFirstChild("Square1")
	local floorPart = floor1 and floor1:FindFirstChild("SquareFloor")
	if not floorPart or not floorPart:IsA("BasePart") then
		return
	end
	local oldItems = floor1:FindFirstChild("Floor1StarterItems")
	if oldItems then
		oldItems:Destroy()
	end
	local itemsFolder = Instance.new("Folder")
	itemsFolder.Name = "Floor1StarterItems"
	itemsFolder.Parent = floor1
	local floorTopY = floorPart.Position.Y + floorPart.Size.Y / 2
	local plotXSign = plot:GetAttribute("PlotXSign") or 1
	for _, itemInfo in ipairs(floor1StarterItems) do
		local sourceItem = furnitureLand:FindFirstChild(itemInfo.Name)
		if sourceItem and sourceItem:IsA("Model") then
			local item = sourceItem:Clone()
			for _, descendant in ipairs(item:GetDescendants()) do
				if descendant:IsA("BillboardGui") then
					descendant:Destroy()
				end
			end
			local boundsCFrame, boundsSize = item:GetBoundingBox()
			local gateRelativeOffset = Vector3.new(
				itemInfo.Offset.X * plotXSign,
				itemInfo.Offset.Y,
				itemInfo.Offset.Z * plotXSign
			)
			local horizontalPosition = floorPart.Position + gateRelativeOffset
			local targetCenter = Vector3.new(horizontalPosition.X, floorTopY + boundsSize.Y / 2, horizontalPosition.Z)
			item:PivotTo(item:GetPivot() + (targetCenter - boundsCFrame.Position))
			item.Parent = itemsFolder
			addCleanInteraction(item, plot, itemInfo, 1)
		end
	end
end

for plotNumber = 1, 6 do
	local plot = land:FindFirstChild("Land1Plot" .. plotNumber)
	if plot then
		local applyItemsFunction = Instance.new("BindableFunction")
		applyItemsFunction.Name = "ApplySavedCleanedStarterItems"
		applyItemsFunction.Parent = plot
		applyItemsFunction.OnInvoke = function(player)
			return applyCleanedStarterItems(plot, player)
		end
		local resetItemsEvent = Instance.new("BindableEvent")
		resetItemsEvent.Name = "ResetFloor1StarterItems"
		resetItemsEvent.Parent = plot
		resetItemsEvent.Event:Connect(function()
			resetFloor1StarterItems(plot)
		end)
		resetFloor1StarterItems(plot)
	end
end

local function resetFloor2StarterItems(plot)
	local floor2 = plot:FindFirstChild("Square3")
	local floorPart = floor2 and floor2:FindFirstChild("SquareFloor")
	if floorPart and floorPart:IsA("BasePart") then
		local oldItems = floor2:FindFirstChild("Floor2StarterItems")
		if oldItems then
			oldItems:Destroy()
		end
		local itemsFolder = Instance.new("Folder")
		itemsFolder.Name = "Floor2StarterItems"
		itemsFolder.Parent = floor2
		local floorTopY = floorPart.Position.Y + floorPart.Size.Y / 2
		local plotXSign = plot:GetAttribute("PlotXSign") or 1
		local gateFrontX = plot:GetAttribute("PlotGateFrontX")
		local gateCenterZ = plot:GetAttribute("PlotGateCenterZ")
		for _, itemInfo in ipairs(floor2StarterItems) do
			local sourceItem = furnitureLand:FindFirstChild(itemInfo.Name)
			if sourceItem and sourceItem:IsA("Model") then
				local item = sourceItem:Clone()
				if itemInfo.TargetSize then
					local _, currentSize = item:GetBoundingBox()
					local largestDimension = math.max(currentSize.X, currentSize.Y, currentSize.Z)
					if largestDimension > 0 then
						item:ScaleTo(item:GetScale() * itemInfo.TargetSize / largestDimension)
					end
				end
				if plotXSign == -1 then
					item:PivotTo(item:GetPivot() * CFrame.Angles(0, math.pi, 0))
				end
				if itemInfo.Name == "Dumpster2" then
					item:PivotTo(item:GetPivot() * CFrame.Angles(0, math.pi, 0))
				end
				for _, descendant in ipairs(item:GetDescendants()) do
					if descendant:IsA("BillboardGui") then
						descendant:Destroy()
					end
				end
				local boundsCFrame, boundsSize = item:GetBoundingBox()
				local horizontalPosition
				if typeof(gateFrontX) == "number" and typeof(gateCenterZ) == "number" then
					horizontalPosition = Vector3.new(
						gateFrontX + plotXSign * itemInfo.ForwardFromGate,
						floorPart.Position.Y,
						gateCenterZ + plotXSign * itemInfo.AwayFromGate
					)
				else
					horizontalPosition = floorPart.Position
				end
				local targetCenter = Vector3.new(horizontalPosition.X, floorTopY + boundsSize.Y / 2, horizontalPosition.Z)
				item:PivotTo(item:GetPivot() + (targetCenter - boundsCFrame.Position))
				item.Parent = itemsFolder
				addCleanInteraction(item, plot, itemInfo, 2)
			end
		end
	end
end

for plotNumber = 1, 6 do
	local plot = land:FindFirstChild("Land1Plot" .. plotNumber)
	if plot then
		local resetItemsEvent = Instance.new("BindableEvent")
		resetItemsEvent.Name = "ResetFloor2StarterItems"
		resetItemsEvent.Parent = plot
		resetItemsEvent.Event:Connect(function()
			resetFloor2StarterItems(plot)
		end)
		resetFloor2StarterItems(plot)
	end
end

local function resetFloor3StarterItems(plot)
	local floor3 = plot and plot:FindFirstChild("Square2")
	local floorPart = floor3 and floor3:FindFirstChild("SquareFloor")
	if floorPart and floorPart:IsA("BasePart") then
		local oldItems = floor3:FindFirstChild("Floor3StarterItems")
		if oldItems then
			oldItems:Destroy()
		end
		local itemsFolder = Instance.new("Folder")
		itemsFolder.Name = "Floor3StarterItems"
		itemsFolder.Parent = floor3
		local floorTopY = floorPart.Position.Y + floorPart.Size.Y / 2
		local plotXSign = plot:GetAttribute("PlotXSign") or 1
		local gateFrontX = plot:GetAttribute("PlotGateFrontX")
		local gateCenterZ = plot:GetAttribute("PlotGateCenterZ")
		local outerWallX = plot:GetAttribute("PlotOuterWallX")
		for _, itemInfo in ipairs(floor3StarterItems) do
			local sourceItem = furnitureLand:FindFirstChild(itemInfo.Name)
			if sourceItem and sourceItem:IsA("Model") then
				local item = sourceItem:Clone()
				if plotXSign == -1 then
					item:PivotTo(item:GetPivot() * CFrame.Angles(0, math.pi, 0))
				end
				for _, descendant in ipairs(item:GetDescendants()) do
					if descendant:IsA("BillboardGui") then
						descendant:Destroy()
					end
				end
				local boundsCFrame, boundsSize = item:GetBoundingBox()
				local horizontalPosition = floorPart.Position
				if typeof(gateFrontX) == "number" and typeof(gateCenterZ) == "number" then
					local targetX = gateFrontX + plotXSign * (itemInfo.ForwardFromGate or 0)
					if itemInfo.TouchTallWall and typeof(outerWallX) == "number" then
						local xHalfExtent = math.abs(boundsCFrame.RightVector.X) * boundsSize.X / 2
							+ math.abs(boundsCFrame.UpVector.X) * boundsSize.Y / 2
							+ math.abs(boundsCFrame.LookVector.X) * boundsSize.Z / 2
						targetX = outerWallX - plotXSign * xHalfExtent
					end
					horizontalPosition = Vector3.new(
						targetX,
						floorPart.Position.Y,
						gateCenterZ + plotXSign * itemInfo.AwayFromGate
					)
				end
				local targetCenter = Vector3.new(horizontalPosition.X, floorTopY + boundsSize.Y / 2, horizontalPosition.Z)
				item:PivotTo(item:GetPivot() + (targetCenter - boundsCFrame.Position))
				item.Parent = itemsFolder
				addCleanInteraction(item, plot, itemInfo, 3)
			end
		end
	end
end

for plotNumber = 1, 6 do
	local plot = land:FindFirstChild("Land1Plot" .. plotNumber)
	if plot then
		local resetItemsEvent = Instance.new("BindableEvent")
		resetItemsEvent.Name = "ResetFloor3StarterItems"
		resetItemsEvent.Parent = plot
		resetItemsEvent.Event:Connect(function()
			resetFloor3StarterItems(plot)
		end)
		resetFloor3StarterItems(plot)
	end
end

local function resetFloor4StarterItems(plot)
	local floor4 = plot and plot:FindFirstChild("Square4")
	local floorPart = floor4 and floor4:FindFirstChild("SquareFloor")
	if floorPart and floorPart:IsA("BasePart") then
		local oldItems = floor4:FindFirstChild("Floor4StarterItems")
		if oldItems then
			oldItems:Destroy()
		end
		local itemsFolder = Instance.new("Folder")
		itemsFolder.Name = "Floor4StarterItems"
		itemsFolder.Parent = floor4
		local floorTopY = floorPart.Position.Y + floorPart.Size.Y / 2
		local plotXSign = plot:GetAttribute("PlotXSign") or 1
		local gateFrontX = plot:GetAttribute("PlotGateFrontX")
		local gateCenterZ = plot:GetAttribute("PlotGateCenterZ")
		for _, itemInfo in ipairs(floor4StarterItems) do
			local sourceItem = furnitureLand:FindFirstChild(itemInfo.Name)
			if sourceItem and sourceItem:IsA("Model") then
				local item = sourceItem:Clone()
				if plotXSign == -1 then
					item:PivotTo(item:GetPivot() * CFrame.Angles(0, math.pi, 0))
				end
				for _, descendant in ipairs(item:GetDescendants()) do
					if descendant:IsA("BillboardGui") then
						descendant:Destroy()
					end
				end
				local boundsCFrame, boundsSize = item:GetBoundingBox()
				local horizontalPosition = floorPart.Position
				if typeof(gateFrontX) == "number" and typeof(gateCenterZ) == "number" then
					horizontalPosition = Vector3.new(
						gateFrontX + plotXSign * itemInfo.ForwardFromGate,
						floorPart.Position.Y,
						gateCenterZ + plotXSign * itemInfo.AwayFromGate
					)
				end
				local targetCenter = Vector3.new(horizontalPosition.X, floorTopY + boundsSize.Y / 2, horizontalPosition.Z)
				item:PivotTo(item:GetPivot() + (targetCenter - boundsCFrame.Position))
				item.Parent = itemsFolder
				addCleanInteraction(item, plot, itemInfo, 4)
			end
		end
	end
end

for plotNumber = 1, 6 do
	local plot = land:FindFirstChild("Land1Plot" .. plotNumber)
	if plot then
		local resetItemsEvent = Instance.new("BindableEvent")
		resetItemsEvent.Name = "ResetFloor4StarterItems"
		resetItemsEvent.Parent = plot
		resetItemsEvent.Event:Connect(function()
			resetFloor4StarterItems(plot)
		end)
		resetFloor4StarterItems(plot)
	end
end

local singleGlassWindow = Instance.new("Model")
singleGlassWindow.Name = "Wooden Sliding Glass Window"
singleGlassWindow.Parent = furnitureLand
local windowWidth = 6
local windowHeight = 4.2
local windowBase = floor.Position + orientOffset(Vector3.new(-36, floor.Size.Y / 2, 31))
local windowCenterY = windowHeight / 2
local windowFrameColor = Color3.fromRGB(196, 164, 128)
local windowGlassColor = Color3.fromRGB(205, 217, 222)
local frameDepth = 0.3
local windowScale = Vector3.new(4 / windowWidth, 3 / windowHeight, 0.5 / frameDepth)

local function addWindowPart(name, size, localOffset, color, material, transparency)
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.Size = Vector3.new(size.X * windowScale.X, size.Y * windowScale.Y, size.Z * windowScale.Z)
	local scaledOffset = Vector3.new(localOffset.X * windowScale.X, localOffset.Y * windowScale.Y, localOffset.Z * windowScale.Z)
	part.CFrame = CFrame.new(windowBase + furnitureOrientation:VectorToWorldSpace(scaledOffset)) * furnitureOrientation
	part.Color = color
	part.Material = material
	part.Transparency = transparency or 0
	WoodGrain.apply(part)
	part.Parent = singleGlassWindow
	return part
end

for _, xSign in ipairs({-1, 1}) do
	addWindowPart("WindowSideFrame", Vector3.new(0.2, windowHeight, frameDepth), Vector3.new(xSign * (windowWidth / 2 - 0.1), windowCenterY, 0), windowFrameColor, Enum.Material.Wood)
end
local windowTopFrame
for _, ySign in ipairs({-1, 1}) do
	local horizontalFrame = addWindowPart("WindowHorizontalFrame", Vector3.new(windowWidth, 0.2, frameDepth), Vector3.new(0, windowCenterY + ySign * (windowHeight / 2 - 0.1), 0), windowFrameColor, Enum.Material.Wood)
	if ySign > 0 then
		windowTopFrame = horizontalFrame
	end
end

local paneWidth = 2.72
local paneHeight = windowHeight - 0.52
local singleWindowSlidingParts = {}
for _, xSign in ipairs({-1, 1}) do
	local glassPane = addWindowPart("GlassPane", Vector3.new(paneWidth, paneHeight, 0.06), Vector3.new(xSign * 1.42, windowCenterY, -0.015), windowGlassColor, Enum.Material.Glass, 0.35)
	table.insert(singleWindowSlidingParts, {Part = glassPane, Direction = xSign})
	for _, ySign in ipairs({-1, 1}) do
		local rail = addWindowPart("SlidingSashRail", Vector3.new(paneWidth, 0.08, 0.12), Vector3.new(xSign * 1.42, windowCenterY + ySign * (paneHeight / 2 - 0.04), -0.06), windowFrameColor, Enum.Material.Wood)
		table.insert(singleWindowSlidingParts, {Part = rail, Direction = xSign})
	end
	for _, xOffset in ipairs({-paneWidth / 2 + 0.04, paneWidth / 2 - 0.04}) do
		local stile = addWindowPart("SlidingSashStile", Vector3.new(0.08, paneHeight, 0.12), Vector3.new(xSign * 1.42 + xOffset, windowCenterY, -0.06), windowFrameColor, Enum.Material.Wood)
		table.insert(singleWindowSlidingParts, {Part = stile, Direction = xSign})
	end
end
addWindowPart("CenterMullion", Vector3.new(0.16, paneHeight + 0.12, 0.24), Vector3.new(0, windowCenterY, -0.07), windowFrameColor, Enum.Material.Wood)
addWindowPart("WindowHandle", Vector3.new(0.08, 0.38, 0.1), Vector3.new(2.48, windowCenterY, -0.17), Color3.fromRGB(75, 78, 82), Enum.Material.Metal)
makeWindowSlideOnTouch(singleGlassWindow, singleWindowSlidingParts, -1, 1.42)

local windowLabel = Instance.new("BillboardGui")
windowLabel.Name = "WoodenGlassWindowFloatingName"
windowLabel.Adornee = windowTopFrame
windowLabel.Size = UDim2.fromOffset(160, 32)
windowLabel.StudsOffset = Vector3.new(0, 0.15, 0)
windowLabel.AlwaysOnTop = true
windowLabel.MaxDistance = floatingTextMaxDistance
windowLabel.Parent = singleGlassWindow
local windowLabelText = Instance.new("TextLabel")
windowLabelText.Name = "WoodenGlassWindowText"
windowLabelText.BackgroundTransparency = 1
windowLabelText.Size = UDim2.fromScale(1, 1)
windowLabelText.Font = Enum.Font.GothamBold
windowLabelText.Text = "Wooden Sliding Glass Window"
windowLabelText.TextColor3 = Color3.fromRGB(255, 255, 255)
windowLabelText.TextScaled = true
windowLabelText.TextStrokeColor3 = Color3.fromRGB(55, 35, 22)
windowLabelText.TextStrokeTransparency = 0.15
windowLabelText.Parent = windowLabel

local woodenWindow = Instance.new("Model")
woodenWindow.Name = "Wooden Grid Door"
woodenWindow.Parent = furnitureLand
local woodenWindowBase = floor.Position + orientOffset(Vector3.new(-43, floor.Size.Y / 2, 31))
local woodenWindowWood = Color3.fromRGB(196, 164, 128)
local woodenWindowGlass = Color3.fromRGB(218, 228, 229)
local function addWoodenWindowPart(name, size, localOffset, color, material, transparency)
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.Size = size
	part.CFrame = CFrame.new(woodenWindowBase + furnitureOrientation:VectorToWorldSpace(localOffset)) * furnitureOrientation
	part.Color = color
	part.Material = material
	part.Transparency = transparency or 0
	WoodGrain.apply(part)
	part.Parent = woodenWindow
	return part
end

local woodenWindowWidth = 4
local woodenWindowHeight = 3
local woodenWindowCenterY = woodenWindowHeight / 2
local woodenWindowFrameThickness = 0.14
local woodenWindowDepth = 0.5
for _, xSign in ipairs({-1, 1}) do
	addWoodenWindowPart("WoodenWindowSideFrame", Vector3.new(woodenWindowFrameThickness, woodenWindowHeight, woodenWindowDepth), Vector3.new(xSign * (woodenWindowWidth / 2 - woodenWindowFrameThickness / 2), woodenWindowCenterY, 0), woodenWindowWood, Enum.Material.Wood)
end
local woodenWindowTopFrame
for _, ySign in ipairs({-1, 1}) do
	local horizontalFrame = addWoodenWindowPart("WoodenWindowTopBottomFrame", Vector3.new(woodenWindowWidth, woodenWindowFrameThickness, woodenWindowDepth), Vector3.new(0, woodenWindowCenterY + ySign * (woodenWindowHeight / 2 - woodenWindowFrameThickness / 2), 0), woodenWindowWood, Enum.Material.Wood)
	if ySign > 0 then
		woodenWindowTopFrame = horizontalFrame
	end
end

local woodenPaneWidth = 1.78
local woodenPaneHeight = 2.7
local woodenWindowSlidingParts = {}
for _, xSign in ipairs({-1, 1}) do
	local paneCenterX = xSign * 0.98
	local glassPane = addWoodenWindowPart("GlassPane", Vector3.new(woodenPaneWidth, woodenPaneHeight, 0.06), Vector3.new(paneCenterX, woodenWindowCenterY, -0.02), woodenWindowGlass, Enum.Material.Glass, 0.32)
	table.insert(woodenWindowSlidingParts, {Part = glassPane, Direction = xSign})
	for _, faceSign in ipairs({-1, 1}) do
		for _, localX in ipairs({-0.55, 0.55}) do
			local gridBar = addWoodenWindowPart("WoodenWindowGridVertical", Vector3.new(0.04, woodenPaneHeight, 0.07), Vector3.new(paneCenterX + localX, woodenWindowCenterY, faceSign * 0.05), woodenWindowWood, Enum.Material.Wood)
			table.insert(woodenWindowSlidingParts, {Part = gridBar, Direction = xSign})
		end
		for _, yOffset in ipairs({-0.45, 0.45}) do
			local gridBar = addWoodenWindowPart("WoodenWindowGridHorizontal", Vector3.new(woodenPaneWidth, 0.04, 0.07), Vector3.new(paneCenterX, woodenWindowCenterY + yOffset, faceSign * 0.05), woodenWindowWood, Enum.Material.Wood)
			table.insert(woodenWindowSlidingParts, {Part = gridBar, Direction = xSign})
		end
	end
end
addWoodenWindowPart("WoodenWindowCenterDivider", Vector3.new(0.16, woodenPaneHeight + 0.12, woodenWindowDepth), Vector3.new(0, woodenWindowCenterY, 0), woodenWindowWood, Enum.Material.Wood)
makeWindowSlideOnTouch(woodenWindow, woodenWindowSlidingParts, -1, 1.96)

local woodenWindowLabel = Instance.new("BillboardGui")
woodenWindowLabel.Name = "WoodenWindowFloatingName"
woodenWindowLabel.Adornee = woodenWindowTopFrame
woodenWindowLabel.Size = UDim2.fromOffset(160, 32)
woodenWindowLabel.StudsOffset = Vector3.new(0, 0.35, 0)
woodenWindowLabel.AlwaysOnTop = true
woodenWindowLabel.MaxDistance = floatingTextMaxDistance
woodenWindowLabel.Parent = woodenWindow
local woodenWindowLabelText = Instance.new("TextLabel")
woodenWindowLabelText.Name = "WoodenWindowText"
woodenWindowLabelText.BackgroundTransparency = 1
woodenWindowLabelText.Size = UDim2.fromScale(1, 1)
woodenWindowLabelText.Font = Enum.Font.GothamBold
woodenWindowLabelText.Text = "Wooden Grid Door"
woodenWindowLabelText.TextColor3 = Color3.fromRGB(255, 255, 255)
woodenWindowLabelText.TextScaled = true
woodenWindowLabelText.TextStrokeColor3 = Color3.fromRGB(55, 35, 22)
woodenWindowLabelText.TextStrokeTransparency = 0.15
woodenWindowLabelText.Parent = woodenWindowLabel

local woodenWindowPreview = woodenWindow:Clone()
woodenWindowPreview.Parent = shelfPreviewModels
local woodenGlassWindowPreview = singleGlassWindow:Clone()
woodenGlassWindowPreview.Parent = shelfPreviewModels

local wallWoodColors = {
	Color3.fromRGB(196, 164, 128),
	Color3.fromRGB(196, 164, 128),
	Color3.fromRGB(196, 164, 128),
}
local function addWoodWallPlanks(wallModel, wallCenter, wallHeight, plankCount, wallWidth, wallThickness)
	wallWidth = wallWidth or 2
	wallThickness = wallThickness or 0.5
	local plankGap = 0.02
	local plankHeight = (wallHeight - plankGap * (plankCount - 1)) / plankCount
	local wallBottom = wallCenter.Y - wallHeight / 2
	local firstPlankCenterY = wallBottom + plankHeight / 2
	local topPlank
	for plankIndex = 1, plankCount do
		local plank = Instance.new("Part")
		plank.Name = "HorizontalWoodPlank"
		plank.Anchored = true
		plank.Size = Vector3.new(wallWidth, plankHeight, wallThickness)
		local plankY = firstPlankCenterY + (plankIndex - 1) * (plankHeight + plankGap)
		plank.CFrame = CFrame.new(wallCenter.X, plankY, wallCenter.Z) * furnitureOrientation
		plank.Color = wallWoodColors[((plankIndex - 1) % #wallWoodColors) + 1]
		plank:SetAttribute("WallBaseColor", plank.Color)
		plank.Material = Enum.Material.SmoothPlastic
		WoodGrain.apply(plank)
		plank.Parent = wallModel
		topPlank = plank
	end
	return topPlank
end

local shortWall = Instance.new("Model")
shortWall.Name = "Wooden Short Wall"
shortWall.Parent = furnitureLand
	local shortWallHeight = 5
local shortWallPosition = floor.Position + orientOffset(Vector3.new(-36, floor.Size.Y / 2 + shortWallHeight / 2, 8))
local shortWallPart = addWoodWallPlanks(shortWall, shortWallPosition, shortWallHeight, 1, 4, 0.1)

local shortWallLabel = Instance.new("BillboardGui")
shortWallLabel.Name = "ShortWallFloatingName"
shortWallLabel.Adornee = shortWallPart
shortWallLabel.Size = UDim2.fromOffset(150, 36)
shortWallLabel.StudsOffset = Vector3.new(0, 0.6, 0)
shortWallLabel.AlwaysOnTop = true
shortWallLabel.MaxDistance = floatingTextMaxDistance
shortWallLabel.Parent = shortWall
local shortWallLabelText = Instance.new("TextLabel")
shortWallLabelText.Name = "ShortWallText"
shortWallLabelText.BackgroundTransparency = 1
shortWallLabelText.Size = UDim2.fromScale(1, 1)
shortWallLabelText.Font = Enum.Font.GothamBold
shortWallLabelText.Text = "Wooden Short Wall"
shortWallLabelText.TextColor3 = Color3.fromRGB(255, 255, 255)
shortWallLabelText.TextScaled = true
shortWallLabelText.TextStrokeColor3 = Color3.fromRGB(55, 35, 22)
shortWallLabelText.TextStrokeTransparency = 0.15
shortWallLabelText.Parent = shortWallLabel

local tallWall = Instance.new("Model")
tallWall.Name = "Wooden Tall Wall"
tallWall.Parent = furnitureLand
local tallWallHeight = 10
local tallWallPosition = floor.Position + orientOffset(Vector3.new(-36, floor.Size.Y / 2 + tallWallHeight / 2, 13))
local tallWallWindowOpeningHeight = 3
local tallWallSectionHeight = (tallWallHeight - tallWallWindowOpeningHeight) / 2
local tallWallWindowPanel
local tallWallBottomPanel = addWoodWallPlanks(
		tallWall,
		tallWallPosition - Vector3.new(0, tallWallWindowOpeningHeight / 2 + tallWallSectionHeight / 2, 0),
		tallWallSectionHeight,
		1,
		4,
		0.1
)
tallWallBottomPanel.Name = "DoorOpeningLowerPanel"
tallWallWindowPanel = addWoodWallPlanks(
	tallWall,
	tallWallPosition,
	tallWallWindowOpeningHeight,
	1,
	4,
	0.1
)
tallWallWindowPanel.Name = "WindowOpeningPanel"
local tallWallDoorUpperHeight = 1.5
local tallWallTopHeight = tallWallSectionHeight - tallWallDoorUpperHeight
local tallWallDoorUpperPanel = addWoodWallPlanks(
	tallWall,
	tallWallPosition + Vector3.new(0, tallWallWindowOpeningHeight / 2 + tallWallDoorUpperHeight / 2, 0),
	tallWallDoorUpperHeight,
	1,
	4,
	0.1
)
tallWallDoorUpperPanel.Name = "DoorOpeningUpperPanel"
addWoodWallPlanks(
	tallWall,
	tallWallPosition + Vector3.new(0, tallWallHeight / 2 - tallWallTopHeight / 2, 0),
	tallWallTopHeight,
	1,
	4,
	0.1
)
local function setTallWallWindowOpening(wall, isOpen)
	local panel = wall:FindFirstChild("WindowOpeningPanel", true)
	if panel and panel:IsA("BasePart") then
		panel.Transparency = if isOpen then 1 else 0
		panel.CanCollide = not isOpen
		panel.CanTouch = not isOpen
		panel.CanQuery = not isOpen
		WoodGrain.syncWall(panel)
	end
	wall:SetAttribute("HasWindow", isOpen)
end
local function setTallWallDoorOpening(wall, isOpen)
	for _, panelName in ipairs({"DoorOpeningLowerPanel", "WindowOpeningPanel", "DoorOpeningUpperPanel"}) do
		local panel = wall:FindFirstChild(panelName, true)
		if panel and panel:IsA("BasePart") then
			panel.Transparency = if isOpen then 1 else 0
			panel.CanCollide = not isOpen
			panel.CanTouch = not isOpen
			panel.CanQuery = not isOpen
			WoodGrain.syncWall(panel)
		end
	end
	wall:SetAttribute("HasDoor", isOpen)
end

local function clearWindowSupports(model, folder)
	for _, name in ipairs({"BoundTallWall", "SecondTallWall"}) do
		local binding = model:FindFirstChild(name)
		if binding and binding:IsA("ObjectValue") then
			local wall = binding.Value
			if wall and wall.Parent == folder then setTallWallWindowOpening(wall, false) end
			binding:Destroy()
		end
	end
end

local function bindWindowSupports(model, walls)
	for index, wall in ipairs(walls) do
		local binding = Instance.new("ObjectValue")
		binding.Name = if index == 1 then "BoundTallWall" else "SecondTallWall"
		binding.Value = wall
		binding.Parent = model
		setTallWallWindowOpening(wall, true)
	end
end

deleteBuildObjectFunction.OnServerInvoke = function(player, model)
	if typeof(model) ~= "Instance" or not model:IsA("Model") then
		return false, "Select a placed object first."
	end
	local placedFurniture = model:FindFirstAncestor("PlacedFurniture")
	local placementArea = placedFurniture and placedFurniture.Parent
	if not placedFurniture or not placementArea then
		return false, "That object cannot be deleted here."
	end
	if not isFurnitureShowroomArea(placementArea) then
		local reason = buildBlocked(placementArea)
		if reason then return false, reason end
	end
	local isDirectPlacement = model.Parent == placedFurniture
	if model:FindFirstChild("ReturnedBook") then
		return false, "Pick up the books on this table before deleting it."
	end
	local parentModel = model.Parent
	local isGroupedOpening = parentModel:IsA("Model")
		and parentModel.Name == "Wooden Tall Wall"
		and parentModel.Parent == placedFurniture
	if not isDirectPlacement and not isGroupedOpening then
		return false, "That object cannot be deleted here."
	end

	local character = player.Character
	local rootPart = character and character:FindFirstChild("HumanoidRootPart")
	if not rootPart then
		return false, "Your character is not ready."
	end
	local isInPlacementArea = false
	if isFurnitureShowroomArea(placementArea) then
		local floorPart = placementArea:FindFirstChild("GrayFloor")
		if floorPart and floorPart:IsA("BasePart") then
			local localRoot = floorPart.CFrame:PointToObjectSpace(rootPart.Position)
			isInPlacementArea = math.abs(localRoot.X) <= floorPart.Size.X / 2
				and math.abs(localRoot.Z) <= floorPart.Size.Z / 2
				and localRoot.Y >= -4 and localRoot.Y <= 24
		end
	elseif placementArea:IsA("Model") and placementArea.Parent == land then
		local canBuild = tonumber(placementArea:GetAttribute("OwnerUserId")) == player.UserId
		local authorizedUserIds = placementArea:GetAttribute("AuthorizedUserIds") or ""
		if not canBuild then
			for userIdText in string.gmatch(authorizedUserIds, "[^,]+") do
				if tonumber(userIdText) == player.UserId then
					canBuild = true
					break
				end
			end
		end
		if canBuild then
			local progress = tonumber(placementArea:GetAttribute("Land1SpaceProgress")) or 0
			local unlocks = {Square1 = 0, Square2 = 2, Square3 = 1, Square4 = 3}
			for _, square in ipairs(placementArea:GetChildren()) do
				local floorPart = square:FindFirstChild("SquareFloor")
				if unlocks[square.Name] ~= nil and progress >= unlocks[square.Name]
					and floorPart and floorPart:IsA("BasePart") then
					local localRoot = floorPart.CFrame:PointToObjectSpace(rootPart.Position)
					if math.abs(localRoot.X) <= floorPart.Size.X / 2
						and math.abs(localRoot.Z) <= floorPart.Size.Z / 2
						and localRoot.Y >= -4 and localRoot.Y <= 24 then
						isInPlacementArea = true
						break
					end
				end
			end
		end
	end
	if not isInPlacementArea then
		return false, "Enter this build area to delete the object."
	end

	if model.Name == "Wooden Tall Wall" and model:GetAttribute("WallLength") == 2 and model:GetAttribute("HasWindow") then
		return false, "Move or remove the window before deleting its support."
	end
	local closeWindow = closeWindowForMoveCallbacks[model]
	if closeWindow then
		closeWindow()
	end
	if model.Name == "Wooden Grid Door" or model.Name == "Wooden Sliding Glass Window" then
		clearWindowSupports(model, placedFurniture)
	elseif model.Name == "Wooden Door" then
		local boundWalls = model:FindFirstChild("BoundTallWalls")
		if boundWalls then
			for _, value in ipairs(boundWalls:GetChildren()) do
				local wall = value:IsA("ObjectValue") and value.Value or nil
				if wall and wall.Parent == placedFurniture then
					setTallWallDoorOpening(wall, false)
				end
			end
		end
	end
	land1SoundEvent:FireAllClients("ObjectDeleted", model:GetPivot().Position)
	model:Destroy()
	if persistPlotBuild and not isFurnitureShowroomArea(placementArea) then
		task.spawn(persistPlotBuild, placementArea)
	end
	return true
end

setTallWallWindowOpening(tallWall, false)

local tallWallLabel = Instance.new("BillboardGui")
tallWallLabel.Name = "TallWallFloatingName"
tallWallLabel.Adornee = tallWallPart
tallWallLabel.Size = UDim2.fromOffset(150, 36)
tallWallLabel.StudsOffset = Vector3.new(0, 0.6, 0)
tallWallLabel.AlwaysOnTop = true
tallWallLabel.MaxDistance = floatingTextMaxDistance
tallWallLabel.Parent = tallWall
local tallWallLabelText = Instance.new("TextLabel")
tallWallLabelText.Name = "TallWallText"
tallWallLabelText.BackgroundTransparency = 1
tallWallLabelText.Size = UDim2.fromScale(1, 1)
tallWallLabelText.Font = Enum.Font.GothamBold
tallWallLabelText.Text = "Wooden Tall Wall"
tallWallLabelText.TextColor3 = Color3.fromRGB(255, 255, 255)
tallWallLabelText.TextScaled = true
tallWallLabelText.TextStrokeColor3 = Color3.fromRGB(55, 35, 22)
tallWallLabelText.TextStrokeTransparency = 0.15
tallWallLabelText.Parent = tallWallLabel

local shortWallPreview = shortWall:Clone()
shortWallPreview.Parent = shelfPreviewModels
local tallWallPreview = tallWall:Clone()
tallWallPreview.Parent = shelfPreviewModels

local FloorTiles = loadBuildHelper("FloorTiles")
local tabletopLamps = loadBuildHelper("TabletopLamps")
local tileSize = if FloorTiles then FloorTiles.Size else 2
local tatamiFloor = Instance.new("Model")
tatamiFloor.Name = "Tatami Floor"
tatamiFloor.Parent = furnitureLand
local tatamiCenter = floor.Position + orientOffset(Vector3.new(-41, floor.Size.Y / 2 + 0.05, 2))
local tatamiBase = Instance.new("Part")
tatamiBase.Name = "FloorBase"
tatamiBase.Anchored = true
tatamiBase.Size = Vector3.new(tileSize, 0.1, tileSize)
tatamiBase.Position = tatamiCenter
tatamiBase.Color = Color3.fromRGB(190, 173, 112)
tatamiBase.Material = Enum.Material.Fabric
tatamiBase.Parent = tatamiFloor

local tatamiBuildGrid = Instance.new("SurfaceGui")
tatamiBuildGrid.Name = "FloorTileBuildGrid"
tatamiBuildGrid.Face = Enum.NormalId.Top
tatamiBuildGrid.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
tatamiBuildGrid.CanvasSize = Vector2.new(200, 200)
tatamiBuildGrid.LightInfluence = 0
tatamiBuildGrid.Enabled = false
tatamiBuildGrid.Parent = tatamiBase
local tatamiGridCanvas = Instance.new("Frame")
tatamiGridCanvas.Name = "GridCanvas"
tatamiGridCanvas.Size = UDim2.fromScale(1, 1)
tatamiGridCanvas.BackgroundTransparency = 1
tatamiGridCanvas.Parent = tatamiBuildGrid
for _, x in ipairs({0, 200}) do
	local line = Instance.new("Frame")
	line.Name = "VerticalGridLine"
	line.AnchorPoint = Vector2.new(0.5, 0)
	line.Position = UDim2.fromOffset(x, 0)
	line.Size = UDim2.new(0, 3, 1, 0)
	line.BackgroundColor3 = Color3.fromRGB(238, 255, 250)
	line.BackgroundTransparency = 0.15
	line.BorderSizePixel = 0
	line.Parent = tatamiGridCanvas
end
for _, y in ipairs({0, 200}) do
	local line = Instance.new("Frame")
	line.Name = "HorizontalGridLine"
	line.AnchorPoint = Vector2.new(0, 0.5)
	line.Position = UDim2.fromOffset(0, y)
	line.Size = UDim2.new(1, 0, 0, 3)
	line.BackgroundColor3 = Color3.fromRGB(238, 255, 250)
	line.BackgroundTransparency = 0.15
	line.BorderSizePixel = 0
	line.Parent = tatamiGridCanvas
end

local tatamiBorderColor = Color3.fromRGB(78, 111, 72)
local tatamiTopY = tatamiCenter.Y + tatamiBase.Size.Y / 2 + 0.025
local edgeOffset = tileSize / 2 - 0.03
local tatamiBorders = {
	{Size = Vector3.new(tileSize, 0.05, 0.06), Offset = Vector3.new(0, 0, -edgeOffset)},
	{Size = Vector3.new(tileSize, 0.05, 0.06), Offset = Vector3.new(0, 0, edgeOffset)},
	{Size = Vector3.new(0.06, 0.05, tileSize), Offset = Vector3.new(-edgeOffset, 0, 0)},
	{Size = Vector3.new(0.06, 0.05, tileSize), Offset = Vector3.new(edgeOffset, 0, 0)},
}
for _, borderData in ipairs(tatamiBorders) do
	local border = Instance.new("Part")
	border.Name = "TatamiEdgeBinding"
	border.Anchored = true
	border.CanCollide = false
	border.Size = borderData.Size
	border.Position = Vector3.new(tatamiCenter.X + borderData.Offset.X, tatamiTopY, tatamiCenter.Z + borderData.Offset.Z)
	border.Color = tatamiBorderColor
	border.Material = Enum.Material.Fabric
	border.Parent = tatamiFloor
end

local tatamiLabel = Instance.new("BillboardGui")
tatamiLabel.Name = "TatamiFloorFloatingName"
tatamiLabel.Adornee = tatamiBase
tatamiLabel.Size = UDim2.fromOffset(150, 36)
tatamiLabel.StudsOffset = Vector3.new(0, 0.8, 0)
tatamiLabel.AlwaysOnTop = true
tatamiLabel.MaxDistance = floatingTextMaxDistance
tatamiLabel.Parent = tatamiFloor
local tatamiLabelText = Instance.new("TextLabel")
tatamiLabelText.Name = "TatamiFloorText"
tatamiLabelText.BackgroundTransparency = 1
tatamiLabelText.Size = UDim2.fromScale(1, 1)
tatamiLabelText.Font = Enum.Font.GothamBold
tatamiLabelText.Text = "Tatami Floor"
tatamiLabelText.TextColor3 = Color3.fromRGB(255, 255, 255)
tatamiLabelText.TextScaled = true
tatamiLabelText.TextStrokeColor3 = Color3.fromRGB(55, 35, 22)
tatamiLabelText.TextStrokeTransparency = 0.15
tatamiLabelText.Parent = tatamiLabel

if FloorTiles then
	local planks = Instance.new("Model")
	planks.Name = "Straight Planks"
	local base = tatamiBase:Clone()
	base.Position = tatamiCenter + orientOffset(Vector3.new(4, 0, 0))
	base.Color = Color3.fromRGB(196, 164, 128)
	base.Material = Enum.Material.SmoothPlastic
	base.FloorTileBuildGrid.ZOffset = 1
	WoodGrain.apply(base, {Enum.NormalId.Top})
	local grain = base:FindFirstChild("FurnitureWoodGrain")
	if grain then
		-- Repeat a whole grain map at each tile edge, including across separate placements.
		grain.StudsPerTileU = tileSize
		grain.StudsPerTileV = tileSize
	end
	FloorTiles.addPlanks(base)
	base.Parent = planks
	local label = tatamiLabel:Clone()
	label.Name = "StraightPlanksFloatingName"
	label.Adornee = base
	label.TatamiFloorText.Text = planks.Name
	label.TatamiFloorText.Name = "StraightPlanksText"
	label.Parent = planks
	planks.Parent = furnitureLand
end

local woodColor = Color3.fromRGB(196, 164, 128)
local woodMaterial = Enum.Material.Wood

local bookProductsFloorTopY = bookProductsFloor.Position.Y + bookProductsFloor.Size.Y / 2
local bookFloatHeight = 2.5

do
	local displayBooks = {magazineCover, newspaper, tokyoTimesNewspaper, mainichiNewspaper, journeyJapan, gourmetNippon}
	for _, model in ipairs(bookProductsArea:GetChildren()) do
		if model:IsA("Model") and model.PrimaryPart and model.PrimaryPart:FindFirstChild("AgeSpecificBookLabel") then
			table.insert(displayBooks, model.PrimaryPart)
		end
	end
	for _, bookPart in ipairs(displayBooks) do
		local currentPosition = bookPart.Position
		bookPart.Position = Vector3.new(
			currentPosition.X,
			bookProductsFloorTopY + bookFloatHeight + bookPart.Size.Y / 2,
			currentPosition.Z
		)
	end
end

local woodenDoor = Instance.new("Model")
woodenDoor.Name = "Wooden Door"
woodenDoor.Parent = furnitureLand
local woodenDoorBase = floor.Position + orientOffset(Vector3.new(-36, floor.Size.Y / 2, 46))
local woodenDoorOrientation = furnitureOrientation
local woodenDoorScale = Vector3.new(2, 1.6, 1)
local woodenDoorPaperColor = Color3.fromRGB(242, 238, 227)
local function addWoodenDoorPart(name, size, localOffset, color, material, transparency)
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.Size = Vector3.new(size.X * woodenDoorScale.X, size.Y * woodenDoorScale.Y, size.Z * woodenDoorScale.Z)
	local scaledOffset = Vector3.new(
		localOffset.X * woodenDoorScale.X,
		localOffset.Y * woodenDoorScale.Y,
		localOffset.Z * woodenDoorScale.Z
	)
	part.CFrame = CFrame.new(woodenDoorBase + woodenDoorOrientation:VectorToWorldSpace(scaledOffset)) * woodenDoorOrientation
	part.Color = color or woodColor
	part.Material = material or woodMaterial
	part.Transparency = transparency or 0
	WoodGrain.apply(part)
	part.Parent = woodenDoor
	return part
end

local doorWidth = 4
local doorHeight = 5
local doorDepth = 0.5
local doorFrameThickness = 0.18
local doorHeader = addWoodenDoorPart(
	"WoodenDoorHeader",
	Vector3.new(doorWidth, doorFrameThickness, doorDepth),
	Vector3.new(0, doorHeight - doorFrameThickness / 2, 0)
)
for _, xSign in ipairs({-1, 1}) do
	addWoodenDoorPart(
		"WoodenDoorSideFrame",
		Vector3.new(doorFrameThickness, doorHeight, doorDepth),
		Vector3.new(xSign * (doorWidth / 2 - doorFrameThickness / 2), doorHeight / 2, 0)
	)
end
addWoodenDoorPart(
	"WoodenDoorBottomFrame",
	Vector3.new(doorWidth, 0.22, doorDepth),
	Vector3.new(0, 0.11, 0)
)

local leafWidth = (doorWidth - doorFrameThickness * 2) / 2
local leafCenterY = 0.22 + (doorHeight - doorFrameThickness - 0.22) / 2
local leafHeight = doorHeight - doorFrameThickness - 0.22
local paperBottom = 1.18
local paperTop = doorHeight - doorFrameThickness - 0.12
local paperHeight = paperTop - paperBottom
for _, leafSign in ipairs({-1, 1}) do
	local leafCenterX = leafSign * leafWidth / 2
	addWoodenDoorPart(
		"WoodenDoorLeaf",
		Vector3.new(leafWidth, 0.09, 0.12),
		Vector3.new(leafCenterX, leafCenterY, 0)
	)
	for _, sideSign in ipairs({-1, 1}) do
		addWoodenDoorPart(
			"WoodenDoorLeafStile",
			Vector3.new(0.12, leafHeight, 0.12),
			Vector3.new(leafCenterX + sideSign * (leafWidth / 2 - 0.06), leafCenterY, 0)
		)
	end
	addWoodenDoorPart(
		"WoodenDoorLeafRail",
		Vector3.new(leafWidth, 0.14, 0.12),
		Vector3.new(leafCenterX, doorHeight - doorFrameThickness - 0.07, 0)
	)
	for _, faceSign in ipairs({-1, 1}) do
		local faceOffset = faceSign * 0.1
		addWoodenDoorPart(
			"WoodenDoorShojiPaper",
			Vector3.new(leafWidth - 0.2, paperHeight - 0.12, 0.035),
			Vector3.new(leafCenterX, paperBottom + paperHeight / 2, faceOffset),
			woodenDoorPaperColor,
			Enum.Material.SmoothPlastic,
			0.08
		)
		addWoodenDoorPart(
			"WoodenDoorLowerPanel",
			Vector3.new(leafWidth - 0.2, 0.78, 0.045),
			Vector3.new(leafCenterX, 0.68, faceOffset)
		)
		for column = 1, 2 do
			local columnX = leafCenterX + (column - 1.5) * (leafWidth / 3)
			addWoodenDoorPart(
				"WoodenDoorGridVertical",
				Vector3.new(0.055, paperHeight, 0.075),
				Vector3.new(columnX, paperBottom + paperHeight / 2, faceSign * 0.15)
			)
		end
		for row = 1, 5 do
			local rowY = paperBottom + paperHeight * row / 6
			addWoodenDoorPart(
				"WoodenDoorGridHorizontal",
				Vector3.new(leafWidth, 0.055, 0.075),
				Vector3.new(leafCenterX, rowY, faceSign * 0.15)
			)
		end
	end
end
addWoodenDoorPart("WoodenDoorCenterStile", Vector3.new(0.14, leafHeight, 0.15), Vector3.new(0, leafCenterY, 0))

-- Keep the door pivot centered so its left and right panels get distinct slide directions.
woodenDoor.PrimaryPart = doorHeader
woodenDoor:SetAttribute("WindowSlideMovingSide", -1)
woodenDoor:SetAttribute("WindowSlideDistance", doorWidth - doorFrameThickness * 2)
woodenDoor:SetAttribute("WindowSlideDepthOffset", 0.12)
local woodenDoorPivot = woodenDoor:GetPivot()
for _, descendant in ipairs(woodenDoor:GetDescendants()) do
	if descendant:IsA("BasePart") and woodenDoorSlidingPartNames[descendant.Name] then
		local closedLocalCFrame = woodenDoorPivot:ToObjectSpace(descendant.CFrame)
		descendant:SetAttribute("WindowSlideDirection", closedLocalCFrame.Position.X < 0 and 1 or -1)
		descendant:SetAttribute("WindowSlideClosedLocalCFrame", closedLocalCFrame)
	end
end
bindWindowSlideAnimation(woodenDoor)

local woodenDoorLabel = Instance.new("BillboardGui")
woodenDoorLabel.Name = "WoodenDoorFloatingName"
woodenDoorLabel.Adornee = doorHeader
woodenDoorLabel.Size = UDim2.fromOffset(180, 38)
woodenDoorLabel.StudsOffset = Vector3.new(0, 1, 0)
woodenDoorLabel.AlwaysOnTop = true
woodenDoorLabel.MaxDistance = floatingTextMaxDistance
woodenDoorLabel.Parent = woodenDoor
local woodenDoorLabelText = Instance.new("TextLabel")
woodenDoorLabelText.Name = "WoodenDoorText"
woodenDoorLabelText.BackgroundTransparency = 1
woodenDoorLabelText.Size = UDim2.fromScale(1, 1)
woodenDoorLabelText.Font = Enum.Font.GothamBold
woodenDoorLabelText.Text = "Wooden Door"
woodenDoorLabelText.TextColor3 = Color3.fromRGB(255, 244, 220)
woodenDoorLabelText.TextScaled = true
woodenDoorLabelText.TextStrokeColor3 = Color3.fromRGB(55, 35, 22)
woodenDoorLabelText.TextStrokeTransparency = 0.25
woodenDoorLabelText.Parent = woodenDoorLabel

local woodenDoorPreview = woodenDoor:Clone()
woodenDoorPreview.Parent = shelfPreviewModels

local function createWoodenShelf(name, width, depth, height, localX, localZ)
	local shelf = Instance.new("Model")
	shelf.Name = name
	shelf.Parent = furnitureLand

	local boardThickness = 0.18
	-- Use the full dimensions so the shelf's outer sides meet grid lines exactly.
	local outerWidth = width
	local outerDepth = depth
	local shelfCenter = floor.Position + orientOffset(Vector3.new(localX, floor.Size.Y / 2 + height / 2, localZ))
	local function addShelfPart(partName, size, position)
		local part = Instance.new("Part")
		part.Name = partName
		part.Anchored = true
		part.Size = size
		part.Position = position
		part.Color = woodColor
		part.Material = woodMaterial
		WoodGrain.apply(part)
		part.Parent = shelf
		return part
	end

	addShelfPart("LeftSide", Vector3.new(outerDepth - boardThickness, height - boardThickness * 2, boardThickness), shelfCenter + Vector3.new(boardThickness / 2, 0, -outerWidth / 2 + boardThickness / 2))
	addShelfPart("RightSide", Vector3.new(outerDepth - boardThickness, height - boardThickness * 2, boardThickness), shelfCenter + Vector3.new(boardThickness / 2, 0, outerWidth / 2 - boardThickness / 2))
	addShelfPart("BackPanel", Vector3.new(boardThickness, height - boardThickness * 2, outerWidth - boardThickness * 2), shelfCenter + Vector3.new(-outerDepth / 2 + boardThickness / 2, 0, 0))
	addShelfPart("Bottom", Vector3.new(outerDepth, boardThickness, outerWidth), shelfCenter + Vector3.new(0, -height / 2 + boardThickness / 2, 0))
	local shelfTop = addShelfPart("Top", Vector3.new(outerDepth, boardThickness, outerWidth), shelfCenter + Vector3.new(0, height / 2 - boardThickness / 2, 0))
	local shelfY = 0
	addShelfPart("Shelf1", Vector3.new(outerDepth - boardThickness, boardThickness, outerWidth - boardThickness * 2), shelfCenter + Vector3.new(boardThickness / 2, shelfY, 0))

	local nameGui = Instance.new("BillboardGui")
	nameGui.Name = "ShelfFloatingName"
	nameGui.Adornee = shelfTop
	nameGui.Size = UDim2.fromOffset(180, 44)
	nameGui.StudsOffset = Vector3.new(0, 1.25, 0)
	nameGui.AlwaysOnTop = true
	nameGui.MaxDistance = floatingTextMaxDistance
	nameGui.Parent = shelf

	local nameText = Instance.new("TextLabel")
	nameText.Name = "ShelfNameText"
	nameText.BackgroundTransparency = 1
	nameText.Size = UDim2.fromScale(1, 1)
	nameText.Font = Enum.Font.GothamBold
	nameText.Text = name
	nameText.TextColor3 = Color3.fromRGB(255, 244, 220)
	nameText.TextScaled = true
	nameText.TextStrokeColor3 = Color3.fromRGB(55, 35, 22)
	nameText.TextStrokeTransparency = 0.25
	nameText.Parent = nameGui

	local shelfPreviewModel = shelf:Clone()
	shelfPreviewModel.Parent = shelfPreviewModels
end

-- 4x2x4 studs (width, depth, height), centered over its two grid tiles.
createWoodenShelf("Single Wooden Shelf", 4, 2, 4, 36, -39)
createWoodenShelf("Double Wooden Shelf", 6, 2, 4, 43, -39)

local singleShelfPreview = shelfPreviewModels:FindFirstChild("Single Wooden Shelf")
if singleShelfPreview then
	local previewPivot = singleShelfPreview:GetPivot()
	local previewBounds = singleShelfPreview:GetBoundingBox()
	local pivotToBounds = previewPivot:ToObjectSpace(previewBounds)
	local catalogNames = {
		"Periodicals",
		"Age-Specific & Format",
		"Fiction & Literature",
		"Non-Fiction & Practical",
	}
	local function addBookFootprintGrid(shelfPart)
		local cellLeftRight = 0.15
		local cellFrontBack = 1
		local lineThickness = 0.02
		local lineHeight = 0.02
		local usableWidth = shelfPart.Size.Z - (shelfPart.Name == "Bottom" and 0.36 or 0)
		local cellCount = math.max(1, math.floor((usableWidth + 1e-4) / cellLeftRight))
		local gridWidth = cellCount * cellLeftRight
		local frontEdgeX = shelfPart.Size.X / 2
		local backEdgeX = frontEdgeX - cellFrontBack
		local rowCenterX = (frontEdgeX + backEdgeX) / 2

		local function addGridLine(name, size, localX, localZ)
			local line = Instance.new("Part")
			line.Name = name
			line.Anchored = true
			line.CanCollide = false
			line.CanTouch = false
			line.CanQuery = false
			line.CastShadow = false
			line.Material = Enum.Material.SmoothPlastic
			line.Color = Color3.new(1, 1, 1)
			line.Transparency = 0.15
			line.Size = size
			line.CFrame = shelfPart.CFrame * CFrame.new(
				localX,
				shelfPart.Size.Y / 2 + lineHeight / 2,
				localZ
			)
			line.Parent = shelfPart.Parent
		end

		-- Local +X is FRONT. Keep one 1-stud-deep row against that edge.
		for index = 0, cellCount do
			local localZ = -gridWidth / 2 + index * cellLeftRight
			addGridLine(
				"BookFrontRowCellLine" .. index,
				Vector3.new(cellFrontBack, lineHeight, lineThickness),
				rowCenterX,
				localZ
			)
		end
		for edgeIndex, localX in ipairs({backEdgeX, frontEdgeX}) do
			addGridLine(
				"BookFrontRowDepthLine" .. edgeIndex,
				Vector3.new(lineThickness, lineHeight, gridWidth),
				localX,
				0
			)
		end
	end
	for _, shelfName in ipairs({"Single Wooden Shelf", "Double Wooden Shelf"}) do
		for _, shelfCollection in ipairs({furnitureLand, shelfPreviewModels}) do
			local shelfModel = shelfCollection:FindFirstChild(shelfName)
			if shelfModel and shelfModel:IsA("Model") then
				for _, layerBoardName in ipairs({"Bottom", "Shelf1"}) do
					local layerBoard = shelfModel:FindFirstChild(layerBoardName, true)
					if layerBoard and layerBoard:IsA("BasePart") then
						addBookFootprintGrid(layerBoard)
					end
				end
			end
		end
	end
	local function addShelfDirectionWoodLabel(shelfPart, face, directionText)
		if not shelfPart then
			return
		end
		local surfaceGui = Instance.new("SurfaceGui")
		surfaceGui.Name = "ShelfWoodDirection" .. directionText
		surfaceGui.Face = face
		surfaceGui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		surfaceGui.PixelsPerStud = 100
		surfaceGui.LightInfluence = 0.4
		surfaceGui.Parent = shelfPart

		local label = Instance.new("TextLabel")
		label.Name = "DirectionText"
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.Font = Enum.Font.GothamBold
		label.Text = if directionText == "LEFT" then "L\nE\nF\nT"
			elseif directionText == "RIGHT" then "R\nI\nG\nH\nT"
			else directionText
		label.TextColor3 = Color3.fromRGB(74, 48, 32)
		label.TextScaled = true
		label.TextWrapped = true
		label.TextStrokeTransparency = 1
		label.Parent = surfaceGui
	end
	for index = 1, 4 do
		local shelf = singleShelfPreview:Clone()
		shelf.Parent = bookProductsPlacedFurniture
		local shelfLabel = shelf:FindFirstChild("ShelfFloatingName", true)
		if shelfLabel then
			shelfLabel:Destroy()
		end

		local localX = (index - 2.5) * 5.5
		local desiredBounds = bookProductsFloor.CFrame
			* CFrame.new(localX, bookProductsFloor.Size.Y / 2 + 2, 0)
			* CFrame.Angles(0, math.rad(90), 0)
		shelf:PivotTo(desiredBounds * pivotToBounds:Inverse())
		addShelfDirectionWoodLabel(shelf:FindFirstChild("Top", true), Enum.NormalId.Top, "UP")
		addShelfDirectionWoodLabel(shelf:FindFirstChild("Bottom", true), Enum.NormalId.Bottom, "DOWN")
		addShelfDirectionWoodLabel(shelf:FindFirstChild("RightSide", true), Enum.NormalId.Front, "LEFT")
		addShelfDirectionWoodLabel(shelf:FindFirstChild("LeftSide", true), Enum.NormalId.Back, "RIGHT")
		addShelfDirectionWoodLabel(shelf:FindFirstChild("Top", true), Enum.NormalId.Right, "FRONT")
		addShelfDirectionWoodLabel(shelf:FindFirstChild("BackPanel", true), Enum.NormalId.Left, "BACK")
		if index == 1 then
			local periodicalBookDesigns = {
				magazineCover,
				newspaper,
				tokyoTimesNewspaper,
				mainichiNewspaper,
				journeyJapan,
				gourmetNippon,
			}
			local gridCellCount = 24
			local cellWidth = 0.15
			local gridWidth = gridCellCount * cellWidth
			for layerIndex, layerBoardName in ipairs({"Bottom", "Shelf1"}) do
				local layerBoard = shelf:FindFirstChild(layerBoardName, true)
				if layerBoard and layerBoard:IsA("BasePart") then
					for cellIndex = 1, gridCellCount do
						local designIndex = ((cellIndex - 1) % #periodicalBookDesigns) + 1
						local book = BookPrint.newStored(periodicalBookDesigns[designIndex])
						book.Name = string.format("PeriodicalsLayer%dBook%02d", layerIndex, cellIndex)
						book.Anchored = true
						book.CanCollide = false
						book.CanTouch = false
						book.CanQuery = false
						local localX = layerBoard.Size.X / 2 - 0.5
						local localZ = -gridWidth / 2 + (cellIndex - 0.5) * cellWidth
						book.CFrame = layerBoard.CFrame
							* CFrame.new(localX, layerBoard.Size.Y / 2 + book.Size.Y / 2, localZ)
							* CFrame.Angles(0, math.rad(180), 0)
						book.Parent = shelf
					end
				end
			end
		end
		local labelAnchor = Instance.new("Part")
		labelAnchor.Name = "BookCatalogLabelAnchor" .. index
		labelAnchor.Anchored = true
		labelAnchor.CanCollide = false
		labelAnchor.CanTouch = false
		labelAnchor.CanQuery = false
		labelAnchor.Transparency = 1
		labelAnchor.Size = Vector3.new(0.1, 0.1, 0.1)
		labelAnchor.CFrame = bookProductsFloor.CFrame * CFrame.new(
			localX,
			bookProductsFloor.Size.Y / 2 + 0.65,
			-1.35
		)
		labelAnchor.Parent = bookProductsArea

		local catalogLabel = Instance.new("BillboardGui")
		catalogLabel.Name = "BookCatalogFloatingLabel" .. index
		catalogLabel.Adornee = labelAnchor
		catalogLabel.Size = UDim2.fromOffset(150, 38)
		catalogLabel.AlwaysOnTop = true
		catalogLabel.MaxDistance = floatingTextMaxDistance
		catalogLabel.Parent = bookProductsArea

		local catalogText = Instance.new("TextLabel")
		catalogText.Name = "CatalogName"
		catalogText.BackgroundTransparency = 1
		catalogText.Size = UDim2.fromScale(1, 1)
		catalogText.Font = Enum.Font.GothamBold
		catalogText.Text = catalogNames[index]
		catalogText.TextColor3 = Color3.fromRGB(255, 230, 75)
		catalogText.TextScaled = true
		catalogText.TextStrokeColor3 = Color3.fromRGB(45, 47, 50)
		catalogText.TextStrokeTransparency = 0.1
		catalogText.Parent = catalogLabel
	end
end

local buildTableNames = {
	["Computer Table"] = true,
	["Checkout Counter"] = true,
	["Small Table"] = true,
	["Square Wooden Table"] = true,
	["Single Wooden Shelf"] = true,
	["Double Wooden Shelf"] = true,
}

local function setSnappedSquareTable(chair, squareTable)
	local binding = chair:FindFirstChild("SnappedSquareWoodenTable")
	if not binding or not binding:IsA("ObjectValue") then
		if binding then binding:Destroy() end
		binding = Instance.new("ObjectValue")
		binding.Name = "SnappedSquareWoodenTable"
		binding.Parent = chair
	end
	binding.Value = squareTable
end

local function clearSnappedSquareTable(chair)
	local binding = chair:FindFirstChild("SnappedSquareWoodenTable")
	if binding then binding:Destroy() end
end

local function getBuildTabletops(placementArea)
	local tableModels = {}
	if placementArea == furnitureLand then
		for _, child in ipairs(placementArea:GetChildren()) do
			if child:IsA("Model") and buildTableNames[child.Name] then
				table.insert(tableModels, child)
			end
		end
	end
	local placedFurniture = placementArea:FindFirstChild("PlacedFurniture")
	if placedFurniture then
		for _, child in ipairs(placedFurniture:GetChildren()) do
			if child:IsA("Model") and buildTableNames[child.Name] then
				table.insert(tableModels, child)
			end
		end
	end
	local tabletops = {}
	for _, tableModel in ipairs(tableModels) do
		local surface = tableModel:FindFirstChild("TableTop", true)
			or tableModel:FindFirstChild("CounterTop", true)
			or tableModel:FindFirstChild("Top", true)
		if surface and surface:IsA("BasePart") then
			table.insert(tabletops, surface)
		end
	end
	return tabletops
end

local function snapTableCoordinate(value, surfaceLength, footprintLength)
	local halfRange = surfaceLength / 2 - footprintLength / 2
	if halfRange < 0 then
		return 0
	end
	local best = 0
	local bestDistance = math.abs(value)
	local cellCenter = -surfaceLength / 2 + 1
	while cellCenter <= surfaceLength / 2 do
		if math.abs(cellCenter) <= halfRange + 0.001 then
			local distance = math.abs(value - cellCenter)
			if distance < bestDistance then
				best = cellCenter
				bestDistance = distance
			end
		end
		cellCenter += 2
	end
	return math.clamp(best, -halfRange, halfRange)
end

local function addTabletopGrid(tableModel)
	local surface = tableModel:FindFirstChild("TableTop", true)
		or tableModel:FindFirstChild("CounterTop", true)
		or tableModel:FindFirstChild("Top", true)
	if not surface or not surface:IsA("BasePart") or surface:FindFirstChild("TabletopBuildGrid") then
		return
	end
	local gui = Instance.new("SurfaceGui")
	gui.Name = "TabletopBuildGrid"
	gui.Face = Enum.NormalId.Top
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 48
	gui.LightInfluence = 0
	gui.AlwaysOnTop = false
	gui.Parent = surface
	local grid = Instance.new("Frame")
	grid.Name = "Grid"
	grid.Size = UDim2.fromScale(1, 1)
	grid.BackgroundTransparency = 1
	grid.Parent = gui
	local function addLine(position, size, color, transparency)
		local line = Instance.new("Frame")
		line.BorderSizePixel = 0
		line.BackgroundColor3 = color or Color3.fromRGB(232, 255, 248)
		line.BackgroundTransparency = transparency or 0.3
		line.Position = position
		line.Size = size
		line.Parent = grid
	end
	local cellSize = 2
	local lineWidth = 0.012
	local xCells = math.floor(surface.Size.X / cellSize + 0.001)
	local zCells = math.floor(surface.Size.Z / cellSize + 0.001)
	for index = 1, xCells - 1 do
		local x = index * cellSize / surface.Size.X
		addLine(UDim2.new(x - lineWidth / 2, 0, 0, 0), UDim2.new(lineWidth, 0, 1, 0))
	end
	for index = 1, zCells - 1 do
		local y = index * cellSize / surface.Size.Z
		addLine(UDim2.new(0, 0, y - lineWidth / 2, 0), UDim2.new(1, 0, lineWidth, 0))
	end
	local centerOutline = Instance.new("Frame")
	centerOutline.Name = "CenterPlacementCell"
	centerOutline.AnchorPoint = Vector2.new(0.5, 0.5)
	centerOutline.Position = UDim2.fromScale(0.5, 0.5)
	centerOutline.Size = UDim2.fromScale(math.min(cellSize / surface.Size.X, 1), math.min(cellSize / surface.Size.Z, 1))
	centerOutline.BackgroundTransparency = 1
	centerOutline.BorderSizePixel = 2
	centerOutline.BorderColor3 = Color3.fromRGB(255, 208, 116)
	centerOutline.Parent = grid
end

for _, child in ipairs(furnitureLand:GetChildren()) do
	if child:IsA("Model") and buildTableNames[child.Name] then
		addTabletopGrid(child)
	end
end

local placedObjectColorTints = {
	Color3.fromRGB(255, 255, 255),
	Color3.fromRGB(92, 57, 38),
	Color3.fromRGB(78, 78, 82),
	Color3.fromRGB(150, 65, 42),
	Color3.fromRGB(168, 115, 73),
}
local woodOnlyColorItems = {
	["Wooden Chair"] = true,
	["Wooden Grid Door"] = true,
	["Wooden Sliding Glass Window"] = true,
	["Wooden Door"] = true,
	["Table Lamp"] = true,
	["Ceiling Light"] = true,
	["Lantern"] = true,
}

local function applyPlacedObjectColor(model, colorIndex)
	if model.Name == "Sitting Cushion" then
		model:SetAttribute("BuildColorIndex", nil)
		return
	end
	local tint = placedObjectColorTints[colorIndex]
	if not tint then
		return
	end
	local previousTint = placedObjectColorTints[tonumber(model:GetAttribute("BuildColorIndex")) or 1]
	model:SetAttribute("BuildColorIndex", colorIndex)
	for _, descendant in ipairs(model:GetDescendants()) do
		if descendant:IsA("BasePart") and not descendant:GetAttribute("IsPlacedShelfBook")
			and not descendant:GetAttribute("IsTableBook")
			and (not woodOnlyColorItems[model.Name] or descendant.Material == Enum.Material.Wood
				or descendant:GetAttribute("WoodFinish")) then
			local baseColor = descendant:GetAttribute("WallBaseColor")
			if not baseColor then
				local color = descendant.Color
				baseColor = Color3.new(color.R / previousTint.R, color.G / previousTint.G, color.B / previousTint.B)
			end
			descendant.Color = Color3.new(baseColor.R * tint.R, baseColor.G * tint.G, baseColor.B * tint.B)
		end
	end
end

local function resizeWallPanel(model, width)
	model:SetAttribute("WallLength", width)
	for _, part in ipairs(model:GetDescendants()) do
		if part:IsA("BasePart") then
			part.Size = Vector3.new(width, part.Size.Y, part.Size.Z)
		end
	end
end

local WallPath = loadBuildHelper("WallPath")
local seatPlacement = loadBuildHelper("SeatPlacement")
local alignChair = loadBuildHelper("ChairAlignment")
local ShelfStack = loadBuildHelper("ShelfStack")

-- Restore a lost edge reservation without moving any furniture. Proximity
-- alone is insufficient: the seat must already match the snap pose.
local function repairSeatLink(folder, seat, partner)
	if not seatPlacement or seat:FindFirstChild("SnappedSquareWoodenTable") then return end
	local frame, size = seat:GetBoundingBox()
	if seat.Name == "Sitting Cushion" then size = Vector3.new(2, size.Y, 2) end
	local snap = seatPlacement(folder, seat.Name, seat, frame.Position, frame, size,
		frame.Rotation, frame.Y - size.Y / 2, nil, nil, seat, partner)
	if not snap or (snap.Target.Position - frame.Position).Magnitude > 0.05 then return end
	local otherFrame, otherSize = snap.Other:GetBoundingBox()
	local floorGap = (frame.Y - size.Y / 2) - (otherFrame.Y - otherSize.Y / 2)
	local actualSeat = seat:FindFirstChildWhichIsA("Seat", true)
	if actualSeat and math.abs(floorGap) <= 0.1 and actualSeat.CFrame.LookVector:Dot(snap.Facing) >= 0.999 then
		setSnappedSquareTable(seat, snap.Other)
	end
end

local function setCushionFloorReference(model, seat, floorY)
	-- Older saves store the imported asset pivot, which can be tilted.
	model:SetAttribute("LegacyBoundsOffset", model:GetPivot():PointToObjectSpace(model:GetBoundingBox().Position))
	-- Define the placement axes without rotating any of the showroom artwork.
	-- The base is level, faces with the seat, and rests exactly on the floor.
	local footprint = Instance.new("Part")
	footprint.Name = "SittingCushionPlacementFootprint"
	footprint.Anchored = true
	footprint.Transparency = 1
	footprint.CanCollide = false
	footprint.CanTouch = false
	footprint.CanQuery = false
	footprint.Size = Vector3.new(2, 0.05, 2)
	footprint.CFrame = CFrame.new(seat.Position.X, floorY + footprint.Size.Y / 2, seat.Position.Z) * seat.CFrame.Rotation
	footprint.Parent = model
	model.PrimaryPart = footprint
end
placeBuildShelfFunction.OnServerInvoke = function(player, itemName, surfacePosition, rotationY, existingModel, requestedTallWall, attachWindowToWall, colorIndex, wallBefore, wallAfter, turns, floorBounds, requestedWallLength, applyToAll)
	local isFloor = FloorTiles and FloorTiles.isFloor(itemName)
	if (itemName ~= "Single Wooden Shelf" and itemName ~= "Double Wooden Shelf"
		and itemName ~= "Computer Table" and itemName ~= "Checkout Counter"
		and itemName ~= "Small Table" and itemName ~= "Sitting Cushion"
		and itemName ~= "Square Wooden Table" and itemName ~= "Wooden Chair"
		and itemName ~= "Lantern" and itemName ~= "Table Lamp" and itemName ~= "Ceiling Light"
		and itemName ~= "Wooden Tall Wall" and itemName ~= "Wooden Short Wall"
		and itemName ~= "Wooden Grid Door" and itemName ~= "Wooden Sliding Glass Window"
		and itemName ~= "Wooden Door" and not isFloor)
		or typeof(surfacePosition) ~= "Vector3" or typeof(rotationY) ~= "number" then
		return false, "Invalid object placement request."
	end
	colorIndex = tonumber(colorIndex) or 1
	if colorIndex % 1 ~= 0 or not placedObjectColorTints[colorIndex] then
		return false, "Invalid object color."
	end
	rotationY = math.rad(math.round(math.deg(rotationY) / 90) * 90)
	local character = player.Character
	local rootPart = character and character:FindFirstChild("HumanoidRootPart")
	if not rootPart then
		return false, "Your character is not ready."
	end

	local placementArea
	local placementFloors = {}
	local furnitureFloor
	for _, showroomArea in ipairs({furnitureLand, bookProductsArea}) do
		local areaFloor = showroomArea:FindFirstChild("GrayFloor")
		if areaFloor and areaFloor:IsA("BasePart") then
			local localRoot = areaFloor.CFrame:PointToObjectSpace(rootPart.Position)
			if math.abs(localRoot.X) <= areaFloor.Size.X / 2
				and math.abs(localRoot.Z) <= areaFloor.Size.Z / 2
				and localRoot.Y >= -4 and localRoot.Y <= 24 then
				placementArea = showroomArea
				furnitureFloor = areaFloor
				table.insert(placementFloors, areaFloor)
				break
			end
		end
	end

	local plot
	if not placementArea then
		local landLayout = Workspace:FindFirstChild("LandLayout")
		if landLayout then
			for _, candidate in ipairs(landLayout:GetChildren()) do
				local canBuild = tonumber(candidate:GetAttribute("OwnerUserId")) == player.UserId
				local authorizedUserIds = candidate:GetAttribute("AuthorizedUserIds") or ""
				if not canBuild then
					for userIdText in string.gmatch(authorizedUserIds, "[^,]+") do
						if tonumber(userIdText) == player.UserId then
							canBuild = true
							break
						end
					end
				end
				if canBuild then
					for _, square in ipairs(candidate:GetChildren()) do
						local requiredProgress = ({Square1 = 0, Square2 = 2, Square3 = 1, Square4 = 3})[square.Name]
						local floorPart = square:FindFirstChild("SquareFloor")
						if requiredProgress ~= nil
							and (tonumber(candidate:GetAttribute("Land1SpaceProgress")) or 0) >= requiredProgress
							and floorPart and floorPart:IsA("BasePart") then
							local localRoot = floorPart.CFrame:PointToObjectSpace(rootPart.Position)
							if math.abs(localRoot.X) <= floorPart.Size.X / 2
								and math.abs(localRoot.Z) <= floorPart.Size.Z / 2
								and localRoot.Y >= -4 and localRoot.Y <= 24 then
								plot = candidate
								break
							end
						end
					end
					if plot then
						placementArea = plot
						local progress = tonumber(plot:GetAttribute("Land1SpaceProgress")) or 0
						local unlocks = {Square1 = 0, Square2 = 2, Square3 = 1, Square4 = 3}
						for _, square in ipairs(plot:GetChildren()) do
							local floorPart = square:FindFirstChild("SquareFloor")
							if unlocks[square.Name] ~= nil and progress >= unlocks[square.Name]
								and floorPart and floorPart:IsA("BasePart") then
								table.insert(placementFloors, floorPart)
							end
						end
						break
					end
				end
			end
		end
	end
	if placementArea and not isFurnitureShowroomArea(placementArea) then
		local reason = buildBlocked(placementArea)
		if reason then return false, reason end
	end
	local allTabletops = if itemName == "Wooden Tall Wall" or itemName == "Wooden Short Wall" or isFloor
		or itemName == "Sitting Cushion" or itemName == "Wooden Chair"
		then {} else getBuildTabletops(placementArea)
	local buildTabletops = if itemName == "Small Table" or itemName == "Square Wooden Table"
		or itemName == "Computer Table" or itemName == "Checkout Counter" then {} else allTabletops
	for _, tabletop in ipairs(buildTabletops) do
		if tabletop:FindFirstAncestorOfClass("Model") ~= existingModel then
			table.insert(placementFloors, tabletop)
		end
	end
	if not placementArea or #placementFloors == 0 then
		return false, "Enter your plot or the furniture area to place the object."
	end
	local movingModel
	if existingModel ~= nil then
		local placedFurniture = placementArea:FindFirstChild("PlacedFurniture")
		if typeof(existingModel) ~= "Instance" or not existingModel:IsA("Model")
			or not placedFurniture or not existingModel:IsDescendantOf(placedFurniture)
			or existingModel.Name ~= itemName then
			return false, "That placed object cannot be moved from here."
		end
		movingModel = existingModel
	end
	local function commitPlacementColor(model, folder)
		applyPlacedObjectColor(model, colorIndex)
		if applyToAll ~= true or itemName == "Sitting Cushion" then return end
		for _, other in ipairs(folder:GetChildren()) do
			if other ~= model and other:IsA("Model") and other.Name == itemName
				and (plot or other:GetAttribute("PlacedByUserId") == player.UserId)
				and other:GetAttribute("BuildColorIndex") ~= colorIndex then
				applyPlacedObjectColor(other, colorIndex)
			end
		end
	end
	local carriedLamps = if tabletopLamps then tabletopLamps(movingModel, allTabletops) else {}
	local windowsAttachedToMovingWall = {}
	if movingModel and itemName == "Wooden Tall Wall" then
		if movingModel:GetAttribute("WallLength") == 2 and movingModel:GetAttribute("HasWindow") then
			return false, "Move or remove the window before moving its support."
		end
		local placedFurniture = placementArea:FindFirstChild("PlacedFurniture")
		if placedFurniture then
			for _, candidate in ipairs(placedFurniture:GetChildren()) do
				if candidate:IsA("Model") and (candidate.Name == "Wooden Grid Door" or candidate.Name == "Wooden Sliding Glass Window") then
					local binding = candidate:FindFirstChild("BoundTallWall")
					if binding and binding:IsA("ObjectValue") and binding.Value == movingModel then
						table.insert(windowsAttachedToMovingWall, {
							Model = candidate,
							RelativePivot = movingModel:GetPivot():ToObjectSpace(candidate:GetPivot()),
						})
					end
				end
			end
		end
	end

	local shelfSource = furnitureLand:FindFirstChild(itemName)
	if not shelfSource or not shelfSource:IsA("Model") then
		return false, "That object is unavailable."
	end
	local isWindowItem = itemName == "Wooden Grid Door" or itemName == "Wooden Sliding Glass Window"
	if isWindowItem then
		if not WallPath then return false, "Window placement is unavailable right now." end
		local placedFurniture = placementArea:FindFirstChild("PlacedFurniture")
		local previous = WallPath.windowSupports(movingModel)
		local boundTallWall = requestedTallWall
		local walls, center = WallPath.openingWalls(placedFurniture, boundTallWall, previous, surfacePosition, true)
		if not walls or attachWindowToWall == false then
			return false, "Use 2 adjoining one-grid tall walls or 1 full tall wall with no openings."
		end
		local windowSource = movingModel or shelfSource
		local sourceBoundsCFrame, _ = windowSource:GetBoundingBox()
		local wallBoundsCFrame = CFrame.new(center)
		local wallFramePart = boundTallWall:FindFirstChildWhichIsA("BasePart", true)
		if not wallFramePart then
			return false, "That Wooden Tall Wall is unavailable."
		end
		local boundsRelativeToPivot = windowSource:GetPivot():ToObjectSpace(sourceBoundsCFrame)
		local targetBoundsCFrame = CFrame.new(wallBoundsCFrame.Position)
			* CFrame.Angles(0, rotationY, 0) * wallFramePart.CFrame.Rotation
		local model = movingModel or shelfSource:Clone()
		model.Name = itemName
		model:SetAttribute("PlacedRotationY", rotationY)
		if not movingModel then
			model:SetAttribute("PlacedByUserId", player.UserId)
			for _, descendant in ipairs(model:GetDescendants()) do
				if descendant:IsA("BasePart") then
					descendant.Anchored = true
					descendant.CanCollide = true
					descendant.CanTouch = isWindowItem
					descendant.CanQuery = true
				elseif descendant:IsA("BillboardGui") then
					descendant:Destroy()
				end
			end
		end
		if movingModel then
			local closeWindow = closeWindowForMoveCallbacks[model]
			if closeWindow then
				closeWindow()
			end
		end
		model:PivotTo(targetBoundsCFrame * boundsRelativeToPivot:Inverse())
		clearWindowSupports(model, placedFurniture)
		bindWindowSupports(model, walls)
		model.Parent = placedFurniture
		bindWindowSlideAnimation(model)
		if model:GetAttribute("WindowRemovalCleanupConnected") ~= true then
			model:SetAttribute("WindowRemovalCleanupConnected", true)
			local function restoreOpeningIfWindowRemoved(forceRestore)
				if not forceRestore and model:IsDescendantOf(placedFurniture) then
					return
				end
				clearWindowSupports(model, placedFurniture)
			end
			model.AncestryChanged:Connect(function()
				restoreOpeningIfWindowRemoved(false)
			end)
			model.Destroying:Connect(function()
				restoreOpeningIfWindowRemoved(true)
			end)
		end
		commitPlacementColor(model, placedFurniture)
		if persistPlotBuild and plot and placementArea ~= furnitureLand then
			task.spawn(persistPlotBuild, plot)
		end
		land1SoundEvent:FireAllClients("ObjectPlaced", model)
		return true
	end
	if itemName == "Wooden Door" and attachWindowToWall == true then
		local placedFurniture = placementArea:FindFirstChild("PlacedFurniture")
		if not placedFurniture then
			return false, "Use 4 one-grid or 2 full tall walls."
		end
		local previousWalls = {}
		if movingModel then
			local oldWallFolder = movingModel:FindFirstChild("BoundTallWalls")
			if oldWallFolder then
				for _, value in ipairs(oldWallFolder:GetChildren()) do
					if value:IsA("ObjectValue") and value.Value then
						table.insert(previousWalls, value.Value)
					end
				end
			end
		end
		local primaryWall = requestedTallWall
		if primaryWall == nil then
			primaryWall = previousWalls[1]
		end
		if not WallPath then return false, "Door placement is unavailable right now." end
		local boundWalls, wallCenter = WallPath.openingWalls(placedFurniture, primaryWall, previousWalls, surfacePosition, false)
		if not boundWalls then
			return false, "Use 4 adjoining one-grid tall walls or 2 full tall walls with no openings."
		end
		local wallFramePart = primaryWall:FindFirstChildWhichIsA("BasePart", true)
		local doorSource = movingModel or shelfSource
		local sourceBoundsCFrame, sourceBoundsSize = doorSource:GetBoundingBox()
		local boundsRelativeToPivot = doorSource:GetPivot():ToObjectSpace(sourceBoundsCFrame)
		wallCenter += Vector3.new(0, (sourceBoundsSize.Y - 10) / 2, 0)
		local targetBoundsCFrame = CFrame.new(wallCenter)
			* CFrame.Angles(0, rotationY, 0) * wallFramePart.CFrame.Rotation
		local model = movingModel or shelfSource:Clone()
		model.Name = itemName
		model:SetAttribute("PlacedRotationY", rotationY)
		if not movingModel then
			model:SetAttribute("PlacedByUserId", player.UserId)
			for _, descendant in ipairs(model:GetDescendants()) do
				if descendant:IsA("BasePart") then
					descendant.Anchored = true
					descendant.CanCollide = true
					descendant.CanTouch = false
					descendant.CanQuery = true
				elseif descendant:IsA("BillboardGui") then
					descendant:Destroy()
				end
			end
		end
		if movingModel then
			local closeDoor = closeWindowForMoveCallbacks[model]
			if closeDoor then
				closeDoor()
			end
		end
		model:PivotTo(targetBoundsCFrame * boundsRelativeToPivot:Inverse())
		for _, oldWall in ipairs(previousWalls) do
			if oldWall.Parent == placedFurniture
				and not table.find(boundWalls, oldWall) then
				setTallWallDoorOpening(oldWall, false)
			end
		end
		local oldWallFolder = model:FindFirstChild("BoundTallWalls")
		if oldWallFolder then
			oldWallFolder:Destroy()
		end
		local wallFolder = Instance.new("Folder")
		wallFolder.Name = "BoundTallWalls"
		wallFolder.Parent = model
		for index, wall in ipairs(boundWalls) do
			local wallValue = Instance.new("ObjectValue")
			wallValue.Name = "Wall" .. index
			wallValue.Value = wall
			wallValue.Parent = wallFolder
			setTallWallDoorOpening(wall, true)
		end
		model.Parent = placedFurniture
		bindWindowSlideAnimation(model)
		if model:GetAttribute("DoorRemovalCleanupConnected") ~= true then
			model:SetAttribute("DoorRemovalCleanupConnected", true)
			local function restoreDoorWallOpenings(forceRestore)
				if not forceRestore and model:IsDescendantOf(placedFurniture) then
					return
				end
				local currentFolder = model:FindFirstChild("BoundTallWalls")
				if currentFolder then
					for _, value in ipairs(currentFolder:GetChildren()) do
						local wall = value:IsA("ObjectValue") and value.Value or nil
						if wall and wall.Parent == placedFurniture then
							setTallWallDoorOpening(wall, false)
						end
					end
				end
			end
			model.AncestryChanged:Connect(function()
				restoreDoorWallOpenings(false)
			end)
			model.Destroying:Connect(function()
				restoreDoorWallOpenings(true)
			end)
		end
		commitPlacementColor(model, placedFurniture)
		if persistPlotBuild and plot and placementArea ~= furnitureLand then
			task.spawn(persistPlotBuild, plot)
		end
		land1SoundEvent:FireAllClients("ObjectPlaced", model)
		return true
	end
	local modelSource = movingModel or shelfSource
	local measure = if ShelfStack then ShelfStack.bounds else modelSource.GetBoundingBox
	local sourceBoundsCFrame, sourceBoundsSize = measure(modelSource)
	-- Wall models can have a world-aligned pivot. The plank defines their width axis.
	local function wallFrame(wall)
		local plank = wall:FindFirstChildWhichIsA("BasePart", true)
		return CFrame.new(wall:GetBoundingBox().Position) * plank.CFrame.Rotation
	end
	if itemName == "Wooden Tall Wall" or itemName == "Wooden Short Wall" then
		sourceBoundsCFrame = wallFrame(modelSource)
	end
	local originalRotationY = movingModel and (tonumber(movingModel:GetAttribute("PlacedRotationY")) or 0) or 0
	local referenceBoundsRotation = if movingModel
		then CFrame.Angles(0, -originalRotationY, 0) * sourceBoundsCFrame.Rotation
		else sourceBoundsCFrame.Rotation
	local placementBoundsSize = if itemName == "Sitting Cushion"
		then Vector3.new(2, sourceBoundsSize.Y, 2)
	elseif itemName == "Checkout Counter" then Vector3.new(6, sourceBoundsSize.Y, 8)
	elseif itemName == "Single Wooden Shelf" then Vector3.new(2, sourceBoundsSize.Y, 4)
	elseif itemName == "Double Wooden Shelf" then Vector3.new(2, sourceBoundsSize.Y, 6)
	elseif itemName == "Wooden Tall Wall" or itemName == "Wooden Short Wall" then
		Vector3.new(if not movingModel and requestedWallLength == 2 then 2 else modelSource:GetAttribute("WallLength") or 4, sourceBoundsSize.Y, 0.1)
		else sourceBoundsSize
	local placementRotation = CFrame.Angles(0, rotationY, 0) * referenceBoundsRotation
	local footprintX, footprintZ
	if itemName == "Sitting Cushion" then
		footprintX, footprintZ = 2, 2
	elseif itemName == "Wooden Tall Wall" or itemName == "Wooden Short Wall" then
		local widthAxis = placementRotation.RightVector
		if math.abs(widthAxis.X) >= math.abs(widthAxis.Z) then
			footprintX, footprintZ = placementBoundsSize.X, 0
		else
			footprintX, footprintZ = 0, placementBoundsSize.X
		end
	else
		footprintX = math.abs(placementRotation.RightVector.X) * placementBoundsSize.X
			+ math.abs(placementRotation.LookVector.X) * placementBoundsSize.Z
		footprintZ = math.abs(placementRotation.RightVector.Z) * placementBoundsSize.X
			+ math.abs(placementRotation.LookVector.Z) * placementBoundsSize.Z
	end
	local gridOriginX, gridOriginZ
	if isFurnitureShowroomArea(placementArea) then
		gridOriginX = furnitureFloor.Position.X - furnitureFloor.Size.X / 2
		gridOriginZ = furnitureFloor.Position.Z - furnitureFloor.Size.Z / 2
	else
		local plotCenterX = tonumber(plot:GetAttribute("PlotCenterX")) or plot:GetPivot().Position.X
		local plotCenterZ = tonumber(plot:GetAttribute("PlotCenterZ")) or plot:GetPivot().Position.Z
		gridOriginX = plotCenterX - (tonumber(plot:GetAttribute("PlotWidth")) or 64) / 2
		gridOriginZ = plotCenterZ - (tonumber(plot:GetAttribute("PlotDepth")) or 64) / 2
	end
	local wallOffsetX, wallOffsetZ
	if itemName == "Wooden Tall Wall" or itemName == "Wooden Short Wall" then
		wallOffsetX, wallOffsetZ = (footprintX / 2) % 2, (footprintZ / 2) % 2
	end
	local offsetX = if wallOffsetX ~= nil then wallOffsetX
		elseif itemName == "Lantern" then 0
		elseif itemName == "Table Lamp" then 1 else (footprintX / 2) % 2
	local offsetZ = if wallOffsetZ ~= nil then wallOffsetZ
		elseif itemName == "Lantern" then 0
		elseif itemName == "Table Lamp" then 1 else (footprintZ / 2) % 2
	local supportTableTop
	for _, tabletop in ipairs(buildTabletops) do
		local localPosition = tabletop.CFrame:PointToObjectSpace(surfacePosition)
		if itemName == "Ceiling Light"
			and math.abs(localPosition.X) <= tabletop.Size.X / 2
			and math.abs(localPosition.Z) <= tabletop.Size.Z / 2
			and math.abs(localPosition.Y - tabletop.Size.Y / 2) <= 0.4 then
			return false, "Ceiling Lights cannot be placed on tables."
		end
		if math.abs(localPosition.X) <= tabletop.Size.X / 2
			and math.abs(localPosition.Z) <= tabletop.Size.Z / 2
			and math.abs(localPosition.Y - tabletop.Size.Y / 2) <= 0.4
			and tabletop:FindFirstAncestorOfClass("Model") ~= movingModel then
			supportTableTop = tabletop
			break
		end
	end
	local tableLocalPosition = supportTableTop and supportTableTop.CFrame:PointToObjectSpace(surfacePosition)
	local stacked = supportTableTop and supportTableTop.Name == "Top"
		and (itemName == "Single Wooden Shelf" or itemName == "Double Wooden Shelf")
	if stacked and not ShelfStack then return false, "Shelf stacking is unavailable right now." end
	local snappedX, snappedZ
	if supportTableTop then
		local localX = snapTableCoordinate(tableLocalPosition.X, supportTableTop.Size.X, footprintX)
		local localZ = snapTableCoordinate(tableLocalPosition.Z, supportTableTop.Size.Z, footprintZ)
		if stacked then
			local limit = math.max(0, (supportTableTop.Size.Z - placementBoundsSize.Z) / 2)
			localX, localZ = 0, math.clamp(math.round(tableLocalPosition.Z), -limit, limit)
		end
		local snappedWorld = supportTableTop.CFrame:PointToWorldSpace(Vector3.new(localX, supportTableTop.Size.Y / 2, localZ))
		snappedX, snappedZ = snappedWorld.X, snappedWorld.Z
	else
		snappedX = gridOriginX + offsetX + math.round((surfacePosition.X - gridOriginX - offsetX) / 2) * 2
		snappedZ = gridOriginZ + offsetZ + math.round((surfacePosition.Z - gridOriginZ - offsetZ) / 2) * 2
	end
	if itemName == "Wooden Tall Wall" and placementBoundsSize.X == 4 then
		local placedFurniture = placementArea:FindFirstChild("PlacedFurniture")
		if placedFurniture then
			local wallAxis = (CFrame.Angles(0, rotationY, 0) * referenceBoundsRotation).RightVector
			for _, door in ipairs(placedFurniture:GetChildren()) do
				if door:IsA("Model") and door.Name == "Wooden Door" then
					local doorPart = door:FindFirstChild("WoodenDoorHeader", true)
					if doorPart and doorPart:IsA("BasePart") then
						local doorBoundsCFrame, doorBoundsSize = door:GetBoundingBox()
						local doorFrame = CFrame.new(doorBoundsCFrame.Position) * doorPart.CFrame.Rotation
						local candidateCenter = Vector3.new(snappedX, doorBoundsCFrame.Position.Y, snappedZ)
						local localCenter = doorFrame:PointToObjectSpace(candidateCenter)
						local distanceFromDoorCenter = math.abs(localCenter.X)
						local wallCenterAtDoorEdge = doorBoundsSize.X / 2 + 2
						if math.abs(wallAxis:Dot(doorFrame.RightVector)) > 0.98
							and distanceFromDoorCenter >= wallCenterAtDoorEdge - 0.15
							and distanceFromDoorCenter <= wallCenterAtDoorEdge + 2.2
							and math.abs(localCenter.Z) <= 0.5 then
							local side = if localCenter.X < 0 then -1 else 1
							local joinedCenter = doorBoundsCFrame.Position
								+ doorFrame.RightVector * side * (doorBoundsSize.X / 2 + 2)
							snappedX = joinedCenter.X
							snappedZ = joinedCenter.Z
							break
						end
					end
				end
			end
		end
	end
	local isWallItem = itemName == "Wooden Tall Wall" or itemName == "Wooden Short Wall"
	local function isInsideBuildFloor(candidate, point)
		local localPoint = candidate.CFrame:PointToObjectSpace(point)
		local tolerance = if isWallItem or candidate.Name == "Top" then 0.001 else 0
		return math.abs(localPoint.X) <= candidate.Size.X / 2 + tolerance
			and math.abs(localPoint.Z) <= candidate.Size.Z / 2 + tolerance
	end
	if isWallItem then
		wallBefore, wallAfter = wallBefore or 0, wallAfter or 0
		if type(wallBefore) ~= "number" or type(wallAfter) ~= "number"
			or wallBefore % 1 ~= 0 or wallAfter % 1 ~= 0
			or wallBefore < 0 or wallAfter < 0 or placementBoundsSize.X + 2 * (wallBefore + wallAfter) > 128 then
			return false, "Invalid wall length."
		end
	end
	local floorPart = supportTableTop
	if not floorPart then
		local closestTopDistance = math.huge
		for _, candidate in ipairs(placementFloors) do
			local point = Vector3.new(snappedX, surfacePosition.Y, snappedZ)
			local localPosition = candidate.CFrame:PointToObjectSpace(point)
			local topDistance = math.abs(localPosition.Y - candidate.Size.Y / 2)
			if isInsideBuildFloor(candidate, point)
				and topDistance <= 2 and topDistance < closestTopDistance then
				floorPart = candidate
				closestTopDistance = topDistance
			end
		end
	end
	if not floorPart then
		return false, "Place the object on an unlocked floor."
	end

	local snap
	if (itemName == "Wooden Chair" or itemName == "Sitting Cushion") and alignChair then
		local center = Vector3.new(snappedX, floorPart.Position.Y + (floorPart.Size.Y + sourceBoundsSize.Y) / 2, snappedZ)
		local aligned = alignChair(placementArea:FindFirstChild("PlacedFurniture"), movingModel, center, itemName)
		snappedX, snappedZ = aligned.X, aligned.Z
	end
	if itemName == "Sitting Cushion" or itemName == "Wooden Chair" then
		if not seatPlacement then return false, "Seat placement is unavailable." end
		local floorY = floorPart.Position.Y + floorPart.Size.Y / 2
		local requested = CFrame.new(snappedX, floorY + sourceBoundsSize.Y / 2, snappedZ) * placementRotation
		local blocked
		snap, blocked = seatPlacement(placementArea:FindFirstChild("PlacedFurniture"), itemName, movingModel,
			surfacePosition, requested, placementBoundsSize, referenceBoundsRotation, floorY, gridOriginX, gridOriginZ, modelSource)
		if blocked then return false, "A seat already occupies that spot." end
		if snap then
			snappedX, snappedZ, rotationY = snap.Target.X, snap.Target.Z, snap.Yaw
			placementRotation = snap.Target.Rotation
		end
	end
	local sampleOffsets = {
		Vector2.new(-footprintX / 2, -footprintZ / 2),
		Vector2.new(-footprintX / 2, footprintZ / 2),
		Vector2.new(footprintX / 2, -footprintZ / 2),
		Vector2.new(footprintX / 2, footprintZ / 2),
	}
	local floorOffsets
	if isFloor then
		if floorBounds == nil then floorBounds = FloorTiles.new() end
		local center = Vector3.new(snappedX, floorPart.Position.Y + floorPart.Size.Y / 2, snappedZ)
		local available, reason, offsets = FloorTiles.available(center, floorBounds, placementFloors,
			placementArea:FindFirstChild("PlacedFurniture"), movingModel)
		if not available then return false, reason end
		floorOffsets = offsets
		snappedX += offsets[1].X
		snappedZ += offsets[1].Z
	end
	local wallPath
	if isWallItem then
		if not WallPath then return false, "Wall placement is unavailable right now." end
		table.clear(sampleOffsets)
		local baseY = floorPart.Position.Y + floorPart.Size.Y / 2
		local frame = CFrame.new(snappedX, baseY + sourceBoundsSize.Y / 2, snappedZ) * placementRotation
		local function floorAt(point)
			for _, candidate in ipairs(placementFloors) do
				if isInsideBuildFloor(candidate, point) then return true end
			end
			return false
		end
		local reason
		wallPath, reason = WallPath.build(frame, placementBoundsSize.X, wallBefore, wallAfter, turns,
			floorAt, placementArea:FindFirstChild("PlacedFurniture"), movingModel, baseY)
		if not wallPath or reason then return false, reason or "Invalid wall path." end
	end
	local coverageSurfaces = if supportTableTop then {supportTableTop} else placementFloors
	if stacked then
		local frame = CFrame.new(snappedX, surfacePosition.Y, snappedZ) * placementRotation
		if not ShelfStack.fits(supportTableTop, frame, placementBoundsSize) then
			return false, "Keep the upper shelf fully supported by the shelf below."
		end
		table.clear(sampleOffsets)
	end
	for _, offset in ipairs(sampleOffsets) do
		local point = Vector3.new(snappedX + offset.X, surfacePosition.Y, snappedZ + offset.Y)
		local covered = false
		for _, candidate in ipairs(coverageSurfaces) do
			if isInsideBuildFloor(candidate, point) then
				covered = true
				break
			end
		end
		if not covered then
			return false, "Keep the object fully inside your unlocked floor."
		end
	end

	local boundsCenter = Vector3.new(
		snappedX,
		floorPart.Position.Y + floorPart.Size.Y / 2
			+ (if itemName == "Ceiling Light" then 9.5 else sourceBoundsSize.Y / 2),
		snappedZ
	)
	local pairFloorPart = floorPart
	if supportTableTop then
		local highestFloorTop = -math.huge
		local floorPoint = Vector3.new(snappedX, surfacePosition.Y, snappedZ)
		for _, candidate in ipairs(placementFloors) do
			if table.find(buildTabletops, candidate) or not isInsideBuildFloor(candidate, floorPoint) then
				continue
			end
			local candidateTop = candidate.Position.Y + candidate.Size.Y / 2
			if candidateTop > highestFloorTop then
				highestFloorTop = candidateTop
				pairFloorPart = candidate
			end
		end
	end
	local targetBoundsCFrame = if snap then snap.Target
		else CFrame.new(boundsCenter) * CFrame.Angles(0, rotationY, 0) * referenceBoundsRotation
	local overlapParams = OverlapParams.new()
	overlapParams.FilterType = Enum.RaycastFilterType.Include
	local overlapArea = placementArea
	if isFurnitureShowroomArea(placementArea) then
		-- Furniture area display models are examples, not placement obstructions.
		overlapArea = placementArea:FindFirstChild("PlacedFurniture")
	end
	overlapParams.FilterDescendantsInstances = if overlapArea then {overlapArea} else {}
	overlapParams.RespectCanCollide = false
	local overlapSize = Vector3.new(
		math.max(0.01, placementBoundsSize.X - 0.04),
		math.max(0.01, sourceBoundsSize.Y - 0.04),
		math.max(0.01, placementBoundsSize.Z - 0.04)
	)
	-- Floor coverings can sit underneath furniture, so they may overlap placed objects.
	local allowsObjectOverlap = isFloor
		or itemName == "Wooden Grid Door" or itemName == "Wooden Sliding Glass Window"
		or isWallItem
	if not allowsObjectOverlap then
	for _, part in ipairs(Workspace:GetPartBoundsInBox(targetBoundsCFrame, overlapSize, overlapParams)) do
		if stacked and ShelfStack.canTouch(part, targetBoundsCFrame, placementBoundsSize, supportTableTop) then continue end
		local partOfSmallTable = itemName == "Sitting Cushion" and part:FindFirstAncestor("Small Table") ~= nil
		local partOfSittingCushion = itemName == "Small Table" and part:FindFirstAncestor("Sitting Cushion") ~= nil
		local partOfChairTablePair = (itemName == "Square Wooden Table" and part:FindFirstAncestor("Wooden Chair") ~= nil)
			or (itemName == "Wooden Chair" and part:FindFirstAncestor("Square Wooden Table") ~= nil)
		local partOfWoodWall = part:FindFirstAncestor("Wooden Tall Wall") ~= nil
			or part:FindFirstAncestor("Wooden Short Wall") ~= nil
		local partOfWindow = part:FindFirstAncestor("Wooden Grid Door") ~= nil
			or part:FindFirstAncestor("Wooden Sliding Glass Window") ~= nil
		local partOfDoor = itemName == "Wooden Door"
			and part:FindFirstAncestor("Wooden Door") ~= nil
		local partOfFloor = part:FindFirstAncestor("Tatami Floor") ~= nil
			or part:FindFirstAncestor("Straight Planks") ~= nil
		local isPlotBoundaryPart = plot ~= nil
			and part:IsDescendantOf(plot)
			and (part.Name == "PlotWallBarrier" or part.Name == "PlotLowWallCourse"
				or part.Name == "PlotLowWallJoint" or part.Name == "PlotWallJoint"
				or part.Name == "PlotGateBarrier")
		local besideWall = (partOfWoodWall or isPlotBoundaryPart) and WallPath
			and WallPath.beside(part, targetBoundsCFrame, placementBoundsSize, itemName)
		local plotBoundaryOverlapAllowed = isPlotBoundaryPart and (besideWall or part.Size.X <= 0.11 or part.Size.Z <= 0.11)
		if itemName == "Wooden Door" and part:FindFirstAncestor("Wooden Tall Wall") and not besideWall then
			return false, "Attach the door to 4 one-grid or 2 full tall walls."
		end
		local wallOverlapAllowed = partOfWoodWall and (besideWall or itemName ~= "Checkout Counter")
		local partOfMovingModel = movingModel ~= nil and part:IsDescendantOf(movingModel)
		if carriedLamps[part:FindFirstAncestor("Table Lamp")] then continue end
		if not partOfMovingModel and not partOfSmallTable and not partOfSittingCushion and not partOfChairTablePair and not wallOverlapAllowed and not partOfWindow and not partOfDoor and not partOfFloor and not plotBoundaryOverlapAllowed
			and part.Name ~= "GrayFloor" and part.Name ~= "SquareFloor"
			and part.Name ~= "BuildGridLine" and part.Name ~= "FurnitureGridLine" then
			if itemName == "Single Wooden Shelf" or itemName == "Double Wooden Shelf" then
				local obstacle = part:FindFirstAncestorOfClass("Model")
				warn("Shelf placement blocked by", part:GetFullName(), "at", part.Position,
					"target", targetBoundsCFrame.Position, "support", floorPart:GetFullName())
				return false, "Blocked by " .. (obstacle and obstacle.Name or part.Name) .. "."
			end
			return false, "There is another object in that spot."
		end
	end
	end

	local function newSection()
		local model = shelfSource:Clone()
		model.Name = itemName
		model:SetAttribute("PlacedByUserId", player.UserId)
		-- Configure each cloned model before parenting it to the plot.
		for _, descendant in ipairs(model:GetDescendants()) do
			if descendant:IsA("BasePart") then
				descendant.Anchored = true
				descendant.CanCollide = true
				descendant.CanTouch = isWindowItem
				descendant.CanQuery = true
			elseif descendant:IsA("BillboardGui") then
				descendant:Destroy()
			end
		end
		return model
	end
	local placedFurniture = placementArea:FindFirstChild("PlacedFurniture")
	local isSeat = itemName == "Wooden Chair" or itemName == "Sitting Cushion"
	local seatName = if itemName == "Small Table" or itemName == "Sitting Cushion" then "Sitting Cushion" else "Wooden Chair"
	local tableName = if seatName == "Sitting Cushion" then "Small Table" else "Square Wooden Table"
	if itemName == tableName or itemName == "Computer Table" or itemName == "Checkout Counter" then
		if not seatPlacement then return false, "Seat and table placement is unavailable." end
		local blocked, reason
		snap, blocked, reason = seatPlacement(placedFurniture, itemName, movingModel, surfacePosition,
			targetBoundsCFrame, placementBoundsSize, referenceBoundsRotation, pairFloorPart.Position.Y + pairFloorPart.Size.Y / 2,
			gridOriginX, gridOriginZ)
		if blocked then return false, reason or "A seat already occupies that spot." end
		if snap then
			targetBoundsCFrame = snap.Target
		end
	end
	local model = movingModel or newSection()
	if wallPath and not movingModel and placementBoundsSize.X == 2 then
		resizeWallPanel(model, 2)
	end
	model.Name = itemName
	model:SetAttribute("PlacedRotationY", rotationY)
	local boundsRelativeToPivot = modelSource:GetPivot():ToObjectSpace(sourceBoundsCFrame)
	model:PivotTo(targetBoundsCFrame * boundsRelativeToPivot:Inverse())
	if isSeat then
		clearSnappedSquareTable(model)
	elseif itemName == tableName and movingModel and placedFurniture
		and (sourceBoundsCFrame.Position - targetBoundsCFrame.Position).Magnitude > 0.01 then
		for _, candidate in ipairs(placedFurniture:GetChildren()) do
			if candidate:IsA("Model") and candidate.Name == seatName then
				local binding = candidate:FindFirstChild("SnappedSquareWoodenTable")
				if binding and binding:IsA("ObjectValue") and binding.Value == movingModel then
					clearSnappedSquareTable(candidate)
				end
			end
		end
	end
	if snap then
		local chair = if isSeat then model else snap.Other
		setSnappedSquareTable(chair, if isSeat then snap.Other else model)
		if not isSeat then
			local relative = chair:GetPivot():ToObjectSpace(snap.Original)
			chair:PivotTo(snap.Seat * relative:Inverse())
			chair:SetAttribute("PlacedRotationY", snap.Yaw)
		end
		if seatName == "Sitting Cushion" then
			local seat = chair:FindFirstChild("CushionSeat", true)
			if seat and seat:IsA("Seat") then
				seat.CFrame = CFrame.lookAt(seat.Position, seat.Position + snap.Facing)
			end
		end
	end
	if itemName == "Sitting Cushion" then
		model.PrimaryPart.CanCollide = false
		model.PrimaryPart.CanTouch = false
	end
	local placedFurniture = placementArea:FindFirstChild("PlacedFurniture")
	if not placedFurniture then
		placedFurniture = Instance.new("Folder")
		placedFurniture.Name = "PlacedFurniture"
		placedFurniture.Parent = placementArea
	end

	if itemName == "Wooden Door" and movingModel and attachWindowToWall ~= true then
		local oldWallFolder = movingModel:FindFirstChild("BoundTallWalls")
		if oldWallFolder then
			for _, value in ipairs(oldWallFolder:GetChildren()) do
				local wall = value:IsA("ObjectValue") and value.Value or nil
				if wall and wall.Parent == placementArea:FindFirstChild("PlacedFurniture") then
					setTallWallDoorOpening(wall, false)
				end
			end
			oldWallFolder:Destroy()
		end
	end
	for lamp, relativePivot in pairs(carriedLamps) do
		if lamp.Parent == placedFurniture then
			lamp:PivotTo(model:GetPivot() * relativePivot)
			local oldYaw = tonumber(lamp:GetAttribute("PlacedRotationY")) or 0
			lamp:SetAttribute("PlacedRotationY", oldYaw + rotationY - originalRotationY)
		end
	end
	if #windowsAttachedToMovingWall > 0 then
		local newWallPivot = model:GetPivot()
		for _, attachedWindow in ipairs(windowsAttachedToMovingWall) do
			local windowModel = attachedWindow.Model
			if windowModel.Parent == placedFurniture then
				local closeWindow = closeWindowForMoveCallbacks[windowModel]
				if closeWindow then
					closeWindow()
				end
				windowModel:PivotTo(newWallPivot * attachedWindow.RelativePivot)
				local binding = windowModel:FindFirstChild("BoundTallWall")
				if binding and binding:IsA("ObjectValue") then
					binding.Value = model
				end
				bindWindowSlideAnimation(windowModel)
			end
		end
	end
	if floorOffsets then
		local sourcePivot = shelfSource:GetBoundingBox():ToObjectSpace(shelfSource:GetPivot())
		for i = 2, #floorOffsets do
			local offset = floorOffsets[i] - floorOffsets[1]
			local tile = newSection()
			tile:PivotTo((targetBoundsCFrame + offset) * sourcePivot)
			tile:SetAttribute("PlacedRotationY", rotationY)
			tile:SetAttribute("BuildSaveId", HttpService:GenerateGUID(false))
			applyPlacedObjectColor(tile, colorIndex)
			tile.Parent = placedFurniture
		end
	end
	commitPlacementColor(model, placedFurniture)
	if wallPath then
		local function freeHalf(wall)
			return wall:IsA("Model") and wall.Name == itemName and wall:GetAttribute("WallLength") == 2
				and not wall:GetAttribute("HasWindow") and not wall:GetAttribute("HasDoor")
		end
		local function mergeAdjacentHalf(panel)
			if not freeHalf(panel) then return end
			local frame = wallFrame(panel)
			for _, other in ipairs(placedFurniture:GetChildren()) do
				if other == model or not freeHalf(other)
					or other:GetAttribute("PlacedByUserId") ~= panel:GetAttribute("PlacedByUserId")
					or other:GetAttribute("BuildColorIndex") ~= panel:GetAttribute("BuildColorIndex") then continue end
				local neighbor = wallFrame(other)
				local delta = frame:PointToObjectSpace(neighbor.Position)
				if math.abs(frame.RightVector:Dot(neighbor.RightVector)) > 0.999
					and math.abs(math.abs(delta.X) - 2) < 0.01
					and math.abs(delta.Y) < 0.01 and math.abs(delta.Z) < 0.01 then
					-- Keep the placed panel's identity and cover exactly the two occupied cells.
					panel:PivotTo(panel:GetPivot() + (neighbor.Position - frame.Position) / 2)
					resizeWallPanel(panel, 4)
					other:Destroy()
					return
				end
			end
		end
		local relativePivot = wallFrame(shelfSource):ToObjectSpace(shelfSource:GetPivot())
		for _, segment in ipairs(wallPath.Sections) do
			local section = newSection()
			if segment.Length == 2 then resizeWallPanel(section, 2) end
			local rotation = (rotationY + segment.Yaw) % (2 * math.pi)
			local frame = CFrame.new(segment.Center) * CFrame.Angles(0, rotation, 0) * referenceBoundsRotation
			section:PivotTo(frame * relativePivot)
			section:SetAttribute("PlacedRotationY", rotation)
			section:SetAttribute("BuildSaveId", HttpService:GenerateGUID(false))
			applyPlacedObjectColor(section, colorIndex)
			mergeAdjacentHalf(section)
			section.Parent = placedFurniture
		end
		mergeAdjacentHalf(model)
	end
	model.Parent = placedFurniture
	if itemName == tableName then
		for _, candidate in ipairs(placedFurniture:GetChildren()) do
			if candidate.Name == seatName and candidate:IsA("Model")
				and (candidate:GetPivot().Position - targetBoundsCFrame.Position).Magnitude < 5 then
				repairSeatLink(placedFurniture, candidate, model)
			end
		end
	end
	if not model:GetAttribute("BuildSaveId") then
		model:SetAttribute("BuildSaveId", HttpService:GenerateGUID(false))
	end
	if isWindowItem or itemName == "Wooden Door" then
		bindWindowSlideAnimation(model)
	end
	if persistPlotBuild and plot and placementArea ~= furnitureLand then
		task.spawn(persistPlotBuild, plot)
	end
	land1SoundEvent:FireAllClients("ObjectPlaced", model)
	return true
end

local lantern = Instance.new("Model")
lantern.Name = "Lantern"
lantern.Parent = furnitureLand
local lanternBase = floor.Position + orientOffset(Vector3.new(-36, floor.Size.Y / 2, -39))
local lanternFrameColor = woodColor
local lanternPaperColor = Color3.fromRGB(255, 205, 125)
local lanternBodyBottom = 0.8
local lanternBodyHeight = 3.4
local lanternBodyCenter = lanternBodyBottom + lanternBodyHeight / 2
local function addLanternPart(name, size, offset, color, material, transparency)
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.Size = size
	part.Position = lanternBase + offset
	part.Color = color or lanternFrameColor
	part.Material = material or woodMaterial
	part.Transparency = transparency or 0
	WoodGrain.apply(part)
	part.Parent = lantern
	return part
end

-- Match the spawn point's Shoji lantern: raised body, warm glass, and a wood grid.
for _, xSign in ipairs({-1, 1}) do
	for _, zSign in ipairs({-1, 1}) do
		addLanternPart("LanternLeg", Vector3.new(0.16, lanternBodyBottom, 0.16), Vector3.new(xSign * 1.08, lanternBodyBottom / 2, zSign * 1.08))
		addLanternPart("LanternCornerPost", Vector3.new(0.16, lanternBodyHeight, 0.16), Vector3.new(xSign * 1.08, lanternBodyCenter, zSign * 1.08))
	end
end

addLanternPart("LanternBottomFrame", Vector3.new(2.5, 0.18, 2.5), Vector3.new(0, lanternBodyBottom - 0.09, 0))
for _, sideSign in ipairs({-1, 1}) do
	addLanternPart("ShojiPanel", Vector3.new(2.05, lanternBodyHeight - 0.2, 0.04), Vector3.new(0, lanternBodyCenter, sideSign * 1.1), lanternPaperColor, Enum.Material.Glass, 0.1)
	addLanternPart("ShojiPanel", Vector3.new(0.04, lanternBodyHeight - 0.2, 2.05), Vector3.new(sideSign * 1.1, lanternBodyCenter, 0), lanternPaperColor, Enum.Material.Glass, 0.1)
	for _, y in ipairs({1.5, 1.8, 2.1, 2.9, 3.2, 3.5}) do
		addLanternPart("ShojiCrossbar", Vector3.new(2.16, 0.07, 0.1), Vector3.new(0, y, sideSign * 1.13))
		addLanternPart("ShojiCrossbar", Vector3.new(0.1, 0.07, 2.16), Vector3.new(sideSign * 1.13, y, 0))
	end
	for _, xOffset in ipairs({-0.55, 0, 0.55}) do
		addLanternPart("ShojiGridBar", Vector3.new(0.07, lanternBodyHeight - 0.3, 0.1), Vector3.new(xOffset, lanternBodyCenter, sideSign * 1.13))
		addLanternPart("ShojiGridBar", Vector3.new(0.1, lanternBodyHeight - 0.3, 0.07), Vector3.new(sideSign * 1.13, lanternBodyCenter, xOffset))
	end
end

addLanternPart("LanternTopFrame", Vector3.new(2.5, 0.18, 2.5), Vector3.new(0, lanternBodyBottom + lanternBodyHeight + 0.09, 0))
addLanternPart("ShojiTopPanel", Vector3.new(2.1, 0.04, 2.1), Vector3.new(0, lanternBodyBottom + lanternBodyHeight + 0.2, 0), lanternPaperColor, Enum.Material.Glass, 0.1)
local lanternLight = addLanternPart("ShojiGlow", Vector3.new(0.65, 2.8, 0.65), Vector3.new(0, lanternBodyCenter, 0), lanternPaperColor, Enum.Material.Neon)
local pointLight = Instance.new("PointLight")
pointLight.Color = Color3.fromRGB(255, 190, 105)
pointLight.Brightness = 2
pointLight.Range = 10
pointLight.Shadows = true
pointLight.Parent = lanternLight

local lanternCollision = Instance.new("Part")
lanternCollision.Name = "LanternCollision"
lanternCollision.Anchored = true
lanternCollision.Transparency = 1
lanternCollision.Size = Vector3.new(2.5, 4.5, 2.5)
lanternCollision.Position = lanternBase + Vector3.new(0, 2.25, 0)
lanternCollision.CanCollide = true
lanternCollision.CanTouch = false
lanternCollision.CanQuery = false
lanternCollision.Parent = lantern

local lanternLabel = Instance.new("BillboardGui")
lanternLabel.Name = "LanternFloatingName"
lanternLabel.Adornee = lantern:FindFirstChild("LanternTopFrame")
lanternLabel.Size = UDim2.fromOffset(130, 36)
lanternLabel.StudsOffset = Vector3.new(0, 0.6, 0)
lanternLabel.AlwaysOnTop = true
lanternLabel.MaxDistance = floatingTextMaxDistance
lanternLabel.Parent = lantern
local lanternLabelText = Instance.new("TextLabel")
lanternLabelText.Name = "LanternText"
lanternLabelText.BackgroundTransparency = 1
lanternLabelText.Size = UDim2.fromScale(1, 1)
lanternLabelText.Font = Enum.Font.GothamBold
lanternLabelText.Text = "Lantern"
lanternLabelText.TextColor3 = Color3.fromRGB(255, 255, 255)
lanternLabelText.TextScaled = true
lanternLabelText.TextStrokeColor3 = Color3.fromRGB(55, 35, 22)
lanternLabelText.TextStrokeTransparency = 0.15
lanternLabelText.Parent = lanternLabel

local tableLamp = Instance.new("Model")
tableLamp.Name = "Table Lamp"
tableLamp.Parent = furnitureLand
local tableLampBase = floor.Position + orientOffset(Vector3.new(-29.5, floor.Size.Y / 2, -39))
local lampWood = Color3.fromRGB(105, 52, 32)
local lampShade = Color3.fromRGB(255, 165, 48)
local lampShadeLight = Color3.fromRGB(255, 188, 72)

local function addLampPart(name, size, cframe, color, material, shape)
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = material
	if shape then
		part.Shape = shape
	end
	WoodGrain.apply(part)
	part.Parent = tableLamp
	return part
end

local function verticalCylinder(name, height, diameter, y, color, material)
	return addLampPart(
		name,
		Vector3.new(height, diameter, diameter),
		CFrame.new(tableLampBase + Vector3.new(0, y, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		color,
		material,
		Enum.PartType.Cylinder
	)
end

verticalCylinder("LampFoot", 0.16, 1.25, 0.08, lampWood, Enum.Material.Wood)
for step = 1, 6 do
	local segmentHeight = 0.29
	local diameter = 1.12 - (step - 1) * 0.105
	local y = 0.16 + (step - 0.5) * segmentHeight
	verticalCylinder("TaperedWoodBase", segmentHeight + 0.025, diameter, y, lampWood, Enum.Material.Wood)
end
verticalCylinder("LampNeck", 0.18, 0.1, 1.95, Color3.fromRGB(190, 145, 78), Enum.Material.Metal)

local shadeBottomY = 2.08
local shadeTopY = 3.95
local shadeHeight = shadeTopY - shadeBottomY
local shadeBottomRadius = 1.65
local shadeTopRadius = 0.55
local shadeCenterRadius = (shadeBottomRadius + shadeTopRadius) / 2
local shadeCenterY = (shadeBottomY + shadeTopY) / 2
local shadeSlatLength = math.sqrt(shadeHeight ^ 2 + (shadeBottomRadius - shadeTopRadius) ^ 2)
local shadeTilt = math.atan((shadeBottomRadius - shadeTopRadius) / shadeHeight)

for index = 0, 31 do
	local angle = (2 * math.pi * index) / 32
	local radial = Vector3.new(math.cos(angle), 0, math.sin(angle))
	local slatPosition = tableLampBase + Vector3.new(0, shadeCenterY, 0) + radial * shadeCenterRadius
	local slatFrame = CFrame.lookAt(slatPosition, slatPosition + radial) * CFrame.Angles(shadeTilt, 0, 0)
	local slatColor = index % 2 == 0 and lampShade or lampShadeLight
	addLampPart("PleatedShade", Vector3.new(0.19, shadeSlatLength, 0.07), slatFrame, slatColor, Enum.Material.SmoothPlastic)
end

verticalCylinder("ShadeBottomTrim", 0.09, shadeBottomRadius * 2, shadeBottomY, lampShade, Enum.Material.SmoothPlastic)
verticalCylinder("ShadeTopTrim", 0.08, shadeTopRadius * 2, shadeTopY, lampShadeLight, Enum.Material.SmoothPlastic)
local lampBulb = addLampPart(
	"LampGlow",
	Vector3.new(0.32, 0.5, 0.32),
	CFrame.new(tableLampBase + Vector3.new(0, 2.22, 0)),
	Color3.fromRGB(255, 215, 145),
	Enum.Material.Neon,
	Enum.PartType.Ball
)
lampBulb.Transparency = 0.2
local tableLampLight = Instance.new("PointLight")
tableLampLight.Color = Color3.fromRGB(255, 190, 115)
tableLampLight.Brightness = 2.5
tableLampLight.Range = 7
tableLampLight.Shadows = false
tableLampLight.Enabled = true
tableLampLight.Parent = lampBulb

local _, lampBoundsSize = tableLamp:GetBoundingBox()
local lampScale = Vector3.new(1 / lampBoundsSize.X, 1 / lampBoundsSize.Y, 1 / lampBoundsSize.Z)
local function scaleAlongWorldAxis(axis)
	return Vector3.new(axis.X * lampScale.X, axis.Y * lampScale.Y, axis.Z * lampScale.Z).Magnitude
end
for _, part in ipairs(tableLamp:GetDescendants()) do
	if part:IsA("BasePart") then
		local rightScale = scaleAlongWorldAxis(part.CFrame.RightVector)
		local upScale = scaleAlongWorldAxis(part.CFrame.UpVector)
		local lookScale = scaleAlongWorldAxis(part.CFrame.LookVector)
		part.Size = Vector3.new(part.Size.X * rightScale, part.Size.Y * upScale, part.Size.Z * lookScale)
		part.Position = tableLampBase + Vector3.new(
			(part.Position.X - tableLampBase.X) * lampScale.X,
			(part.Position.Y - tableLampBase.Y) * lampScale.Y,
			(part.Position.Z - tableLampBase.Z) * lampScale.Z
		)
	end
end

local lampCollision = Instance.new("Part")
lampCollision.Name = "LampCollision"
lampCollision.Anchored = true
lampCollision.Transparency = 1
lampCollision.Size = Vector3.new(1, 1, 1)
lampCollision.Position = tableLampBase + Vector3.new(0, 0.5, 0)
lampCollision.CanCollide = true
lampCollision.CanTouch = false
lampCollision.CanQuery = false
lampCollision.Parent = tableLamp

local tableLampLabel = Instance.new("BillboardGui")
tableLampLabel.Name = "TableLampFloatingName"
tableLampLabel.Adornee = tableLamp:FindFirstChild("ShadeTopTrim")
tableLampLabel.Size = UDim2.fromOffset(160, 36)
tableLampLabel.StudsOffset = Vector3.new(0, 0.2, 0)
tableLampLabel.AlwaysOnTop = true
tableLampLabel.MaxDistance = floatingTextMaxDistance
tableLampLabel.Parent = tableLamp
local tableLampLabelText = Instance.new("TextLabel")
tableLampLabelText.Name = "TableLampText"
tableLampLabelText.BackgroundTransparency = 1
tableLampLabelText.Size = UDim2.fromScale(1, 1)
tableLampLabelText.Font = Enum.Font.GothamBold
tableLampLabelText.Text = "Table Lamp"
tableLampLabelText.TextColor3 = Color3.fromRGB(255, 255, 255)
tableLampLabelText.TextScaled = true
tableLampLabelText.TextStrokeColor3 = Color3.fromRGB(55, 35, 22)
tableLampLabelText.TextStrokeTransparency = 0.15
tableLampLabelText.Parent = tableLampLabel

local ceilingLight = Instance.new("Model")
ceilingLight.Name = "Ceiling Light"
ceilingLight.Parent = furnitureLand
local ceilingLightBase = floor.Position + orientOffset(Vector3.new(-43.5, floor.Size.Y / 2 + 9.15, -39))
local ceilingLightWood = woodColor
local diffuserColor = Color3.fromRGB(255, 239, 195)
local function addCeilingLightPart(name, size, offset, color, material)
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.Size = size
	part.Position = ceilingLightBase + offset
	part.Color = color or ceilingLightWood
	part.Material = material or woodMaterial
	WoodGrain.apply(part)
	part.Parent = ceilingLight
	return part
end

-- Outer wooden frame and raised side rails.
addCeilingLightPart("OuterFrame", Vector3.new(4, 0.18, 4), Vector3.new(0, 0.42, 0))
for _, sign in ipairs({-1, 1}) do
	addCeilingLightPart("SideRail", Vector3.new(4, 0.16, 0.16), Vector3.new(0, 0.19, sign * 1.92))
	addCeilingLightPart("SideRail", Vector3.new(0.16, 0.16, 4), Vector3.new(sign * 1.92, 0.19, 0))
	addCeilingLightPart("UpperSideRail", Vector3.new(4, 0.14, 0.14), Vector3.new(0, 0.66, sign * 1.92))
	addCeilingLightPart("UpperSideRail", Vector3.new(0.14, 0.14, 4), Vector3.new(sign * 1.92, 0.66, 0))
end

-- Four luminous diffuser panels with a beige wooden grid between them.
for _, xSign in ipairs({-1, 1}) do
	for _, zSign in ipairs({-1, 1}) do
		addCeilingLightPart(
			"LightDiffuser",
			Vector3.new(1.72, 0.07, 1.72),
			Vector3.new(xSign * 0.9, 0.08, zSign * 0.9),
			diffuserColor,
			Enum.Material.Neon
		)
	end
end
for _, offset in ipairs({-1.8, 0, 1.8}) do
	addCeilingLightPart("GridBar", Vector3.new(0.1, 0.1, 3.7), Vector3.new(offset, 0.14, 0))
	addCeilingLightPart("GridBar", Vector3.new(3.7, 0.1, 0.1), Vector3.new(0, 0.14, offset))
end

local ceilingLightBulb = addCeilingLightPart("CeilingLightGlow", Vector3.new(0.35, 0.2, 0.35), Vector3.new(0, 0.27, 0), diffuserColor, Enum.Material.Neon)
ceilingLightBulb.Transparency = 1
local ceilingPointLight = Instance.new("PointLight")
ceilingPointLight.Color = Color3.fromRGB(255, 224, 165)
ceilingPointLight.Brightness = 2
ceilingPointLight.Range = 12
ceilingPointLight.Shadows = true
ceilingPointLight.Parent = ceilingLightBulb

local ceilingLightCollision = Instance.new("Part")
ceilingLightCollision.Name = "CeilingLightCollision"
ceilingLightCollision.Anchored = true
ceilingLightCollision.Transparency = 1
ceilingLightCollision.Size = Vector3.new(4, 1, 4)
ceilingLightCollision.Position = ceilingLightBase + Vector3.new(0, 0.35, 0)
ceilingLightCollision.CanCollide = true
ceilingLightCollision.CanTouch = false
ceilingLightCollision.CanQuery = false
ceilingLightCollision.Parent = ceilingLight

local ceilingLightLabel = Instance.new("BillboardGui")
ceilingLightLabel.Name = "CeilingLightFloatingName"
ceilingLightLabel.Adornee = ceilingLight:FindFirstChild("OuterFrame")
ceilingLightLabel.Size = UDim2.fromOffset(170, 36)
ceilingLightLabel.StudsOffset = Vector3.new(0, 0.55, 0)
ceilingLightLabel.AlwaysOnTop = true
ceilingLightLabel.MaxDistance = floatingTextMaxDistance
ceilingLightLabel.Parent = ceilingLight
local ceilingLightLabelText = Instance.new("TextLabel")
ceilingLightLabelText.Name = "CeilingLightText"
ceilingLightLabelText.BackgroundTransparency = 1
ceilingLightLabelText.Size = UDim2.fromScale(1, 1)
ceilingLightLabelText.Font = Enum.Font.GothamBold
ceilingLightLabelText.Text = "Ceiling Light"
ceilingLightLabelText.TextColor3 = Color3.fromRGB(255, 255, 255)
ceilingLightLabelText.TextScaled = true
ceilingLightLabelText.TextStrokeColor3 = Color3.fromRGB(55, 35, 22)
ceilingLightLabelText.TextStrokeTransparency = 0.15
ceilingLightLabelText.Parent = ceilingLightLabel

local tableLabelAnchor = Instance.new("Attachment")
tableLabelAnchor.Name = "TableAndChairsLabelAnchor"
tableLabelAnchor.Position = orientOffset(Vector3.new(0, floor.Size.Y / 2 + 20, -40))
tableLabelAnchor.Parent = floor
local tableLabel = Instance.new("BillboardGui")
tableLabel.Name = "TableAndChairsFloatingLabel"
tableLabel.Adornee = tableLabelAnchor
tableLabel.Size = UDim2.fromOffset(200, 48)
tableLabel.StudsOffset = Vector3.new(0, 2.5, 0)
tableLabel.AlwaysOnTop = true
tableLabel.MaxDistance = floatingTextMaxDistance
tableLabel.Parent = furnitureLand
local tableLabelText = Instance.new("TextLabel")
tableLabelText.Name = "TableAndChairsText"
tableLabelText.BackgroundTransparency = 1
tableLabelText.Size = UDim2.fromScale(1, 1)
tableLabelText.Font = Enum.Font.GothamBold
tableLabelText.Text = "Table & Chairs"
tableLabelText.TextColor3 = Color3.fromRGB(255, 230, 75)
tableLabelText.TextScaled = true
tableLabelText.TextStrokeColor3 = Color3.fromRGB(55, 35, 22)
tableLabelText.TextStrokeTransparency = 0.15
tableLabelText.Parent = tableLabel

local squareTable = Instance.new("Model")
squareTable.Name = "Small Table"
squareTable.Parent = furnitureLand
local tableWidth = 4
local tableDepth = 4
local tableHeight = 1.5
local tableTopThickness = 0.25
local tableBasePosition = floor.Position + orientOffset(Vector3.new(0, floor.Size.Y / 2, -40))
local tableTop = Instance.new("Part")
tableTop.Name = "TableTop"
tableTop.Anchored = true
tableTop.Size = Vector3.new(tableWidth, tableTopThickness, tableDepth)
tableTop.Position = tableBasePosition + Vector3.new(0, tableHeight - tableTopThickness / 2, 0)
tableTop.Color = woodColor
tableTop.Material = woodMaterial
WoodGrain.apply(tableTop)
tableTop.Parent = squareTable
local legHeight = tableHeight - tableTopThickness
for _, xOffset in ipairs({-1.75, 1.75}) do
	for _, zOffset in ipairs({-1.75, 1.75}) do
		local leg = Instance.new("Part")
		leg.Name = "TableLeg"
		leg.Anchored = true
		leg.Size = Vector3.new(0.25, legHeight, 0.25)
		leg.Position = tableBasePosition + Vector3.new(xOffset, legHeight / 2, zOffset)
		leg.Color = woodColor
		leg.Material = woodMaterial
		WoodGrain.apply(leg, {
			if xOffset < 0 then Enum.NormalId.Left else Enum.NormalId.Right,
			if zOffset < 0 then Enum.NormalId.Front else Enum.NormalId.Back,
		})
		leg.Parent = squareTable
	end
end

local smallTableLabel = Instance.new("BillboardGui")
smallTableLabel.Name = "SmallTableFloatingLabel"
smallTableLabel.Adornee = tableTop
smallTableLabel.Size = UDim2.fromOffset(140, 40)
smallTableLabel.StudsOffset = Vector3.new(0, 1.25, 0)
smallTableLabel.AlwaysOnTop = true
smallTableLabel.MaxDistance = floatingTextMaxDistance
smallTableLabel.Parent = squareTable
local smallTableLabelText = Instance.new("TextLabel")
smallTableLabelText.Name = "SmallTableText"
smallTableLabelText.BackgroundTransparency = 1
smallTableLabelText.Size = UDim2.fromScale(1, 1)
smallTableLabelText.Font = Enum.Font.GothamBold
smallTableLabelText.Text = "Small Table"
smallTableLabelText.TextColor3 = Color3.fromRGB(255, 255, 255)
smallTableLabelText.TextScaled = true
smallTableLabelText.TextStrokeColor3 = Color3.fromRGB(55, 35, 22)
smallTableLabelText.TextStrokeTransparency = 0.15
smallTableLabelText.Parent = smallTableLabel

local smallTablePreview = squareTable:Clone()
smallTablePreview.Parent = shelfPreviewModels

-- A larger square table shares the Table & Chairs area, beside the small table.
local largeSquareTable = Instance.new("Model")
largeSquareTable.Name = "Square Wooden Table"
largeSquareTable.Parent = furnitureLand
local largeTableWidth = 4
local largeTableDepth = 4
local largeTableHeight = 2.5
local largeTopThickness = 0.3
local largeTableBase = floor.Position + orientOffset(Vector3.new(-8, floor.Size.Y / 2, -40))
local largeTableTop = Instance.new("Part")
largeTableTop.Name = "TableTop"
largeTableTop.Anchored = true
largeTableTop.Size = Vector3.new(largeTableWidth, largeTopThickness, largeTableDepth)
largeTableTop.Position = largeTableBase + Vector3.new(0, largeTableHeight - largeTopThickness / 2, 0)
largeTableTop.Color = woodColor
largeTableTop.Material = woodMaterial
WoodGrain.apply(largeTableTop)
largeTableTop.Parent = largeSquareTable

local largeLegHeight = largeTableHeight - largeTopThickness
for _, xOffset in ipairs({-1.75, 1.75}) do
	for _, zOffset in ipairs({-1.75, 1.75}) do
		local leg = Instance.new("Part")
		leg.Name = "TableLeg"
		leg.Anchored = true
		leg.Size = Vector3.new(0.3, largeLegHeight, 0.3)
		leg.Position = largeTableBase + Vector3.new(xOffset, largeLegHeight / 2, zOffset)
		leg.Color = woodColor
		leg.Material = woodMaterial
		WoodGrain.apply(leg, {
			if xOffset < 0 then Enum.NormalId.Left else Enum.NormalId.Right,
			if zOffset < 0 then Enum.NormalId.Front else Enum.NormalId.Back,
		})
		leg.Parent = largeSquareTable
	end
end

local largeTableLabel = Instance.new("BillboardGui")
largeTableLabel.Name = "LargeTableFloatingLabel"
largeTableLabel.Adornee = largeTableTop
largeTableLabel.Size = UDim2.fromOffset(190, 42)
largeTableLabel.StudsOffset = Vector3.new(0, 1.25, 0)
largeTableLabel.AlwaysOnTop = true
largeTableLabel.MaxDistance = floatingTextMaxDistance
largeTableLabel.Parent = largeSquareTable
local largeTableLabelText = Instance.new("TextLabel")
largeTableLabelText.Name = "LargeTableText"
largeTableLabelText.BackgroundTransparency = 1
largeTableLabelText.Size = UDim2.fromScale(1, 1)
largeTableLabelText.Font = Enum.Font.GothamBold
largeTableLabelText.Text = "Square Wooden Table"
largeTableLabelText.TextColor3 = Color3.fromRGB(255, 255, 255)
largeTableLabelText.TextScaled = true
largeTableLabelText.TextStrokeColor3 = Color3.fromRGB(55, 35, 22)
largeTableLabelText.TextStrokeTransparency = 0.15
largeTableLabelText.Parent = largeTableLabel

local function createWoodenChair(position, lookAtPosition)
	local chair = Instance.new("Model")
	chair.Name = "Wooden Chair"
	chair.Parent = furnitureLand

	local chairFrame = CFrame.lookAt(position, lookAtPosition)
	local seatHeight = 1.45
	local seatWidth = 1.8
	local seatDepth = 2
	local function addChairPart(name, size, localCFrame, color, material)
		local part = Instance.new("Part")
		part.Name = name
		part.Anchored = true
		part.Size = size
		part.CFrame = chairFrame * localCFrame
		part.Color = color
		part.Material = material
		WoodGrain.apply(part)
		part.Parent = chair
		return part
	end

	-- Four wooden legs support a solid wood seat.
	for _, xSign in ipairs({-1, 1}) do
		for _, zSign in ipairs({-1, 1}) do
			local rearLeg = zSign > 0
			local legHeight = rearLeg and 3 or seatHeight
			local legCenterY = legHeight / 2
			local legZ = zSign * 0.82
			local leg = addChairPart(
				rearLeg and "BackLeg" or "ChairLeg",
				Vector3.new(0.16, legHeight, 0.16),
				CFrame.new(xSign * 0.82, legCenterY, legZ),
				woodColor,
				Enum.Material.Wood
			)
			if not rearLeg then
				leg.CFrame *= CFrame.Angles(math.rad(-3), 0, math.rad(xSign * 2))
			end
		end
	end

	local seat = addChairPart(
		"Wooden Seat",
		Vector3.new(seatWidth, 0.2, seatDepth),
		CFrame.new(0, seatHeight, 0),
		woodColor,
		Enum.Material.Wood
	)
	seat.CanCollide = false
	seat.CanTouch = false
	seat.CanQuery = false

	local chairSeat = Instance.new("Seat")
	chairSeat.Name = "ChairSeat"
	chairSeat.Anchored = true
	chairSeat.CanTouch = false
	chairSeat.CanCollide = true
	chairSeat.CanQuery = true
	chairSeat.Transparency = 1
	chairSeat.Size = Vector3.new(1.6, 0.25, 1.8)
	chairSeat.CFrame = chairFrame * CFrame.new(0, seatHeight - 0.025, 0)
	chairSeat.Parent = chair

	-- Wood rails frame the seat and support the backrest.
	for _, xSign in ipairs({-1, 1}) do
		addChairPart(
			"SeatSideRail",
			Vector3.new(0.18, 0.2, 1.65),
			CFrame.new(xSign * 0.91, seatHeight - 0.14, 0),
			woodColor,
			Enum.Material.Wood
		)
	end

	addChairPart(
		"Backrest",
		Vector3.new(1.8, 1.05, 0.14),
		CFrame.new(0, 2.475, 0.88),
		woodColor,
		Enum.Material.Wood
	)

	local nameGui = Instance.new("BillboardGui")
	nameGui.Name = "WoodenChairName"
	nameGui.Adornee = seat
	nameGui.Size = UDim2.fromOffset(150, 36)
	nameGui.StudsOffset = Vector3.new(0, 2.1, 0)
	nameGui.AlwaysOnTop = true
	nameGui.MaxDistance = floatingTextMaxDistance
	nameGui.Parent = chair
	local nameText = Instance.new("TextLabel")
	nameText.Name = "WoodenChairText"
	nameText.BackgroundTransparency = 1
	nameText.Size = UDim2.fromScale(1, 1)
	nameText.Font = Enum.Font.GothamBold
	nameText.Text = "Wooden Chair"
	nameText.TextColor3 = Color3.fromRGB(255, 255, 255)
	nameText.TextScaled = true
	nameText.TextStrokeColor3 = Color3.fromRGB(55, 35, 22)
	nameText.TextStrokeTransparency = 0.15
	nameText.Parent = nameGui
	return chair
end

local tableCenter = largeTableBase + Vector3.new(0, 0, 0)
local chairDistance = largeTableWidth / 2 + 1
for _, direction in ipairs({Vector3.new(1, 0, 0)}) do
	local chairPosition = Vector3.new(
		tableCenter.X + direction.X * chairDistance,
		floor.Position.Y + floor.Size.Y / 2,
		tableCenter.Z
	)
	local chairFacingPoint = Vector3.new(tableCenter.X, chairPosition.Y, chairPosition.Z)
	createWoodenChair(chairPosition, chairFacingPoint)
end

local cushionAssetId = 13714114370
local cushionLoadOk, cushionLoadError = pcall(function()
	local sourceCushion = AssetService:LoadAssetAsync(cushionAssetId)
	if not sourceCushion:IsA("Model") then
		error("Creator Store asset did not load as a Model")
	end

	for _, descendant in ipairs(sourceCushion:GetDescendants()) do
		if descendant:IsA("Script") or descendant:IsA("LocalScript") or descendant:IsA("ModuleScript") then
			descendant:Destroy()
		elseif descendant:IsA("BasePart") then
			descendant.Anchored = true
			descendant.CanCollide = false
			descendant.CanTouch = false
			descendant.CanQuery = false
		end
	end

	local sourceSize = sourceCushion:GetExtentsSize()
	local largestFootprintDimension = math.max(sourceSize.X, sourceSize.Z)
	if largestFootprintDimension <= 0 then
		error("Creator Store cushion has no measurable size")
	end
	sourceCushion:ScaleTo(sourceCushion:GetScale() * 2 / largestFootprintDimension)

	for _, localX in ipairs({-3}) do
		local sittingCushion = sourceCushion:Clone()
		sittingCushion.Name = "Sitting Cushion"
		local boundsCFrame, boundsSize = sittingCushion:GetBoundingBox()
		local horizontalPosition = floor.Position + orientOffset(Vector3.new(localX, 0, -40))
		local floorTopY = floor.Position.Y + floor.Size.Y / 2
		local targetCenter = Vector3.new(horizontalPosition.X, floorTopY + boundsSize.Y / 2, horizontalPosition.Z)
		sittingCushion:PivotTo(sittingCushion:GetPivot() + (targetCenter - boundsCFrame.Position))
		local lowestPartY = math.huge
		for _, descendant in ipairs(sittingCushion:GetDescendants()) do
			if descendant:IsA("BasePart") then
				local halfSize = descendant.Size / 2
				local verticalExtent = math.abs(descendant.CFrame.RightVector.Y) * halfSize.X
					+ math.abs(descendant.CFrame.UpVector.Y) * halfSize.Y
					+ math.abs(descendant.CFrame.LookVector.Y) * halfSize.Z
				lowestPartY = math.min(lowestPartY, descendant.Position.Y - verticalExtent)
			end
		end
		if lowestPartY < math.huge then
			local floorContactAdjustment = floorTopY - lowestPartY + 0.02
			sittingCushion:PivotTo(sittingCushion:GetPivot() + Vector3.new(0, floorContactAdjustment, 0))
		end
		local cushionAdornee = sittingCushion:FindFirstChildWhichIsA("BasePart", true)
		local cushionLabel = Instance.new("BillboardGui")
		cushionLabel.Name = "SittingCushionName"
		cushionLabel.Adornee = cushionAdornee
		cushionLabel.Size = UDim2.fromOffset(160, 40)
		cushionLabel.StudsOffset = Vector3.new(0, 1.5, 0)
		cushionLabel.AlwaysOnTop = true
		cushionLabel.MaxDistance = floatingTextMaxDistance
		cushionLabel.Parent = sittingCushion
		local cushionLabelText = Instance.new("TextLabel")
		cushionLabelText.Name = "SittingCushionText"
		cushionLabelText.BackgroundTransparency = 1
		cushionLabelText.Size = UDim2.fromScale(1, 1)
		cushionLabelText.Font = Enum.Font.GothamBold
		cushionLabelText.Text = "Sitting Cushion"
		cushionLabelText.TextColor3 = Color3.fromRGB(255, 255, 255)
		cushionLabelText.TextScaled = true
		cushionLabelText.TextStrokeColor3 = Color3.fromRGB(55, 35, 22)
		cushionLabelText.TextStrokeTransparency = 0.15
		cushionLabelText.Parent = cushionLabel

		sittingCushion.Parent = furnitureLand

		local seat = Instance.new("Seat")
		seat.Name = "CushionSeat"
		seat.Anchored = true
		seat.CanTouch = false
		seat.CanCollide = true
		seat.CanQuery = true
		seat.Transparency = 1
		seat.Size = Vector3.new(math.min(2, boundsSize.X), 0.55, math.min(2, boundsSize.Z))
		-- Lift the invisible seat slightly above floor level so folded feet stay clear.
		local seatPosition = floor.Position + orientOffset(Vector3.new(localX, floor.Size.Y / 2 + seat.Size.Y / 2, -40)) + Vector3.new(0, 0.3, 0)
		local tableFacingPoint = Vector3.new(tableBasePosition.X, seatPosition.Y, tableBasePosition.Z)
		seat.CFrame = CFrame.lookAt(seatPosition, tableFacingPoint)
		seat.Parent = sittingCushion
		setCushionFloorReference(sittingCushion, seat, floorTopY)
		local cushionPreview = sittingCushion:Clone()
		cushionPreview.Parent = shelfPreviewModels
	end
	sourceCushion:Destroy()
end)
if not cushionLoadOk then
	warn("Could not load Sitting Cushion asset " .. tostring(cushionAssetId) .. ": " .. tostring(cushionLoadError))
	for _, child in ipairs(furnitureLand:GetChildren()) do
		if child.Name == "Sitting Cushion" then
			child:Destroy()
		end
	end
end

for _, child in ipairs(furnitureLand:GetChildren()) do
	if child:IsA("Model") and buildTableNames[child.Name] then
		addTabletopGrid(child)
	end
end

local buildablePreviewNames = {
	"Computer Table",
	"Checkout Counter",
	"Single Wooden Shelf",
	"Double Wooden Shelf",
	"Square Wooden Table",
	"Small Table",
	"Wooden Chair",
	"Sitting Cushion",
	"Lantern",
	"Table Lamp",
	"Ceiling Light",
	"Wooden Tall Wall",
	"Wooden Short Wall",
	"Tatami Floor",
	"Straight Planks",
	"Wooden Grid Door",
	"Wooden Sliding Glass Window",
	"Wooden Door",
}
for _, itemName in ipairs(buildablePreviewNames) do
	if not shelfPreviewModels:FindFirstChild(itemName) then
		local sourceModel = furnitureLand:FindFirstChild(itemName)
		if sourceModel and sourceModel:IsA("Model") then
			local previewModel = sourceModel:Clone()
			previewModel.Name = itemName
			for _, descendant in ipairs(previewModel:GetDescendants()) do
				if descendant:IsA("BillboardGui") or descendant:IsA("Script")
					or descendant:IsA("LocalScript") or descendant:IsA("ProximityPrompt")
					or descendant:IsA("ClickDetector") then
					descendant:Destroy()
				end
			end
			previewModel.Parent = shelfPreviewModels
		end
	end
end

local plotBuildSaveLocks = {}
local plotBuildResetting = {}

local function getStablePlotBuildFrame(plot)
	local centerX = tonumber(plot:GetAttribute("PlotCenterX"))
	local centerZ = tonumber(plot:GetAttribute("PlotCenterZ"))
	local xSign = tonumber(plot:GetAttribute("PlotXSign")) or 1
	local landLayout = Workspace:FindFirstChild("LandLayout")
	local landOrigin = landLayout and landLayout:GetAttribute("LandOrigin")
	if centerX and centerZ and typeof(landOrigin) == "Vector3" then
		local center = Vector3.new(centerX, landOrigin.Y, centerZ)
		local frontDirection = Vector3.new(-xSign, 0, 0)
		return CFrame.lookAt(center, center + frontDirection)
	end
	return CFrame.new(plot:GetPivot().Position)
end

local function getLegacyPlotBuildFrame(plot)
	local centerX = tonumber(plot:GetAttribute("PlotCenterX"))
	local centerZ = tonumber(plot:GetAttribute("PlotCenterZ"))
	local landLayout = Workspace:FindFirstChild("LandLayout")
	local landOrigin = landLayout and landLayout:GetAttribute("LandOrigin")
	if centerX and centerZ and typeof(landOrigin) == "Vector3" then
		return CFrame.new(centerX, landOrigin.Y, centerZ)
	end
	return CFrame.new(plot:GetPivot().Position)
end

local startingPlotBuildData
local startingPlotBuildUserId
local startingPlotBuildRetryAt = 0
local ensureDefaultStartingBooks
local function isStartingPlotData(data)
	return type(data) == "table" and data.Version == 2 and type(data.Models) == "table"
end

local function getStartingPlotBuildData()
	if startingPlotBuildData then
		return startingPlotBuildData
	end
	if os.clock() < startingPlotBuildRetryAt then
		return nil
	end
	local snapshotOk, snapshot = pcall(function()
		return startingPlotStore:GetAsync("Default")
	end)
	if not snapshotOk then
		startingPlotBuildRetryAt = os.clock() + 30
		warn("Could not load the saved Starting Plot:", snapshot)
		return nil
	end
	if snapshot ~= nil then
		if not isStartingPlotData(snapshot) then
			startingPlotBuildRetryAt = os.clock() + 30
			warn("The saved Starting Plot has an invalid format.")
			return nil
		end
		if ensureDefaultStartingBooks(snapshot) then
			local saveOk, savedSnapshot = pcall(function()
				return startingPlotStore:UpdateAsync("Default", function(current)
					if not isStartingPlotData(current) then
						current = snapshot
					end
					ensureDefaultStartingBooks(current)
					return current
				end)
			end)
			if not saveOk then
				startingPlotBuildRetryAt = os.clock() + 30
				warn("Could not save the Default Starting Plot books:", savedSnapshot)
				return nil
			end
			if not isStartingPlotData(savedSnapshot) then
				startingPlotBuildRetryAt = os.clock() + 30
				warn("The updated Default Starting Plot has an invalid format.")
				return nil
			end
			snapshot = savedSnapshot
		end
		startingPlotBuildData = snapshot
		return startingPlotBuildData
	end

	if not startingPlotBuildUserId then
		local userIdOk, userId = pcall(function()
			return Players:GetUserIdFromNameAsync("rhyzeeel")
		end)
		if not userIdOk then
			startingPlotBuildRetryAt = os.clock() + 30
			warn("Could not resolve the Starting Plot template user:", userId)
			return nil
		end
		startingPlotBuildUserId = userId
	end
	local dataOk, data = pcall(function()
		return plotBuildStore:GetAsync(tostring(startingPlotBuildUserId))
	end)
	if not dataOk then
		startingPlotBuildRetryAt = os.clock() + 30
		warn("Could not load the Starting Plot objects:", data)
		return nil
	end
	if not isStartingPlotData(data) then
		startingPlotBuildRetryAt = os.clock() + 30
		warn("The Starting Plot template user has no version 2 saved plot build.")
		return nil
	end

	local startingPlotSnapshot = {
		Name = "Starting Plot",
		Version = data.Version,
		Models = data.Models,
	}
	-- A personal cleanup test must never become part of the starter layout.
	for _, entry in ipairs(startingPlotSnapshot.Models) do
		if type(entry) ~= "table" then continue end
		for _, field in ipairs({"TableBooks", "ShelfBooks"}) do
			local books = entry[field]
			if type(books) ~= "table" then continue end
			for i = #books, 1, -1 do
				local book = books[i]
				if type(book) == "table" and book.CleanupTest then table.remove(books, i) end
			end
		end
	end
	ensureDefaultStartingBooks(startingPlotSnapshot)
	local saveOk, savedSnapshot = pcall(function()
		return startingPlotStore:UpdateAsync("Default", function(current)
			if isStartingPlotData(current) then
				ensureDefaultStartingBooks(current)
				return current
			end
			return startingPlotSnapshot
		end)
	end)
	if not saveOk then
		startingPlotBuildRetryAt = os.clock() + 30
		warn("Could not save the Starting Plot snapshot:", savedSnapshot)
		return nil
	end
	if not isStartingPlotData(savedSnapshot) then
		startingPlotBuildRetryAt = os.clock() + 30
		warn("The saved Starting Plot snapshot has an invalid format.")
		return nil
	end
	startingPlotBuildData = savedSnapshot
	return startingPlotBuildData
end

local TableBooks = require(script.Parent:WaitForChild("TableBooks"))
local shelfBookSourceParts = {
	MagazineCover = magazineCover,
	Newspaper = newspaper,
	TokyoTimesNewspaper = tokyoTimesNewspaper,
	MainichiNewspaper = mainichiNewspaper,
	JourneyJapan = journeyJapan,
	GourmetNippon = gourmetNippon,
}
for _, title in ipairs(require(script.Parent.BookCarry).AgeSpecificBooks or {}) do
	local model = bookProductsArea:FindFirstChild(title.Name)
	if model then shelfBookSourceParts[title.Source] = model.PrimaryPart end
end
local shelfBookAssets = ReplicatedStorage:FindFirstChild("ShelfBookAssets")
if not shelfBookAssets then
	shelfBookAssets = Instance.new("Folder")
	shelfBookAssets.Name = "ShelfBookAssets"
	shelfBookAssets.Parent = ReplicatedStorage
end
for sourceName, sourcePart in pairs(shelfBookSourceParts) do
	if sourcePart and sourcePart:IsA("BasePart") then
		-- Soften the paper once on the source, before making shelf and carton copies.
		sourcePart.Reflectance = 0
		sourcePart.Color = BookPrint.soften(sourcePart.Color)
		for _, face in ipairs(sourcePart:GetChildren()) do
			if face:IsA("SurfaceGui") then
				BookPrint.prepare(face)
			end
		end
		local asset = sourcePart:Clone()
		if asset:FindFirstChild("AgeSpecificBookLabel") then asset.AgeSpecificBookLabel:Destroy() end
		asset.Name = sourceName
		if BookPrint.periodicalImages[sourceName] then
			asset:SetAttribute("CoverImage", BookPrint.periodicalImages[sourceName])
		end
		asset.Parent = shelfBookAssets
	end
end
local ShelfGrid = require(script.Parent:WaitForChild("ShelfGrid"))

ensureDefaultStartingBooks = function(data)
	if not isStartingPlotData(data) then return false end
	local desiredCount = 20
	local targetShelf
	local targetCells
	local missingCount
	local hasMagazine
	local hasNewspaper
	for _, entry in ipairs(data.Models) do
		if type(entry) ~= "table" or (entry.Name ~= "Single Wooden Shelf"
			and entry.Name ~= "Double Wooden Shelf") then
			continue
		end
		local sourceShelf = furnitureLand:FindFirstChild(entry.Name)
		if not sourceShelf or not sourceShelf:IsA("Model") then continue end
		local savedBooks = if type(entry.ShelfBooks) == "table" then entry.ShelfBooks else {}
		local occupied = {}
		for _, savedBook in ipairs(savedBooks) do
			if type(savedBook) == "table" and type(savedBook.Board) == "string"
				and type(savedBook.Cell) == "number" then
				occupied[savedBook.Board .. ":" .. tostring(savedBook.Cell)] = true
			end
		end
		local existingSources = {}
		for _, savedBook in ipairs(savedBooks) do
			if type(savedBook) == "table" and type(savedBook.Source) == "string" then
				existingSources[savedBook.Source] = true
			end
		end
		local bookCount = 0
		for _, savedBook in ipairs(savedBooks) do
			if type(savedBook) == "table"
				and (savedBook.Source == "MagazineCover" or savedBook.Source == "Newspaper") then
				bookCount += 1
			end
		end
		local requiredCells = math.max(0, desiredCount - bookCount)
		local availableCells = {}
		for _, boardName in ipairs({"Bottom", "Shelf1"}) do
			local board = sourceShelf:FindFirstChild(boardName, true)
			if not board or not board:IsA("BasePart") then continue end
			for cellIndex = 1, ShelfGrid.count(board) do
				if not occupied[boardName .. ":" .. tostring(cellIndex)] then
					table.insert(availableCells, {Board = boardName, Cell = cellIndex})
				end
			end
		end
		if #availableCells >= requiredCells then
			targetShelf = entry
			targetCells = availableCells
			missingCount = requiredCells
			hasMagazine = existingSources.MagazineCover == true
			hasNewspaper = existingSources.Newspaper == true
			break
		end
	end
	if not targetShelf or not targetCells then
		warn("Could not stock 20 default magazine and newspaper books: no shelf has enough free cells.")
		return false
	end

	local savedBooks = if type(targetShelf.ShelfBooks) == "table" then targetShelf.ShelfBooks else {}
	for index = #targetCells, 2, -1 do
		local randomIndex = math.random(index)
		targetCells[index], targetCells[randomIndex] = targetCells[randomIndex], targetCells[index]
	end
	local sourcesToAdd = {}
	if not hasMagazine then table.insert(sourcesToAdd, "MagazineCover") end
	if not hasNewspaper then table.insert(sourcesToAdd, "Newspaper") end
	local productSources = {"MagazineCover", "Newspaper"}
	while #sourcesToAdd < missingCount do
		table.insert(sourcesToAdd, productSources[math.random(#productSources)])
	end
	for index = 1, missingCount do
		local cell = targetCells[index]
		table.insert(savedBooks, {
			Board = cell.Board,
			Cell = cell.Cell,
			Source = sourcesToAdd[index],
		})
	end
	targetShelf.ShelfBooks = savedBooks
	return missingCount > 0
end

local function createPlacedShelfBook(shelf, boardName, cellIndex, sourceName, rentalCount)
	local board = shelf:FindFirstChild(boardName)
	local source = shelfBookSourceParts[sourceName]
	if not board or not board:IsA("BasePart") or not source
		or (boardName ~= "Bottom" and boardName ~= "Shelf1")
		or typeof(cellIndex) ~= "number" or cellIndex ~= cellIndex or cellIndex == math.huge
		or cellIndex == -math.huge or cellIndex % 1 ~= 0 then
		return nil
	end
	local cellCount = ShelfGrid.count(board)
	if cellIndex < 1 or cellIndex > cellCount or cellIndex % 1 ~= 0 then
		return nil
	end
	if ShelfGrid.occupied(shelf, boardName, cellIndex) then
		return nil
	end

	local book = BookPrint.newStored(source)
	book.Name = string.format("PlacedBook_%s_%02d", boardName, cellIndex)
	book.Anchored = true
	book.CanCollide = false
	book.CanTouch = false
	book.CanQuery = false
	book.Massless = true
	book.CFrame = ShelfGrid.frame(board, book, cellIndex)
	book:SetAttribute("IsPlacedShelfBook", true)
	book:SetAttribute("ShelfBookBoard", boardName)
	book:SetAttribute("ShelfBookCell", cellIndex)
	book:SetAttribute("ShelfBookSource", sourceName)
	book:SetAttribute("RentalCount", rentalCount)
	book.Parent = shelf
	return book
end

local createShelfBookFunction = ReplicatedStorage:FindFirstChild("CreatePlacedShelfBook")
if not createShelfBookFunction then
	createShelfBookFunction = Instance.new("BindableFunction")
	createShelfBookFunction.Name = "CreatePlacedShelfBook"
	createShelfBookFunction.Parent = ReplicatedStorage
end
createShelfBookFunction.OnInvoke = createPlacedShelfBook

local restoreShelfBookFunction = ReplicatedStorage:FindFirstChild("RestorePlacedShelfBook")
if not restoreShelfBookFunction then
	restoreShelfBookFunction = Instance.new("BindableFunction")
	restoreShelfBookFunction.Name = "RestorePlacedShelfBook"
	restoreShelfBookFunction.Parent = ReplicatedStorage
elseif not restoreShelfBookFunction:IsA("BindableFunction") then
	error("RestorePlacedShelfBook must be a BindableFunction.")
end

restoreShelfBookFunction.OnInvoke = function(shelf, book, preferredBoardName, preferredCellIndex)
	if typeof(shelf) ~= "Instance" or not shelf:IsA("Model")
		or not shelf.Parent or (shelf.Name ~= "Single Wooden Shelf" and shelf.Name ~= "Double Wooden Shelf")
		or typeof(book) ~= "Instance"
		or not book:IsA("BasePart") or book.Parent ~= nil
		or book:GetAttribute("IsPlacedShelfBook") ~= true then
		return false
	end

	local function isValidShelfBookCell(board, cellIndex)
		return type(cellIndex) == "number" and cellIndex == cellIndex
			and math.abs(cellIndex) < math.huge and cellIndex % 1 == 0
			and cellIndex >= 1 and cellIndex <= ShelfGrid.count(board)
	end

	local function tryPlace(boardName, cellIndex)
		if boardName ~= "Bottom" and boardName ~= "Shelf1" then
			return false
		end
		local board = shelf:FindFirstChild(boardName, true)
		if not board or not board:IsA("BasePart")
			or not isValidShelfBookCell(board, cellIndex)
			or ShelfGrid.occupied(shelf, boardName, cellIndex) then
			return false
		end
		book:SetAttribute("ShelfBookBoard", boardName)
		book:SetAttribute("ShelfBookCell", cellIndex)
		book.CFrame = ShelfGrid.frame(board, book, cellIndex)
		book.Parent = shelf
		return true
	end

	if type(preferredBoardName) == "string" and type(preferredCellIndex) == "number"
		and tryPlace(preferredBoardName, preferredCellIndex) then
		return true
	end

	for _, boardName in ipairs({"Bottom", "Shelf1"}) do
		local board = shelf:FindFirstChild(boardName, true)
		if board and board:IsA("BasePart") then
			for cellIndex = 1, ShelfGrid.count(board) do
				if tryPlace(boardName, cellIndex) then
					return true
				end
			end
		end
	end
	return false
end

local function restoreShelfBooks(shelf, savedBooks)
	if type(savedBooks) ~= "table" then
		return
	end
	for _, savedBook in ipairs(savedBooks) do
		if type(savedBook) == "table" and type(savedBook.Board) == "string"
			and type(savedBook.Source) == "string" and type(savedBook.Cell) == "number"
			and savedBook.Cell == savedBook.Cell and math.abs(savedBook.Cell) < math.huge then
			local copy = createPlacedShelfBook(shelf, savedBook.Board, math.floor(savedBook.Cell), savedBook.Source, savedBook.RentalCount)
			if copy and savedBook.Damaged then
				copy:SetAttribute("CleanupTest", savedBook.CleanupTest)
				TableBooks.markDamaged(copy)
			end
		end
	end
end

local function serializePlotBuild(plot)
	local placedFurniture = plot:FindFirstChild("PlacedFurniture")
	local savedModels = {}
	if not placedFurniture then
		return savedModels
	end
	for _, model in ipairs(placedFurniture:GetChildren()) do
		if model:IsA("Model") and furnitureLand:FindFirstChild(model.Name) and not model:GetAttribute("BuildSaveId") then
			model:SetAttribute("BuildSaveId", HttpService:GenerateGUID(false))
		end
	end
	for _, model in ipairs(placedFurniture:GetChildren()) do
		if model:IsA("Model") and furnitureLand:FindFirstChild(model.Name) then
			local relativePivot = getStablePlotBuildFrame(plot):ToObjectSpace(model:GetPivot())
			local entry = {
				Name = model.Name,
				Id = model:GetAttribute("BuildSaveId") or HttpService:GenerateGUID(false),
				Pivot = {relativePivot:GetComponents()},
				WallLength = model:GetAttribute("WallLength"),
				TileSize = if FloorTiles and FloorTiles.isFloor(model.Name) then tileSize else nil,
				CushionFloorPivot = if model.Name == "Sitting Cushion" then true else nil,
				RotationY = tonumber(model:GetAttribute("PlacedRotationY")) or 0,
				ColorIndex = tonumber(model:GetAttribute("BuildColorIndex")) or 1,
				HasWindow = model:GetAttribute("HasWindow") == true,
				HasDoor = model:GetAttribute("HasDoor") == true,
				BoundTallWallId = nil,
				BoundTallWallIds = {},
				SnappedTableId = false, -- nil on legacy saves triggers proximity pairing
				ShelfBooks = {},
			}
			if model.Name == "Wooden Chair" or model.Name == "Sitting Cushion" then
				local snappedTable = model:FindFirstChild("SnappedSquareWoodenTable")
				if snappedTable and snappedTable:IsA("ObjectValue") and snappedTable.Value then
					entry.SnappedTableId = snappedTable.Value:GetAttribute("BuildSaveId")
				end
			end
			for _, child in ipairs(model:GetChildren()) do
				if child:IsA("BasePart") and child:GetAttribute("IsTableBook") then
					entry.TableBooks = entry.TableBooks or {}
					table.insert(entry.TableBooks, {
						CleanupTest = child:GetAttribute("CleanupTest"),
						RentalCount = child:GetAttribute("RentalCount"),
						Damaged = child:GetAttribute("Damaged"),
						Source = child:GetAttribute("ShelfBookSource"),
						Offset = {(model:FindFirstChild("TableTop") or model.CounterTop).CFrame:ToObjectSpace(child.CFrame):GetComponents()},
					})
				elseif child:IsA("BasePart") and child:GetAttribute("IsPlacedShelfBook") == true then
					table.insert(entry.ShelfBooks, {
						Damaged = child:GetAttribute("Damaged"),
						CleanupTest = child:GetAttribute("CleanupTest"),
						RentalCount = child:GetAttribute("RentalCount"),
						Board = child:GetAttribute("ShelfBookBoard"),
						Cell = child:GetAttribute("ShelfBookCell"),
						Source = child:GetAttribute("ShelfBookSource"),
					})
				end
			end
			model:SetAttribute("BuildSaveId", entry.Id)
			local boundTallWall = model:FindFirstChild("BoundTallWall")
			if boundTallWall and boundTallWall:IsA("ObjectValue") and boundTallWall.Value then
				entry.BoundTallWallId = boundTallWall.Value:GetAttribute("BuildSaveId")
			end
			local second = model:FindFirstChild("SecondTallWall")
			if second and second:IsA("ObjectValue") and second.Value then
				entry.SecondTallWallId = second.Value:GetAttribute("BuildSaveId")
			end
			local boundTallWalls = model:FindFirstChild("BoundTallWalls")
			if boundTallWalls then
				for _, value in ipairs(boundTallWalls:GetChildren()) do
					if value:IsA("ObjectValue") and value.Value then
						local wallId = value.Value:GetAttribute("BuildSaveId")
						if wallId then
							table.insert(entry.BoundTallWallIds, wallId)
						end
					end
				end
			end
			table.insert(savedModels, entry)
		end
	end
	return savedModels
end

persistPlotBuild = function(plot)
	local userId = tonumber(plot:GetAttribute("OwnerUserId")) or 0
	if userId <= 0 or plotBuildResetting[userId] then
		return false
	end
	while plotBuildSaveLocks[userId] do
		task.wait()
		if plotBuildResetting[userId] then
			return false
		end
	end
	if tonumber(plot:GetAttribute("OwnerUserId")) ~= userId then return false end
	plotBuildSaveLocks[userId] = true
	local savedModels = serializePlotBuild(plot)
	local ok, err = pcall(function()
		plotBuildStore:SetAsync(tostring(userId), {Version = 2, Models = savedModels})
	end)
	plotBuildSaveLocks[userId] = nil
	if not ok then
		warn("Could not save the Build Mode plot for user " .. tostring(userId) .. ":", err)
	end
	return ok
end

local function restorePlotBuildEntries(plot, modelEntries, placedByUserId)
	local placedFurniture = plot:FindFirstChild("PlacedFurniture")
	if not placedFurniture then
		placedFurniture = Instance.new("Folder")
		placedFurniture.Name = "PlacedFurniture"
		placedFurniture.Parent = plot
	end
	placedFurniture:ClearAllChildren()
	local modelsById = {}
	for _, entry in ipairs(modelEntries) do
		if type(entry) == "table" and type(entry.Name) == "string" and furnitureLand:FindFirstChild(entry.Name) then
			local source = furnitureLand:FindFirstChild(entry.Name)
			if source:IsA("Model") and type(entry.Id) ~= "string" then
				entry.Id = HttpService:GenerateGUID(false)
			end
		end
	end
	for _, entry in ipairs(modelEntries) do
		if type(entry) == "table" and type(entry.Name) == "string" and type(entry.Pivot) == "table"
			and #entry.Pivot == 12 and furnitureLand:FindFirstChild(entry.Name) then
			local source = furnitureLand:FindFirstChild(entry.Name)
			if source:IsA("Model") then
				local model = source:Clone()
				model.Name = entry.Name
				model:SetAttribute("PlacedByUserId", placedByUserId)
				model:SetAttribute("PlacedRotationY", tonumber(entry.RotationY) or 0)
				model:SetAttribute("BuildSaveId", tostring(entry.Id or HttpService:GenerateGUID(false)))
				applyPlacedObjectColor(model, tonumber(entry.ColorIndex) or 1)
				local isWindowModel = entry.Name == "Wooden Grid Door" or entry.Name == "Wooden Sliding Glass Window"
				for _, descendant in ipairs(model:GetDescendants()) do
					if descendant:IsA("BillboardGui") then
						descendant:Destroy()
					elseif descendant:IsA("BasePart") then
						descendant.Anchored = true
						descendant.CanCollide = true
						descendant.CanTouch = isWindowModel
						descendant.CanQuery = true
					end
				end
				if entry.WallLength == 2 and (entry.Name == "Wooden Tall Wall" or entry.Name == "Wooden Short Wall") then
					resizeWallPanel(model, 2)
				end
				local pivot = getStablePlotBuildFrame(plot) * CFrame.new(table.unpack(entry.Pivot))
				if entry.Name == "Tatami Floor" and (entry.TileSize or 4) == 4 then
					-- Preserve the old footprint without changing the cached starting plot.
					for _, offset in ipairs({Vector3.new(-1, 0, 1), Vector3.new(1, 0, -1), Vector3.new(1, 0, 1)}) do
						local tile = model:Clone()
						tile:SetAttribute("BuildSaveId", HttpService:GenerateGUID(false))
						tile:PivotTo(pivot * CFrame.new(offset))
						tile.Parent = placedFurniture
					end
					pivot *= CFrame.new(-1, 0, -1)
				end
				if entry.Name == "Sitting Cushion" then
					model.PrimaryPart.CanCollide = false
					model.PrimaryPart.CanTouch = false
					if not entry.CushionFloorPivot then
						-- Recover the saved grid center but discard any pitch/roll
						-- introduced by snapping the imported model directly.
						local center = pivot:PointToWorldSpace(source:GetAttribute("LegacyBoundsOffset"))
						local floorY = getStablePlotBuildFrame(plot).Y
						local yaw = math.rad(math.round(math.deg(model:GetAttribute("PlacedRotationY")) / 90) * 90)
						model:SetAttribute("PlacedRotationY", yaw)
						pivot = CFrame.new(center.X, floorY + model.PrimaryPart.Size.Y / 2, center.Z)
							* CFrame.Angles(0, yaw, 0) * source:GetPivot().Rotation
					end
				end
				model:PivotTo(pivot)
				model.Parent = placedFurniture
				if entry.Name == "Single Wooden Shelf" or entry.Name == "Double Wooden Shelf" then
					restoreShelfBooks(model, entry.ShelfBooks)
				end
				modelsById[model:GetAttribute("BuildSaveId")] = model
				if entry.Name == "Wooden Tall Wall" then
					if entry.HasWindow then
						setTallWallWindowOpening(model, true)
					elseif entry.HasDoor then
						setTallWallDoorOpening(model, true)
					end
				end
			end
		end
	end
	-- Reserve explicit pairs before trying proximity matches for legacy chairs.
	local function restorePair(seat, partner)
		if seatPlacement then
			local frame, size = seat:GetBoundingBox()
			if seat.Name == "Sitting Cushion" then size = Vector3.new(2, size.Y, 2) end
			local yaw = tonumber(seat:GetAttribute("PlacedRotationY")) or 0
			local reference = CFrame.Angles(0, -yaw, 0) * frame.Rotation
			local snap = seatPlacement(placedFurniture, seat.Name, seat, frame.Position, frame, size,
				reference, frame.Y - size.Y / 2, nil, nil, seat, partner)
			-- The shared placement check rejects an already reserved edge.
			if not snap then return end
			local params = OverlapParams.new()
			params.FilterType = Enum.RaycastFilterType.Include
			params.FilterDescendantsInstances = {placedFurniture}
			for _, part in ipairs(Workspace:GetPartBoundsInBox(snap.Target, size - Vector3.one * 0.04, params)) do
				if not part:IsDescendantOf(seat) and not part:IsDescendantOf(partner)
					and not part:FindFirstAncestor("Tatami Floor")
					and not part:FindFirstAncestor("Straight Planks")
					and not part:FindFirstAncestor("Wooden Tall Wall")
					and not part:FindFirstAncestor("Wooden Short Wall")
					and not part:FindFirstAncestor("Wooden Grid Door")
					and not part:FindFirstAncestor("Wooden Sliding Glass Window") then return end
			end
			seat:PivotTo(snap.Target * frame:ToObjectSpace(seat:GetPivot()))
			seat:SetAttribute("PlacedRotationY", snap.Yaw)
			local cushionSeat = seat:FindFirstChild("CushionSeat", true)
			if cushionSeat and cushionSeat:IsA("Seat") then
				cushionSeat.CFrame = CFrame.lookAt(cushionSeat.Position, cushionSeat.Position + snap.Facing)
			end
		end
		setSnappedSquareTable(seat, partner)
	end
	for _, entry in ipairs(modelEntries) do
		if type(entry) ~= "table" or type(entry.SnappedTableId) ~= "string" then continue end
		local seat, partner = modelsById[entry.Id], modelsById[entry.SnappedTableId]
		if not seat or not partner then continue end
		if (seat.Name == "Wooden Chair" and partner.Name == "Square Wooden Table")
			or (seat.Name == "Sitting Cushion" and partner.Name == "Small Table") then
			restorePair(seat, partner)
		end
	end
	-- Honor saved edge reservations first. Never move a loose seat to repair a link.
	for _, model in pairs(modelsById) do
		if model.Name == "Wooden Chair" or model.Name == "Sitting Cushion" then
			repairSeatLink(placedFurniture, model)
		end
	end
	for _, entry in ipairs(modelEntries) do
		if type(entry) == "table" and type(entry.Id) == "string" then
			local model = modelsById[entry.Id]
			-- Older saves only stored titles. Keep gaps in newer stacks after pickup.
			if model and (entry.Name == "Small Table" or entry.Name == "Square Wooden Table" or entry.Name == "Checkout Counter")
				and type(entry.TableBooks) == "table" then
				local top = model:FindFirstChild("TableTop") or model.CounterTop
				local base = TableBooks.stackFrame(top, Vector3.zAxis)
				local height = 0
				for _, saved in ipairs(entry.TableBooks) do
					local source = if type(saved) == "table" then saved.Source else saved
					local offset = if type(saved) == "table" then saved.Offset else nil
					local template = shelfBookSourceParts[source]
					if template then
						-- Normalize old staggered stacks while preserving each book's height.
						if offset then
							local frame = CFrame.new(table.unpack(offset))
							base = TableBooks.stackFrame(top, -frame.UpVector)
							height = frame.Y - (top.Size.Y + template.Size.Z) / 2
						end
						local copy = template:Clone()
						if type(saved) == "table" then
							copy:SetAttribute("CleanupTest", saved.CleanupTest)
							copy:SetAttribute("RentalCount", saved.RentalCount)
							copy:SetAttribute("Damaged", saved.Damaged)
						end
						TableBooks.place(model, copy, source, base, height)
						height += template.Size.Z
					end
				end
			end
			local boundWall = entry.BoundTallWallId and modelsById[entry.BoundTallWallId]
			if model and boundWall then
				local second = entry.SecondTallWallId and modelsById[entry.SecondTallWallId]
				bindWindowSupports(model, {boundWall, second})
			end
			if model and entry.Name == "Wooden Chair" and entry.SnappedTableId == nil
				and not model:FindFirstChild("SnappedSquareWoodenTable") then
				local chairBounds, chairSize = model:GetBoundingBox()
				local nearestTable
				local nearestDistance = math.huge
				for _, candidate in pairs(modelsById) do
					if candidate.Name ~= "Square Wooden Table" then continue end
					local tableBounds, tableSize = candidate:GetBoundingBox()
					local offset = Vector3.new(
						chairBounds.Position.X - tableBounds.Position.X,
						0,
						chairBounds.Position.Z - tableBounds.Position.Z
					)
					-- Legacy wooden chairs and square tables have square footprints.
					local gapX = math.max(0, math.abs(offset.X) - (chairSize.X + tableSize.X) / 2)
					local gapZ = math.max(0, math.abs(offset.Z) - (chairSize.Z + tableSize.Z) / 2)
					if Vector2.new(gapX, gapZ).Magnitude <= 2 and offset.Magnitude < nearestDistance then
						nearestDistance = offset.Magnitude
						nearestTable = candidate
					end
				end
				if nearestTable then
					local tableBounds, tableSize = nearestTable:GetBoundingBox()
					local tableBottom = tableBounds.Position.Y - tableSize.Y / 2
					local chairBottom = chairBounds.Position.Y - chairSize.Y / 2
					local heightDifference = tableBottom - chairBottom
					if math.abs(heightDifference) <= 3.25 then
						if math.abs(heightDifference) > 0.75 then
							model:PivotTo(model:GetPivot() + Vector3.new(0, heightDifference, 0))
						end
						restorePair(model, nearestTable)
					end
				end
			end
			local door = modelsById[entry.Id]
			if door and entry.Name == "Wooden Door" and type(entry.BoundTallWallIds) == "table" then
				local boundWalls = Instance.new("Folder")
				boundWalls.Name = "BoundTallWalls"
				boundWalls.Parent = door
				for _, wallId in ipairs(entry.BoundTallWallIds) do
					local wall = modelsById[wallId]
					if wall then
						local binding = Instance.new("ObjectValue")
						binding.Name = "BoundTallWall"
						binding.Value = wall
						binding.Parent = boundWalls
						setTallWallDoorOpening(wall, true)
					end
				end
			end
			if model and (entry.Name == "Wooden Grid Door" or entry.Name == "Wooden Sliding Glass Window" or entry.Name == "Wooden Door") then
				bindWindowSlideAnimation(model)
			end
		end
	end
	return true
end

local function loadDefaultPlotBuild(plot)
	if not plot or tonumber(plot:GetAttribute("OwnerUserId")) ~= 0 then
		return false, "plot is not unclaimed"
	end
	local savedModels = getStartingPlotBuildData()
	if not savedModels then
		return false, "Starting Plot template is unavailable"
	end
	return restorePlotBuildEntries(plot, savedModels.Models, 0)
end

local function addCleanupTestBooks(player, plot)
	if string.lower(player.Name) ~= "rhyzeeel" then return false end
	local targets, sources = {}, {}
	local shelves, existing = {}, {}
	for _, model in ipairs(plot.PlacedFurniture:GetChildren()) do
		if model.Name == "Single Wooden Shelf" or model.Name == "Double Wooden Shelf" then
			table.insert(shelves, model)
			continue
		end
		local counter = model.Name == "Checkout Counter"
		if not counter and model.Name ~= "Small Table" and model.Name ~= "Square Wooden Table" then continue end
		local top = model:FindFirstChild(if counter then "CounterTop" else "TableTop")
		if top then
			table.insert(targets, {model = model, top = top, counter = counter})
			for _, book in ipairs(model:GetChildren()) do
				if book:GetAttribute("IsTableBook") and book:GetAttribute("CleanupTest")
					and not book:GetAttribute("CustomerHoldingBook") then table.insert(existing, book) end
			end
		end
	end
	for _, source in ipairs({"DreamAdventure", "AnimalEncyclopedia", "JourneyJapan", "GourmetNippon", "StrawberryForest"}) do
		if shelfBookSourceParts[source] then table.insert(sources, source) end
	end
	local cells = {}
	local limit = if #targets > 0 then 5 else 10
	for _, boardName in ipairs({"Shelf1", "Bottom"}) do
		for _, shelf in ipairs(shelves) do
			local board = shelf:FindFirstChild(boardName)
			if not board then continue end
			for cell = 1, ShelfGrid.count(board) do
				if #cells >= limit then break end
				if not ShelfGrid.occupied(shelf, boardName, cell) then
					table.insert(cells, {shelf = shelf, board = boardName, cell = cell})
				end
			end
		end
	end
	if #sources == 0 or (#targets == 0 and #cells < 10) then return false end

	-- Separate from the furniture save so cleanup, plot changes and resets
	-- cannot reissue the batch. Only the winning load may add copies.
	local key = "CleanupTest_v1_" .. tostring(player.UserId)
	local token = HttpService:GenerateGUID(false)
	local ok, result = pcall(function()
		return plotBuildStore:UpdateAsync(key, function(previous)
			if player.Parent ~= Players or tonumber(plot:GetAttribute("OwnerUserId")) ~= player.UserId then
				return nil
			end
			-- Older batches were all on tables. Move surviving copies once,
			-- without recreating any that have already gone to the trash.
			if previous and (previous.ShelfTest or #existing == 0 or #cells == 0) then return nil end
			return {OwnerUserId = player.UserId, Token = token, ShelfTest = #cells > 0, MoveOnly = previous ~= nil}
		end)
	end)
	if not ok then
		warn("Could not reserve rhyzeeel's cleanup test:", result)
		return false
	end
	if type(result) ~= "table" or result.Token ~= token
		or tonumber(plot:GetAttribute("OwnerUserId")) ~= player.UserId then return false end
	local count = if result.MoveOnly then math.min(#existing, #cells) else 10
	local shelved = 0
	for i = 1, count do
		local old = result.MoveOnly and existing[i]
		if old and (not old.Parent or old:GetAttribute("CustomerHoldingBook")) then continue end
		local source = if old then old:GetAttribute("ShelfBookSource") else sources[(i - 1) % #sources + 1]
		local cell = cells[i]
		if cell then
			local placed = createPlacedShelfBook(cell.shelf, cell.board, cell.cell, source, 5)
			if placed then
				placed:SetAttribute("CleanupTest", true)
				TableBooks.markDamaged(placed)
				if old then old:Destroy() end
				shelved += 1
				continue
			end
		end
		if old or #targets == 0 then continue end
		local target = targets[(i - 1) % #targets + 1]
		local copy = shelfBookSourceParts[source]:Clone()
		copy:SetAttribute("RentalCount", 5)
		copy:SetAttribute("Damaged", true)
		copy:SetAttribute("CleanupTest", true)
		local side = if target.counter then -Vector3.xAxis else Vector3.zAxis
		TableBooks.place(target.model, copy, source, TableBooks.stackFrame(target.top, side), if target.counter then 0.04 else 0)
	end
	print("One-time cleanup test for rhyzeeel. Damaged copies placed on shelves:", shelved)
	return true
end

local function loadSavedPlotBuild(player, plot)
	if not player or not plot or tonumber(plot:GetAttribute("OwnerUserId")) ~= player.UserId then
		return false, "player does not own this plot"
	end
	local ok, savedModels = pcall(function()
		return plotBuildStore:GetAsync(tostring(player.UserId))
	end)
	if not ok then
		warn("Could not load the Build Mode plot for " .. player.Name .. ":", savedModels)
		return false, tostring(savedModels)
	end
	local initializeFromDefault = savedModels == nil
	if savedModels == nil then
		savedModels = getStartingPlotBuildData()
		if not savedModels then
			return true
		end
	end
	if type(savedModels) ~= "table" then
		return true
	end
	local modelEntries
	if savedModels.Version == 2 and type(savedModels.Models) == "table" then
		modelEntries = savedModels.Models
	else
		modelEntries = savedModels
		local oldFrame = getLegacyPlotBuildFrame(plot)
		local roadFacingFrame = getStablePlotBuildFrame(plot)
		for _, entry in ipairs(modelEntries) do
			if type(entry) == "table" and type(entry.Pivot) == "table" and #entry.Pivot == 12 then
				local oldWorldPivot = oldFrame * CFrame.new(table.unpack(entry.Pivot))
				entry.Pivot = {roadFacingFrame:ToObjectSpace(oldWorldPivot):GetComponents()}
			end
		end
		pcall(function()
			plotBuildStore:SetAsync(tostring(player.UserId), {Version = 2, Models = modelEntries})
		end)
	end
	local restored = restorePlotBuildEntries(plot, modelEntries, player.UserId)
	local addedTestBooks = restored and addCleanupTestBooks(player, plot)
	if restored and (initializeFromDefault or addedTestBooks) then
		persistPlotBuild(plot)
	end
	return restored
end

local function resetSavedPlotBuild(player)
	if not player then
		return false, "player is unavailable"
	end
	local userId = player.UserId
	plotBuildResetting[userId] = true
	while plotBuildSaveLocks[userId] do
		task.wait()
	end
	plotBuildSaveLocks[userId] = true
	local ok, err = pcall(function()
		plotBuildStore:RemoveAsync(tostring(userId))
	end)
	plotBuildSaveLocks[userId] = nil
	plotBuildResetting[userId] = nil
	if not ok then
		warn("Could not reset the saved Build Mode plot for " .. player.Name .. ":", err)
		return false, tostring(err)
	end
	return true
end

local function exposePlotBuildFunction(name, callback)
	local bindable = ReplicatedStorage:FindFirstChild(name)
	if not bindable then
		bindable = Instance.new("BindableFunction")
		bindable.Name = name
		bindable.Parent = ReplicatedStorage
	end
	bindable.OnInvoke = callback
end

local function saveClosingPlot(plot)
	local ownerId = plot:GetAttribute("OwnerUserId")
	local finish = script.Parent:FindFirstChild("FinishPlotCustomers")
	if finish then finish:Invoke(plot) end
	if plot:GetAttribute("OwnerUserId") ~= ownerId then return false end
	local staff = script.Parent:FindFirstChild("SavePlotStaff")
	local staffSaved = not staff or staff:Invoke(plot)
	if plot:GetAttribute("OwnerUserId") ~= ownerId then return false end
	local saved, message = persistPlotBuild(plot)
	if not staffSaved then return false, "Could not save staff progress" end
	return saved, message
end

exposePlotBuildFunction("SaveSavedPlotBuild", function(player, plot)
	if not plot or tonumber(plot:GetAttribute("OwnerUserId")) ~= player.UserId then
		return false, "player does not own this plot"
	end
	return saveClosingPlot(plot)
end)
exposePlotBuildFunction("LoadSavedPlotBuild", loadSavedPlotBuild)
exposePlotBuildFunction("LoadDefaultPlotBuild", loadDefaultPlotBuild)
exposePlotBuildFunction("ResetSavedPlotBuild", resetSavedPlotBuild)

local function playerCanEditPlot(plot, player)
	if tonumber(plot:GetAttribute("OwnerUserId")) == player.UserId then
		return true
	end
	for userIdText in string.gmatch(plot:GetAttribute("AuthorizedUserIds") or "", "[^,]+") do
		if tonumber(userIdText) == player.UserId then
			return true
		end
	end
	return false
end

exposePlotBuildFunction("SavePlotBuildForShelfEdit", function(player, plot)
	if not plot or plot.Parent ~= land or not playerCanEditPlot(plot, player) then
		return false, "player cannot edit this plot"
	end
	return persistPlotBuild(plot)
end)

-- Furniture showroom labels are enabled locally only while a player is inside
-- the showroom. Keep them hidden on the server so they never flash in Land1
-- before the client's showroom visibility check runs.
for _, descendant in ipairs(furnitureLand:GetDescendants()) do
	if descendant:IsA("BillboardGui") then
		descendant.Enabled = false
	end
end

game:BindToClose(function()
	local pendingSaves = 0
	local landLayout = Workspace:FindFirstChild("LandLayout")
	for _, plot in ipairs(landLayout and landLayout:GetChildren() or {}) do
		if plot:GetAttribute("OwnerUserId") and (tonumber(plot:GetAttribute("OwnerUserId")) or 0) > 0 then
			pendingSaves += 1
			task.spawn(function()
				local ok, err = pcall(saveClosingPlot, plot)
				if not ok then warn("Closing plot save failed:", err) end
				pendingSaves -= 1
			end)
		end
	end
	while pendingSaves > 0 do
		task.wait()
	end
end)

task.spawn(function()
	local build = require(ReplicatedStorage:WaitForChild("MiniTruck"))
	local services = require(ReplicatedStorage:WaitForChild("DeliveryServices"))
	-- Follow the visible surfaces so the cab roof doesn't extend over the lower bed.
	local solid = {
		Frame = true, Cab = true, Dash = true, DriverDoor = true, DoorPanel = true, CabBack = true, Roof = true, Windshield = true,
		CargoBody = true, CargoRoof = true, CargoWall = true, RearDoor = true, CargoStep = true,
		DoorGlass = true, Tire = true, Bumper = true, TailBar = true,
		Bed = true, DropSide = true, BedRail = true, Tailgate = true, TailRail = true,
		CartonBase = true, CartonFrontWall = true, CartonBackWall = true,
		CartonLeftWall = true, CartonRightWall = true,
	}
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = {floor, furnitureGridFolder}
	params.RespectCanCollide = true
	params.MaxParts = 1

	local demo = require(script.Parent:WaitForChild("DeliveryShowroom"))
	local function openRearDoors(truck, base)
		local angle = Instance.new("NumberValue")
		local doors = {truck.LeftRearDoor, truck.RightRearDoor}
		local function swing(progress)
			for _, door in ipairs(doors) do
				local hinge = base * door:GetAttribute("ClosedHinge")
				door:PivotTo(hinge * CFrame.Angles(0, progress * door:GetAttribute("Swing"), 0))
			end
		end
		swing(0)
		angle.Parent = truck
		angle.Name = "RearDoorOpenFraction"
		angle.Changed:Connect(swing)
		local motion = TweenInfo.new(1.25, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
		TweenService:Create(angle, motion, {Value = 1}):Play()
	end

	local function display(service, neighbor)
		local truck = build(japaneseBookCarton, nil, service, true)
		for _, piece in ipairs(truck:GetDescendants()) do
			if piece:IsA("BasePart") and (solid[piece.Name] or piece.Name:match("^DisplayBook%d+$")) then
				piece.CanCollide = true
				piece.CanQuery = true
			end
		end
		local bounds, size = truck:GetBoundingBox()
		local offset = truck:GetPivot():ToObjectSpace(bounds)
		-- Keep a clear center aisle and two drop rows behind the rear bumper.
		local rear = truck.TailBar.Position.Z + truck.TailBar.Size.Z / 2
		local rows = math.ceil(#truck.DisplayCargo:GetChildren() / 2)
		local back = rear + 8.9 + (rows - 1) * 2.4
		local front = offset.Z - size.Z/2 - .7
		local clearance = Vector3.new(math.max(7.4, size.X + 1), size.Y + .1, back - front)
		offset = CFrame.new(0, offset.Y, (front + back)/2)
		local function park(base)
			local center = base * offset
			local localCenter = floor.CFrame:PointToObjectSpace(center.Position)
			local sideways = math.abs(base.LookVector:Dot(floor.CFrame.RightVector)) > .5
			local width = if sideways then clearance.Z else clearance.X
			local depth = if sideways then clearance.X else clearance.Z
			if math.abs(localCenter.X) + width/2 > floor.Size.X/2
				or math.abs(localCenter.Z) + depth/2 > floor.Size.Z/2 then return false end
			if #Workspace:GetPartBoundsInBox(center + Vector3.yAxis*.1, clearance, params) > 0 then return false end
			truck:PivotTo(base)
			truck.Parent = furnitureLand
			if truck:FindFirstChild("LeftRearDoor") then openRearDoors(truck, base) end
			demo.attach(truck, base, rear)
			return true
		end
		if neighbor then
			for _, across in ipairs({9, -9}) do
				local base = neighbor * CFrame.new(across, 0, 0)
				if park(base) then return base end
			end
		end
		for radius = 10, 40, 5 do
			for x = -radius, radius, 5 do
				for z = -radius, radius, 5 do
					if math.max(math.abs(x), math.abs(z)) ~= radius then continue end
					local base = floor.CFrame * CFrame.new(x, floor.Size.Y/2, z) * furnitureOrientation
					if park(base) then return base end
				end
			end
		end
		-- Try the other orientations if the full unloading aisle would run off the floor.
		for turn = 1, 3 do
			local rotation = furnitureOrientation * CFrame.Angles(0, turn*math.pi/2, 0)
			for x = -40, 40, 5 do
				for z = -40, 40, 5 do
					local base = floor.CFrame * CFrame.new(x, floor.Size.Y/2, z) * rotation
					if park(base) then return base end
				end
			end
		end
		truck:Destroy()
		warn("No clear " .. service.name .. " display space on the furniture floor")
	end
	local truckSpot = display(services[2])
	local vanSpot = display(services[3], truckSpot)
	display(services[4], vanSpot or truckSpot)
end)

local bikeAssetId = 10669419850
local bikeLoadOk, bikeLoadError = pcall(function()
	local loadedAsset = AssetService:LoadAssetAsync(bikeAssetId)
	local japaneseBike
	if loadedAsset:IsA("Model") then
		japaneseBike = loadedAsset
	else
		japaneseBike = Instance.new("Model")
		loadedAsset.Parent = japaneseBike
	end
	japaneseBike.Name = "Japanese Bike"

	for _, descendant in ipairs(japaneseBike:GetDescendants()) do
		if descendant:IsA("Script") or descendant:IsA("LocalScript") or descendant:IsA("ModuleScript") then
			descendant:Destroy()
		elseif descendant:IsA("BasePart") then
			descendant.Anchored = true
			descendant.CanCollide = false
			descendant.CanTouch = false
			descendant.CanQuery = false
		end
	end

	if not japaneseBike:FindFirstChildWhichIsA("BasePart", true) then
		error("Creator Store bike asset contains no visible parts")
	end

	local _, sourceSize = japaneseBike:GetBoundingBox()
	local largestDimension = math.max(sourceSize.X, sourceSize.Y, sourceSize.Z)
	if largestDimension <= 0 then
		error("Creator Store bike asset has no measurable size")
	end
	local targetLargestDimension = 6
	local bikeScaleFactor = targetLargestDimension / largestDimension
	japaneseBike:ScaleTo(bikeScaleFactor)

	local sourcePivot = japaneseBike:GetPivot()
	local sourceBoundsCFrame, boundsSize = japaneseBike:GetBoundingBox()
	local boundsRelativeToPivot = sourcePivot:ToObjectSpace(sourceBoundsCFrame)
	local displayCollider = Instance.new("Part")
	displayCollider.Name = "BikeDisplayCollider"
	displayCollider.Size = boundsSize + Vector3.new(0.2, 0.2, 0.2)
	displayCollider.CFrame = sourceBoundsCFrame
	displayCollider.Transparency = 1
	displayCollider.Anchored = true
	displayCollider.CanCollide = true
	displayCollider.CanTouch = false
	displayCollider.CanQuery = true
	displayCollider.Parent = japaneseBike

	local overlapParams = OverlapParams.new()
	overlapParams.FilterType = Enum.RaycastFilterType.Exclude
	overlapParams.FilterDescendantsInstances = {floor, furnitureGridFolder, japaneseBike}
	overlapParams.RespectCanCollide = true
	overlapParams.MaxParts = 1

	local floorTopY = floor.Position.Y + floor.Size.Y / 2
	local bikeOrientation = furnitureOrientation
	local bikePlacement
	local querySize = boundsSize + Vector3.new(0.5, 0.3, 0.5)
	for radius = 0, 40, 10 do
		for localX = -radius, radius, 10 do
			for localZ = -radius, radius, 10 do
				if radius > 0 and math.abs(localX) ~= radius and math.abs(localZ) ~= radius then
					continue
				end
				local floorFrame = floor.CFrame
					* CFrame.new(localX, floor.Size.Y / 2, localZ)
					* bikeOrientation
				local targetBounds = floorFrame * CFrame.new(0, boundsSize.Y / 2, 0)
				local forward = if boundsSize.X >= boundsSize.Z then targetBounds.RightVector else -targetBounds.LookVector
				local aisle = CFrame.lookAt(floorFrame.Position, floorFrame.Position + forward) * CFrame.new(0, 3.1, 6)
				local localAisle = floor.CFrame:PointToObjectSpace(aisle.Position)
				if math.abs(localAisle.X) + 7 > floor.Size.X/2 or math.abs(localAisle.Z) + 7 > floor.Size.Z/2 then continue end
				if #Workspace:GetPartBoundsInBox(aisle, Vector3.new(7.4, 6, 13), overlapParams) > 0 then continue end
				if #Workspace:GetPartBoundsInBox(targetBounds, querySize, overlapParams) == 0 then
					bikePlacement = targetBounds * boundsRelativeToPivot:Inverse()
					break
				end
			end
			if bikePlacement then break end
		end
		if bikePlacement then break end
	end
	if not bikePlacement then
		warn("Could not find a clear display spot for the requested bike; placing it at the furniture floor center.")
		local floorFrame = floor.CFrame * CFrame.new(0, floor.Size.Y / 2, 0) * bikeOrientation
		local targetBounds = floorFrame * CFrame.new(0, boundsSize.Y / 2, 0)
		bikePlacement = targetBounds * boundsRelativeToPivot:Inverse()
	end

	japaneseBike:PivotTo(bikePlacement)
	japaneseBike.Parent = furnitureLand

	local riderLoadOk, riderLoadError = pcall(function()
		local riderUserId = Players:GetUserIdFromNameAsync("Arifureta31")
		local description = Players:GetHumanoidDescriptionFromUserIdAsync(riderUserId)
		local createOk, riderOrError = pcall(function()
			return Players:CreateHumanoidModelFromDescriptionAsync(description, Enum.HumanoidRigType.R15)
		end)
		description:Destroy()
		if not createOk then
			error(riderOrError)
		end

		local rider = riderOrError
		rider.Name = "Arifureta31BikeRider"
		local humanoid = rider:FindFirstChildOfClass("Humanoid")
		local root = rider:FindFirstChild("HumanoidRootPart")
		if not humanoid or not root or not root:IsA("BasePart") then
			rider:Destroy()
			error("The Arifureta31 avatar rig is incomplete")
		end
		local waist = rider:FindFirstChild("Waist", true)
		if waist and waist:IsA("Motor6D") then
			waist.C0 *= CFrame.Angles(math.rad(-25), 0, 0)
		else
			warn("Could not bend the Arifureta31 rider forward; the R15 waist joint is missing")
		end
		humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		humanoid.AutoRotate = false
		humanoid.WalkSpeed = 0
		humanoid.JumpPower = 0

		for _, descendant in ipairs(rider:GetDescendants()) do
			if descendant:IsA("Script") or descendant:IsA("LocalScript") or descendant:IsA("ModuleScript") then
				descendant:Destroy()
			elseif descendant:IsA("BasePart") then
				descendant.CanCollide = false
				descendant.CanTouch = false
				descendant.CanQuery = false
				descendant.Massless = true
			end
		end

		local bikeBoundsCFrame, bikeBoundsSize = japaneseBike:GetBoundingBox()
		local bikeLength = math.max(bikeBoundsSize.X, bikeBoundsSize.Z)
		local bikeForward = if bikeBoundsSize.X >= bikeBoundsSize.Z
			then bikeBoundsCFrame.RightVector
			else -bikeBoundsCFrame.LookVector
		local saddlePart
		for _, descendant in ipairs(japaneseBike:GetDescendants()) do
			if descendant:IsA("BasePart") then
				local name = string.lower(descendant.Name)
				if name == "seat" or name == "saddle" or name == "bikeseat" then
					saddlePart = descendant
					break
				end
			end
		end

		local seatSize = Vector3.new(1.2, 0.2, 0.8) * (targetLargestDimension / 4.5)
		local seatPosition
		if saddlePart then
			seatPosition = saddlePart.Position + Vector3.new(
				0,
				saddlePart.Size.Y / 2 - seatSize.Y / 2 + 0.02,
				0
			)
		else
			seatPosition = bikeBoundsCFrame.Position
				- bikeForward * (bikeLength * 0.16)
				+ Vector3.new(0, -bikeBoundsSize.Y / 2 + bikeBoundsSize.Y * 0.72 - seatSize.Y / 2, 0)
		end

		local riderSeat = Instance.new("Seat")
		riderSeat.Name = "Arifureta31BikeSeat"
		riderSeat.Size = seatSize
		riderSeat.CFrame = CFrame.lookAt(seatPosition, seatPosition + bikeForward)
		riderSeat.Transparency = 1
		riderSeat.Anchored = true
		riderSeat.CanCollide = false
		riderSeat.CanTouch = true
		riderSeat.CanQuery = false
		riderSeat.Parent = japaneseBike

		local animator = humanoid:FindFirstChildOfClass("Animator")
		if not animator then
			animator = Instance.new("Animator")
			animator.Parent = humanoid
		end
		local sitAnimation = Instance.new("Animation")
		sitAnimation.AnimationId = "rbxassetid://2506281703"
		local animationOk, sitTrack = pcall(function()
			return animator:LoadAnimation(sitAnimation)
		end)
		sitAnimation:Destroy()
		if not animationOk then
			warn("Could not load the bike rider sitting animation:", sitTrack)
		else
			sitTrack.Priority = Enum.AnimationPriority.Action
			sitTrack.Looped = true
		end

		rider.Parent = furnitureLand
		local riderStart = seatPosition + Vector3.new(0, 3, 0)
		rider:PivotTo(CFrame.lookAt(riderStart, riderStart + bikeForward))
		riderSeat:Sit(humanoid)
		task.wait()
		if animationOk and riderSeat.Occupant == humanoid then
			sitTrack:Play()
		end
		local bikeSide = bikeForward:Cross(Vector3.yAxis).Unit
		local bikeBottomY = bikeBoundsCFrame.Position.Y - bikeBoundsSize.Y / 2
		local gripAttachments = {}
		local gripParts = {}
		local handlebarPart
		for _, descendant in ipairs(japaneseBike:GetDescendants()) do
			local name = string.lower(descendant.Name)
			if descendant:IsA("Attachment")
				and (string.find(name, "grip", 1, true) or string.find(name, "handle", 1, true)) then
				table.insert(gripAttachments, descendant.WorldPosition)
			elseif descendant:IsA("BasePart") then
				local isHandlePart = string.find(name, "handle", 1, true)
					and not string.find(name, "bar", 1, true)
					and not string.find(name, "stem", 1, true)
				if string.find(name, "grip", 1, true) or isHandlePart then
					table.insert(gripParts, descendant.Position)
				elseif not handlebarPart and string.find(name, "handlebar", 1, true) then
					handlebarPart = descendant
				end
			end
		end
		local function orderHandleTargets(targets)
			table.sort(targets, function(left, right)
				return (left - bikeBoundsCFrame.Position):Dot(bikeSide)
					< (right - bikeBoundsCFrame.Position):Dot(bikeSide)
			end)
			return targets[1], targets[#targets]
		end
		local leftHandlePosition
		local rightHandlePosition
		if #gripAttachments >= 2 then
			leftHandlePosition, rightHandlePosition = orderHandleTargets(gripAttachments)
		elseif #gripParts >= 2 then
			leftHandlePosition, rightHandlePosition = orderHandleTargets(gripParts)
		elseif handlebarPart then
			local halfWidth = math.abs(handlebarPart.CFrame.RightVector:Dot(bikeSide)) * handlebarPart.Size.X / 2
				+ math.abs(handlebarPart.CFrame.UpVector:Dot(bikeSide)) * handlebarPart.Size.Y / 2
				+ math.abs(handlebarPart.CFrame.LookVector:Dot(bikeSide)) * handlebarPart.Size.Z / 2
			leftHandlePosition = handlebarPart.Position - bikeSide * halfWidth * 0.85
			rightHandlePosition = handlebarPart.Position + bikeSide * halfWidth * 0.85
		else
			local handlebarCenter = seatPosition + bikeForward * (bikeLength * 0.2)
			handlebarCenter = Vector3.new(
				handlebarCenter.X,
				bikeBottomY + bikeBoundsSize.Y * 0.88,
				handlebarCenter.Z
			)
			local handSpacing = math.clamp(math.min(bikeBoundsSize.X, bikeBoundsSize.Z) * 0.36, 0.35, 0.7)
			leftHandlePosition = handlebarCenter - bikeSide * handSpacing
			rightHandlePosition = handlebarCenter + bikeSide * handSpacing
		end
		local handlebarCenter = (leftHandlePosition + rightHandlePosition) / 2
		local handInset = math.clamp(bikeLength * 0.025, 0.12, 0.2)
		local leftTowardCenter = handlebarCenter - leftHandlePosition
		local rightTowardCenter = handlebarCenter - rightHandlePosition
		if leftTowardCenter.Magnitude > 0.001 then
			leftHandlePosition += leftTowardCenter.Unit * handInset
		end
		if rightTowardCenter.Magnitude > 0.001 then
			rightHandlePosition += rightTowardCenter.Unit * handInset
		end
		local function attachHandToHandle(handName, side)
			local upperArm = rider:FindFirstChild(handName .. "UpperArm")
			local hand = rider:FindFirstChild(handName .. "Hand")
			if not upperArm or not hand then
				warn("Could not place " .. handName .. " hand on the bike handle; avatar rig part is missing")
				return
			end
			local target = Instance.new("Attachment")
			target.Name = "Bike" .. handName .. "HandTarget"
			local targetPosition = if side > 0 then rightHandlePosition else leftHandlePosition
			target.Position = riderSeat.CFrame:PointToObjectSpace(targetPosition)
			target.Parent = riderSeat
			local handIK = Instance.new("IKControl")
			handIK.Name = "Bike" .. handName .. "HandIK"
			handIK.Type = Enum.IKControlType.Position
			handIK.ChainRoot = upperArm
			handIK.EndEffector = hand
			handIK.Target = target
			handIK.Weight = 1
			handIK.SmoothTime = 0.12
			handIK.Priority = 10
			handIK.Parent = humanoid
		end
		attachHandToHandle("Right", 1)
		attachHandToHandle("Left", -1)

		local pedalParts = {}
		for _, descendant in ipairs(japaneseBike:GetDescendants()) do
			local name = string.lower(descendant.Name)
			if descendant:IsA("BasePart")
				and string.find(name, "pedal", 1, true)
				and not string.find(name, "crank", 1, true) then
				table.insert(pedalParts, descendant)
			end
		end
		table.sort(pedalParts, function(left, right)
			return (left.Position - bikeBoundsCFrame.Position):Dot(bikeSide)
				< (right.Position - bikeBoundsCFrame.Position):Dot(bikeSide)
		end)

		local pedalPositions
		if #pedalParts >= 2 then
			pedalPositions = {
				Left = pedalParts[1].Position + Vector3.new(0, pedalParts[1].Size.Y / 2 + 0.08, 0),
				Right = pedalParts[#pedalParts].Position + Vector3.new(0, pedalParts[#pedalParts].Size.Y / 2 + 0.08, 0),
			}
		else
			local pedalCenter = bikeBoundsCFrame.Position + bikeForward * (bikeLength * 0.02)
			local pedalY = bikeBottomY + bikeBoundsSize.Y * 0.3
			local pedalSpacing = math.clamp(math.min(bikeBoundsSize.X, bikeBoundsSize.Z) * 0.2, 0.22, 0.45)
			local pedalOffset = math.clamp(bikeLength * 0.025, 0.12, 0.28)
			pedalPositions = {
				Left = Vector3.new(pedalCenter.X, pedalY, pedalCenter.Z)
					- bikeForward * pedalOffset - bikeSide * pedalSpacing,
				Right = Vector3.new(pedalCenter.X, pedalY, pedalCenter.Z)
					+ bikeForward * pedalOffset + bikeSide * pedalSpacing,
			}
		end

		local function attachFootToPedal(footName, side)
			local upperLeg = rider:FindFirstChild(footName:gsub("Foot", "UpperLeg"))
			local foot = rider:FindFirstChild(footName)
			if not upperLeg or not foot then
				warn("Could not place " .. footName .. " on the bike pedal; avatar rig part is missing")
				return
			end
			local target = Instance.new("Attachment")
			target.Name = "Bike" .. footName .. "Target"
			target.Position = riderSeat.CFrame:PointToObjectSpace(pedalPositions[side])
			target.Parent = riderSeat
			local footIK = Instance.new("IKControl")
			footIK.Name = "Bike" .. footName .. "IK"
			footIK.Type = Enum.IKControlType.Position
			footIK.ChainRoot = upperLeg
			footIK.EndEffector = foot
			footIK.Target = target
			footIK.Weight = 1
			footIK.SmoothTime = 0.12
			footIK.Priority = 10
			footIK.Parent = humanoid
		end
		attachFootToPedal("LeftFoot", "Left")
		attachFootToPedal("RightFoot", "Right")
		print("Loaded Arifureta31 as the Japanese Bike rider")
	end)
	if not riderLoadOk then
		warn("Could not add Arifureta31 as the Japanese Bike rider:", riderLoadError)
	end

	local cartonLoadOk, cartonLoadError = pcall(function()
		if not japaneseBookCarton or not japaneseBookCarton:IsA("Model") then
			error("The Japanese book carton template is unavailable")
		end
		local carton = japaneseBookCarton:Clone()
		for _, descendant in ipairs(carton:GetDescendants()) do
			if descendant:GetAttribute("IsCartonGridVisual") or descendant:GetAttribute("IsCartonBook") then
				descendant:Destroy()
			elseif descendant:IsA("Script") or descendant:IsA("LocalScript") or descendant:IsA("ModuleScript") then
				descendant:Destroy()
			elseif descendant:IsA("BasePart") then
				descendant.Anchored = true
				descendant.CanCollide = false
				descendant.CanTouch = false
				descendant.CanQuery = false
			end
		end

		local bikeBoundsCFrame, bikeBoundsSize = japaneseBike:GetBoundingBox()
		local bikeLength = math.max(bikeBoundsSize.X, bikeBoundsSize.Z)
		local bikeForward = if bikeBoundsSize.X >= bikeBoundsSize.Z
			then bikeBoundsCFrame.RightVector
			else -bikeBoundsCFrame.LookVector
		local cartonPivot = carton:GetPivot()
		local cartonBoundsCFrame, cartonBoundsSize = carton:GetBoundingBox()
		local cartonBoundsRelativeToPivot = cartonPivot:ToObjectSpace(cartonBoundsCFrame)
		local bikeSeat = japaneseBike:FindFirstChild("Arifureta31BikeSeat", true)
		if not bikeSeat or not bikeSeat:IsA("BasePart") then
			bikeSeat = nil
		end
		for _, descendant in ipairs(japaneseBike:GetDescendants()) do
			if not bikeSeat and descendant:IsA("BasePart") then
				local name = string.lower(descendant.Name)
				if name == "seat" or name == "saddle" or name == "bikeseat" then
					bikeSeat = descendant
				end
			end
		end

		local cartonRearOffset = math.min(cartonBoundsSize.Z * 0.8, bikeLength * 0.3)
		local cartonCenter
		if bikeSeat then
			local seatHalfHeight = math.abs(bikeSeat.CFrame.RightVector.Y) * bikeSeat.Size.X / 2
				+ math.abs(bikeSeat.CFrame.UpVector.Y) * bikeSeat.Size.Y / 2
				+ math.abs(bikeSeat.CFrame.LookVector.Y) * bikeSeat.Size.Z / 2
			local seatProjection = (bikeSeat.Position - bikeBoundsCFrame.Position):Dot(bikeForward)
			local cartonProjection = seatProjection - cartonRearOffset
			cartonCenter = Vector3.new(
				bikeBoundsCFrame.Position.X + bikeForward.X * cartonProjection,
				bikeSeat.Position.Y + seatHalfHeight + cartonBoundsSize.Y / 2,
				bikeBoundsCFrame.Position.Z + bikeForward.Z * cartonProjection
			)
		else
			local bikeBottomY = bikeBoundsCFrame.Position.Y - bikeBoundsSize.Y / 2
			local cartonProjection = -bikeLength * 0.3 - cartonRearOffset
			cartonCenter = Vector3.new(
				bikeBoundsCFrame.Position.X + bikeForward.X * cartonProjection,
				bikeBottomY + bikeBoundsSize.Y * 0.62 + 0.12 + cartonBoundsSize.Y / 2,
				bikeBoundsCFrame.Position.Z + bikeForward.Z * cartonProjection
			)
		end
		local targetCartonBounds = CFrame.lookAt(cartonCenter, cartonCenter + bikeForward)
		carton:PivotTo(targetCartonBounds * cartonBoundsRelativeToPivot:Inverse())
		require(script.Parent:WaitForChild("DeliveryShowroom")).stackBike(japaneseBike, carton, shelfBookAssets, floorTopY)
	end)
	if not cartonLoadOk then
		warn("Could not stack cartons on the Japanese Bike:", cartonLoadError)
	end

	print("Loaded Japanese Bike asset " .. tostring(bikeAssetId))
end)
if not bikeLoadOk then
	warn("Could not load Japanese Bike asset " .. tostring(bikeAssetId) .. ": " .. tostring(bikeLoadError))
end

print("Furnitures loaded.")
