local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

-- Fresh-start store: players begin with no saved plot progress.
local progressStore = DataStoreService:GetDataStore("Land1PlayerProgress_v2")
local yenStore = DataStoreService:GetDataStore("Land1PlayerYen_v1")
local tutorialStore = DataStoreService:GetDataStore("Land1CleaningTutorial_v1")
local resetMarkerStore = DataStoreService:GetDataStore("Land1FreshStartReset_v1")
local firstPlotClaimYenBonus = 250
local usernameYenJoinBonuses = {
	rhyzeeel = 10000,
}
local legacyStoreNames = {
	"Land1PlayerProgress_v1",
	"Land1PlotOwners_v1",
	"Land1PlayerPlots_v1",
}
local freshStartReady = false
local saveLocks = {}
local yenSaveLocks = {}
local resettingUsers = {}
local firstPlotClaimBonusGranted = {}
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
	Completed = 9,
}

local setTutorialStageEvent = ReplicatedStorage:FindFirstChild("SetCleaningTutorialStage")
if not setTutorialStageEvent then
	setTutorialStageEvent = Instance.new("RemoteEvent")
	setTutorialStageEvent.Name = "SetCleaningTutorialStage"
	setTutorialStageEvent.Parent = ReplicatedStorage
end

local function advanceTutorialStage(player, completed)
	if type(completed) ~= "string" or tutorialStageOrder[completed] == nil
		or player:GetAttribute("Land1ProgressReady") ~= true then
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
		Completed = {BookCollected = true},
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
	elseif completed == "Completed" then
		local land = Workspace:FindFirstChild("LandLayout")
		local claimedPlotNumber = player:GetAttribute("ClaimedPlot")
		local plot = land and claimedPlotNumber ~= nil
			and land:FindFirstChild("Land1Plot" .. tostring(claimedPlotNumber))
		local placedFurniture = plot and plot:FindFirstChild("PlacedFurniture")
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
		if not hasPlacedTutorialBook then
			return false
		end
	end
	player:SetAttribute("CleaningTutorialStage", completed)
	player:SetAttribute("CleaningTutorialCompleted", completed == "Completed")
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
	player:SetAttribute("CleaningTutorialCompleted", false)
	player:SetAttribute("CleaningTutorialStage", "NotStarted")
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
local function clearLegacyStore(storeName)
	local store = DataStoreService:GetDataStore(storeName)
	local pages = store:ListKeysAsync(nil, 100)
	while true do
		for _, keyInfo in ipairs(pages:GetCurrentPage()) do
			store:RemoveAsync(keyInfo.KeyName)
		end
		if pages.IsFinished then
			break
		end
		pages:AdvanceToNextPageAsync()
	end
end

task.spawn(function()
	local markerOk, resetComplete = pcall(function()
		return resetMarkerStore:GetAsync("Complete")
	end)
	if markerOk and resetComplete == true then
		freshStartReady = true
		return
	end

	local allLegacyDataCleared = true
	for _, storeName in ipairs(legacyStoreNames) do
		local clearOk, clearError = pcall(clearLegacyStore, storeName)
		if not clearOk then
			allLegacyDataCleared = false
			warn("Could not clear legacy player data store " .. storeName .. ":", clearError)
		end
	end

	if allLegacyDataCleared then
		local markerSaved, markerError = pcall(function()
			resetMarkerStore:SetAsync("Complete", true)
		end)
		if not markerSaved then
			warn("Could not save the fresh-start reset marker; legacy data may be checked again next server start:", markerError)
		end
	end
	freshStartReady = true
end)

local function normalizeProgress(value)
	return math.clamp(math.floor(tonumber(value) or 0), 0, 3)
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

local function saveProgress(userId, progress)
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
	local ok, err = pcall(function()
		progressStore:UpdateAsync(tostring(userId), function(current)
			return math.max(normalizeProgress(current), progress)
		end)
	end)
	saveLocks[userId] = nil
	if not ok then
		warn("Could not save plot progress for user " .. tostring(userId) .. ":", err)
	end
end

local function saveYen(userId, yen)
	if resettingUsers[userId] then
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
	yenSaveLocks[userId] = true
	yen = normalizeYen(yen)
	local bonusGranted = firstPlotClaimBonusGranted[userId] == true
	local ok, err = pcall(function()
		yenStore:UpdateAsync(tostring(userId), function(current)
			local currentRecord = type(current) == "table" and current or {}
			return {
				Balance = yen,
				FirstPlotClaimBonusGranted = bonusGranted or currentRecord.FirstPlotClaimBonusGranted == true,
			}
		end)
	end)
	yenSaveLocks[userId] = nil
	if not ok then
		warn("Could not save Yen for user " .. tostring(userId) .. ":", err)
	end
end

local function resetPlayerProgress(player)
	local userId = player.UserId
	resettingUsers[userId] = true
	player:SetAttribute("Land1SpaceProgress", 0)
	player:SetAttribute("Yen", 0)
	firstPlotClaimBonusGranted[userId] = false
	while saveLocks[userId] or yenSaveLocks[userId] do
		task.wait()
	end
	saveLocks[userId] = true
	yenSaveLocks[userId] = true
	local progressOk, progressError
	for attempt = 1, 3 do
		progressOk, progressError = pcall(function()
			progressStore:RemoveAsync(tostring(userId))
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
			yenStore:UpdateAsync(tostring(userId), function(current)
				local currentRecord = type(current) == "table" and current or {}
				return {
					Balance = 0,
					FirstPlotClaimBonusGranted = false,
				}
			end)
		end)
		if yenOk then
			break
		end
		if attempt < 3 then
			task.wait(1)
		end
	end
	saveLocks[userId] = nil
	yenSaveLocks[userId] = nil
	resettingUsers[userId] = nil
	if not progressOk or not yenOk then
		local errors = {}
		if not progressOk then
			warn("Could not reset plot progress for " .. player.Name .. " after 3 attempts:", progressError)
			table.insert(errors, "plot progress: " .. tostring(progressError))
		end
		if not yenOk then
			warn("Could not reset Yen for " .. player.Name .. " after 3 attempts:", yenError)
			table.insert(errors, "Yen: " .. tostring(yenError))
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
	task.spawn(saveProgress, player.UserId, player:GetAttribute("Land1SpaceProgress"))
end

local function queueYenSave(player)
	task.spawn(saveYen, player.UserId, player:GetAttribute("Yen"))
end

local function loadPlayerProgress(player)
	player:SetAttribute("Land1ProgressReady", false)
	while player.Parent and not freshStartReady do
		task.wait()
	end
	if not player.Parent then
		return
	end
	local ok, savedProgress = pcall(function()
		return progressStore:GetAsync(tostring(player.UserId))
	end)
	if not ok then
		warn("Could not load plot progress for " .. player.Name .. "; progress will be session-only if storage is unavailable.")
		savedProgress = 0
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
	local yenBalance = type(savedYen) == "table" and normalizeYen(savedYen.Balance) or 0
	firstPlotClaimBonusGranted[player.UserId] = type(savedYen) == "table" and savedYen.FirstPlotClaimBonusGranted == true or false
	local joinBonus = usernameYenJoinBonuses[string.lower(player.Name)]
	local shouldSaveYenAfterLoad = false
	if joinBonus then
		local grantOk, grantRecord = pcall(function()
			return yenStore:UpdateAsync(tostring(player.UserId), function(current)
				local record = type(current) == "table" and current or {}
				local balance = record.Balance == nil and yenBalance or normalizeYen(record.Balance)
				return {
					Balance = normalizeYen(balance + joinBonus),
					FirstPlotClaimBonusGranted = record.FirstPlotClaimBonusGranted == true,
				}
			end)
		end)
		if grantOk and type(grantRecord) == "table" then
			yenBalance = normalizeYen(grantRecord.Balance)
		else
			yenBalance = normalizeYen(yenBalance + joinBonus)
			shouldSaveYenAfterLoad = true
			warn("Could not persist the Yen join bonus for " .. player.Name .. "; granting it for this server session:", grantRecord)
		end
	end
	player:SetAttribute("Land1SpaceProgress", normalizeProgress(savedProgress))
	local tutorialStage = if tutorialStageOrder[savedTutorialStage] ~= nil
		and tutorialStageOrder[savedTutorialStage] >= tutorialStageOrder.ComputerReached
		then savedTutorialStage else "NotStarted"
	player:SetAttribute("CleaningTutorialStage", tutorialStage)
	player:SetAttribute("CleaningTutorialCompleted", tutorialStage == "Completed")
	player:SetAttribute("Yen", yenBalance)
	player:GetAttributeChangedSignal("Land1SpaceProgress"):Connect(function()
		queueProgressSave(player)
	end)
	player:GetAttributeChangedSignal("Yen"):Connect(function()
		queueYenSave(player)
	end)
	if shouldSaveYenAfterLoad then
		task.spawn(saveYen, player.UserId, yenBalance)
	end
	player:SetAttribute("Land1ProgressReady", true)
end

Players.PlayerAdded:Connect(loadPlayerProgress)
Players.PlayerRemoving:Connect(function(player)
	saveProgress(player.UserId, player:GetAttribute("Land1SpaceProgress"))
	saveYen(player.UserId, player:GetAttribute("Yen"))
end)

for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(loadPlayerProgress, player)
end

game:BindToClose(function()
	for _, player in ipairs(Players:GetPlayers()) do
		task.spawn(saveProgress, player.UserId, player:GetAttribute("Land1SpaceProgress"))
		task.spawn(saveYen, player.UserId, player:GetAttribute("Yen"))
	end
	task.wait(2)
end)
