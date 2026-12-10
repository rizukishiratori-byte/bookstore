local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local ContentProvider = game:GetService("ContentProvider")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local yenSymbol = utf8.char(165)
local uiClickSound = Instance.new("Sound")
uiClickSound.Name = "UIButtonClickSound"
uiClickSound.SoundId = "rbxassetid://6895079853"
uiClickSound.Volume = 0.4
uiClickSound.PlaybackSpeed = 1.15
uiClickSound.Parent = SoundService

task.spawn(function()
	pcall(function()
		ContentProvider:PreloadAsync({uiClickSound})
	end)
end)

local function addButtonClickSound(button)
	if not button:IsA("GuiButton") or button:GetAttribute("UISoundBound") then
		return
	end
	button:SetAttribute("UISoundBound", true)
	button.Activated:Connect(function()
		uiClickSound.TimePosition = 0
		uiClickSound:Play()
	end)
end

for _, descendant in ipairs(playerGui:GetDescendants()) do
	if descendant:IsA("GuiButton") then
		addButtonClickSound(descendant)
	end
end
playerGui.DescendantAdded:Connect(function(descendant)
	if descendant:IsA("GuiButton") then
		addButtonClickSound(descendant)
	end
end)

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "ScreenGUI"
screenGui.ResetOnSpawn = false
screenGui.DisplayOrder = 10
screenGui.IgnoreGuiInset = false
screenGui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
screenGui.Parent = playerGui

local cashPanel = Instance.new("Frame")
cashPanel.Name = "CashPanel"
cashPanel.AnchorPoint = Vector2.new(0, 1)
cashPanel.Position = UDim2.new(0, 18, 1, -18)
cashPanel.Size = UDim2.fromOffset(150, 42)
cashPanel.BackgroundColor3 = Color3.fromRGB(30, 42, 35)
cashPanel.BackgroundTransparency = 0.08
cashPanel.BorderSizePixel = 0
cashPanel.Parent = screenGui

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 10)
corner.Parent = cashPanel

local stroke = Instance.new("UIStroke")
stroke.Color = Color3.fromRGB(116, 166, 116)
stroke.Transparency = 0.25
stroke.Thickness = 1.25
stroke.Parent = cashPanel

local cashText = Instance.new("TextLabel")
cashText.Name = "CashAmount"
cashText.BackgroundTransparency = 1
cashText.Position = UDim2.fromOffset(10, 0)
cashText.Size = UDim2.new(1, -20, 1, 0)
cashText.Font = Enum.Font.GothamBold
cashText.TextColor3 = Color3.fromRGB(255, 239, 157)
cashText.TextScaled = true
cashText.TextXAlignment = Enum.TextXAlignment.Right
cashText.Parent = cashPanel

local textConstraint = Instance.new("UITextSizeConstraint")
textConstraint.MinTextSize = 13
textConstraint.MaxTextSize = 21
textConstraint.Parent = cashText

local BuildMode = require(script.Parent:WaitForChild("BuildMode"))
BuildMode.init({
	player = player,
	screenGui = screenGui,
	addButtonClickSound = addButtonClickSound,
})

local developerSettingsUsernames = {
	rhyzeeel = true,
	arifureta31 = true,
	jskrst = true,
}

if developerSettingsUsernames[string.lower(player.Name)] then
	local developerSettingsButton = Instance.new("TextButton")
	developerSettingsButton.Name = "DeveloperSettingsButton"
	developerSettingsButton.AnchorPoint = Vector2.new(0, 0.5)
	developerSettingsButton.Position = UDim2.new(0, 18, 0.25, 0)
	developerSettingsButton.Size = UDim2.fromOffset(152, 34)
	developerSettingsButton.BackgroundColor3 = Color3.fromRGB(43, 48, 61)
	developerSettingsButton.BorderSizePixel = 0
	developerSettingsButton.AutoButtonColor = true
	developerSettingsButton.Font = Enum.Font.GothamBold
	developerSettingsButton.Text = "Developer Settings"
	developerSettingsButton.TextColor3 = Color3.fromRGB(238, 240, 247)
	developerSettingsButton.TextScaled = true
	developerSettingsButton.Parent = screenGui
	local settingsButtonCorner = Instance.new("UICorner")
	settingsButtonCorner.CornerRadius = UDim.new(0, 9)
	settingsButtonCorner.Parent = developerSettingsButton
	local settingsButtonStroke = Instance.new("UIStroke")
	settingsButtonStroke.Color = Color3.fromRGB(135, 151, 185)
	settingsButtonStroke.Transparency = 0.2
	settingsButtonStroke.Thickness = 1.2
	settingsButtonStroke.Parent = developerSettingsButton
	local settingsButtonTextConstraint = Instance.new("UITextSizeConstraint")
	settingsButtonTextConstraint.MinTextSize = 12
	settingsButtonTextConstraint.MaxTextSize = 15
	settingsButtonTextConstraint.Parent = developerSettingsButton
	addButtonClickSound(developerSettingsButton)

	local settingsPanel = Instance.new("Frame")
	settingsPanel.Name = "DeveloperSettingsPanel"
	settingsPanel.Position = UDim2.new(0, 18, 0.25, 26)
	settingsPanel.Size = UDim2.fromOffset(250, 330)
	settingsPanel.BackgroundColor3 = Color3.fromRGB(32, 36, 47)
	settingsPanel.BackgroundTransparency = 0.04
	settingsPanel.BorderSizePixel = 0
	settingsPanel.Visible = false
	settingsPanel.Parent = screenGui
	local panelCorner = Instance.new("UICorner")
	panelCorner.CornerRadius = UDim.new(0, 10)
	panelCorner.Parent = settingsPanel
	local panelStroke = Instance.new("UIStroke")
	panelStroke.Color = Color3.fromRGB(135, 151, 185)
	panelStroke.Transparency = 0.25
	panelStroke.Thickness = 1.2
	panelStroke.Parent = settingsPanel

	local panelTitle = Instance.new("TextLabel")
	panelTitle.Name = "PanelTitle"
	panelTitle.Position = UDim2.fromOffset(12, 8)
	panelTitle.Size = UDim2.new(1, -24, 0, 24)
	panelTitle.BackgroundTransparency = 1
	panelTitle.Font = Enum.Font.GothamBold
	panelTitle.Text = "Developer Settings"
	panelTitle.TextColor3 = Color3.fromRGB(238, 240, 247)
	panelTitle.TextSize = 14
	panelTitle.TextXAlignment = Enum.TextXAlignment.Left
	panelTitle.Parent = settingsPanel
	local accessNote = Instance.new("TextLabel")
	accessNote.Name = "AccessNote"
	accessNote.Position = UDim2.fromOffset(34, 32)
	accessNote.Size = UDim2.new(1, -46, 0, 44)
	accessNote.BackgroundTransparency = 1
	accessNote.Font = Enum.Font.GothamMedium
	accessNote.Text = "This feature is only visible\nfor special players."
	accessNote.TextColor3 = Color3.fromRGB(190, 198, 215)
	accessNote.TextSize = 9
	accessNote.TextWrapped = true
	accessNote.TextXAlignment = Enum.TextXAlignment.Left
	accessNote.Parent = settingsPanel
	local accessNoteTextConstraint = Instance.new("UITextSizeConstraint")
	accessNoteTextConstraint.MinTextSize = 9
	accessNoteTextConstraint.MaxTextSize = 9
	accessNoteTextConstraint.Parent = accessNote

	local warningIcon = Instance.new("TextLabel")
	warningIcon.Name = "WarningIcon"
	warningIcon:SetAttribute("IgnoreResolutionTextScale", true)
	warningIcon.Position = UDim2.fromOffset(12, 46)
	warningIcon.Size = UDim2.fromOffset(16, 16)
	warningIcon.BackgroundColor3 = Color3.fromRGB(245, 190, 75)
	warningIcon.BorderSizePixel = 0
	warningIcon.Font = Enum.Font.GothamBlack
	warningIcon.Text = "!"
	warningIcon.TextColor3 = Color3.fromRGB(50, 39, 23)
	warningIcon.TextSize = 12
	warningIcon.Parent = settingsPanel
	local warningIconCorner = Instance.new("UICorner")
	warningIconCorner.CornerRadius = UDim.new(1, 0)
	warningIconCorner.Parent = warningIcon

	local resetButton = Instance.new("TextButton")
	resetButton.Name = "ResetProgressButton"
	resetButton.Position = UDim2.new(0, 30, 0, 82)
	resetButton.Size = UDim2.fromOffset(190, 30)
	resetButton.BackgroundColor3 = Color3.fromRGB(205, 70, 95)
	resetButton.BorderSizePixel = 0
	resetButton.AutoButtonColor = true
	resetButton.Font = Enum.Font.GothamBold
	resetButton.Text = "Reset"
	resetButton.TextColor3 = Color3.fromRGB(255, 255, 255)
	resetButton.TextScaled = true
	resetButton.Parent = settingsPanel
	local resetCorner = Instance.new("UICorner")
	resetCorner.CornerRadius = UDim.new(0, 8)
	resetCorner.Parent = resetButton
	local resetStroke = Instance.new("UIStroke")
	resetStroke.Color = Color3.fromRGB(255, 185, 195)
	resetStroke.Transparency = 0.1
	resetStroke.Thickness = 1.25
	resetStroke.Parent = resetButton
	local resetTextConstraint = Instance.new("UITextSizeConstraint")
	resetTextConstraint.MinTextSize = 13
	resetTextConstraint.MaxTextSize = 18
	resetTextConstraint.Parent = resetButton
	addButtonClickSound(resetButton)

	local addMoneyButton = Instance.new("TextButton")
	addMoneyButton.Name = "AddMoneyButton"
	addMoneyButton.Position = UDim2.new(0, 30, 0, 122)
	addMoneyButton.Size = UDim2.fromOffset(190, 30)
	addMoneyButton.BackgroundColor3 = Color3.fromRGB(57, 132, 91)
	addMoneyButton.BorderSizePixel = 0
	addMoneyButton.AutoButtonColor = true
	addMoneyButton.Font = Enum.Font.GothamBold
	addMoneyButton.Text = "+ Money"
	addMoneyButton.TextColor3 = Color3.fromRGB(245, 255, 247)
	addMoneyButton.TextScaled = true
	addMoneyButton.Parent = settingsPanel
	local addMoneyCorner = Instance.new("UICorner")
	addMoneyCorner.CornerRadius = UDim.new(0, 8)
	addMoneyCorner.Parent = addMoneyButton
	local addMoneyStroke = Instance.new("UIStroke")
	addMoneyStroke.Color = Color3.fromRGB(152, 220, 172)
	addMoneyStroke.Transparency = 0.2
	addMoneyStroke.Thickness = 1.1
	addMoneyStroke.Parent = addMoneyButton
	local addMoneyTextConstraint = Instance.new("UITextSizeConstraint")
	addMoneyTextConstraint.MinTextSize = 13
	addMoneyTextConstraint.MaxTextSize = 18
	addMoneyTextConstraint.Parent = addMoneyButton
	addButtonClickSound(addMoneyButton)

	local teleportButton = Instance.new("TextButton")
	teleportButton.Name = "DeveloperTeleportButton"
	teleportButton.Position = UDim2.fromOffset(30, 162)
	teleportButton.Size = UDim2.fromOffset(190, 30)
	teleportButton.BackgroundColor3 = Color3.fromRGB(64, 104, 166)
	teleportButton.BorderSizePixel = 0
	teleportButton.Font = Enum.Font.GothamBold
	teleportButton.Text = "Teleport"
	teleportButton.TextColor3 = Color3.fromRGB(255, 255, 255)
	teleportButton.TextScaled = true
	teleportButton.Parent = settingsPanel
	local teleportCorner = Instance.new("UICorner")
	teleportCorner.CornerRadius = UDim.new(0, 8)
	teleportCorner.Parent = teleportButton
	local teleportStroke = Instance.new("UIStroke")
	teleportStroke.Color = Color3.fromRGB(160, 190, 235)
	teleportStroke.Transparency = 0.2
	teleportStroke.Thickness = 1.1
	teleportStroke.Parent = teleportButton
	local teleportTextConstraint = Instance.new("UITextSizeConstraint")
	teleportTextConstraint.MinTextSize = 13
	teleportTextConstraint.MaxTextSize = 18
	teleportTextConstraint.Parent = teleportButton
	addButtonClickSound(teleportButton)

	local teleportAreas = Instance.new("Frame")
	teleportAreas.Name = "TeleportAreas"
	teleportAreas.Position = UDim2.fromOffset(30, 198)
	teleportAreas.Size = UDim2.fromOffset(190, 112)
	teleportAreas.BackgroundTransparency = 1
	teleportAreas.Visible = false
	teleportAreas.Parent = settingsPanel
	local destinations = {
		{Label = "Furnitures", Target = "Furnitures"},
		{Label = "Book Products", Target = "Book Products Area"},
		{Label = "Donations", Target = "DonationPlot"},
	}
	for index, destination in ipairs(destinations) do
		local button = Instance.new("TextButton")
		button.Name = destination.Target:gsub("[^%w]", "") .. "TeleportButton"
		button.Position = UDim2.fromOffset(0, (index - 1) * 36)
		button.Size = UDim2.new(1, 0, 0, 30)
		button.BackgroundColor3 = Color3.fromRGB(73, 80, 99)
		button.BorderSizePixel = 0
		button.Font = Enum.Font.GothamBold
		button.Text = destination.Label
		button.TextColor3 = Color3.fromRGB(245, 246, 250)
		button.TextScaled = true
		button.Parent = teleportAreas
		local destinationCorner = Instance.new("UICorner")
		destinationCorner.CornerRadius = UDim.new(0, 8)
		destinationCorner.Parent = button
		local destinationStroke = Instance.new("UIStroke")
		destinationStroke.Color = Color3.fromRGB(135, 151, 185)
		destinationStroke.Transparency = 0.2
		destinationStroke.Thickness = 1.1
		destinationStroke.Parent = button
		local destinationTextConstraint = Instance.new("UITextSizeConstraint")
		destinationTextConstraint.MinTextSize = 13
		destinationTextConstraint.MaxTextSize = 18
		destinationTextConstraint.Parent = button
		addButtonClickSound(button)
		button.Activated:Connect(function()
			local target = workspace:FindFirstChild(destination.Target, true)
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if not target or not root then
				return
			end
			local targetCFrame
			if target:IsA("Model") then
				targetCFrame = target:GetPivot()
			elseif target:IsA("BasePart") then
				targetCFrame = target.CFrame
			else
				return
			end
			root.CFrame = targetCFrame + Vector3.new(0, 5, 12)
		end)
	end
	teleportButton.Activated:Connect(function()
		teleportAreas.Visible = not teleportAreas.Visible
		settingsPanel.Size = UDim2.fromOffset(250, teleportAreas.Visible and 330 or 210)
	end)

	local resetConfirmation = Instance.new("Frame")
	resetConfirmation.Name = "ResetConfirmation"
	resetConfirmation.Position = UDim2.new(0, 0, 0, 56)
	resetConfirmation.Size = UDim2.new(1, 0, 0, 98)
	resetConfirmation.BackgroundColor3 = Color3.fromRGB(32, 36, 47)
	resetConfirmation.BackgroundTransparency = 0.02
	resetConfirmation.BorderSizePixel = 0
	resetConfirmation.Active = true
	resetConfirmation.Visible = false
	resetConfirmation.ZIndex = 5
	resetConfirmation.Parent = settingsPanel
	local confirmationCorner = Instance.new("UICorner")
	confirmationCorner.CornerRadius = UDim.new(0, 9)
	confirmationCorner.Parent = resetConfirmation
	local confirmationStroke = Instance.new("UIStroke")
	confirmationStroke.Color = Color3.fromRGB(205, 70, 95)
	confirmationStroke.Transparency = 0.15
	confirmationStroke.Thickness = 1.3
	confirmationStroke.Parent = resetConfirmation

	local confirmationText = Instance.new("TextLabel")
	confirmationText.Name = "ConfirmationText"
	confirmationText.Position = UDim2.fromOffset(10, 5)
	confirmationText.Size = UDim2.new(1, -20, 0, 38)
	confirmationText.BackgroundTransparency = 1
	confirmationText.Font = Enum.Font.GothamMedium
	confirmationText.Text = "Reset all progress?\nThis cannot be undone."
	confirmationText.TextColor3 = Color3.fromRGB(255, 239, 240)
	confirmationText.TextScaled = true
	confirmationText.TextWrapped = true
	confirmationText.ZIndex = 6
	confirmationText.Parent = resetConfirmation

	local confirmResetButton = Instance.new("TextButton")
	confirmResetButton.Name = "ConfirmResetButton"
	confirmResetButton.Position = UDim2.fromOffset(12, 54)
	confirmResetButton.Size = UDim2.fromOffset(108, 34)
	confirmResetButton.BackgroundColor3 = Color3.fromRGB(190, 54, 78)
	confirmResetButton.BorderSizePixel = 0
	confirmResetButton.Font = Enum.Font.GothamBold
	confirmResetButton.Text = "Confirm Reset"
	confirmResetButton.TextColor3 = Color3.fromRGB(255, 255, 255)
	confirmResetButton.TextScaled = true
	confirmResetButton.ZIndex = 6
	confirmResetButton.Parent = resetConfirmation
	local confirmResetCorner = Instance.new("UICorner")
	confirmResetCorner.CornerRadius = UDim.new(0, 7)
	confirmResetCorner.Parent = confirmResetButton
	local confirmResetTextConstraint = Instance.new("UITextSizeConstraint")
	confirmResetTextConstraint.MinTextSize = 10
	confirmResetTextConstraint.MaxTextSize = 15
	confirmResetTextConstraint.Parent = confirmResetButton
	addButtonClickSound(confirmResetButton)

	local cancelResetButton = Instance.new("TextButton")
	cancelResetButton.Name = "CancelResetButton"
	cancelResetButton.Position = UDim2.fromOffset(130, 54)
	cancelResetButton.Size = UDim2.fromOffset(108, 34)
	cancelResetButton.BackgroundColor3 = Color3.fromRGB(73, 80, 99)
	cancelResetButton.BorderSizePixel = 0
	cancelResetButton.Font = Enum.Font.GothamBold
	cancelResetButton.Text = "Cancel"
	cancelResetButton.TextColor3 = Color3.fromRGB(245, 246, 250)
	cancelResetButton.TextScaled = true
	cancelResetButton.ZIndex = 6
	cancelResetButton.Parent = resetConfirmation
	local cancelResetCorner = Instance.new("UICorner")
	cancelResetCorner.CornerRadius = UDim.new(0, 7)
	cancelResetCorner.Parent = cancelResetButton
	local cancelResetTextConstraint = Instance.new("UITextSizeConstraint")
	cancelResetTextConstraint.MinTextSize = 11
	cancelResetTextConstraint.MaxTextSize = 16
	cancelResetTextConstraint.Parent = cancelResetButton
	addButtonClickSound(cancelResetButton)

	developerSettingsButton.Activated:Connect(function()
		settingsPanel.Visible = not settingsPanel.Visible
		if not settingsPanel.Visible then
			resetConfirmation.Visible = false
		end
	end)
	resetButton.Activated:Connect(function()
		resetConfirmation.Visible = true
	end)
	confirmResetButton.Activated:Connect(function()
		resetConfirmation.Visible = false
		ReplicatedStorage:WaitForChild("ResetPlayerProgress"):FireServer()
	end)
	cancelResetButton.Activated:Connect(function()
		resetConfirmation.Visible = false
	end)
	addMoneyButton.Activated:Connect(function()
		ReplicatedStorage:WaitForChild("DeveloperAddMoney"):FireServer()
	end)
end

local function formatCash(value)
	local rounded = math.floor(tonumber(value) or 0)
	local formatted = tostring(math.abs(rounded))
	while true do
		local updated, replacements = formatted:gsub("^(%d+)(%d%d%d)", "%1,%2")
		formatted = updated
		if replacements == 0 then
			break
		end
	end
	return (rounded < 0 and "-" .. yenSymbol .. " " or yenSymbol .. " ") .. formatted
end

local function getCashValue()
	for _, name in ipairs({"Cash", "Yen", "Money"}) do
		local attribute = player:GetAttribute(name)
		if attribute ~= nil then
			return attribute
		end
	end
	local leaderstats = player:FindFirstChild("leaderstats")
	if leaderstats then
		for _, name in ipairs({"Cash", "Yen", "Money"}) do
			local stat = leaderstats:FindFirstChild(name)
			if stat and (stat:IsA("IntValue") or stat:IsA("NumberValue") or stat:IsA("StringValue")) then
				return stat.Value
			end
		end
	end
	return 0
end

local function refreshCash()
	cashText.Text = formatCash(getCashValue())
end

for _, name in ipairs({"Cash", "Yen", "Money"}) do
	player:GetAttributeChangedSignal(name):Connect(refreshCash)
end

local function watchLeaderstats(leaderstats)
	local function watchStat(stat)
		if stat.Name == "Cash" or stat.Name == "Yen" or stat.Name == "Money" then
			if stat:IsA("IntValue") or stat:IsA("NumberValue") or stat:IsA("StringValue") then
				stat:GetPropertyChangedSignal("Value"):Connect(refreshCash)
				refreshCash()
			end
		end
	end
	for _, stat in ipairs(leaderstats:GetChildren()) do
		watchStat(stat)
	end
	leaderstats.ChildAdded:Connect(watchStat)
	leaderstats.ChildRemoved:Connect(refreshCash)
end

local existingLeaderstats = player:FindFirstChild("leaderstats")
if existingLeaderstats then
	watchLeaderstats(existingLeaderstats)
end
player.ChildAdded:Connect(function(child)
	if child.Name == "leaderstats" then
		watchLeaderstats(child)
		refreshCash()
	end
end)

refreshCash()
