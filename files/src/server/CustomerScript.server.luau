local Navigation = require(script.Parent:WaitForChild("CustomerNavigation"))
local BookCarry = require(script.Parent:WaitForChild("BookCarry"))
local Checkout = require(script.Parent:WaitForChild("CustomerCheckout"))
local seatReservations = {}
local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local PhysicsService = game:GetService("PhysicsService")
local Workspace = game:GetService("Workspace")
local shopStatusStore = DataStoreService:GetDataStore("Land1PlayerShopStatus_v1")

local customerCollisionGroup = "BookstoreCustomers"
local playerCollisionGroup = "BookstorePlayers"
for _, groupName in ipairs({customerCollisionGroup, playerCollisionGroup}) do
	if not PhysicsService:IsCollisionGroupRegistered(groupName) then
		PhysicsService:RegisterCollisionGroup(groupName)
	end
end
PhysicsService:CollisionGroupSetCollidable(customerCollisionGroup, customerCollisionGroup, false)
PhysicsService:CollisionGroupSetCollidable(customerCollisionGroup, "Default", true)
PhysicsService:CollisionGroupSetCollidable(playerCollisionGroup, playerCollisionGroup, true)
PhysicsService:CollisionGroupSetCollidable(playerCollisionGroup, "Default", true)
PhysicsService:CollisionGroupSetCollidable(customerCollisionGroup, playerCollisionGroup, false)

local function setPlayerCharacterCollisionGroup(character)
	local function setCollisionGroup(descendant)
		if descendant:IsA("BasePart") then
			descendant.CollisionGroup = playerCollisionGroup
		end
	end
	for _, descendant in ipairs(character:GetDescendants()) do
		setCollisionGroup(descendant)
	end
	character.DescendantAdded:Connect(setCollisionGroup)
end

local function configurePlayerCollisions(player)
	if player.Character then
		setPlayerCharacterCollisionGroup(player.Character)
	end
	player.CharacterAdded:Connect(setPlayerCharacterCollisionGroup)
end

Players.PlayerAdded:Connect(configurePlayerCollisions)
for _, player in ipairs(Players:GetPlayers()) do
	configurePlayerCollisions(player)
end

local advanceTutorialStage = ReplicatedStorage:WaitForChild("AdvanceCleaningTutorialStageServer")
local restoreShelfBookFunction = ReplicatedStorage:WaitForChild("RestorePlacedShelfBook")
if not restoreShelfBookFunction:IsA("BindableFunction") then
	error("RestorePlacedShelfBook must be a BindableFunction.")
end
local shopControlRemote = ReplicatedStorage:FindFirstChild("BookstoreShopControl")
if not shopControlRemote then
	shopControlRemote = Instance.new("RemoteFunction")
	shopControlRemote.Name = "BookstoreShopControl"
	shopControlRemote.Parent = ReplicatedStorage
elseif not shopControlRemote:IsA("RemoteFunction") then
	error("BookstoreShopControl must be a RemoteFunction.")
end
local rentersLiveDetailsRemote = ReplicatedStorage:FindFirstChild("GetRentersLiveDetails")
if not rentersLiveDetailsRemote then
	rentersLiveDetailsRemote = Instance.new("RemoteFunction")
	rentersLiveDetailsRemote.Name = "GetRentersLiveDetails"
	rentersLiveDetailsRemote.Parent = ReplicatedStorage
elseif not rentersLiveDetailsRemote:IsA("RemoteFunction") then
	error("GetRentersLiveDetails must be a RemoteFunction.")
end
local spawnInterval = 12
local maxCustomerSpawnsPerWindow = 100
local customerSpawnWindow = 3600
local sessions = {}
local customerSpawnTimes = setmetatable({}, { __mode = "k" })
local reservations = {}
local checkoutQueues = setmetatable({}, { __mode = "k" })
local renterSequences = setmetatable({}, { __mode = "k" })
local friendLists = setmetatable({}, { __mode = "k" })
local friendDescriptions = setmetatable({}, { __mode = "k" })
local renterVisitSequence = 0
local shopStatusByPlayer = setmetatable({}, { __mode = "k" })
local shopStatusReady = setmetatable({}, { __mode = "k" })
local shopStatusLoading = setmetatable({}, { __mode = "k" })
local shopStatusSaving = setmetatable({}, { __mode = "k" })
local shopStatusResetting = setmetatable({}, { __mode = "k" })
local shopStatusLoadErrors = setmetatable({}, { __mode = "k" })
local customerTypes = {
	{ name = "Casual", weight = 40, buy = {1, 1}, rent = {1, 1}, seconds = 120, color = Color3.new(1, 1, 1) },
	{ name = "Enthusiast", weight = 35, buy = {1, 2}, rent = {1, 2}, seconds = 90, color = Color3.fromRGB(255, 105, 180) },
	{ name = "VIP", weight = 15, buy = {2, 5}, rent = {2, 2}, seconds = 60, color = Color3.fromRGB(255, 225, 45) },
	{ name = "Celebrity", weight = 10, buy = {3, 6}, rent = {2, 2}, seconds = 30, rainbow = true },
}
local noSeatMessages = {
	"No seats available.",
	"All seats are occupied.",
	"No available chairs.",
	"All chairs are taken.",
	"No vacant seats.",
}
local noBooksMessages = {
	"There are no books here!",
	"Where are the books?",
	"Nothing to read here.",
	"The shelves are empty!",
	"I can't find any books.",
	"Looks like they're out of stock.",
	"I guess I'll come back later.",
	"I wish there were more books.",
}

local function selectCustomerType()
	local roll = math.random(1, 100)
	for _, profile in ipairs(customerTypes) do
		roll -= profile.weight
		if roll <= 0 then return profile end
	end
	error("Customer weights must cover 100 rolls")
end

local renterPattern = { true, true, false, true, true, false, true, true, false, true }
local function selectRenter(player, tutorial)
	if tutorial then return true end
	local sequence = renterSequences[player]
	if not sequence or #sequence == 0 then
		local offset = math.random(1, #renterPattern)
		sequence = {}
		for index = 0, #renterPattern - 1 do
			local patternIndex = ((offset + index - 1) % #renterPattern) + 1
			table.insert(sequence, renterPattern[patternIndex])
		end
		renterSequences[player] = sequence
	end
	return table.remove(sequence, 1)
end

local bookPrices = {
	Newspaper = 250,
	MagazineCover = 250,
	TokyoTimesNewspaper = 300,
	MainichiNewspaper = 350,
}
local bookNames = {
	Newspaper = "Morning Sun Newspaper",
	MagazineCover = "Japan Life — Weekly Magazine",
	TokyoTimesNewspaper = "Tokyo Times",
	MainichiNewspaper = "Mainichi News",
}

local function getOwnedPlot(player)
	local land = Workspace:FindFirstChild("LandLayout")
	local plotNumber = player:GetAttribute("ClaimedPlot")
	local plot = land and plotNumber ~= nil and land:FindFirstChild("Land1Plot" .. tostring(plotNumber))
	if plot and tonumber(plot:GetAttribute("OwnerUserId")) == player.UserId then
		return plot
	end
	if land then
		for _, candidate in ipairs(land:GetChildren()) do
			if candidate:IsA("Model") and candidate.Name:match("^Land1Plot%d+$") and tonumber(candidate:GetAttribute("OwnerUserId")) == player.UserId then
				return candidate
			end
		end
	end
	return nil
end

local updateSession

local function loadShopStatus(player)
	if shopStatusReady[player] then
		return true, shopStatusByPlayer[player]
	end
	if shopStatusLoading[player] then
		repeat
			task.wait()
		until not shopStatusLoading[player] or player.Parent ~= Players
		if shopStatusReady[player] then
			return true, shopStatusByPlayer[player]
		end
		return false, shopStatusLoadErrors[player] or "Shop status could not be loaded."
	end

	shopStatusLoading[player] = true
	local ok, savedStatus = pcall(function()
		return shopStatusStore:UpdateAsync(tostring(player.UserId), function(current)
			if current == nil then
				return true
			end
			return current
		end)
	end)
	shopStatusLoading[player] = nil
	if not ok then
		local message = "Could not load shop status for " .. player.Name .. ": " .. tostring(savedStatus)
		shopStatusLoadErrors[player] = message
		warn(message)
		return false, "Unable to load shop status. Try again."
	end
	if type(savedStatus) ~= "boolean" then
		local message = "Saved shop status is invalid for " .. player.Name .. "."
		shopStatusLoadErrors[player] = message
		warn(message)
		return false, "Saved shop status is invalid."
	end
	if player.Parent ~= Players then
		return false, "Player left before shop status loaded."
	end

	shopStatusByPlayer[player] = savedStatus
	shopStatusReady[player] = true
	shopStatusLoadErrors[player] = nil
	return true, savedStatus
end

local function applyShopStatus(player)
	if not shopStatusReady[player] then return end
	local plot = getOwnedPlot(player)
	if plot then
		plot:SetAttribute("ShopOpen", shopStatusByPlayer[player])
	end
	if updateSession then
		updateSession(player)
	end
end

rentersLiveDetailsRemote.OnServerInvoke = function(player)
	local plot = getOwnedPlot(player)
	if not plot then
		return nil, "Claim a plot to view renter details."
	end
	local session = sessions[player]
	local renters = {}
	for visit in pairs(session and session.visits or {}) do
		if not visit.isRenter or visit.plot ~= plot then
			continue
		end
		local productCounts = {}
		local productOrder = {}
		local rentPriceTotal = 0
		for _, item in ipairs(visit.items) do
			local source = item.book:GetAttribute("ShelfBookSource")
			local productName = bookNames[source]
			if productName then
				if not productCounts[productName] then
					productCounts[productName] = 0
					table.insert(productOrder, productName)
				end
				productCounts[productName] += 1
				rentPriceTotal += bookPrices[source] / 2
			end
		end
		local products = {}
		for _, productName in ipairs(productOrder) do
			table.insert(products, {
				name = productName,
				quantity = productCounts[productName],
			})
		end
		local remainingSeconds
		if visit.readingEndsAt and visit.readingBookIndex then
			remainingSeconds = math.max(0, visit.readingEndsAt - os.clock())
				+ math.max(0, #visit.items - visit.readingBookIndex) * visit.profile.seconds
		end
		table.insert(renters, {
			id = visit.id,
			customerType = visit.profile.name,
			products = products,
			quantity = #visit.items,
			rentPriceTotal = rentPriceTotal,
			readingBookIndex = visit.readingBookIndex,
			readingBookCount = #visit.items,
			remainingSeconds = remainingSeconds,
			status = visit.rentalStatus or "Preparing",
		})
	end
	table.sort(renters, function(left, right)
		return left.id < right.id
	end)
	return renters
end

shopControlRemote.OnServerInvoke = function(player, action, shouldOpen)
	if action ~= "Status" and action ~= "SetOpen" then
		return false, "Invalid shop setting."
	end
	if action == "SetOpen" and type(shouldOpen) ~= "boolean" then
		return false, "Invalid shop setting."
	end
	if shopStatusResetting[player] then
		return false, "Shop status is being reset. Try again."
	end
	local statusLoaded, savedStatus = loadShopStatus(player)
	if not statusLoaded then
		return false, savedStatus
	end
	if shopStatusResetting[player] then
		return false, "Shop status is being reset. Try again."
	end
	local plot = getOwnedPlot(player)
	if action == "Status" then
		if not plot then
			return false, "Claim a plot before opening your shop."
		end
		if not plot.Parent:GetAttribute("Land1Ready") then
			return false, "Your plot is not ready."
		end
		plot:SetAttribute("ShopOpen", savedStatus)
		return true, savedStatus
	end
	if not plot or not plot.Parent:GetAttribute("Land1Ready") then
		return false, "Your plot is not ready."
	end
	plot:SetAttribute("ShopOpen", savedStatus)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local placedFurniture = plot:FindFirstChild("PlacedFurniture")
	local computer = placedFurniture and placedFurniture:FindFirstChild("Computer Table")
	if not root or not root:IsA("BasePart") or not computer or not computer:IsA("Model")
		or (computer:GetPivot().Position - root.Position).Magnitude > 14 then
		return false, "Use the computer from beside it in your plot."
	end
	local wasOpen = plot:GetAttribute("ShopOpen") == true
	if wasOpen == shouldOpen then
		return true, wasOpen
	end
	if shopStatusResetting[player] or shopStatusSaving[player] then
		return false, "Shop status is being updated. Try again."
	end
	shopStatusSaving[player] = true
	local saveOk, result = pcall(function()
		return shopStatusStore:UpdateAsync(tostring(player.UserId), function()
			return shouldOpen
		end)
	end)
	shopStatusSaving[player] = nil
	if not saveOk or result ~= shouldOpen then
		warn("Could not save shop status for " .. player.Name .. ":", result)
		return false, "Unable to save shop status. Try again."
	end
	shopStatusByPlayer[player] = shouldOpen
	plot:SetAttribute("ShopOpen", shouldOpen)
	if updateSession then
		updateSession(player)
	end
	return true, shouldOpen
end

local resetShopStatusFunction = ReplicatedStorage:FindFirstChild("ResetPlayerShopStatus")
if not resetShopStatusFunction then
	resetShopStatusFunction = Instance.new("BindableFunction")
	resetShopStatusFunction.Name = "ResetPlayerShopStatus"
	resetShopStatusFunction.Parent = ReplicatedStorage
elseif not resetShopStatusFunction:IsA("BindableFunction") then
	error("ResetPlayerShopStatus must be a BindableFunction.")
end
resetShopStatusFunction.OnInvoke = function(player)
	if not player or not player:IsA("Player") or player.Parent ~= Players then
		return false, "Invalid player."
	end
	if shopStatusResetting[player] then
		return false, "Shop status is already being reset."
	end
	shopStatusResetting[player] = true
	while shopStatusLoading[player] or shopStatusSaving[player] do
		task.wait()
	end

	local ok, result = pcall(function()
		return shopStatusStore:UpdateAsync(tostring(player.UserId), function()
			return true
		end)
	end)
	if not ok or result ~= true then
		shopStatusResetting[player] = nil
		warn("Could not reset shop status for " .. player.Name .. ":", result)
		return false, tostring(result)
	end

	shopStatusByPlayer[player] = true
	shopStatusReady[player] = true
	shopStatusLoadErrors[player] = nil
	local plot = getOwnedPlot(player)
	if plot then
		plot:SetAttribute("ShopOpen", true)
	end
	shopStatusResetting[player] = nil
	return true
end

local function getRandomFriendDescription(player)
	local friends = friendLists[player]
	if friends == nil then
		friends = {}
		local ok, pages = pcall(function()
			return Players:GetFriendsAsync(player.UserId)
		end)
		if ok and pages then
			local currentPageOk, currentPage = pcall(function()
				return pages:GetCurrentPage()
			end)
			if currentPageOk and type(currentPage) == "table" then
				friends = currentPage
			end
		end
		friendLists[player] = friends
	end
	if #friends == 0 then
		return nil
	end
	local friend = friends[math.random(1, #friends)]
	if type(friend) ~= "table" or type(friend.Id) ~= "number" then
		return nil
	end
	local descriptions = friendDescriptions[player]
	if not descriptions then
		descriptions = {}
		friendDescriptions[player] = descriptions
	end
	local cachedDescription = descriptions[friend.Id]
	if cachedDescription then
		return cachedDescription:Clone()
	end
	local descriptionOk, description = pcall(function()
		return Players:GetHumanoidDescriptionFromUserIdAsync(friend.Id)
	end)
	if descriptionOk and description then
		descriptions[friend.Id] = description
		return description:Clone()
	end
	return nil
end

local function addTypeLabel(character, profile)
	local head = character:FindFirstChild("Head")
	if not head then return end
	local billboard = Instance.new("BillboardGui")
	billboard.Name = "CustomerTypeLabel"
	billboard.Adornee = head
	billboard.StudsOffsetWorldSpace = Vector3.new(0, head.Size.Y / 2 + 1, 0)
	billboard.Size = UDim2.fromOffset(210, 26)
	billboard.MaxDistance = 55
	billboard.LightInfluence = 0
	billboard.Parent = head

	local label = Instance.new("TextLabel")
	label.Name = "CustomerType"
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.GothamBold
	label.TextSize = 17
	label.Text = profile.name
	label.TextColor3 = profile.color or Color3.new(1, 1, 1)
	label.TextStrokeColor3 = Color3.fromRGB(18, 20, 32)
	label.TextStrokeTransparency = 0.1
	label.Parent = billboard
	if profile.rainbow then
		local gradient = Instance.new("UIGradient")
		local colors = {}
		for i = 0, 6 do
			table.insert(colors, ColorSequenceKeypoint.new(i / 6, Color3.fromHSV(i / 6, 0.78, 1)))
		end
		gradient.Color = ColorSequence.new(colors)
		gradient.Parent = label
	end
end

local function addReadingTimerLabel(character)
	local head = character:FindFirstChild("Head")
	if not head then return nil, nil end
	local billboard = Instance.new("BillboardGui")
	billboard.Name = "CustomerReadingTimerLabel"
	billboard.Adornee = head
	billboard.StudsOffsetWorldSpace = Vector3.new(0, head.Size.Y / 2 + 2.4, 0)
	billboard.Size = UDim2.fromOffset(220, 26)
	billboard.MaxDistance = 55
	billboard.LightInfluence = 0
	billboard.Parent = head

	local label = Instance.new("TextLabel")
	label.Name = "ReadingTimer"
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.GothamBold
	label.TextSize = 16
	label.TextColor3 = Color3.fromRGB(255, 255, 255)
	label.TextStrokeColor3 = Color3.fromRGB(18, 20, 32)
	label.TextStrokeTransparency = 0.1
	label.Parent = billboard
	return billboard, label
end

local function addCustomerBubble(character, name, messages)
	local head = character:FindFirstChild("Head")
	if not head then return end
	local billboard = Instance.new("BillboardGui")
	billboard.Name = name
	billboard.Adornee = head
	billboard.StudsOffsetWorldSpace = Vector3.new(0, head.Size.Y / 2 + 3.2, 0)
	billboard.Size = UDim2.fromOffset(210, 40)
	billboard.AlwaysOnTop = true
	billboard.MaxDistance = 55
	billboard.LightInfluence = 0
	billboard.Parent = head

	local bubble = Instance.new("Frame")
	bubble.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
	bubble.BackgroundTransparency = 0.25
	bubble.Size = UDim2.fromScale(1, 1)
	bubble.Parent = billboard

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = bubble

	local border = Instance.new("UIStroke")
	border.Color = Color3.fromRGB(255, 105, 180)
	border.Thickness = 2
	border.Parent = bubble

	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.GothamMedium
	label.Text = messages[math.random(#messages)]
	label.TextColor3 = Color3.fromRGB(255, 255, 255)
	label.TextSize = 14
	label.Parent = bubble
	task.delay(3, function()
		if billboard.Parent then billboard:Destroy() end
	end)
end

local function addNoSeatBubble(character)
	addCustomerBubble(character, "CustomerNoSeatBubble", noSeatMessages)
end

local function addNoBooksBubble(character)
	addCustomerBubble(character, "CustomerNoBooksBubble", noBooksMessages)
end

local function leaveCheckoutLine(visit)
	local line = visit.checkoutLine
	if not line then return end
	local index = table.find(line.entries, visit)
	if index then table.remove(line.entries, index) end
	visit.checkoutLine = nil
	if #line.entries == 0 then
		checkoutQueues[visit.player] = nil
	end
end

local function joinCheckoutLine(visit, nav, counter)
	local line = checkoutQueues[visit.player]
	if not line then
		local frame, size = counter:GetBoundingBox()
		-- The checkout monitor faces the counter's local +Z side.
		local direction = Vector3.new(-frame.LookVector.X, 0, -frame.LookVector.Z)
		if direction.Magnitude < 0.01 then return false end
		direction = direction.Unit
		local extent = (
			math.abs(direction:Dot(frame.RightVector)) * size.X
			+ math.abs(direction:Dot(frame.LookVector)) * size.Z
		) / 2
		local frontGoal = Vector3.new(frame.Position.X, nav.y, frame.Position.Z)
			+ direction * (extent + 2.25)
		line = { entries = {}, frontGoal = frontGoal, direction = direction }
		checkoutQueues[visit.player] = line
	end

	table.insert(line.entries, visit)
	visit.checkoutLine = line
	while nav.active() and visit.checkoutLine == line do
		local index = table.find(line.entries, visit)
		if not index then return false end
		if visit.checkoutPosition ~= index then
			local previous = index > 1 and line.entries[index - 1]
			if not previous or previous.checkoutPosition == index - 1 then
				local slot = line.frontGoal + line.direction * ((index - 1) * 3)
				local moveDeadline = os.clock() + 30
				local reached = false
				repeat
					reached = nav:walk(nav:floors(), {slot})
					if not reached then task.wait(0.25) end
				until reached or not nav.active() or visit.checkoutLine ~= line
					or os.clock() >= moveDeadline
				if not reached then return false end
				if visit.checkoutLine == line and table.find(line.entries, visit) == index then
					visit.checkoutPosition = index
					if counter.Parent then nav:face(counter:GetPivot().Position) end
				end
			end
		end
		if line.entries[1] == visit and visit.checkoutPosition == 1 then
			return counter.Parent ~= nil
		end
		task.wait(0.1)
	end
	return false
end

local function createCustomer(player, isTutorial, visit)
	local description = getRandomFriendDescription(player)
	if not description then
		description = Instance.new("HumanoidDescription")
	end
	description.HeightScale = 1
	description.WidthScale = 0.75
	description.DepthScale = 0.75
	description.HeadScale = 1
	description.BodyTypeScale = 0
	description.ProportionScale = 0
	local ok, character = pcall(function()
		return Players:CreateHumanoidModelFromDescriptionAsync(description, Enum.HumanoidRigType.R15)
	end)
	if description.Parent == nil then
		description:Destroy()
	end
	if not ok or not character then
		warn("Could not create customer avatar for " .. player.Name .. ":", character)
		return nil
	end
	character.Name = if isTutorial then "TutorialCustomer" else "BookstoreCustomer"
	character:SetAttribute("IsTutorialCustomer", isTutorial)
	character:SetAttribute("CustomerType", visit.profile.name)
	character:SetAttribute("IsRenter", visit.isRenter)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root or not root:IsA("BasePart") then
		warn("Customer avatar for " .. player.Name .. " is missing its humanoid root.")
		character:Destroy()
		return nil
	end
	Navigation.fitBody(character, root)
	local animator = humanoid:FindFirstChildOfClass("Animator")
	if not animator then
		animator = Instance.new("Animator")
		animator.Parent = humanoid
	end
	local walkAnimation = Instance.new("Animation")
	walkAnimation.AnimationId = "rbxassetid://507777826"
	local walkTrack = animator:LoadAnimation(walkAnimation)
	walkAnimation:Destroy()
	walkTrack.Priority = Enum.AnimationPriority.Movement
	walkTrack.Looped = true
	local sitAnimation = Instance.new("Animation")
	sitAnimation.AnimationId = "rbxassetid://2506281703"
	local sitTrack = animator:LoadAnimation(sitAnimation)
	sitAnimation:Destroy()
	sitTrack.Priority = Enum.AnimationPriority.Movement
	sitTrack.Looped = true
	humanoid.Running:Connect(function(speed)
		if speed > 0.1 and not humanoid.SeatPart then
			if not walkTrack.IsPlaying then walkTrack:Play(0.15) end
		elseif walkTrack.IsPlaying then
			walkTrack:Stop(0.15)
		end
	end)
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	addTypeLabel(character, visit.profile)
	humanoid.WalkSpeed = 10
	humanoid.AutoRotate = true
	humanoid.UseJumpPower = true
	humanoid.JumpPower = 0
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, false)
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Climbing, false)
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Seated, false)
	humanoid.Sit = false
	humanoid.Seated:Connect(function(isSeated, seat)
		if isSeated and (not visit.readingSeat or seat ~= visit.readingSeat) then
			humanoid.Sit = false
			humanoid:ChangeState(Enum.HumanoidStateType.Running)
			return
		end
		if isSeated and seat.Name == "ChairSeat" then
			if not sitTrack.IsPlaying then sitTrack:Play(0.15) end
		elseif not isSeated and sitTrack.IsPlaying then
			sitTrack:Stop(0.15)
		end
	end)
	-- Seats start the automatic weld on touch. Keep the body collidable,
	-- but don't let limbs or accessories trigger seats or snag on the world.
	for _, descendant in ipairs(character:GetDescendants()) do
		if descendant:IsA("BasePart") then
			descendant.CanTouch = false
			descendant.CollisionGroup = customerCollisionGroup
			descendant.CanCollide = descendant:FindFirstAncestorOfClass("Accessory") == nil
		end
	end
	return character, humanoid, root
end

local function savePlot(player, plot)
	local saveFunction = ReplicatedStorage:FindFirstChild("SavePlotBuildForShelfEdit")
	if saveFunction and saveFunction:IsA("BindableFunction") then
		task.spawn(function()
			pcall(function()
				saveFunction:Invoke(player, plot)
			end)
		end)
	end
end

local function hasSnappedTable(model, seat, furniture)
	if model.Name == "Wooden Chair" then return true end
	local tableName = if model.Name == "Sitting Cushion" then "Small Table" else nil
	if not tableName then return false end

	for _, candidate in ipairs(furniture:GetChildren()) do
		if not candidate:IsA("Model") or candidate.Name ~= tableName then continue end
		local tableBounds, tableSize = candidate:GetBoundingBox()
		local chairBounds, chairSize = model:GetBoundingBox()
		local chairInTable = tableBounds:PointToObjectSpace(chairBounds.Position)
		local chairRight = tableBounds:VectorToObjectSpace(chairBounds.RightVector)
		local chairLook = tableBounds:VectorToObjectSpace(chairBounds.LookVector)
		local chairHalfWidth = (
			math.abs(chairRight.X) * chairSize.X + math.abs(chairLook.X) * chairSize.Z
		) / 2
		local chairHalfDepth = (
			math.abs(chairRight.Z) * chairSize.X + math.abs(chairLook.Z) * chairSize.Z
		) / 2
		local gapX = math.max(0, math.abs(chairInTable.X) - tableSize.X / 2 - chairHalfWidth)
		local gapZ = math.max(0, math.abs(chairInTable.Z) - tableSize.Z / 2 - chairHalfDepth)
		if Vector2.new(gapX, gapZ).Magnitude <= 2.25 then
			return true
		end
	end
	return false
end

local function reserveSeat(visit, nav, furniture)
	if not visit.isRenter then return nil end
	for _, model in ipairs(furniture:GetChildren()) do
		if model.Name ~= "Wooden Chair" and model.Name ~= "Sitting Cushion" then continue end
		local seat = model:FindFirstChildWhichIsA("Seat", true)
		if not seat or seat.Disabled or seat.Occupant or seatReservations[seat]
			or not hasSnappedTable(model, seat, furniture) then
			continue
		end
		local route = nav:route(nav:floors(), nav:approachGoals(model))
		-- Route searches can yield while a different shopper takes this seat.
		if route and nav.active() and model.Parent == furniture and seat.Parent
			and not seat.Disabled and not seat.Occupant and not seatReservations[seat]
			and hasSnappedTable(model, seat, furniture) then
			visit.seat = seat
			seatReservations[seat] = visit
			visit.seatOccupantConnection = seat:GetPropertyChangedSignal("Occupant"):Connect(function()
				if seatReservations[seat] ~= visit then return end
				local occupant = seat.Occupant
				local customerHumanoid = visit.character and visit.character:FindFirstChildOfClass("Humanoid")
				if occupant and occupant ~= customerHumanoid then
					occupant.Sit = false
					occupant:ChangeState(Enum.HumanoidStateType.Running)
				end
			end)
			return model
		end
	end
	return nil
end

local function releaseSeat(visit)
	if visit.seat then
		if visit.seatOccupantConnection then
			visit.seatOccupantConnection:Disconnect()
			visit.seatOccupantConnection = nil
		end
		seatReservations[visit.seat] = nil
		visit.seat = nil
	end
end

local function holdBook(visit, item)
	local character = visit.character
	if visit.carried then
		BookCarry.detach(visit.carried, character)
		visit.carried:Destroy()
	end
	local tool = BookCarry.makeTool(item.book, "CustomerBook")
	visit.carried = tool
	tool.BookVisual.Transparency = item.transparency
	tool.BookVisual:SetAttribute("CustomerHoldingBook", nil)
	tool.Parent = character
	BookCarry.attach(tool, character)
end

local function readBooks(visit, nav, chair)
	local seat = visit.seat
	local furniture = nav.plot:FindFirstChild("PlacedFurniture")
	if not nav:approach(chair) or not nav.active() or not seat.Parent or seat.Disabled or seat.Occupant
		or not furniture or chair.Parent ~= furniture then
		return false
	end
	if not hasSnappedTable(chair, seat, furniture) then
		return false
	end
	local humanoid, character = nav.humanoid, nav.character
	local facing = nav.root.CFrame.LookVector
	local approach = nav:position()
	visit.readingSeat = seat
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Seated, true)
	seat:Sit(humanoid)
	task.wait(0.3)
	local seated = nav.active() and seat.Occupant == humanoid
	local timerBillboard
	if seated then
		local timerLabel
		timerBillboard, timerLabel = addReadingTimerLabel(character)
		for index, item in ipairs(visit.items) do
			if not nav.active() or seat.Occupant ~= humanoid or not item.acquired then break end
			if index > 1 then holdBook(visit, item) end
			character:SetAttribute("ReadingBookIndex", index)
			local restorePose = BookCarry.readingPose(character, visit.carried, chair.Name)
			local finish = os.clock() + visit.profile.seconds
			visit.readingBookIndex = index
			visit.readingEndsAt = finish
			local lastDisplayedSecond
			while nav.active() and seat.Occupant == humanoid and item.acquired do
				local remaining = finish - os.clock()
				if remaining <= 0 then break end
				local remainingSeconds = math.ceil(remaining)
				if timerLabel and remainingSeconds ~= lastDisplayedSecond then
					timerLabel.Text = string.format(
						"Reading %d/%d - %02d:%02d",
						index,
						#visit.items,
						math.floor(remainingSeconds / 60),
						remainingSeconds % 60
					)
					lastDisplayedSecond = remainingSeconds
				end
				task.wait(math.min(remaining, 0.1))
			end
			restorePose()
		end
		visit.readingBookIndex = nil
		visit.readingEndsAt = nil
		if character.Parent then character:SetAttribute("ReadingBookIndex", nil) end
	end
	if timerBillboard then timerBillboard:Destroy() end
	visit.readingSeat = nil
	if nav.active() then
		nav:dismount(seat, chair, approach, facing)
	end
	return seated
end

local function restoreItem(visit, item)
	local book = item.book
	if reservations[book] ~= visit then return end
	reservations[book] = nil
	local restored = false
	if item.acquired and not item.consumed and not book.Parent and item.shelf.Parent then
		restored = restoreShelfBookFunction:Invoke(
			item.shelf,
			book,
			book:GetAttribute("ShelfBookBoard"),
			book:GetAttribute("ShelfBookCell")
		)
		if not restored then
			warn("No available shelf grid cell for a returned renter book in " .. item.shelf:GetFullName()
				.. "; restoring it to its original position.")
			book.Parent = item.shelf
			book.CFrame = item.shelf:GetPivot() * item.shelfLocalCFrame
			restored = true
		end
	end
	if book.Parent then
		book:SetAttribute("CustomerHoldingBook", nil)
		book.Transparency = item.transparency
		book.CanQuery = item.canQuery
	end
	if restored then visit.shelfNeedsSave = true end
end

local function releaseVisit(visit)
	Checkout.cancel(visit)
	leaveCheckoutLine(visit)
	releaseSeat(visit)
	visit.readingBookIndex = nil
	visit.readingEndsAt = nil
	for _, item in ipairs(visit.items) do
		restoreItem(visit, item)
	end
	if visit.shelfNeedsSave and visit.plot and visit.plot.Parent and visit.player.Parent == Players then
		savePlot(visit.player, visit.plot)
		visit.shelfNeedsSave = nil
	end
	table.clear(visit.items)
	-- Stow purchases before walking out, just as we clear returned books.
	if visit.carried then
		if visit.character.Parent then BookCarry.detach(visit.carried, visit.character) end
		visit.carried:Destroy()
		visit.carried = nil
	end
end

local function available(book, tutorial)
	local source = book:GetAttribute("ShelfBookSource")
	return book:IsA("BasePart") and book:GetAttribute("IsPlacedShelfBook") and not reservations[book]
		and bookPrices[source] and (not tutorial or source == "Newspaper")
end

local function stockedShelves(visit, furniture)
	local shelves = {}
	for _, shelf in ipairs(furniture:GetChildren()) do
		if shelf.Name ~= "Single Wooden Shelf" and shelf.Name ~= "Double Wooden Shelf" then continue end
		for _, book in ipairs(shelf:GetChildren()) do
			if available(book, visit.tutorial) then
				table.insert(shelves, shelf)
				break
			end
		end
	end
	return shelves
end

local function collectBooks(visit, nav, furniture, shelves, count)
	while #shelves > 0 and nav.active() do
		local shelf = table.remove(shelves, math.random(#shelves))
		if not nav:approachShelfFront(shelf) or shelf.Parent ~= furniture or not nav.active() then continue end
		-- Check again after walking. Another customer may have picked these up.
		for _, book in ipairs(shelf:GetChildren()) do
			if not available(book, visit.tutorial) then continue end
			local item = {
				book = book, shelf = shelf, price = bookPrices[book:GetAttribute("ShelfBookSource")],
				transparency = book.Transparency, canQuery = book.CanQuery,
				shelfLocalCFrame = shelf:GetPivot():ToObjectSpace(book.CFrame),
			}
			table.insert(visit.items, item)
			reservations[book] = visit
			book:SetAttribute("CustomerHoldingBook", true)
			if #visit.items == 1 then holdBook(visit, item) end
			item.acquired = true
			if visit.tutorial and #visit.items == 1 then
				visit.player:SetAttribute("TutorialCustomerHasBook", true)
			end
			book.Parent = nil
			book.CanQuery = false
			if #visit.items == count then return end
		end
	end
end

local function returnBooks(visit, nav)
	local lastShelf
	for _, item in ipairs(visit.items) do
		if not nav.active() then return end
		if item.shelf ~= lastShelf then
			if not nav:approachShelfFront(item.shelf) and nav.active() and item.shelf.Parent then
				task.wait(1)
				nav:approachShelfFront(item.shelf)
			end
			lastShelf = item.shelf
		end
		restoreItem(visit, item)
	end
end

local function shop(visit, nav)
	local furniture = nav.plot:FindFirstChild("PlacedFurniture")
	if not furniture then
		if visit.isRenter then
			addNoSeatBubble(visit.character)
		else
			addNoBooksBubble(visit.character)
		end
		return
	end
	local chair
	if visit.isRenter then
		chair = reserveSeat(visit, nav, furniture)
		if not nav.active() then return end
		if not chair then
			addNoSeatBubble(visit.character)
			return
		end
	end

	local counter = furniture:FindFirstChild("Checkout Counter")
	local counterTop = counter and counter:FindFirstChild("CounterTop")
	if not counterTop or not counterTop:IsA("BasePart") then
		warn("Customer cannot shop because " .. nav.plot.Name .. " has no Checkout Counter")
		return
	end

	local shelves = stockedShelves(visit, furniture)
	if #shelves == 0 then
		addNoBooksBubble(visit.character)
		return
	end
	local range = if visit.isRenter then visit.profile.rent else visit.profile.buy
	local count = if visit.tutorial then 1 else math.random(range[1], range[2])
	visit.rentalStatus = "Selecting books"
	collectBooks(visit, nav, furniture, shelves, count)
	if #visit.items == 0 then
		if nav.active() then
			if #stockedShelves(visit, furniture) == 0 then
				addNoBooksBubble(visit.character)
			else
				warn("Customer could not reach available shelf books in " .. nav.plot.Name)
			end
		end
		return
	end
	if not nav.active() then return end
	if visit.isRenter then
		visit.rentalStatus = "Checkout"
	end
	visit.character:SetAttribute("BookCount", #visit.items)
	if not joinCheckoutLine(visit, nav, counter) then
		if nav.active() then warn("Customer could not reach the Checkout Counter queue in " .. nav.plot.Name) end
		return
	end
	if not nav.active() or counter.Parent ~= furniture then return end

	local player = visit.player
	local function validOrder()
		if not nav.active() or furniture.Parent ~= nav.plot or counter.Parent ~= furniture
			or counterTop.Parent ~= counter then return false end
		if chair and (chair.Parent ~= furniture or not visit.seat.Parent
			or visit.seat.Disabled or visit.seat.Occupant) then return false end
		for _, item in ipairs(visit.items) do
			if reservations[item.book] ~= visit or not item.acquired
				or item.shelf.Parent ~= furniture then return false end
		end
		return true
	end
	local total = Checkout.waitForPrint(visit, visit.isRenter, counterTop, validOrder)
	if not total then return end
	if visit.isRenter then
		player:SetAttribute("Yen", player:GetAttribute("Yen") + total)
		Checkout.paid(visit)
		leaveCheckoutLine(visit)
		visit.rentalStatus = "Reading"
		if visit.tutorial then
			player:SetAttribute("TutorialCustomerPaid", true)
			task.spawn(function()
				advanceTutorialStage:Invoke(player, "Completed")
			end)
		end
		nav:stepAway(nav:floors())
		local read = readBooks(visit, nav, chair)
		releaseSeat(visit)
		if not nav.active() then return end
		if not read then
			player:SetAttribute("Yen", math.max(0, player:GetAttribute("Yen") - total))
		end
		visit.rentalStatus = "Returning books"
		returnBooks(visit, nav)
		return
	end

	for _, item in ipairs(visit.items) do
		item.consumed = true
		item.book:Destroy()
	end
	player:SetAttribute("Yen", (tonumber(player:GetAttribute("Yen")) or 0) + total)
	Checkout.paid(visit)
	leaveCheckoutLine(visit)
	savePlot(player, nav.plot)
end

local function runVisit(visit, session, plot)
	local player = visit.player
	visit.plot = plot
	local character, humanoid, root = createCustomer(player, visit.tutorial, visit)
	if not character then
		return
	end
	visit.character = character
	local function active()
		return sessions[player] == session and player.Parent == Players and plot.Parent ~= nil
			and tonumber(plot:GetAttribute("OwnerUserId")) == player.UserId
			and character.Parent == Workspace and humanoid.Health > 0 and root.Parent == character
	end
	if sessions[player] ~= session or not plot.Parent or getOwnedPlot(player) ~= plot then return end
	local nav = Navigation.new(plot, character, humanoid, root, active)
	if not nav then
		warn("Customer navigation is unavailable for " .. plot.Name .. ".")
		return
	end
	if not nav:spawn(visit.tutorial) then
		warn("Customer could not find a clear street spawn point for " .. plot.Name .. ".")
		return
	end

	-- Keep the exit independent of checkout, including interrupted visits.
	local ok, err = pcall(function()
		if nav:useEntrance(true) and active() then shop(visit, nav) end
	end)
	releaseVisit(visit)
	if not ok then warn("Customer shopping failed for " .. player.Name .. ":", err) end
	local retryDelay = 1
	while active() do
		-- The navigation module only reports success after reaching a street.
		local moved, result = pcall(nav.leave, nav)
		if moved and result then
			humanoid:Move(Vector3.zero)
			return
		elseif not moved and retryDelay == 1 then
			warn("Customer exit failed for " .. player.Name .. ":", result)
		end
		task.wait(retryDelay)
		retryDelay = math.min(retryDelay + 1, 5)
	end
end

local function startVisit(player, session, tutorial)
	local plot = getOwnedPlot(player)
	if not plot or not plot.Parent:GetAttribute("Land1Ready") then return end
	if not tutorial and plot:GetAttribute("ShopOpen") ~= true then return end
	local now = os.clock()
	renterVisitSequence += 1
	local spawnTimes = customerSpawnTimes[player] or {}
	customerSpawnTimes[player] = spawnTimes
	while spawnTimes[1] and now - spawnTimes[1] >= customerSpawnWindow do
		table.remove(spawnTimes, 1)
	end
	if #spawnTimes >= maxCustomerSpawnsPerWindow then return end
	table.insert(spawnTimes, now)
	local visit = {
		id = renterVisitSequence,
		player = player, tutorial = tutorial, items = {},
		profile = selectCustomerType(),
		isRenter = selectRenter(player, tutorial),
		rentalStatus = "Preparing",
	}
	session.visits[visit] = true
	task.spawn(function()
		local ok, err = pcall(runVisit, visit, session, plot)
		releaseVisit(visit)
		if visit.character then visit.character:Destroy() end
		session.visits[visit] = nil
		if not ok then warn("Customer visit failed for " .. player.Name .. ":", err) end
	end)
end

local function stopSession(player)
	local session = sessions[player]
	sessions[player] = nil
	if not session then return end
	for visit in pairs(session.visits) do
		releaseVisit(visit)
		if visit.character then visit.character:Destroy() end
	end
end

updateSession = function(player)
	local stage = player:GetAttribute("CleaningTutorialStage")
	local plot = getOwnedPlot(player)
	local isTutorialCustomer = stage == "CustomerCheckout"
	local shopIsOpen = plot ~= nil and plot.Parent:GetAttribute("Land1Ready") == true
		and plot:GetAttribute("ShopOpen") == true
	if not isTutorialCustomer and not shopIsOpen then
		return
	end
	if sessions[player] or player.Parent ~= Players then return end
	local session = { visits = {} }
	sessions[player] = session
	task.spawn(function()
		while sessions[player] == session do
			local tutorial = player:GetAttribute("CleaningTutorialStage") == "CustomerCheckout"
			local currentPlot = getOwnedPlot(player)
			local currentShopIsOpen = currentPlot ~= nil
				and currentPlot.Parent:GetAttribute("Land1Ready") == true
				and currentPlot:GetAttribute("ShopOpen") == true
			if tutorial and not next(session.visits) then
				startVisit(player, session, tutorial)
			elseif not tutorial and currentShopIsOpen then
				startVisit(player, session, false)
			end
			-- Each visit runs independently of this clock, including the exit.
			task.wait(spawnInterval)
		end
	end)
end

local function trackPlayer(player)
	player:GetAttributeChangedSignal("CleaningTutorialStage"):Connect(function()
		updateSession(player)
	end)
	player:GetAttributeChangedSignal("ClaimedPlot"):Connect(function()
		applyShopStatus(player)
	end)
	task.spawn(function()
		local loaded = loadShopStatus(player)
		if loaded then
			applyShopStatus(player)
		end
	end)
	task.defer(updateSession, player)
end

Players.PlayerAdded:Connect(trackPlayer)
Players.PlayerRemoving:Connect(function(player)
	stopSession(player)
	local plot = getOwnedPlot(player)
	if plot then
		plot:SetAttribute("ShopOpen", false)
	end
	shopStatusByPlayer[player] = nil
	shopStatusReady[player] = nil
	shopStatusLoading[player] = nil
	shopStatusSaving[player] = nil
	shopStatusResetting[player] = nil
	shopStatusLoadErrors[player] = nil
	friendLists[player] = nil
	local descriptions = friendDescriptions[player]
	if descriptions then
		for _, description in pairs(descriptions) do
			description:Destroy()
		end
	end
	friendDescriptions[player] = nil
end)

for _, player in ipairs(Players:GetPlayers()) do
	trackPlayer(player)
end
