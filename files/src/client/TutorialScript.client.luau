local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local localPlayer = Players.LocalPlayer
local tutorialEvent = ReplicatedStorage:WaitForChild("StartPlotCleaningTutorial")
local resetTutorialEvent = ReplicatedStorage:WaitForChild("ResetPlotCleaningTutorial")
local setTutorialStageEvent = ReplicatedStorage:WaitForChild("SetCleaningTutorialStage")
local tutorialCompletionEvent = ReplicatedStorage:WaitForChild("TutorialCompletionCelebration")
local tutorialHasStarted = false
local buildModeTutorialStarted = false
local tutorialGeneration = 0
local activeTutorialBarrier
local activeTutorialMessage
local activeCustomerWaitMessage
local playerControls
local activeTutorialPlot
local buttonInputStates
local promptEnabledStates = setmetatable({}, { __mode = "k" })
local tutorialPromptAllowlist = setmetatable({}, { __mode = "k" })
local tutorialCompletionShown = false

local function isTutorialPromptAllowed(prompt)
	if tutorialPromptAllowlist[prompt] then
		return true
	end
	if prompt.Name == "BookProductsUsePrompt" then
		local computer = prompt:FindFirstAncestor("Computer Table")
		return computer ~= nil and computer:FindFirstChild("TutorialComputerArrow", true) ~= nil
	end
	return false
end

local function updateTutorialPromptVisibility()
	local tutorialActive = localPlayer:GetAttribute("CleaningTutorialActive") == true
	for _, descendant in ipairs(Workspace:GetDescendants()) do
		if descendant:IsA("ProximityPrompt") then
			if tutorialActive and not isTutorialPromptAllowed(descendant) then
				if promptEnabledStates[descendant] == nil then
					promptEnabledStates[descendant] = descendant.Enabled
				end
				descendant.Enabled = false
			elseif promptEnabledStates[descendant] ~= nil then
				descendant.Enabled = promptEnabledStates[descendant]
				promptEnabledStates[descendant] = nil
			end
		end
	end
end

Workspace.DescendantAdded:Connect(function(descendant)
	if descendant:IsA("ProximityPrompt") or descendant.Name == "TutorialComputerArrow" then
		task.defer(updateTutorialPromptVisibility)
	end
end)
Workspace.DescendantRemoving:Connect(function(descendant)
	if descendant.Name == "TutorialComputerArrow" then
		task.defer(updateTutorialPromptVisibility)
	end
end)
localPlayer:GetAttributeChangedSignal("CleaningTutorialActive"):Connect(updateTutorialPromptVisibility)

local function showTutorialCompletion()
	if tutorialCompletionShown then
		return
	end
	local playerGui = localPlayer:FindFirstChildOfClass("PlayerGui")
	if not playerGui or playerGui:FindFirstChild("TutorialCompletionGui") then
		return
	end
	tutorialCompletionShown = true

	local gui = Instance.new("ScreenGui")
	gui.Name = "TutorialCompletionGui"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 100
	gui.Parent = playerGui

	local message = Instance.new("TextLabel")
	message.Name = "CompletionMessage"
	message.AnchorPoint = Vector2.new(0.5, 0.5)
	message.Position = UDim2.fromScale(0.5, 0.5)
	message.Size = UDim2.new(0.9, 0, 0, 52)
	message.BackgroundTransparency = 1
	message.BorderSizePixel = 0
	message.Text = "Congratulations! You have completed the tutorial."
	message.TextColor3 = Color3.fromRGB(255, 255, 255)
	message.TextSize = 32
	message.TextScaled = false
	message.TextWrapped = true
	message.Font = Enum.Font.GothamBold
	message.TextStrokeTransparency = 0
	message.TextStrokeColor3 = Color3.fromRGB(126, 34, 76)
	message.ZIndex = 2
	message.Parent = gui

	local colors = {
		Color3.fromRGB(255, 105, 160),
		Color3.fromRGB(255, 215, 95),
		Color3.fromRGB(173, 113, 255),
		Color3.fromRGB(110, 220, 190),
		Color3.fromRGB(255, 255, 255),
	}
	for _ = 1, 48 do
		local startX = 0.5 + math.random(-18, 18) / 100
		local piece = Instance.new("Frame")
		piece.Name = "ConfettiPiece"
		piece.AnchorPoint = Vector2.new(0.5, 0.5)
		piece.Position = UDim2.fromScale(startX, 0.16)
		piece.Size = UDim2.fromOffset(math.random(5, 10), math.random(8, 15))
		piece.BackgroundColor3 = colors[math.random(1, #colors)]
		piece.BorderSizePixel = 0
		piece.Rotation = math.random(0, 360)
		piece.ZIndex = 1
		piece.Parent = gui
		local endX = math.clamp(startX + math.random(-35, 35) / 100, 0.02, 0.98)
		local tween = TweenService:Create(piece,
			TweenInfo.new(math.random(18, 30) / 10, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
				Position = UDim2.fromScale(endX, 1.12),
				Rotation = piece.Rotation + math.random(-540, 540),
				BackgroundTransparency = 0.2,
			})
		tween.Completed:Connect(function()
			piece:Destroy()
		end)
		tween:Play()
	end

	local sound = Instance.new("Sound")
	sound.Name = "TutorialCompletionSound"
	sound.SoundId = "rbxassetid://12221990"
	sound.Volume = 0.65
	sound.Parent = SoundService
	sound.Ended:Connect(function()
		sound:Destroy()
	end)
	sound:Play()
	task.delay(6, function()
		if gui.Parent then
			gui:Destroy()
		end
	end)
end

tutorialCompletionEvent.OnClientEvent:Connect(function()
	if ReplicatedStorage:GetAttribute("CleaningTutorialsEnabled") == true then
		showTutorialCompletion()
	end
end)

local function allowOnlyTutorialButton(targetButton)
	local playerGui = localPlayer:FindFirstChildOfClass("PlayerGui")
	if not playerGui then
		return
	end
	if localPlayer:GetAttribute("TutorialComputerCatalog") == true then
		targetButton:SetAttribute("TutorialAllowedButton", true)
		localPlayer:SetAttribute("TutorialCurrentButtonName", targetButton.Name)
		return
	end
	if not buttonInputStates then
		buttonInputStates = {}
	end
	for _, descendant in ipairs(playerGui:GetDescendants()) do
		-- The catalog owns its Back controls across page changes and reopens.
		if descendant:IsA("GuiButton") and not descendant:GetAttribute("CatalogBackButton")
			and buttonInputStates[descendant] == nil then
			buttonInputStates[descendant] = descendant.Active
		end
	end
	for button, originalActive in pairs(buttonInputStates) do
		if button.Parent then
			button.Active = button == targetButton and originalActive or false
		end
	end
end

local function restoreButtonInputs()
	if buttonInputStates then
		for button, originalActive in pairs(buttonInputStates) do
			if button.Parent then
				button.Active = originalActive
			end
		end
	end
	buttonInputStates = nil
	localPlayer:SetAttribute("TutorialCurrentButtonName", nil)
end

local function setPlayerMovementEnabled(isEnabled)
	if not playerControls then
		local playerScripts = localPlayer:FindFirstChild("PlayerScripts")
		local playerModule = playerScripts and (playerScripts:FindFirstChild("PlayerModule")
			or playerScripts:WaitForChild("PlayerModule", 5))
		if playerModule and playerModule:IsA("ModuleScript") then
			local ok, playerModuleApi = pcall(require, playerModule)
			if ok and type(playerModuleApi) == "table" and type(playerModuleApi.GetControls) == "function" then
				playerControls = playerModuleApi:GetControls()
			end
		end
	end
	if playerControls then
		if isEnabled then
			playerControls:Enable()
		else
			playerControls:Disable()
		end
	end
end

local function setBuildModeTutorialHidden(isHidden)
	local playerGui = localPlayer:FindFirstChildOfClass("PlayerGui")
	if not playerGui then
		return
	end
	for _, descendant in ipairs(playerGui:GetDescendants()) do
		if descendant:IsA("GuiButton") and descendant.Name == "BuildModeButton" then
			descendant:SetAttribute("HiddenForCleaningTutorial", isHidden)
			return
		end
	end
end

local function resetTutorialState()
	tutorialGeneration += 1
	tutorialHasStarted = false
	buildModeTutorialStarted = false
	activeTutorialPlot = nil
	localPlayer:SetAttribute("CleaningTutorialActive", false)
	localPlayer:SetAttribute("CleaningTutorialStage", "NotStarted")
	localPlayer:SetAttribute("CleaningTutorialCompleted", false)
	localPlayer:SetAttribute("TutorialComputerCatalog", false)
	localPlayer:SetAttribute("TutorialCushionLock", false)
	localPlayer:SetAttribute("TutorialCustomerHasBook", false)
	updateTutorialPromptVisibility()
	restoreButtonInputs()
	setPlayerMovementEnabled(true)
	setBuildModeTutorialHidden(false)
	local playerGui = localPlayer:FindFirstChildOfClass("PlayerGui")
	if playerGui then
		for _, descendant in ipairs(playerGui:GetDescendants()) do
			if descendant:IsA("GuiButton") and descendant.Name == "BuildModeButton" then
				descendant:SetAttribute("ForceVisibleForTutorial", false)
				descendant.Visible = true
			end
		end
	end
	for _, instance in ipairs(Workspace:GetDescendants()) do
		if instance.Name == "FirstClaimCleanupArrow" or instance.Name == "TutorialComputerArrow"
			or instance.Name == "TutorialButtonArrow" or instance.Name == "TutorialDeliveryCartonArrow"
			or instance.Name == "TutorialBookShelfArrow" or instance.Name == "TutorialCheckoutRegisterArrow" then
			instance:Destroy()
		end
	end
	if activeTutorialBarrier then
		activeTutorialBarrier:Destroy()
		activeTutorialBarrier = nil
	end
	if activeTutorialMessage then
		activeTutorialMessage:Destroy()
		activeTutorialMessage = nil
	end
	if activeCustomerWaitMessage then
		activeCustomerWaitMessage:Destroy()
		activeCustomerWaitMessage = nil
	end
	for prompt in pairs(tutorialPromptAllowlist) do
		tutorialPromptAllowlist[prompt] = nil
	end
end

local function disableTutorialMode()
	resetTutorialState()
	localPlayer:SetAttribute("CleaningTutorialStage", "Completed")
	localPlayer:SetAttribute("CleaningTutorialCompleted", true)
end

resetTutorialEvent.OnClientEvent:Connect(function()
	if ReplicatedStorage:GetAttribute("CleaningTutorialsEnabled") == true then
		resetTutorialState()
	else
		disableTutorialMode()
	end
end)

ReplicatedStorage:GetAttributeChangedSignal("CleaningTutorialsEnabled"):Connect(function()
	if ReplicatedStorage:GetAttribute("CleaningTutorialsEnabled") ~= true then
		disableTutorialMode()
	end
end)

if ReplicatedStorage:GetAttribute("CleaningTutorialsEnabled") ~= true then
	task.defer(disableTutorialMode)
end

local function createTutorialBarrier(plot)
	local gateFrontX = tonumber(plot:GetAttribute("PlotGateFrontX"))
	local gateCenterZ = tonumber(plot:GetAttribute("PlotGateCenterZ"))
	local plotDepth = tonumber(plot:GetAttribute("PlotDepth"))
	if not gateFrontX or not gateCenterZ or not plotDepth then
		return nil
	end
	local barrier = Instance.new("Part")
	barrier.Name = "TutorialPlotBarrier"
	barrier.Anchored = true
	barrier.CanCollide = true
	barrier.CanTouch = false
	barrier.CanQuery = false
	barrier.Transparency = 1
	barrier.Size = Vector3.new(2, 24, plotDepth)
	barrier.Position = Vector3.new(gateFrontX, 12, tonumber(plot:GetAttribute("PlotCenterZ")) or gateCenterZ)
	barrier.Parent = workspace
	return barrier
end

local function waitUntilPlayerEntersFloor(floor)
	local generation = tutorialGeneration
	while localPlayer.Parent and generation == tutorialGeneration do
		local character = localPlayer.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root then
			local floorCFrame, floorSize = floor:GetBoundingBox()
			local position = floorCFrame:PointToObjectSpace(root.Position)
			if math.abs(position.X) <= floorSize.X / 2
				and math.abs(position.Z) <= floorSize.Z / 2
				and position.Y >= -floorSize.Y / 2 - 5
				and position.Y <= floorSize.Y / 2 + 12 then
				return generation == tutorialGeneration
			end
		end
		task.wait(0.1)
	end
end

local function createTutorialMessage()
	local playerGui = localPlayer:WaitForChild("PlayerGui")
	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "TutorialInstructionGui"
	screenGui.ResetOnSpawn = false
	screenGui.IgnoreGuiInset = true
	screenGui.Parent = playerGui

	local message = Instance.new("TextLabel")
	message.Name = "TutorialInstruction"
	message.AnchorPoint = Vector2.new(0.5, 0)
	message.Position = UDim2.new(0.5, 0, 0.035, 0)
	message.Size = UDim2.new(0.6, 0, 0, 48)
	message.BackgroundTransparency = 1
	message.Font = Enum.Font.GothamBold
	message.Text = "Finish Tutorial First"
	message.TextColor3 = Color3.fromRGB(255, 255, 255)
	message.TextScaled = true
	message.TextStrokeColor3 = Color3.fromRGB(35, 35, 35)
	message.TextStrokeTransparency = 0.1
	message.ZIndex = 100
	message:SetAttribute("IgnoreResolutionTextScale", true)
	message:SetAttribute("IgnoreResolutionScale", true)
	message.Parent = screenGui
	return screenGui
end

local function setCustomerWaitMessage(isVisible)
	if not isVisible then
		if activeCustomerWaitMessage then
			activeCustomerWaitMessage:Destroy()
			activeCustomerWaitMessage = nil
		end
		return
	end
	if not activeCustomerWaitMessage or not activeCustomerWaitMessage.Parent then
		activeCustomerWaitMessage = createTutorialMessage()
	end
	local message = activeCustomerWaitMessage:FindFirstChild("TutorialInstruction", true)
	if message and message:IsA("TextLabel") then
		message.Text = "Wait for your first customer to arrive."
	end
end

local function addComputerWorldArrow(plot)
	localPlayer:SetAttribute("TutorialComputerCatalog", false)
	local computer = plot:FindFirstChild("Computer Table", true)
	local adornee = computer and (computer.PrimaryPart or computer:FindFirstChildWhichIsA("BasePart", true))
	if not adornee then
		return
	end
	local _, boundsSize = computer:GetBoundingBox()
	local arrow = Instance.new("BillboardGui")
	arrow.Name = "TutorialComputerArrow"
	arrow.Adornee = adornee
	arrow.Size = UDim2.fromOffset(160, 160)
	arrow.StudsOffset = Vector3.new(0, boundsSize.Y / 2 + 3, 0)
	arrow.AlwaysOnTop = true
	arrow.MaxDistance = 300
	arrow.Parent = adornee
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBlack
	label.Text = utf8.char(8595)
	label.TextColor3 = Color3.fromRGB(255, 220, 74)
	label.TextScaled = true
	label.TextStrokeTransparency = 0
	label.Parent = arrow
	local pulse = TweenService:Create(label, TweenInfo.new(0.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {
		TextTransparency = 0.4,
	})
	pulse:Play()
end

local function clearPostOrderTutorialArrows()
	for _, instance in ipairs(Workspace:GetDescendants()) do
		if instance.Name == "TutorialDeliveryCartonArrow" or instance.Name == "TutorialBookShelfArrow"
			or instance.Name == "TutorialCheckoutRegisterArrow" then
			instance:Destroy()
		end
	end
end

local function addPostOrderArrow(target, arrowName)
	local adornee = if target:IsA("Model")
		then (target.PrimaryPart or target:FindFirstChildWhichIsA("BasePart", true)) else target
	if not adornee or adornee:FindFirstChild(arrowName) then
		return
	end
	local boundsSize
	if target:IsA("Model") then
		local _, modelSize = target:GetBoundingBox()
		boundsSize = modelSize
	else
		boundsSize = target.Size
	end
	local arrow = Instance.new("BillboardGui")
	arrow.Name = arrowName
	arrow.Adornee = adornee
	arrow.Size = UDim2.fromOffset(60, 60)
	arrow.StudsOffset = Vector3.new(0, boundsSize.Y / 2 + 1.5, 0)
	arrow.AlwaysOnTop = true
	arrow.LightInfluence = 0
	arrow.MaxDistance = 300
	arrow.Parent = adornee
	local label = Instance.new("TextLabel")
	label.Name = "Arrow"
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBlack
	label.Text = utf8.char(8595)
	label.TextColor3 = Color3.fromRGB(255, 220, 74)
	label.TextScaled = true
	label.TextStrokeColor3 = Color3.fromRGB(74, 46, 23)
	label.TextStrokeTransparency = 0.1
	label.Parent = arrow
	TweenService:Create(label, TweenInfo.new(0.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {
		TextTransparency = 0.4,
	}):Play()
end

local function updatePostOrderTutorialArrows(plot)
	clearPostOrderTutorialArrows()
	local stage = localPlayer:GetAttribute("CleaningTutorialStage")
	local customerHasBook = localPlayer:GetAttribute("TutorialCustomerHasBook") == true
	setCustomerWaitMessage(stage == "CustomerCheckout" and not customerHasBook)
	if not plot or tonumber(plot:GetAttribute("OwnerUserId")) ~= localPlayer.UserId then
		return
	end
	if stage == "BooksDelivered" then
		for _, descendant in ipairs(plot:GetDescendants()) do
			if descendant:IsA("Model") and descendant:GetAttribute("IsDeliveryCarton") == true
				and tonumber(descendant:GetAttribute("DeliveryOwnerUserId")) == localPlayer.UserId then
				for _, book in ipairs(descendant:GetChildren()) do
					if book:IsA("BasePart") and book:GetAttribute("IsDeliveryCartonBook") == true
						and book:GetAttribute("ShelfBookSource") == "Newspaper" then
						addPostOrderArrow(descendant, "TutorialDeliveryCartonArrow")
						return
					end
				end
			end
		end
	elseif stage == "BookCollected" then
		local placedFurniture = plot:FindFirstChild("PlacedFurniture")
		if not placedFurniture then
			return
		end
		for _, descendant in ipairs(placedFurniture:GetDescendants()) do
			if descendant:IsA("Model") and (descendant.Name == "Single Wooden Shelf"
				or descendant.Name == "Double Wooden Shelf") then
				addPostOrderArrow(descendant, "TutorialBookShelfArrow")
				return
			end
		end
	elseif stage == "CustomerCheckout" and customerHasBook then
		local placedFurniture = plot:FindFirstChild("PlacedFurniture")
		local checkoutCounter = placedFurniture and placedFurniture:FindFirstChild("Checkout Counter")
		if checkoutCounter and checkoutCounter:IsA("Model") then
			addPostOrderArrow(checkoutCounter, "TutorialCheckoutRegisterArrow")
		end
	end
end

localPlayer:GetAttributeChangedSignal("CleaningTutorialStage"):Connect(function()
	updatePostOrderTutorialArrows(activeTutorialPlot)
end)
localPlayer:GetAttributeChangedSignal("TutorialCustomerHasBook"):Connect(function()
	updatePostOrderTutorialArrows(activeTutorialPlot)
end)

local function isFloorOneCleanupItem(item)
	if not item:IsA("Model") then
		return false
	end
	local cleanPrompt = item:FindFirstChild("CleanPrompt", true)
	if not cleanPrompt or not cleanPrompt:IsA("ProximityPrompt") then
		return false
	end
	local label = cleanPrompt.ObjectText
	return label == "Trash Cans" or label == "Dirt" or label == "Trash"
end

local function addCleanupArrow(item)
	if not isFloorOneCleanupItem(item) or item:FindFirstChild("FirstClaimCleanupArrow", true) then
		return
	end
	local adornee = item.PrimaryPart or item:FindFirstChildWhichIsA("BasePart", true)
	if not adornee then
		return
	end

	local _, boundsSize = item:GetBoundingBox()
	local arrow = Instance.new("BillboardGui")
	arrow.Name = "FirstClaimCleanupArrow"
	arrow.Adornee = adornee
	arrow.Size = UDim2.fromOffset(48, 48)
	arrow.StudsOffset = Vector3.new(0, boundsSize.Y / 2 + 1.25, 0)
	arrow.AlwaysOnTop = true
	arrow.LightInfluence = 0
	arrow.MaxDistance = 120
	arrow.Parent = adornee

	local arrowText = Instance.new("TextLabel")
	arrowText.Name = "Arrow"
	arrowText.Size = UDim2.fromScale(1, 1)
	arrowText.BackgroundTransparency = 1
	arrowText.Font = Enum.Font.GothamBlack
	arrowText.Text = utf8.char(8595)
	arrowText.TextColor3 = Color3.fromRGB(255, 220, 74)
	arrowText.TextScaled = true
	arrowText.TextStrokeColor3 = Color3.fromRGB(74, 46, 23)
	arrowText.TextStrokeTransparency = 0.1
	arrowText.Parent = arrow
end

local function isButtonVisible(button)
	local current = button
	while current do
		if current:IsA("GuiObject") and not current.Visible then
			return false
		elseif current:IsA("ScreenGui") then
			return current.Enabled
		end
		current = current.Parent
	end
	return false
end

local function waitForVisibleButton(name, searchRoot)
	local playerGui = localPlayer:WaitForChild("PlayerGui")
	searchRoot = searchRoot or playerGui
	local generation = tutorialGeneration
	while localPlayer.Parent and generation == tutorialGeneration do
		for _, descendant in ipairs(searchRoot:GetDescendants()) do
			if descendant:IsA("GuiButton") and descendant.Name == name and isButtonVisible(descendant) then
				return descendant
			end
		end
		task.wait(0.05)
	end
	return nil
end

local function waitForVisibleButtonAny(names)
	local playerGui = localPlayer:WaitForChild("PlayerGui")
	local generation = tutorialGeneration
	while localPlayer.Parent and generation == tutorialGeneration do
		for _, descendant in ipairs(playerGui:GetDescendants()) do
			if descendant:IsA("GuiButton") and isButtonVisible(descendant) then
				for _, name in ipairs(names) do
					if descendant.Name == name then
						return descendant
					end
				end
			end
		end
		task.wait(0.05)
	end
	return nil
end

local showButtonSpotlight

local function guideButtonSequence(buttonNames, index, onComplete)
	local button = waitForVisibleButton(buttonNames[index])
	if not button then
		if onComplete then
			onComplete()
		end
		return
	end
	if button.Name == "SittingCushionItemTile" then
		localPlayer:SetAttribute("TutorialCushionLock", true)
	end
	showButtonSpotlight(button, function()
		if index < #buttonNames then
			guideButtonSequence(buttonNames, index + 1, onComplete)
		elseif onComplete then
			onComplete()
		end
	end, true)
end

local function startComputerCatalogTutorial()
	if localPlayer:GetAttribute("TutorialComputerCatalog") ~= true then
		return
	end
	local catalogButton = waitForVisibleButton("CatalogHomeButton")
	if not catalogButton then
		return
	end
	local function guideCatalogSteps()
		guideButtonSequence({
			"MorningSunBookButton",
			"AddBookToCartButton",
			"CartButton",
			"OrderAllButton",
			"BookProductsCloseButton",
		}, 1, function()
			restoreButtonInputs()
		end)
	end
	local function openNewspapersPage()
		local newspapersButton = waitForVisibleButton("NewspapersPageButton")
		if newspapersButton then
			showButtonSpotlight(newspapersButton, guideCatalogSteps, true)
		end
	end
	local function guidePeriodicalsUnlock()
		local categoryButton = waitForVisibleButtonAny({"FreeUnlockButton", "OpenCategoryActionButton"})
		if not categoryButton then
			return
		end
		if categoryButton.Name == "FreeUnlockButton" then
			showButtonSpotlight(categoryButton, function()
				local openCategoryButton = waitForVisibleButton("OpenCategoryActionButton")
				if openCategoryButton then
					showButtonSpotlight(openCategoryButton, openNewspapersPage, true)
				end
			end, true)
		else
			showButtonSpotlight(categoryButton, openNewspapersPage, true)
		end
	end
	showButtonSpotlight(catalogButton, guidePeriodicalsUnlock, true)
end

localPlayer:GetAttributeChangedSignal("TutorialComputerCatalog"):Connect(function()
	if localPlayer:GetAttribute("TutorialComputerCatalog") == true then
		task.defer(startComputerCatalogTutorial)
	else
		restoreButtonInputs()
	end
end)

showButtonSpotlight = function(button, onActivated, showArrow)
	local screenGui = button and button:FindFirstAncestorOfClass("ScreenGui")
	if not screenGui then
		return
	end
	allowOnlyTutorialButton(button)

	local arrow
	if showArrow and button.Name ~= "MorningSunBookButton" then
		local pointsDown = button.Name == "PlaceShelfButton"
			or button.Name == "MorningSunBookButton"
		local buildModeArrow = button.Name == "BuildModeButton"
			or button:FindFirstAncestor("BuildModePanel") ~= nil
		arrow = Instance.new("TextLabel")
		arrow.Name = "TutorialButtonArrow"
		arrow.AnchorPoint = pointsDown and Vector2.new(0.5, 1) or Vector2.new(1, 0.5)
		arrow.Position = UDim2.new()
		arrow.Size = if pointsDown then UDim2.fromOffset(80, 88)
			elseif buildModeArrow then UDim2.fromOffset(96, 78)
			else UDim2.fromOffset(64, 56)
		arrow.BackgroundTransparency = 1
		arrow.Font = Enum.Font.GothamBlack
		arrow.Text = utf8.char(pointsDown and 8595 or 8594)
		arrow.TextColor3 = Color3.fromRGB(255, 255, 255)
		arrow.TextSize = if buildModeArrow then 72 else 52
		arrow.TextScaled = false
		arrow.TextStrokeColor3 = Color3.fromRGB(255, 105, 180)
		arrow.TextStrokeTransparency = 0
		arrow.ZIndex = 101
		arrow.TextTransparency = 0
		arrow:SetAttribute("IgnoreResolutionTextScale", true)
		arrow:SetAttribute("IgnoreResolutionScale", true)
		arrow.Parent = screenGui
		local arrowTween = TweenService:Create(arrow, TweenInfo.new(0.55, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {
			TextTransparency = 0.45,
		})
		arrowTween:Play()
	end

	local function updateArrow()
		if not button.Parent then
			return
		end
		local relativePosition = button.AbsolutePosition - screenGui.AbsolutePosition
		if arrow and arrow.Parent then
			if pointsDown then
				arrow.Position = UDim2.fromOffset(relativePosition.X + button.AbsoluteSize.X / 2, relativePosition.Y + 10)
			else
				arrow.Position = UDim2.fromOffset(relativePosition.X + 12, relativePosition.Y + button.AbsoluteSize.Y / 2)
			end
		end
	end
	updateArrow()
	local connections = {
		button:GetPropertyChangedSignal("AbsolutePosition"):Connect(updateArrow),
		button:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateArrow),
	}
	local activatedConnection
	local destroyingConnection
	local cleared = false
	local function clearSpotlight()
		if cleared then
			return
		end
		cleared = true
		for _, connection in ipairs(connections) do
			connection:Disconnect()
		end
		if activatedConnection then
			activatedConnection:Disconnect()
			activatedConnection = nil
		end
		if destroyingConnection then
			destroyingConnection:Disconnect()
			destroyingConnection = nil
		end
		if arrow and arrow.Parent then
			arrow:Destroy()
		end
	end

	local generation = tutorialGeneration
	activatedConnection = button.Activated:Connect(function()
		clearSpotlight()
		if localPlayer:GetAttribute("TutorialComputerCatalog") == true then
			localPlayer:SetAttribute("TutorialCurrentButtonName", "__TutorialTransition__")
		end
		if onActivated and generation == tutorialGeneration then
			task.spawn(onActivated)
		end
	end)
	destroyingConnection = button.Destroying:Connect(clearSpotlight)
end

local function addBuildModeSpotlight(plot, tutorialBarrier, tutorialMessage)
	if buildModeTutorialStarted then
		return
	end
	buildModeTutorialStarted = true
	localPlayer:SetAttribute("CleaningTutorialStage", "BuildMode")
	setTutorialStageEvent:FireServer("BuildMode")
	local playerGui = localPlayer:WaitForChild("PlayerGui")
	local buildModeButton
	for _, descendant in ipairs(playerGui:GetDescendants()) do
		if descendant:IsA("GuiButton") and descendant.Name == "BuildModeButton" then
			buildModeButton = descendant
			break
		end
	end
	if not buildModeButton then
		buildModeButton = waitForVisibleButton("BuildModeButton")
	end
	if not buildModeButton then
		return
	end
	setPlayerMovementEnabled(false)
	buildModeButton:SetAttribute("ForceVisibleForTutorial", false)
	buildModeButton.Visible = false
	showButtonSpotlight(buildModeButton, function()
		local electronicsButton = waitForVisibleButton("ElectronicsCategoryButton")
		if electronicsButton then
			showButtonSpotlight(electronicsButton, function()
				local computerButton = waitForVisibleButton("ComputerItemButton")
				if computerButton then
					showButtonSpotlight(computerButton, function()
						local placeButton = waitForVisibleButton("PlaceShelfButton")
						if placeButton then
							showButtonSpotlight(placeButton, function()
								local checkoutButton = waitForVisibleButton("CashRegisterItemButton")
								if checkoutButton then
									showButtonSpotlight(checkoutButton, function()
										local checkoutPlaceButton = waitForVisibleButton("PlaceShelfButton")
										if checkoutPlaceButton then
											showButtonSpotlight(checkoutPlaceButton, function()
												guideButtonSequence({
													"BackToCategoriesButton",
													"ShelvesCategoryButton",
													"SingleWoodenShelfItemTile",
													"PlaceShelfButton",
													"BackToCategoriesButton",
													"TableCategoryButton",
													"SmallTableItemTile",
													"PlaceShelfButton",
													"BackToCategoriesButton",
													"ChairsCategoryButton",
													"SittingCushionItemTile",
													"PlaceShelfButton",
												}, 1, function()
								local buildModePanel
								for _, descendant in ipairs(playerGui:GetDescendants()) do
									if descendant.Name == "BuildModePanel" and descendant:IsA("GuiObject") then
										buildModePanel = descendant
										break
									end
								end
								local closeButton = buildModePanel and waitForVisibleButton("CloseButton", buildModePanel)
								if closeButton then
									showButtonSpotlight(closeButton, function()
										buildModeButton:SetAttribute("ForceVisibleForTutorial", false)
										buildModeButton:SetAttribute("HiddenForCleaningTutorial", true)
										buildModeButton.Visible = false
										localPlayer:SetAttribute("TutorialCushionLock", false)
										localPlayer:SetAttribute("CleaningTutorialActive", false)
										updateTutorialPromptVisibility()
										restoreButtonInputs()
										setPlayerMovementEnabled(true)
										if tutorialBarrier then tutorialBarrier:Destroy() end
										if tutorialMessage then tutorialMessage:Destroy() end
										activeTutorialBarrier = nil
										activeTutorialMessage = nil
										addComputerWorldArrow(plot)
									end, true)
								end
												end)
											end, true)
										else
										setPlayerMovementEnabled(true)
										end
									end, true)
								else
									setPlayerMovementEnabled(true)
								end
							end, true)
						else
							setPlayerMovementEnabled(true)
						end
					end, true)
				else
					setPlayerMovementEnabled(true)
				end
			end, true)
		else
			setPlayerMovementEnabled(true)
		end
	end, true)
	buildModeButton:SetAttribute("HiddenForCleaningTutorial", false)
	buildModeButton:SetAttribute("ForceVisibleForTutorial", true)
	buildModeButton.Visible = true
end

local function startFloorOneTutorial(plot)
	if ReplicatedStorage:GetAttribute("CleaningTutorialsEnabled") ~= true then
		disableTutorialMode()
		return
	end
	if tutorialHasStarted then
		return
	end
	if typeof(plot) ~= "Instance" or not plot:IsA("Model")
		or tonumber(plot:GetAttribute("OwnerUserId")) ~= localPlayer.UserId then
		return
	end
	activeTutorialPlot = plot
	local savedStage = localPlayer:GetAttribute("CleaningTutorialStage")
	if savedStage == "ComputerReached" then
		tutorialHasStarted = true
		addComputerWorldArrow(plot)
		return
	elseif savedStage == "BooksDelivered" or savedStage == "BookCollected"
		or savedStage == "CustomerCheckout" or savedStage == "Completed" then
		tutorialHasStarted = true
		updatePostOrderTutorialArrows(plot)
		return
	end
	local resumeBuildMode = savedStage == "BuildMode"
	local floorOne = plot:WaitForChild("Square1", 30)
	local starterItems = floorOne and floorOne:WaitForChild("Floor1StarterItems", 30)
	if not starterItems then
		return
	end
	tutorialHasStarted = true
	local generation = tutorialGeneration
	if savedStage == nil or savedStage == "NotStarted" then
		localPlayer:SetAttribute("CleaningTutorialStage", "Cleaning")
		setTutorialStageEvent:FireServer("Cleaning")
	end
	localPlayer:SetAttribute("CleaningTutorialActive", true)
	updateTutorialPromptVisibility()
	if not waitUntilPlayerEntersFloor(floorOne) or generation ~= tutorialGeneration then
		return
	end
	local tutorialBarrier = createTutorialBarrier(plot)
	activeTutorialBarrier = tutorialBarrier
	local tutorialMessage = createTutorialMessage()
	activeTutorialMessage = tutorialMessage
	setBuildModeTutorialHidden(true)
	if resumeBuildMode then
		addBuildModeSpotlight(plot, tutorialBarrier, tutorialMessage)
		return
	end
	local remainingItems = 0
	local cleanedItems = if savedStage == "Cleanup1" then 1
		elseif savedStage == "Cleanup2" then 2
		elseif savedStage == "Cleanup3" then 3 else 0
	local resolvedItems = {}
	local function resolveItem(item)
		if generation ~= tutorialGeneration or resolvedItems[item] then
			return
		end
		resolvedItems[item] = true
		cleanedItems += 1
		remainingItems = math.max(0, remainingItems - 1)
		local cleanupCheckpoint = math.min(cleanedItems, 3)
		local cleanupStage = "Cleanup" .. tostring(cleanupCheckpoint)
		localPlayer:SetAttribute("CleaningTutorialStage", cleanupStage)
		setTutorialStageEvent:FireServer(cleanupStage)
		if cleanedItems >= 3 or remainingItems == 0 then
			addBuildModeSpotlight(plot, tutorialBarrier, tutorialMessage)
		end
	end
	local function watchCleanupItem(item)
		if generation ~= tutorialGeneration or not isFloorOneCleanupItem(item) or resolvedItems[item] then
			return
		end
		local cleanPrompt = item:FindFirstChild("CleanPrompt", true)
		if cleanPrompt then
			tutorialPromptAllowlist[cleanPrompt] = true
			updateTutorialPromptVisibility()
		end
		remainingItems += 1
		addCleanupArrow(item)
		item.Destroying:Connect(function()
			resolveItem(item)
		end)
		item.AncestryChanged:Connect(function(_, parent)
			if parent == nil then
				resolveItem(item)
			end
		end)
		local function onCleaningStarted()
			if item:GetAttribute("CleaningInProgress") == true then
				local arrow = item:FindFirstChild("FirstClaimCleanupArrow", true)
				if arrow then
					arrow:Destroy()
				end
				resolveItem(item)
			end
		end
		item:GetAttributeChangedSignal("CleaningInProgress"):Connect(onCleaningStarted)
		onCleaningStarted()
	end
	for _, item in ipairs(starterItems:GetChildren()) do
		watchCleanupItem(item)
	end
	starterItems.ChildAdded:Connect(watchCleanupItem)
	if remainingItems == 0 then
		addBuildModeSpotlight(plot, tutorialBarrier, tutorialMessage)
	end
end

tutorialEvent.OnClientEvent:Connect(startFloorOneTutorial)
