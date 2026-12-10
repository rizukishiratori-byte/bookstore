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
