local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer

local function waitForLand2Label()
	while true do
		local land2 = Workspace:FindFirstChild("Land2Layout")
		local zone = land2 and land2:FindFirstChild("Land2Zone")
		local anchor = land2 and land2:FindFirstChild("TownTunnelLabelAnchor")
		local billboard = anchor and anchor:FindFirstChild("TownTunnelFloatingLabel")
		local label = billboard and billboard:FindFirstChild("TownName")
		if zone and label then
			return zone, label
		end
		task.wait(0.25)
	end
end

local zone, label = waitForLand2Label()
local updateElapsed = 0

local function updateLabel()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		label.Text = "Town 街"
		return
	end

	local localPosition = zone.CFrame:PointToObjectSpace(root.Position)
	local insideLand2 = math.abs(localPosition.X) <= zone.Size.X / 2
		and math.abs(localPosition.Z) <= zone.Size.Z / 2
	label.Text = insideLand2 and "Neighbourhood 近所" or "Town 街"
end

RunService.Heartbeat:Connect(function(deltaTime)
	updateElapsed += deltaTime
	if updateElapsed >= 0.25 then
		updateElapsed = 0
		updateLabel()
	end
end)

player.CharacterAdded:Connect(function()
	task.defer(updateLabel)
end)
