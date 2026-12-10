local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local DONATION_PRODUCT_ID = 3740955267
local player = Players.LocalPlayer

local donationPlot = Workspace:WaitForChild("LandLayout"):WaitForChild("DonationPlot")
local plotFloor = donationPlot:WaitForChild("TunnelFloor")
local stageNameGui = donationPlot
	:WaitForChild("TopDonatorStage")
	:WaitForChild("NameLabelAnchor")
	:WaitForChild("TopDonatorName")
local donationPromptEvent = ReplicatedStorage:WaitForChild("DonationPromptRequest")

local promptOpen = false
local function promptDonation()
	if promptOpen then
		return
	end
	promptOpen = true
	local ok = pcall(function()
		MarketplaceService:PromptProductPurchase(player, DONATION_PRODUCT_ID)
	end)
	if not ok then
		promptOpen = false
	end
end

donationPromptEvent.OnClientEvent:Connect(promptDonation)

MarketplaceService.PromptProductPurchaseFinished:Connect(function(userId, productId)
	if userId == player.UserId and productId == DONATION_PRODUCT_ID then
		promptOpen = false
	end
end)

local elapsed = 0
RunService.Heartbeat:Connect(function(deltaTime)
	elapsed += deltaTime
	if elapsed < 0.15 then
		return
	end
	elapsed = 0

	local character = player.Character
	local rootPart = character and character:FindFirstChild("HumanoidRootPart")
	local insideDonationPlot = false
	if rootPart and plotFloor.Parent then
		local localPosition = plotFloor.CFrame:PointToObjectSpace(rootPart.Position)
		insideDonationPlot = math.abs(localPosition.X) <= plotFloor.Size.X / 2
			and math.abs(localPosition.Z) <= plotFloor.Size.Z / 2
			and localPosition.Y >= -1
			and localPosition.Y <= 50
	end

	local hasTopDonator = (tonumber(donationPlot:GetAttribute("TopDonatorUserId")) or 0) > 0
	stageNameGui.Enabled = insideDonationPlot and hasTopDonator and stageNameGui.PlayerName.Text ~= ""
end)
