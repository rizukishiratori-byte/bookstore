local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local localPlayer = Players.LocalPlayer
local connectedPrompts = {}

local function findPlotForPrompt(prompt)
	local current = prompt.Parent
	while current and current ~= Workspace do
		if current:GetAttribute("OwnerUserId") ~= nil then
			return current
		end
		current = current.Parent
	end
	return nil
end

local function updatePromptVisibility(prompt, plot)
	local ownerUserId = plot:GetAttribute("OwnerUserId") or 0
	if prompt.Name == "CleanPrompt" then
		local requiredProgress = tonumber(prompt:GetAttribute("RequiredSpaceProgress")) or 0
		local spaceProgress = tonumber(plot:GetAttribute("Land1SpaceProgress")) or 0
		prompt.Enabled = ownerUserId ~= 0
			and ownerUserId == localPlayer.UserId
			and spaceProgress >= requiredProgress
	else
		prompt.Enabled = ownerUserId == 0 or ownerUserId == localPlayer.UserId
	end
end

local function watchPrompt(prompt)
	if connectedPrompts[prompt] or not prompt:IsA("ProximityPrompt")
		or (prompt.Name ~= "ClaimPlotPrompt" and prompt.Name ~= "CleanPrompt") then
		return
	end
	local plot = findPlotForPrompt(prompt)
	if not plot then
		return
	end

	connectedPrompts[prompt] = true
	updatePromptVisibility(prompt, plot)
	local ownerChanged = plot:GetAttributeChangedSignal("OwnerUserId"):Connect(function()
		if prompt.Parent then
			updatePromptVisibility(prompt, plot)
		end
	end)
	local progressChanged
	if prompt.Name == "CleanPrompt" then
		progressChanged = plot:GetAttributeChangedSignal("Land1SpaceProgress"):Connect(function()
			if prompt.Parent then
				updatePromptVisibility(prompt, plot)
			end
		end)
	end
	prompt.Destroying:Connect(function()
		ownerChanged:Disconnect()
		if progressChanged then
			progressChanged:Disconnect()
		end
		connectedPrompts[prompt] = nil
	end)
end

for _, descendant in ipairs(Workspace:GetDescendants()) do
	watchPrompt(descendant)
end
Workspace.DescendantAdded:Connect(watchPrompt)

local confirmUnclaim = game:GetService("ReplicatedStorage"):WaitForChild("ConfirmPlotUnclaim")
local dialog = Instance.new("ScreenGui")
dialog.Name = "UnclaimPlotConfirmation"
dialog.Enabled = false
dialog.ResetOnSpawn = false
dialog.DisplayOrder = 150
dialog.Parent = localPlayer:WaitForChild("PlayerGui")

local shade = Instance.new("TextButton")
shade.Size = UDim2.fromScale(1, 1)
shade.BackgroundTransparency = 1
shade.Text = ""
shade.Modal = true
shade.AutoButtonColor = false
shade.Parent = dialog

local card = Instance.new("Frame")
card.AnchorPoint = Vector2.new(0.5, 0.5)
card.Position = UDim2.fromScale(0.5, 0.5)
card.Size = UDim2.new(0.9, 0, 0, 188)
card.BackgroundColor3 = Color3.fromRGB(255, 240, 246)
card.Parent = dialog
Instance.new("UISizeConstraint", card).MaxSize = Vector2.new(420, 188)
Instance.new("UICorner", card).CornerRadius = UDim.new(0, 14)

local warning = Instance.new("TextLabel")
warning.Position = UDim2.fromOffset(20, 12)
warning.Size = UDim2.new(1, -40, 0, 98)
warning.BackgroundTransparency = 1
warning.Font = Enum.Font.GothamBold
warning.TextSize = 18
warning.TextColor3 = Color3.fromRGB(78, 41, 56)
warning.TextWrapped = true
warning.Text = "Unclaiming your plot will cause customers to request refunds."
warning.Parent = card

local pendingId
local function answer(accepted)
	if not pendingId then return end
	local id = pendingId
	pendingId = nil
	dialog.Enabled = false
	confirmUnclaim:FireServer(id, accepted)
end

for _, accepted in ipairs({false, true}) do
	local button = Instance.new("TextButton")
	button.Name = if accepted then "Yes" else "No"
	button.Text = button.Name
	button.Font = Enum.Font.GothamBold
	button.TextSize = 18
	button.TextColor3 = Color3.new(1, 1, 1)
	button.BackgroundColor3 = if accepted then Color3.fromRGB(185, 54, 83) else Color3.fromRGB(98, 85, 110)
	button.Size = UDim2.new(0.5, -26, 0, 48)
	button.Position = if accepted then UDim2.new(0.5, 6, 1, -68) else UDim2.new(0, 20, 1, -68)
	button.Parent = card
	Instance.new("UICorner", button).CornerRadius = UDim.new(0, 9)
	button.Activated:Connect(function() answer(accepted) end)
end

confirmUnclaim.OnClientEvent:Connect(function(id)
	pendingId = id
	dialog.Enabled = true
	task.delay(60, function()
		if pendingId == id then answer(false) end
	end)
end)
localPlayer:GetAttributeChangedSignal("ClaimedPlot"):Connect(function() answer(false) end)
