local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
local scaleByGuiObject = {}
local scaleByInteractionButton = {}
local updateScale
local minimumScaledTextSize = 17

local function isInteractionLabel(instance)
	local current = instance
	while current and current ~= playerGui do
		local normalizedName = string.lower(current.Name)
		if string.find(normalizedName, "interaction", 1, true)
			or string.find(normalizedName, "prompt", 1, true) then
			return true
		end
		current = current.Parent
	end
	return false
end

local function isObjectNameLabel(instance)
	if instance.Name ~= "ItemName" then
		return false
	end
	local parent = instance.Parent
	return parent ~= nil and (
		string.find(parent.Name, "ItemTile", 1, true) ~= nil
		or parent.Name == "ComputerItemButton"
		or parent.Name == "CashRegisterItemButton"
	)
end

local function getMinimumTextSize(instance)
	local current = instance
	while current and current ~= playerGui do
		if current.Name == "AccessNote" then
			return 5
		end
		if current:IsA("ScreenGui") and current.Name == "BookProductsComputerGui" then
			return 12
		end
		current = current.Parent
	end
	return minimumScaledTextSize
end

local function bindTextObject(instance)
	if not (instance:IsA("TextLabel") or instance:IsA("TextButton") or instance:IsA("TextBox")) then
		return
	end
	if instance:GetAttribute("IgnoreResolutionTextScale") == true then
		return
	end
	if isInteractionLabel(instance) or isObjectNameLabel(instance) then
		return
	end
	local minimumTextSize = getMinimumTextSize(instance)
	instance.TextScaled = true
	local textConstraint = instance:FindFirstChildOfClass("UITextSizeConstraint")
	local createdConstraint = false
	if not textConstraint then
		textConstraint = Instance.new("UITextSizeConstraint")
		textConstraint.Parent = instance
		createdConstraint = true
	end
	textConstraint.MinTextSize = math.max(textConstraint.MinTextSize, minimumTextSize)
	if createdConstraint then
		textConstraint.MaxTextSize = math.clamp(instance.TextSize, minimumTextSize, 34)
	else
		textConstraint.MaxTextSize = math.clamp(
			math.max(textConstraint.MaxTextSize, instance.TextSize, minimumTextSize),
			minimumTextSize,
			34
		)
	end
end

local function bindGuiObject(guiObject)
	if not guiObject:IsA("GuiObject") then
		return
	end
	if guiObject:GetAttribute("IgnoreResolutionScale") == true then
		return
	end
	local uiScale = guiObject:FindFirstChildOfClass("UIScale")
	if not uiScale then
		uiScale = Instance.new("UIScale")
		uiScale.Parent = guiObject
	end
	scaleByGuiObject[guiObject] = uiScale
	if updateScale then
		updateScale()
	end
end

local function bindInteractionButton(button)
	if not button:IsA("GuiButton") or button:GetAttribute("IgnoreResolutionScale") == true
		or scaleByInteractionButton[button] then
		return
	end
	local buttonScale = Instance.new("UIScale")
	buttonScale.Name = "SmallScreenInteractionScale"
	buttonScale.Parent = button
	scaleByInteractionButton[button] = buttonScale
	if updateScale then
		updateScale()
	end
end

local function bindScreenGui(screenGui)
	if screenGui.Name == "BookProductsComputerGui" then
		screenGui:GetAttributeChangedSignal("ScaleContentsTogether"):Connect(function()
			if updateScale then updateScale() end
		end)
	end
	local function bindResponsiveDescendant(descendant)
		if descendant:IsA("GuiObject") and descendant:GetAttribute("UseResolutionScale") == true then
			bindGuiObject(descendant)
		end
		if descendant:IsA("GuiButton") then
			bindInteractionButton(descendant)
		end
		bindTextObject(descendant)
	end
	for _, child in ipairs(screenGui:GetChildren()) do
		bindGuiObject(child)
	end
	screenGui.ChildAdded:Connect(bindGuiObject)
	for _, descendant in ipairs(screenGui:GetDescendants()) do
		bindResponsiveDescendant(descendant)
	end
	screenGui.DescendantAdded:Connect(bindResponsiveDescendant)
end

for _, child in ipairs(playerGui:GetChildren()) do
	if child:IsA("ScreenGui") then
		bindScreenGui(child)
	end
end
playerGui.ChildAdded:Connect(function(child)
	if child:IsA("ScreenGui") then
		bindScreenGui(child)
	end
end)

updateScale = function()
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	local viewport = camera.ViewportSize
	local safeInsets = GuiService:GetGuiInset()
	local usableHeight = math.max(1, viewport.Y - safeInsets.Y)
	local scale = math.clamp(math.min(viewport.X / 1280, usableHeight / 720), 0.72, 1.15)
	local interactionButtonScale = math.clamp(0.85 + (scale - 0.72) * (0.15 / 0.28), 0.85, 1)
	-- The desktop computer scales its entire window. Its nested controls
	-- still use the existing per-control adjustments on compact screens.
	local computer = playerGui:FindFirstChild("BookProductsComputerGui")
	local scaleTogether = computer and computer:GetAttribute("ScaleContentsTogether")
	playerGui:SetAttribute("BookProductsThumbnailColumns", 3)
	for guiObject, uiScale in pairs(scaleByGuiObject) do
		if guiObject.Parent and uiScale.Parent == guiObject then
			if guiObject.Name == "InventoryBar" then
				uiScale.Scale = math.min(scale, (viewport.X - 16) / guiObject.Size.X.Offset)
			else
				uiScale.Scale = if scaleTogether and guiObject:IsDescendantOf(computer) then 1 else scale
			end
		else
			scaleByGuiObject[guiObject] = nil
		end
	end
	for button, uiScale in pairs(scaleByInteractionButton) do
		if button.Parent and uiScale.Parent == button then
			uiScale.Scale = if scaleTogether and button:IsDescendantOf(computer) then 1 else interactionButtonScale
		else
			scaleByInteractionButton[button] = nil
		end
	end

	local screenGui = playerGui:FindFirstChild("ScreenGUI")
	local buildModePanel = screenGui and screenGui:FindFirstChild("BuildModePanel")
	if buildModePanel then
		local panelHeight = 420
		local panelTopOffset = math.max(16, math.min(124, usableHeight - panelHeight * scale - 16))
		buildModePanel.Position = UDim2.new(1, -4, 0, panelTopOffset)
	end
end

local function bindCamera()
	local camera = Workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(updateScale)
	end
	updateScale()
end

Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(bindCamera)
bindCamera()
