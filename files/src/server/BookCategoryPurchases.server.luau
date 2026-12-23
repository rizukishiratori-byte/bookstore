local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local yenSymbol = utf8.char(165)
local categories = {
	["Periodicals"] = {Free = true},
	["Age-Specific & Format Categories"] = {
		YenPrice = 10000,
		ProductId = 3740873592,
	},
	["Fiction & Literature Categories"] = {
		YenPrice = 15000,
		ProductId = 3740732160,
	},
	["Non-Fiction & Practical Categories"] = {
		YenPrice = 20000,
		ProductId = 3740889192,
	},
}

local productCategories = {}
for categoryName, config in pairs(categories) do
	if config.ProductId then
		productCategories[config.ProductId] = categoryName
	end
end

local purchaseFunction = ReplicatedStorage:FindFirstChild("BookCategoryPurchase")
if not purchaseFunction then
	purchaseFunction = Instance.new("RemoteFunction")
	purchaseFunction.Name = "BookCategoryPurchase"
	purchaseFunction.Parent = ReplicatedStorage
end

local purchaseLocks = {}

local function categoryProgress(player, grant)
	local handler = script.Parent:FindFirstChild("BookCategoryProgress")
	if not handler or player:GetAttribute("Land1ProgressReady") ~= true then
		return false, "Plot progress is still loading. Try again."
	end
	local ok, statuses = pcall(function() return handler:Invoke(player, grant) end)
	if not ok or type(statuses) ~= "table" then
		return false, "Could not access category progress. Try again."
	end
	return statuses
end

local function grantUnlock(player, categoryName)
	local statuses, message = categoryProgress(player, categoryName)
	if not statuses or not statuses[categoryName] then return false, message or "Purchase failed." end
	return true, categoryName .. " unlocked!"
end

purchaseFunction.OnServerInvoke = function(player, action, categoryName)
	if action == "Status" then
		return categoryProgress(player)
	end
	local config = categories[categoryName]
	if not config then
		return false, "That category is unavailable."
	end
	if action ~= "UnlockFree" and action ~= "BuyWithYen" then
		return false, "Invalid purchase request."
	end
	if action == "UnlockFree" then
		if not config.Free then return false, "That category cannot be unlocked for free." end
		-- No currency or receipt is involved. Plot progress persists this flag.
		player:SetAttribute("BookCategoryUnlock_Periodicals", true)
		return true, "Periodicals unlocked!"
	end
	if purchaseLocks[player.UserId] then
		return false, "Please wait for the current purchase to finish."
	end
	purchaseLocks[player.UserId] = true
	local function finish(ok, message)
		purchaseLocks[player.UserId] = nil
		return ok, message
	end
	local statuses, loadError = categoryProgress(player)
	if not statuses then
		return finish(false, loadError)
	end
	if statuses[categoryName] then
		return finish(true, "Already unlocked.")
	end
	if config.Free or not config.YenPrice then
		return finish(false, "That category cannot be purchased with Yen.")
	end
	local balance = tonumber(player:GetAttribute("Yen"))
	if not balance then
		return finish(false, "Your Yen balance is unavailable.")
	end
	if balance < config.YenPrice then
		return finish(false, "You need " .. yenSymbol .. tostring(config.YenPrice) .. " to unlock this category.")
	end
	player:SetAttribute("Yen", balance - config.YenPrice)
	local ok, message = grantUnlock(player, categoryName)
	if not ok then
		player:SetAttribute("Yen", balance)
		return finish(false, message .. " Your Yen was returned.")
	end
	return finish(true, message)
end

MarketplaceService.ProcessReceipt = function(receiptInfo)
	local categoryName = productCategories[receiptInfo.ProductId]
	if not categoryName then
		local donationReceiptHandler = ReplicatedStorage:FindFirstChild("DonationReceiptHandler")
		if donationReceiptHandler and donationReceiptHandler:IsA("BindableFunction") then
			local ok, decision = pcall(function()
				return donationReceiptHandler:Invoke(receiptInfo)
			end)
			if ok and (decision == Enum.ProductPurchaseDecision.PurchaseGranted
				or decision == Enum.ProductPurchaseDecision.NotProcessedYet) then
				return decision
			end
			if not ok then
				warn("Could not process donation receipt:", decision)
			end
		end
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local player = Players:GetPlayerByUserId(receiptInfo.PlayerId)
	if not player then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local ok = grantUnlock(player, categoryName)
	if not ok then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	return Enum.ProductPurchaseDecision.PurchaseGranted
end
