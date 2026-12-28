local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DataStoreService = game:GetService("DataStoreService")
local Workspace = game:GetService("Workspace")
local RentalPayments = require(script.Parent:WaitForChild("RentalPayments"))
local yenSymbol = utf8.char(165)

-- Fresh-start stores: all plots begin unclaimed and players have no saved plot.
local ownerStore = DataStoreService:GetDataStore("Land1PlotOwners_v2")
local playerPlotStore = DataStoreService:GetDataStore("Land1PlayerPlots_v2")

local noticeEvent = ReplicatedStorage:FindFirstChild("PlotClaimNotice")
if not noticeEvent then
	noticeEvent = Instance.new("RemoteEvent")
	noticeEvent.Name = "PlotClaimNotice"
	noticeEvent.Parent = ReplicatedStorage
end

local soundEvent = ReplicatedStorage:FindFirstChild("Land1SoundEffect")
if not soundEvent then
	soundEvent = Instance.new("RemoteEvent")
	soundEvent.Name = "Land1SoundEffect"
	soundEvent.Parent = ReplicatedStorage
end

local plotCleaningTutorialEvent = ReplicatedStorage:FindFirstChild("StartPlotCleaningTutorial")
if not plotCleaningTutorialEvent then
	plotCleaningTutorialEvent = Instance.new("RemoteEvent")
	plotCleaningTutorialEvent.Name = "StartPlotCleaningTutorial"
	plotCleaningTutorialEvent.Parent = ReplicatedStorage
end

local resetProgressEvent = ReplicatedStorage:FindFirstChild("ResetPlayerProgress")
if not resetProgressEvent then
	resetProgressEvent = Instance.new("RemoteEvent")
	resetProgressEvent.Name = "ResetPlayerProgress"
	resetProgressEvent.Parent = ReplicatedStorage
end

local resetTutorialEvent = ReplicatedStorage:FindFirstChild("ResetPlotCleaningTutorial")
if not resetTutorialEvent then
	resetTutorialEvent = Instance.new("RemoteEvent")
	resetTutorialEvent.Name = "ResetPlotCleaningTutorial"
	resetTutorialEvent.Parent = ReplicatedStorage
end

local land
repeat
	land = Workspace:FindFirstChild("LandLayout")
	if not land or land:GetAttribute("Land1Ready") ~= true then
		task.wait(0.25)
	end
until land and land:GetAttribute("Land1Ready") == true

while ReplicatedStorage:GetAttribute("PlayerProgressResetReady") ~= true do
	task.wait(0.25)
end

local plots = {}
local owners = {}
local playerClaims = {}
local busy = {}

local function normalizeProgress(value)
	return math.clamp(math.floor(tonumber(value) or 0), 0, 3)
end

local function tryGrantFirstPlotClaimYen(player)
	local grantFunction = ReplicatedStorage:FindFirstChild("GrantFirstPlotClaimYen")
	if not grantFunction or not grantFunction:IsA("BindableFunction") then
		warn("First plot claim Yen grant handler is unavailable for " .. player.Name .. ".")
		return false
	end
	local ok, result, balance, bonusAdded = pcall(function()
		return grantFunction:Invoke(player)
	end)
	if not ok or result ~= true then
		warn("Could not grant first plot claim Yen to " .. player.Name .. ":", ok and balance or result)
		return false
	end
	return bonusAdded == true
end

local function applySpaceProgress(plot, progress)
	progress = normalizeProgress(progress)
	plot:SetAttribute("Land1SpaceProgress", progress)
	for step = 1, 3 do
		local spaceModel = plot:FindFirstChild("Space" .. (step + 1))
		if spaceModel then
			if step <= progress then
				spaceModel:Destroy()
			end
		end
	end
	if progress >= 3 then
		local finalSpace = plot:FindFirstChild("Space5")
		if finalSpace then
			finalSpace:Destroy()
		end
	end
	local ownerUserId = plot:GetAttribute("OwnerUserId")
	local ownerPlayer = ownerUserId and Players:GetPlayerByUserId(ownerUserId)
	if ownerPlayer then
		local applyCleanedItems = plot:WaitForChild("ApplySavedCleanedStarterItems", 30)
		if applyCleanedItems and applyCleanedItems:IsA("BindableFunction") then
			local applied, applyResult = pcall(function()
				return applyCleanedItems:Invoke(ownerPlayer)
			end)
			if not applied or not applyResult then
				warn("Could not apply saved cleaned items for " .. ownerPlayer.Name .. " on " .. plot.Name .. ":", applyResult)
			end
		end
	end
end

local function invokePlotBuildHook(name, player, plot)
	local hook = ReplicatedStorage:WaitForChild(name, 30)
	if not hook or not hook:IsA("BindableFunction") then
		warn("Build save handler " .. name .. " was not available for " .. player.Name .. ".")
		return false
	end
	local ok, result, detail = pcall(function()
		return hook:Invoke(player, plot)
	end)
	if not ok or result ~= true then
		warn("Could not run " .. name .. " for " .. player.Name .. ":", if ok then detail else result)
		return false
	end
	return true
end

local function updatePlotDisplay(plotNumber)
	local plot = plots[plotNumber]
	if not plot then
		return
	end
	local ownerUserId = owners[plotNumber] or 0
	local ownerName = ""
	if ownerUserId ~= 0 then
		ownerName = plot:GetAttribute("OwnerName") or ""
	end
	local anchor = land:FindFirstChild("PlotLabelAnchor" .. plotNumber)
	local billboard = anchor and anchor:FindFirstChild("PlotFloatingLabel" .. plotNumber)
	local label = billboard and billboard:FindFirstChild("PlotName")
	local avatar = billboard and billboard:FindFirstChild("PlotOwnerAvatar")
	if label then
		label.Text = ownerUserId == 0 and ("Plot " .. plotNumber) or ownerName
		if ownerUserId == 0 then
			label.Position = UDim2.new(0, 0, 0, 0)
			label.Size = UDim2.fromScale(1, 1)
			label.TextXAlignment = Enum.TextXAlignment.Center
		else
			label.Position = UDim2.new(0, 58, 0, 0)
			label.Size = UDim2.new(1, -58, 1, 0)
			label.TextXAlignment = Enum.TextXAlignment.Left
		end
	end
	if avatar then
		avatar.Visible = ownerUserId ~= 0
		avatar.Image = ownerUserId == 0 and "" or ("rbxthumb://type=AvatarHeadShot&id=" .. ownerUserId .. "&w=150&h=150")
	end
	for _, mailbox in ipairs(plot:GetChildren()) do
		if mailbox:IsA("Model") and mailbox:GetAttribute("PlotNumber") == plotNumber then
			local prompt = mailbox.PrimaryPart and mailbox.PrimaryPart:FindFirstChild("ClaimPlotPrompt")
			if prompt then
				prompt.ActionText = ownerUserId == 0 and "Claim Plot" or "Unclaim Plot"
				prompt.ObjectText = ownerUserId == 0 and ("Plot " .. plotNumber) or ("Plot " .. plotNumber .. " Claimed")
			end
		end
	end
end

local function setOwner(plotNumber, userId, userName)
	local plot = plots[plotNumber]
	if not plot then
		return
	end
	local previousOwner = owners[plotNumber] or 0
	owners[plotNumber] = userId or 0
	plot:SetAttribute("OwnerUserId", userId or 0)
	plot:SetAttribute("OwnerName", userName or "")
	if previousOwner ~= (userId or 0) or plot:GetAttribute("AuthorizedUserIds") == nil then
		plot:SetAttribute("AuthorizedUserIds", "")
	end
	updatePlotDisplay(plotNumber)
end

local function watchPlotProgress(plotNumber, plot)
	plot:GetAttributeChangedSignal("Land1SpaceProgress"):Connect(function()
		local ownerUserId = owners[plotNumber] or 0
		if ownerUserId == 0 then
			return
		end
		local progress = normalizeProgress(plot:GetAttribute("Land1SpaceProgress"))
		local ownerPlayer = Players:GetPlayerByUserId(ownerUserId)
		if ownerPlayer then
			local playerProgress = normalizeProgress(ownerPlayer:GetAttribute("Land1SpaceProgress"))
			if progress > playerProgress then
				ownerPlayer:SetAttribute("Land1SpaceProgress", progress)
			end
		end
	end)
end

local function releaseSavedPlot(plotNumber, userId)
	return pcall(function()
		ownerStore:UpdateAsync(tostring(plotNumber), function(current)
			local currentUserId = type(current) == "table" and tonumber(current.UserId) or 0
			if currentUserId == userId then
				return {UserId = 0, Name = ""}
			end
			return current
		end)
	end)
end

local function createAuthorizationHook(plot)
	local hook = Instance.new("BindableFunction")
	hook.Name = "SetPlotAuthorization"
	hook.Parent = plot
	hook.OnInvoke = function(actorUserId, targetUserId, authorized)
		if plot:GetAttribute("OwnerUserId") ~= actorUserId or typeof(targetUserId) ~= "number" or targetUserId <= 0 then
			return false
		end
		local userIds = {}
		for userIdText in string.gmatch(plot:GetAttribute("AuthorizedUserIds") or "", "[^,]+") do
			local userId = tonumber(userIdText)
			if userId then
				userIds[userId] = true
			end
		end
		if authorized then
			userIds[targetUserId] = true
		else
			userIds[targetUserId] = nil
		end
		local serialized = {}
		for userId in pairs(userIds) do
			table.insert(serialized, tostring(userId))
		end
		table.sort(serialized)
		plot:SetAttribute("AuthorizedUserIds", table.concat(serialized, ","))
		return true
	end
end

local confirmUnclaim = Instance.new("RemoteEvent")
confirmUnclaim.Name = "ConfirmPlotUnclaim"
confirmUnclaim.Parent = ReplicatedStorage
local pendingUnclaims = {}
local requestId = 0
confirmUnclaim.OnServerEvent:Connect(function(player, id, accepted)
	local request = pendingUnclaims[player]
	if not request or request.id ~= id then return end
	pendingUnclaims[player] = nil
	if accepted ~= true then return end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not root or not request.post.Parent or (root.Position - request.post.Position).Magnitude > 13
		or os.clock() > request.expires then
		noticeEvent:FireClient(player, "Use the mailbox again to unclaim your plot.", 3)
		return
	end
	request.confirm(player, true)
end)

local function makeMailboxPrompt(plotNumber, plot, mailbox)
	local post = mailbox.PrimaryPart
	if not post then
		return
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "ClaimPlotPrompt"
	prompt.ActionText = "Claim Plot"
	prompt.ObjectText = "Plot " .. plotNumber
	prompt.HoldDuration = 0.35
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Parent = post

	local function useMailbox(player, confirmed)
		if player:GetAttribute("Land1PlotReady") ~= true then
			noticeEvent:FireClient(player, "Your plot data is still loading. Try again shortly.", 2)
			return
		end
		local ownerUserId = owners[plotNumber] or 0
		local currentPlot = playerClaims[player.UserId]
		if confirmed and (ownerUserId ~= player.UserId or currentPlot ~= plotNumber) then return end
		if busy[player.UserId] then
			return
		end
		busy[player.UserId] = true

		if currentPlot and currentPlot ~= plotNumber then
			noticeEvent:FireClient(player, "Unclaim your current plot before claiming another plot.", 3)
			busy[player.UserId] = nil
			return
		end

		if ownerUserId ~= 0 and ownerUserId ~= player.UserId then
			noticeEvent:FireClient(player, "This plot is already claimed.", 2)
			busy[player.UserId] = nil
			return
		end

		if ownerUserId == player.UserId and currentPlot == plotNumber then
			if not confirmed and RentalPayments.hasUnfinishedRefund(player) then
				requestId += 1
				pendingUnclaims[player] = {
					id = requestId, post = post, confirm = useMailbox, expires = os.clock() + 60,
				}
				busy[player.UserId] = nil
				confirmUnclaim:FireClient(player, requestId)
				return
			end
			pendingUnclaims[player] = nil
			local resetBuildEvent = plot:FindFirstChild("ResetPlotBuild")
			if not invokePlotBuildHook("SaveSavedPlotBuild", player, plot) then
				noticeEvent:FireClient(player, "Could not save your plot. Please try unclaiming again.", 3)
				busy[player.UserId] = nil
				local customers = script.Parent:FindFirstChild("FinishPlotCustomers")
				if customers and plot:GetAttribute("OwnerUserId") == player.UserId then
					customers:Invoke(plot, true)
				end
				return
			end
			if resetBuildEvent and resetBuildEvent:IsA("BindableEvent") then
				resetBuildEvent:Fire()
			end
			local resetStarterItemsEvent = plot:FindFirstChild("ResetFloor1StarterItems")
			if resetStarterItemsEvent and resetStarterItemsEvent:IsA("BindableEvent") then
				resetStarterItemsEvent:Fire()
			end
			local resetFloor2ItemsEvent = plot:FindFirstChild("ResetFloor2StarterItems")
			if resetFloor2ItemsEvent and resetFloor2ItemsEvent:IsA("BindableEvent") then
				resetFloor2ItemsEvent:Fire()
			end
			local resetFloor3ItemsEvent = plot:FindFirstChild("ResetFloor3StarterItems")
			if resetFloor3ItemsEvent and resetFloor3ItemsEvent:IsA("BindableEvent") then
				resetFloor3ItemsEvent:Fire()
			end
			local resetFloor4ItemsEvent = plot:FindFirstChild("ResetFloor4StarterItems")
			if resetFloor4ItemsEvent and resetFloor4ItemsEvent:IsA("BindableEvent") then
				resetFloor4ItemsEvent:Fire()
			end
			plot:SetAttribute("Land1SpaceProgress", 0)
			setOwner(plotNumber, 0, "")
			playerClaims[player.UserId] = nil
			player:SetAttribute("ClaimedPlot", nil)
			pcall(function()
				playerPlotStore:SetAsync(tostring(player.UserId), 0)
			end)
			releaseSavedPlot(plotNumber, player.UserId)
			soundEvent:FireClient(player, "PlotUnclaimed")
			noticeEvent:FireClient(player, "Plot " .. plotNumber .. " unclaimed", 2)
			busy[player.UserId] = nil
			return
		end

		local acquired = false
		local savedOwner
		local storeOk, result = pcall(function()
			return ownerStore:UpdateAsync(tostring(plotNumber), function(current)
				local currentUserId = type(current) == "table" and tonumber(current.UserId) or 0
				if currentUserId == 0 or currentUserId == player.UserId then
					return {UserId = player.UserId, Name = player.Name}
				end
				return current
			end)
		end)
		if storeOk then
			local savedOwnerId = type(result) == "table" and tonumber(result.UserId) or 0
			acquired = savedOwnerId == player.UserId
			savedOwner = result
		else
			warn("Plot ownership could not be saved; using this server session only:", result)
			acquired = ownerUserId == 0 or ownerUserId == player.UserId
		end

		if not acquired then
			if type(savedOwner) == "table" then
				setOwner(plotNumber, tonumber(savedOwner.UserId) or 0, savedOwner.Name or "")
			end
			noticeEvent:FireClient(player, "This plot is already claimed.", 2)
			busy[player.UserId] = nil
			return
		end

		setOwner(plotNumber, player.UserId, player.Name)
		applySpaceProgress(plot, player:GetAttribute("Land1SpaceProgress"))
		invokePlotBuildHook("LoadSavedPlotBuild", player, plot)
		playerClaims[player.UserId] = plotNumber
		player:SetAttribute("ClaimedPlot", plotNumber)
		local firstClaimBonusGiven = tryGrantFirstPlotClaimYen(player)
		if ReplicatedStorage:GetAttribute("CleaningTutorialsEnabled") == true
			and player:GetAttribute("CleaningTutorialCompleted") ~= true then
			task.delay(1, function()
				if player.Parent and player:GetAttribute("ClaimedPlot") == plotNumber
					and plot:GetAttribute("OwnerUserId") == player.UserId then
					plotCleaningTutorialEvent:FireClient(player, plot)
				end
			end)
		end
		pcall(function()
			playerPlotStore:SetAsync(tostring(player.UserId), plotNumber)
		end)
		soundEvent:FireClient(player, "PlotClaimed")
		local claimNotice = "Plot " .. plotNumber .. " successfully claimed"
		if firstClaimBonusGiven then
			claimNotice ..= " — +" .. yenSymbol .. "10,000 starter bonus"
		end
		noticeEvent:FireClient(player, claimNotice, 2.5)
		busy[player.UserId] = nil
	end
	prompt.Triggered:Connect(function(player)
		useMailbox(player, false)
	end)
end

for plotNumber = 1, 6 do
	local plot = land:FindFirstChild("Land1Plot" .. plotNumber)
	if plot then
		plots[plotNumber] = plot
		local ownerUserId = 0
		local ownerName = ""
		local ok, saved = pcall(function()
			return ownerStore:GetAsync(tostring(plotNumber))
		end)
		if ok and type(saved) == "table" then
			ownerUserId = tonumber(saved.UserId) or 0
			ownerName = saved.Name or ""
		elseif not ok then
			warn("Could not load owner for plot " .. plotNumber .. "; claims will be session-only if storage is unavailable.")
		end
		if ownerUserId ~= 0 and not Players:GetPlayerByUserId(ownerUserId) then
			local absentOwnerUserId = ownerUserId
			ownerUserId = 0
			ownerName = ""
			pcall(function()
				ownerStore:UpdateAsync(tostring(plotNumber), function(current)
					local currentUserId = type(current) == "table" and tonumber(current.UserId) or 0
					if currentUserId == absentOwnerUserId then
						return {UserId = 0, Name = ""}
					end
					return current
				end)
			end)
			pcall(function()
				playerPlotStore:SetAsync(tostring(absentOwnerUserId), 0)
			end)
		end
		setOwner(plotNumber, ownerUserId, ownerName)
		watchPlotProgress(plotNumber, plot)
		createAuthorizationHook(plot)
		for _, child in ipairs(plot:GetChildren()) do
			if child:IsA("Model") and child:GetAttribute("PlotNumber") == plotNumber then
				makeMailboxPrompt(plotNumber, plot, child)
			end
		end
	end
end

local function applyDefaultPlotBuild(plotNumber, plot)
	if (owners[plotNumber] or 0) ~= 0 then
		return
	end
	local hook = ReplicatedStorage:FindFirstChild("LoadDefaultPlotBuild")
		or ReplicatedStorage:WaitForChild("LoadDefaultPlotBuild", 30)
	if not hook or not hook:IsA("BindableFunction") then
		warn("Default plot build handler was not available for " .. plot.Name .. ".")
		return
	end
	local ok, result, detail = pcall(function()
		return hook:Invoke(plot)
	end)
	if not ok or result ~= true then
		warn("Could not apply the default plot build to " .. plot.Name .. ":", if ok then detail else result)
	end
end

for plotNumber, plot in pairs(plots) do
	if (owners[plotNumber] or 0) == 0 then
		applyDefaultPlotBuild(plotNumber, plot)
	end
	plot:GetAttributeChangedSignal("OwnerUserId"):Connect(function()
		if (owners[plotNumber] or 0) == 0 then
			task.defer(applyDefaultPlotBuild, plotNumber, plot)
		end
	end)
end

local function loadPlayerClaim(player)
	player:SetAttribute("ClaimedPlot", nil)
	while player.Parent and player:GetAttribute("Land1PlotReady") ~= true do
		task.wait()
	end
	if not player.Parent then
		return
	end
	local ok, savedPlot = pcall(function()
		return playerPlotStore:GetAsync(tostring(player.UserId))
	end)
	if not ok then
		warn("Could not load plot claim for " .. player.Name .. "; this session starts without a saved claim.")
		for plotNumber, userId in pairs(owners) do
			if userId == player.UserId then
				playerClaims[player.UserId] = plotNumber
				player:SetAttribute("ClaimedPlot", plotNumber)
				tryGrantFirstPlotClaimYen(player)
				applySpaceProgress(plots[plotNumber], player:GetAttribute("Land1SpaceProgress"))
				invokePlotBuildHook("LoadSavedPlotBuild", player, plots[plotNumber])
				return
			end
		end
		return
	end
	local plotNumber = tonumber(savedPlot)
	for ownedPlot, userId in pairs(owners) do
		if userId == player.UserId then
			if not plotNumber or owners[plotNumber] ~= player.UserId then
				plotNumber = ownedPlot
			end
			playerClaims[player.UserId] = plotNumber
			player:SetAttribute("ClaimedPlot", plotNumber)
			tryGrantFirstPlotClaimYen(player)
			applySpaceProgress(plots[plotNumber], player:GetAttribute("Land1SpaceProgress"))
			invokePlotBuildHook("LoadSavedPlotBuild", player, plots[plotNumber])
			if tonumber(savedPlot) ~= plotNumber then
				pcall(function()
					playerPlotStore:SetAsync(tostring(player.UserId), plotNumber)
				end)
			end
			return
		end
	end
	if not plotNumber or not plots[plotNumber] then
		for ownedPlot, userId in pairs(owners) do
			if userId == player.UserId then
				playerClaims[player.UserId] = ownedPlot
				player:SetAttribute("ClaimedPlot", ownedPlot)
				tryGrantFirstPlotClaimYen(player)
				applySpaceProgress(plots[ownedPlot], player:GetAttribute("Land1SpaceProgress"))
				invokePlotBuildHook("LoadSavedPlotBuild", player, plots[ownedPlot])
				pcall(function()
					playerPlotStore:SetAsync(tostring(player.UserId), ownedPlot)
				end)
				return
			end
		end
		return
	end
	local savedOwner
	local ownerOk, result = pcall(function()
		return ownerStore:UpdateAsync(tostring(plotNumber), function(current)
			local currentUserId = type(current) == "table" and tonumber(current.UserId) or 0
			if currentUserId == 0 or currentUserId == player.UserId then
				return {UserId = player.UserId, Name = player.Name}
			end
			return current
		end)
	end)
	if ownerOk then
		savedOwner = result
		if type(result) ~= "table" or tonumber(result.UserId) ~= player.UserId then
			return
		end
	elseif (owners[plotNumber] or 0) ~= 0 and owners[plotNumber] ~= player.UserId then
		return
	end
	setOwner(plotNumber, player.UserId, player.Name)
	applySpaceProgress(plots[plotNumber], player:GetAttribute("Land1SpaceProgress"))
	invokePlotBuildHook("LoadSavedPlotBuild", player, plots[plotNumber])
	playerClaims[player.UserId] = plotNumber
	player:SetAttribute("ClaimedPlot", plotNumber)
	tryGrantFirstPlotClaimYen(player)
end

local developerSettingsUsernames = {
	rhyzeeel = true,
	arifureta31 = true,
	jskrst = true,
}

resetProgressEvent.OnServerEvent:Connect(function(player)
	if not developerSettingsUsernames[string.lower(player.Name)]
		or player:GetAttribute("Land1PlotReady") ~= true then
		return
	end
	if busy[player.UserId] then
		return
	end
	busy[player.UserId] = true
	resetTutorialEvent:FireClient(player)
	local ownerOk, ownerError = true, nil

	local plotNumber = playerClaims[player.UserId]
	if not plotNumber then
		for ownedPlot, ownerUserId in pairs(owners) do
			if ownerUserId == player.UserId then
				plotNumber = ownedPlot
				break
			end
		end
	end
	if plotNumber and plots[plotNumber] and owners[plotNumber] == player.UserId then
		local plot = plots[plotNumber]
		setOwner(plotNumber, 0, "")
		local resetBuildEvent = plot:FindFirstChild("ResetPlotBuild")
		if resetBuildEvent and resetBuildEvent:IsA("BindableEvent") then
			resetBuildEvent:Fire()
		end
		local resetStarterItemsEvent = plot:FindFirstChild("ResetFloor1StarterItems")
		if resetStarterItemsEvent and resetStarterItemsEvent:IsA("BindableEvent") then
			resetStarterItemsEvent:Fire()
		end
		local resetFloor2ItemsEvent = plot:FindFirstChild("ResetFloor2StarterItems")
		if resetFloor2ItemsEvent and resetFloor2ItemsEvent:IsA("BindableEvent") then
			resetFloor2ItemsEvent:Fire()
		end
		local resetFloor3ItemsEvent = plot:FindFirstChild("ResetFloor3StarterItems")
		if resetFloor3ItemsEvent and resetFloor3ItemsEvent:IsA("BindableEvent") then
			resetFloor3ItemsEvent:Fire()
		end
		local resetFloor4ItemsEvent = plot:FindFirstChild("ResetFloor4StarterItems")
		if resetFloor4ItemsEvent and resetFloor4ItemsEvent:IsA("BindableEvent") then
			resetFloor4ItemsEvent:Fire()
		end
		plot:SetAttribute("Land1SpaceProgress", 0)
		playerClaims[player.UserId] = nil
		player:SetAttribute("ClaimedPlot", nil)
		ownerOk, ownerError = releaseSavedPlot(plotNumber, player.UserId)
	end
	playerClaims[player.UserId] = nil
	player:SetAttribute("ClaimedPlot", nil)
	local claimOk, claimError = pcall(function()
		playerPlotStore:SetAsync(tostring(player.UserId), 0)
	end)

	local function invokeResetFunction(functionName)
		local resetFunction = ReplicatedStorage:WaitForChild(functionName, 30)
		if not resetFunction or not resetFunction:IsA("BindableFunction") then
			warn("Reset handler " .. functionName .. " was not available for " .. player.Name .. ".")
			return false, "server reset handler unavailable"
		end
		local ok, result, detail = pcall(function()
			return resetFunction:Invoke(player)
		end)
		if not ok then
			warn("Could not run " .. functionName .. " for " .. player.Name .. ":", result)
			return false, tostring(result)
		end
		if result ~= true then
			return false, tostring(detail or "data store operation failed")
		end
		return true, nil
	end
	local progressResetOk, progressResetError = invokeResetFunction("ResetSavedPlayerProgress")
	local ordersOk, ordersError = invokeResetFunction("ResetSavedBookOrders")
	local staffOk, staffError = invokeResetFunction("ResetSavedStaff")
	local cleanedItemsResetOk, cleanedItemsResetError = invokeResetFunction("ResetSavedCleanedStarterItems")
	local buildResetOk, buildResetError = invokeResetFunction("ResetSavedPlotBuild")
	local tutorialResetOk, tutorialResetError = invokeResetFunction("ResetCleaningTutorialProgress")
	local shopStatusResetOk, shopStatusResetError = invokeResetFunction("ResetPlayerShopStatus")
	busy[player.UserId] = nil

	if plotNumber then
		soundEvent:FireClient(player, "PlotUnclaimed")
	end
	if ownerOk and claimOk and progressResetOk and ordersOk and staffOk and cleanedItemsResetOk and buildResetOk and tutorialResetOk and shopStatusResetOk then
		noticeEvent:FireClient(player, "Your progress was reset. You can start fresh.", 3)
	else
		local unclearedData = {}
		if not ownerOk then table.insert(unclearedData, "plot owner: " .. tostring(ownerError)) end
		if not claimOk then table.insert(unclearedData, "plot claim: " .. tostring(claimError)) end
		if not ordersOk then table.insert(unclearedData, "book orders: " .. tostring(ordersError)) end
		if not staffOk then table.insert(unclearedData, "staff: " .. tostring(staffError)) end
		if not progressResetOk then
			table.insert(unclearedData, "progress: " .. tostring(progressResetError))
		end
		if not cleanedItemsResetOk then
			table.insert(unclearedData, "cleaned-item history: " .. tostring(cleanedItemsResetError))
		end
		if not buildResetOk then
			table.insert(unclearedData, "plot build: " .. tostring(buildResetError))
		end
		if not tutorialResetOk then
			table.insert(unclearedData, "tutorial progress: " .. tostring(tutorialResetError))
		end
		if not shopStatusResetOk then
			table.insert(unclearedData, "store status: " .. tostring(shopStatusResetError))
		end
		noticeEvent:FireClient(player, "Reset incomplete. " .. table.concat(unclearedData, " | "), 6)
	end
end)

Players.PlayerAdded:Connect(loadPlayerClaim)
Players.PlayerRemoving:Connect(function(player)
	pendingUnclaims[player] = nil
	local plotNumber = playerClaims[player.UserId]
	if not plotNumber then
		for ownedPlot, ownerUserId in pairs(owners) do
			if ownerUserId == player.UserId then
				plotNumber = ownedPlot
				break
			end
		end
	end
	if plotNumber and plots[plotNumber] and owners[plotNumber] == player.UserId then
		local plot = plots[plotNumber]
		invokePlotBuildHook("SaveSavedPlotBuild", player, plot)
		setOwner(plotNumber, 0, "")
		local resetBuildEvent = plot:FindFirstChild("ResetPlotBuild")
		if resetBuildEvent and resetBuildEvent:IsA("BindableEvent") then
			resetBuildEvent:Fire()
		end
		local resetStarterItemsEvent = plot:FindFirstChild("ResetFloor1StarterItems")
		if resetStarterItemsEvent and resetStarterItemsEvent:IsA("BindableEvent") then
			resetStarterItemsEvent:Fire()
		end
		local resetFloor2ItemsEvent = plot:FindFirstChild("ResetFloor2StarterItems")
		if resetFloor2ItemsEvent and resetFloor2ItemsEvent:IsA("BindableEvent") then
			resetFloor2ItemsEvent:Fire()
		end
		local resetFloor3ItemsEvent = plot:FindFirstChild("ResetFloor3StarterItems")
		if resetFloor3ItemsEvent and resetFloor3ItemsEvent:IsA("BindableEvent") then
			resetFloor3ItemsEvent:Fire()
		end
		local resetFloor4ItemsEvent = plot:FindFirstChild("ResetFloor4StarterItems")
		if resetFloor4ItemsEvent and resetFloor4ItemsEvent:IsA("BindableEvent") then
			resetFloor4ItemsEvent:Fire()
		end
		plot:SetAttribute("Land1SpaceProgress", 0)
		playerClaims[player.UserId] = nil
		player:SetAttribute("ClaimedPlot", nil)
		pcall(function()
			playerPlotStore:SetAsync(tostring(player.UserId), 0)
		end)
		releaseSavedPlot(plotNumber, player.UserId)
	end
	busy[player.UserId] = nil
end)
for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(loadPlayerClaim, player)
end
