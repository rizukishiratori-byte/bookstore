local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

ReplicatedStorage:SetAttribute("CleaningTutorialsEnabled", false)
ReplicatedStorage:SetAttribute("PlayerProgressResetReady", false)

-- Fresh-start store: players begin with no saved plot progress.
local progressStore = DataStoreService:GetDataStore("Land1PlayerProgress_v2")
local yenStore = DataStoreService:GetDataStore("Land1PlayerYen_v1")
local tutorialStore = DataStoreService:GetDataStore("Land1CleaningTutorial_v1")
local bookInventoryStore = DataStoreService:GetDataStore("Land1PlayerBookInventory_v1")
local resetMarkerStore = DataStoreService:GetDataStore("Land1FreshStartReset_v1")
local firstPlotClaimYenBonus = 10000
local startingYen = 0
local bookInventoryMaxTools = 6
local bookInventoryToolNames = {
	MagazineCover = "Japan Life — Weekly Magazine",
	Newspaper = "Morning Sun Newspaper",
	TokyoTimesNewspaper = "Tokyo Times",
	MainichiNewspaper = "Mainichi News",
	JourneyJapan = "Journey Japan",
	GourmetNippon = "Gourmet Nippon",
}
local legacyStoreNames = {
	"Land1PlayerProgress_v1",
	"Land1PlotOwners_v1",
	"Land1PlayerPlots_v1",
}
local freshStartReady = false
local saveLocks = {}
local yenSaveLocks = {}
local bookInventorySaveLocks = {}
local bookInventorySaveAllowed = {}
local bookInventorySaveScheduled = {}
local bookInventoryConnections = {}
local playerDataLoadStarted = {}
local resettingUsers = {}
local firstPlotClaimBonusGranted = {}
local BookCarry = require(script.Parent:WaitForChild("BookCarry"))
local tutorialStageOrder = {
	NotStarted = 0,
	Cleaning = 1,
	Cleanup1 = 2,
	Cleanup2 = 3,
	Cleanup3 = 4,
	BuildMode = 5,
	ComputerReached = 6,
	BooksDelivered = 7,
	BookCollected = 8,
	CustomerCheckout = 9,
	Completed = 10,
}

local setTutorialStageEvent = ReplicatedStorage:FindFirstChild("SetCleaningTutorialStage")
if not setTutorialStageEvent then
	setTutorialStageEvent = Instance.new("RemoteEvent")
	setTutorialStageEvent.Name = "SetCleaningTutorialStage"
	setTutorialStageEvent.Parent = ReplicatedStorage
end
local tutorialCompletionEvent = ReplicatedStorage:FindFirstChild("TutorialCompletionCelebration")
if not tutorialCompletionEvent then
	tutorialCompletionEvent = Instance.new("RemoteEvent")
	tutorialCompletionEvent.Name = "TutorialCompletionCelebration"
	tutorialCompletionEvent.Parent = ReplicatedStorage
end

local function advanceTutorialStage(player, completed)
	if type(completed) ~= "string" or tutorialStageOrder[completed] == nil
		or player:GetAttribute("Land1ProgressReady") ~= true
		or ReplicatedStorage:GetAttribute("CleaningTutorialsEnabled") ~= true then
		return false
	end
	local currentStage = player:GetAttribute("CleaningTutorialStage")
	if (tutorialStageOrder[currentStage] or 0) >= tutorialStageOrder[completed] then
		return false
	end
	local allowedPreviousStages = {
		Cleaning = {NotStarted = true},
		Cleanup1 = {Cleaning = true},
		Cleanup2 = {Cleanup1 = true},
		Cleanup3 = {Cleanup2 = true},
		BuildMode = {Cleanup1 = true, Cleanup2 = true, Cleanup3 = true},
		BooksDelivered = {ComputerReached = true},
		BookCollected = {BooksDelivered = true},
		CustomerCheckout = {BookCollected = true},
		Completed = {CustomerCheckout = true},
	}
	if allowedPreviousStages[completed] and not allowedPreviousStages[completed][currentStage] then
		return false
	end
	if completed == "ComputerReached" then
		if currentStage ~= "BuildMode" then
			return false
		end
		local land = Workspace:FindFirstChild("LandLayout")
		local claimedPlotNumber = player:GetAttribute("ClaimedPlot")
		local plot = land and claimedPlotNumber ~= nil
			and land:FindFirstChild("Land1Plot" .. tostring(claimedPlotNumber))
		local placedFurniture = plot and plot:FindFirstChild("PlacedFurniture")
		if not plot or tonumber(plot:GetAttribute("OwnerUserId")) ~= player.UserId
			or not placedFurniture or not placedFurniture:FindFirstChild("Computer Table") then
			return false
		end
	elseif completed == "BooksDelivered" then
		local land = Workspace:FindFirstChild("LandLayout")
		local claimedPlotNumber = player:GetAttribute("ClaimedPlot")
		local plot = land and claimedPlotNumber ~= nil
			and land:FindFirstChild("Land1Plot" .. tostring(claimedPlotNumber))
		local hasNewspaperDelivery = false
		if plot and tonumber(plot:GetAttribute("OwnerUserId")) == player.UserId then
			for _, descendant in ipairs(plot:GetDescendants()) do
				if descendant:IsA("Model") and descendant:GetAttribute("IsDeliveryCarton") == true
					and tonumber(descendant:GetAttribute("DeliveryOwnerUserId")) == player.UserId then
					for _, book in ipairs(descendant:GetChildren()) do
						if book:IsA("BasePart") and book:GetAttribute("IsDeliveryCartonBook") == true
							and book:GetAttribute("ShelfBookSource") == "Newspaper" then
							hasNewspaperDelivery = true
							break
						end
					end
				end
				if hasNewspaperDelivery then break end
			end
		end
		if not hasNewspaperDelivery then
			return false
		end
	elseif completed == "BookCollected" then
		local hasTutorialBook = false
		local backpack = player:FindFirstChildOfClass("Backpack")
		for _, container in pairs({player.Character, backpack}) do
			if container then
				for _, tool in ipairs(container:GetChildren()) do
					if tool:IsA("Tool") and tool:GetAttribute("IsBook") == true
						and tool:GetAttribute("BookSourcePart") == "Newspaper" then
						hasTutorialBook = true
						break
					end
				end
			end
		end
		if not hasTutorialBook then
			return false
		end
	elseif completed == "CustomerCheckout" or completed == "Completed" then
		local land = Workspace:FindFirstChild("LandLayout")
		local claimedPlotNumber = player:GetAttribute("ClaimedPlot")
		local plot = land and claimedPlotNumber ~= nil
			and land:FindFirstChild("Land1Plot" .. tostring(claimedPlotNumber))
		if not plot or tonumber(plot:GetAttribute("OwnerUserId")) ~= player.UserId then
			return false
		end
		local placedFurniture = plot and plot:FindFirstChild("PlacedFurniture")
		if completed == "CustomerCheckout" then
			local hasPlacedTutorialBook = false
			if placedFurniture then
				for _, descendant in ipairs(placedFurniture:GetDescendants()) do
					if descendant:GetAttribute("IsPlacedShelfBook") == true
						and descendant:GetAttribute("ShelfBookSource") == "Newspaper" then
						hasPlacedTutorialBook = true
						break
					end
				end
			end
			if not hasPlacedTutorialBook or not placedFurniture
				or not placedFurniture:FindFirstChild("Checkout Counter") then
				return false
			end
		elseif player:GetAttribute("TutorialCustomerPaid") ~= true then
			return false
		end
	end
	if completed == "CustomerCheckout" then
		player:SetAttribute("TutorialCustomerPaid", false)
		player:SetAttribute("TutorialCustomerHasBook", false)
	end
	player:SetAttribute("CleaningTutorialStage", completed)
	player:SetAttribute("CleaningTutorialCompleted", completed == "Completed")
	if completed == "Completed" then
		tutorialCompletionEvent:FireClient(player)
	end
	if tutorialStageOrder[completed] >= tutorialStageOrder.ComputerReached then
		local ok, err = pcall(function()
			tutorialStore:UpdateAsync(tostring(player.UserId), function(savedStage)
				local savedOrder = tutorialStageOrder[savedStage] or 0
				if savedOrder >= tutorialStageOrder[completed] then
					return savedStage
				end
				return completed
			end)
		end)
		if not ok then
			warn("Could not save tutorial checkpoint for " .. player.Name .. ":", err)
		end
	end
 	return true
end

local advanceTutorialStageFunction = Instance.new("BindableFunction")
advanceTutorialStageFunction.Name = "AdvanceCleaningTutorialStageServer"
advanceTutorialStageFunction.OnInvoke = advanceTutorialStage
advanceTutorialStageFunction.Parent = ReplicatedStorage

setTutorialStageEvent.OnServerEvent:Connect(function(player, completed)
	advanceTutorialStage(player, completed)
end)

local resetTutorialProgressFunction = Instance.new("BindableFunction")
resetTutorialProgressFunction.Name = "ResetCleaningTutorialProgress"
resetTutorialProgressFunction.OnInvoke = function(player)
	local tutorialsEnabled = ReplicatedStorage:GetAttribute("CleaningTutorialsEnabled") == true
	player:SetAttribute("CleaningTutorialCompleted", not tutorialsEnabled)
	player:SetAttribute("CleaningTutorialStage", if tutorialsEnabled then "NotStarted" else "Completed")
	player:SetAttribute("TutorialCustomerPaid", false)
	player:SetAttribute("TutorialCustomerHasBook", false)
	local ok, err = pcall(function()
		tutorialStore:RemoveAsync(tostring(player.UserId))
	end)
	if not ok then
		warn("Could not reset tutorial checkpoint for " .. player.Name .. ":", err)
		return false, tostring(err)
	end
	return true
end
resetTutorialProgressFunction.Parent = ReplicatedStorage
local function clearLegacyStore(storeName, rhyzeeelUserId)
	local store = DataStoreService:GetDataStore(storeName)
	local pages = store:ListKeysAsync(nil, 100)
	while true do
		for _, keyInfo in ipairs(pages:GetCurrentPage()) do
			local value = store:GetAsync(keyInfo.KeyName)
			local ownerUserId = if type(value) == "table"
				then tonumber(value.UserId or value.OwnerUserId)
				else tonumber(value)
			if keyInfo.KeyName ~= tostring(rhyzeeelUserId) and ownerUserId ~= rhyzeeelUserId then
				store:RemoveAsync(keyInfo.KeyName)
			end
		end
		if pages.IsFinished then
			break
		end
		pages:AdvanceToNextPageAsync()
	end
end

local progressResetMarkerKey = "AllPlayerProgressExceptRhyzeeel_v1"
local progressResetLeaseSeconds = 900
local progressResetJobId = if game.JobId ~= "" then game.JobId
	else tostring(game.PlaceId) .. ":" .. tostring(os.time()) .. ":" .. tostring(math.random(1, 1000000000))
local playerProgressStoreNames = {
	"Land1PlayerProgress_v2",
	"Land1PlayerYen_v1",
	"Land1CleaningTutorial_v1",
	"Land1PlayerBookInventory_v1",
	"Land1CleanedStarterItems_v1",
	"Land1PlacedFurniture_v1",
	"Land1PlayerPlots_v2",
	"BookCategoryUnlocks_v2",
}

local function updateProgressResetLease()
	local result = resetMarkerStore:UpdateAsync(progressResetMarkerKey, function(current)
		if type(current) == "table" and current.JobId == progressResetJobId then
			return {
				State = "InProgress",
				JobId = progressResetJobId,
				LeaseUntil = os.time() + progressResetLeaseSeconds,
			}
		end
		return current
	end)
	if type(result) ~= "table" or result.JobId ~= progressResetJobId then
		error("Lost the one-time player progress reset lock.")
	end
end

local function acquireProgressResetLock()
	while true do
		local result = resetMarkerStore:UpdateAsync(progressResetMarkerKey, function(current)
			if current == "Complete" then
				return current
			end
			if type(current) ~= "table" or (tonumber(current.LeaseUntil) or 0) <= os.time()
				or current.JobId == progressResetJobId then
				return {
					State = "InProgress",
					JobId = progressResetJobId,
					LeaseUntil = os.time() + progressResetLeaseSeconds,
				}
			end
			return current
		end)
		if result == "Complete" then
			return false
		end
		if type(result) == "table" and result.JobId == progressResetJobId then
			return true
		end
		task.wait(5)
	end
end

local function visitStoreKeys(store, callback)
	local pages = store:ListKeysAsync(nil, 100)
	while true do
		updateProgressResetLease()
		for _, keyInfo in ipairs(pages:GetCurrentPage()) do
			callback(keyInfo.KeyName)
		end
		if pages.IsFinished then
			break
		end
		pages:AdvanceToNextPageAsync()
	end
end

local function clearPlayerStoreExceptRhyzeeel(storeName, rhyzeeelUserId)
	local store = DataStoreService:GetDataStore(storeName)
	local protectedKey = tostring(rhyzeeelUserId)
	visitStoreKeys(store, function(key)
		if key ~= protectedKey then
			store:RemoveAsync(key)
		end
	end)
end

local function resetPlotOwnersExceptRhyzeeel(rhyzeeelUserId)
	local ownerStore = DataStoreService:GetDataStore("Land1PlotOwners_v2")
	visitStoreKeys(ownerStore, function(key)
		ownerStore:UpdateAsync(key, function(current)
			local ownerUserId = if type(current) == "table"
				then tonumber(current.UserId or current.OwnerUserId)
				else tonumber(current)
			if ownerUserId == rhyzeeelUserId then
				return current
			end
			return {UserId = 0, Name = ""}
		end)
	end)
end

local function resetAllPlayerProgressOnce(rhyzeeelUserId)
	if not acquireProgressResetLock() then
		return
	end
	for _, storeName in ipairs(playerProgressStoreNames) do
		clearPlayerStoreExceptRhyzeeel(storeName, rhyzeeelUserId)
	end
	resetPlotOwnersExceptRhyzeeel(rhyzeeelUserId)

	local legacyMarkerOk, legacyResetComplete = pcall(function()
		return resetMarkerStore:GetAsync("Complete")
	end)
	if not legacyMarkerOk then
		error("Could not check the legacy progress reset marker: " .. tostring(legacyResetComplete))
	end
	if legacyResetComplete ~= true then
		for _, storeName in ipairs(legacyStoreNames) do
			clearLegacyStore(storeName, rhyzeeelUserId)
		end
		resetMarkerStore:SetAsync("Complete", true)
	end

	local result = resetMarkerStore:UpdateAsync(progressResetMarkerKey, function(current)
		if type(current) == "table" and current.JobId == progressResetJobId then
			return "Complete"
		end
		return current
	end)
	if result ~= "Complete" then
		error("Could not mark the one-time player progress reset as complete.")
	end
end

task.spawn(function()
	local userIdOk, rhyzeeelUserId = pcall(function()
		return Players:GetUserIdFromNameAsync("rhyzeeel")
	end)
	while not userIdOk do
		warn("Could not resolve rhyzeeel while preparing the one-time player progress reset:", rhyzeeelUserId)
		task.wait(30)
		userIdOk, rhyzeeelUserId = pcall(function()
			return Players:GetUserIdFromNameAsync("rhyzeeel")
		end)
	end

	while true do
		local resetOk, resetError = pcall(resetAllPlayerProgressOnce, rhyzeeelUserId)
		if resetOk then
			break
		end
		warn("Could not complete the one-time player progress reset:", resetError)
		task.wait(30)
	end

	freshStartReady = true
	ReplicatedStorage:SetAttribute("PlayerProgressResetReady", true)
end)

local function normalizeProgress(value)
	if type(value) == "table" then value = value.SpaceProgress end
	return math.clamp(math.floor(tonumber(value) or 0), 0, 3)
end

local legacyCategories = DataStoreService:GetDataStore("BookCategoryUnlocks_v2")
local categoryAttributes = {
	["Periodicals"] = "BookCategoryUnlock_Periodicals",
	["Age-Specific & Format Categories"] = "BookCategoryUnlock_AgeSpecific",
	["Fiction & Literature Categories"] = "BookCategoryUnlock_Fiction",
	["Non-Fiction & Practical Categories"] = "BookCategoryUnlock_NonFiction",
}

local function progressRecord(current)
	if type(current) == "table" then return current end
	return {SpaceProgress = normalizeProgress(current)}
end

local function applyCategories(player, unlocks)
	for name, attribute in pairs(categoryAttributes) do
		-- A free unlock can arrive while a prior read is still in flight.
		player:SetAttribute(attribute, unlocks[name] == true
			or (name == "Periodicals" and player:GetAttribute(attribute) == true))
	end
	player:SetAttribute("BookCategoriesReady", true)
end

-- Only a missing field needs migration. An empty table is a valid fresh start.
local function loadCategories(player, progress)
	local key = tostring(player.UserId)
	local unlocks = progressRecord(progress).BookCategoryUnlocks
	if type(unlocks) ~= "table" then
		local legacy = legacyCategories:GetAsync(key)
		local imported = {}
		for name in pairs(categoryAttributes) do
			if type(legacy) == "table" and legacy[name] == true then imported[name] = true end
		end
		local saved = progressStore:UpdateAsync(key, function(current)
			local record = progressRecord(current)
			if type(record.BookCategoryUnlocks) ~= "table" then record.BookCategoryUnlocks = imported end
			return record
		end)
		unlocks = saved.BookCategoryUnlocks
	end
	applyCategories(player, unlocks)
end

local function normalizeYen(value)
	return math.clamp(math.floor(tonumber(value) or 0), 0, 2147483647)
end

local developerAddMoneyEvent = ReplicatedStorage:FindFirstChild("DeveloperAddMoney")
if not developerAddMoneyEvent then
	developerAddMoneyEvent = Instance.new("RemoteEvent")
	developerAddMoneyEvent.Name = "DeveloperAddMoney"
	developerAddMoneyEvent.Parent = ReplicatedStorage
end
local developerSettingsUsernames = {
	rhyzeeel = true,
	arifureta31 = true,
	jskrst = true,
}
developerAddMoneyEvent.OnServerEvent:Connect(function(player)
	if not developerSettingsUsernames[string.lower(player.Name)]
		or resettingUsers[player.UserId]
		or player:GetAttribute("Land1ProgressReady") ~= true then
		return
	end
	local currentYen = tonumber(player:GetAttribute("Yen"))
	if currentYen == nil then
		return
	end
	player:SetAttribute("Yen", normalizeYen(currentYen + 10000))
end)

local function saveProgress(userId, progress, category, freeUnlocked)
	if resettingUsers[userId] then
		return
	end
	while saveLocks[userId] do
		task.wait()
		if resettingUsers[userId] then
			return
		end
	end
	if resettingUsers[userId] then
		return
	end
	saveLocks[userId] = true
	progress = normalizeProgress(progress)
	local ok, result = pcall(function()
		return progressStore:UpdateAsync(tostring(userId), function(current)
			local record = progressRecord(current)
			record.SpaceProgress = math.max(normalizeProgress(record), progress)
			if freeUnlocked and type(record.BookCategoryUnlocks) == "table" then
				record.BookCategoryUnlocks.Periodicals = true
			end
			if category then
				if type(record.BookCategoryUnlocks) ~= "table" then return nil end
				record.BookCategoryUnlocks[category] = true
			end
			return record
		end)
	end)
	saveLocks[userId] = nil
	if not ok then
		warn("Could not save plot progress for user " .. tostring(userId) .. ":", result)
		return nil
	end
	return result
end

local categoryProgress = Instance.new("BindableFunction")
categoryProgress.Name = "BookCategoryProgress"
categoryProgress.OnInvoke = function(player, category)
	local userId = player.UserId
	if resettingUsers[userId] or player:GetAttribute("Land1ProgressReady") ~= true then return false end
	if not player:GetAttribute("BookCategoriesReady") then
		if saveLocks[userId] then return false end
		saveLocks[userId] = true
		local ok, message = pcall(function()
			loadCategories(player, progressStore:GetAsync(tostring(userId)))
		end)
		saveLocks[userId] = nil
		if not ok then
			warn("Could not retry category load:", message)
			return false
		end
	end
	if category then
		if not categoryAttributes[category] then return false end
		local saved = saveProgress(userId, player:GetAttribute("Land1SpaceProgress"), category)
		if not saved then return false end
		applyCategories(player, saved.BookCategoryUnlocks)
	end
	local statuses = {}
	for name, attribute in pairs(categoryAttributes) do
		statuses[name] = player:GetAttribute(attribute) == true
	end
	return statuses
end
categoryProgress.Parent = script.Parent

local RentalPayments = require(script.Parent:WaitForChild("RentalPayments"))
local function saveYen(player, refundId)
	local userId = player.UserId
	if player:GetAttribute("Yen") == nil or resettingUsers[userId] then
		return
	end
	while yenSaveLocks[userId] do
		task.wait()
		if resettingUsers[userId] then
			return
		end
	end
	if resettingUsers[userId] then
		return
	end
	-- Read after acquiring the lock so queued writes cannot undo a refund.
	local yen = normalizeYen(player:GetAttribute("Yen"))
	local refundNotice = RentalPayments.snapshot(player)
	local charge = 0
	if refundId then
		if not refundNotice or refundNotice.Id ~= refundId then return false, "Refresh" end
		charge = refundNotice.Due
		if yen < charge then return false, "Not enough Yen" end
		-- Save the debit and removal of the displayed report in one write.
		RentalPayments.beginPayment(player)
		refundNotice = nil
	end
	yenSaveLocks[userId] = true
	-- Reserve the payment before yielding so another purchase cannot spend it.
	if charge > 0 then player:SetAttribute("Yen", yen - charge) end
	local bonusGranted = firstPlotClaimBonusGranted[userId] == true
	local ok, err = pcall(function()
		yenStore:UpdateAsync(tostring(userId), function(current)
			local currentRecord = type(current) == "table" and current or {}
			return {
				Balance = yen - charge,
				RefundNotice = refundNotice,
				FirstPlotClaimBonusGranted = bonusGranted or currentRecord.FirstPlotClaimBonusGranted == true,
			}
		end)
	end)
	if ok and refundId then
		RentalPayments.acknowledge(player)
	elseif not ok and charge > 0 then
		player:SetAttribute("Yen", normalizeYen(player:GetAttribute("Yen") + charge))
	end
	yenSaveLocks[userId] = nil
	if not ok then
		warn("Could not save Yen for user " .. tostring(userId) .. ":", err)
	end
	return ok, charge
end

RentalPayments.changed.Event:Connect(function(player)
	saveYen(player)
end)

local refundDetails = Instance.new("RemoteFunction")
refundDetails.Name = "RentalRefundDetails"
local paying = {}
refundDetails.OnServerInvoke = function(player, action, id)
	if player:GetAttribute("Land1ProgressReady") ~= true then return nil end
	if action == "Read" then return RentalPayments.snapshot(player) end
	if action == "Refund" and type(id) == "string" and not paying[player] then
		paying[player] = true
		local ok, result = saveYen(player, id)
		paying[player] = nil
		return ok, result
	end
	return false
end
refundDetails.Parent = ReplicatedStorage

local function getPlayerBookInventory(player)
	local sources = {}
	local backpack = player:FindFirstChildOfClass("Backpack")
	for _, container in pairs({backpack, player.Character}) do
		if container then
			for _, child in ipairs(container:GetChildren()) do
				local sourceName = if child:IsA("Tool") then child:GetAttribute("BookSourcePart") else nil
				if child:IsA("Tool") and child:GetAttribute("IsBook") == true
					and type(sourceName) == "string"
					and bookInventoryToolNames[sourceName] then
					table.insert(sources, sourceName)
					if #sources >= bookInventoryMaxTools then
						return sources
					end
				end
			end
		end
	end
	return sources
end

local function saveBookInventory(player)
	local userId = player.UserId
	if not bookInventorySaveAllowed[userId] or resettingUsers[userId] then
		return false
	end
	while bookInventorySaveLocks[userId] do
		task.wait()
		if resettingUsers[userId] then
			return false
		end
	end
	if resettingUsers[userId] then
		return false
	end
	bookInventorySaveLocks[userId] = true
	local sources = getPlayerBookInventory(player)
	local ok, err = pcall(function()
		bookInventoryStore:SetAsync(tostring(userId), sources)
	end)
	bookInventorySaveLocks[userId] = nil
	if not ok then
		warn("Could not save book inventory for user " .. tostring(userId) .. ":", err)
	end
	return ok
end

local function queueBookInventorySave(player)
	local userId = player.UserId
	if bookInventorySaveScheduled[userId] or not bookInventorySaveAllowed[userId] then
		return
	end
	bookInventorySaveScheduled[userId] = true
	task.delay(0.5, function()
		bookInventorySaveScheduled[userId] = nil
		if player.Parent then
			task.spawn(saveBookInventory, player)
		end
	end)
end

local function watchBookInventory(player)
	local connections = {}
	local watchedContainers = {}
	local function watchContainer(container)
		if not container or watchedContainers[container] then
			return
		end
		watchedContainers[container] = true
		table.insert(connections, container.ChildAdded:Connect(function(child)
			if child:IsA("Tool") then
				queueBookInventorySave(player)
			end
		end))
		table.insert(connections, container.ChildRemoved:Connect(function(child)
			if child:IsA("Tool") then
				queueBookInventorySave(player)
			end
		end))
	end
	watchContainer(player:FindFirstChildOfClass("Backpack"))
	watchContainer(player.Character)
	table.insert(connections, player.ChildAdded:Connect(function(child)
		if child:IsA("Backpack") then
			watchContainer(child)
		end
	end))
	table.insert(connections, player.CharacterAdded:Connect(watchContainer))
	bookInventoryConnections[player.UserId] = connections
end

local function loadBookInventory(player)
	local userId = player.UserId
	local ok, savedSources = pcall(function()
		return bookInventoryStore:GetAsync(tostring(userId))
	end)
	if not ok then
		warn("Could not load book inventory for " .. player.Name .. "; inventory will be session-only if storage is unavailable.")
		return false
	end
	local backpack = player:WaitForChild("Backpack", 30)
	local assets = ReplicatedStorage:WaitForChild("ShelfBookAssets", 30)
	if not backpack or not assets then
		warn("Could not restore book inventory for " .. player.Name .. ": backpack or book assets were unavailable.")
		return false
	end

	local toolCount = 0
	for _, container in pairs({backpack, player.Character}) do
		if container then
			for _, child in ipairs(container:GetChildren()) do
				if child:IsA("Tool") then
					toolCount += 1
				end
			end
		end
	end
	if type(savedSources) == "table" then
		for _, sourceName in ipairs(savedSources) do
			local toolName = if type(sourceName) == "string" then bookInventoryToolNames[sourceName] else nil
			local source = if toolName then assets:FindFirstChild(sourceName) else nil
			if toolCount >= bookInventoryMaxTools then
				break
			end
			if toolName and source and source:IsA("BasePart") then
				local toolOk, tool = pcall(BookCarry.makeTool, source, toolName)
				if toolOk and tool then
					tool:SetAttribute("BookSourcePart", sourceName)
					tool.Parent = backpack
					toolCount += 1
				else
					warn("Could not restore " .. toolName .. " for " .. player.Name .. ":", tool)
					return false
				end
			elseif toolName then
				warn("Could not find book asset " .. sourceName .. " while restoring " .. player.Name .. "'s inventory.")
				return false
			end
		end
	end
	bookInventorySaveAllowed[userId] = true
	return true
end

local function resetPlayerProgress(player)
	local userId = player.UserId
	local wasProgressReady = player:GetAttribute("Land1ProgressReady") == true
	resettingUsers[userId] = true
	if wasProgressReady then
		player:SetAttribute("Land1ProgressReady", false)
	end
	player:SetAttribute("Land1SpaceProgress", 0)
	player:SetAttribute("Yen", startingYen)
	firstPlotClaimBonusGranted[userId] = false
	while saveLocks[userId] or yenSaveLocks[userId] or bookInventorySaveLocks[userId] do
		task.wait()
	end
	saveLocks[userId] = true
	yenSaveLocks[userId] = true
	local progressOk, progressError
	for attempt = 1, 3 do
		progressOk, progressError = pcall(function()
			-- Preserve existing category purchases, including Robux unlocks, on plot reset.
			progressStore:UpdateAsync(tostring(userId), function(current)
				local record = progressRecord(current)
				record.SpaceProgress = 0
				return record
			end)
		end)
		if progressOk then
			break
		end
		if attempt < 3 then
			task.wait(1)
		end
	end
	local yenOk, yenError
	for attempt = 1, 3 do
		yenOk, yenError = pcall(function()
			yenStore:UpdateAsync(tostring(userId), function()
				return {
					Balance = startingYen,
					FirstPlotClaimBonusGranted = false,
				}
			end)
		end)
		if yenOk then
			RentalPayments.reset(player)
			break
		end
		if attempt < 3 then
			task.wait(1)
		end
	end
	local inventoryOk, inventoryError
	for attempt = 1, 3 do
		inventoryOk, inventoryError = pcall(function()
			bookInventoryStore:RemoveAsync(tostring(userId))
		end)
		if inventoryOk then
			break
		end
		if attempt < 3 then
			task.wait(1)
		end
	end
	if inventoryOk then
		for _, container in pairs({player:FindFirstChildOfClass("Backpack"), player.Character}) do
			if container then
				for _, child in ipairs(container:GetChildren()) do
					if child:IsA("Tool") and child:GetAttribute("IsBook") == true then
						child:Destroy()
					end
				end
			end
		end
	end
	saveLocks[userId] = nil
	yenSaveLocks[userId] = nil
	bookInventorySaveAllowed[userId] = inventoryOk
	resettingUsers[userId] = nil
	if wasProgressReady then
		player:SetAttribute("Land1ProgressReady", true)
	end
	if not progressOk or not yenOk or not inventoryOk then
		local errors = {}
		if not progressOk then
			warn("Could not reset plot progress for " .. player.Name .. " after 3 attempts:", progressError)
			table.insert(errors, "plot progress: " .. tostring(progressError))
		end
		if not yenOk then
			warn("Could not reset Yen for " .. player.Name .. " after 3 attempts:", yenError)
			table.insert(errors, "Yen: " .. tostring(yenError))
		end
		if not inventoryOk then
			warn("Could not reset book inventory for " .. player.Name .. " after 3 attempts:", inventoryError)
			table.insert(errors, "book inventory: " .. tostring(inventoryError))
		end
		return false, table.concat(errors, " | ")
	end
	return true, nil
end

local resetProgressFunction = Instance.new("BindableFunction")
resetProgressFunction.Name = "ResetSavedPlayerProgress"
resetProgressFunction.OnInvoke = resetPlayerProgress
resetProgressFunction.Parent = ReplicatedStorage

local grantFirstPlotClaimYenFunction = Instance.new("BindableFunction")
grantFirstPlotClaimYenFunction.Name = "GrantFirstPlotClaimYen"
grantFirstPlotClaimYenFunction.OnInvoke = function(player)
	if not player or not player:IsA("Player") or player:GetAttribute("Land1ProgressReady") ~= true then
		return false, "player data is not ready"
	end
	local userId = player.UserId
	if resettingUsers[userId] then
		return false, "player data is resetting"
	end
	while yenSaveLocks[userId] do
		task.wait()
		if resettingUsers[userId] then
			return false, "player data is resetting"
		end
	end
	yenSaveLocks[userId] = true
	local currentYen = normalizeYen(player:GetAttribute("Yen"))
	local alreadyGranted = firstPlotClaimBonusGranted[userId] == true
	local balance = currentYen
	local bonusGranted = alreadyGranted
	local bonusAddedNow = false
	local ok, result = pcall(function()
		return yenStore:UpdateAsync(tostring(userId), function(current)
			local record = type(current) == "table" and current or {}
			local storedBalance = record.Balance == nil and currentYen or normalizeYen(record.Balance)
			local hasReceivedBonus = alreadyGranted or record.FirstPlotClaimBonusGranted == true
			bonusAddedNow = false
			if not hasReceivedBonus then
				storedBalance = normalizeYen(storedBalance + firstPlotClaimYenBonus)
				hasReceivedBonus = true
				bonusAddedNow = true
			end
			return {
				Balance = storedBalance,
				RefundNotice = record.RefundNotice,
				FirstPlotClaimBonusGranted = hasReceivedBonus,
			}
		end)
	end)
	if ok and type(result) == "table" then
		balance = normalizeYen(result.Balance)
		bonusGranted = result.FirstPlotClaimBonusGranted == true
	else
		balance = normalizeYen(currentYen + (alreadyGranted and 0 or firstPlotClaimYenBonus))
		bonusGranted = true
		bonusAddedNow = not alreadyGranted
		warn("Could not persist first plot claim Yen bonus for " .. player.Name .. "; granting it for this server session:", result)
	end
	firstPlotClaimBonusGranted[userId] = bonusGranted
	player:SetAttribute("Yen", balance)
	yenSaveLocks[userId] = nil
	return true, balance, bonusAddedNow
end
grantFirstPlotClaimYenFunction.Parent = ReplicatedStorage

local function queueProgressSave(player)
	task.spawn(saveProgress, player.UserId, player:GetAttribute("Land1SpaceProgress"), nil,
		player:GetAttribute("BookCategoryUnlock_Periodicals"))
end

local function queueYenSave(player)
	task.spawn(saveYen, player)
end

local function loadPlayerProgress(player)
	if playerDataLoadStarted[player.UserId] then
		return
	end
	playerDataLoadStarted[player.UserId] = true
	player:SetAttribute("Land1ProgressReady", false)
	while player.Parent and not freshStartReady do
		task.wait()
	end
	if not player.Parent then
		playerDataLoadStarted[player.UserId] = nil
		return
	end
	local ok, savedProgress = pcall(function()
		return progressStore:GetAsync(tostring(player.UserId))
	end)
	if not ok then
		warn("Could not load plot progress for " .. player.Name .. "; progress will be session-only if storage is unavailable.")
		savedProgress = 0
	else
		local loaded, message = pcall(loadCategories, player, savedProgress)
		if not loaded then warn("Could not load saved book categories for " .. player.Name, message) end
	end
	local tutorialOk, savedTutorialStage = pcall(function()
		return tutorialStore:GetAsync(tostring(player.UserId))
	end)
	if not tutorialOk then
		warn("Could not load tutorial checkpoint for " .. player.Name .. "; tutorial will restart this session.")
		savedTutorialStage = nil
	end
	local yenOk, savedYen = pcall(function()
		return yenStore:GetAsync(tostring(player.UserId))
	end)
	if not yenOk then
		warn("Could not load Yen for " .. player.Name .. "; Yen will be session-only if storage is unavailable.")
		savedYen = nil
	end
	local yenBalance = if type(savedYen) == "table" and savedYen.Balance ~= nil
		then normalizeYen(savedYen.Balance) else startingYen
	if type(savedYen) == "table" then RentalPayments.loadNotice(player, savedYen.RefundNotice) end
	firstPlotClaimBonusGranted[player.UserId] = type(savedYen) == "table" and savedYen.FirstPlotClaimBonusGranted == true or false
	player:SetAttribute("Land1SpaceProgress", normalizeProgress(savedProgress))
	local tutorialStage = if ReplicatedStorage:GetAttribute("CleaningTutorialsEnabled") ~= true
		then "Completed"
		elseif tutorialStageOrder[savedTutorialStage] ~= nil
		and tutorialStageOrder[savedTutorialStage] >= tutorialStageOrder.ComputerReached
		then savedTutorialStage else "NotStarted"
	player:SetAttribute("TutorialCustomerHasBook", false)
	player:SetAttribute("CleaningTutorialStage", tutorialStage)
	player:SetAttribute("CleaningTutorialCompleted", tutorialStage == "Completed")
	player:SetAttribute("Yen", yenBalance)
	loadBookInventory(player)
	watchBookInventory(player)
	player:GetAttributeChangedSignal("Land1SpaceProgress"):Connect(function()
		queueProgressSave(player)
	end)
	player:GetAttributeChangedSignal("Yen"):Connect(function()
		queueYenSave(player)
	end)
	player:SetAttribute("Land1ProgressReady", true)
	local function persistPeriodicals()
		if not player:GetAttribute("BookCategoryUnlock_Periodicals") then return end
		for attempt = 1, 3 do
			if not player.Parent then return end
			local statuses = categoryProgress:Invoke(player, "Periodicals")
			if statuses and statuses.Periodicals then return end
			task.wait(attempt * 2)
		end
	end
	player:GetAttributeChangedSignal("BookCategoryUnlock_Periodicals"):Connect(persistPeriodicals)
	local savedUnlocks = progressRecord(savedProgress).BookCategoryUnlocks
	if type(savedUnlocks) ~= "table" or not savedUnlocks.Periodicals then persistPeriodicals() end
end

Players.PlayerAdded:Connect(loadPlayerProgress)
Players.PlayerRemoving:Connect(function(player)
	RentalPayments.refundUnfinished(player)
	saveProgress(player.UserId, player:GetAttribute("Land1SpaceProgress"), nil,
		player:GetAttribute("BookCategoryUnlock_Periodicals"))
	saveYen(player)
	saveBookInventory(player)
	for _, connection in ipairs(bookInventoryConnections[player.UserId] or {}) do
		connection:Disconnect()
	end
	bookInventoryConnections[player.UserId] = nil
	bookInventorySaveAllowed[player.UserId] = nil
	bookInventorySaveScheduled[player.UserId] = nil
	playerDataLoadStarted[player.UserId] = nil
end)

for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(loadPlayerProgress, player)
end

game:BindToClose(function()
	for _, player in ipairs(Players:GetPlayers()) do
		queueProgressSave(player)
		RentalPayments.refundUnfinished(player)
		task.spawn(saveYen, player)
		task.spawn(saveBookInventory, player)
	end
	task.wait(2)
end)
