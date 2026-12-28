local BuildMode = {}
local function buildBlocked(plot)
	if plot:GetAttribute("ShopOpen") ~= false then
		return "Close the shop at the computer before building."
	end
	if (plot:GetAttribute("ActiveCustomerVisits") or 0) > 0 then
		return "Wait for customers to leave or use Empty Shop at the computer."
	end
	return nil
end

-- Only the builder hides staff. Restore carried objects when they leave the staff folder.
local staffFolder
local connections = {}
local hidden = {}
local function restoreStaffItem(item)
	local state = hidden[item]
	if state then
		hidden[item] = nil
		item[state.property] = state.value
	end
end

local function hideStaffItem(item)
	if hidden[item] or not staffFolder or not item:IsDescendantOf(staffFolder) then return end
	local property, value
	if item:IsA("BasePart") or item:IsA("Decal") then
		property, value = "LocalTransparencyModifier", 1
	elseif item:IsA("BillboardGui") or item:IsA("SurfaceGui") or item:IsA("Highlight")
		or item:IsA("ParticleEmitter") or item:IsA("Beam") or item:IsA("Trail") then
		property, value = "Enabled", false
	elseif item:IsA("Humanoid") then
		property, value = "DisplayDistanceType", Enum.HumanoidDisplayDistanceType.None
	else
		return
	end
	hidden[item] = {property = property, value = item[property]}
	item[property] = value
end

local function updateHiddenStaff(folder)
	if folder == staffFolder then return end
	for _, connection in ipairs(connections) do connection:Disconnect() end
	table.clear(connections)
	for item in pairs(hidden) do restoreStaffItem(item) end
	staffFolder = folder
	if folder then
		connections[1] = folder.DescendantAdded:Connect(hideStaffItem)
		connections[2] = folder.DescendantRemoving:Connect(restoreStaffItem)
		for _, item in ipairs(folder:GetDescendants()) do hideStaffItem(item) end
	end
end
local ShelfStack
local FloorTiles
local WoodGrain, WallPath

local function isWindow(name)
	return name == "Wooden Grid Door" or name == "Wooden Sliding Glass Window"
end

local function colorPreview(model, color)
	local highlight = model:FindFirstChild("BuildPlacementHighlight")
	if not highlight then
		highlight = Instance.new("Highlight")
		highlight.Name = "BuildPlacementHighlight"
		highlight.Adornee = model
		highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		highlight.FillTransparency = 0.87
		highlight.OutlineTransparency = 0.1
		highlight.Parent = model
	end
	highlight.FillColor = color
	highlight.OutlineColor = color
end

local function showPlacementState(data, preview, cells, valid)
	local color = if valid then Color3.fromRGB(72, 255, 120) else Color3.fromRGB(255, 58, 58)
	if data.FloorBounds then
		local overlay = data.FloorOverlay
		if not overlay then
			overlay = Instance.new("Part")
			overlay.Name = "FloorPlacementHighlight"
			overlay.Anchored = true
			overlay.CanCollide = false
			overlay.CanQuery = false
			overlay.CanTouch = false
			overlay.CastShadow = false
			overlay.Material = Enum.Material.Neon
			overlay.Transparency = 0.92
			data.FloorOverlay = overlay
		end
		local b, size = data.FloorBounds, FloorTiles.Size
		overlay.Size = Vector3.new((b.West + b.East + 1) * size - 0.04, 0.02, (b.North + b.South + 1) * size - 0.04)
		overlay.Position = data.BoundsCenter + Vector3.new((b.East - b.West) * size / 2,
			data.BoundsSize.Y / 2 + 0.02, (b.South - b.North) * size / 2)
		local offsets = data.FloorOffsets
		local partial = offsets and #offsets < (b.West + b.East + 1) * (b.North + b.South + 1)
		if partial then
			overlay.Size = Vector3.new(size - 0.04, 0.02, size - 0.04)
			overlay.Position = data.BoundsCenter + offsets[1] + Vector3.yAxis * (data.BoundsSize.Y / 2 + 0.02)
		end
		overlay.Color = color
		overlay.Parent = workspace
		local extras = data.FloorOverlayCopies
		local count = if partial then #offsets - 1 else 0
		for i = 1, count do
			local part = extras[i] or overlay:Clone()
			extras[i] = part
			part.Color = color
			part.Position = overlay.Position + offsets[i + 1] - offsets[1]
			part.Parent = workspace
		end
		for i = #extras, count + 1, -1 do
			extras[i]:Destroy()
			extras[i] = nil
		end
		return
	end
	colorPreview(preview, color)
	for _, corner in ipairs(data.Corners) do colorPreview(corner, color) end
	for _, cell in ipairs(cells) do cell.Color = color end
end

local function updateFloorCopies(data, preview)
	local copies = data.FloorCopies
	local offsets = data.FloorOffsets or {Vector3.zero}
	local pivot = data.FloorOriginPivot or preview:GetPivot()
	preview:PivotTo(pivot + offsets[1])
	for i = 1, #offsets - 1 do
		local offset = offsets[i + 1]
		local tile = copies[i]
		if not tile then
			tile = preview:Clone()
			tile.Name = "FloorExtensionPreview"
			copies[i] = tile
		end
		tile:PivotTo(pivot + offset)
		if not tile.Parent then tile.Parent = workspace end
	end
	for i = #copies, #offsets, -1 do
		copies[i]:Destroy()
		copies[i] = nil
	end
end

local function positionFloorArrow(camera, button, data, sign, angle)
	local center = data.BoundsCenter
	local corner = FloorTiles.corner(center, data.FloorBounds, sign)
	local point = camera:WorldToScreenPoint(corner)
	local inner = camera:WorldToScreenPoint(corner - sign)
	local outward = Vector2.new(point.X - inner.X, point.Y - inner.Y)
	if outward.Magnitude < 0.01 then outward = Vector2.new(sign.X, sign.Z) end
	outward = outward.Unit
	local viewport = camera.ViewportSize
	button.Visible = point.Z > 0
	button.Position = UDim2.fromOffset(
		math.clamp(point.X + outward.X * 32, 24, math.max(24, viewport.X - 24)),
		math.clamp(point.Y + outward.Y * 32, 24, math.max(24, viewport.Y - 60))
	)
	button.Rotation = math.deg(math.atan2(outward.Y, outward.X)) - angle
end

local function resizeFloor(data, sign, initial, dx, dz)
	local xKey = if sign.X < 0 then "West" else "East"
	local zKey = if sign.Z < 0 then "North" else "South"
	local bounds = table.clone(initial)
	local xGoal = math.max(0, initial[xKey] + dx)
	local zGoal = math.max(0, initial[zKey] + dz)
	bounds[xKey] = math.min(initial[xKey], xGoal)
	bounds[zKey] = math.min(initial[zKey], zGoal)
	-- Grow each edge independently so one blocked edge doesn't stop the other.
	for _, key in ipairs({xKey, zKey}) do
		local goal = if key == xKey then xGoal else zGoal
		local low, high = bounds[key], goal
		while low < high do
			local mid = math.ceil((low + high) / 2)
			bounds[key] = mid
			if FloorTiles.fits(data.BoundsCenter, bounds, data.GroundFloors) then
				low = mid
			else
				high = mid - 1
			end
		end
		bounds[key] = low
	end
	if bounds[xKey] == data.FloorBounds[xKey] and bounds[zKey] == data.FloorBounds[zKey] then return false end
	data.FloorBounds = bounds
	return true
end

local function dragFloorCorner(data, drag, position, camera)
	local delta = Vector2.new(position.X, position.Y) - drag.Start
	if not drag.Moved and delta.Magnitude < 7 then return false end
	drag.Moved = true
	local screen = drag.ScreenTip + delta
	local ray = camera:ScreenPointToRay(screen.X, screen.Y)
	if math.abs(ray.Direction.Y) < 0.001 then return false end
	local distance = (drag.Corner.Y - ray.Origin.Y) / ray.Direction.Y
	if distance <= 0 then return false end
	local offset = ray.Origin + ray.Direction * distance - drag.Corner
	return resizeFloor(data, drag.Sign, drag.Initial,
		math.round(offset.X * drag.Sign.X / FloorTiles.Size), math.round(offset.Z * drag.Sign.Z / FloorTiles.Size))
end

local function loadWallHelpers()
	if WoodGrain and WallPath then return true end
	local storage = game:GetService("ReplicatedStorage")
	local grain = storage:FindFirstChild("BuildWallGrain")
	local path = storage:FindFirstChild("BuildWallPath")
	if not grain or not path then return false end
	WoodGrain = require(grain)
	WallPath = require(path)
	return true
end

local function wallFloorAt(data, point)
	for _, floor in ipairs(data.GroundFloors) do
		local p = floor.CFrame:PointToObjectSpace(point)
		if math.abs(p.X) <= floor.Size.X / 2 + 0.001 and math.abs(p.Z) <= floor.Size.Z / 2 + 0.001 then
			return true
		end
	end
	return false
end

local function getWallPath(data)
	local frame = CFrame.new(data.BoundsCenter) * CFrame.Angles(0, data.RotationY, 0) * data.SourceBoundsRotation
	return WallPath.build(frame, data.WallLength, data.WallBefore, data.WallAfter, data.Turns,
		function(point) return wallFloorAt(data, point) end,
		data.PlacementArea:FindFirstChild("PlacedFurniture"), data.MovingModel, data.BoundsCenter.Y - data.BoundsSize.Y / 2)
end

-- Track the grabbed end even when the pointer leaves the button or turns a corner.
local function dragWallEnd(data, drag, position, camera, step)
	local delta = Vector2.new(position.X, position.Y) - drag.Start
	if not drag.Moved and delta.Magnitude < 7 then return false end
	drag.Moved = true
	local target = drag.ScreenTip + delta
	local key = drag.Key
	local countKey = "Wall" .. key
	local path = data.Path
	local changed = false
	-- Each accepted step must bring the projected tip closer to the pointer.
	-- Refresh the wood grain only once even when a fast swipe crosses many cells.
	for _ = 1, 64 do
		local tip = path.Tips[key]
		local screen = camera:WorldToScreenPoint(tip.Point)
		if screen.Z <= 0 then break end
		local origin = Vector2.new(screen.X, screen.Y)
		local difference = target - origin
		local steps = data.Turns[key] or ""
		local count = data[countKey] or 0
		local best, bestGain = nil, 0
		local function consider(code, direction)
			local point = tip.Point + direction * step
			if not wallFloorAt(data, point) then return end
			local projected = camera:WorldToScreenPoint(point)
			if projected.Z <= 0 then return end
			local offset = Vector2.new(projected.X, projected.Y) - origin
			local gain = difference:Dot(offset) - 0.6 * offset:Dot(offset)
			if gain > bestGain then
				best, bestGain = code, gain
			end
		end
		if drag.Choice then
			consider(drag.Choice, Vector3.yAxis:Cross(tip.Direction) * (if drag.Choice == "L" then 1 else -1))
		else
			if count > 0 or #steps > 0 then
				consider("Back", -tip.Direction)
			elseif data.WallLength == 4 and not data.MovingModel and not data.PreviewDoorAnchor then
				consider("Shrink", -tip.Direction)
			end
			if wallFloorAt(data, tip.Point + tip.Direction * step) then
				consider("S", tip.Direction)
			else
				local left = Vector3.yAxis:Cross(tip.Direction)
				consider("L", left)
				consider("R", -left)
			end
		end
		if not best then break end
		local oldCenter, oldLength = data.BoundsCenter, data.WallLength
		if best == "Shrink" then
			-- Keep the opposite end fixed while shortening the starter panel.
			data.BoundsCenter -= tip.Direction * (step / 2)
			data.WallLength = step
		elseif best == "Back" then
			if #steps > 0 then
				data.Turns[key] = steps:sub(1, -2)
			else
				data[countKey] = count - 1
			end
		elseif best == "S" and #steps == 0 then
			data[countKey] = count + 1
		else
			data.Turns[key] = steps .. best
		end
		local candidate, reason = getWallPath(data)
		if not candidate or reason then
			data[countKey], data.Turns[key] = count, steps
			data.BoundsCenter, data.WallLength = oldCenter, oldLength
			break
		end
		path = candidate
		changed = true
		drag.Choice = nil
		data.TurnChoice = nil
	end
	return changed
end

local function updateCorners(data, tint)
	local corners = data.Corners
	for i = 2, #data.Path.Runs do
		local run = data.Path.Runs[i]
		local model = corners[i - 1]
		if not model then
			model = data.WallTemplate:Clone()
			model.Name = "WallCornerPreview"
			for _, part in ipairs(model:GetDescendants()) do
				if part:IsA("BasePart") then
					part.Anchored = true
					part.CanCollide = false
					part.CanTouch = false
					part.CanQuery = false
				elseif part:IsA("BillboardGui") then
					part:Destroy()
				end
			end
			model.Parent = workspace
			corners[i - 1] = model
		end
		local plank = model:FindFirstChildWhichIsA("BasePart", true)
		local frame = CFrame.new(model:GetBoundingBox().Position) * plank.CFrame.Rotation
		local relative = frame:ToObjectSpace(model:GetPivot())
		for _, part in ipairs(model:GetChildren()) do
			if part:IsA("BasePart") then
				local color = part:GetAttribute("WallBaseColor") or part.Color
				part.Color = Color3.new(color.R * tint.R, color.G * tint.G, color.B * tint.B)
				if part.Size.X ~= run.Length then
					part.Size = Vector3.new(run.Length, part.Size.Y, part.Size.Z)
				end
			end
		end
		model:PivotTo(CFrame.new(run.Center) * CFrame.Angles(0, data.RotationY + run.Yaw, 0)
			* data.SourceBoundsRotation * relative)
	end
	for i = #corners, #data.Path.Runs, -1 do
		corners[i]:Destroy()
		corners[i] = nil
	end
end

local function wallArrowPosition(camera, button, tip, turn, leftButton)
	local direction = tip.Direction
	if turn then
		direction = Vector3.yAxis:Cross(direction) * (if turn == "L" then 1 else -1)
	end
	local point = camera:WorldToScreenPoint(tip.Point)
	local screen = camera:WorldToScreenPoint(tip.Point + direction) - point
	local unit = Vector2.new(screen.X, screen.Y)
	if unit.Magnitude < 0.01 then unit = Vector2.new(if leftButton then -1 else 1, 0) end
	unit = unit.Unit
	local viewport = camera.ViewportSize
	local x = math.clamp(point.X + unit.X * 40, 24, math.max(24, viewport.X - 24))
	local y = math.clamp(point.Y + unit.Y * 40, 24, math.max(24, viewport.Y - 60))
	button.Position = UDim2.fromOffset(x, y)
	button.Rotation = math.deg(math.atan2(unit.Y, unit.X)) + (if leftButton then 180 else 0)
	button.Visible = point.Z > 0
end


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
		tile:SetAttribute("ModelName", modelName)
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
		local previewClass = if thumbnailAssetId or modelName == "Straight Planks" then "ImageLabel"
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
		elseif modelName == "Straight Planks" then
			-- Use the actual tile's grain and joints for the catalog swatch.
			task.spawn(function()
				local folder = ReplicatedStorage:WaitForChild("ShelfPreviewModels")
				local base = folder:WaitForChild(modelName):WaitForChild("FloorBase")
				preview.BackgroundColor3 = base.Color
				local grain = base:FindFirstChild("FurnitureWoodGrain")
				if grain then
					preview.Image = grain.Texture
					preview.ImageTransparency = grain.Transparency
				end
				for _, stripe in ipairs(base:WaitForChild("PlankPattern"):GetChildren()) do
					local copy = stripe:Clone()
					copy.ZIndex = preview.ZIndex + 1
					if copy.Name == "LongSeam" then
						copy.Size = UDim2.new(1, 0, 0, 3)
					elseif copy.Name == "EndJoint" then
						copy.Size = UDim2.new(0, 3, stripe.Size.Y.Scale, 0)
					end
					copy.Parent = preview
				end
			end)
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
					-- Copy the actual wall geometry and its wood textures into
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
								if child:IsA("Texture") and child.Name == "FurnitureWoodGrain" then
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
	local floorItems = {
		createShelfItemTile("Tatami Floor", "Tatami Floor", UDim2.fromOffset(0, 42)),
		createShelfItemTile("Straight Planks", "Straight Planks", UDim2.fromOffset(120, 42)),
	}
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
		["Floor"] = floorItems,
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
			for _, tile in ipairs(floorItems) do tile.Visible = categoryName == "Floor" end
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
		for _, tile in ipairs(floorItems) do tile.Visible = false end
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
		local function addGridLine(floorPart, lineSize, localX, localZ)
			local line = Instance.new("Part")
			line.Name = "BuildGridLine"
			line.Anchored = true
			line.CanCollide = false
			line.CanTouch = false
			line.CanQuery = false
			line.Material = Enum.Material.Neon
			line.Color = Color3.new(1, 1, 1)
			line.Transparency = 0.3
			line.Size = lineSize
			line.CFrame = floorPart.CFrame * CFrame.new(localX, floorPart.Size.Y / 2 + 0.035, localZ)
			line.Parent = gridFolder
		end

		local requiredProgressBySquare = {
			Square1 = 0,
			Square2 = 2,
			Square3 = 1,
			Square4 = 3,
		}
		for _, square in ipairs(plot:GetChildren()) do
			local floorPart = square:FindFirstChild("SquareFloor")
			local requiredProgress = requiredProgressBySquare[square.Name]
			if floorPart and floorPart:IsA("BasePart")
				and requiredProgress ~= nil and spaceProgress >= requiredProgress then
				local halfFloorX = floorPart.Size.X / 2
				local halfFloorZ = floorPart.Size.Z / 2
				local lineCountX = math.floor(floorPart.Size.X / buildGridCellSize + 0.001)
				local lineCountZ = math.floor(floorPart.Size.Z / buildGridCellSize + 0.001)
				for index = 0, lineCountX do
					local localX = -halfFloorX + index * buildGridCellSize
					addGridLine(
						floorPart,
						Vector3.new(0.035, 0.025, floorPart.Size.Z),
						localX,
						0
					)
				end
				for index = 0, lineCountZ do
					local localZ = -halfFloorZ + index * buildGridCellSize
					addGridLine(
						floorPart,
						Vector3.new(floorPart.Size.X, 0.025, 0.035),
						0,
						localZ
					)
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
			if placementFeedbackToken == token and (selectedShelfPreview or not isBuildModeOpen) then
				placementInstruction.Visible = false
			end
		end)
	end
	local function getPlacementBoundsSize(itemName, boundsSize)
		if itemName == "Sitting Cushion" then
			return Vector3.new(2, boundsSize.Y, 2)
		elseif itemName == "Checkout Counter" then
			-- One 2-stud row on each side plus the counter's two depth rows.
			return Vector3.new(6, boundsSize.Y, 8)
		elseif itemName == "Single Wooden Shelf" then
			return Vector3.new(2, boundsSize.Y, 4)
		elseif itemName == "Double Wooden Shelf" then
			return Vector3.new(2, boundsSize.Y, 6)
		elseif itemName == "Wooden Tall Wall" or itemName == "Wooden Short Wall" then
			return Vector3.new(4, boundsSize.Y, 0.1)
		end
		return boundsSize
	end
	local function getPlacementFootprint(itemName, placementRotation, placementBoundsSize)
		if itemName == "Sitting Cushion" then
			return 2, 2
		end
		if itemName == "Wooden Tall Wall" or itemName == "Wooden Short Wall" then
			-- Only the wall centerline needs floor support, including at plot edges.
			local widthAxis = placementRotation.RightVector
			if math.abs(widthAxis.X) >= math.abs(widthAxis.Z) then
				return placementBoundsSize.X, 0
			end
			return 0, placementBoundsSize.X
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
	local function isWallBuildItem(itemName)
		return itemName == "Wooden Tall Wall" or itemName == "Wooden Short Wall"
	end
	local function stackingShelf(itemName, surface)
		return surface and surface.Name == "Top" and ShelfStack and ShelfStack.isShelf(itemName)
	end
	local function snapOnSurface(data, surface, hit, width, depth)
		if stackingShelf(data.ItemName, surface) then
			-- Shelf boards run along local Z even after rotating the lower shelf.
			local limit = math.max(0, (surface.Size.Z - data.PlacementBoundsSize.Z) / 2)
			return 0, math.clamp(math.round(hit.Z), -limit, limit)
		end
		return snapTableCoordinate(hit.X, surface.Size.X, width), snapTableCoordinate(hit.Z, surface.Size.Z, depth)
	end
	local function isPositionOnBuildFloor(floorPart, position, isWall)
		local localPosition = floorPart.CFrame:PointToObjectSpace(position)
		local tolerance = if isWall or floorPart.Name == "Top" then 0.001 else 0
		return math.abs(localPosition.X) <= floorPart.Size.X / 2 + tolerance
			and math.abs(localPosition.Z) <= floorPart.Size.Z / 2 + tolerance
	end
	local function getGroundFloorBounds(groundFloors, fallbackFloor, _allowOuterWallBuildGrid)
		local minX, maxX = math.huge, -math.huge
		local minZ, maxZ = math.huge, -math.huge
		for _, groundFloor in ipairs(groundFloors) do
			for _, xSign in ipairs({-1, 1}) do
				for _, zSign in ipairs({-1, 1}) do
					local corner = groundFloor.CFrame:PointToWorldSpace(Vector3.new(
						xSign * groundFloor.Size.X / 2,
						0,
						zSign * groundFloor.Size.Z / 2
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
		button.Position = UDim2.new(0, x, 1, -50)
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
		if itemName == "Sitting Cushion" or part:GetAttribute("IsPlacedShelfBook") or part:GetAttribute("IsTableBook") then
			return false
		end
		return not woodOnlyColorItems[itemName] or part.Material == Enum.Material.Wood or part:GetAttribute("WoodFinish")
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
	local applyAll = Instance.new("TextButton")
	applyAll.Name = "ApplyColorToAll"
	applyAll.Position = UDim2.fromOffset(0, 42)
	applyAll.Size = UDim2.fromOffset(264, 36)
	applyAll.BackgroundTransparency = 1
	applyAll.Text = "Apply to All"
	applyAll.Font = Enum.Font.GothamBold
	applyAll.TextSize = 15
	applyAll.TextColor3 = Color3.fromRGB(119, 45, 83)
	applyAll.ZIndex = 42
	applyAll.Parent = objectColorSelector
	do
		local box = Instance.new("TextLabel")
		box.Position = UDim2.fromOffset(46, 8)
		box.Size = UDim2.fromOffset(20, 20)
		box.Font = Enum.Font.GothamBold
		box.TextSize = 17
		box.TextColor3 = Color3.new(1, 1, 1)
		box.ZIndex = 43
		box.Parent = applyAll
		Instance.new("UICorner", box).CornerRadius = UDim.new(0, 4)
		local outline = Instance.new("UIStroke", box)
		outline.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		outline.Color = Color3.fromRGB(217, 89, 145)
		local function refreshCheck()
			local checked = applyAll:GetAttribute("Checked") == true
			box.Text = if checked then "✓" else ""
			box.BackgroundColor3 = if checked then Color3.fromRGB(217, 89, 145) else Color3.new(1, 1, 1)
		end
		applyAll:GetAttributeChangedSignal("Checked"):Connect(refreshCheck)
		applyAll.Activated:Connect(function()
			if selectedShelfPlacementData and not selectedShelfPlacementData.Placing then
				applyAll:SetAttribute("Checked", not applyAll:GetAttribute("Checked"))
			end
		end)
		refreshCheck()
	end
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
				if data.Path then updateCorners(data, objectColorTints[index]) end
				if data.FloorCopies then
					for _, tile in ipairs(data.FloorCopies) do tile:Destroy() end
					table.clear(data.FloorCopies)
					updateFloorCopies(data, selectedShelfPreview)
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
					windowPreviewWallPanels[panel] = {
						Transparency = panel.Transparency,
						LocalTransparencyModifier = panel.LocalTransparencyModifier,
						CanCollide = panel.CanCollide,
						CanTouch = panel.CanTouch,
						CanQuery = panel.CanQuery,
					}
				end
				panel.Transparency = if isOpen then 1 else 0
				panel.LocalTransparencyModifier = 0
				panel.CanCollide = not isOpen
				panel.CanTouch = not isOpen
				panel.CanQuery = not isOpen
				WoodGrain.syncWall(panel)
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
					(isWindow(data.ItemName) and table.find(data.WindowWalls, panel.Parent) ~= nil
						and panel.Name == "WindowOpeningPanel")
					or isDoorOpeningPanel
				)
				if placedSuccessfully then
					panel.Transparency = if isOpen then 1 else 0
					panel.LocalTransparencyModifier = 0
					panel.CanCollide = not isOpen
					panel.CanTouch = not isOpen
					panel.CanQuery = not isOpen
				else
					panel.Transparency = savedState.Transparency
					panel.LocalTransparencyModifier = savedState.LocalTransparencyModifier
					panel.CanCollide = savedState.CanCollide
					panel.CanTouch = savedState.CanTouch
					panel.CanQuery = savedState.CanQuery
				end
				WoodGrain.syncWall(panel)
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
				and (descendant.Name == "TabletopBuildGrid" or descendant.Name == "FloorTileBuildGrid") then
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
			and (descendant.Name == "TabletopBuildGrid" or descendant.Name == "FloorTileBuildGrid") then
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
			for object, enabled in pairs(data.HiddenEffects or {}) do
				if object.Parent then object.Enabled = enabled end
			end
			for part, transparency in pairs(data.HiddenOriginalParts) do
				if part.Parent then
					part.LocalTransparencyModifier = transparency
				end
			end
		end
		if data and data.Corners then
			for _, corner in ipairs(data.Corners) do corner:Destroy() end
		end
		if data and data.FloorOverlay then data.FloorOverlay:Destroy() end
		if data and data.FloorOverlayCopies then
			for _, part in ipairs(data.FloorOverlayCopies) do part:Destroy() end
		end
		if data and data.FloorCopies then
			for _, tile in ipairs(data.FloorCopies) do tile:Destroy() end
		end
		shelfMoveUpButton.Rotation = 0
		shelfMoveDownButton.Rotation = 0
		shelfMoveLeftButton.Rotation = 0
		shelfMoveRightButton.Rotation = 0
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
	-- Keep the original section as the anchor when extending either end.
	local function wallRun(data)
		local before, after = data.WallBefore or 0, data.WallAfter or 0
		local axis = (CFrame.Angles(0, data.RotationY, 0) * data.SourceBoundsRotation).RightVector
		local offset = (after - before) * buildGridCellSize / 2
		return axis, data.BoundsCenter + axis * offset, data.WallLength + (before + after) * buildGridCellSize
	end
	local function refreshSelectedShelfPreviewCore()
		local data = selectedShelfPlacementData
		if not selectedShelfPreview or not data then
			return
		end
		local centerCFrame = CFrame.new(data.BoundsCenter) * CFrame.Angles(0, data.RotationY, 0)
		local targetBoundsCFrame = centerCFrame * data.SourceBoundsRotation
		local seatBlocked = false
		if data.ItemName == "Wooden Chair" or data.ItemName == "Sitting Cushion" then
			local helper = ReplicatedStorage:FindFirstChild("BuildChairAlignment")
			if helper then
				local center = require(helper)(data.PlacementArea:FindFirstChild("PlacedFurniture"),
					data.MovingModel, targetBoundsCFrame.Position, data.ItemName)
				targetBoundsCFrame = CFrame.new(center) * targetBoundsCFrame.Rotation
			end
		end
		if data.ItemName == "Sitting Cushion" or data.ItemName == "Wooden Chair" then
			local helper = ReplicatedStorage:FindFirstChild("BuildSeatPlacement")
			if helper then
				local snap
				snap, seatBlocked = require(helper)(data.PlacementArea:FindFirstChild("PlacedFurniture"),
					data.ItemName, data.MovingModel, data.BoundsCenter, targetBoundsCFrame, data.PlacementBoundsSize,
					data.SourceBoundsRotation, data.FloorPart.Position.Y + data.FloorPart.Size.Y / 2, data.GridOriginX, data.GridOriginZ,
					selectedShelfPreview)
				if snap then targetBoundsCFrame = snap.Target end
			end
		end
		if isWallBuildItem(data.ItemName) then
			local _, center, length = wallRun(data)
			targetBoundsCFrame = CFrame.new(center) * targetBoundsCFrame.Rotation
			for part in pairs(data.PreviewOriginalColors) do
				if part.Size.X ~= length then
					part.Size = Vector3.new(length, part.Size.Y, part.Size.Z)
				end
			end
		end
		selectedShelfPreview:PivotTo(targetBoundsCFrame * data.BoundsRelativeToPivot:Inverse())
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
		if isWallBuildItem(data.ItemName) then
			local _, _, length = wallRun(data)
			placementBoundsSize = Vector3.new(length, placementBoundsSize.Y, placementBoundsSize.Z)
		end
		selectedShelfDragHitbox.Size = placementBoundsSize
		local placementCheckCFrame = targetBoundsCFrame
		selectedShelfDragHitbox.CFrame = placementCheckCFrame
		if data.FloorBounds then
			local available, _, offsets = FloorTiles.available(data.BoundsCenter, data.FloorBounds, data.GroundFloors,
				data.PlacementArea:FindFirstChild("PlacedFurniture"), data.MovingModel)
			data.FloorOffsets = offsets
			data.FloorOriginPivot = selectedShelfPreview:GetPivot()
			updateFloorCopies(data, selectedShelfPreview)
			showPlacementState(data, selectedShelfPreview, selectedShelfGridCells, available and not data.OutsideFloor)
			if updateShelfArrowPositions then updateShelfArrowPositions() end
			return
		end

		local footprintX, footprintZ = getPlacementFootprint(data.ItemName, targetBoundsCFrame, placementBoundsSize)
		local overlapParams = OverlapParams.new()
		overlapParams.FilterType = Enum.RaycastFilterType.Include
		local overlapArea = data.PlacementArea
		if overlapArea and (overlapArea.Name == "Furnitures" or overlapArea.Name == "Book Products Area") then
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
		local isSafePlacement = not seatBlocked
		local isWallItem = data.ItemName == "Wooden Tall Wall" or data.ItemName == "Wooden Short Wall"
		if isWallItem then
			local reason
			data.Path, reason = getWallPath(data)
			isSafePlacement = data.Path ~= nil and reason == nil
			if data.Path then updateCorners(data, objectColorTints[data.ColorIndex]) end
		end
		local coverageSurfaces = if data.SupportTableTop then {data.SupportTableTop} else data.GroundFloors or data.Floors
		local stacked = stackingShelf(data.ItemName, data.SupportTableTop)
		local samples = {
			Vector2.new(-footprintX / 2, -footprintZ / 2),
			Vector2.new(-footprintX / 2, footprintZ / 2),
			Vector2.new(footprintX / 2, -footprintZ / 2),
			Vector2.new(footprintX / 2, footprintZ / 2),
		}
		local attached = data.BoundTallWall ~= nil and (isWindow(data.ItemName) or data.ItemName == "Wooden Door")
		if isWallItem or attached then table.clear(samples) end
		if stacked then
			isSafePlacement = isSafePlacement and ShelfStack.fits(data.SupportTableTop, targetBoundsCFrame, placementBoundsSize)
			table.clear(samples)
		end
		if attached then
			local window = isWindow(data.ItemName)
			local supports, center = WallPath.openingWalls(data.PlacementArea:FindFirstChild("PlacedFurniture"),
				data.BoundTallWall, if window then data.OriginalWindowWalls else data.OriginalDoorWalls, data.BoundsCenter, window)
			isSafePlacement = supports ~= nil and math.abs(center.X - data.BoundsCenter.X) < 0.1
				and math.abs(center.Z - data.BoundsCenter.Z) < 0.1
		elseif isWindow(data.ItemName) then
			isSafePlacement = false
		end
		if data.IncompleteDoorWall or data.OutsideFloor or (data.ItemName == "Ceiling Light" and data.SupportTableTop)
			or (isWallItem and data.MovingModel and data.WallLength == 2 and data.MovingModel:GetAttribute("HasWindow")) then
			isSafePlacement = false
		end
		for _, corner in ipairs(samples) do
			local cornerPosition = targetBoundsCFrame.Position + Vector3.new(corner.X, 0, corner.Y)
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
		local allowsObjectOverlap = attached or data.FloorBounds ~= nil
			or data.ItemName == "Wooden Grid Door" or data.ItemName == "Wooden Sliding Glass Window"
			or isWallItem
		if overlapArea and not allowsObjectOverlap and isSafePlacement then
			for _, part in ipairs(Workspace:GetPartBoundsInBox(placementCheckCFrame, overlapSize, overlapParams)) do
				if stacked and ShelfStack.canTouch(part, placementCheckCFrame, placementBoundsSize, data.SupportTableTop) then continue end
				local partOfSmallTable = data.ItemName == "Sitting Cushion" and part:FindFirstAncestor("Small Table") ~= nil
				local partOfSittingCushion = data.ItemName == "Small Table" and part:FindFirstAncestor("Sitting Cushion") ~= nil
				local partOfChairTablePair = (data.ItemName == "Square Wooden Table" and part:FindFirstAncestor("Wooden Chair") ~= nil)
					or (data.ItemName == "Wooden Chair" and part:FindFirstAncestor("Square Wooden Table") ~= nil)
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
				local partOfFloor = part:FindFirstAncestor("Tatami Floor") ~= nil
					or part:FindFirstAncestor("Straight Planks") ~= nil
				local isPlotBoundaryPart = data.PlacementArea ~= nil
					and data.PlacementArea.Name ~= "Furnitures"
					and data.PlacementArea.Name ~= "Book Products Area"
					and part:IsDescendantOf(data.PlacementArea)
					and (part.Name == "PlotWallBarrier" or part.Name == "PlotLowWallCourse"
						or part.Name == "PlotLowWallJoint" or part.Name == "PlotWallJoint"
						or part.Name == "PlotGateBarrier")
				local besideWall = (partOfWoodWall or isPlotBoundaryPart) and loadWallHelpers()
					and WallPath.beside(part, placementCheckCFrame, placementBoundsSize, data.ItemName)
				local plotBoundaryOverlapAllowed = isPlotBoundaryPart and (besideWall or part.Size.X <= 0.11 or part.Size.Z <= 0.11)
				local wallOverlapAllowed = partOfWoodWall and (besideWall or (data.ItemName ~= "Checkout Counter"
					and (data.ItemName ~= "Wooden Door" or not part:FindFirstAncestor("Wooden Tall Wall"))))
				local partOfMovingModel = data.MovingModel ~= nil and part:IsDescendantOf(data.MovingModel)
				if data.CarriedLamps and data.CarriedLamps[part:FindFirstAncestor("Table Lamp")] then continue end
				if not partOfMovingModel and not partOfSmallTable and not partOfSittingCushion and not partOfChairTablePair and not wallOverlapAllowed and not partOfBoundDoorWall and not partOfWindow and not partOfDoor and not partOfFloor and not plotBoundaryOverlapAllowed
					and part.Name ~= "GrayFloor" and part.Name ~= "SquareFloor"
					and part.Name ~= "BuildGridLine" and part.Name ~= "FurnitureGridLine" then
					isSafePlacement = false
					break
				end
			end
		end

		if isSafePlacement and (data.ItemName == "Computer Table" or data.ItemName == "Checkout Counter"
			or data.ItemName == "Small Table" or data.ItemName == "Square Wooden Table") then
			local helper = ReplicatedStorage:FindFirstChild("BuildSeatPlacement")
			if helper then
				local floorY = data.FloorPart.Position.Y + data.FloorPart.Size.Y / 2
				if data.SupportTableTop then
					local highest = -math.huge
					for _, floor in ipairs(data.GroundFloors) do
						if isPositionOnBuildFloor(floor, data.BoundsCenter, false) then
							highest = math.max(highest, floor.Position.Y + floor.Size.Y / 2)
						end
					end
					if highest > -math.huge then floorY = highest end
				end
				local _, blocked = require(helper)(data.PlacementArea:FindFirstChild("PlacedFurniture"),
					data.ItemName, data.MovingModel, data.BoundsCenter, targetBoundsCFrame,
					placementBoundsSize, data.SourceBoundsRotation, floorY, data.GridOriginX, data.GridOriginZ)
				if blocked then isSafePlacement = false end
			end
		end
		local cellSize = 2
		local columns, rows
		if data.ItemName == "Checkout Counter" then
			columns = math.max(1, math.ceil(footprintX / cellSize - 0.001))
			rows = math.max(1, math.ceil(footprintZ / cellSize - 0.001))
		elseif isWallItem then
			columns, rows = if data.Path then #data.Path.Runs else 1, 1
		elseif data.ItemName == "Single Wooden Shelf" or data.ItemName == "Double Wooden Shelf" then
			columns = math.round(footprintX / cellSize)
			rows = math.round(footprintZ / cellSize)
		else
			columns = math.max(1, math.ceil(footprintX / cellSize - 0.001))
			rows = math.max(1, math.ceil(footprintZ / cellSize - 0.001))
		end
		local requiredCells = columns * rows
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
		showPlacementState(data, selectedShelfPreview, selectedShelfGridCells, isSafePlacement)
		local floorTopY = data.FloorPart.Position.Y + data.FloorPart.Size.Y / 2
		local isWoodenShelf = data.ItemName == "Single Wooden Shelf" or data.ItemName == "Double Wooden Shelf"
		local highlightHeight = if isWoodenShelf then 0.06 else 0.22
		local cellIndex = 0
		for column = 1, columns do
			for row = 1, rows do
				cellIndex += 1
				local cell = selectedShelfGridCells[cellIndex]
				if isWallItem and data.Path then
					local run = data.Path.Runs[cellIndex]
					cell.Size = Vector3.new(math.max(0.24, math.abs(run.Axis.X) * run.Length), 0.035,
						math.max(0.24, math.abs(run.Axis.Z) * run.Length))
					cell.Position = Vector3.new(run.Center.X, floorTopY + highlightHeight, run.Center.Z)
					continue
				end
				cell.Position = Vector3.new(
					targetBoundsCFrame.Position.X + (column - (columns + 1) / 2) * cellSize,
					floorTopY + highlightHeight,
					targetBoundsCFrame.Position.Z + (row - (rows + 1) / 2) * cellSize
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

		showPlacementState(data, selectedShelfPreview, selectedShelfGridCells, false)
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
		if not ShelfStack and (itemName == "Single Wooden Shelf" or itemName == "Double Wooden Shelf") then
			local module = ReplicatedStorage:FindFirstChild("BuildShelfStack")
			if module then ShelfStack = require(module) end
		end
		local isFloor = itemName == "Tatami Floor" or itemName == "Straight Planks"
		if isFloor and not FloorTiles then
			local module = ReplicatedStorage:FindFirstChild("BuildFloorTiles")
			if not module then
				showPlacementFeedback("Floor tools are still loading. Try again shortly.")
				return
			end
			FloorTiles = require(module)
		end
		if (isWallBuildItem(itemName) or itemName == "Wooden Door" or isWindow(itemName)) and not loadWallHelpers() then
			showPlacementFeedback("Wall tools are still loading. Try again shortly.")
			return
		end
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

		if itemName == "Ceiling Light" and existingModel then
			local selectionHitbox = existingModel:FindFirstChild("BuildModeCeilingLightSelectHitbox")
			if selectionHitbox then
				selectionHitbox:Destroy()
			end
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

		local measure = if ShelfStack then ShelfStack.bounds else shelfSource.GetBoundingBox
		local sourceBoundsCFrame, boundsSize = measure(shelfSource)
		if isWallBuildItem(itemName) then
			local plank = shelfSource:FindFirstChildWhichIsA("BasePart", true)
			sourceBoundsCFrame = CFrame.new(sourceBoundsCFrame.Position) * plank.CFrame.Rotation
		end
		local placementBoundsSize = getPlacementBoundsSize(itemName, boundsSize)
		local boundsRelativeToPivot = shelfSource:GetPivot():ToObjectSpace(sourceBoundsCFrame)
		local isWoodenWall = itemName == "Wooden Tall Wall" or itemName == "Wooden Short Wall"
		local isWindowItem = itemName == "Wooden Grid Door" or itemName == "Wooden Sliding Glass Window"
		local isDoorItem = itemName == "Wooden Door"
		local boundTallWall
		local windowWalls, originalWindowWalls, windowCenter = {}, {}, nil
		local originalDoorWalls = {}
		if isWindowItem then
			local folder = placementArea:FindFirstChild("PlacedFurniture")
			originalWindowWalls = WallPath.windowSupports(existingModel)
			local target = if existingModel then sourceBoundsCFrame.Position else rootPart.Position
			local nearest = if existingModel then math.huge else 12
			for _, candidate in ipairs(if existingModel then originalWindowWalls elseif folder then folder:GetChildren() else {}) do
				if candidate.Name == "Wooden Tall Wall" and (candidate:GetBoundingBox().Position - target).Magnitude <= nearest + 1 then
					local walls, center = WallPath.openingWalls(folder, candidate, originalWindowWalls, target, true)
					if walls and (center - target).Magnitude <= nearest then
						nearest = (center - target).Magnitude
						windowWalls, windowCenter, boundTallWall = walls, center, candidate
					end
				end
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
		if itemName == "Sitting Cushion" then
			initialRotationY = math.rad(math.round(math.deg(initialRotationY) / 90) * 90)
		end
		local forward = Vector3.new(rootPart.CFrame.LookVector.X, 0, rootPart.CFrame.LookVector.Z)
		if forward.Magnitude < 0.001 then
			forward = Vector3.new(0, 0, -1)
		else
			forward = forward.Unit
		end
		local frontPosition = if windowCenter then windowCenter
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
			local plotCenterX = tonumber(placementArea:GetAttribute("PlotCenterX")) or placementArea:GetPivot().Position.X
			local plotCenterZ = tonumber(placementArea:GetAttribute("PlotCenterZ")) or placementArea:GetPivot().Position.Z
			gridOriginX = plotCenterX - (tonumber(placementArea:GetAttribute("PlotWidth")) or 64) / 2
			gridOriginZ = plotCenterZ - (tonumber(placementArea:GetAttribute("PlotDepth")) or 64) / 2
		end
		local groundFloors = table.clone(floors)
		local tabletops = if isWoodenWall or isFloor or itemName == "Sitting Cushion"
			or itemName == "Wooden Chair"
			then {} else getBuildTabletops(placementArea)
		local carriedLamps
		if existingModel and buildTableNames[itemName] then
			local helper = ReplicatedStorage:FindFirstChild("BuildTabletopLamps")
			if helper then carriedLamps = require(helper)(existingModel, tabletops) end
			for index = #tabletops, 1, -1 do
				if tabletops[index]:IsDescendantOf(existingModel) then table.remove(tabletops, index) end
			end
		end
		-- Aim through nearby tabletops to reach the ground directly behind them.
		-- Collect carried lamps above before removing these placement surfaces.
		if itemName == "Small Table" or itemName == "Square Wooden Table"
			or itemName == "Computer Table" or itemName == "Checkout Counter" then
			tabletops = {}
		end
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
		local keepPosition = existingModel ~= nil
		local snappedX = if keepPosition then frontPosition.X else snapCenter(frontPosition.X, gridOriginX, initialFootprintX,
			minGroundX, maxGroundX,
			if itemName == "Wooden Tall Wall" or itemName == "Wooden Short Wall" then 0
				elseif itemName == "Lantern" then 0
				elseif itemName == "Table Lamp" then 1 else nil)
		local snappedZ = if keepPosition then frontPosition.Z else snapCenter(frontPosition.Z, gridOriginZ, initialFootprintZ,
			minGroundZ, maxGroundZ,
			if itemName == "Wooden Tall Wall" or itemName == "Wooden Short Wall" then 0
				elseif itemName == "Lantern" then 0
				elseif itemName == "Table Lamp" then 1 else nil)
		local floorTopY = floorPart.Position.Y + floorPart.Size.Y / 2
		local boundsCenter = if isWindowItem and boundTallWall
			then windowCenter
			else Vector3.new(snappedX, floorTopY
				+ (if itemName == "Ceiling Light" then 9.5 else boundsSize.Y / 2), snappedZ)

		clearSelectedShelfPreview()
		local preview = shelfSource:Clone()
		if carriedLamps and next(carriedLamps) then
			-- Lock the furniture pivot before adding the taller preview geometry.
			preview:PivotTo(shelfSource:GetPivot())
			for lamp, relativePivot in pairs(carriedLamps) do
				local copy = lamp:Clone()
				copy:PivotTo(preview:GetPivot() * relativePivot)
				copy.Parent = preview
			end
		end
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
		if (isWoodenWall or isFloor) and existingModel then
			selectedObjectColorIndex = existingModel:GetAttribute("BuildColorIndex") or 1
			refreshObjectColorSelection()
		end
		selectedShelfPlacementData = {
			FloorBounds = if isFloor then FloorTiles.new() else nil,
			FloorCopies = if isFloor then {} else nil,
			FloorOverlayCopies = if isFloor then {} else nil,
			Turns = {},
			Corners = {},
			WallTemplate = isWoodenWall and ((previewModels and previewModels:FindFirstChild(itemName)) or shelfSource),
			ItemName = itemName,
			BoundsCenter = boundsCenter,
			WallLength = shelfSource:GetAttribute("WallLength") or 4,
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
			CarriedLamps = carriedLamps,
			BoundTallWall = boundTallWall,
			WindowWalls = windowWalls,
			OriginalWindowWalls = originalWindowWalls,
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
				local alignmentX = (footprintX / 2) % buildGridCellSize
				local alignmentZ = (footprintZ / 2) % buildGridCellSize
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
		local floorTemplate = isFloor and previewModels and previewModels:FindFirstChild(itemName)
		for _, descendant in ipairs(preview:GetDescendants()) do
			if descendant:IsA("BasePart") then
				local floorPart = floorTemplate and floorTemplate:FindFirstChild(descendant.Name)
				selectedShelfPlacementData.PreviewOriginalColors[descendant] = descendant:GetAttribute("WallBaseColor")
					or (floorPart and floorPart.Color) or descendant.Color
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
		applyAll:SetAttribute("Checked", false)
		shelfControls.Size = UDim2.fromOffset(280, if objectColorSelector.Visible then 142 else 106)
		shelfControls.Visible = true
		rotateShelfButton.Visible = true
		placeShelfButton.Visible = true
		deleteShelfButton.Visible = existingModel ~= nil
		cancelShelfButton.Visible = true
		if isWindowItem then
			placementInstruction.Text = "Use 2 one-grid or 1 full tall wall"
			placementInstruction.Visible = true
		elseif isDoorItem then
			placementInstruction.Text = "Use 4 one-grid or 2 full tall walls"
			placementInstruction.Visible = true
		end
		if isWindowItem and boundTallWall then
			for _, wall in ipairs(windowWalls) do setPreviewWallPanelState(wall, true) end
		elseif isDoorItem then
			for _, wall in ipairs(originalDoorWalls) do
				setPreviewWallPanelState(wall, true, true)
			end
		end
		if existingModel then
			local hiddenOriginalParts = {}
			local hiddenEffects = {}
			for lamp in pairs(carriedLamps or {}) do
				for _, descendant in ipairs(lamp:GetDescendants()) do
					if descendant:IsA("BasePart") or descendant:IsA("Texture") then
						hiddenOriginalParts[descendant] = descendant.LocalTransparencyModifier
						descendant.LocalTransparencyModifier = 1
					elseif descendant:IsA("Light") then
						hiddenEffects[descendant] = descendant.Enabled
						descendant.Enabled = false
					end
				end
			end
			selectedShelfPlacementData.HiddenEffects = hiddenEffects
			for _, descendant in ipairs(existingModel:GetDescendants()) do
				if descendant:IsA("SurfaceGui") and (descendant.Name == "PlankPattern" or descendant.Name == "FloorTileBuildGrid") then
					hiddenEffects[descendant] = descendant.Enabled
					descendant.Enabled = false
				elseif descendant:IsA("BasePart") or descendant:IsA("Texture") then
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

	local function setWindowPreviewTarget(data, wall, hitPosition)
		local folder = data.PlacementArea:FindFirstChild("PlacedFurniture")
		local walls, center = WallPath.openingWalls(folder, wall, data.OriginalWindowWalls, hitPosition, true)
		if not walls then return false end
		for _, old in ipairs(data.WindowWalls) do
			if not table.find(walls, old) then setPreviewWallPanelState(old, false) end
		end
		for _, support in ipairs(walls) do setPreviewWallPanelState(support, true) end
		data.WindowWalls = walls
		data.BoundTallWall = wall
		data.SupportTableTop = nil
		data.SourceBoundsRotation = wall:FindFirstChildWhichIsA("BasePart", true).CFrame.Rotation
		data.BoundsCenter = center
		for _, floor in ipairs(data.GroundFloors) do
			if isPositionOnBuildFloor(floor, center, true) then
				data.FloorPart = floor
				break
			end
		end
		refreshSelectedShelfPreview()
		return true
	end

	local function setDoorPreviewTarget(data, primaryWall, hitPosition)
		local folder = data.PlacementArea:FindFirstChild("PlacedFurniture")
		local boundWalls, center = WallPath.openingWalls(folder, primaryWall, data.OriginalDoorWalls, hitPosition, false)
		if not boundWalls then
			return false
		end
		local oldWalls = data.PreviewDoorWalls or {}
		if #oldWalls == #boundWalls and table.find(oldWalls, boundWalls[1])
			and table.find(oldWalls, boundWalls[#boundWalls]) then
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
		-- The opening is centered between the outermost panels.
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
		for _, wall in ipairs(data.WindowWalls) do setPreviewWallPanelState(wall, false) end
		data.WindowWalls = {}
		data.BoundTallWall = nil
		data.SourceBoundsRotation = data.FreeSourceBoundsRotation
		data.SupportTableTop = nil
	end

	local function getWindowWallAtRay(data, ray)
		local placedFurniture = data.PlacementArea:FindFirstChild("PlacedFurniture")
		if not placedFurniture then
			return nil
		end
		local closestWall, closestHit
		local closestDistance = math.huge
		for _, wall in ipairs(placedFurniture:GetChildren()) do
			if wall:IsA("Model") and wall.Name == "Wooden Tall Wall" then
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
							if math.abs(localHit.X) <= (wall:GetAttribute("WallLength") or 4) / 2 + 0.15
								and math.abs(localHit.Y) <= wallBoundsSize.Y / 2 + 0.15
								and math.abs(localHit.Z) <= wallBoundsSize.Z / 2 + 0.5 then
								closestWall = wall
								closestHit = hitPosition
								closestDistance = distance
							end
						end
					end
				end
			end
		end
		return closestWall, closestHit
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

	-- Snap before testing coverage so the outer half of a perimeter line is selectable.
	local function positionWallOnGrid(data, point, keepAnchor)
		local step = buildGridCellSize
		local function snap(value, origin)
			return origin + math.round((value - origin) / step) * step
		end
		local target = Vector3.new(snap(point.X, data.GridOriginX), point.Y, snap(point.Z, data.GridOriginZ))
		local function floorAt(position)
			for _, floor in ipairs(data.GroundFloors) do
				if isPositionOnBuildFloor(floor, position, true) then
					return floor
				end
			end
			return nil
		end
		data.OutsideFloor = true
		if not floorAt(target) then
			if keepAnchor then return end
			-- Mouse and touch can overshoot the perimeter. Snap to the nearest
			-- unlocked square individually so a missing square stays off limits.
			local nearest = math.huge
			for _, floor in ipairs(data.GroundFloors) do
				local p = floor.CFrame:PointToObjectSpace(point)
				local half = floor.Size / 2
				local edge = floor.CFrame:PointToWorldSpace(Vector3.new(
					math.clamp(p.X, -half.X, half.X), p.Y, math.clamp(p.Z, -half.Z, half.Z)
				))
				local candidate = Vector3.new(snap(edge.X, data.GridOriginX), point.Y, snap(edge.Z, data.GridOriginZ))
				local distance = (candidate - point).Magnitude
				if distance < nearest and isPositionOnBuildFloor(floor, candidate, true) then
					target, nearest = candidate, distance
				end
			end
			if nearest == math.huge then return end
		end

		-- Follow the selected line across adjacent unlocked squares, stopping at gaps.
		local axis, _, length = wallRun(data)
		axis = Vector3.new(math.round(axis.X), 0, math.round(axis.Z))
		local function available(sign)
			for distance = step, length, step do
				if not floorAt(target + axis * (sign * distance)) then
					return distance - step
				end
			end
			return length
		end
		local left, right = available(-1), available(1)
		if left + right < length then return end
		-- Snap the start, since an odd number of cells has a center between grid lines.
		local anchorOffset = ((data.WallAfter or 0) - (data.WallBefore or 0)) * step / 2
		local desiredCenter = (point - target):Dot(axis) + (if keepAnchor then anchorOffset else 0)
		local start = math.round((desiredCenter - length / 2) / step) * step
		local shift = math.clamp(start, -left, right - length) + length / 2
		local anchor = target + axis * (shift - anchorOffset)
		local floor = floorAt(anchor)
		if not floor then return end
		data.OutsideFloor = false
		data.FloorPart = floor
		data.BoundsCenter = Vector3.new(anchor.X, floor.Position.Y + (floor.Size.Y + data.BoundsSize.Y) / 2, anchor.Z)
	end

	local function updateShelfPreviewFromPointer(pointerPosition)
		if selectedShelfPlacementData and selectedShelfPlacementData.TutorialLocked then
			return
		end
		local data = selectedShelfPlacementData
		if data then data.TurnChoice = nil end
		local camera = Workspace.CurrentCamera
		if not data or not camera then
			return
		end
		data.OutsideFloor = false
		local ray = camera:ScreenPointToRay(pointerPosition.X, pointerPosition.Y)
		if data.ItemName == "Wooden Tall Wall" and data.WallLength == 4 then
			local door, side = getDoorAtRay(data, ray)
			if door and setWallPreviewTargetAtDoor(data, door, side) then
				return
			elseif data.PreviewDoorAnchor then
				detachWallPreviewFromDoor(data)
			end
		elseif data.ItemName == "Wooden Door" then
			local wall, hitPosition = getWindowWallAtRay(data, ray)
			if data.IncompleteDoorWall then
				placementInstruction.Text = "Use 4 one-grid or 2 full tall walls"
			end
			data.IncompleteDoorWall = false
			if wall and setDoorPreviewTarget(data, wall, hitPosition) then
				return
			elseif wall then
				detachDoorPreviewFromWalls(data)
				data.IncompleteDoorWall = true
				data.BoundsCenter = wall:GetBoundingBox().Position + Vector3.new(0, (data.BoundsSize.Y - 10) / 2, 0)
				placementInstruction.Text = "Use 4 one-grid or 2 full unused tall walls"
				placementInstruction.Visible = true
				refreshSelectedShelfPreview()
				return
			elseif #(data.BoundDoorWalls or {}) > 0 then
				detachDoorPreviewFromWalls(data)
			end
		elseif data.ItemName == "Wooden Grid Door" or data.ItemName == "Wooden Sliding Glass Window" then
			local wall, hitPosition = getWindowWallAtRay(data, ray)
			if wall and setWindowPreviewTarget(data, wall, hitPosition) then return end
			if data.BoundTallWall then detachWindowPreviewFromWall(data) end
			if wall then
				data.BoundsCenter = wall:GetBoundingBox().Position
				data.SourceBoundsRotation = wall:FindFirstChildWhichIsA("BasePart", true).CFrame.Rotation
				refreshSelectedShelfPreview()
				return
			end
		end
		if data.Tabletops and #data.Tabletops > 0 then
			local tabletopRaycastParams = RaycastParams.new()
			tabletopRaycastParams.FilterType = Enum.RaycastFilterType.Include
			tabletopRaycastParams.FilterDescendantsInstances = data.Tabletops
			local tabletopResult = Workspace:Raycast(ray.Origin, ray.Direction * 1000, tabletopRaycastParams)
			if tabletopResult and tabletopResult.Normal.Y >= 0.7 then
				local tabletop = tabletopResult.Instance
			if stackingShelf(data.ItemName, tabletop) then
				local rotation = CFrame.Angles(0, data.RotationY, 0) * data.SourceBoundsRotation
				if math.abs(rotation.RightVector:Dot(tabletop.CFrame.RightVector)) < 0.5 then
					data.RotationY = (data.RotationY + math.pi / 2) % (2 * math.pi)
				end
			end
			local placementBoundsSize = data.PlacementBoundsSize or getPlacementBoundsSize(data.ItemName, data.BoundsSize)
			local placementRotation = CFrame.Angles(0, data.RotationY, 0) * data.SourceBoundsRotation
			local footprintX, footprintZ = getPlacementFootprint(data.ItemName, placementRotation, placementBoundsSize)
			local localHit = tabletop.CFrame:PointToObjectSpace(tabletopResult.Position)
			local localX, localZ = snapOnSurface(data, tabletop, localHit, footprintX, footprintZ)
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
		if isWallBuildItem(data.ItemName) then
			positionWallOnGrid(data, hitPosition)
			refreshSelectedShelfPreview()
			return
		end
		local floorPart
		for _, candidate in ipairs(groundFloors) do
			local localPosition = candidate.CFrame:PointToObjectSpace(hitPosition)
			if isPositionOnBuildFloor(candidate, hitPosition, isWallBuildItem(data.ItemName)) then
				floorPart = candidate
				break
			end
		end
		if not floorPart then
			data.OutsideFloor = true
			refreshSelectedShelfPreview()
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
		local isGridLineWall = data.ItemName == "Wooden Tall Wall" or data.ItemName == "Wooden Short Wall"
		local cushionAlignmentX = if isGridLineWall then 0
			elseif data.ItemName == "Lantern" then 0
			elseif data.ItemName == "Table Lamp" then 1 else nil
		local cushionAlignmentZ = if isGridLineWall then 0
			elseif data.ItemName == "Lantern" then 0
			elseif data.ItemName == "Table Lamp" then 1 else nil
		local snappedX = snapCenter(hitPosition.X, data.GridOriginX, footprintX,
			minGroundX, maxGroundX,
			cushionAlignmentX)
		local snappedZ = snapCenter(hitPosition.Z, data.GridOriginZ, footprintZ,
			minGroundZ, maxGroundZ,
			cushionAlignmentZ)
		if data.FloorBounds then
			local bounds = data.FloorBounds
			local size = FloorTiles.Size
			snappedX = snapCenter(hitPosition.X, data.GridOriginX, size,
				minGroundX + bounds.West * size, maxGroundX - bounds.East * size, size / 2)
			snappedZ = snapCenter(hitPosition.Z, data.GridOriginZ, size,
				minGroundZ + bounds.North * size, maxGroundZ - bounds.South * size, size / 2)
			if not FloorTiles.fits(Vector3.new(snappedX, 0, snappedZ), bounds, groundFloors) then return end
		end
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
		if isWallBuildItem(data.ItemName) then
			if direction.X == 0 or data.Placing then return end
			local path = data.Path
			if not path or path.Length >= 128 then
				showPlacementFeedback("Place this wall before extending it further.")
				return
			end
			local key = data.TurnChoice or (if direction.X < 0 then "Before" else "After")
			local tip = path.Tips[key]
			local steps = data.Turns[key] or ""
			local turn
			if data.TurnChoice then
				turn = if direction.X < 0 then "L" else "R"
				data.TurnChoice = nil
			elseif not wallFloorAt(data, tip.Point + tip.Direction * buildGridCellSize) then
				local function canTurn(code)
					data.Turns[key] = steps .. code
					local candidate, reason = getWallPath(data)
					data.Turns[key] = steps
					return candidate and not reason
				end
				local left, right = canTurn("L"), canTurn("R")
				if left and right then
					data.TurnChoice = key
					showPlacementFeedback("Choose a direction at the corner.")
					return
				elseif left or right then
					turn = if left then "L" else "R"
				else
					showPlacementFeedback("No open grid line at this corner.")
					return
				end
			end
			local countKey = "Wall" .. key
			local count = data[countKey] or 0
			if turn or #steps > 0 then
				data.Turns[key] = steps .. (turn or "S")
			else
				data[countKey] = count + 1
			end
			local candidate, reason = getWallPath(data)
			if not candidate or reason then
				data[countKey] = count
				data.Turns[key] = steps
				showPlacementFeedback(reason or "Cannot extend this wall.")
				return
			end
			refreshSelectedShelfPreview()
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
		data.OutsideFloor = false
		data.IncompleteDoorWall = false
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
		if data.SupportTableTop then
			local tabletop = data.SupportTableTop
			if stackingShelf(data.ItemName, tabletop) then
				-- Move one grid cell along the dominant shelf axis. Crossing a seam
				-- selects the adjacent lower shelf instead of clamping to the old one.
				local axis = tabletop.CFrame:VectorToObjectSpace(worldDirection)
				local step = if math.abs(axis.X) > math.abs(axis.Z)
					then Vector3.xAxis * math.sign(axis.X) else Vector3.zAxis * math.sign(axis.Z)
				requestedPosition = data.BoundsCenter + tabletop.CFrame:VectorToWorldSpace(step * 2)
				for _, candidate in ipairs(data.Tabletops) do
					if candidate == tabletop or not stackingShelf(data.ItemName, candidate) then continue end
					if math.abs(candidate.Position.Y - tabletop.Position.Y) > 0.02 then continue end
					if not isPositionOnBuildFloor(candidate, requestedPosition, false) then continue end
					if math.abs(placementRotation.RightVector:Dot(candidate.CFrame.RightVector)) < 0.999
						or candidate.Size.Z + 0.02 < placementBoundsSize.Z then continue end
					tabletop = candidate
					data.FloorPart = candidate
					data.SupportTableTop = candidate
					break
				end
			end
			local localRequested = tabletop.CFrame:PointToObjectSpace(requestedPosition)
			local localX, localZ = snapOnSurface(data, tabletop, localRequested, footprintX, footprintZ)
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
			local localPosition = candidate.CFrame:PointToObjectSpace(requestedPosition)
			if isPositionOnBuildFloor(candidate, requestedPosition, isWallBuildItem(data.ItemName)) then
				floorPart = candidate
				break
			end
		end
		local groundFloors = data.GroundFloors or data.Floors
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
		local minGroundX, maxGroundX, minGroundZ, maxGroundZ = getGroundFloorBounds(groundFloors, floorPart, isWallBuildItem(data.ItemName))
		local isGridLineWall = data.ItemName == "Wooden Tall Wall" or data.ItemName == "Wooden Short Wall"
		local cushionAlignmentX = if isGridLineWall then 0
			elseif data.ItemName == "Lantern" then 0
			elseif data.ItemName == "Table Lamp" then 1 else nil
		local cushionAlignmentZ = if isGridLineWall then 0
			elseif data.ItemName == "Lantern" then 0
			elseif data.ItemName == "Table Lamp" then 1 else nil
		local snappedX = snapCenter(requestedPosition.X, data.GridOriginX, footprintX,
			minGroundX, maxGroundX,
			cushionAlignmentX)
		local snappedZ = snapCenter(requestedPosition.Z, data.GridOriginZ, footprintZ,
			minGroundZ, maxGroundZ,
			cushionAlignmentZ)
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
		if data.FloorBounds then
			positionFloorArrow(camera, shelfMoveUpButton, data, Vector3.new(-1, 0, -1), -90)
			positionFloorArrow(camera, shelfMoveRightButton, data, Vector3.new(1, 0, -1), 0)
			positionFloorArrow(camera, shelfMoveDownButton, data, Vector3.new(1, 0, 1), 90)
			positionFloorArrow(camera, shelfMoveLeftButton, data, Vector3.new(-1, 0, 1), 180)
			local anchor, visible = camera:WorldToScreenPoint(data.BoundsCenter)
			moveObjectHandle.Visible = visible
			moveObjectHandle.Position = UDim2.fromOffset(anchor.X, anchor.Y)
			return
		end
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
		if isWallBuildItem(data.ItemName) and minX < math.huge then
			local viewport = camera.ViewportSize
			hasBoundsOnScreen = maxX >= 0 and minX <= viewport.X and maxY >= 0 and minY <= viewport.Y
			minX = math.max(minX, 52)
			maxX = math.min(maxX, viewport.X - 52)
		end
		for _, button in ipairs({shelfMoveUpButton, shelfMoveDownButton, shelfMoveLeftButton, shelfMoveRightButton}) do
			button.Visible = hasBoundsOnScreen
		end
		if isWallBuildItem(data.ItemName) then
			shelfMoveUpButton.Visible = false
			shelfMoveDownButton.Visible = false
			if data.Path then
				moveObjectHandle.Visible = hasBoundsOnScreen
				if hasBoundsOnScreen then
					moveObjectHandle.Position = UDim2.fromOffset((minX + maxX) / 2, (minY + maxY) / 2)
				end
				local tips, choice = data.Path.Tips, data.TurnChoice
				wallArrowPosition(camera, shelfMoveLeftButton, tips[choice or "Before"], choice and "L", true)
				wallArrowPosition(camera, shelfMoveRightButton, tips[choice or "After"], choice and "R", false)
				return
			end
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

	local function activateArrow(data, direction, sign)
		if data and data.FloorBounds then
			if data.Placing then return end
			if resizeFloor(data, sign, data.FloorBounds, 1, 1) then
				refreshSelectedShelfPreview()
			else
				showPlacementFeedback("No room to extend this corner.")
			end
		else
			moveShelfPreviewFromArrow(direction)
		end
	end

	local function bindBuildArrow(button, direction, sign)
		local side = direction.X
		button.InputBegan:Connect(function(input)
			local touch = input.UserInputType == Enum.UserInputType.Touch
			if not touch and input.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
			local data = selectedShelfPlacementData
			local camera = Workspace.CurrentCamera
			if not data or not (data.FloorBounds or (data.Path and side ~= 0)) or not camera or data.ArrowDrag or data.Placing
				or data.TutorialLocked or isDraggingMoveHandle then return end
			local key = data.TurnChoice or (if side < 0 then "Before" else "After")
			local corner = data.FloorBounds and FloorTiles.corner(data.BoundsCenter, data.FloorBounds, sign)
			local point = camera:WorldToScreenPoint(corner or data.Path.Tips[key].Point)
			local position = if touch then input.Position else UserInputService:GetMouseLocation()
			data.ArrowDrag = {
				Sign = sign,
				Corner = corner,
				Initial = data.FloorBounds,
				Input = input,
				Touch = touch,
				Key = key,
				Direction = direction,
				Choice = if data.TurnChoice then (if side < 0 then "L" else "R") else nil,
				Start = Vector2.new(position.X, position.Y),
				ScreenTip = Vector2.new(point.X, point.Y),
			}
			pendingShelfPositionTouch = nil
			isDraggingSelectedShelf = false
			isTouchDraggingSelectedShelf = false
		end)
		button.Activated:Connect(function(input)
			local data = selectedShelfPlacementData
			-- Pointer releases are handled globally so leaving the button cannot
			-- lose a swipe or cause an extra extension on release.
			if data and (data.FloorBounds or isWallBuildItem(data.ItemName)) and input
				and (input.UserInputType == Enum.UserInputType.Touch
					or input.UserInputType == Enum.UserInputType.MouseButton1) then return end
			activateArrow(data, direction, sign)
		end)
	end
	bindBuildArrow(shelfMoveUpButton, Vector3.new(0, 0, -1), Vector3.new(-1, 0, -1))
	bindBuildArrow(shelfMoveRightButton, Vector3.new(1, 0, 0), Vector3.new(1, 0, -1))
	bindBuildArrow(shelfMoveDownButton, Vector3.new(0, 0, 1), Vector3.new(1, 0, 1))
	bindBuildArrow(shelfMoveLeftButton, Vector3.new(-1, 0, 0), Vector3.new(-1, 0, 1))

	local function updateArrowDrag(data, position)
		local camera = Workspace.CurrentCamera
		if not camera or data.Placing then return end
		local changed = if data.FloorBounds then dragFloorCorner(data, data.ArrowDrag, position, camera)
			else data.Path and dragWallEnd(data, data.ArrowDrag, position, camera, buildGridCellSize)
		if changed then
			refreshSelectedShelfPreview()
		end
	end
	UserInputService.WindowFocusReleased:Connect(function()
		if selectedShelfPlacementData then selectedShelfPlacementData.ArrowDrag = nil end
	end)

	moveObjectHandle.InputBegan:Connect(function(input)
		if selectedShelfPlacementData and selectedShelfPlacementData.ArrowDrag then return end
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
		if gameProcessedEvent or (selectedShelfPlacementData and selectedShelfPlacementData.ArrowDrag) then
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
		local data = selectedShelfPlacementData
		local drag = data and data.ArrowDrag
		if drag then
			if drag.Touch and input == drag.Input then
				updateArrowDrag(data, input.Position)
			elseif not drag.Touch and input.UserInputType == Enum.UserInputType.MouseMovement then
				updateArrowDrag(data, UserInputService:GetMouseLocation())
			end
			return
		end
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
		local data = selectedShelfPlacementData
		local drag = data and data.ArrowDrag
		if drag and (input == drag.Input or (not drag.Touch and input.UserInputType == Enum.UserInputType.MouseButton1)) then
			local cancelled = input.UserInputState == Enum.UserInputState.Cancel
			if not cancelled then
				updateArrowDrag(data, if drag.Touch then input.Position else UserInputService:GetMouseLocation())
			end
			data.ArrowDrag = nil
			if not cancelled and not drag.Moved then activateArrow(data, drag.Direction, drag.Sign) end
			return
		end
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

	rotateShelfButton.Activated:Connect(function()
		if selectedShelfPlacementData then
			local data = selectedShelfPlacementData
			data.ArrowDrag = nil
			data.TurnChoice = nil
			local isWallBoundOpening = (data.ItemName == "Wooden Grid Door" or data.ItemName == "Wooden Sliding Glass Window")
				and data.BoundTallWall or (data.ItemName == "Wooden Door" and #(data.BoundDoorWalls or {}) > 0)
			local rotationStep = if data.PreviewDoorAnchor or isWallBoundOpening
				or stackingShelf(data.ItemName, data.SupportTableTop) then math.pi else math.rad(90)
			data.RotationY = (data.RotationY + rotationStep) % (math.pi * 2)
			if isWallBuildItem(data.ItemName) and not data.PreviewDoorAnchor then
				positionWallOnGrid(data, data.BoundsCenter, true)
			elseif data.ItemName == "Checkout Counter" and not data.SupportTableTop then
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
			data.WindowWalls = {}
			data.BoundDoorWalls = {}
			clearSelectedShelfPreview(true)
		else
			showPlacementFeedback(if ok and message then message else "Could not delete this object.")
		end
	end)

	placeShelfButton.Activated:Connect(function()
		local data = selectedShelfPlacementData
		if not data then
			return
		end
		if data.IncompleteDoorWall then
			showPlacementFeedback("Use 4 one-grid or 2 full unused tall walls.")
			return
		end
		if isWindow(data.ItemName) and not data.BoundTallWall then
			showPlacementFeedback("Use 2 adjoining one-grid tall walls or 1 full tall wall.")
			return
		end
		if data.OutsideFloor then
			showPlacementFeedback("Choose an unlocked grid line or floor.")
			return
		end
		if isWallBuildItem(data.ItemName) then
			local path, reason = getWallPath(data)
			if not path or reason then
				showPlacementState(data, selectedShelfPreview, selectedShelfGridCells, false)
				showPlacementFeedback(reason or "Invalid wall path.")
				return
			end
		end
		if data.FloorBounds then
			local available, reason = FloorTiles.available(data.BoundsCenter, data.FloorBounds, data.GroundFloors,
				data.PlacementArea:FindFirstChild("PlacedFurniture"), data.MovingModel)
			if not available then
				showPlacementState(data, selectedShelfPreview, selectedShelfGridCells, false)
				showPlacementFeedback(reason)
				return
			end
		end
		local placeFunction = ReplicatedStorage:FindFirstChild("PlaceBuildShelf")
		if not placeFunction or not placeFunction:IsA("RemoteFunction") then
			return
		end
		local keepPlacementPreview = (
			data.ItemName == "Wooden Tall Wall" or data.ItemName == "Wooden Short Wall" or data.FloorBounds ~= nil
		) and data.MovingModel == nil
		local surfacePosition = if data.BoundTallWall then data.BoundsCenter else Vector3.new(
			data.BoundsCenter.X,
			data.FloorPart.Position.Y + data.FloorPart.Size.Y / 2,
			data.BoundsCenter.Z
		)
		if data.Placing then return end
		data.Placing = true
		local ok, placed, message = pcall(function()
			return placeFunction:InvokeServer(
				data.ItemName,
				surfacePosition,
				data.RotationY,
				data.MovingModel,
				data.BoundTallWall,
				data.BoundTallWall ~= nil,
				data.ColorIndex,
				data.WallBefore,
				data.WallAfter,
				data.Turns,
				data.FloorBounds,
				data.WallLength,
				applyAll:GetAttribute("Checked") == true
			)
		end)
		data.Placing = false
		if data ~= selectedShelfPlacementData then return end
		if ok and placed then
			if not keepPlacementPreview or (data.Path and #data.Path.Sections > 0)
				or (data.FloorBounds and (data.FloorBounds.West + data.FloorBounds.East
					+ data.FloorBounds.North + data.FloorBounds.South) > 0) then
				clearSelectedShelfPreview(true)
			else
				refreshSelectedShelfPreview()
			end
		elseif ok and message then
			showPlacementState(data, selectedShelfPreview, selectedShelfGridCells, false)
			warn(tostring(data.ItemName) .. " placement failed: " .. tostring(message))
			showPlacementFeedback(message)
		elseif not ok then
			showPlacementFeedback("Placement failed. Try again.")
		end
	end)
	local function showBuildWarning(message)
		local notices = screenGui.Parent:FindFirstChild("BookPickupNoticeGUI")
		local warning = notices and notices:FindFirstChild("ShowWarning")
		if warning then
			warning:Fire(message)
		else
			-- Keep the reason visible even while the inventory UI is loading.
			showPlacementFeedback(message)
		end
	end

	local function setBuildModeVisible(isVisible)
		local plot = getOwnedPlot()
		local isInsideOwnedPlot = plot ~= nil and isPlayerInsidePlot(plot)
		local isInsideFurnitureArea = isPlayerInsideFurnitureArea()
		local canEnterBuildMode = isInsideOwnedPlot or isInsideFurnitureArea
		if isVisible and isInsideOwnedPlot then
			local reason = buildBlocked(plot)
			if reason then
				showBuildWarning(reason)
				return
			end
		end
		isBuildModeOpen = isVisible and canEnterBuildMode
		if isBuildModeOpen then
			placementFeedbackToken += 1
			placementInstruction.Visible = false
		end
		updateHiddenStaff(if isBuildModeOpen and isInsideOwnedPlot then plot:FindFirstChild("BookstoreStaff") else nil)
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
	for _, tile in ipairs(floorItems) do
		tile.Activated:Connect(function()
			spawnSelectedShelfPreview(tile:GetAttribute("ModelName"))
		end)
	end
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
		local reason = isBuildModeOpen and isInsideOwnedPlot and buildBlocked(plot)
		if reason then
			setBuildModeVisible(false)
			showBuildWarning(reason)
		elseif not canBuildHere then
			setBuildModeVisible(false)
		elseif isBuildModeOpen then
			updateHiddenStaff(if isInsideOwnedPlot then plot:FindFirstChild("BookstoreStaff") else nil)
			if not buildModePanel.Visible then return end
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
