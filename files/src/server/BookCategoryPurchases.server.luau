local DataStoreService = game:GetService("DataStoreService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local unlockStore = DataStoreService:GetDataStore("BookCategoryUnlocks_v2")
local yenSymbol = utf8.char(165)
local categories = {
	["Periodicals"] = {Attribute = "BookCategoryUnlock_Periodicals", Free = true},
	["Age-Specific & Format Categories"] = {
		Attribute = "BookCategoryUnlock_AgeSpecific",
		YenPrice = 10000,
		ProductId = 3740873592,
	},
	["Fiction & Literature Categories"] = {
		Attribute = "BookCategoryUnlock_Fiction",
		YenPrice = 15000,
		ProductId = 3740732160,
	},
	["Non-Fiction & Practical Categories"] = {
		Attribute = "BookCategoryUnlock_NonFiction",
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

local function loadUnlocks(player)
	while player.Parent and ReplicatedStorage:GetAttribute("PlayerProgressResetReady") ~= true do
		task.wait(0.25)
	end
	if not player.Parent then
		return false, "Player left before unlocks could load."
	end

	local ok, record = pcall(function()
		return unlockStore:GetAsync(tostring(player.UserId))
	end)
	if not ok then
		warn("Could not load book category unlocks for " .. player.Name .. ":", record)
		return false, "Could not load your unlocks. Try again."
	end
	record = if type(record) == "table" then record else {}
	local statuses = {}
	for categoryName, config in pairs(categories) do
		local isUnlocked = record[categoryName] == true
			or player:GetAttribute(config.Attribute) == true
		player:SetAttribute(config.Attribute, isUnlocked)
		statuses[categoryName] = isUnlocked
	end
	return statuses
end

local function saveUnlock(userId, categoryName)
	return unlockStore:UpdateAsync(tostring(userId), function(record)
		if type(record) ~= "table" then
			record = {}
		end
		record[categoryName] = true
		return record
	end)
end

local function grantUnlock(player, categoryName)
	local ok, result = pcall(saveUnlock, player.UserId, categoryName)
	if not ok then
		warn("Could not save " .. categoryName .. " unlock for " .. player.Name .. ":", result)
		return false, "Purchase failed. Try again."
	end
	player:SetAttribute(categories[categoryName].Attribute, true)
	return true, categoryName .. " unlocked!"
end

purchaseFunction.OnServerInvoke = function(player, action, categoryName)
	local config = categories[categoryName]
	if not config then
		return false, "That category is unavailable."
	end
	if action == "Status" then
		local statuses, message = loadUnlocks(player)
		return statuses, message
	end
	if action ~= "UnlockFree" and action ~= "BuyWithYen" then
		return false, "Invalid purchase request."
	end
	if purchaseLocks[player.UserId] then
		return false, "Please wait for the current purchase to finish."
	end
	purchaseLocks[player.UserId] = true
	local function finish(ok, message)
		purchaseLocks[player.UserId] = nil
		return ok, message
	end
	local statuses, loadError = loadUnlocks(player)
	if not statuses then
		return finish(false, loadError)
	end
	if statuses[categoryName] then
		return finish(true, "Already unlocked.")
	end
	if action == "UnlockFree" then
		if not config.Free then
			return finish(false, "That category cannot be unlocked for free.")
		end
		local ok, message = grantUnlock(player, categoryName)
		return finish(ok, message)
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

Players.PlayerAdded:Connect(function(player)
	for _, config in pairs(categories) do
		player:SetAttribute(config.Attribute, false)
	end
	loadUnlocks(player)
end)

for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(function()
		for _, config in pairs(categories) do
			player:SetAttribute(config.Attribute, false)
		end
		loadUnlocks(player)
	end)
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
