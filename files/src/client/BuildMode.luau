local BuildMode = {}

function BuildMode.init(context)
	local player = context.player
	local screenGui = context.screenGui
	local addButtonClickSound = context.addButtonClickSound
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local RunService = game:GetService("RunService")
	local Lighting = game:GetService("Lighting")
	local UserInputService = game:GetService("UserInputService")
	local ProximityPromptService = game:GetService("ProximityPromptService")
	local Workspace = game:GetService("Workspace")
	local proximityPromptsWereEnabled = ProximityPromptService.Enabled
	local buildModeButton = Instance.new("TextButton")
	buildModeButton.Name = "BuildModeButton"
	buildModeButton.AnchorPoint = Vector2.new(1, 0)
	buildModeButton.Size = UDim2.fromOffset(166, 46)
	buildModeButton.BackgroundColor3 = Color3.fromRGB(255, 105, 180)
	buildModeButton.BackgroundTransparency = 0.04
	buildModeButton.BorderSizePixel = 0
	buildModeButton.AutoButtonColor = true
	buildModeButton.Font = Enum.Font.GothamBold
	buildModeButton.Text = ""
	buildModeButton.TextColor3 = Color3.fromRGB(255, 255, 255)
	buildModeButton.Position = UDim2.new(1, -4, 0, 68)
	buildModeButton.Parent = screenGui

	local buildIcon = Instance.new("Frame")
	buildIcon.Name = "BuildIcon"
	buildIcon.Position = UDim2.fromOffset(12, 9)
	buildIcon.Size = UDim2.fromOffset(24, 24)
	buildIcon.BackgroundTransparency = 1
	buildIcon.ZIndex = buildModeButton.ZIndex + 1
	buildIcon.Parent = buildModeButton

	local hammerHandle = Instance.new("Frame")
	hammerHandle.Name = "HammerHandle"
	hammerHandle.Position = UDim2.fromOffset(11, 8)
	hammerHandle.Size = UDim2.fromOffset(4, 14)
	hammerHandle.Rotation = -35
	hammerHandle.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	hammerHandle.BorderSizePixel = 0
	hammerHandle.ZIndex = buildIcon.ZIndex
	hammerHandle.Parent = buildIcon

	local hammerHead = Instance.new("Frame")
	hammerHead.Name = "HammerHead"
	hammerHead.Position = UDim2.fromOffset(5, 4)
	hammerHead.Size = UDim2.fromOffset(14, 6)
	hammerHead.Rotation = -35
	hammerHead.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	hammerHead.BorderSizePixel = 0
	hammerHead.ZIndex = buildIcon.ZIndex
	hammerHead.Parent = buildIcon

	local buildModeButtonText = Instance.new("TextLabel")
	buildModeButtonText.Name = "ButtonText"
	buildModeButtonText.Position = UDim2.fromOffset(38, 0)
	buildModeButtonText.Size = UDim2.new(1, -44, 1, 0)
	buildModeButtonText.BackgroundTransparency = 1
	buildModeButtonText.Font = Enum.Font.GothamBold
	buildModeButtonText.Text = "Build Mode"
	buildModeButtonText.TextColor3 = Color3.fromRGB(255, 255, 255)
	buildModeButtonText.TextScaled = true
	buildModeButtonText.ZIndex = buildIcon.ZIndex
	buildModeButtonText.Parent = buildModeButton

	local buildModeCorner = Instance.new("UICorner")
	buildModeCorner.CornerRadius = UDim.new(0, 10)
	buildModeCorner.Parent = buildModeButton

	local buildModeStroke = Instance.new("UIStroke")
	buildModeStroke.Color = Color3.fromRGB(255, 190, 220)
	buildModeStroke.Transparency = 0.1
	buildModeStroke.Thickness = 1.25
	buildModeStroke.Parent = buildModeButton

	local buildModeTextConstraint = Instance.new("UITextSizeConstraint")
	buildModeTextConstraint.MinTextSize = 13
	buildModeTextConstraint.MaxTextSize = 21
	buildModeTextConstraint.Parent = buildModeButtonText
	addButtonClickSound(buildModeButton)

	local function setFurnitureAreaGridVisible(isVisible)
		for _, areaName in ipairs({"Furnitures", "Book Products Area"}) do
			local area = Workspace:FindFirstChild(areaName)
			local gridFolder = area and area:FindFirstChild("FurnitureAreaGrid")
			if gridFolder then
				for _, descendant in ipairs(gridFolder:GetDescendants()) do
					if descendant:IsA("BasePart") then
						descendant.Transparency = isVisible and 0.3 or 1
						descendant.LocalTransparencyModifier = 0
					end
				end
			end
		end
		local cartonArea = Workspace:FindFirstChild("Book Products Area")
		local carton = cartonArea and cartonArea:FindFirstChild("JapaneseBookCarton")
		if carton then
			for _, descendant in ipairs(carton:GetDescendants()) do
				if descendant:IsA("BasePart") and descendant:GetAttribute("IsCartonGridVisual") == true then
					descendant.Transparency = isVisible and 0.15 or 1
					descendant.LocalTransparencyModifier = 0
				end
			end
		end
	end

	local buildModePanel = Instance.new("Frame")
	buildModePanel.Name = "BuildModePanel"
	buildModePanel.AnchorPoint = Vector2.new(1, 0)
	buildModePanel.Position = UDim2.new(1, -4, 0, 124)
	buildModePanel.Size = UDim2.fromOffset(270, 420)
	buildModePanel.BackgroundColor3 = Color3.fromRGB(255, 229, 241)
	buildModePanel.BorderSizePixel = 0
	buildModePanel.Visible = false
	buildModePanel.ZIndex = 20
	buildModePanel.Parent = screenGui
	local isCategoryPanelHidden = false

	local buildModePanelCorner = Instance.new("UICorner")
	buildModePanelCorner.CornerRadius = UDim.new(0, 12)
	buildModePanelCorner.Parent = buildModePanel

	local buildModePanelStroke = Instance.new("UIStroke")
	buildModePanelStroke.Color = Color3.fromRGB(235, 106, 164)
	buildModePanelStroke.Thickness = 2
	buildModePanelStroke.Parent = buildModePanel

	local buildModeTitle = Instance.new("TextLabel")
	buildModeTitle.Name = "PanelTitle"
	buildModeTitle.BackgroundTransparency = 1
	buildModeTitle.Position = UDim2.fromOffset(14, 8)
	buildModeTitle.Size = UDim2.new(1, -58, 0, 38)
	buildModeTitle.Font = Enum.Font.GothamBold
	buildModeTitle.Text = "Build Categories"
	buildModeTitle.TextColor3 = Color3.fromRGB(123, 43, 79)
	buildModeTitle.TextSize = 20
	buildModeTitle.TextXAlignment = Enum.TextXAlignment.Left
	buildModeTitle.ZIndex = 21
	buildModeTitle.Parent = buildModePanel

	local closeBuildModeButton = Instance.new("TextButton")
	closeBuildModeButton.Name = "CloseButton"
	closeBuildModeButton.AnchorPoint = Vector2.new(1, 0)
	closeBuildModeButton.Position = UDim2.new(1, -8, 0, 8)
	closeBuildModeButton.Size = UDim2.fromOffset(34, 34)
	closeBuildModeButton.BackgroundColor3 = Color3.fromRGB(240, 153, 190)
	closeBuildModeButton.BorderSizePixel = 0
	closeBuildModeButton.Font = Enum.Font.GothamBold
	closeBuildModeButton.Text = "×"
	closeBuildModeButton.TextColor3 = Color3.fromRGB(255, 255, 255)
	closeBuildModeButton.TextSize = 24
	closeBuildModeButton.ZIndex = 22
	closeBuildModeButton.Parent = buildModePanel

	local closeBuildModeCorner = Instance.new("UICorner")
	closeBuildModeCorner.CornerRadius = UDim.new(0, 8)
	closeBuildModeCorner.Parent = closeBuildModeButton
	addButtonClickSound(closeBuildModeButton)

	local toggleCategoryVisibilityButton = Instance.new("TextButton")
	toggleCategoryVisibilityButton.Name = "ToggleCategoryVisibilityButton"
	toggleCategoryVisibilityButton.AnchorPoint = Vector2.new(1, 0)
	toggleCategoryVisibilityButton.Size = UDim2.fromOffset(34, 34)
	toggleCategoryVisibilityButton.BackgroundColor3 = Color3.fromRGB(240, 153, 190)
	toggleCategoryVisibilityButton.BorderSizePixel = 0
	toggleCategoryVisibilityButton.AutoButtonColor = true
	toggleCategoryVisibilityButton.Font = Enum.Font.GothamBold
	toggleCategoryVisibilityButton.Text = "◂"
	toggleCategoryVisibilityButton.TextColor3 = Color3.fromRGB(255, 255, 255)
	toggleCategoryVisibilityButton.TextSize = 22
	toggleCategoryVisibilityButton.Visible = false
	toggleCategoryVisibilityButton.ZIndex = 22
	toggleCategoryVisibilityButton.Parent = screenGui
	local toggleCategoryVisibilityCorner = Instance.new("UICorner")
	toggleCategoryVisibilityCorner.CornerRadius = UDim.new(0, 8)
	toggleCategoryVisibilityCorner.Parent = toggleCategoryVisibilityButton
	addButtonClickSound(toggleCategoryVisibilityButton)
	local function alignCategoryVisibilityButton()
		local panelPosition = buildModePanel.Position
		toggleCategoryVisibilityButton.Position = UDim2.new(
			1,
			panelPosition.X.Offset - 48,
			panelPosition.Y.Scale,
			panelPosition.Y.Offset + 8
		)
	end
	buildModePanel:GetPropertyChangedSignal("Position"):Connect(alignCategoryVisibilityButton)
	alignCategoryVisibilityButton()

	local categoriesList = Instance.new("ScrollingFrame")
	categoriesList.Name = "CategoryButtons"
	categoriesList.Position = UDim2.fromOffset(12, 54)
	categoriesList.Size = UDim2.new(1, -24, 1, -66)
	categoriesList.BackgroundTransparency = 1
	categoriesList.BorderSizePixel = 0
	categoriesList.CanvasSize = UDim2.new()
	categoriesList.AutomaticCanvasSize = Enum.AutomaticSize.Y
	categoriesList.ScrollingDirection = Enum.ScrollingDirection.Y
	categoriesList.ScrollBarThickness = 5
	categoriesList.ScrollBarImageColor3 = Color3.fromRGB(205, 99, 147)
	categoriesList.ZIndex = 21
	categoriesList.Parent = buildModePanel

	local categoriesLayout = Instance.new("UIListLayout")
	categoriesLayout.SortOrder = Enum.SortOrder.LayoutOrder
	categoriesLayout.Padding = UDim.new(0, 8)
	categoriesLayout.Parent = categoriesList

	local categoryPage = Instance.new("ScrollingFrame")
	categoryPage.Name = "CategoryPage"
	categoryPage.Position = UDim2.fromOffset(12, 54)
	categoryPage.Size = UDim2.new(1, -24, 1, -66)
	categoryPage.BackgroundTransparency = 1
	categoryPage.BorderSizePixel = 0
	categoryPage.CanvasSize = UDim2.new()
	categoryPage.AutomaticCanvasSize = Enum.AutomaticSize.Y
	categoryPage.ScrollingDirection = Enum.ScrollingDirection.Y
	categoryPage.ScrollBarThickness = 5
	categoryPage.ScrollBarImageColor3 = Color3.fromRGB(205, 99, 147)
	categoryPage.Visible = false
	categoryPage.ZIndex = 21
	categoryPage.Parent = buildModePanel

	local backToCategoriesButton = Instance.new("TextButton")
	backToCategoriesButton.Name = "BackToCategoriesButton"
	backToCategoriesButton.Position = UDim2.fromOffset(12, 54)
	backToCategoriesButton.Size = UDim2.fromOffset(112, 32)
	backToCategoriesButton.BackgroundColor3 = Color3.fromRGB(240, 153, 190)
	backToCategoriesButton.BorderSizePixel = 0
	backToCategoriesButton.Font = Enum.Font.GothamBold
	backToCategoriesButton.Text = "‹ Categories"
	backToCategoriesButton.TextColor3 = Color3.fromRGB(255, 255, 255)
	backToCategoriesButton.TextSize = 14
	backToCategoriesButton.ZIndex = 22
	backToCategoriesButton.Visible = false
	backToCategoriesButton.Parent = buildModePanel

	local backToCategoriesCorner = Instance.new("UICorner")
	backToCategoriesCorner.CornerRadius = UDim.new(0, 8)
	backToCategoriesCorner.Parent = backToCategoriesButton
	addButtonClickSound(backToCategoriesButton)

	local computerItemButton = Instance.new("TextButton")
	computerItemButton.Name = "ComputerItemButton"
	computerItemButton.Position = UDim2.fromOffset(0, 42)
	computerItemButton.Size = UDim2.fromOffset(112, 112)
	computerItemButton.BackgroundColor3 = Color3.fromRGB(246, 183, 209)
	computerItemButton.BorderSizePixel = 0
	computerItemButton.AutoButtonColor = false
	computerItemButton.Text = ""
	computerItemButton.ZIndex = 22
	computerItemButton.Visible = false
	computerItemButton.Parent = categoryPage

	local computerItemAspect = Instance.new("UIAspectRatioConstraint")
	computerItemAspect.AspectRatio = 1
	computerItemAspect.Parent = computerItemButton

	local computerItemCorner = Instance.new("UICorner")
	computerItemCorner.CornerRadius = UDim.new(0, 9)
	computerItemCorner.Parent = computerItemButton

	local computerPreview = Instance.new("ImageLabel")
	computerPreview.Name = "ComputerPreview"
	computerPreview.Position = UDim2.fromOffset(5, 5)
	computerPreview.Size = UDim2.new(1, -10, 1, -42)
	computerPreview.BackgroundColor3 = Color3.fromRGB(255, 229, 241)
	computerPreview.BorderSizePixel = 0
	computerPreview.Image = "rbxthumb://type=Asset&id=5297864495&w=150&h=150"
	computerPreview.ScaleType = Enum.ScaleType.Fit
	computerPreview.ZIndex = 23
	computerPreview.Parent = computerItemButton

	local computerPreviewCorner = Instance.new("UICorner")
	computerPreviewCorner.CornerRadius = UDim.new(0, 7)
	computerPreviewCorner.Parent = computerPreview

	local computerPreviewLabel = Instance.new("TextLabel")
	computerPreviewLabel.Name = "ItemName"
	computerPreviewLabel.Position = UDim2.new(0, 2, 1, -38)
	computerPreviewLabel.Size = UDim2.new(1, -4, 0, 36)
	computerPreviewLabel.BackgroundTransparency = 1
	computerPreviewLabel.Font = Enum.Font.GothamBold
	computerPreviewLabel.Text = "Computer Table"
	computerPreviewLabel.TextColor3 = Color3.fromRGB(100, 46, 70)
	computerPreviewLabel.TextSize = 13
	computerPreviewLabel.TextScaled = true
	computerPreviewLabel.TextWrapped = true
	computerPreviewLabel.TextWrapped = true
	computerPreviewLabel.TextXAlignment = Enum.TextXAlignment.Center
	computerPreviewLabel.TextYAlignment = Enum.TextYAlignment.Center
	computerPreviewLabel.ZIndex = 24
	computerPreviewLabel.Parent = computerItemButton
	local computerLabelTextConstraint = Instance.new("UITextSizeConstraint")
	computerLabelTextConstraint.MinTextSize = 10
	computerLabelTextConstraint.MaxTextSize = 14
	computerLabelTextConstraint.Parent = computerPreviewLabel

	local cashRegisterItemButton = Instance.new("TextButton")
	cashRegisterItemButton.Name = "CashRegisterItemButton"
	cashRegisterItemButton.Position = UDim2.fromOffset(120, 42)
	cashRegisterItemButton.Size = UDim2.fromOffset(112, 112)
	cashRegisterItemButton.BackgroundColor3 = Color3.fromRGB(246, 183, 209)
	cashRegisterItemButton.BorderSizePixel = 0
	cashRegisterItemButton.AutoButtonColor = false
	cashRegisterItemButton.Text = ""
	cashRegisterItemButton.ZIndex = 22
	cashRegisterItemButton.Visible = false
	cashRegisterItemButton.Parent = categoryPage

	local cashRegisterItemAspect = Instance.new("UIAspectRatioConstraint")
	cashRegisterItemAspect.AspectRatio = 1
	cashRegisterItemAspect.Parent = cashRegisterItemButton

	local cashRegisterItemCorner = Instance.new("UICorner")
	cashRegisterItemCorner.CornerRadius = UDim.new(0, 9)
	cashRegisterItemCorner.Parent = cashRegisterItemButton

	local cashRegisterPreview = Instance.new("ImageLabel")
	cashRegisterPreview.Name = "CashRegisterPreview"
	cashRegisterPreview.Position = UDim2.fromOffset(5, 5)
	cashRegisterPreview.Size = UDim2.new(1, -10, 1, -42)
	cashRegisterPreview.BackgroundColor3 = Color3.fromRGB(255, 229, 241)
	cashRegisterPreview.BorderSizePixel = 0
	cashRegisterPreview.Image = "rbxthumb://type=Asset&id=4633815418&w=150&h=150"
	cashRegisterPreview.ScaleType = Enum.ScaleType.Fit
	cashRegisterPreview.ZIndex = 23
	cashRegisterPreview.Parent = cashRegisterItemButton

	local cashRegisterPreviewCorner = Instance.new("UICorner")
	cashRegisterPreviewCorner.CornerRadius = UDim.new(0, 7)
	cashRegisterPreviewCorner.Parent = cashRegisterPreview

	local cashRegisterPreviewLabel = Instance.new("TextLabel")
	cashRegisterPreviewLabel.Name = "ItemName"
	cashRegisterPreviewLabel.Position = UDim2.new(0, 2, 1, -38)
	cashRegisterPreviewLabel.Size = UDim2.new(1, -4, 0, 36)
	cashRegisterPreviewLabel.BackgroundTransparency = 1
	cashRegisterPreviewLabel.Font = Enum.Font.GothamBold
	cashRegisterPreviewLabel.Text = "Checkout Counter"
	cashRegisterPreviewLabel.TextColor3 = Color3.fromRGB(100, 46, 70)
	cashRegisterPreviewLabel.TextSize = 13
	cashRegisterPreviewLabel.TextScaled = true
	cashRegisterPreviewLabel.TextWrapped = true
	cashRegisterPreviewLabel.TextWrapped = true
	cashRegisterPreviewLabel.TextXAlignment = Enum.TextXAlignment.Center
	cashRegisterPreviewLabel.TextYAlignment = Enum.TextYAlignment.Center
	cashRegisterPreviewLabel.ZIndex = 24
	cashRegisterPreviewLabel.Parent = cashRegisterItemButton
	local cashRegisterLabelTextConstraint = Instance.new("UITextSizeConstraint")
	cashRegisterLabelTextConstraint.MinTextSize = 10
	cashRegisterLabelTextConstraint.MaxTextSize = 14
	cashRegisterLabelTextConstraint.Parent = cashRegisterPreviewLabel

	local function createShelfItemTile(modelName, displayName, tilePosition)
		local thumbnailAssetIds = {
			["Single Wooden Shelf"] = "134323156529788",
			["Double Wooden Shelf"] = "84256286229205",
			["Square Wooden Table"] = "107164084596983",
			["Small Table"] = "99180694681101",
			["Wooden Chair"] = "131728494893256",
			["Sitting Cushion"] = "71175636794032",
			["Table Lamp"] = "92233825336876",
			["Ceiling Light"] = "123961811337933",
			["Lantern"] = "101974359682382",
			["Tatami Floor"] = "116635654836713",
			["Wooden Door"] = "88961223451134",
			["Wooden Tall Wall"] = "75513381812778",
			["Wooden Short Wall"] = "75513381812778",
			["Wooden Sliding Glass Window"] = "109418815366507",
			["Wooden Grid Door"] = "87668914223299",
		}
		local tile = Instance.new("TextButton")
		tile.Name = modelName:gsub("[^%w]", "") .. "ItemTile"
		tile.Position = tilePosition
		tile.Size = UDim2.fromOffset(112, 112)
		tile.BackgroundColor3 = Color3.fromRGB(246, 183, 209)
		tile.BorderSizePixel = 0
		tile.AutoButtonColor = true
		tile.Text = ""
		tile.ZIndex = 22
		tile.Visible = false
		tile.Parent = categoryPage

		local aspect = Instance.new("UIAspectRatioConstraint")
		aspect.AspectRatio = 1
		aspect.Parent = tile

		local tileCorner = Instance.new("UICorner")
		tileCorner.CornerRadius = UDim.new(0, 9)
		tileCorner.Parent = tile

		local thumbnailAssetId = thumbnailAssetIds[modelName]
		local isWindowThumbnail = modelName == "Wooden Grid Door" or modelName == "Wooden Sliding Glass Window"
		local isWoodWallThumbnail = modelName == "Wooden Tall Wall" or modelName == "Wooden Short Wall"
		local previewClass = if thumbnailAssetId then "ImageLabel"
			elseif isWindowThumbnail or isWoodWallThumbnail then "Frame"
			else "ViewportFrame"
		local preview = Instance.new(previewClass)
		preview.Name = "ObjectPreview"
		preview.Position = UDim2.fromOffset(5, 5)
		preview.Size = UDim2.new(1, -10, 1, -42)
		preview.BackgroundColor3 = Color3.fromRGB(255, 229, 241)
		preview.BorderSizePixel = 0
		preview.ZIndex = 23
		if thumbnailAssetId then
			preview.Image = "rbxassetid://" .. thumbnailAssetId
			preview.ScaleType = Enum.ScaleType.Fit
		elseif preview:IsA("ViewportFrame") then
			preview.Ambient = Color3.fromRGB(210, 210, 210)
			preview.LightColor = Color3.fromRGB(255, 255, 255)
			preview.LightDirection = Vector3.new(-1, -1, -1)
		end
		preview.Parent = tile

		local previewCorner = Instance.new("UICorner")
		previewCorner.CornerRadius = UDim.new(0, 7)
		previewCorner.Parent = preview

		if isWindowThumbnail and not thumbnailAssetId then
			local woodColor = Color3.fromRGB(196, 164, 128)
			local glassColor = if modelName == "Wooden Grid Door"
				then Color3.fromRGB(218, 228, 229)
				else Color3.fromRGB(205, 217, 222)
			preview.BackgroundColor3 = woodColor
			preview.ClipsDescendants = true
			local function addWindowThumbnailBar(name, position, size, color, role)
				local bar = Instance.new("Frame")
				bar.Name = name
				bar.Position = position
				bar.Size = size
				bar.BackgroundColor3 = color
				bar.BorderSizePixel = 0
				bar.ZIndex = 24
				bar.Parent = preview
				if role then
					bar:SetAttribute("ThumbnailColorRole", role)
				end
				return bar
			end
			local glass = addWindowThumbnailBar("WindowThumbnailGlass", UDim2.fromOffset(4, 4), UDim2.new(1, -8, 1, -8), glassColor, "Glass")
			glass.ZIndex = 23
			local gridWindow = modelName == "Wooden Grid Door"
			local verticalPositions = if gridWindow then {0.16, 0.39, 0.61, 0.84} else {0.25, 0.5, 0.75}
			for index, x in ipairs(verticalPositions) do
				local barWidth = if x == 0.5 then 4 else 2
				addWindowThumbnailBar("WindowThumbnailVertical" .. index,
					UDim2.new(x, -barWidth / 2, 0, 4), UDim2.new(0, barWidth, 1, -8), woodColor, "Wood")
			end
			local horizontalPositions = if gridWindow then {0.34, 0.66} else {0.12, 0.88}
			for index, y in ipairs(horizontalPositions) do
				addWindowThumbnailBar("WindowThumbnailHorizontal" .. index,
					UDim2.new(0, 4, y, -1), UDim2.new(1, -8, 0, 2), woodColor, "Wood")
			end
			if not gridWindow then
				for _, x in ipairs({0.47, 0.53}) do
					addWindowThumbnailBar("WindowThumbnailHandle",
						UDim2.new(x, -1, 0.5, -3), UDim2.new(0, 2, 0, 6), Color3.fromRGB(75, 78, 82), nil)
				end
			end
			task.spawn(function()
				local furnitureArea = Workspace:WaitForChild("Furnitures")
				local actualWindow = furnitureArea:WaitForChild(modelName)
				local woodPartName = if gridWindow then "WoodenWindowSideFrame" else "WindowSideFrame"
				local woodPart = actualWindow:FindFirstChild(woodPartName, true)
				local glassPart = actualWindow:FindFirstChild("GlassPane", true)
				for _, descendant in ipairs(preview:GetChildren()) do
					if descendant:IsA("Frame") then
						local role = descendant:GetAttribute("ThumbnailColorRole")
						if role == "Wood" and woodPart and woodPart:IsA("BasePart") then
							descendant.BackgroundColor3 = woodPart.Color
						elseif role == "Glass" and glassPart and glassPart:IsA("BasePart") then
							descendant.BackgroundColor3 = glassPart.Color
						end
					end
				end
			end)
		end
		local itemLabel = Instance.new("TextLabel")
		itemLabel.Name = "ItemName"
		itemLabel.Position = UDim2.new(0, 2, 1, -38)
		itemLabel.Size = UDim2.new(1, -4, 0, 36)
		itemLabel.BackgroundTransparency = 1
		itemLabel.Font = Enum.Font.GothamBold
		itemLabel.Text = displayName
		itemLabel.TextColor3 = Color3.fromRGB(100, 46, 70)
		itemLabel.TextSize = 12
		itemLabel.TextScaled = true
		itemLabel.TextWrapped = true
		itemLabel.ZIndex = 24
		itemLabel.Parent = tile

		local itemLabelTextConstraint = Instance.new("UITextSizeConstraint")
		itemLabelTextConstraint.MinTextSize = 10
		itemLabelTextConstraint.MaxTextSize = 14
		itemLabelTextConstraint.Parent = itemLabel

		if preview:IsA("ViewportFrame") then
			task.spawn(function()
				local worldModel = Instance.new("WorldModel")
				worldModel.Parent = preview
				local isFurnitureObjectThumbnail = isWoodWallThumbnail
					or modelName == "Wooden Grid Door" or modelName == "Wooden Sliding Glass Window"
				local sourceModel
				if isFurnitureObjectThumbnail then
					local furnitureArea = Workspace:WaitForChild("Furnitures")
					sourceModel = furnitureArea:WaitForChild(modelName)
				else
					local previewFolder = ReplicatedStorage:WaitForChild("ShelfPreviewModels")
					sourceModel = previewFolder:WaitForChild(modelName)
				end
				if not sourceModel:IsA("Model") then
					return
				end
				local previewModel
				if isWoodWallThumbnail then
					-- Copy the actual wall geometry and its wood-grain SurfaceGuis into
					-- the viewport so the thumbnail matches the Furniture Area model.
					previewModel = Instance.new("Model")
					local sourceBounds = sourceModel:GetBoundingBox()
					for _, sourcePart in ipairs(sourceModel:GetDescendants()) do
						if sourcePart:IsA("BasePart") then
							local previewPart = Instance.new("Part")
							previewPart.Name = sourcePart.Name
							previewPart.Size = sourcePart.Size
							previewPart.CFrame = CFrame.new(-sourceBounds.Position) * sourcePart.CFrame
							previewPart.Color = sourcePart.Color
							previewPart.Material = sourcePart.Material
							previewPart.Transparency = sourcePart.Transparency
							previewPart.Reflectance = sourcePart.Reflectance
							previewPart.MaterialVariant = sourcePart.MaterialVariant
							previewPart.Anchored = true
							previewPart.Parent = previewModel
							for _, child in ipairs(sourcePart:GetChildren()) do
								if child:IsA("SurfaceGui") and child.Name == "SeamlessWoodGrain" then
									child:Clone().Parent = previewPart
								end
							end
						end
					end
				else
					previewModel = sourceModel:Clone()
					for _, descendant in ipairs(previewModel:GetDescendants()) do
						if descendant:IsA("BillboardGui") or descendant:IsA("SurfaceGui") then
							descendant:Destroy()
						end
					end
				end
				previewModel.Parent = worldModel

				local boundsCFrame, boundsSize = previewModel:GetBoundingBox()
				if not isWoodWallThumbnail then
					previewModel:PivotTo(CFrame.new(-boundsCFrame.Position) * previewModel:GetPivot())
				end

				local camera = Instance.new("Camera")
				camera.FieldOfView = 35
				camera.Parent = preview
				preview.CurrentCamera = camera
				local verticalHalfFov = math.rad(camera.FieldOfView / 2)
				local aspectRatio = math.max(preview.AbsoluteSize.X / math.max(preview.AbsoluteSize.Y, 1), 1)
				local horizontalHalfFov = math.atan(math.tan(verticalHalfFov) * aspectRatio)
				local fitDistance = math.max(
					boundsSize.Y / (2 * math.tan(verticalHalfFov)),
					boundsSize.X / (2 * math.tan(horizontalHalfFov)),
					boundsSize.Z / (2 * math.tan(verticalHalfFov)),
					1
				)
				local distance = fitDistance * 1.2
				if modelName == "Wooden Grid Door" or modelName == "Wooden Sliding Glass Window"
					or modelName == "Wooden Tall Wall" or modelName == "Wooden Short Wall" then
					local frontPart = previewModel:FindFirstChildWhichIsA("BasePart", true)
					local frontDirection = frontPart and frontPart.CFrame.LookVector or Vector3.new(0, 0, -1)
					frontDirection = Vector3.new(frontDirection.X, 0, frontDirection.Z)
					if frontDirection.Magnitude < 0.001 then
						frontDirection = Vector3.new(0, 0, -1)
					else
						frontDirection = frontDirection.Unit
					end
					local cameraOffset = frontDirection * distance
					if (modelName == "Wooden Grid Door" or modelName == "Wooden Sliding Glass Window") and frontPart then
						cameraOffset += frontPart.CFrame.RightVector * distance * 0.28 + Vector3.yAxis * distance * 0.14
					end
					camera.CFrame = CFrame.lookAt(cameraOffset, Vector3.zero)
				else
					camera.CFrame = CFrame.lookAt(Vector3.new(distance * 0.85, distance * 0.3, distance * 0.45), Vector3.zero)
				end
			end)
		end

		return tile
	end

	local singleWoodenShelfTile = createShelfItemTile("Single Wooden Shelf", "Single Wooden Shelf", UDim2.fromOffset(0, 42))
	local doubleWoodenShelfTile = createShelfItemTile("Double Wooden Shelf", "Double Wooden Shelf", UDim2.fromOffset(120, 42))
	local squareWoodenTableTile = createShelfItemTile("Square Wooden Table", "Square Wooden Table", UDim2.fromOffset(0, 42))
	local smallTableTile = createShelfItemTile("Small Table", "Small Table", UDim2.fromOffset(120, 42))
	local woodenChairTile = createShelfItemTile("Wooden Chair", "Wooden Chair", UDim2.fromOffset(0, 162))
	local sittingCushionTile = createShelfItemTile("Sitting Cushion", "Sitting Cushion", UDim2.fromOffset(120, 162))
	local tableLampTile = createShelfItemTile("Table Lamp", "Table Lamp", UDim2.fromOffset(0, 42))
	local ceilingLightTile = createShelfItemTile("Ceiling Light", "Ceiling Light", UDim2.fromOffset(120, 42))
	local lanternTile = createShelfItemTile("Lantern", "Lantern", UDim2.fromOffset(0, 162))
	local woodenTallWallTile = createShelfItemTile("Wooden Tall Wall", "Wooden Tall Wall", UDim2.fromOffset(0, 42))
	local woodenShortWallTile = createShelfItemTile("Wooden Short Wall", "Wooden Short Wall", UDim2.fromOffset(120, 42))
	local tatamiFloorTile = createShelfItemTile("Tatami Floor", "Tatami Floor", UDim2.fromOffset(0, 162))
	local woodenWindowTile = createShelfItemTile("Wooden Grid Door", "Wooden Grid Door", UDim2.fromOffset(0, 42))
	local woodenGlassWindowTile = createShelfItemTile("Wooden Sliding Glass Window", "Wooden Sliding Glass Window", UDim2.fromOffset(120, 42))
	local woodenDoorTile = createShelfItemTile("Wooden Door", "Wooden Door", UDim2.fromOffset(0, 42))

	local objectRowsByCategory = {
		["Electronics"] = {computerItemButton, cashRegisterItemButton},
		["Shelves"] = {singleWoodenShelfTile, doubleWoodenShelfTile},
		["Table"] = {squareWoodenTableTile, smallTableTile},
		["Chairs"] = {woodenChairTile, sittingCushionTile},
		["Lights"] = {tableLampTile, ceilingLightTile, lanternTile},
		["Walls"] = {woodenTallWallTile, woodenShortWallTile},
		["Floor"] = {tatamiFloorTile},
		["Doors"] = {woodenDoorTile},
		["Window"] = {woodenWindowTile, woodenGlassWindowTile},
	}
	local function updateObjectColumnLayout()
		local columnCount = 2
		local gap = 8
		local tileWidth = 112
		for _, tiles in pairs(objectRowsByCategory) do
			for index, tile in ipairs(tiles) do
				local column = (index - 1) % columnCount
				local row = math.floor((index - 1) / columnCount)
				tile.Position = UDim2.fromOffset(column * (tileWidth + gap), 42 + row * (tileWidth + gap))
				tile.Size = UDim2.fromOffset(tileWidth, tileWidth)
			end
		end
	end
	categoryPage:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateObjectColumnLayout)
	task.defer(updateObjectColumnLayout)

	local selectedCategoryButton
	for order, categoryName in ipairs({
		"Electronics",
		"Shelves",
		"Table",
		"Chairs",
		"Lights",
		"Walls",
		"Floor",
		"Doors",
		"Window",
	}) do
		local categoryButton = Instance.new("TextButton")
		categoryButton.Name = categoryName:gsub("[^%w]", "") .. "CategoryButton"
		categoryButton.LayoutOrder = order
		categoryButton.Size = UDim2.new(1, -8, 0, 46)
		categoryButton.BackgroundColor3 = Color3.fromRGB(246, 183, 209)
		categoryButton.BorderSizePixel = 0
		categoryButton.AutoButtonColor = true
		categoryButton.Font = Enum.Font.GothamBold
		categoryButton.Text = categoryName
		categoryButton.TextColor3 = Color3.fromRGB(100, 46, 70)
		categoryButton.TextSize = 17
		categoryButton.ZIndex = 22
		categoryButton.Parent = categoriesList

		local categoryCorner = Instance.new("UICorner")
		categoryCorner.CornerRadius = UDim.new(0, 9)
		categoryCorner.Parent = categoryButton
		addButtonClickSound(categoryButton)

		categoryButton.Activated:Connect(function()
			if selectedCategoryButton then
				selectedCategoryButton.BackgroundColor3 = Color3.fromRGB(246, 183, 209)
				selectedCategoryButton.TextColor3 = Color3.fromRGB(100, 46, 70)
			end
			selectedCategoryButton = categoryButton
			categoryButton.BackgroundColor3 = Color3.fromRGB(217, 89, 145)
			categoryButton.TextColor3 = Color3.fromRGB(255, 255, 255)
			buildModeTitle.Text = categoryName
			categoriesList.Visible = false
			categoryPage.Visible = true
			categoryPage.CanvasPosition = Vector2.zero
			backToCategoriesButton.Visible = true
			computerItemButton.Visible = categoryName == "Electronics"
			cashRegisterItemButton.Visible = categoryName == "Electronics"
			singleWoodenShelfTile.Visible = categoryName == "Shelves"
			doubleWoodenShelfTile.Visible = categoryName == "Shelves"
			squareWoodenTableTile.Visible = categoryName == "Table"
			smallTableTile.Visible = categoryName == "Table"
			woodenChairTile.Visible = categoryName == "Chairs"
			sittingCushionTile.Visible = categoryName == "Chairs"
			tableLampTile.Visible = categoryName == "Lights"
			ceilingLightTile.Visible = categoryName == "Lights"
			lanternTile.Visible = categoryName == "Lights"
			woodenTallWallTile.Visible = categoryName == "Walls"
			woodenShortWallTile.Visible = categoryName == "Walls"
			tatamiFloorTile.Visible = categoryName == "Floor"
			woodenWindowTile.Visible = categoryName == "Window"
			woodenGlassWindowTile.Visible = categoryName == "Window"
			woodenDoorTile.Visible = categoryName == "Doors"
		end)
	end

	backToCategoriesButton.Activated:Connect(function()
		categoryPage.Visible = false
		backToCategoriesButton.Visible = false
		computerItemButton.Visible = false
		cashRegisterItemButton.Visible = false
		singleWoodenShelfTile.Visible = false
		doubleWoodenShelfTile.Visible = false
		squareWoodenTableTile.Visible = false
		smallTableTile.Visible = false
		woodenChairTile.Visible = false
		sittingCushionTile.Visible = false
		tableLampTile.Visible = false
		ceilingLightTile.Visible = false
		lanternTile.Visible = false
		woodenTallWallTile.Visible = false
		woodenShortWallTile.Visible = false
		tatamiFloorTile.Visible = false
		woodenWindowTile.Visible = false
		woodenGlassWindowTile.Visible = false
		woodenDoorTile.Visible = false
		categoriesList.Visible = true
		buildModeTitle.Text = "Build Categories"
	end)

	local activeBuildGridFolder
	local buildGridCellSize = 2

	local function getOwnedPlot()
		local landLayout = Workspace:FindFirstChild("LandLayout")
		if not landLayout then
			return nil
		end
		for _, plot in ipairs(landLayout:GetChildren()) do
			local ownerUserId = tonumber(plot:GetAttribute("OwnerUserId")) or 0
			if ownerUserId == player.UserId then
				return plot
			end
			local authorizedUserIds = plot:GetAttribute("AuthorizedUserIds") or ""
			for userIdText in string.gmatch(authorizedUserIds, "[^,]+") do
				if tonumber(userIdText) == player.UserId then
					return plot
				end
			end
		end
		return nil
	end

	local function isPlayerInsidePlot(plot)
		local character = player.Character
		local rootPart = character and character:FindFirstChild("HumanoidRootPart")
		if not rootPart or not plot then
			return false
		end
		for _, square in ipairs(plot:GetChildren()) do
			local floorPart = square:FindFirstChild("SquareFloor")
			if floorPart and floorPart:IsA("BasePart") then
				local localPosition = floorPart.CFrame:PointToObjectSpace(rootPart.Position)
				if math.abs(localPosition.X) <= floorPart.Size.X / 2
					and math.abs(localPosition.Z) <= floorPart.Size.Z / 2
					and localPosition.Y >= -4
					and localPosition.Y <= 24 then
					return true
				end
			end
		end
		return false
	end

	local function getFurnitureAreaFloor()
		local character = player.Character
		local rootPart = character and character:FindFirstChild("HumanoidRootPart")
		if not rootPart then
			return nil, nil
		end
		for _, areaName in ipairs({"Furnitures", "Book Products Area"}) do
			local area = Workspace:FindFirstChild(areaName)
			local floorPart = area and area:FindFirstChild("GrayFloor")
			if area and floorPart and floorPart:IsA("BasePart") then
				local localPosition = floorPart.CFrame:PointToObjectSpace(rootPart.Position)
				if math.abs(localPosition.X) <= floorPart.Size.X / 2
					and math.abs(localPosition.Z) <= floorPart.Size.Z / 2
					and localPosition.Y >= -4 and localPosition.Y <= 24 then
					return area, floorPart
				end
			end
		end
		return nil, nil
	end

	local function isPlayerInsideFurnitureArea()
		local area = getFurnitureAreaFloor()
		return area ~= nil
	end

	local function clearBuildGrid()
		if activeBuildGridFolder then
			activeBuildGridFolder:Destroy()
			activeBuildGridFolder = nil
		end
		local localGridName = "LocalBuildGrid_" .. player.UserId
		for _, child in ipairs(Workspace:GetChildren()) do
			if child.Name == localGridName then
				child:Destroy()
			end
		end
	end
	clearBuildGrid()

	local function getFloorWallInsets(plot, floorPart)
		local outerThickness = tonumber(plot:GetAttribute("PlotWallThickness")) or 0.6
		local innerThickness = tonumber(plot:GetAttribute("PlotInnerWallThickness")) or 2
		local centerX = tonumber(plot:GetAttribute("PlotCenterX"))
		local centerZ = tonumber(plot:GetAttribute("PlotCenterZ"))
		local halfX, halfZ = floorPart.Size.X / 2, floorPart.Size.Z / 2
		local function findInset(axis, side, defaultInset)
			local normalEdge = axis == "X" and side * halfX or side * halfZ
			local tangentHalf = axis == "X" and halfZ or halfX
			local largestInset = defaultInset
			for _, descendant in ipairs(plot:GetDescendants()) do
				if descendant:IsA("BasePart")
					and (descendant.Name == "PlotWallBarrier" or descendant.Name == "PlotLowWallCourse") then
					local ancestor = descendant.Parent
					local wallWasClaimed = false
					while ancestor and ancestor ~= plot do
						if (tonumber(ancestor:GetAttribute("ClaimedByUserId")) or 0) > 0 then
							wallWasClaimed = true
							break
						end
						ancestor = ancestor.Parent
					end
					if wallWasClaimed then
						continue
					end
					local wallLocal = floorPart.CFrame:PointToObjectSpace(descendant.Position)
					local normalSize = axis == "X" and descendant.Size.X or descendant.Size.Z
					local tangentCenter = axis == "X" and wallLocal.Z or wallLocal.X
					local tangentSize = axis == "X" and descendant.Size.Z or descendant.Size.X
					local normalCenter = axis == "X" and wallLocal.X or wallLocal.Z
					local tangentOverlaps = tangentCenter + tangentSize / 2 > -tangentHalf
						and tangentCenter - tangentSize / 2 < tangentHalf
					if normalSize <= innerThickness + 0.2
						and math.abs(normalCenter - normalEdge) <= normalSize / 2 + 0.15
						and tangentOverlaps then
						local inset = side < 0
							and normalCenter + normalSize / 2 - normalEdge
							or normalEdge - (normalCenter - normalSize / 2)
						largestInset = math.max(largestInset, inset)
					end
				end
			end
			return math.max(0, largestInset)
		end
		local minXIsDivider = centerX and math.abs(floorPart.Position.X - halfX - centerX) < 0.05 or false
		local maxXIsDivider = centerX and math.abs(floorPart.Position.X + halfX - centerX) < 0.05 or false
		local minZIsDivider = centerZ and math.abs(floorPart.Position.Z - halfZ - centerZ) < 0.05 or false
		local maxZIsDivider = centerZ and math.abs(floorPart.Position.Z + halfZ - centerZ) < 0.05 or false
		local minXInset = findInset("X", -1, minXIsDivider and 0 or outerThickness / 2)
		local maxXInset = findInset("X", 1, maxXIsDivider and 0 or outerThickness / 2)
		local minZInset = findInset("Z", -1, minZIsDivider and 0 or outerThickness)
		local maxZInset = findInset("Z", 1, maxZIsDivider and 0 or outerThickness)
		return minXInset, maxXInset, minZInset, maxZInset, minXIsDivider, maxXIsDivider, minZIsDivider, maxZIsDivider
	end

	local function createBuildGrid(plot)
		local spaceProgress = tonumber(plot:GetAttribute("Land1SpaceProgress")) or 0
		local claimedWallCount = 0
		for _, child in ipairs(plot:GetChildren()) do
			if child:IsA("Model") and (tonumber(child:GetAttribute("ClaimedByUserId")) or 0) > 0 then
				claimedWallCount += 1
			end
		end
		if activeBuildGridFolder
			and activeBuildGridFolder:GetAttribute("PlotName") == plot.Name
			and activeBuildGridFolder:GetAttribute("SpaceProgress") == spaceProgress
			and activeBuildGridFolder:GetAttribute("ClaimedWallCount") == claimedWallCount then
			return
		end
		clearBuildGrid()
		local gridFolder = Instance.new("Folder")
		gridFolder.Name = "LocalBuildGrid_" .. player.UserId
		gridFolder:SetAttribute("PlotName", plot.Name)
		gridFolder:SetAttribute("SpaceProgress", spaceProgress)
		gridFolder:SetAttribute("ClaimedWallCount", claimedWallCount)
		gridFolder.Parent = Workspace
		activeBuildGridFolder = gridFolder
		local gridOriginX = (tonumber(plot:GetAttribute("PlotCenterX")) or plot:GetPivot().Position.X) + buildGridCellSize / 2
		local gridOriginZ = tonumber(plot:GetAttribute("PlotCenterZ")) or plot:GetPivot().Position.Z

		local function addGridLine(floorPart, lineSize, localX, localZ)
			local line = Instance.new("Part")
			line.Name = "BuildGridLine"
			line.Anchored = true
			line.CanCollide = false
			line.CanTouch = false
			line.CanQuery = false
			line.Material = Enum.Material.Neon
			line.Color = Color3.fromRGB(238, 255, 250)
			line.Transparency = 0.3
			line.Size = lineSize
			line.CFrame = floorPart.CFrame * CFrame.new(localX, floorPart.Size.Y / 2 + 0.035, localZ)
			line.Parent = gridFolder
		end

		for _, square in ipairs(plot:GetChildren()) do
			local floorPart = square:FindFirstChild("SquareFloor")
			local requiredProgress = ({Square1 = 0, Square2 = 2, Square3 = 1, Square4 = 3})[square.Name]
			if requiredProgress ~= nil and spaceProgress >= requiredProgress
				and floorPart and floorPart:IsA("BasePart") then
				local _, _, _, _, minXIsDivider, maxXIsDivider, minZIsDivider, maxZIsDivider = getFloorWallInsets(plot, floorPart)
				-- Keep the full floor grid beneath walls. Wall geometry hides it, and it
				-- is ready to show as soon as a claimed wall is removed.
				local minX = floorPart.Position.X - floorPart.Size.X / 2
				local maxX = floorPart.Position.X + floorPart.Size.X / 2
				local minZ = floorPart.Position.Z - floorPart.Size.Z / 2
				local maxZ = floorPart.Position.Z + floorPart.Size.Z / 2
				local usableX = floorPart.Size.X
				local usableZ = floorPart.Size.Z
				local lineCenterX = 0
				local lineCenterZ = 0
				-- Close the grid only at outer plot edges. Interior divider edges stay
				-- on the same 2-stud rhythm as the rest of the floor.
				if not minXIsDivider then
					addGridLine(floorPart, Vector3.new(0.035, 0.025, usableZ), -floorPart.Size.X / 2, lineCenterZ)
				end
				if not maxXIsDivider then
					addGridLine(floorPart, Vector3.new(0.035, 0.025, usableZ), floorPart.Size.X / 2, lineCenterZ)
				end
				if not minZIsDivider then
					addGridLine(floorPart, Vector3.new(usableX, 0.025, 0.035), lineCenterX, -floorPart.Size.Z / 2)
				end
				if not maxZIsDivider then
					addGridLine(floorPart, Vector3.new(usableX, 0.025, 0.035), lineCenterX, floorPart.Size.Z / 2)
				elseif maxZIsDivider then
					-- The center seam is a 2-stud grid boundary; draw its visual line
					-- once from the lower row of squares without changing placement snapping.
					local centerLineZ = floorPart.CFrame:PointToObjectSpace(
						Vector3.new(floorPart.Position.X, floorPart.Position.Y, gridOriginZ)
					).Z
					addGridLine(floorPart, Vector3.new(usableX, 0.025, 0.035), lineCenterX, centerLineZ)
				end
				local lineZ = floorPart.Position.Z
				local x = gridOriginX + math.ceil((minX - gridOriginX + 0.001) / buildGridCellSize) * buildGridCellSize
				while x < maxX - 0.001 do
					if x > minX + 0.001 then
						local localPoint = floorPart.CFrame:PointToObjectSpace(Vector3.new(x, floorPart.Position.Y, lineZ))
						addGridLine(floorPart, Vector3.new(0.035, 0.025, usableZ), localPoint.X, lineCenterZ)
					end
					x += buildGridCellSize
				end
				local lineX = floorPart.Position.X
				local z = gridOriginZ + math.ceil((minZ - gridOriginZ + 0.001) / buildGridCellSize) * buildGridCellSize
				while z < maxZ - 0.001 do
					if z > minZ + 0.001 then
						local localPoint = floorPart.CFrame:PointToObjectSpace(Vector3.new(lineX, floorPart.Position.Y, z))
						addGridLine(floorPart, Vector3.new(usableX, 0.025, 0.035), lineCenterX, localPoint.Z)
					end
					z += buildGridCellSize
				end
			end
		end
	end

	local selectedShelfPreview
	local selectedShelfDragHitbox
	local selectedShelfGridCells = {}
	local selectedShelfPlacementData
	local windowPreviewWallPanels = {}
	local isShelfGridVisible
	local isBuildModeOpen = false
	player:SetAttribute("BuildModeOpen", false)
	local buildModeDaylightActive = false
	local function applyBuildModeDaylight()
		Lighting.ClockTime = 12
		Lighting.Brightness = 2.2
		Lighting.Ambient = Color3.fromRGB(137, 113, 132)
		Lighting.OutdoorAmbient = Color3.fromRGB(171, 143, 159)
	end
	local function setBuildModeDaylight(isActive)
		if buildModeDaylightActive == isActive then
			return
		end
		buildModeDaylightActive = isActive
		if isActive then
			RunService:BindToRenderStep("BuildModeDaylight", Enum.RenderPriority.Last.Value, applyBuildModeDaylight)
			applyBuildModeDaylight()
			return
		end
		RunService:UnbindFromRenderStep("BuildModeDaylight")
		local worldClockTime = tonumber(Lighting:GetAttribute("DayNightClockTime")) or Lighting.ClockTime
		Lighting.ClockTime = worldClockTime
		local daylight = math.clamp(math.sin((worldClockTime - 6) * math.pi / 12), 0, 1)
		Lighting.Brightness = 0.55 + daylight * 1.65
		Lighting.Ambient = Color3.fromRGB(65, 55, 79):Lerp(Color3.fromRGB(137, 113, 132), daylight)
		Lighting.OutdoorAmbient = Color3.fromRGB(48, 44, 69):Lerp(Color3.fromRGB(171, 143, 159), daylight)
	end
	local isDraggingSelectedShelf = false
	local isTouchDraggingSelectedShelf = false
	local activeMoveHandleInput
	local isDraggingMoveHandle = false
	local isTouchDraggingMoveHandle = false
	local pendingObjectSelectionTouch
	local objectSelectionTouchStart
	local pendingShelfPositionTouch
	local shelfPositionTouchStart
	local placementFeedbackToken = 0
	local placementInstruction = Instance.new("TextLabel")
	placementInstruction.Name = "PlacementInstruction"
	placementInstruction.AnchorPoint = Vector2.new(0.5, 0)
	placementInstruction.Position = UDim2.new(0.5, 0, 0, 14)
	placementInstruction.Size = UDim2.fromOffset(300, 44)
	placementInstruction.BackgroundColor3 = Color3.fromRGB(240, 113, 170)
	placementInstruction.BackgroundTransparency = 0.05
	placementInstruction.BorderSizePixel = 0
	placementInstruction.Font = Enum.Font.GothamBold
	placementInstruction.Text = ""
	placementInstruction.TextColor3 = Color3.fromRGB(255, 255, 255)
	placementInstruction.TextScaled = true
	placementInstruction.Visible = false
	placementInstruction.ZIndex = 50
	placementInstruction.Parent = screenGui
	local placementInstructionCorner = Instance.new("UICorner")
	placementInstructionCorner.CornerRadius = UDim.new(0, 10)
	placementInstructionCorner.Parent = placementInstruction
	local placementInstructionConstraint = Instance.new("UITextSizeConstraint")
	placementInstructionConstraint.MinTextSize = 13
	placementInstructionConstraint.MaxTextSize = 21
	placementInstructionConstraint.Parent = placementInstruction
	local function showPlacementFeedback(message)
		placementFeedbackToken += 1
		local token = placementFeedbackToken
		placementInstruction.Text = message
		placementInstruction.TextColor3 = Color3.fromRGB(255, 255, 255)
		placementInstruction.Visible = true
		task.delay(3, function()
			if placementFeedbackToken == token and selectedShelfPreview then
				placementInstruction.Visible = false
			end
		end)
	end
	local function getPlacementBoundsSize(itemName, boundsSize)
		if itemName == "Sitting Cushion" then
			return Vector3.new(4, boundsSize.Y, 2)
		elseif itemName == "Checkout Counter" then
			-- One 2-stud row on each side plus the counter's two depth rows.
			return Vector3.new(6, boundsSize.Y, 8)
		elseif itemName == "Wooden Tall Wall" or itemName == "Wooden Short Wall" then
			return Vector3.new(4, boundsSize.Y, 0.1)
		end
		return boundsSize
	end
	local function getPlacementFootprint(itemName, placementRotation, placementBoundsSize)
		if itemName == "Wooden Tall Wall" or itemName == "Wooden Short Wall" then
			local widthAxis = placementRotation.RightVector
			if math.abs(widthAxis.X) >= math.abs(widthAxis.Z) then
				return placementBoundsSize.X, placementBoundsSize.Z
			end
			return placementBoundsSize.Z, placementBoundsSize.X
		end
		local footprintX = math.abs(placementRotation.RightVector.X) * placementBoundsSize.X
			+ math.abs(placementRotation.LookVector.X) * placementBoundsSize.Z
		local footprintZ = math.abs(placementRotation.RightVector.Z) * placementBoundsSize.X
			+ math.abs(placementRotation.LookVector.Z) * placementBoundsSize.Z
		return footprintX, footprintZ
	end
	local function getWallGridAlignments(itemName, placementRotation)
		if itemName ~= "Wooden Tall Wall" and itemName ~= "Wooden Short Wall" then
			return nil, nil
		end
		return 0, 0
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
	local function getTallWallGridEndOffset(itemName, rotationY, boundsRotation)
		if itemName ~= "Wooden Tall Wall" and itemName ~= "Wooden Short Wall" then
			return Vector3.zero
		end
		local widthAxis = (CFrame.Angles(0, rotationY, 0) * boundsRotation).RightVector
		return Vector3.new(widthAxis.X, 0, widthAxis.Z) * 2
	end
	local function isWallBuildItem(itemName)
		return itemName == "Wooden Tall Wall" or itemName == "Wooden Short Wall"
	end
	local function isPositionOnBuildFloor(floorPart, position, allowOuterWallBuildGrid)
		local localPosition = floorPart.CFrame:PointToObjectSpace(position)
		local baseSize = floorPart:GetAttribute("BaseBuildFloorSize")
		local basePosition = floorPart:GetAttribute("BaseBuildFloorPosition")
		if not allowOuterWallBuildGrid and typeof(baseSize) == "Vector3" and typeof(basePosition) == "Vector3" then
			local baseCenter = floorPart.CFrame:PointToObjectSpace(Vector3.new(basePosition.X, floorPart.Position.Y, basePosition.Z))
			return math.abs(localPosition.X - baseCenter.X) <= baseSize.X / 2 + 0.01
				and math.abs(localPosition.Z - baseCenter.Z) <= baseSize.Z / 2 + 0.01
		end
		return math.abs(localPosition.X) <= floorPart.Size.X / 2
			and math.abs(localPosition.Z) <= floorPart.Size.Z / 2
	end
	local function getGroundFloorBounds(groundFloors, fallbackFloor, allowOuterWallBuildGrid)
		local minX, maxX = math.huge, -math.huge
		local minZ, maxZ = math.huge, -math.huge
		for _, groundFloor in ipairs(groundFloors) do
			local baseSize = not allowOuterWallBuildGrid and groundFloor:GetAttribute("BaseBuildFloorSize") or nil
			local basePosition = not allowOuterWallBuildGrid and groundFloor:GetAttribute("BaseBuildFloorPosition") or nil
			local sizeX = if typeof(baseSize) == "Vector3" and typeof(basePosition) == "Vector3" then baseSize.X else groundFloor.Size.X
			local sizeZ = if typeof(baseSize) == "Vector3" and typeof(basePosition) == "Vector3" then baseSize.Z else groundFloor.Size.Z
			local center = if typeof(basePosition) == "Vector3"
				then groundFloor.CFrame:PointToObjectSpace(Vector3.new(basePosition.X, groundFloor.Position.Y, basePosition.Z))
				else Vector3.zero
			for _, xSign in ipairs({-1, 1}) do
				for _, zSign in ipairs({-1, 1}) do
					local corner = groundFloor.CFrame:PointToWorldSpace(Vector3.new(
						center.X + xSign * sizeX / 2,
						0,
						center.Z + zSign * sizeZ / 2
					))
					minX = math.min(minX, corner.X)
					maxX = math.max(maxX, corner.X)
					minZ = math.min(minZ, corner.Z)
					maxZ = math.max(maxZ, corner.Z)
				end
			end
		end
		if minX == math.huge and fallbackFloor then
			minX = fallbackFloor.Position.X - fallbackFloor.Size.X / 2
			maxX = fallbackFloor.Position.X + fallbackFloor.Size.X / 2
			minZ = fallbackFloor.Position.Z - fallbackFloor.Size.Z / 2
			maxZ = fallbackFloor.Position.Z + fallbackFloor.Size.Z / 2
		end
		return minX, maxX, minZ, maxZ
	end
	local buildTableNames = {
		["Computer Table"] = true,
		["Checkout Counter"] = true,
		["Small Table"] = true,
		["Square Wooden Table"] = true,
		["Single Wooden Shelf"] = true,
		["Double Wooden Shelf"] = true,
	}
	local function getBuildTabletops(placementArea)
		local tableModels = {}
		if placementArea.Name == "Furnitures" then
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
	local shelfControls = Instance.new("Frame")
	shelfControls.Name = "SingleShelfPlacementControls"
	shelfControls.AnchorPoint = Vector2.new(0.5, 1)
	shelfControls.Position = UDim2.new(0.5, 0, 1, -24)
	shelfControls.Size = UDim2.fromOffset(280, 106)
	shelfControls.BackgroundColor3 = Color3.fromRGB(255, 229, 241)
	shelfControls.BorderSizePixel = 0
	shelfControls.Visible = false
	shelfControls.ZIndex = 40
	shelfControls.Parent = screenGui
	local shelfControlsCorner = Instance.new("UICorner")
	shelfControlsCorner.CornerRadius = UDim.new(0, 10)
	shelfControlsCorner.Parent = shelfControls
	local shelfControlsStroke = Instance.new("UIStroke")
	shelfControlsStroke.Color = Color3.fromRGB(235, 106, 164)
	shelfControlsStroke.Thickness = 2
	shelfControlsStroke.Parent = shelfControls

	local function makeShelfControl(name, label, x, width, color)
		local button = Instance.new("TextButton")
		button.Name = name
		button.Position = UDim2.fromOffset(x, 56)
		button.Size = UDim2.fromOffset(width, 42)
		button.BackgroundColor3 = color
		button.BorderSizePixel = 0
		button.Font = Enum.Font.GothamBold
		button.Text = label
		button.TextColor3 = Color3.new(1, 1, 1)
		button.TextSize = 16
		button.ZIndex = 41
		button.Parent = shelfControls
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 8)
		corner.Parent = button
		addButtonClickSound(button)
		return button
	end

	local rotateShelfButton = makeShelfControl("RotateShelfButton", "Rotate", 8, 68, Color3.fromRGB(217, 89, 145))
	local placeShelfButton = makeShelfControl("PlaceShelfButton", "Place", 84, 88, Color3.fromRGB(69, 165, 103))
	local deleteShelfButton = makeShelfControl("DeleteShelfButton", "", 180, 42, Color3.fromRGB(205, 70, 95))
	deleteShelfButton.Visible = false
	local objectColorPalette = {
		Color3.fromRGB(222, 200, 166), -- Beige
		Color3.fromRGB(92, 57, 38), -- Dark Brown
		Color3.fromRGB(78, 78, 82), -- Dark Grey
		Color3.fromRGB(150, 65, 42), -- Dark Red Orange
		Color3.fromRGB(168, 115, 73), -- Brown
	}
	local objectColorTints = {
		Color3.new(1, 1, 1), -- Preserve each object's default beige finish.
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
	local function shouldColorObjectPart(itemName, part)
		if itemName == "Sitting Cushion" then
			return false
		end
		return not woodOnlyColorItems[itemName] or part.Material == Enum.Material.Wood
	end
	local selectedObjectColorIndex = 1
	local objectColorButtons = {}
	local objectColorSelector = Instance.new("Frame")
	objectColorSelector.Name = "ObjectColorSelector"
	objectColorSelector.Position = UDim2.fromOffset(8, 8)
	objectColorSelector.Size = UDim2.fromOffset(264, 40)
	objectColorSelector.BackgroundTransparency = 1
	objectColorSelector.ZIndex = 41
	objectColorSelector.Parent = shelfControls
	local colorSelectorTitle = Instance.new("TextLabel")
	colorSelectorTitle.Name = "ColorLabel"
	colorSelectorTitle.Size = UDim2.fromOffset(58, 40)
	colorSelectorTitle.BackgroundTransparency = 1
	colorSelectorTitle.Font = Enum.Font.GothamBold
	colorSelectorTitle.Text = "Color"
	colorSelectorTitle.TextColor3 = Color3.fromRGB(123, 43, 79)
	colorSelectorTitle.TextSize = 14
	colorSelectorTitle.TextXAlignment = Enum.TextXAlignment.Left
	colorSelectorTitle.ZIndex = 42
	colorSelectorTitle.Parent = objectColorSelector
	local function refreshObjectColorSelection()
		for index, button in ipairs(objectColorButtons) do
			local stroke = button:FindFirstChildOfClass("UIStroke")
			if stroke then
				stroke.Thickness = if index == selectedObjectColorIndex then 3 else 1
				stroke.Color = if index == selectedObjectColorIndex
					then Color3.fromRGB(123, 43, 79) else Color3.fromRGB(255, 255, 255)
			end
		end
	end
	for index = 1, #objectColorPalette do
		local colorButton = Instance.new("TextButton")
		colorButton.Name = "ColorOption" .. tostring(index)
		colorButton.Position = UDim2.fromOffset(64 + (index - 1) * 39, 5)
		colorButton.Size = UDim2.fromOffset(32, 30)
		colorButton.BackgroundColor3 = objectColorPalette[index]
		colorButton.BorderSizePixel = 0
		colorButton.Text = ""
		colorButton.ZIndex = 42
		colorButton.Parent = objectColorSelector
		local colorCorner = Instance.new("UICorner")
		colorCorner.CornerRadius = UDim.new(0, 7)
		colorCorner.Parent = colorButton
		local colorStroke = Instance.new("UIStroke")
		colorStroke.Thickness = 1
		colorStroke.Color = Color3.fromRGB(255, 255, 255)
		colorStroke.Parent = colorButton
		table.insert(objectColorButtons, colorButton)
		colorButton.Activated:Connect(function()
			selectedObjectColorIndex = index
			refreshObjectColorSelection()
			local data = selectedShelfPlacementData
			if data then
				data.ColorIndex = index
				for part, originalColor in pairs(data.PreviewOriginalColors or {}) do
					if part.Parent and shouldColorObjectPart(data.ItemName, part) then
						local tint = objectColorTints[index]
						part.Color = Color3.new(
							originalColor.R * tint.R,
							originalColor.G * tint.G,
							originalColor.B * tint.B
						)
					end
				end
			end
		end)
	end
	refreshObjectColorSelection()
	local deleteIcon = Instance.new("Frame")
	deleteIcon.Name = "TrashIcon"
	deleteIcon.AnchorPoint = Vector2.new(0.5, 0.5)
	deleteIcon.Position = UDim2.fromScale(0.5, 0.5)
	deleteIcon.Size = UDim2.fromOffset(24, 26)
	deleteIcon.BackgroundTransparency = 1
	deleteIcon.ZIndex = deleteShelfButton.ZIndex + 1
	deleteIcon.Parent = deleteShelfButton
	local deleteIconColor = Color3.fromRGB(255, 255, 255)
	local function makeTrashPart(name, position, size, color)
		local part = Instance.new("Frame")
		part.Name = name
		part.Position = position
		part.Size = size
		part.BackgroundColor3 = color or deleteIconColor
		part.BorderSizePixel = 0
		part.ZIndex = deleteIcon.ZIndex
		part.Parent = deleteIcon
		return part
	end
	local deleteBinBody = makeTrashPart("Bin", UDim2.fromOffset(4, 9), UDim2.fromOffset(16, 16))
	local deleteBinCorner = Instance.new("UICorner")
	deleteBinCorner.CornerRadius = UDim.new(0, 4)
	deleteBinCorner.Parent = deleteBinBody
	makeTrashPart("Lid", UDim2.fromOffset(2, 6), UDim2.fromOffset(20, 3))
	makeTrashPart("Handle", UDim2.fromOffset(8, 2), UDim2.fromOffset(8, 3))
	for index = 0, 4 do
		makeTrashPart("BinRib" .. tostring(index + 1), UDim2.fromOffset(6 + index * 3, 12), UDim2.fromOffset(1, 10), Color3.fromRGB(205, 70, 95))
	end
	local deleteConfirmOverlay = Instance.new("Frame")
	deleteConfirmOverlay.Name = "DeleteConfirmOverlay"
	deleteConfirmOverlay.Size = UDim2.fromScale(1, 1)
	deleteConfirmOverlay.BackgroundColor3 = Color3.fromRGB(25, 18, 24)
	deleteConfirmOverlay.BackgroundTransparency = 0.45
	deleteConfirmOverlay.BorderSizePixel = 0
	deleteConfirmOverlay.Active = true
	deleteConfirmOverlay:SetAttribute("IgnoreResolutionScale", true)
	deleteConfirmOverlay.Visible = false
	deleteConfirmOverlay.ZIndex = 70
	deleteConfirmOverlay.Parent = screenGui
	local deleteConfirmPanel = Instance.new("Frame")
	deleteConfirmPanel.Name = "DeleteConfirmPanel"
	deleteConfirmPanel.AnchorPoint = Vector2.new(0.5, 0.5)
	deleteConfirmPanel.Position = UDim2.fromScale(0.5, 0.5)
	deleteConfirmPanel.Size = UDim2.new(0.9, 0, 0, 176)
	deleteConfirmPanel.BackgroundColor3 = Color3.fromRGB(255, 229, 241)
	deleteConfirmPanel.BorderSizePixel = 0
	deleteConfirmPanel.ZIndex = 71
	deleteConfirmPanel.Parent = deleteConfirmOverlay
	local deleteConfirmSize = Instance.new("UISizeConstraint")
	deleteConfirmSize.MinSize = Vector2.new(280, 176)
	deleteConfirmSize.MaxSize = Vector2.new(380, 176)
	deleteConfirmSize.Parent = deleteConfirmPanel
	local deleteConfirmCorner = Instance.new("UICorner")
	deleteConfirmCorner.CornerRadius = UDim.new(0, 12)
	deleteConfirmCorner.Parent = deleteConfirmPanel
	local deleteConfirmStroke = Instance.new("UIStroke")
	deleteConfirmStroke.Color = Color3.fromRGB(235, 106, 164)
	deleteConfirmStroke.Thickness = 2
	deleteConfirmStroke.Parent = deleteConfirmPanel
	local deleteConfirmText = Instance.new("TextLabel")
	deleteConfirmText.Name = "Prompt"
	deleteConfirmText.BackgroundTransparency = 1
	deleteConfirmText.Position = UDim2.fromOffset(18, 18)
	deleteConfirmText.Size = UDim2.new(1, -36, 0, 72)
	deleteConfirmText.Font = Enum.Font.GothamBold
	deleteConfirmText.Text = "Are you sure you want to delete this object?"
	deleteConfirmText.TextColor3 = Color3.fromRGB(123, 43, 79)
	deleteConfirmText.TextSize = 20
	deleteConfirmText.TextWrapped = true
	deleteConfirmText.ZIndex = 72
	deleteConfirmText.Parent = deleteConfirmPanel
	local deleteConfirmNoButton = Instance.new("TextButton")
	deleteConfirmNoButton.Name = "NoButton"
	deleteConfirmNoButton.Position = UDim2.new(0, 18, 1, -58)
	deleteConfirmNoButton.Size = UDim2.new(0.5, -24, 0, 40)
	deleteConfirmNoButton.BackgroundColor3 = Color3.fromRGB(217, 89, 145)
	deleteConfirmNoButton.BorderSizePixel = 0
	deleteConfirmNoButton.Font = Enum.Font.GothamBold
	deleteConfirmNoButton.Text = "No"
	deleteConfirmNoButton.TextColor3 = Color3.new(1, 1, 1)
	deleteConfirmNoButton.TextSize = 16
	deleteConfirmNoButton.ZIndex = 72
	deleteConfirmNoButton.Parent = deleteConfirmPanel
	local deleteConfirmYesButton = Instance.new("TextButton")
	deleteConfirmYesButton.Name = "YesButton"
	deleteConfirmYesButton.Position = UDim2.new(0.5, 6, 1, -58)
	deleteConfirmYesButton.Size = UDim2.new(0.5, -24, 0, 40)
	deleteConfirmYesButton.BackgroundColor3 = Color3.fromRGB(205, 70, 95)
	deleteConfirmYesButton.BorderSizePixel = 0
	deleteConfirmYesButton.Font = Enum.Font.GothamBold
	deleteConfirmYesButton.Text = "Yes"
	deleteConfirmYesButton.TextColor3 = Color3.new(1, 1, 1)
	deleteConfirmYesButton.TextSize = 16
	deleteConfirmYesButton.ZIndex = 72
	deleteConfirmYesButton.Parent = deleteConfirmPanel
	for _, confirmButton in ipairs({deleteConfirmNoButton, deleteConfirmYesButton}) do
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 8)
		corner.Parent = confirmButton
		addButtonClickSound(confirmButton)
	end
	local cancelShelfButton = makeShelfControl("CancelShelfButton", "X", 230, 42, Color3.fromRGB(205, 70, 95))

	local function makeShelfArrow(name, text)
		local button = Instance.new("TextButton")
		button.Name = name
		button.AnchorPoint = Vector2.new(0.5, 0.5)
		button.Size = UDim2.fromOffset(38, 38)
		button.BackgroundColor3 = Color3.fromRGB(217, 89, 145)
		button.BackgroundTransparency = 0.04
		button.BorderSizePixel = 0
		button.Font = Enum.Font.GothamBold
		button.Text = text
		button.TextColor3 = Color3.new(1, 1, 1)
		button.TextSize = 23
		button.Visible = false
		button.ZIndex = 60
		button.Parent = screenGui
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(1, 0)
		corner.Parent = button
		local stroke = Instance.new("UIStroke")
		stroke.Color = Color3.fromRGB(255, 220, 237)
		stroke.Thickness = 1.5
		stroke.Parent = button
		addButtonClickSound(button)
		return button
	end

	local shelfMoveUpButton = makeShelfArrow("ShelfMoveUpButton", "↑")
	local shelfMoveDownButton = makeShelfArrow("ShelfMoveDownButton", "↓")
	local shelfMoveLeftButton = makeShelfArrow("ShelfMoveLeftButton", "←")
	local shelfMoveRightButton = makeShelfArrow("ShelfMoveRightButton", "→")
	local moveObjectHandle = Instance.new("TextButton")
	moveObjectHandle.Name = "MoveObjectCenterHandle"
	moveObjectHandle.AnchorPoint = Vector2.new(0.5, 0.5)
	moveObjectHandle.Size = UDim2.fromOffset(46, 46)
	moveObjectHandle.BackgroundColor3 = Color3.fromRGB(255, 181, 216)
	moveObjectHandle.BackgroundTransparency = 0.08
	moveObjectHandle.BorderSizePixel = 0
	moveObjectHandle.AutoButtonColor = true
	moveObjectHandle.Font = Enum.Font.GothamBold
	moveObjectHandle.Text = "↔"
	moveObjectHandle.TextColor3 = Color3.fromRGB(115, 44, 77)
	moveObjectHandle.TextSize = 24
	moveObjectHandle.Visible = false
	moveObjectHandle.Active = true
	moveObjectHandle.ZIndex = 61
	moveObjectHandle.Parent = screenGui
	local moveObjectHandleCorner = Instance.new("UICorner")
	moveObjectHandleCorner.CornerRadius = UDim.new(1, 0)
	moveObjectHandleCorner.Parent = moveObjectHandle
	local moveObjectHandleStroke = Instance.new("UIStroke")
	moveObjectHandleStroke.Color = Color3.fromRGB(255, 235, 246)
	moveObjectHandleStroke.Thickness = 2
	moveObjectHandleStroke.Parent = moveObjectHandle

	local appliedTabletopGridVisibility
	local function setPreviewWallPanelState(wall, isOpen, forDoor)
		local panelNames = if forDoor
			then {"DoorOpeningLowerPanel", "WindowOpeningPanel", "DoorOpeningUpperPanel"}
			else {"WindowOpeningPanel"}
		for _, panelName in ipairs(panelNames) do
			local panel = wall and wall:FindFirstChild(panelName, true)
			if panel and panel:IsA("BasePart") then
				if not windowPreviewWallPanels[panel] then
					local surfaceGuiStates = {}
					for _, descendant in ipairs(panel:GetDescendants()) do
						if descendant:IsA("SurfaceGui") then
							surfaceGuiStates[descendant] = descendant.Enabled
						end
					end
					windowPreviewWallPanels[panel] = {
						Transparency = panel.Transparency,
						LocalTransparencyModifier = panel.LocalTransparencyModifier,
						CanCollide = panel.CanCollide,
						CanTouch = panel.CanTouch,
						CanQuery = panel.CanQuery,
						SurfaceGuis = surfaceGuiStates,
					}
				end
				panel.Transparency = if isOpen then 1 else 0
				panel.LocalTransparencyModifier = 0
				panel.CanCollide = not isOpen
				panel.CanTouch = not isOpen
				panel.CanQuery = not isOpen
				for _, descendant in ipairs(panel:GetDescendants()) do
					if descendant:IsA("SurfaceGui") then
						descendant.Enabled = not isOpen
					end
				end
			end
		end
	end
	local function restorePreviewWallPanels(placedSuccessfully)
		local data = selectedShelfPlacementData
		for panel, savedState in pairs(windowPreviewWallPanels) do
			if panel.Parent then
				local isDoorOpeningPanel = false
				if placedSuccessfully and data and data.ItemName == "Wooden Door" then
					for _, wall in ipairs(data.BoundDoorWalls or {}) do
						if panel.Parent == wall and (panel.Name == "DoorOpeningLowerPanel"
							or panel.Name == "WindowOpeningPanel" or panel.Name == "DoorOpeningUpperPanel") then
							isDoorOpeningPanel = true
							break
						end
					end
				end
				local isOpen = placedSuccessfully and data ~= nil and (
					(data.ItemName ~= "Wooden Door" and data.BoundTallWall ~= nil
						and panel == data.BoundTallWall:FindFirstChild("WindowOpeningPanel", true))
					or isDoorOpeningPanel
				)
				if placedSuccessfully then
					panel.Transparency = if isOpen then 1 else 0
					panel.LocalTransparencyModifier = 0
					panel.CanCollide = not isOpen
					panel.CanTouch = not isOpen
					panel.CanQuery = not isOpen
					for _, descendant in ipairs(panel:GetDescendants()) do
						if descendant:IsA("SurfaceGui") then
							descendant.Enabled = not isOpen
						end
					end
				else
					panel.Transparency = savedState.Transparency
					panel.LocalTransparencyModifier = savedState.LocalTransparencyModifier
					panel.CanCollide = savedState.CanCollide
					panel.CanTouch = savedState.CanTouch
					panel.CanQuery = savedState.CanQuery
					for surfaceGui, enabled in pairs(savedState.SurfaceGuis) do
						if surfaceGui.Parent then
							surfaceGui.Enabled = enabled
						end
					end
				end
			end
		end
		table.clear(windowPreviewWallPanels)
	end
	local function updateCategoryPanelVisibility()
		local canShowCategoryUi = isBuildModeOpen and selectedShelfPreview == nil
		buildModePanel.Visible = canShowCategoryUi and not isCategoryPanelHidden
		toggleCategoryVisibilityButton.Visible = canShowCategoryUi and categoryPage.Visible
		toggleCategoryVisibilityButton.Text = if isCategoryPanelHidden then "▸" else "◂"
		ProximityPromptService.Enabled = proximityPromptsWereEnabled and not isBuildModeOpen
		if appliedTabletopGridVisibility ~= isBuildModeOpen then
			for _, descendant in ipairs(Workspace:GetDescendants()) do
			if descendant:IsA("SurfaceGui")
				and (descendant.Name == "TabletopBuildGrid" or descendant.Name == "TatamiFloorBuildGrid") then
					descendant.Enabled = isBuildModeOpen
				end
			end
			appliedTabletopGridVisibility = isBuildModeOpen
		end
	end
	categoryPage:GetPropertyChangedSignal("Visible"):Connect(updateCategoryPanelVisibility)

	Workspace.DescendantAdded:Connect(function(descendant)
		if descendant:IsA("BasePart") and descendant:GetAttribute("IsCartonGridVisual") == true then
			descendant.Transparency = isBuildModeOpen and isPlayerInsideFurnitureArea() and 0.15 or 1
			descendant.LocalTransparencyModifier = 0
		elseif descendant:IsA("SurfaceGui")
			and (descendant.Name == "TabletopBuildGrid" or descendant.Name == "TatamiFloorBuildGrid") then
			descendant.Enabled = isBuildModeOpen
		elseif descendant:IsA("BasePart") and string.match(descendant.Name, "^BookFrontRow") then
			task.defer(function()
				if descendant.Parent and isShelfGridVisible then
					descendant.LocalTransparencyModifier = isShelfGridVisible(descendant) and 0 or 1
				end
			end)
		end
	end)
	updateCategoryPanelVisibility()

	local function clearSelectedShelfPreview(placedSuccessfully)
		placementFeedbackToken += 1
		placementInstruction.Visible = false
		isDraggingSelectedShelf = false
		isTouchDraggingSelectedShelf = false
		isDraggingMoveHandle = false
		isTouchDraggingMoveHandle = false
		activeMoveHandleInput = nil
		local data = selectedShelfPlacementData
		restorePreviewWallPanels(placedSuccessfully == true)
		if data and data.HiddenOriginalParts then
			for part, transparency in pairs(data.HiddenOriginalParts) do
				if part.Parent then
					part.LocalTransparencyModifier = transparency
				end
			end
		end
		if selectedShelfPreview then
			selectedShelfPreview:Destroy()
			selectedShelfPreview = nil
		end
		if selectedShelfDragHitbox then
			selectedShelfDragHitbox:Destroy()
			selectedShelfDragHitbox = nil
		end
		for _, cell in ipairs(selectedShelfGridCells) do
			cell:Destroy()
		end
		table.clear(selectedShelfGridCells)
		selectedShelfPlacementData = nil
		shelfControls.Visible = false
		deleteShelfButton.Visible = false
		deleteConfirmOverlay.Visible = false
		shelfMoveUpButton.Visible = false
		shelfMoveDownButton.Visible = false
		shelfMoveLeftButton.Visible = false
		shelfMoveRightButton.Visible = false
		moveObjectHandle.Visible = false
		updateCategoryPanelVisibility()
	end

	isShelfGridVisible = function(gridPart)
		if not isBuildModeOpen then
			return false
		end
		if selectedShelfPreview and gridPart:IsDescendantOf(selectedShelfPreview) then
			return true
		end
		if isPlayerInsideFurnitureArea() then
			for _, areaName in ipairs({"Furnitures", "Book Products Area"}) do
				local area = Workspace:FindFirstChild(areaName)
				if area and gridPart:IsDescendantOf(area) then
					return true
				end
			end
			return false
		end
		local plot = getOwnedPlot()
		return plot ~= nil and isPlayerInsidePlot(plot) and gridPart:IsDescendantOf(plot)
	end
	local function updateShelfGridVisibility()
		for _, descendant in ipairs(Workspace:GetDescendants()) do
			if descendant:IsA("BasePart") and string.match(descendant.Name, "^BookFrontRow") then
				descendant.LocalTransparencyModifier = isShelfGridVisible(descendant) and 0 or 1
			end
		end
	end
	updateShelfGridVisibility()

	local updateShelfArrowPositions
	local function refreshSelectedShelfPreviewCore()
		local data = selectedShelfPlacementData
		if not selectedShelfPreview or not data then
			return
		end
		local centerCFrame = CFrame.new(data.BoundsCenter) * CFrame.Angles(0, data.RotationY, 0)
		local targetBoundsCFrame = centerCFrame * data.SourceBoundsRotation
		selectedShelfPreview:PivotTo(targetBoundsCFrame * data.BoundsRelativeToPivot:Inverse())
		if data.ItemName == "Sitting Cushion" then
			local lowestPartY = math.huge
			for _, descendant in ipairs(selectedShelfPreview:GetDescendants()) do
				if descendant:IsA("BasePart") and not descendant:IsA("Seat")
					and descendant.Name ~= "SittingCushionPlacementFootprint" then
					local halfSize = descendant.Size / 2
					local verticalExtent = math.abs(descendant.CFrame.RightVector.Y) * halfSize.X
						+ math.abs(descendant.CFrame.UpVector.Y) * halfSize.Y
						+ math.abs(descendant.CFrame.LookVector.Y) * halfSize.Z
					lowestPartY = math.min(lowestPartY, descendant.Position.Y - verticalExtent)
				end
			end
			if lowestPartY < math.huge then
				local floorTopY = data.FloorPart.Position.Y + data.FloorPart.Size.Y / 2
				local floorAdjustment = floorTopY - lowestPartY
				if math.abs(floorAdjustment) > 0.001 then
					local correction = Vector3.new(0, floorAdjustment, 0)
					selectedShelfPreview:PivotTo(selectedShelfPreview:GetPivot() + correction)
					targetBoundsCFrame += correction
					data.BoundsCenter += correction
				end
			end
		end
		if not selectedShelfDragHitbox then
			selectedShelfDragHitbox = Instance.new("Part")
			selectedShelfDragHitbox.Name = "SingleShelfDragHitbox"
			selectedShelfDragHitbox.Anchored = true
			selectedShelfDragHitbox.Transparency = 1
			selectedShelfDragHitbox.CanCollide = false
			selectedShelfDragHitbox.CanTouch = false
			selectedShelfDragHitbox.CanQuery = true
			selectedShelfDragHitbox.Parent = Workspace
		end
		local placementBoundsSize = getPlacementBoundsSize(data.ItemName, data.BoundsSize)
		selectedShelfDragHitbox.Size = placementBoundsSize
		local placementCheckCFrame = targetBoundsCFrame
		selectedShelfDragHitbox.CFrame = placementCheckCFrame

		local footprintX, footprintZ = getPlacementFootprint(data.ItemName, targetBoundsCFrame, placementBoundsSize)
		local overlapParams = OverlapParams.new()
		overlapParams.FilterType = Enum.RaycastFilterType.Include
		local overlapArea = data.PlacementArea
		if overlapArea and overlapArea.Name == "Furnitures" then
			-- Furniture area display models are examples, not placement obstructions.
			overlapArea = overlapArea:FindFirstChild("PlacedFurniture")
		end
		overlapParams.FilterDescendantsInstances = if overlapArea then {overlapArea} else {}
		overlapParams.RespectCanCollide = false
		local overlapSize = Vector3.new(
			math.max(0.01, placementBoundsSize.X - 0.04),
			math.max(0.01, data.BoundsSize.Y - 0.04),
			math.max(0.01, placementBoundsSize.Z - 0.04)
		)
		local isSafePlacement = true
		local isWallItem = data.ItemName == "Wooden Tall Wall" or data.ItemName == "Wooden Short Wall"
		if isWallItem and data.PlacementArea then
			local placedFurniture = data.PlacementArea:FindFirstChild("PlacedFurniture")
			if placedFurniture then
				local targetBaseY = data.BoundsCenter.Y - data.BoundsSize.Y / 2
				for _, candidate in ipairs(placedFurniture:GetChildren()) do
					local isWall = candidate:IsA("Model")
						and (candidate.Name == "Wooden Tall Wall" or candidate.Name == "Wooden Short Wall")
					if isWall and candidate ~= data.MovingModel then
						local candidateCFrame, candidateSize = candidate:GetBoundingBox()
						local candidateBaseY = candidateCFrame.Position.Y - candidateSize.Y / 2
						local samePosition = (Vector2.new(candidateCFrame.Position.X, candidateCFrame.Position.Z)
							- Vector2.new(data.BoundsCenter.X, data.BoundsCenter.Z)).Magnitude <= 0.1
							and math.abs(candidateBaseY - targetBaseY) <= 0.1
						if samePosition then
							isSafePlacement = false
							break
						end
					end
				end
			end
		end
		local coverageSurfaces = if data.SupportTableTop then {data.SupportTableTop} else data.GroundFloors or data.Floors
		for _, corner in ipairs({
			Vector2.new(-footprintX / 2, -footprintZ / 2),
			Vector2.new(-footprintX / 2, footprintZ / 2),
			Vector2.new(footprintX / 2, -footprintZ / 2),
			Vector2.new(footprintX / 2, footprintZ / 2),
		}) do
			local cornerPosition = Vector3.new(data.BoundsCenter.X + corner.X, data.BoundsCenter.Y, data.BoundsCenter.Z + corner.Y)
			local covered = false
			for _, floorPart in ipairs(coverageSurfaces) do
				if isPositionOnBuildFloor(floorPart, cornerPosition, isWallBuildItem(data.ItemName)) then
					covered = true
					break
				end
			end
			if not covered then
				isSafePlacement = false
				break
			end
		end
		-- Floor coverings can sit underneath furniture, so only enforce object
		-- overlap rules for other build items.
		local allowsObjectOverlap = data.ItemName == "Tatami Floor"
			or data.ItemName == "Wooden Grid Door" or data.ItemName == "Wooden Sliding Glass Window"
			or isWallItem
		if overlapArea and not allowsObjectOverlap and isSafePlacement then
			for _, part in ipairs(Workspace:GetPartBoundsInBox(placementCheckCFrame, overlapSize, overlapParams)) do
				local partOfSmallTable = data.ItemName == "Sitting Cushion" and part:FindFirstAncestor("Small Table") ~= nil
				local partOfSittingCushion = data.ItemName == "Small Table" and part:FindFirstAncestor("Sitting Cushion") ~= nil
				local partOfChairTablePair = (data.ItemName == "Square Wooden Table" and part:FindFirstAncestor("Wooden Chair") ~= nil)
					or (data.ItemName == "Wooden Chair" and part:FindFirstAncestor("Square Wooden Table") ~= nil)
				local isWoodWallPlacement = data.ItemName == "Wooden Tall Wall" or data.ItemName == "Wooden Short Wall"
				local partOfWoodWall = part:FindFirstAncestor("Wooden Tall Wall") ~= nil
					or part:FindFirstAncestor("Wooden Short Wall") ~= nil
				local partOfBoundDoorWall = false
				if data.ItemName == "Wooden Door" then
					for _, wall in ipairs(data.BoundDoorWalls or {}) do
						if part:IsDescendantOf(wall) then
							partOfBoundDoorWall = true
							break
						end
					end
				end
				local partOfWindow = part:FindFirstAncestor("Wooden Grid Door") ~= nil
					or part:FindFirstAncestor("Wooden Sliding Glass Window") ~= nil
				local partOfDoor = data.ItemName == "Wooden Door"
					and part:FindFirstAncestor("Wooden Door") ~= nil
				local partOfTatamiFloor = part:FindFirstAncestor("Tatami Floor") ~= nil
				local isPlotBoundaryPart = data.PlacementArea ~= nil
					and data.PlacementArea.Name ~= "Furnitures"
					and data.PlacementArea.Name ~= "Book Products Area"
					and part:IsDescendantOf(data.PlacementArea)
					and (part.Name == "PlotWallBarrier" or part.Name == "PlotLowWallCourse"
						or part.Name == "PlotLowWallJoint" or part.Name == "PlotWallJoint"
						or part.Name == "PlotGateBarrier")
				local plotBoundaryOverlapAllowed = isPlotBoundaryPart and isWallItem
				local wallOverlapAllowed = partOfWoodWall and data.ItemName ~= "Checkout Counter"
				local partOfMovingModel = data.MovingModel ~= nil and part:IsDescendantOf(data.MovingModel)
				if not partOfMovingModel and not partOfSmallTable and not partOfSittingCushion and not partOfChairTablePair and not wallOverlapAllowed and not partOfBoundDoorWall and not partOfWindow and not partOfDoor and not partOfTatamiFloor and not plotBoundaryOverlapAllowed
					and part.Name ~= "GrayFloor" and part.Name ~= "SquareFloor"
					and part.Name ~= "BuildGridLine" and part.Name ~= "FurnitureGridLine" then
					isSafePlacement = false
					break
				end
			end
		end

		local cellSize = 2
		local columns, rows
		if data.ItemName == "Checkout Counter" then
			columns = math.max(1, math.ceil(footprintX / cellSize - 0.001))
			rows = math.max(1, math.ceil(footprintZ / cellSize - 0.001))
		elseif data.ItemName == "Sitting Cushion" then
			-- Rotate the two-cell footprint with the cushion.
			local quarterTurned = math.abs(math.sin(data.RotationY)) > 0.5
			columns, rows = if quarterTurned then 1 else 2, if quarterTurned then 2 else 1
		elseif data.ItemName == "Wooden Tall Wall" or data.ItemName == "Wooden Short Wall" then
			columns, rows = 2, 2
		else
			columns = math.max(1, math.ceil(footprintX / cellSize - 0.001))
			rows = math.max(1, math.ceil(footprintZ / cellSize - 0.001))
		end
		local requiredCells = if data.ItemName == "Tatami Floor" then 0 else columns * rows
		while #selectedShelfGridCells < requiredCells do
			local cell = Instance.new("Part")
			cell.Name = "SingleShelfPlacementGridCell"
			cell.Anchored = true
			cell.CanCollide = false
			cell.CanTouch = false
			cell.CanQuery = true
			cell.Material = Enum.Material.Neon
			cell.Transparency = 0.25
			cell.Size = Vector3.new(cellSize - 0.08, 0.035, cellSize - 0.08)
			cell.Parent = Workspace
			table.insert(selectedShelfGridCells, cell)
		end
		for index = requiredCells + 1, #selectedShelfGridCells do
			selectedShelfGridCells[index]:Destroy()
			selectedShelfGridCells[index] = nil
		end
		local gridColor = isSafePlacement and Color3.fromRGB(72, 255, 120) or Color3.fromRGB(255, 58, 58)
		local floorTopY = data.FloorPart.Position.Y + data.FloorPart.Size.Y / 2
		local cellIndex = 0
		for column = 1, columns do
			for row = 1, rows do
				cellIndex += 1
				local cell = selectedShelfGridCells[cellIndex]
				cell.Color = gridColor
				cell.Position = Vector3.new(
					data.BoundsCenter.X + (column - (columns + 1) / 2) * cellSize,
					floorTopY + 0.22,
					data.BoundsCenter.Z + (row - (rows + 1) / 2) * cellSize
				)
			end
		end
		if updateShelfArrowPositions then
			updateShelfArrowPositions()
		end
	end
	local previewRefreshWarnings = {}
	local function refreshSelectedShelfPreview()
		local data = selectedShelfPlacementData
		if not selectedShelfPreview or not data then
			return
		end

		local ok, message = pcall(refreshSelectedShelfPreviewCore)
		if ok then
			return
		end

		local centerCFrame = CFrame.new(data.BoundsCenter) * CFrame.Angles(0, data.RotationY, 0)
		local targetBoundsCFrame = centerCFrame * data.SourceBoundsRotation
		selectedShelfPreview:PivotTo(targetBoundsCFrame * data.BoundsRelativeToPivot:Inverse())
		if selectedShelfDragHitbox then
			selectedShelfDragHitbox.Size = data.PlacementBoundsSize or data.BoundsSize
			selectedShelfDragHitbox.CFrame = targetBoundsCFrame
		end
		if not previewRefreshWarnings[data.ItemName] then
			previewRefreshWarnings[data.ItemName] = true
			warn(("Build Mode preview checks failed for %s; showing the object without placement checks: %s")
				:format(data.ItemName, tostring(message)))
		end
	end

	local function spawnSelectedShelfPreview(itemName, existingModel)
		local character = player.Character or player.CharacterAdded:Wait()
		local rootPart = character:FindFirstChild("HumanoidRootPart") or character:WaitForChild("HumanoidRootPart", 5)
		local previewModels = ReplicatedStorage:FindFirstChild("ShelfPreviewModels")
			or ReplicatedStorage:WaitForChild("ShelfPreviewModels", 10)
		local shelfSource = existingModel or (previewModels and previewModels:FindFirstChild(itemName))
		if not shelfSource and previewModels then
			shelfSource = previewModels:WaitForChild(itemName, 10)
		end
		if not shelfSource then
			local furnitureArea = Workspace:FindFirstChild("Furnitures")
				or Workspace:WaitForChild("Furnitures", 5)
			shelfSource = furnitureArea and furnitureArea:FindFirstChild(itemName)
			if not shelfSource and furnitureArea then
				shelfSource = furnitureArea:WaitForChild(itemName, 5)
			end
		end
		if not rootPart or not shelfSource or not shelfSource:IsA("Model") then
			warn(("Build Mode preview unavailable for %s: character or item model is not ready."):format(itemName))
			return
		end

		local plot
		local placementArea
		for attempt = 1, 10 do
			plot = getOwnedPlot()
			local currentFurnitureArea = getFurnitureAreaFloor()
			if plot and isPlayerInsidePlot(plot) then
				placementArea = plot
			elseif currentFurnitureArea then
				placementArea = currentFurnitureArea
			end
			if placementArea then
				break
			end
			task.wait(0.1)
		end
		if not placementArea then
			warn(("Build Mode preview unavailable for %s: no valid plot or furniture area was found."):format(itemName))
			return
		end

		local sourceBoundsCFrame, boundsSize = shelfSource:GetBoundingBox()
		local placementBoundsSize = getPlacementBoundsSize(itemName, boundsSize)
		local boundsRelativeToPivot = shelfSource:GetPivot():ToObjectSpace(sourceBoundsCFrame)
		local isWoodenWall = itemName == "Wooden Tall Wall" or itemName == "Wooden Short Wall"
		local isWindowItem = itemName == "Wooden Grid Door" or itemName == "Wooden Sliding Glass Window"
		local isDoorItem = itemName == "Wooden Door"
		local boundTallWall
		local originalBoundTallWall
		local originalDoorWalls = {}
		if isWindowItem then
			local placedFurniture = placementArea:FindFirstChild("PlacedFurniture")
			if existingModel then
				local binding = existingModel:FindFirstChild("BoundTallWall")
				originalBoundTallWall = binding and binding:IsA("ObjectValue") and binding.Value or nil
				boundTallWall = originalBoundTallWall
			elseif placedFurniture then
				local nearestDistance = math.huge
				for _, candidate in ipairs(placedFurniture and placedFurniture:GetChildren() or {}) do
					if candidate:IsA("Model") and candidate.Name == "Wooden Tall Wall"
						and candidate:GetAttribute("HasWindow") ~= true
						and candidate:GetAttribute("HasDoor") ~= true then
						local wallCenter = candidate:GetBoundingBox().Position
						local distance = (wallCenter - rootPart.Position).Magnitude
						if distance < nearestDistance then
							nearestDistance = distance
							boundTallWall = candidate
						end
					end
				end
				if nearestDistance > 12 then
					boundTallWall = nil
				end
			end
			if boundTallWall and (boundTallWall.Parent ~= placedFurniture or boundTallWall.Name ~= "Wooden Tall Wall") then
				boundTallWall = nil
			end
			if boundTallWall and not boundTallWall:FindFirstChildWhichIsA("BasePart", true) then
				boundTallWall = nil
			end
		elseif isDoorItem and existingModel then
			local boundWallsFolder = existingModel:FindFirstChild("BoundTallWalls")
			if boundWallsFolder then
				for _, value in ipairs(boundWallsFolder:GetChildren()) do
					if value:IsA("ObjectValue") and value.Value then
						table.insert(originalDoorWalls, value.Value)
					end
				end
			end
			boundTallWall = originalDoorWalls[1]
		end
		local initialRotationY
		if existingModel then
			initialRotationY = tonumber(existingModel:GetAttribute("PlacedRotationY")) or 0
		else
			initialRotationY = if isWoodenWall then math.rad(90) else 0
		end
		local sourceBoundsRotation = if (isWindowItem or isDoorItem) and boundTallWall
			then boundTallWall:FindFirstChildWhichIsA("BasePart", true).CFrame.Rotation
		elseif existingModel
			then CFrame.Angles(0, -initialRotationY, 0) * sourceBoundsCFrame.Rotation
			else sourceBoundsCFrame.Rotation
		local forward = Vector3.new(rootPart.CFrame.LookVector.X, 0, rootPart.CFrame.LookVector.Z)
		if forward.Magnitude < 0.001 then
			forward = Vector3.new(0, 0, -1)
		else
			forward = forward.Unit
		end
		local frontPosition = if (isWindowItem or isDoorItem) and boundTallWall then boundTallWall:GetBoundingBox().Position
			elseif existingModel then sourceBoundsCFrame.Position else rootPart.Position + forward * 6

		local floors = {}
		local gridOriginX, gridOriginZ
		if placementArea.Name == "Furnitures" or placementArea.Name == "Book Products Area" then
			local floorPart = placementArea:FindFirstChild("GrayFloor")
			if floorPart and floorPart:IsA("BasePart") then
				table.insert(floors, floorPart)
				gridOriginX = floorPart.Position.X - floorPart.Size.X / 2
				gridOriginZ = floorPart.Position.Z - floorPart.Size.Z / 2
			end
		else
			local progress = tonumber(placementArea:GetAttribute("Land1SpaceProgress")) or 0
			local requiredProgress = {Square1 = 0, Square2 = 2, Square3 = 1, Square4 = 3}
			for _, square in ipairs(placementArea:GetChildren()) do
				local floorPart = square:FindFirstChild("SquareFloor")
				if requiredProgress[square.Name] ~= nil and progress >= requiredProgress[square.Name]
					and floorPart and floorPart:IsA("BasePart") then
					table.insert(floors, floorPart)
				end
			end
			gridOriginX = (tonumber(placementArea:GetAttribute("PlotCenterX")) or placementArea:GetPivot().Position.X) + 1
			gridOriginZ = tonumber(placementArea:GetAttribute("PlotCenterZ")) or placementArea:GetPivot().Position.Z
		end
		local groundFloors = table.clone(floors)
		local tabletops = getBuildTabletops(placementArea)
		if itemName ~= "Ceiling Light" then
			for _, tabletop in ipairs(tabletops) do
				if tabletop:FindFirstAncestorOfClass("Model") ~= existingModel then
					table.insert(floors, tabletop)
				end
			end
		end
		if #floors == 0 or not gridOriginX or not gridOriginZ then
			warn(("Build Mode preview unavailable for %s: its placement floor is not ready."):format(itemName))
			return
		end

		local function floorContains(floorPart, position)
			return isPositionOnBuildFloor(floorPart, position, isWallBuildItem(itemName))
		end
		local floorPart
		for _, candidate in ipairs(floors) do
			if floorContains(candidate, frontPosition) then
				floorPart = candidate
				break
			end
		end
		if not floorPart then
			for _, candidate in ipairs(floors) do
				if floorContains(candidate, rootPart.Position) then
					floorPart = candidate
					break
				end
			end
		end
		local existingSupportTop
		if existingModel and itemName ~= "Ceiling Light" then
			local existingBottomY = sourceBoundsCFrame.Position.Y - boundsSize.Y / 2
			for _, tabletop in ipairs(tabletops) do
				local localPosition = tabletop.CFrame:PointToObjectSpace(Vector3.new(frontPosition.X, existingBottomY, frontPosition.Z))
				if math.abs(localPosition.X) <= tabletop.Size.X / 2
					and math.abs(localPosition.Z) <= tabletop.Size.Z / 2
					and math.abs(localPosition.Y - tabletop.Size.Y / 2) <= 0.25 then
					existingSupportTop = tabletop
					break
				end
			end
		end
		floorPart = existingSupportTop or floorPart
		floorPart = floorPart or floors[1]

		local cellSize = 2
		local function snapCenter(value, origin, footprint, floorMinimum, floorMaximum, alignmentOverride)
			local alignment = alignmentOverride
			if alignment == nil then
				alignment = (footprint / 2) % cellSize
			end
			local minimumIndex = math.ceil((floorMinimum + footprint / 2 - origin - alignment) / cellSize - 0.0001)
			local maximumIndex = math.floor((floorMaximum - footprint / 2 - origin - alignment) / cellSize + 0.0001)
			if minimumIndex > maximumIndex then
				return (floorMinimum + floorMaximum) / 2
			end
			local requestedIndex = math.round((value - origin - alignment) / cellSize)
			return origin + alignment + math.clamp(requestedIndex, minimumIndex, maximumIndex) * cellSize
		end
		local minGroundX, maxGroundX, minGroundZ, maxGroundZ = getGroundFloorBounds(groundFloors, floorPart, isWallBuildItem(itemName))
		local initialPlacementRotation = CFrame.Angles(0, initialRotationY, 0) * sourceBoundsRotation
		local initialFootprintX, initialFootprintZ = getPlacementFootprint(itemName, initialPlacementRotation, placementBoundsSize)
		local snappedX = if existingModel then frontPosition.X else snapCenter(frontPosition.X, gridOriginX, initialFootprintX,
			minGroundX, maxGroundX,
			if itemName == "Wooden Tall Wall" or itemName == "Wooden Short Wall" then 0
				elseif itemName == "Sitting Cushion" or itemName == "Lantern" then 0
				elseif itemName == "Table Lamp" then 1 else nil)
		local snappedZ = if existingModel then frontPosition.Z else snapCenter(frontPosition.Z, gridOriginZ, initialFootprintZ,
			minGroundZ, maxGroundZ,
			if itemName == "Wooden Tall Wall" or itemName == "Wooden Short Wall" then 0
				elseif itemName == "Sitting Cushion" then 1
				elseif itemName == "Lantern" then 0
				elseif itemName == "Table Lamp" then 1 else nil)
		if not existingModel then
			local endOffset = getTallWallGridEndOffset(itemName, initialRotationY, sourceBoundsRotation)
			snappedX += endOffset.X
			snappedZ += endOffset.Z
		end
		local floorTopY = floorPart.Position.Y + floorPart.Size.Y / 2
		local boundsCenter = if isWindowItem and boundTallWall
			then boundTallWall:GetBoundingBox().Position
			else Vector3.new(snappedX, floorTopY
				+ (if itemName == "Ceiling Light" then 9.5 else boundsSize.Y / 2), snappedZ)

		clearSelectedShelfPreview()
		local preview = shelfSource:Clone()
		preview.Name = itemName:gsub("[^%w]", "") .. "SelectionPreview"
		for _, descendant in ipairs(preview:GetDescendants()) do
			if descendant:IsA("BasePart") then
				descendant.Anchored = true
				descendant.CanCollide = false
				descendant.CanTouch = false
				descendant.CanQuery = true
			elseif descendant:IsA("BillboardGui") or descendant:IsA("Script") or descendant:IsA("LocalScript") then
				descendant:Destroy()
			end
		end
		selectedShelfPreview = preview
		updateCategoryPanelVisibility()
		selectedShelfPlacementData = {
			ItemName = itemName,
			BoundsCenter = boundsCenter,
			BoundsSize = boundsSize,
			PlacementBoundsSize = placementBoundsSize,
			BoundsRelativeToPivot = boundsRelativeToPivot,
			SourceBoundsRotation = sourceBoundsRotation,
			FloorPart = floorPart,
			Floors = floors,
			GroundFloors = groundFloors,
			Tabletops = if itemName == "Ceiling Light" then {} else tabletops,
			SupportTableTop = existingSupportTop,
			PlacementArea = placementArea,
			GridOriginX = gridOriginX,
			GridOriginZ = gridOriginZ,
			RotationY = initialRotationY,
			MovingModel = existingModel,
			BoundTallWall = boundTallWall,
			OriginalBoundTallWall = originalBoundTallWall,
			PreviewBoundWall = boundTallWall,
			BoundDoorWalls = originalDoorWalls,
			OriginalDoorWalls = originalDoorWalls,
			PreviewDoorWalls = originalDoorWalls,
			FreeSourceBoundsRotation = if existingModel
				then CFrame.Angles(0, -initialRotationY, 0) * sourceBoundsCFrame.Rotation
				else sourceBoundsCFrame.Rotation,
			ColorIndex = if itemName == "Sitting Cushion" then 1 else selectedObjectColorIndex,
			PreviewOriginalColors = {},
			TutorialLocked = itemName == "Sitting Cushion" and player:GetAttribute("TutorialCushionLock") == true,
		}
		if selectedShelfPlacementData.TutorialLocked then
			local placedFurniture = placementArea:FindFirstChild("PlacedFurniture")
			local smallTable = placedFurniture and placedFurniture:FindFirstChild("Small Table")
			if smallTable and smallTable:IsA("Model") then
				local tableCFrame, tableSize = smallTable:GetBoundingBox()
				local cushionSize = getPlacementBoundsSize(itemName, boundsSize)
				local behindDirection = -tableCFrame.LookVector
				local placementRotation = CFrame.Angles(0, initialRotationY, 0) * sourceBoundsRotation
				local footprintX, footprintZ = getPlacementFootprint(itemName, placementRotation, cushionSize)
				local tableExtent = math.abs(behindDirection:Dot(tableCFrame.RightVector)) * tableSize.X / 2
					+ math.abs(behindDirection:Dot(tableCFrame.LookVector)) * tableSize.Z / 2
				local cushionExtent = math.abs(behindDirection.X) * footprintX / 2
					+ math.abs(behindDirection.Z) * footprintZ / 2
				local targetPosition = tableCFrame.Position + behindDirection * (tableExtent + cushionExtent)
				local cushionQuarterTurned = math.abs(math.sin(initialRotationY)) > 0.5
				local alignmentX = cushionQuarterTurned and 1 or 0
				local alignmentZ = cushionQuarterTurned and 0 or 1
				local snapX = math.round((targetPosition.X - gridOriginX - alignmentX) / buildGridCellSize)
					* buildGridCellSize + gridOriginX + alignmentX
				local snapZ = math.round((targetPosition.Z - gridOriginZ - alignmentZ) / buildGridCellSize)
					* buildGridCellSize + gridOriginZ + alignmentZ
				local targetFloor
			for _, candidateFloor in ipairs(floors) do
					if isPositionOnBuildFloor(candidateFloor, Vector3.new(snapX, candidateFloor.Position.Y, snapZ), false) then
						targetFloor = candidateFloor
						break
					end
				end
				if targetFloor then
					selectedShelfPlacementData.FloorPart = targetFloor
					selectedShelfPlacementData.BoundsCenter = Vector3.new(
						snapX,
						targetFloor.Position.Y + targetFloor.Size.Y / 2 + boundsSize.Y / 2,
						snapZ
					)
				end
			end
		end
		for _, descendant in ipairs(preview:GetDescendants()) do
			if descendant:IsA("BasePart") then
				selectedShelfPlacementData.PreviewOriginalColors[descendant] = descendant.Color
			end
		end
		for part, originalColor in pairs(selectedShelfPlacementData.PreviewOriginalColors) do
			if shouldColorObjectPart(itemName, part) then
				local tint = objectColorTints[selectedShelfPlacementData.ColorIndex]
				part.Color = Color3.new(
					originalColor.R * tint.R,
					originalColor.G * tint.G,
					originalColor.B * tint.B
				)
			end
		end
		objectColorSelector.Visible = itemName ~= "Sitting Cushion"
		shelfControls.Visible = true
		rotateShelfButton.Visible = true
		placeShelfButton.Visible = true
		deleteShelfButton.Visible = existingModel ~= nil
		cancelShelfButton.Visible = true
		if isWindowItem then
			placementInstruction.Text = "Place to 1 wall"
			placementInstruction.Visible = true
		elseif isDoorItem then
			placementInstruction.Text = "Place to 2 Walls"
			placementInstruction.Visible = true
		end
		if isWindowItem and boundTallWall then
			setPreviewWallPanelState(boundTallWall, true)
		elseif isDoorItem then
			for _, wall in ipairs(originalDoorWalls) do
				setPreviewWallPanelState(wall, true, true)
			end
		end
		if existingModel then
			local hiddenOriginalParts = {}
			for _, descendant in ipairs(existingModel:GetDescendants()) do
				if descendant:IsA("BasePart") then
					hiddenOriginalParts[descendant] = descendant.LocalTransparencyModifier
					descendant.LocalTransparencyModifier = 1
				end
			end
			selectedShelfPlacementData.HiddenOriginalParts = hiddenOriginalParts
		end
		preview.Parent = Workspace
		updateShelfGridVisibility()
		refreshSelectedShelfPreview()
	end

	computerItemButton.Activated:Connect(function()
		spawnSelectedShelfPreview("Computer Table")
	end)

	cashRegisterItemButton.Activated:Connect(function()
		spawnSelectedShelfPreview("Checkout Counter")
	end)

	local function setWindowPreviewTarget(data, wall)
		if not wall or wall.Name ~= "Wooden Tall Wall" then
			return false
		end
		local placedFurniture = data.PlacementArea:FindFirstChild("PlacedFurniture")
		if wall.Parent ~= placedFurniture then
			return false
		end
		if wall ~= data.OriginalBoundTallWall and wall ~= data.PreviewBoundWall
			and (wall:GetAttribute("HasWindow") == true or wall:GetAttribute("HasDoor") == true) then
			return false
		end
		local wallFramePart = wall:FindFirstChildWhichIsA("BasePart", true)
		if not wallFramePart then
			return false
		end
		if data.PreviewBoundWall == wall then
			return true
		end
		if data.PreviewBoundWall then
			setPreviewWallPanelState(data.PreviewBoundWall, false)
		end
		setPreviewWallPanelState(wall, true)
		data.PreviewBoundWall = wall
		data.BoundTallWall = wall
		data.SourceBoundsRotation = wallFramePart.CFrame.Rotation
		data.BoundsCenter = wall:GetBoundingBox().Position
		for _, floorPart in ipairs(data.GroundFloors or data.Floors) do
			local localPosition = floorPart.CFrame:PointToObjectSpace(data.BoundsCenter)
			if isPositionOnBuildFloor(floorPart, data.BoundsCenter, isWallBuildItem(data.ItemName)) then
				data.FloorPart = floorPart
				break
			end
		end
		refreshSelectedShelfPreview()
		return true
	end

	local function getDoorWallPair(data, primaryWall)
		if not primaryWall or primaryWall.Name ~= "Wooden Tall Wall" then
			return nil
		end
		local placedFurniture = data.PlacementArea:FindFirstChild("PlacedFurniture")
		if primaryWall.Parent ~= placedFurniture then
			return nil
		end
		local primaryIsOriginal = table.find(data.OriginalDoorWalls or {}, primaryWall) ~= nil
		if not primaryIsOriginal and (primaryWall:GetAttribute("HasWindow") == true
			or primaryWall:GetAttribute("HasDoor") == true) then
			return nil
		end
		local primaryPart = primaryWall:FindFirstChildWhichIsA("BasePart", true)
		if not primaryPart then
			return nil
		end
		local primaryCenter = primaryWall:GetBoundingBox().Position
		local axis = primaryPart.CFrame.RightVector
		for _, candidate in ipairs(placedFurniture:GetChildren()) do
			if candidate:IsA("Model") and candidate.Name == "Wooden Tall Wall" and candidate ~= primaryWall then
				local candidateIsOriginal = table.find(data.OriginalDoorWalls or {}, candidate) ~= nil
				local available = candidateIsOriginal or (candidate:GetAttribute("HasWindow") ~= true
					and candidate:GetAttribute("HasDoor") ~= true)
				local candidatePart = candidate:FindFirstChildWhichIsA("BasePart", true)
				if available and candidatePart and math.abs(candidatePart.CFrame.RightVector:Dot(axis)) > 0.98 then
					local delta = primaryPart.CFrame:VectorToObjectSpace(candidate:GetBoundingBox().Position - primaryCenter)
					if math.abs(math.abs(delta.X) - 4) < 0.3
						and math.abs(delta.Y) < 0.3 and math.abs(delta.Z) < 0.3 then
						return {primaryWall, candidate}
					end
				end
			end
		end
		return nil
	end

	local function setDoorPreviewTarget(data, primaryWall)
		local boundWalls = getDoorWallPair(data, primaryWall)
		if not boundWalls then
			return false
		end
		local oldWalls = data.PreviewDoorWalls or {}
		if #oldWalls == 2 and ((oldWalls[1] == boundWalls[1] and oldWalls[2] == boundWalls[2])
			or (oldWalls[1] == boundWalls[2] and oldWalls[2] == boundWalls[1])) then
			return true
		end
		for _, wall in ipairs(oldWalls) do
			setPreviewWallPanelState(wall, false, true)
		end
		for _, wall in ipairs(boundWalls) do
			setPreviewWallPanelState(wall, true, true)
		end
		data.PreviewDoorWalls = boundWalls
		data.BoundDoorWalls = boundWalls
		data.BoundTallWall = boundWalls[1]
		data.RotationY = math.rad(math.round(math.deg(data.RotationY) / 180) * 180) % (math.pi * 2)
		local wallFramePart = boundWalls[1]:FindFirstChildWhichIsA("BasePart", true)
		if not wallFramePart then
			return false
		end
		data.SourceBoundsRotation = wallFramePart.CFrame.Rotation
		local center = (boundWalls[1]:GetBoundingBox().Position + boundWalls[2]:GetBoundingBox().Position) / 2
		local doorFloor
		for _, floorPart in ipairs(data.GroundFloors or data.Floors) do
			local localCenter = floorPart.CFrame:PointToObjectSpace(center)
			if isPositionOnBuildFloor(floorPart, center, isWallBuildItem(data.ItemName)) then
				doorFloor = floorPart
				break
			end
		end
		data.FloorPart = doorFloor or data.FloorPart
		if data.FloorPart then
			data.BoundsCenter = Vector3.new(center.X,
				data.FloorPart.Position.Y + data.FloorPart.Size.Y / 2 + data.BoundsSize.Y / 2,
				center.Z)
		end
		refreshSelectedShelfPreview()
		return true
	end

	local function detachDoorPreviewFromWalls(data)
		for _, wall in ipairs(data.PreviewDoorWalls or {}) do
			setPreviewWallPanelState(wall, false, true)
		end
		data.PreviewDoorWalls = {}
		data.BoundDoorWalls = {}
		data.BoundTallWall = nil
		data.SourceBoundsRotation = data.FreeSourceBoundsRotation
		data.SupportTableTop = nil
	end

	local function detachWindowPreviewFromWall(data)
		if data.PreviewBoundWall then
			setPreviewWallPanelState(data.PreviewBoundWall, false)
		end
		data.PreviewBoundWall = nil
		data.BoundTallWall = nil
		data.SourceBoundsRotation = data.FreeSourceBoundsRotation
		data.SupportTableTop = nil
	end

	local function getWindowWallAtRay(data, ray)
		local placedFurniture = data.PlacementArea:FindFirstChild("PlacedFurniture")
		if not placedFurniture then
			return nil
		end
		local closestWall
		local closestDistance = math.huge
		for _, wall in ipairs(placedFurniture:GetChildren()) do
			if wall:IsA("Model") and wall.Name == "Wooden Tall Wall"
				and (wall == data.OriginalBoundTallWall or wall == data.PreviewBoundWall
					or table.find(data.OriginalDoorWalls or {}, wall)
					or (wall:GetAttribute("HasWindow") ~= true and wall:GetAttribute("HasDoor") ~= true)) then
				local wallFramePart = wall:FindFirstChildWhichIsA("BasePart", true)
				if wallFramePart then
					local wallBoundsCFrame, wallBoundsSize = wall:GetBoundingBox()
					local wallFrame = CFrame.new(wallBoundsCFrame.Position) * wallFramePart.CFrame.Rotation
					local normal = wallFrame.LookVector
					local denominator = ray.Direction:Dot(normal)
					if math.abs(denominator) > 0.001 then
						local distance = (wallFrame.Position - ray.Origin):Dot(normal) / denominator
						if distance >= 0 and distance < closestDistance then
							local hitPosition = ray.Origin + ray.Direction * distance
							local localHit = wallFrame:PointToObjectSpace(hitPosition)
							if math.abs(localHit.X) <= wallBoundsSize.X / 2 + 0.15
								and math.abs(localHit.Y) <= wallBoundsSize.Y / 2 + 0.15
								and math.abs(localHit.Z) <= wallBoundsSize.Z / 2 + 0.5 then
								closestWall = wall
								closestDistance = distance
							end
						end
					end
				end
			end
		end
		return closestWall
	end

	local function getDoorAtRay(data, ray)
		local placedFurniture = data.PlacementArea:FindFirstChild("PlacedFurniture")
		if not placedFurniture then
			return nil
		end
	local nearestDoor, nearestSide
		local nearestDistance = math.huge
		for _, door in ipairs(placedFurniture:GetChildren()) do
			if door:IsA("Model") and door.Name == "Wooden Door" then
				local doorPart = door:FindFirstChild("WoodenDoorHeader", true)
				if doorPart and doorPart:IsA("BasePart") then
					local boundsCFrame, boundsSize = door:GetBoundingBox()
					local doorFrame = CFrame.new(boundsCFrame.Position) * doorPart.CFrame.Rotation
					local denominator = ray.Direction:Dot(doorFrame.LookVector)
					if math.abs(denominator) > 0.001 then
						local distance = (doorFrame.Position - ray.Origin):Dot(doorFrame.LookVector) / denominator
						if distance >= 0 and distance < nearestDistance then
							local localHit = doorFrame:PointToObjectSpace(ray.Origin + ray.Direction * distance)
							if math.abs(localHit.X) <= boundsSize.X / 2 + 2.2
								and math.abs(localHit.Y) <= boundsSize.Y / 2 + 0.2
								and math.abs(localHit.Z) <= boundsSize.Z / 2 + 0.5 then
								nearestDoor = door
								nearestSide = if localHit.X < 0 then -1 else 1
								nearestDistance = distance
							end
						end
					end
				end
			end
		end
		return nearestDoor, nearestSide
	end

	local function setWallPreviewTargetAtDoor(data, door, side)
		local placedFurniture = data.PlacementArea:FindFirstChild("PlacedFurniture")
		if not door or door.Parent ~= placedFurniture or not side then
			return false
		end
		local doorPart = door:FindFirstChild("WoodenDoorHeader", true)
		if not doorPart or not doorPart:IsA("BasePart") then
			return false
		end
		local boundsCFrame, boundsSize = door:GetBoundingBox()
		local doorFrame = CFrame.new(boundsCFrame.Position) * doorPart.CFrame.Rotation
		local wallCenter = boundsCFrame.Position + doorFrame.RightVector * side * (boundsSize.X / 2 + 2)
		local wallFloor
		for _, floorPart in ipairs(data.GroundFloors or data.Floors) do
			local localCenter = floorPart.CFrame:PointToObjectSpace(wallCenter)
			if isPositionOnBuildFloor(floorPart, wallCenter, isWallBuildItem(data.ItemName)) then
				wallFloor = floorPart
				break
			end
		end
		if not wallFloor then
			return false
		end
		data.PreviewDoorAnchor = door
		data.PreviewDoorAnchorSide = side
		local relativeRotation = data.FreeSourceBoundsRotation:ToObjectSpace(doorFrame.Rotation)
		local _, relativeYaw, _ = relativeRotation:ToOrientation()
		relativeYaw = math.rad(math.round(math.deg(relativeYaw) / 90) * 90) % (math.pi * 2)
		local rotationDifference = (data.RotationY - relativeYaw + math.pi) % (math.pi * 2) - math.pi
		if math.abs(rotationDifference) > math.pi / 2 then
			relativeYaw = (relativeYaw + math.pi) % (math.pi * 2)
		end
		data.SourceBoundsRotation = data.FreeSourceBoundsRotation
		data.RotationY = relativeYaw
		data.FloorPart = wallFloor
		data.BoundsCenter = Vector3.new(wallCenter.X,
			wallFloor.Position.Y + wallFloor.Size.Y / 2 + data.BoundsSize.Y / 2,
			wallCenter.Z)
		refreshSelectedShelfPreview()
		return true
	end

	local function detachWallPreviewFromDoor(data)
		data.PreviewDoorAnchor = nil
		data.PreviewDoorAnchorSide = nil
		data.SourceBoundsRotation = data.FreeSourceBoundsRotation
	end

	local function updateShelfPreviewFromPointer(pointerPosition)
		if selectedShelfPlacementData and selectedShelfPlacementData.TutorialLocked then
			return
		end
		local data = selectedShelfPlacementData
		local camera = Workspace.CurrentCamera
		if not data or not camera then
			return
		end
		local ray = camera:ScreenPointToRay(pointerPosition.X, pointerPosition.Y)
		if data.ItemName == "Wooden Tall Wall" then
			local door, side = getDoorAtRay(data, ray)
			if door and setWallPreviewTargetAtDoor(data, door, side) then
				return
			elseif data.PreviewDoorAnchor then
				detachWallPreviewFromDoor(data)
			end
		elseif data.ItemName == "Wooden Door" then
			local wall = getWindowWallAtRay(data, ray)
			if wall and setDoorPreviewTarget(data, wall) then
				return
			elseif #(data.BoundDoorWalls or {}) > 0 then
				detachDoorPreviewFromWalls(data)
			end
		elseif data.ItemName == "Wooden Grid Door" or data.ItemName == "Wooden Sliding Glass Window" then
			local wall = getWindowWallAtRay(data, ray)
			if wall then
				setWindowPreviewTarget(data, wall)
				return
			elseif data.BoundTallWall then
				detachWindowPreviewFromWall(data)
			end
		end
		if data.Tabletops and #data.Tabletops > 0 then
			local tabletopRaycastParams = RaycastParams.new()
			tabletopRaycastParams.FilterType = Enum.RaycastFilterType.Include
			tabletopRaycastParams.FilterDescendantsInstances = data.Tabletops
			local tabletopResult = Workspace:Raycast(ray.Origin, ray.Direction * 1000, tabletopRaycastParams)
			if tabletopResult and tabletopResult.Normal.Y >= 0.7 then
				local tabletop = tabletopResult.Instance
			local placementBoundsSize = data.PlacementBoundsSize or getPlacementBoundsSize(data.ItemName, data.BoundsSize)
			local placementRotation = CFrame.Angles(0, data.RotationY, 0) * data.SourceBoundsRotation
			local footprintX, footprintZ = getPlacementFootprint(data.ItemName, placementRotation, placementBoundsSize)
			local localHit = tabletop.CFrame:PointToObjectSpace(tabletopResult.Position)
			local localX = snapTableCoordinate(localHit.X, tabletop.Size.X, footprintX)
			local localZ = snapTableCoordinate(localHit.Z, tabletop.Size.Z, footprintZ)
			local targetCenter = tabletop.CFrame:PointToWorldSpace(Vector3.new(
				localX,
				tabletop.Size.Y / 2 + data.BoundsSize.Y / 2,
				localZ
			))
				data.FloorPart = tabletop
				data.SupportTableTop = tabletop
			data.BoundsCenter = targetCenter
				refreshSelectedShelfPreview()
				return
			end
		end
		data.SupportTableTop = nil
		local groundFloors = data.GroundFloors or data.Floors
		data.FloorPart = groundFloors[1] or data.FloorPart
		local planePoint = data.FloorPart.Position + data.FloorPart.CFrame.UpVector * (data.FloorPart.Size.Y / 2)
		local denominator = ray.Direction:Dot(data.FloorPart.CFrame.UpVector)
		if math.abs(denominator) < 0.001 then
			return
		end
		local distance = (planePoint - ray.Origin):Dot(data.FloorPart.CFrame.UpVector) / denominator
		if distance < 0 then
			return
		end
		local hitPosition = ray.Origin + ray.Direction * distance
		local floorPart
		for _, candidate in ipairs(groundFloors) do
			local localPosition = candidate.CFrame:PointToObjectSpace(hitPosition)
			if isPositionOnBuildFloor(candidate, hitPosition, isWallBuildItem(data.ItemName)) then
				floorPart = candidate
				break
			end
		end
		if not floorPart then
			return
		end

		local placementBoundsSize = data.PlacementBoundsSize or getPlacementBoundsSize(data.ItemName, data.BoundsSize)
		local placementRotation = CFrame.Angles(0, data.RotationY, 0) * data.SourceBoundsRotation
		local footprintX, footprintZ = getPlacementFootprint(data.ItemName, placementRotation, placementBoundsSize)
		local cellSize = 2
		local function snapCenter(value, origin, footprint, floorMinimum, floorMaximum, alignmentOverride)
			local alignment = alignmentOverride
			if alignment == nil then
				alignment = (footprint / 2) % cellSize
			end
			local minimumIndex = math.ceil((floorMinimum + footprint / 2 - origin - alignment) / cellSize - 0.0001)
			local maximumIndex = math.floor((floorMaximum - footprint / 2 - origin - alignment) / cellSize + 0.0001)
			if minimumIndex > maximumIndex then
				return (floorMinimum + floorMaximum) / 2
			end
			local requestedIndex = math.round((value - origin - alignment) / cellSize)
			return origin + alignment + math.clamp(requestedIndex, minimumIndex, maximumIndex) * cellSize
		end
		local minGroundX, maxGroundX, minGroundZ, maxGroundZ = getGroundFloorBounds(groundFloors, floorPart, isWallBuildItem(data.ItemName))
		local cushionQuarterTurned = data.ItemName == "Sitting Cushion" and math.abs(math.sin(data.RotationY)) > 0.5
		local isGridLineWall = data.ItemName == "Wooden Tall Wall" or data.ItemName == "Wooden Short Wall"
		local cushionAlignmentX = if isGridLineWall then 0
			elseif data.ItemName == "Lantern" then 0
			elseif data.ItemName == "Table Lamp" then 1
			elseif data.ItemName == "Sitting Cushion" then (if cushionQuarterTurned then 1 else 0) else nil
		local cushionAlignmentZ = if isGridLineWall then 0
			elseif data.ItemName == "Lantern" then 0
			elseif data.ItemName == "Table Lamp" then 1
			elseif data.ItemName == "Sitting Cushion" then (if cushionQuarterTurned then 0 else 1) else nil
		local snappedX = snapCenter(hitPosition.X, data.GridOriginX, footprintX,
			minGroundX, maxGroundX,
			cushionAlignmentX)
		local snappedZ = snapCenter(hitPosition.Z, data.GridOriginZ, footprintZ,
			minGroundZ, maxGroundZ,
			cushionAlignmentZ)
		local endOffset = getTallWallGridEndOffset(data.ItemName, data.RotationY, data.SourceBoundsRotation)
		snappedX += endOffset.X
		snappedZ += endOffset.Z
		data.FloorPart = floorPart
		data.BoundsCenter = Vector3.new(
			snappedX,
			floorPart.Position.Y + floorPart.Size.Y / 2
				+ (if data.ItemName == "Ceiling Light" then 9.5 else data.BoundsSize.Y / 2),
			snappedZ
		)
		refreshSelectedShelfPreview()
	end

	local function moveShelfPreviewFromArrow(direction)
		local data = selectedShelfPlacementData
		if data and data.TutorialLocked then
			return
		end
		local camera = Workspace.CurrentCamera
		if not data or not camera then
			return
		end
		local screenRight = Vector3.new(camera.CFrame.RightVector.X, 0, camera.CFrame.RightVector.Z)
		local screenForward = Vector3.new(camera.CFrame.LookVector.X, 0, camera.CFrame.LookVector.Z)
		if screenRight.Magnitude < 0.001 then
			screenRight = Vector3.new(1, 0, 0)
		else
			screenRight = screenRight.Unit
		end
		if screenForward.Magnitude < 0.001 then
			local cameraUp = camera.CFrame.UpVector
			screenForward = Vector3.new(-cameraUp.X, 0, -cameraUp.Z)
		end
		if screenForward.Magnitude < 0.001 then
			screenForward = Vector3.new(0, 0, -1)
		else
			screenForward = screenForward.Unit
		end
		local worldDirection = screenRight * direction.X - screenForward * direction.Z
		local requestedPosition = data.BoundsCenter + worldDirection * 2
		if data.PreviewDoorAnchor then
			detachWallPreviewFromDoor(data)
		elseif data.ItemName == "Wooden Door" and #(data.BoundDoorWalls or {}) > 0 then
			detachDoorPreviewFromWalls(data)
		elseif (data.ItemName == "Wooden Grid Door" or data.ItemName == "Wooden Sliding Glass Window") and data.BoundTallWall then
			detachWindowPreviewFromWall(data)
		end
		local placementBoundsSize = data.PlacementBoundsSize or getPlacementBoundsSize(data.ItemName, data.BoundsSize)
		local placementRotation = CFrame.Angles(0, data.RotationY, 0) * data.SourceBoundsRotation
		local footprintX, footprintZ = getPlacementFootprint(data.ItemName, placementRotation, placementBoundsSize)
		local endOffset = getTallWallGridEndOffset(data.ItemName, data.RotationY, data.SourceBoundsRotation)
		local gridAnchorPosition = requestedPosition - endOffset
		if data.SupportTableTop then
			local tabletop = data.SupportTableTop
			local localRequested = tabletop.CFrame:PointToObjectSpace(requestedPosition)
			local localX = snapTableCoordinate(localRequested.X, tabletop.Size.X, footprintX)
			local localZ = snapTableCoordinate(localRequested.Z, tabletop.Size.Z, footprintZ)
			data.BoundsCenter = tabletop.CFrame:PointToWorldSpace(Vector3.new(
				localX,
				tabletop.Size.Y / 2 + data.BoundsSize.Y / 2,
				localZ
			))
			refreshSelectedShelfPreview()
			return
		end
		local floorPart
		for _, candidate in ipairs(data.Floors) do
			local localPosition = candidate.CFrame:PointToObjectSpace(gridAnchorPosition)
			if isPositionOnBuildFloor(candidate, gridAnchorPosition, isWallBuildItem(data.ItemName)) then
				floorPart = candidate
				break
			end
		end
		if not floorPart then
			return
		end
		local cellSize = 2
		local function snapCenter(value, origin, footprint, floorMinimum, floorMaximum, alignmentOverride)
			local alignment = alignmentOverride
			if alignment == nil then
				alignment = (footprint / 2) % cellSize
			end
			local minimumIndex = math.ceil((floorMinimum + footprint / 2 - origin - alignment) / cellSize - 0.0001)
			local maximumIndex = math.floor((floorMaximum - footprint / 2 - origin - alignment) / cellSize + 0.0001)
			if minimumIndex > maximumIndex then
				return (floorMinimum + floorMaximum) / 2
			end
			local requestedIndex = math.round((value - origin - alignment) / cellSize)
			return origin + alignment + math.clamp(requestedIndex, minimumIndex, maximumIndex) * cellSize
		end
		local groundFloors = data.GroundFloors or {floorPart}
		local minGroundX, maxGroundX, minGroundZ, maxGroundZ = getGroundFloorBounds(groundFloors, floorPart, isWallBuildItem(data.ItemName))
		local cushionQuarterTurned = data.ItemName == "Sitting Cushion" and math.abs(math.sin(data.RotationY)) > 0.5
		local isGridLineWall = data.ItemName == "Wooden Tall Wall" or data.ItemName == "Wooden Short Wall"
		local cushionAlignmentX = if isGridLineWall then 0
			elseif data.ItemName == "Lantern" then 0
			elseif data.ItemName == "Table Lamp" then 1
			elseif data.ItemName == "Sitting Cushion" then (if cushionQuarterTurned then 1 else 0) else nil
		local cushionAlignmentZ = if isGridLineWall then 0
			elseif data.ItemName == "Lantern" then 0
			elseif data.ItemName == "Table Lamp" then 1
			elseif data.ItemName == "Sitting Cushion" then (if cushionQuarterTurned then 0 else 1) else nil
		local snappedX = snapCenter(gridAnchorPosition.X, data.GridOriginX, footprintX,
			minGroundX, maxGroundX,
			cushionAlignmentX)
		local snappedZ = snapCenter(gridAnchorPosition.Z, data.GridOriginZ, footprintZ,
			minGroundZ, maxGroundZ,
			cushionAlignmentZ)
		snappedX += endOffset.X
		snappedZ += endOffset.Z
		data.FloorPart = floorPart
		data.BoundsCenter = Vector3.new(
			snappedX,
			floorPart.Position.Y + floorPart.Size.Y / 2
				+ (if data.ItemName == "Ceiling Light" then 9.5 else data.BoundsSize.Y / 2),
			snappedZ
		)
		refreshSelectedShelfPreview()
	end

	updateShelfArrowPositions = function()
		local data = selectedShelfPlacementData
		local camera = Workspace.CurrentCamera
		if not data or not selectedShelfPreview or not camera then
			return
		end
		rotateShelfButton.Visible = true
		local boundsCFrame, boundsSize = selectedShelfPreview:GetBoundingBox()
		local minX, maxX, minY, maxY = math.huge, -math.huge, math.huge, -math.huge
		local onScreen = false
		for _, xSign in ipairs({-1, 1}) do
			for _, ySign in ipairs({-1, 1}) do
				for _, zSign in ipairs({-1, 1}) do
					local corner = boundsCFrame:PointToWorldSpace(Vector3.new(
						xSign * boundsSize.X / 2,
						ySign * boundsSize.Y / 2,
						zSign * boundsSize.Z / 2
					))
					local screenPoint, visible = camera:WorldToScreenPoint(corner)
					if screenPoint.Z > 0 then
						onScreen = onScreen or visible
						minX = math.min(minX, screenPoint.X)
						maxX = math.max(maxX, screenPoint.X)
						minY = math.min(minY, screenPoint.Y)
						maxY = math.max(maxY, screenPoint.Y)
					end
				end
			end
		end
		local hasBoundsOnScreen = minX < math.huge and onScreen
		for _, button in ipairs({shelfMoveUpButton, shelfMoveDownButton, shelfMoveLeftButton, shelfMoveRightButton}) do
			button.Visible = hasBoundsOnScreen
		end
		moveObjectHandle.Visible = hasBoundsOnScreen
		if not hasBoundsOnScreen then
			return
		end
		local centerX = (minX + maxX) / 2
		local centerY = (minY + maxY) / 2
		moveObjectHandle.Position = UDim2.fromOffset(centerX, centerY)
		local gap = 27
		shelfMoveUpButton.Position = UDim2.fromOffset(centerX, minY - gap)
		shelfMoveDownButton.Position = UDim2.fromOffset(centerX, maxY + gap)
		shelfMoveLeftButton.Position = UDim2.fromOffset(minX - gap, centerY)
		shelfMoveRightButton.Position = UDim2.fromOffset(maxX + gap, centerY)
	end
	RunService:BindToRenderStep(
		"BuildModeShelfArrowPositions_" .. tostring(player.UserId),
		Enum.RenderPriority.Last.Value,
		updateShelfArrowPositions
	)

	local function isPointerOverShelfControls(pointerPosition)
		local controls = {shelfControls, shelfMoveUpButton, shelfMoveDownButton, shelfMoveLeftButton, shelfMoveRightButton, moveObjectHandle}
		for _, control in ipairs(controls) do
			local controlPosition = control.AbsolutePosition
			local controlSize = control.AbsoluteSize
			if control.Visible
				and pointerPosition.X >= controlPosition.X
				and pointerPosition.X <= controlPosition.X + controlSize.X
				and pointerPosition.Y >= controlPosition.Y
				and pointerPosition.Y <= controlPosition.Y + controlSize.Y then
				return true
			end
		end
		return false
	end

	moveObjectHandle.InputBegan:Connect(function(input)
		if input.UserInputType ~= Enum.UserInputType.Touch
			and input.UserInputType ~= Enum.UserInputType.MouseButton1 then
			return
		end
		if not selectedShelfPreview then
			return
		end
		activeMoveHandleInput = input
		isDraggingMoveHandle = true
		isTouchDraggingMoveHandle = input.UserInputType == Enum.UserInputType.Touch
		if isTouchDraggingMoveHandle then
			updateShelfPreviewFromPointer(input.Position)
		end
	end)

	local function isPointerOverSelectedShelf(pointerPosition)
		local camera = Workspace.CurrentCamera
		if not camera or not selectedShelfPreview then
			return false
		end
		local ray = camera:ScreenPointToRay(pointerPosition.X, pointerPosition.Y)
		local raycastParams = RaycastParams.new()
		raycastParams.FilterType = Enum.RaycastFilterType.Include
		local dragTargets = {selectedShelfPreview, selectedShelfDragHitbox}
		for _, cell in ipairs(selectedShelfGridCells) do
			table.insert(dragTargets, cell)
		end
		raycastParams.FilterDescendantsInstances = dragTargets
		return Workspace:Raycast(ray.Origin, ray.Direction * 1000, raycastParams) ~= nil
	end

	local function selectPlacedObjectAtPointer(pointerPosition)
		if not isBuildModeOpen then
			return false
		end
		local playerGui = player:FindFirstChildOfClass("PlayerGui")
		if playerGui and #playerGui:GetGuiObjectsAtPosition(pointerPosition.X, pointerPosition.Y) > 0 then
			return false
		end
		local furnitureArea = Workspace:FindFirstChild("Furnitures")
		local currentFurnitureArea = getFurnitureAreaFloor()
		local plot = getOwnedPlot()
		local placementArea
		if plot and isPlayerInsidePlot(plot) then
			placementArea = plot
		elseif currentFurnitureArea then
			placementArea = currentFurnitureArea
		end
		local placedFurniture = placementArea and placementArea:FindFirstChild("PlacedFurniture")
		local camera = Workspace.CurrentCamera
		if not placedFurniture or not camera then
			return false
		end
		-- Ceiling light parts are non-queryable, so give each placed light a local-only
		-- tap target. This makes it easier to select without changing server collisions.
		for _, candidate in ipairs(placedFurniture:GetChildren()) do
			if candidate:IsA("Model") and candidate.Name == "Ceiling Light"
				and not candidate:FindFirstChild("BuildModeCeilingLightSelectHitbox") then
				local boundsCFrame = candidate:GetBoundingBox()
				local hitbox = Instance.new("Part")
				hitbox.Name = "BuildModeCeilingLightSelectHitbox"
				hitbox.Anchored = true
				hitbox.CanCollide = false
				hitbox.CanTouch = false
				hitbox.CanQuery = true
				hitbox.CastShadow = false
				hitbox.Transparency = 1
				hitbox.Size = Vector3.new(6, 2, 6)
				hitbox.CFrame = boundsCFrame
				hitbox.Parent = candidate
			end
		end
		local ray = camera:ScreenPointToRay(pointerPosition.X, pointerPosition.Y)
		local raycastParams = RaycastParams.new()
		raycastParams.FilterType = Enum.RaycastFilterType.Include
		raycastParams.FilterDescendantsInstances = {placedFurniture}
		raycastParams.RespectCanCollide = false
		local result = Workspace:Raycast(ray.Origin, ray.Direction * 1000, raycastParams)
		local function isMovableModel(candidate)
			if not candidate or not candidate:IsA("Model") then
				return false
			end
			local isDirectPlacement = candidate.Parent == placedFurniture
			local isGroupedWindow = (candidate.Name == "Wooden Grid Door" or candidate.Name == "Wooden Sliding Glass Window")
				and candidate.Parent and candidate.Parent:IsA("Model")
				and candidate.Parent.Name == "Wooden Tall Wall"
				and candidate.Parent.Parent == placedFurniture
			if not isDirectPlacement and not isGroupedWindow then
				return false
			end
			local source = furnitureArea and furnitureArea:FindFirstChild(candidate.Name)
			return source ~= nil and source:IsA("Model")
		end

		local selectedModel
		if result then
			local hitModel = result.Instance
			while hitModel and not isMovableModel(hitModel) do
				hitModel = hitModel.Parent
			end
			if isMovableModel(hitModel) then
				selectedModel = hitModel
			end
		end

		-- At a distant camera zoom, small placed objects can be only a few pixels
		-- wide. If the ray misses, allow a generous tap target around their screen bounds.
		if not selectedModel then
			local nearestDistance = 52
			for _, candidate in ipairs(placedFurniture:GetDescendants()) do
				if candidate:IsA("Model") and isMovableModel(candidate) then
					local boundsCFrame, boundsSize = candidate:GetBoundingBox()
					local minX, maxX, minY, maxY = math.huge, -math.huge, math.huge, -math.huge
					local hasFrontCorner = false
					for _, xSign in ipairs({-1, 1}) do
						for _, ySign in ipairs({-1, 1}) do
							for _, zSign in ipairs({-1, 1}) do
								local corner = boundsCFrame:PointToWorldSpace(Vector3.new(
									xSign * boundsSize.X / 2,
									ySign * boundsSize.Y / 2,
									zSign * boundsSize.Z / 2
								))
								local screenPoint = camera:WorldToScreenPoint(corner)
								if screenPoint.Z > 0 then
									hasFrontCorner = true
									minX = math.min(minX, screenPoint.X)
									maxX = math.max(maxX, screenPoint.X)
									minY = math.min(minY, screenPoint.Y)
									maxY = math.max(maxY, screenPoint.Y)
								end
							end
						end
					end
					if hasFrontCorner then
						local distanceX = math.max(minX - pointerPosition.X, 0, pointerPosition.X - maxX)
						local distanceY = math.max(minY - pointerPosition.Y, 0, pointerPosition.Y - maxY)
						local screenDistance = Vector2.new(distanceX, distanceY).Magnitude
						if screenDistance < nearestDistance then
							nearestDistance = screenDistance
							selectedModel = candidate
						end
					end
				end
			end
		end
		if not selectedModel then
			return false
		end
		if selectedModel.Name == "Wooden Grid Door" or selectedModel.Name == "Wooden Sliding Glass Window" or selectedModel.Name == "Wooden Door" then
			local closeWindowEvent = ReplicatedStorage:FindFirstChild("CloseWindowForMove")
			if closeWindowEvent then
				closeWindowEvent:FireServer(selectedModel)
			end
		end
		spawnSelectedShelfPreview(selectedModel.Name, selectedModel)
		return selectedShelfPlacementData ~= nil
	end

	UserInputService.InputBegan:Connect(function(input, gameProcessedEvent)
		if gameProcessedEvent then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			local pointerPosition = input.UserInputType == Enum.UserInputType.Touch and input.Position or UserInputService:GetMouseLocation()
			if not selectedShelfPreview then
				if input.UserInputType == Enum.UserInputType.Touch then
					-- Camera orbit also starts with a world touch. Wait until release and
					-- only treat a stationary touch as an object tap.
					pendingObjectSelectionTouch = input
					objectSelectionTouchStart = pointerPosition
				else
				selectPlacedObjectAtPointer(pointerPosition)
				end
				return
			end
			isDraggingSelectedShelf = not isPointerOverShelfControls(pointerPosition)
				and isPointerOverSelectedShelf(pointerPosition)
			isTouchDraggingSelectedShelf = isDraggingSelectedShelf and input.UserInputType == Enum.UserInputType.Touch
			if input.UserInputType == Enum.UserInputType.Touch
				and not isDraggingSelectedShelf and not isPointerOverShelfControls(pointerPosition) then
				pendingShelfPositionTouch = input
				shelfPositionTouchStart = pointerPosition
			end
		end
	end)

	UserInputService.InputChanged:Connect(function(input)
		if isDraggingMoveHandle then
			if isTouchDraggingMoveHandle and input.UserInputType == Enum.UserInputType.Touch then
				updateShelfPreviewFromPointer(input.Position)
			elseif not isTouchDraggingMoveHandle and input.UserInputType == Enum.UserInputType.MouseMovement then
				updateShelfPreviewFromPointer(UserInputService:GetMouseLocation())
			end
			return
		end
		if not isDraggingSelectedShelf or not isTouchDraggingSelectedShelf then
			return
		end
		if input.UserInputType == Enum.UserInputType.Touch then
			updateShelfPreviewFromPointer(input.Position)
		end
	end)

	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch and input == pendingShelfPositionTouch then
			local startPosition = shelfPositionTouchStart
			pendingShelfPositionTouch = nil
			shelfPositionTouchStart = nil
			if startPosition and (input.Position - startPosition).Magnitude <= 12
				and selectedShelfPreview and not isPointerOverShelfControls(input.Position) then
				-- A short touch on the floor moves the preview to that snapped cell;
				-- dragging the narrow wall model itself is difficult on phone screens.
				updateShelfPreviewFromPointer(input.Position)
			end
		end
		if input.UserInputType == Enum.UserInputType.Touch and input == pendingObjectSelectionTouch then
			local startPosition = objectSelectionTouchStart
			pendingObjectSelectionTouch = nil
			objectSelectionTouchStart = nil
			if startPosition and (input.Position - startPosition).Magnitude <= 12 and not selectedShelfPreview then
				selectPlacedObjectAtPointer(input.Position)
			end
		end
		if isDraggingMoveHandle and (input == activeMoveHandleInput
			or (not isTouchDraggingMoveHandle and input.UserInputType == Enum.UserInputType.MouseButton1)) then
			isDraggingMoveHandle = false
			isTouchDraggingMoveHandle = false
			activeMoveHandleInput = nil
		end
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			isDraggingSelectedShelf = false
			isTouchDraggingSelectedShelf = false
		end
	end)

	RunService.RenderStepped:Connect(function()
		if isDraggingMoveHandle and not isTouchDraggingMoveHandle then
			updateShelfPreviewFromPointer(UserInputService:GetMouseLocation())
		elseif isDraggingSelectedShelf and not isTouchDraggingSelectedShelf then
			updateShelfPreviewFromPointer(UserInputService:GetMouseLocation())
		end
	end)

	shelfMoveUpButton.Activated:Connect(function()
		moveShelfPreviewFromArrow(Vector3.new(0, 0, -1))
	end)
	shelfMoveDownButton.Activated:Connect(function()
		moveShelfPreviewFromArrow(Vector3.new(0, 0, 1))
	end)
	shelfMoveLeftButton.Activated:Connect(function()
		moveShelfPreviewFromArrow(Vector3.new(-1, 0, 0))
	end)
	shelfMoveRightButton.Activated:Connect(function()
		moveShelfPreviewFromArrow(Vector3.new(1, 0, 0))
	end)

	rotateShelfButton.Activated:Connect(function()
		if selectedShelfPlacementData then
			local data = selectedShelfPlacementData
			local isWallBoundOpening = (data.ItemName == "Wooden Grid Door" or data.ItemName == "Wooden Sliding Glass Window")
				and data.BoundTallWall or (data.ItemName == "Wooden Door" and #(data.BoundDoorWalls or {}) == 2)
			local rotationStep = if data.PreviewDoorAnchor or isWallBoundOpening then math.pi else math.rad(90)
			data.RotationY = (data.RotationY + rotationStep) % (math.pi * 2)
			if data.ItemName == "Checkout Counter" and not data.SupportTableTop then
				local placementRotation = CFrame.Angles(0, data.RotationY, 0) * data.SourceBoundsRotation
				local footprintX, footprintZ = getPlacementFootprint(
					data.ItemName,
					placementRotation,
					data.PlacementBoundsSize or getPlacementBoundsSize(data.ItemName, data.BoundsSize)
				)
				local minX, maxX, minZ, maxZ = getGroundFloorBounds(
					data.GroundFloors or data.Floors,
					data.FloorPart,
					false
				)
				local function snapAxis(value, origin, footprint, floorMinimum, floorMaximum)
					local alignment = (footprint / 2) % 2
					local minimumIndex = math.ceil((floorMinimum + footprint / 2 - origin - alignment) / 2 - 0.0001)
					local maximumIndex = math.floor((floorMaximum - footprint / 2 - origin - alignment) / 2 + 0.0001)
					if minimumIndex > maximumIndex then
						return (floorMinimum + floorMaximum) / 2
					end
					local requestedIndex = math.round((value - origin - alignment) / 2)
					return origin + alignment + math.clamp(requestedIndex, minimumIndex, maximumIndex) * 2
				end
				data.BoundsCenter = Vector3.new(
					snapAxis(data.BoundsCenter.X, data.GridOriginX, footprintX, minX, maxX),
					data.BoundsCenter.Y,
					snapAxis(data.BoundsCenter.Z, data.GridOriginZ, footprintZ, minZ, maxZ)
				)
			end
			-- Rotate around the current bounds center; don't run the movement snap,
			-- which can shift a wall when its grid-aligned end changes sides.
			refreshSelectedShelfPreview()
		end
	end)

	cancelShelfButton.Activated:Connect(clearSelectedShelfPreview)

	deleteShelfButton.Activated:Connect(function()
		local data = selectedShelfPlacementData
		if not data or not data.MovingModel then
			return
		end
		deleteConfirmOverlay.Visible = true
	end)

	deleteConfirmNoButton.Activated:Connect(function()
		deleteConfirmOverlay.Visible = false
	end)

	deleteConfirmYesButton.Activated:Connect(function()
		deleteConfirmOverlay.Visible = false
		local data = selectedShelfPlacementData
		if not data or not data.MovingModel then
			return
		end
		local deleteFunction = ReplicatedStorage:FindFirstChild("DeleteBuildObject")
		if not deleteFunction or not deleteFunction:IsA("RemoteFunction") then
			showPlacementFeedback("Delete is unavailable right now.")
			return
		end
		local ok, deleted, message = pcall(function()
			return deleteFunction:InvokeServer(data.MovingModel)
		end)
		if ok and deleted then
			clearSelectedShelfPreview(false)
		else
			showPlacementFeedback(if ok and message then message else "Could not delete this object.")
		end
	end)

	placeShelfButton.Activated:Connect(function()
		local data = selectedShelfPlacementData
		if not data then
			return
		end
		local placeFunction = ReplicatedStorage:FindFirstChild("PlaceBuildShelf")
		if not placeFunction or not placeFunction:IsA("RemoteFunction") then
			return
		end
		local endOffset = getTallWallGridEndOffset(data.ItemName, data.RotationY, data.SourceBoundsRotation)
		local keepPlacementPreview = (
			data.ItemName == "Wooden Tall Wall" or data.ItemName == "Wooden Short Wall" or data.ItemName == "Tatami Floor"
		) and data.MovingModel == nil
		local surfacePosition = if data.BoundTallWall then data.BoundsCenter else Vector3.new(
			data.BoundsCenter.X - endOffset.X,
			data.FloorPart.Position.Y + data.FloorPart.Size.Y / 2,
			data.BoundsCenter.Z - endOffset.Z
		)
		local ok, placed, message = pcall(function()
			return placeFunction:InvokeServer(
				data.ItemName,
				surfacePosition,
				data.RotationY,
				data.MovingModel,
				data.BoundTallWall,
				data.BoundTallWall ~= nil,
				data.ColorIndex
			)
		end)
		if ok and placed then
			if not keepPlacementPreview then
				clearSelectedShelfPreview(true)
			end
		elseif ok and message then
			warn(tostring(data.ItemName) .. " placement failed: " .. tostring(message))
			showPlacementFeedback(message)
		elseif not ok then
			showPlacementFeedback("Placement failed. Try again.")
		end
	end)
	local function setBuildModeVisible(isVisible)
		local plot = getOwnedPlot()
		local isInsideOwnedPlot = plot ~= nil and isPlayerInsidePlot(plot)
		local isInsideFurnitureArea = isPlayerInsideFurnitureArea()
		local canEnterBuildMode = isInsideOwnedPlot or isInsideFurnitureArea
		isBuildModeOpen = isVisible and canEnterBuildMode
		player:SetAttribute("BuildModeOpen", isBuildModeOpen)
		setBuildModeDaylight(isBuildModeOpen)
		if not isBuildModeOpen then
			isCategoryPanelHidden = false
		end
		updateCategoryPanelVisibility()
		setFurnitureAreaGridVisible(isBuildModeOpen and isInsideFurnitureArea)
		updateShelfGridVisibility()
		if isBuildModeOpen then
			if isInsideOwnedPlot then
				createBuildGrid(plot)
			else
				clearBuildGrid()
			end
		else
			clearSelectedShelfPreview()
			clearBuildGrid()
		end
	end

	singleWoodenShelfTile.Activated:Connect(function()
		spawnSelectedShelfPreview("Single Wooden Shelf")
	end)
	doubleWoodenShelfTile.Activated:Connect(function()
		spawnSelectedShelfPreview("Double Wooden Shelf")
	end)
	squareWoodenTableTile.Activated:Connect(function()
		spawnSelectedShelfPreview("Square Wooden Table")
	end)
	smallTableTile.Activated:Connect(function()
		spawnSelectedShelfPreview("Small Table")
	end)
	woodenChairTile.Activated:Connect(function()
		spawnSelectedShelfPreview("Wooden Chair")
	end)
	sittingCushionTile.Activated:Connect(function()
		spawnSelectedShelfPreview("Sitting Cushion")
	end)
	lanternTile.Activated:Connect(function()
		spawnSelectedShelfPreview("Lantern")
	end)
	tableLampTile.Activated:Connect(function()
		spawnSelectedShelfPreview("Table Lamp")
	end)
	ceilingLightTile.Activated:Connect(function()
		spawnSelectedShelfPreview("Ceiling Light")
	end)
	woodenTallWallTile.Activated:Connect(function()
		spawnSelectedShelfPreview("Wooden Tall Wall")
	end)
	woodenShortWallTile.Activated:Connect(function()
		spawnSelectedShelfPreview("Wooden Short Wall")
	end)
	tatamiFloorTile.Activated:Connect(function()
		spawnSelectedShelfPreview("Tatami Floor")
	end)
	woodenWindowTile.Activated:Connect(function()
		spawnSelectedShelfPreview("Wooden Grid Door")
	end)
	woodenGlassWindowTile.Activated:Connect(function()
		spawnSelectedShelfPreview("Wooden Sliding Glass Window")
	end)
	woodenDoorTile.Activated:Connect(function()
		spawnSelectedShelfPreview("Wooden Door")
	end)

	buildModeButton.Activated:Connect(function()
		setBuildModeVisible(not isBuildModeOpen)
	end)
	toggleCategoryVisibilityButton.Activated:Connect(function()
		isCategoryPanelHidden = not isCategoryPanelHidden
		updateCategoryPanelVisibility()
	end)
	closeBuildModeButton.Activated:Connect(function()
		setBuildModeVisible(false)
	end)

	local function updateBuildModePlotVisibility()
		local insideFurnitureArea = isPlayerInsideFurnitureArea()
		setFurnitureAreaGridVisible(insideFurnitureArea and isBuildModeOpen)
		updateShelfGridVisibility()
		local plot = getOwnedPlot()
		local isInsideOwnedPlot = plot ~= nil and isPlayerInsidePlot(plot)
		local isInsideFurniture = isPlayerInsideFurnitureArea()
		local canBuildHere = isInsideOwnedPlot or isInsideFurniture
		local hiddenForTutorial = buildModeButton:GetAttribute("HiddenForCleaningTutorial") == true
		local forceVisibleForTutorial = buildModeButton:GetAttribute("ForceVisibleForTutorial") == true
		buildModeButton.Visible = (canBuildHere or forceVisibleForTutorial) and not hiddenForTutorial
		if not canBuildHere then
			setBuildModeVisible(false)
		elseif buildModePanel.Visible then
			if isInsideOwnedPlot then
				createBuildGrid(plot)
			else
				clearBuildGrid()
			end
		end
	end

	player:GetAttributeChangedSignal("ClaimedPlot"):Connect(updateBuildModePlotVisibility)
	buildModeButton:GetAttributeChangedSignal("HiddenForCleaningTutorial"):Connect(updateBuildModePlotVisibility)
	player.CharacterAdded:Connect(function()
		task.defer(updateBuildModePlotVisibility)
	end)
	local visibilityUpdateElapsed = 0
	RunService.Heartbeat:Connect(function(deltaTime)
		visibilityUpdateElapsed += deltaTime
		if visibilityUpdateElapsed >= 0.15 then
			visibilityUpdateElapsed = 0
			updateBuildModePlotVisibility()
		end
	end)
	updateBuildModePlotVisibility()


end

return BuildMode
