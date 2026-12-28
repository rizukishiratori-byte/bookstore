local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local ContentProvider = game:GetService("ContentProvider")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local yenSymbol = utf8.char(165)

local function getSettingsSoundGroup(name)
	local group = SoundService:FindFirstChild(name)
	if group then
		assert(group:IsA("SoundGroup"), name .. " must be a SoundGroup.")
		return group
	end
	group = Instance.new("SoundGroup")
	group.Name = name
	group.Parent = SoundService
	return group
end

local musicSoundGroup = getSettingsSoundGroup("PlayerSettingsMusic")
local effectsSoundGroup = getSettingsSoundGroup("PlayerSettingsEffects")

local function assignSettingsSoundGroup(instance)
	if not instance:IsA("Sound") then return end
	local isMusic = string.find(string.lower(instance.Name), "music", 1, true) ~= nil
	instance.SoundGroup = if isMusic then musicSoundGroup else effectsSoundGroup
end

for _, descendant in ipairs(game:GetDescendants()) do
	assignSettingsSoundGroup(descendant)
end
game.DescendantAdded:Connect(assignSettingsSoundGroup)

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
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Global
screenGui.IgnoreGuiInset = false
screenGui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
screenGui.Parent = playerGui

local gameClockPanel = Instance.new("Frame")
gameClockPanel.Name = "GameClockPanel"
gameClockPanel.AnchorPoint = Vector2.new(0.5, 0)
gameClockPanel.Position = UDim2.new(0.5, 0, 0, 12)
gameClockPanel.Size = UDim2.fromOffset(410, 50)
gameClockPanel.BackgroundColor3 = Color3.fromRGB(255, 250, 253)
gameClockPanel.BackgroundTransparency = 0.12
gameClockPanel.BorderSizePixel = 0
gameClockPanel.ZIndex = 20
gameClockPanel.Parent = screenGui

local gameClockCorner = Instance.new("UICorner")
gameClockCorner.CornerRadius = UDim.new(0, 12)
gameClockCorner.Parent = gameClockPanel

local gameClockStroke = Instance.new("UIStroke")
gameClockStroke.Color = Color3.fromRGB(255, 190, 215)
gameClockStroke.Transparency = 0.08
gameClockStroke.Thickness = 1.5
gameClockStroke.Parent = gameClockPanel

local gameClockContent = Instance.new("Frame")
gameClockContent.Name = "ClockContent"
gameClockContent.Size = UDim2.fromScale(1, 1)
gameClockContent.BackgroundTransparency = 1
gameClockContent.ZIndex = 21
gameClockContent.Parent = gameClockPanel

local gameClockLayout = Instance.new("UIListLayout")
gameClockLayout.FillDirection = Enum.FillDirection.Horizontal
gameClockLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
gameClockLayout.VerticalAlignment = Enum.VerticalAlignment.Center
gameClockLayout.SortOrder = Enum.SortOrder.LayoutOrder
gameClockLayout.Padding = UDim.new(0, 8)
gameClockLayout.Parent = gameClockContent

local gameClockIcon = Instance.new("TextLabel")
gameClockIcon.Name = "TimeIcon"
gameClockIcon.LayoutOrder = 1
gameClockIcon.Size = UDim2.fromOffset(38, 38)
gameClockIcon.BackgroundTransparency = 1
gameClockIcon.Font = Enum.Font.GothamBold
gameClockIcon.Text = "☀"
gameClockIcon.TextColor3 = Color3.fromRGB(255, 218, 112)
gameClockIcon.TextScaled = true
gameClockIcon.ZIndex = 21
gameClockIcon.Parent = gameClockContent

local gameClockIconConstraint = Instance.new("UITextSizeConstraint")
gameClockIconConstraint.MinTextSize = 22
gameClockIconConstraint.MaxTextSize = 30
gameClockIconConstraint.Parent = gameClockIcon

local gameClockText = Instance.new("TextLabel")
gameClockText.Name = "DateTime"
gameClockText.LayoutOrder = 2
gameClockText.Size = UDim2.fromOffset(0, 34)
gameClockText.AutomaticSize = Enum.AutomaticSize.X
gameClockText.BackgroundTransparency = 1
gameClockText.Font = Enum.Font.GothamBold
gameClockText.Text = "MONDAY · 7:30 AM · MORNING"
gameClockText.TextColor3 = Color3.fromRGB(91, 35, 62)
gameClockText.TextSize = 15
gameClockText.TextWrapped = false
gameClockText.TextXAlignment = Enum.TextXAlignment.Left
gameClockText.TextYAlignment = Enum.TextYAlignment.Center
gameClockText:SetAttribute("IgnoreResolutionTextScale", true)
gameClockText.ZIndex = 21
gameClockText.Parent = gameClockContent

local weekdays = {"Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"}
local function updateGameClock()
	local clockTime = (tonumber(Lighting:GetAttribute("DayNightClockTime")) or Lighting.ClockTime) % 24
	local hour24 = math.floor(clockTime)
	local minute = math.floor((clockTime - hour24) * 60)
	local period = if hour24 < 12 then "AM" else "PM"
	local hour12 = hour24 % 12
	if hour12 == 0 then hour12 = 12 end
	local dayIndex = math.floor(tonumber(Lighting:GetAttribute("DayNightDayIndex")) or 1)
	local dayName = weekdays[(dayIndex - 1) % #weekdays + 1]
	local dayPeriod = if hour24 < 12 then "MORNING" elseif hour24 < 19 then "AFTERNOON" else "NIGHT"

	gameClockText.Text = string.upper(dayName)
		.. "  ·  " .. string.format("%d:%02d %s", hour12, minute, period)
		.. "  ·  " .. dayPeriod
	gameClockIcon.Text = if hour24 < 19 then "☀" else "☾"
	gameClockIcon.TextColor3 = if hour24 < 12 then Color3.fromRGB(255, 218, 112)
		elseif hour24 < 19 then Color3.fromRGB(255, 166, 102)
		else Color3.fromRGB(255, 190, 215)
end

Lighting:GetAttributeChangedSignal("DayNightClockTime"):Connect(updateGameClock)
Lighting:GetAttributeChangedSignal("DayNightDayIndex"):Connect(updateGameClock)
updateGameClock()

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

local settingsButton = Instance.new("TextButton")
settingsButton.Name = "PlayerSettingsButton"
settingsButton.ZIndex = 80
settingsButton.AnchorPoint = Vector2.new(0, 0.5)
settingsButton.Position = UDim2.new(0, 18, 0.5, 0)
settingsButton.Size = UDim2.fromOffset(48, 48)
settingsButton.BackgroundColor3 = Color3.fromRGB(30, 42, 35)
settingsButton.BackgroundTransparency = 0.08
settingsButton.BorderSizePixel = 0
settingsButton.AutoButtonColor = true
settingsButton.Font = Enum.Font.GothamBold
settingsButton.Text = "⚙"
settingsButton.TextColor3 = Color3.fromRGB(255, 239, 157)
settingsButton.TextScaled = true
settingsButton.Parent = screenGui

local settingsButtonCorner = Instance.new("UICorner")
settingsButtonCorner.CornerRadius = UDim.new(0, 12)
settingsButtonCorner.Parent = settingsButton

local settingsButtonStroke = Instance.new("UIStroke")
settingsButtonStroke.Color = Color3.fromRGB(116, 166, 116)
settingsButtonStroke.Transparency = 0.25
settingsButtonStroke.Thickness = 1.25
settingsButtonStroke.Parent = settingsButton

local settingsButtonTextConstraint = Instance.new("UITextSizeConstraint")
settingsButtonTextConstraint.MinTextSize = 25
settingsButtonTextConstraint.MaxTextSize = 31
settingsButtonTextConstraint.Parent = settingsButton

local settingsPanel
settingsPanel = Instance.new("Frame")
settingsPanel.Name = "PlayerSettingsPanel"
settingsPanel.ZIndex = 60
settingsPanel.AnchorPoint = Vector2.new(0.5, 0.5)
settingsPanel.Position = UDim2.fromScale(0.5, 0.5)
settingsPanel.Size = UDim2.fromOffset(440, 420)
settingsPanel.BackgroundColor3 = Color3.fromRGB(255, 247, 231)
settingsPanel.BorderSizePixel = 0
settingsPanel.ClipsDescendants = true
settingsPanel.Visible = false
settingsPanel.Parent = screenGui

local settingsPanelCorner = Instance.new("UICorner")
settingsPanelCorner.CornerRadius = UDim.new(0, 12)
settingsPanelCorner.Parent = settingsPanel

local settingsPanelStroke = Instance.new("UIStroke")
settingsPanelStroke.Color = Color3.fromRGB(129, 45, 78)
settingsPanelStroke.Transparency = 0.15
settingsPanelStroke.Thickness = 2
settingsPanelStroke.Parent = settingsPanel

local settingsPanelScale = Instance.new("UIScale")
settingsPanelScale.Name = "ResponsiveScale"
settingsPanelScale.Parent = settingsPanel

local settingsTopBar = Instance.new("Frame")
settingsTopBar.Name = "SettingsTopBar"
settingsTopBar.Size = UDim2.new(1, 0, 0, 58)
settingsTopBar.BackgroundColor3 = Color3.fromRGB(129, 45, 78)
settingsTopBar.BorderSizePixel = 0
settingsTopBar.Parent = settingsPanel
local settingsTopBarCorner = Instance.new("UICorner")
settingsTopBarCorner.CornerRadius = UDim.new(0, 12)
settingsTopBarCorner.Parent = settingsTopBar

local settingsTitle = Instance.new("TextLabel")
settingsTitle.Name = "SettingsTitle"
settingsTitle.Position = UDim2.fromOffset(16, 5)
settingsTitle.Size = UDim2.new(1, -72, 0, 25)
settingsTitle.BackgroundTransparency = 1
settingsTitle.Font = Enum.Font.GothamBold
settingsTitle.Text = "Settings"
settingsTitle.TextColor3 = Color3.new(1, 1, 1)
settingsTitle.TextSize = 18
settingsTitle.TextXAlignment = Enum.TextXAlignment.Left
settingsTitle.Parent = settingsTopBar

local settingsSubtitle = Instance.new("TextLabel")
settingsSubtitle.Name = "SettingsSubtitle"
settingsSubtitle.Position = UDim2.fromOffset(17, 30)
settingsSubtitle.Size = UDim2.new(1, -72, 0, 20)
settingsSubtitle.BackgroundTransparency = 1
settingsSubtitle.Font = Enum.Font.GothamMedium
settingsSubtitle.Text = "Manage audio and graphics"
settingsSubtitle.TextColor3 = Color3.fromRGB(255, 221, 232)
settingsSubtitle.TextSize = 11
settingsSubtitle.TextXAlignment = Enum.TextXAlignment.Left
settingsSubtitle.Parent = settingsTopBar

local settingsCloseButton = Instance.new("TextButton")
settingsCloseButton.Name = "CloseSettingsButton"
settingsCloseButton.AnchorPoint = Vector2.new(1, 0.5)
settingsCloseButton.Position = UDim2.new(1, -13, 0.5, 0)
settingsCloseButton.Size = UDim2.fromOffset(34, 34)
settingsCloseButton.BackgroundColor3 = Color3.fromRGB(255, 231, 239)
settingsCloseButton.BorderSizePixel = 0
settingsCloseButton.Font = Enum.Font.GothamBold
settingsCloseButton.Text = "×"
settingsCloseButton.TextColor3 = Color3.fromRGB(129, 45, 78)
settingsCloseButton.TextSize = 23
settingsCloseButton.Parent = settingsTopBar
local settingsCloseCorner = Instance.new("UICorner")
settingsCloseCorner.CornerRadius = UDim.new(0, 11)
settingsCloseCorner.Parent = settingsCloseButton

local settingsBackButton = Instance.new("TextButton")
settingsBackButton.Name = "SettingsBackButton"
settingsBackButton.Position = UDim2.fromOffset(10, 12)
settingsBackButton.Size = UDim2.fromOffset(34, 34)
settingsBackButton.BackgroundColor3 = Color3.fromRGB(255, 231, 239)
settingsBackButton.BorderSizePixel = 0
settingsBackButton.Font = Enum.Font.GothamBold
settingsBackButton.Text = "‹"
settingsBackButton.TextColor3 = Color3.fromRGB(129, 45, 78)
settingsBackButton.TextSize = 27
settingsBackButton.Visible = false
settingsBackButton.Parent = settingsTopBar
local settingsBackCorner = Instance.new("UICorner")
settingsBackCorner.CornerRadius = UDim.new(0, 11)
settingsBackCorner.Parent = settingsBackButton

local function createSettingsPage(name)
	local page = Instance.new("Frame")
	page.Name = name
	page.Position = UDim2.new(0, 0, 0, 58)
	page.Size = UDim2.new(1, 0, 1, -58)
	page.BackgroundTransparency = 1
	page.Visible = false
	page.Parent = settingsPanel
	return page
end

local settingsMenuPage = createSettingsPage("SettingsMenuPage")
local audioSettingsPage = createSettingsPage("AudioSettingsPage")
local graphicsSettingsPage = createSettingsPage("GraphicsSettingsPage")

local settingsPages = {
	settingsMenuPage,
	audioSettingsPage,
	graphicsSettingsPage,
}

local function showSettingsPage(page, title, subtitle)
	for _, settingsPage in ipairs(settingsPages) do
		settingsPage.Visible = settingsPage == page
	end
	settingsTitle.Position = page == settingsMenuPage
		and UDim2.fromOffset(16, 5)
		or UDim2.fromOffset(52, 5)
	settingsTitle.Size = page == settingsMenuPage
		and UDim2.new(1, -72, 0, 25)
		or UDim2.new(1, -112, 0, 25)
	settingsTitle.Text = title
	settingsSubtitle.Position = page == settingsMenuPage
		and UDim2.fromOffset(17, 30)
		or UDim2.fromOffset(53, 30)
	settingsSubtitle.Size = page == settingsMenuPage
		and UDim2.new(1, -72, 0, 20)
		or UDim2.new(1, -112, 0, 20)
	settingsSubtitle.Text = subtitle
	settingsBackButton.Visible = page ~= settingsMenuPage
end

settingsBackButton.Activated:Connect(function()
	showSettingsPage(settingsMenuPage, "Game Settings", "Choose a settings category")
end)

local function createSettingsCategoryButton(name, text, icon, backgroundColor, strokeColor, top, onActivated)
	local button = Instance.new("TextButton")
	button.Name = name
	button.Position = UDim2.fromOffset(24, top)
	button.Size = UDim2.new(1, -48, 0, 66)
	button.BackgroundColor3 = backgroundColor
	button.BorderSizePixel = 0
	button.AutoButtonColor = true
	button.Text = ""
	button.Parent = settingsMenuPage
	local buttonCorner = Instance.new("UICorner")
	buttonCorner.CornerRadius = UDim.new(0, 10)
	buttonCorner.Parent = button
	local buttonStroke = Instance.new("UIStroke")
	buttonStroke.Color = strokeColor
	buttonStroke.Transparency = 0.55
	buttonStroke.Thickness = 1
	buttonStroke.Parent = button

	local iconLabel = Instance.new("TextLabel")
	iconLabel.Name = "CategoryIcon"
	iconLabel.Position = UDim2.fromOffset(14, 0)
	iconLabel.Size = UDim2.fromOffset(38, 66)
	iconLabel.BackgroundTransparency = 1
	iconLabel.Font = Enum.Font.GothamBold
	iconLabel.Text = icon
	iconLabel.TextColor3 = Color3.fromRGB(129, 45, 78)
	iconLabel.TextSize = 25
	iconLabel.Active = false
	iconLabel.Parent = button

	local textLabel = Instance.new("TextLabel")
	textLabel.Name = "CategoryLabel"
	textLabel.Position = UDim2.fromOffset(62, 0)
	textLabel.Size = UDim2.new(1, -76, 1, 0)
	textLabel.BackgroundTransparency = 1
	textLabel.Font = Enum.Font.GothamBold
	textLabel.Text = text
	textLabel.TextColor3 = Color3.fromRGB(129, 45, 78)
	textLabel.TextSize = 18
	textLabel.TextXAlignment = Enum.TextXAlignment.Left
	textLabel.Active = false
	textLabel.Parent = button

	button.Activated:Connect(onActivated)
	return button
end

createSettingsCategoryButton(
	"AudioSettingsCategoryButton",
	"Audio / Sounds",
	"♫",
	Color3.fromRGB(255, 231, 239),
	Color3.fromRGB(210, 135, 160),
	40,
	function()
		showSettingsPage(audioSettingsPage, "Audio / Sounds", "Adjust music and sound effects")
	end
)
createSettingsCategoryButton(
	"GraphicsSettingsCategoryButton",
	"Graphics Quality",
	"▥",
	Color3.fromRGB(225, 237, 255),
	Color3.fromRGB(135, 151, 185),
	122,
	function()
		showSettingsPage(graphicsSettingsPage, "Graphics Quality", "Choose Low, Medium, or High")
	end
)
showSettingsPage(settingsMenuPage, "Game Settings", "Choose a settings category")

local function createVolumeSlider(parent, name, labelText, top, soundGroup)
	local label = Instance.new("TextLabel")
	label.Name = name .. "Label"
	label.Position = UDim2.fromOffset(24, top)
	label.Size = UDim2.new(1, -116, 0, 18)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamMedium
	label.Text = labelText
	label.TextColor3 = Color3.fromRGB(58, 43, 48)
	label.TextSize = 14
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Parent = parent

	local valueLabel = Instance.new("TextLabel")
	valueLabel.Name = name .. "Value"
	valueLabel.AnchorPoint = Vector2.new(1, 0)
	valueLabel.Position = UDim2.new(1, -24, 0, top)
	valueLabel.Size = UDim2.fromOffset(72, 18)
	valueLabel.BackgroundTransparency = 1
	valueLabel.Font = Enum.Font.GothamBold
	valueLabel.TextColor3 = Color3.fromRGB(129, 45, 78)
	valueLabel.TextSize = 13
	valueLabel.TextXAlignment = Enum.TextXAlignment.Right
	valueLabel.Parent = parent

	local track = Instance.new("Frame")
	track.Name = name .. "Slider"
	track.Position = UDim2.fromOffset(24, top + 23)
	track.Size = UDim2.new(1, -48, 0, 14)
	track.BackgroundColor3 = Color3.fromRGB(242, 224, 218)
	track.BorderSizePixel = 0
	track.Active = true
	track.Parent = parent
	local trackCorner = Instance.new("UICorner")
	trackCorner.CornerRadius = UDim.new(1, 0)
	trackCorner.Parent = track
	local trackStroke = Instance.new("UIStroke")
	trackStroke.Color = Color3.fromRGB(129, 45, 78)
	trackStroke.Transparency = 0.6
	trackStroke.Thickness = 1
	trackStroke.Parent = track

	local fill = Instance.new("Frame")
	fill.Name = "SliderFill"
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = Color3.fromRGB(129, 45, 78)
	fill.BorderSizePixel = 0
	fill.Active = false
	fill.Parent = track
	local fillCorner = Instance.new("UICorner")
	fillCorner.CornerRadius = UDim.new(1, 0)
	fillCorner.Parent = fill

	local thumb = Instance.new("Frame")
	thumb.Name = "SliderThumb"
	thumb.AnchorPoint = Vector2.new(0.5, 0.5)
	thumb.Position = UDim2.new(1, 0, 0.5, 0)
	thumb.Size = UDim2.fromOffset(20, 20)
	thumb.BackgroundColor3 = Color3.fromRGB(255, 215, 67)
	thumb.BorderSizePixel = 0
	thumb.Active = false
	thumb.Parent = track
	local thumbCorner = Instance.new("UICorner")
	thumbCorner.CornerRadius = UDim.new(1, 0)
	thumbCorner.Parent = thumb
	local thumbStroke = Instance.new("UIStroke")
	thumbStroke.Color = Color3.fromRGB(129, 45, 78)
	thumbStroke.Thickness = 1.5
	thumbStroke.Parent = thumb

	local value = 1
	local function setValue(nextValue)
		value = math.clamp(math.floor(nextValue * 100 + 0.5) / 100, 0, 1)
		soundGroup.Volume = value
		valueLabel.Text = tostring(math.floor(value * 100 + 0.5)) .. "%"
		fill.Size = UDim2.new(value, 0, 1, 0)
		thumb.Position = UDim2.new(value, 0, 0.5, 0)
	end
	local function setFromScreenX(screenX)
		local width = track.AbsoluteSize.X
		if width <= 0 then return end
		setValue((screenX - track.AbsolutePosition.X) / width)
	end

	local dragging = false
	local dragTouch
	track.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			dragging = true
			dragTouch = nil
			setFromScreenX(input.Position.X)
		elseif input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragTouch = input
			setFromScreenX(input.Position.X)
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input == dragTouch) then
			setFromScreenX(input.Position.X)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input == dragTouch then
			dragging = false
			dragTouch = nil
		end
	end)

	setValue(value)
end

createVolumeSlider(audioSettingsPage, "MusicVolume", "Music Volume", 34, musicSoundGroup)
createVolumeSlider(audioSettingsPage, "SoundEffectsVolume", "Sound Effects Volume", 112, effectsSoundGroup)

local graphicsHint = Instance.new("TextLabel")
graphicsHint.Name = "GraphicsHint"
graphicsHint.Position = UDim2.fromOffset(24, 24)
graphicsHint.Size = UDim2.new(1, -48, 0, 28)
graphicsHint.BackgroundTransparency = 1
graphicsHint.Font = Enum.Font.Gotham
graphicsHint.Text = "Graphics quality controls are temporarily unavailable"
graphicsHint.TextColor3 = Color3.fromRGB(124, 101, 102)
graphicsHint.TextSize = 13
graphicsHint.TextWrapped = true
graphicsHint.TextXAlignment = Enum.TextXAlignment.Left
graphicsHint.Parent = graphicsSettingsPage

local graphicsOptions = Instance.new("Frame")
graphicsOptions.Name = "GraphicsOptions"
graphicsOptions.Position = UDim2.fromOffset(24, 72)
graphicsOptions.Size = UDim2.new(1, -48, 0, 90)
graphicsOptions.BackgroundTransparency = 1
graphicsOptions.Parent = graphicsSettingsPage
local graphicsOptionsLayout = Instance.new("UIListLayout")
graphicsOptionsLayout.FillDirection = Enum.FillDirection.Horizontal
graphicsOptionsLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
graphicsOptionsLayout.Padding = UDim.new(0, 6)
graphicsOptionsLayout.SortOrder = Enum.SortOrder.LayoutOrder
graphicsOptionsLayout.Parent = graphicsOptions

local graphicsQualities = {"Low", "Medium", "High"}
local selectedGraphicsQuality = "Low"
local graphicsQualityButtons = {}

local function updateGraphicsQualityButtons()
	for quality, button in pairs(graphicsQualityButtons) do
		local selected = quality == selectedGraphicsQuality
		button.BackgroundColor3 = selected and Color3.fromRGB(82, 126, 91) or Color3.fromRGB(255, 252, 245)
		button.TextColor3 = selected and Color3.new(1, 1, 1) or Color3.fromRGB(129, 45, 78)
		local stroke = button:FindFirstChildOfClass("UIStroke")
		if stroke then
			stroke.Color = selected and Color3.fromRGB(82, 126, 91) or Color3.fromRGB(129, 45, 78)
		end
	end
end

for index, quality in ipairs(graphicsQualities) do
	local button = Instance.new("TextButton")
	button.Name = quality .. "GraphicsButton"
	button.LayoutOrder = index
	button.Size = UDim2.new(1 / #graphicsQualities, -8, 1, 0)
	button.BackgroundColor3 = Color3.fromRGB(255, 252, 245)
	button.BorderSizePixel = 0
	button.AutoButtonColor = true
	button.Font = Enum.Font.GothamBold
	button.Text = quality
	button.TextColor3 = Color3.fromRGB(129, 45, 78)
	button.TextSize = 16
	button.Parent = graphicsOptions
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = button
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(129, 45, 78)
	stroke.Transparency = 0.55
	stroke.Thickness = 1
	stroke.Parent = button
	graphicsQualityButtons[quality] = button
	button.Activated:Connect(function()
		selectedGraphicsQuality = quality
		updateGraphicsQualityButtons()
	end)
end
updateGraphicsQualityButtons()

local saveGraphicsButton = Instance.new("TextButton")
saveGraphicsButton.Name = "SaveGraphicsSettingsButton"
saveGraphicsButton.Position = UDim2.fromOffset(24, 184)
saveGraphicsButton.Size = UDim2.new(1, -48, 0, 46)
saveGraphicsButton.BackgroundColor3 = Color3.fromRGB(43, 48, 61)
saveGraphicsButton.BorderSizePixel = 0
saveGraphicsButton.AutoButtonColor = true
saveGraphicsButton.Font = Enum.Font.GothamBold
saveGraphicsButton.Text = "Save"
saveGraphicsButton.TextColor3 = Color3.fromRGB(255, 255, 255)
saveGraphicsButton.TextSize = 17
saveGraphicsButton.Parent = graphicsSettingsPage
local saveGraphicsCorner = Instance.new("UICorner")
saveGraphicsCorner.CornerRadius = UDim.new(0, 10)
saveGraphicsCorner.Parent = saveGraphicsButton
local saveGraphicsStroke = Instance.new("UIStroke")
saveGraphicsStroke.Color = Color3.fromRGB(135, 151, 185)
saveGraphicsStroke.Transparency = 0.2
saveGraphicsStroke.Thickness = 1
saveGraphicsStroke.Parent = saveGraphicsButton

local graphicsSavePrompt = Instance.new("TextLabel")
graphicsSavePrompt.Name = "GraphicsSavePrompt"
graphicsSavePrompt.Position = UDim2.fromOffset(24, 244)
graphicsSavePrompt.Size = UDim2.new(1, -48, 0, 38)
graphicsSavePrompt.BackgroundColor3 = Color3.fromRGB(43, 48, 61)
graphicsSavePrompt.BackgroundTransparency = 0.04
graphicsSavePrompt.BorderSizePixel = 0
graphicsSavePrompt.Font = Enum.Font.GothamMedium
graphicsSavePrompt.Text = "Graphics quality is temporarily unavailable."
graphicsSavePrompt.TextColor3 = Color3.fromRGB(255, 255, 255)
graphicsSavePrompt.TextSize = 13
graphicsSavePrompt.Visible = false
graphicsSavePrompt.Parent = graphicsSettingsPage
local graphicsSavePromptCorner = Instance.new("UICorner")
graphicsSavePromptCorner.CornerRadius = UDim.new(0, 8)
graphicsSavePromptCorner.Parent = graphicsSavePrompt

addButtonClickSound(saveGraphicsButton)
local graphicsSavePromptGeneration = 0
saveGraphicsButton.Activated:Connect(function()
	graphicsSavePrompt.Visible = true
	graphicsSavePromptGeneration += 1
	local generation = graphicsSavePromptGeneration
	task.delay(2, function()
		if generation == graphicsSavePromptGeneration then
			graphicsSavePrompt.Visible = false
		end
	end)
end)

for _, descendant in ipairs(settingsPanel:GetDescendants()) do
	if descendant:IsA("GuiObject") then
		descendant.ZIndex = 61
	end
end

settingsButton.Activated:Connect(function()
	local opening = not settingsPanel.Visible
	settingsPanel.Visible = opening
	if opening then
		local developerPanel = screenGui:FindFirstChild("DeveloperSettingsPanel")
		if developerPanel and developerPanel:IsA("Frame") then
			developerPanel.Visible = false
		end
		showSettingsPage(settingsMenuPage, "Game Settings", "Choose a settings category")
	end
end)
settingsCloseButton.Activated:Connect(function()
	settingsPanel.Visible = false
end)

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
	local playerSettingsPanel = settingsPanel

	local function addDeveloperButtonIcon(button, iconType, iconColor, leftPadding, iconSize)
		local label = Instance.new("TextLabel")
		label.Name = "ButtonLabel"
		label.Position = UDim2.new(0, leftPadding, 0, 0)
		label.Size = UDim2.new(1, -leftPadding - 8, 1, 0)
		label.BackgroundTransparency = 1
		label.Font = button.Font
		label.Text = button.Text
		label.TextColor3 = button.TextColor3
		label.TextSize = button.TextSize
		label.TextScaled = button.TextScaled
		label.TextWrapped = button.TextWrapped
		label.TextXAlignment = Enum.TextXAlignment.Left
		label.TextYAlignment = Enum.TextYAlignment.Center
		label.Active = false
		label.Parent = button
		button.Text = ""
		local textConstraint = button:FindFirstChildOfClass("UITextSizeConstraint")
		if textConstraint then
			textConstraint.Parent = label
		end

		local icon = Instance.new("Frame")
		icon.Name = "ButtonIcon"
		icon.Position = UDim2.new(0, 12, 0.5, -iconSize / 2)
		icon.Size = UDim2.fromOffset(iconSize, iconSize)
		icon.BackgroundTransparency = 1
		icon.Active = false
		icon.Parent = button

		local function shape(name, position, size, rotation, rounded, outlined)
			local part = Instance.new("Frame")
			part.Name = name
			part.Position = position
			part.Size = size
			part.Rotation = rotation or 0
			part.BackgroundColor3 = iconColor
			part.BackgroundTransparency = if outlined then 1 else 0
			part.BorderSizePixel = 0
			part.Active = false
			part.Parent = icon
			if rounded then
				local corner = Instance.new("UICorner")
				corner.CornerRadius = UDim.new(1, 0)
				corner.Parent = part
			end
			if outlined then
				local stroke = Instance.new("UIStroke")
				stroke.Color = iconColor
				stroke.Thickness = 2
				stroke.Parent = part
			end
			return part
		end

		if iconType == "Gear" then
			shape("GearTop", UDim2.new(0.4, 0, 0, 0), UDim2.new(0.2, 0, 0.35, 0), 0, false)
			shape("GearBottom", UDim2.new(0.4, 0, 0.65, 0), UDim2.new(0.2, 0, 0.35, 0), 0, false)
			shape("GearLeft", UDim2.new(0, 0, 0.4, 0), UDim2.new(0.35, 0, 0.2, 0), 0, false)
			shape("GearRight", UDim2.new(0.65, 0, 0.4, 0), UDim2.new(0.35, 0, 0.2, 0), 0, false)
			shape("GearCenter", UDim2.new(0.2, 0, 0.2, 0), UDim2.new(0.6, 0, 0.6, 0), 0, true, true)
		elseif iconType == "Reset" then
			shape("ResetLoop", UDim2.new(0.1, 0, 0.1, 0), UDim2.new(0.8, 0, 0.8, 0), 0, true, true)
			shape("ResetArrow", UDim2.new(0.64, 0, 0.04, 0), UDim2.new(0.3, 0, 0.18, 0), 35, false)
		elseif iconType == "Coin" then
			shape("CoinOuter", UDim2.new(0.08, 0, 0.08, 0), UDim2.new(0.84, 0, 0.84, 0), 0, true, true)
			shape("CoinCenter", UDim2.new(0.38, 0, 0.38, 0), UDim2.new(0.24, 0, 0.24, 0), 0, true)
		elseif iconType == "Teleport" then
			shape("Portal", UDim2.new(0.18, 0, 0.04, 0), UDim2.new(0.64, 0, 0.92, 0), 0, true, true)
			shape("PortalPath", UDim2.new(0.45, 0, 0.3, 0), UDim2.new(0.12, 0, 0.48, 0), 0, true)
		elseif iconType == "Furniture" then
			shape("ChairBack", UDim2.new(0.18, 0, 0.08, 0), UDim2.new(0.18, 0, 0.48, 0), 0, true)
			shape("ChairSeat", UDim2.new(0.18, 0, 0.52, 0), UDim2.new(0.68, 0, 0.16, 0), 0, true)
			shape("ChairLegLeft", UDim2.new(0.25, 0, 0.66, 0), UDim2.new(0.13, 0, 0.3, 0), 0, true)
			shape("ChairLegRight", UDim2.new(0.7, 0, 0.66, 0), UDim2.new(0.13, 0, 0.3, 0), 0, true)
		elseif iconType == "Book" then
			shape("BookLeftPage", UDim2.new(0.06, 0, 0.14, 0), UDim2.new(0.42, 0, 0.72, 0), 0, false, true)
			shape("BookRightPage", UDim2.new(0.52, 0, 0.14, 0), UDim2.new(0.42, 0, 0.72, 0), 0, false, true)
			shape("BookSpine", UDim2.new(0.47, 0, 0.14, 0), UDim2.new(0.06, 0, 0.72, 0), 0, false)
		elseif iconType == "Donation" then
			shape("GiftBox", UDim2.new(0.12, 0, 0.34, 0), UDim2.new(0.76, 0, 0.58, 0), 0, false, true)
			shape("GiftRibbonVertical", UDim2.new(0.44, 0, 0.34, 0), UDim2.new(0.12, 0, 0.58, 0), 0, false)
			shape("GiftRibbonTop", UDim2.new(0.08, 0, 0.2, 0), UDim2.new(0.84, 0, 0.12, 0), 0, false)
		elseif iconType == "Confirm" then
			shape("CheckShort", UDim2.new(0.08, 0, 0.48, 0), UDim2.new(0.42, 0, 0.14, 0), 45, true)
			shape("CheckLong", UDim2.new(0.34, 0, 0.4, 0), UDim2.new(0.68, 0, 0.14, 0), -45, true)
		elseif iconType == "Cancel" then
			shape("CancelLineOne", UDim2.new(0.08, 0, 0.43, 0), UDim2.new(0.84, 0, 0.14, 0), 45, true)
			shape("CancelLineTwo", UDim2.new(0.08, 0, 0.43, 0), UDim2.new(0.84, 0, 0.14, 0), -45, true)
		end
	end

	local developerSettingsButton = Instance.new("TextButton")
	developerSettingsButton.Name = "DeveloperSettingsButton"
	developerSettingsButton.ZIndex = 80
	developerSettingsButton.AnchorPoint = Vector2.new(0, 0.5)
	developerSettingsButton.Position = UDim2.new(0, 18, 0.25, 0)
	developerSettingsButton.Size = UDim2.fromOffset(152, 34)
	developerSettingsButton.BackgroundColor3 = Color3.fromRGB(43, 48, 61)
	developerSettingsButton.BorderSizePixel = 0
	developerSettingsButton.AutoButtonColor = true
	developerSettingsButton.Font = Enum.Font.GothamBold
	developerSettingsButton.Text = "Developer Settings"
	developerSettingsButton.TextColor3 = Color3.fromRGB(255, 255, 255)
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
	settingsPanel.AnchorPoint = Vector2.new(0.5, 0.5)
	settingsPanel.Position = UDim2.fromScale(0.5, 0.5)
	settingsPanel.Size = UDim2.fromOffset(440, 420)
	settingsPanel.BackgroundColor3 = Color3.fromRGB(255, 247, 231)
	settingsPanel.BackgroundTransparency = 0
	settingsPanel.BorderSizePixel = 0
	settingsPanel.ZIndex = 60
	settingsPanel.ClipsDescendants = true
	settingsPanel.Visible = false
	settingsPanel.Parent = screenGui
	local developerSettingsPanelScale = Instance.new("UIScale")
	developerSettingsPanelScale.Name = "ResponsiveScale"
	developerSettingsPanelScale.Parent = settingsPanel
	local panelCorner = Instance.new("UICorner")
	panelCorner.CornerRadius = UDim.new(0, 12)
	panelCorner.Parent = settingsPanel
	local panelStroke = Instance.new("UIStroke")
	panelStroke.Color = Color3.fromRGB(129, 45, 78)
	panelStroke.Transparency = 0.15
	panelStroke.Thickness = 2
	panelStroke.Parent = settingsPanel

	local panelTopBar = Instance.new("Frame")
	panelTopBar.Name = "DeveloperSettingsTopBar"
	panelTopBar.Size = UDim2.new(1, 0, 0, 58)
	panelTopBar.BackgroundColor3 = Color3.fromRGB(129, 45, 78)
	panelTopBar.BorderSizePixel = 0
	panelTopBar.ZIndex = 61
	panelTopBar.Parent = settingsPanel
	local panelTopBarCorner = Instance.new("UICorner")
	panelTopBarCorner.CornerRadius = UDim.new(0, 12)
	panelTopBarCorner.Parent = panelTopBar

	local panelTitle = Instance.new("TextLabel")
	panelTitle.Name = "PanelTitle"
	panelTitle.Position = UDim2.fromOffset(16, 5)
	panelTitle.Size = UDim2.new(1, -72, 0, 25)
	panelTitle.BackgroundTransparency = 1
	panelTitle.Font = Enum.Font.GothamBold
	panelTitle.Text = "Developer Settings"
	panelTitle.TextColor3 = Color3.new(1, 1, 1)
	panelTitle.TextSize = 18
	panelTitle.TextXAlignment = Enum.TextXAlignment.Left
	panelTitle.Parent = panelTopBar

	local panelSubtitle = Instance.new("TextLabel")
	panelSubtitle.Name = "PanelSubtitle"
	panelSubtitle.Position = UDim2.fromOffset(17, 30)
	panelSubtitle.Size = UDim2.new(1, -72, 0, 20)
	panelSubtitle.BackgroundTransparency = 1
	panelSubtitle.Font = Enum.Font.GothamMedium
	panelSubtitle.Text = "Developer tools"
	panelSubtitle.TextColor3 = Color3.fromRGB(255, 221, 232)
	panelSubtitle.TextSize = 11
	panelSubtitle.TextXAlignment = Enum.TextXAlignment.Left
	panelSubtitle.Parent = panelTopBar

	local developerSettingsCloseButton = Instance.new("TextButton")
	developerSettingsCloseButton.Name = "CloseDeveloperSettingsButton"
	developerSettingsCloseButton.AnchorPoint = Vector2.new(1, 0.5)
	developerSettingsCloseButton.Position = UDim2.new(1, -13, 0.5, 0)
	developerSettingsCloseButton.Size = UDim2.fromOffset(34, 34)
	developerSettingsCloseButton.BackgroundColor3 = Color3.fromRGB(255, 231, 239)
	developerSettingsCloseButton.BorderSizePixel = 0
	developerSettingsCloseButton.Font = Enum.Font.GothamBold
	developerSettingsCloseButton.Text = "×"
	developerSettingsCloseButton.TextColor3 = Color3.fromRGB(129, 45, 78)
	developerSettingsCloseButton.TextSize = 23
	developerSettingsCloseButton.Parent = panelTopBar
	local developerSettingsCloseCorner = Instance.new("UICorner")
	developerSettingsCloseCorner.CornerRadius = UDim.new(0, 11)
	developerSettingsCloseCorner.Parent = developerSettingsCloseButton
	addButtonClickSound(developerSettingsCloseButton)

	local developerSettingsBackButton = Instance.new("TextButton")
	developerSettingsBackButton.Name = "DeveloperSettingsBackButton"
	developerSettingsBackButton.Position = UDim2.fromOffset(10, 12)
	developerSettingsBackButton.Size = UDim2.fromOffset(34, 34)
	developerSettingsBackButton.BackgroundColor3 = Color3.fromRGB(255, 231, 239)
	developerSettingsBackButton.BorderSizePixel = 0
	developerSettingsBackButton.Font = Enum.Font.GothamBold
	developerSettingsBackButton.Text = "‹"
	developerSettingsBackButton.TextColor3 = Color3.fromRGB(129, 45, 78)
	developerSettingsBackButton.TextSize = 27
	developerSettingsBackButton.Visible = false
	developerSettingsBackButton.Parent = panelTopBar
	local developerSettingsBackCorner = Instance.new("UICorner")
	developerSettingsBackCorner.CornerRadius = UDim.new(0, 11)
	developerSettingsBackCorner.Parent = developerSettingsBackButton
	addButtonClickSound(developerSettingsBackButton)

	local accessNote = Instance.new("TextLabel")
	accessNote.Name = "AccessNote"
	accessNote.Position = UDim2.fromOffset(52, 76)
	accessNote.Size = UDim2.new(1, -76, 0, 40)
	accessNote.BackgroundTransparency = 1
	accessNote.Font = Enum.Font.GothamMedium
	accessNote.Text = "This feature is only visible for special players."
	accessNote.TextColor3 = Color3.fromRGB(124, 101, 102)
	accessNote.TextSize = 13
	accessNote.TextWrapped = false
	accessNote.TextXAlignment = Enum.TextXAlignment.Left
	accessNote.Parent = settingsPanel
	local accessNoteTextConstraint = Instance.new("UITextSizeConstraint")
	accessNoteTextConstraint.MinTextSize = 12
	accessNoteTextConstraint.MaxTextSize = 13
	accessNoteTextConstraint.Parent = accessNote

	local warningIcon = Instance.new("TextLabel")
	warningIcon.Name = "WarningIcon"
	warningIcon:SetAttribute("IgnoreResolutionTextScale", true)
	warningIcon.Position = UDim2.fromOffset(24, 85)
	warningIcon.Size = UDim2.fromOffset(20, 20)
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
	resetButton.Position = UDim2.fromOffset(24, 126)
	resetButton.Size = UDim2.new(1, -48, 0, 66)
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
	addDeveloperButtonIcon(resetButton, "Reset", Color3.fromRGB(255, 255, 255), 48, 22)
	addButtonClickSound(resetButton)

	local addMoneyButton = Instance.new("TextButton")
	addMoneyButton.Name = "AddMoneyButton"
	addMoneyButton.Position = UDim2.fromOffset(24, 200)
	addMoneyButton.Size = UDim2.new(1, -48, 0, 66)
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
	addDeveloperButtonIcon(addMoneyButton, "Coin", Color3.fromRGB(255, 255, 255), 48, 22)
	addButtonClickSound(addMoneyButton)

	local teleportButton = Instance.new("TextButton")
	teleportButton.Name = "DeveloperTeleportButton"
	teleportButton.Position = UDim2.fromOffset(24, 274)
	teleportButton.Size = UDim2.new(1, -48, 0, 66)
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
	addDeveloperButtonIcon(teleportButton, "Teleport", Color3.fromRGB(255, 255, 255), 48, 22)
	addButtonClickSound(teleportButton)

	local teleportAreas = Instance.new("Frame")
	teleportAreas.Name = "TeleportAreas"
	teleportAreas.Position = UDim2.fromOffset(24, 78)
	teleportAreas.Size = UDim2.new(1, -48, 0, 260)
	teleportAreas.BackgroundTransparency = 1
	teleportAreas.Visible = false
	teleportAreas.Parent = settingsPanel
	local teleportAreasTitle = Instance.new("TextLabel")
	teleportAreasTitle.Name = "AvailableAreasTitle"
	teleportAreasTitle.Size = UDim2.new(1, 0, 0, 24)
	teleportAreasTitle.BackgroundTransparency = 1
	teleportAreasTitle.Font = Enum.Font.GothamBold
	teleportAreasTitle.Text = "Available Areas"
	teleportAreasTitle.TextColor3 = Color3.fromRGB(129, 45, 78)
	teleportAreasTitle.TextSize = 14
	teleportAreasTitle.TextXAlignment = Enum.TextXAlignment.Left
	teleportAreasTitle.Parent = teleportAreas
	local destinations = {
		{Label = "Furnitures", Icon = "Furniture", Target = "Furnitures"},
		{Label = "Book Products", Icon = "Book", Target = "Book Products Area"},
		{Label = "Donations", Icon = "Donation", Target = "DonationPlot"},
	}
	for index, destination in ipairs(destinations) do
		local button = Instance.new("TextButton")
		button.Name = destination.Target:gsub("[^%w]", "") .. "TeleportButton"
		button.Position = UDim2.fromOffset(0, 34 + (index - 1) * 74)
		button.Size = UDim2.new(1, 0, 0, 66)
		button.BackgroundColor3 = Color3.fromRGB(96, 96, 96)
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
		destinationStroke.Color = Color3.fromRGB(160, 160, 160)
		destinationStroke.Transparency = 0.2
		destinationStroke.Thickness = 1.1
		destinationStroke.Parent = button
		local destinationTextConstraint = Instance.new("UITextSizeConstraint")
		destinationTextConstraint.MinTextSize = 13
		destinationTextConstraint.MaxTextSize = 18
		destinationTextConstraint.Parent = button
		addDeveloperButtonIcon(button, destination.Icon, Color3.fromRGB(245, 246, 250), 42, 18)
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
	local resetConfirmation = Instance.new("Frame")
	resetConfirmation.Name = "ResetConfirmation"
	resetConfirmation.Position = UDim2.fromOffset(32, 138)
	resetConfirmation.Size = UDim2.new(1, -64, 0, 128)
	resetConfirmation.BackgroundColor3 = Color3.fromRGB(255, 247, 231)
	resetConfirmation.BackgroundTransparency = 0
	resetConfirmation.BorderSizePixel = 0
	resetConfirmation.Active = true
	resetConfirmation.Visible = false
	resetConfirmation.ZIndex = 70
	resetConfirmation.Parent = settingsPanel
	local confirmationCorner = Instance.new("UICorner")
	confirmationCorner.CornerRadius = UDim.new(0, 9)
	confirmationCorner.Parent = resetConfirmation
	local confirmationStroke = Instance.new("UIStroke")
	confirmationStroke.Color = Color3.fromRGB(129, 45, 78)
	confirmationStroke.Transparency = 0.2
	confirmationStroke.Thickness = 1.5
	confirmationStroke.Parent = resetConfirmation

	local confirmationText = Instance.new("TextLabel")
	confirmationText.Name = "ConfirmationText"
	confirmationText.Position = UDim2.fromOffset(10, 5)
	confirmationText.Size = UDim2.new(1, -20, 0, 38)
	confirmationText.BackgroundTransparency = 1
	confirmationText.Font = Enum.Font.GothamMedium
	confirmationText.Text = "Permanently reset all progress, including purchased book types?"
	confirmationText.TextColor3 = Color3.fromRGB(58, 43, 48)
	confirmationText.TextScaled = true
	confirmationText.TextWrapped = true
	confirmationText.ZIndex = 6
	confirmationText.Parent = resetConfirmation

	local confirmResetButton = Instance.new("TextButton")
	confirmResetButton.Name = "ConfirmResetButton"
	confirmResetButton.Position = UDim2.fromOffset(12, 78)
	confirmResetButton.Size = UDim2.fromOffset(170, 34)
	confirmResetButton.BackgroundColor3 = Color3.fromRGB(190, 54, 78)
	confirmResetButton.BorderSizePixel = 0
	confirmResetButton.Font = Enum.Font.GothamBold
	confirmResetButton.Text = "Confirm Reset"
	confirmResetButton.TextColor3 = Color3.fromRGB(255, 255, 255)
	confirmResetButton.TextScaled = true
	confirmResetButton.ZIndex = 71
	confirmResetButton.Parent = resetConfirmation
	local confirmResetCorner = Instance.new("UICorner")
	confirmResetCorner.CornerRadius = UDim.new(0, 7)
	confirmResetCorner.Parent = confirmResetButton
	local confirmResetTextConstraint = Instance.new("UITextSizeConstraint")
	confirmResetTextConstraint.MinTextSize = 10
	confirmResetTextConstraint.MaxTextSize = 15
	confirmResetTextConstraint.Parent = confirmResetButton
	addDeveloperButtonIcon(confirmResetButton, "Confirm", Color3.fromRGB(255, 255, 255), 38, 18)
	addButtonClickSound(confirmResetButton)

	local cancelResetButton = Instance.new("TextButton")
	cancelResetButton.Name = "CancelResetButton"
	cancelResetButton.Position = UDim2.new(1, -194, 0, 78)
	cancelResetButton.Size = UDim2.fromOffset(170, 34)
	cancelResetButton.BackgroundColor3 = Color3.fromRGB(73, 80, 99)
	cancelResetButton.BorderSizePixel = 0
	cancelResetButton.Font = Enum.Font.GothamBold
	cancelResetButton.Text = "Cancel"
	cancelResetButton.TextColor3 = Color3.fromRGB(245, 246, 250)
	cancelResetButton.TextScaled = true
	cancelResetButton.ZIndex = 71
	cancelResetButton.Parent = resetConfirmation
	local cancelResetCorner = Instance.new("UICorner")
	cancelResetCorner.CornerRadius = UDim.new(0, 7)
	cancelResetCorner.Parent = cancelResetButton
	local cancelResetTextConstraint = Instance.new("UITextSizeConstraint")
	cancelResetTextConstraint.MinTextSize = 11
	cancelResetTextConstraint.MaxTextSize = 16
	cancelResetTextConstraint.Parent = cancelResetButton
	addDeveloperButtonIcon(cancelResetButton, "Cancel", Color3.fromRGB(245, 246, 250), 38, 18)
	addButtonClickSound(cancelResetButton)

	for _, descendant in ipairs(settingsPanel:GetDescendants()) do
		if descendant:IsA("GuiObject") and not descendant:IsDescendantOf(resetConfirmation) then
			descendant.ZIndex = 61
		end
	end
	resetConfirmation.ZIndex = 70
	for _, descendant in ipairs(resetConfirmation:GetDescendants()) do
		if descendant:IsA("GuiObject") then
			descendant.ZIndex = 71
		end
	end

	local function showTeleportPage(show)
		accessNote.Visible = not show
		warningIcon.Visible = not show
		resetButton.Visible = not show
		addMoneyButton.Visible = not show
		teleportButton.Visible = not show
		teleportAreas.Visible = show
		resetConfirmation.Visible = false
		developerSettingsBackButton.Visible = show
		panelTitle.Position = show and UDim2.fromOffset(52, 5) or UDim2.fromOffset(16, 5)
		panelTitle.Size = show and UDim2.new(1, -112, 0, 25) or UDim2.new(1, -72, 0, 25)
		panelTitle.Text = show and "Teleport" or "Developer Settings"
		panelSubtitle.Position = show and UDim2.fromOffset(53, 30) or UDim2.fromOffset(17, 30)
		panelSubtitle.Size = show and UDim2.new(1, -112, 0, 20) or UDim2.new(1, -72, 0, 20)
		panelSubtitle.Text = show and "Choose an available area" or "Developer tools"
	end

	developerSettingsButton.Activated:Connect(function()
		local opening = not settingsPanel.Visible
		settingsPanel.Visible = opening
		if opening then
			playerSettingsPanel.Visible = false
			showTeleportPage(false)
		else
			resetConfirmation.Visible = false
		end
	end)
	developerSettingsCloseButton.Activated:Connect(function()
		settingsPanel.Visible = false
		resetConfirmation.Visible = false
	end)
	developerSettingsBackButton.Activated:Connect(function()
		showTeleportPage(false)
	end)
	teleportButton.Activated:Connect(function()
		showTeleportPage(true)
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

local refundOffset = Instance.new("NumberValue")
refundOffset.Name = "RefundDisplayOffset"
local function refreshCash()
	if playerGui:GetAttribute("RefundProcessing") then return end
	cashText.Text = formatCash((tonumber(getCashValue()) or 0) + math.round(refundOffset.Value))
end
playerGui:GetAttributeChangedSignal("RefundProcessing"):Connect(refreshCash)
refundOffset.Changed:Connect(refreshCash)
refundOffset.Parent = cashPanel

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
