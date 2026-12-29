local Accommodation = require(script.Parent:WaitForChild("Accommodation"))
local Navigation = require(script.Parent:WaitForChild("CustomerNavigation"))
local TableBooks = require(script.Parent:WaitForChild("TableBooks"))
local RentalPayments = require(script.Parent:WaitForChild("RentalPayments"))
local BookCarry = require(script.Parent:WaitForChild("BookCarry"))
local Checkout = require(script.Parent:WaitForChild("CustomerCheckout"))
local Cashier = require(script.Parent:WaitForChild("Cashier"))
local Assistant = require(script.Parent:WaitForChild("Assistant"))
local seatReservations = {}
local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local PhysicsService = game:GetService("PhysicsService")
local Workspace = game:GetService("Workspace")
local shopStatusStore = DataStoreService:GetDataStore("Land1PlayerShopStatus_v1")

local customerCollisionGroup = "BookstoreCustomers"
local playerCollisionGroup = "BookstorePlayers"
local reservedSeatCollisionGroup = "BookstoreReservedSeats"
for _, groupName in ipairs({customerCollisionGroup, playerCollisionGroup, reservedSeatCollisionGroup,
	Navigation.groundGroup, Navigation.routeGroup}) do
	if not PhysicsService:IsCollisionGroupRegistered(groupName) then
		PhysicsService:RegisterCollisionGroup(groupName)
	end
end
PhysicsService:CollisionGroupSetCollidable(customerCollisionGroup, customerCollisionGroup, false)
-- Only supporting surfaces should exert forces on walking customers.
PhysicsService:CollisionGroupSetCollidable(customerCollisionGroup, "Default", false)
PhysicsService:CollisionGroupSetCollidable(customerCollisionGroup, Navigation.groundGroup, true)
PhysicsService:CollisionGroupSetCollidable(Navigation.routeGroup, customerCollisionGroup, false)
PhysicsService:CollisionGroupSetCollidable(Navigation.routeGroup, playerCollisionGroup, false)
PhysicsService:CollisionGroupSetCollidable(playerCollisionGroup, playerCollisionGroup, true)
PhysicsService:CollisionGroupSetCollidable(playerCollisionGroup, "Default", true)
PhysicsService:CollisionGroupSetCollidable(customerCollisionGroup, playerCollisionGroup, false)
PhysicsService:CollisionGroupSetCollidable(reservedSeatCollisionGroup, customerCollisionGroup, false)
PhysicsService:CollisionGroupSetCollidable(reservedSeatCollisionGroup, playerCollisionGroup, false)
PhysicsService:CollisionGroupSetCollidable(reservedSeatCollisionGroup, "Default", true)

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
local emptyShopRefund = Instance.new("RemoteEvent")
emptyShopRefund.Name = "EmptyShopRefund"
emptyShopRefund.Parent = ReplicatedStorage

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
local spawnInterval = 3
local extraPurchaseChance = 25
local assistantPatience = 6
local tutorialInterval = 12
local emptyShopDelay = 12
local customerExitTimeout = 50
local sessions = {}
local reservations = {}
local CheckoutLine = require(script.Parent:WaitForChild("CheckoutLine"))
local crowdedMessages = {
	"It's too crowded in here!",
	"This shop is packed!",
	"There are too many people!",
	"There's no room inside!",
	"It's a bit too crowded for me.",
	"I'll come back later.",
	"Too busy! Maybe next time.",
	"I can barely move in there!",
	"Looks like the shop is full.",
	"I'll visit when it's less crowded.",
	"Wow, it's busy today!",
	"There's barely any space left!",
}
local visitMixes = setmetatable({}, { __mode = "k" })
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
	{ name = "Student", categories = {"Study Guides & Textbooks", "Manga", "Light Novels"} },
	{ name = "Office Worker", categories = {"Newspapers", "Magazines", "Business & Self-Help"} },
	{ name = "Casual Reader", categories = {"Magazines", "Pocket Paperbacks", "Novels / Fiction"} },
	{ name = "Bookworm", categories = {"Novels / Fiction", "Historical Fiction", "Classical Literature"} },
	{ name = "Manga Fan", categories = {"Manga", "Light Novels"} },
	{ name = "Anime Fan", categories = {"Manga", "Light Novels", "Magazines"} },
	{ name = "Child", categories = {"Children's Books & Picture Books", "Illustrated Encyclopedias"} },
	{ name = "Parent", categories = {"Children's Books & Picture Books", "Practical / How-To Books"} },
	{ name = "Elderly Reader", categories = {"Newspapers", "Historical Fiction", "Classical Literature", "History & Humanities"} },
	{ name = "Teacher", categories = {"Study Guides & Textbooks", "Illustrated Encyclopedias", "History & Humanities"} },
	{ name = "University Student", categories = {"Study Guides & Textbooks", "Science & Technology", "History & Humanities"} },
	{ name = "Businessperson", categories = {"Newspapers", "Business & Self-Help"} },
	{ name = "Hobbyist", categories = {"Practical / How-To Books", "Magazines"} },
	{ name = "Artist", categories = {"Art & Photography", "Magazines"} },
	{ name = "Photographer", categories = {"Art & Photography", "Magazines"} },
	{ name = "Researcher", categories = {"Illustrated Encyclopedias", "Science & Technology", "History & Humanities"} },
	{ name = "Tourist", categories = {"Magazines", "Pocket Paperbacks", "History & Humanities"} },
	{ name = "Technology Enthusiast", categories = {"Science & Technology", "Practical / How-To Books"} },
	{ name = "History Enthusiast", categories = {"Historical Fiction", "History & Humanities", "Classical Literature"} },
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

-- Keep the existing order sizes and reading times independent of customer interests.
local function visitDetails(isRenter, tutorial)
	local roll = math.random(1, 100)
	if roll <= 40 then return 1, 120 end
	local seconds = if roll <= 75 then 90 elseif roll <= 90 then 60 else 30
	if tutorial then return 1, seconds end
	if roll <= 75 then return math.random(1, 2), seconds end
	if isRenter then return 2, seconds end
	if roll <= 90 then return math.random(2, 5), seconds end
	return math.random(3, 6), seconds
end

-- Draw from the entire day's remaining visits, independently for each shop.
local function selectVisitType(player, tutorial)
	if tutorial then return "Renter", false end
	local day = Lighting:GetAttribute("DayNightDayIndex")
	local mix = visitMixes[player]
	if not mix or mix.day ~= day or mix.remaining == 0 then
		local rate = Lighting:GetAttribute("GameHoursPerSecond") or 1 / 60
		local total = math.max(1, math.round(24 / (rate * spawnInterval)))
		mix = {
			day = day, remaining = total,
			renters = math.round(total * 0.5),
			browsers = math.round(total * 0.1),
			concerns = math.round(total * 0.4),
		}
		visitMixes[player] = mix
	end
	local draw = math.random(mix.remaining)
	mix.remaining -= 1
	if draw <= mix.browsers then
		mix.browsers -= 1
		return "Browser", false
	end
	local role = "Buyer"
	if draw <= mix.browsers + mix.renters then
		mix.renters -= 1
		role = "Renter"
	end
	-- The current customer is one of the remaining non-browsers.
	local concern = math.random(mix.remaining + 1 - mix.browsers) <= mix.concerns
	if concern then mix.concerns -= 1 end
	return role, concern
end

local bookPrices = Checkout.BookPrices.BySource
local bookNames = Checkout.BookPrices.TitleBySource
local bookCategories = Checkout.BookPrices.CategoryBySource

-- The tutorial requires the starter newspaper, even if other titles are stocked.
local tutorialTypes = {}
for _, profile in ipairs(customerTypes) do
	if table.find(profile.categories, bookCategories.Newspaper) then
		table.insert(tutorialTypes, profile)
	end
end

local categoryGroups = {
	Periodicals = {"Newspapers", "Magazines"},
	AgeSpecific = {"Children's Books & Picture Books", "Illustrated Encyclopedias",
		"Study Guides & Textbooks", "Pocket Paperbacks"},
	Fiction = {"Manga", "Novels / Fiction", "Light Novels", "Historical Fiction", "Classical Literature"},
	NonFiction = {"Practical / How-To Books", "Business & Self-Help", "History & Humanities",
		"Science & Technology", "Art & Photography"},
}
local groupByInterest, profilesByGroup = {}, {}
for group, interests in pairs(categoryGroups) do
	profilesByGroup[group] = {}
	for _, interest in ipairs(interests) do
		groupByInterest[interest] = group
	end
end
-- The first interest determines the unlock and counts the visit toward one group only.
for _, profile in ipairs(customerTypes) do
	table.insert(profilesByGroup[groupByInterest[profile.categories[1]]], profile)
end

local dailyMix = setmetatable({}, {__mode = "k"})
local function selectCustomerType(player, tutorial)
	if tutorial then return tutorialTypes[math.random(#tutorialTypes)] end
	local day = Lighting:GetAttribute("DayNightDayIndex")
	local mix = dailyMix[player]
	if not mix or mix.day ~= day or #mix.remaining == 0 then
		mix = {day = day, remaining = {"Periodicals", "AgeSpecific", "Fiction", "NonFiction"}}
		dailyMix[player] = mix
	end
	-- Draw without replacement so category counts differ by at most one.
	local group = table.remove(mix.remaining, math.random(#mix.remaining))
	local choices = profilesByGroup[group]
	return choices[math.random(#choices)]
end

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
local stopSession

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

local function tutorialNeedsClosedShop(player)
	local stage = player:GetAttribute("CleaningTutorialStage")
	return not stage or stage == "NotStarted" or stage == "Cleaning"
		or stage == "Cleanup1" or stage == "Cleanup2" or stage == "Cleanup3" or stage == "BuildMode"
end

local function applyShopStatus(player)
	if not shopStatusReady[player] then return end
	local plot = getOwnedPlot(player)
	if plot then
		plot:SetAttribute("ShopOpen", not tutorialNeedsClosedShop(player) and shopStatusByPlayer[player])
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
				rentPriceTotal += bookPrices[source].Rental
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
				+ math.max(0, #visit.items - visit.readingBookIndex) * visit.secondsPerBook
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
	if action ~= "Status" and action ~= "SetOpen" and action ~= "EmptyShop" then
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
	if tutorialNeedsClosedShop(player) then
		savedStatus = false
		if action == "SetOpen" and shouldOpen then
			return false, "Finish the building tutorial before opening the shop."
		end
	end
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
	if action == "EmptyShop" then
		local kickedCount = 0
		local session = sessions[player]
		if session then
			for visit in pairs(session.visits) do
				if not visit.released then
					kickedCount += 1
				end
			end
		end
		stopSession(player, false, true)
		if savedStatus then
			updateSession(player, emptyShopDelay)
		end
		return true, kickedCount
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
		plot:SetAttribute("ShopOpen", not tutorialNeedsClosedShop(player))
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
	billboard.Size = UDim2.fromOffset(250, 26)
	billboard.Enabled = false
	billboard:AddTag("NearbyNpcLabel")
	billboard.LightInfluence = 0
	billboard.Parent = head

	local label = Instance.new("TextLabel")
	label.Name = "CustomerType"
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.GothamBold
	label.TextSize = 17
	label.Text = profile.name
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeColor3 = Color3.fromRGB(18, 20, 32)
	label.TextStrokeTransparency = 0.1
	label.Parent = billboard
end

local function addCustomerBubble(character, name, messages)
	local head = character:FindFirstChild("Head")
	if not head then return end
	local previous = head:FindFirstChild(name)
	if previous then previous:Destroy() end
	local staff = character:GetAttribute("StaffRole") ~= nil
	local billboard = Instance.new("BillboardGui")
	billboard.Name = name
	billboard.Adornee = head
	billboard.StudsOffsetWorldSpace = Vector3.new(0, head.Size.Y / 2 + (if staff then 4.4 else 3.2), 0)
	billboard.Size = if staff or name == "BookRequest" then UDim2.fromOffset(250, 54) else UDim2.fromOffset(210, 40)
	billboard.AlwaysOnTop = true
	billboard.Enabled = false
	billboard:AddTag("NearbyNpcLabel")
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
	border.Color = if staff then Color3.fromRGB(176, 122, 233) else Color3.fromRGB(255, 105, 180)
	border.Thickness = 2
	border.Parent = bubble

	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.GothamMedium
	label.Text = messages[math.random(#messages)]
	label.TextWrapped = true
	label.TextColor3 = Color3.fromRGB(255, 255, 255)
	label.TextSize = 14
	label.Parent = bubble
	task.delay(3, function()
		if billboard.Parent then billboard:Destroy() end
	end)
end

local function addNoSeatBubble(character, reason)
	addCustomerBubble(character, "CustomerNoSeatBubble", if reason then {reason} else noSeatMessages)
end

local function addNoBooksBubble(character)
	addCustomerBubble(character, "CustomerNoBooksBubble", noBooksMessages)
end

local function crowded(visit)
	addCustomerBubble(visit.character, "CustomerCrowdedBubble", crowdedMessages)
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
	character:SetAttribute("VisitType", visit.visitType)
	character:SetAttribute("HasConcern", visit.hasConcern)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root or not root:IsA("BasePart") then
		warn("Customer avatar for " .. player.Name .. " is missing its humanoid root.")
		character:Destroy()
		return nil
	end
	Navigation.fitBody(character, root)
	local animator = Navigation.bindWalk(humanoid)
	local sitAnimation = Instance.new("Animation")
	sitAnimation.AnimationId = "rbxassetid://2506281703"
	local sitTrack = animator:LoadAnimation(sitAnimation)
	sitAnimation:Destroy()
	sitTrack.Priority = Enum.AnimationPriority.Movement
	sitTrack.Looped = true
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	addTypeLabel(character, visit.profile)
	humanoid.WalkSpeed = 10
	humanoid.AutoRotate = false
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
	-- Include carried books and accessories added after the rig is built.
	character.DescendantAdded:Connect(function(part)
		if part:IsA("BasePart") then
			part.CollisionGroup = customerCollisionGroup
			part.CanTouch = false
			part.CanCollide = false
		end
	end)
	-- Seats start the automatic weld on touch. Keep the body collidable,
	-- but don't let limbs or accessories trigger seats or snag on the world.
	for _, descendant in ipairs(character:GetDescendants()) do
		if descendant:IsA("BasePart") then
			descendant.CanTouch = false
			descendant.CollisionGroup = customerCollisionGroup
			descendant.CanCollide = descendant.Parent == character
				and (descendant == root or descendant.Name == "Torso" or descendant.Name == "UpperTorso"
					or descendant.Name == "LowerTorso" or descendant.Name == "Head")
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

local findSeatTable = Navigation.seatTable

local function reserveSeat(visit, furniture)
	if not visit.isRenter then return nil end
	local availableSeats = {}
	local hasSeat, hasPair, needsCleanup = false, false, false
	for _, model in ipairs(furniture:GetChildren()) do
		if model.Name ~= "Wooden Chair" and model.Name ~= "Sitting Cushion" then continue end
		local seat = model:FindFirstChildWhichIsA("Seat", true)
		if not seat then continue end
		hasSeat = true
		local matchedTable = findSeatTable(model, furniture)
		if not matchedTable then continue end
		hasPair = true
		if seat.Disabled or seat.Occupant or seatReservations[seat] then continue end
		if TableBooks.hasBooksAtSeat(matchedTable, seat) then
			needsCleanup = true
		else
			table.insert(availableSeats, {Model = model, Seat = seat, Table = matchedTable})
		end
	end

	local function reserve(model, seat)
		visit.seat = seat
		seatReservations[seat] = visit
		visit.seatCollisionGroup = seat.CollisionGroup
		seat.CollisionGroup = reservedSeatCollisionGroup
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

	-- The trip to the seat starts at checkout, not at the shop entrance.
	-- Selection and reservation do not yield, so two visits cannot claim it.
	if #availableSeats > 0 then
		local candidate = availableSeats[math.random(1, #availableSeats)]
		visit.readingTable = candidate.Table
		return reserve(candidate.Model, candidate.Seat)
	end
	if needsCleanup then return nil, "Please clear the books from the table.", true end
	if hasSeat and not hasPair then return nil, "I need a seat with a table.", false end
	return nil, nil, hasPair
end

local function releaseSeat(visit)
	if visit.seat then
		if visit.seatOccupantConnection then
			visit.seatOccupantConnection:Disconnect()
			visit.seatOccupantConnection = nil
		end
		seatReservations[visit.seat] = nil
		if visit.seat.Parent and visit.seatCollisionGroup then
			visit.seat.CollisionGroup = visit.seatCollisionGroup
		end
		visit.seatCollisionGroup = nil
		visit.seat = nil
	end
end

local function holdBook(visit, item, handedTool)
	local character = visit.character
	if visit.carried then
		BookCarry.detach(visit.carried, character)
		visit.carried:Destroy()
	end
	local tool = handedTool or BookCarry.makeTool(item.book, "CustomerBook")
	visit.carried = tool
	tool.BookVisual.Transparency = item.transparency
	tool.BookVisual:SetAttribute("CustomerHoldingBook", nil)
	tool.Parent = character
	BookCarry.attach(tool, character)
end

local damageStartsAt = 5
local damageChance = 0.20

-- Count completed rentals even when the reader normally reshelves the stack.
local function recordRentalWear(visit)
	for _, item in ipairs(visit.items) do
		local book = item.book
		if reservations[book] == visit and item.acquired and not book.Parent then
			local rentals = (book:GetAttribute("RentalCount") or 0) + 1
			book:SetAttribute("RentalCount", rentals)
			if rentals >= damageStartsAt and math.random() < damageChance then
				TableBooks.markDamaged(book)
			end
		end
	end
end

local function leaveRentalStack(visit)
	local model, base = visit.readingTable, visit.readingStackFrame
	if visit.leftBooksOnTable or not model or not base or not visit.plot
		or not model:IsDescendantOf(visit.plot) then return end
	if not model:FindFirstChild("TableTop") then return end
	local height = 0
	for _, rental in ipairs(visit.items) do
		local book = rental.book
		if reservations[book] == visit and rental.acquired and not book.Parent then
			book.Transparency = rental.transparency
			TableBooks.place(model, book, book:GetAttribute("ShelfBookSource"), base, height)
			height += book.Size.Z
			reservations[book] = nil
			visit.shelfNeedsSave = true
			visit.leftBooksOnTable = true
		end
	end
end

local function readBooks(visit, nav, chair)
	local seat = visit.seat
	local furniture = nav.plot:FindFirstChild("PlacedFurniture")
	local matchedTable = furniture and findSeatTable(chair, furniture)
	if not matchedTable or matchedTable ~= visit.readingTable or TableBooks.hasBooksAtSeat(matchedTable, seat)
		or not nav:approach(chair, matchedTable, seat) or not nav.active()
		or not seat.Parent or seat.Disabled or seat.Occupant or chair.Parent ~= furniture then
		return false
	end
	if seatReservations[seat] ~= visit or not seat:IsDescendantOf(chair)
		or findSeatTable(chair, furniture) ~= matchedTable or TableBooks.hasBooksAtSeat(matchedTable, seat) then
		return false
	end
	local humanoid, character = nav.humanoid, nav.character
	local facing = nav.root.CFrame.LookVector
	local approach = nav:position()
	visit.readingSeat = seat
	if not nav:enterSeat(seat) then
		visit.readingSeat = nil
		return false
	end
	-- Remember the place setting until the last book is physically returned.
	-- The seat itself is released as soon as the reader stands up.
	local top = matchedTable:FindFirstChild("TableTop")
	if top then
		local base = TableBooks.stackFrame(top, top.CFrame:PointToObjectSpace(seat.Position))
		visit.pendingStackFrame = base
		if seat.Occupant == humanoid then visit.readingStackFrame = base end
	end
	local function stillSeated()
		return nav.active() and seat.Occupant == humanoid and findSeatTable(chair, furniture) == matchedTable
	end
	-- Allow the seat weld to settle and retry once if the seat is still empty.
	for attempt = 1, 2 do
		local deadline = os.clock() + 0.75
		repeat
			task.wait(0.05)
		until seat.Occupant or not nav.active() or not seat.Parent or os.clock() >= deadline
		if attempt == 2 or seat.Occupant or not nav.active() or not seat:IsDescendantOf(chair)
			or seatReservations[seat] ~= visit or findSeatTable(chair, furniture) ~= matchedTable
			or TableBooks.hasBooksAtSeat(matchedTable, seat) then break end
		if not nav:enterSeat(seat) then break end
	end
	local seated = stillSeated()
	if seated then
		visit.readingStackFrame = visit.pendingStackFrame
		for index, item in ipairs(visit.items) do
			if not stillSeated() or not item.acquired then break end
			if index > 1 then holdBook(visit, item) end
			character:SetAttribute("ReadingBookIndex", index)
			local restorePose = BookCarry.readingPose(character, visit.carried, chair.Name)
			local finish = os.clock() + visit.secondsPerBook
			visit.readingBookIndex = index
			visit.readingEndsAt = finish
			while stillSeated() and item.acquired do
				local remaining = finish - os.clock()
				if remaining <= 0 then break end
				task.wait(math.min(remaining, 0.1))
			end
			if index == #visit.items and os.clock() >= finish then
				recordRentalWear(visit)
				RentalPayments.finish(visit)
			end
			restorePose()
			if index == #visit.items and os.clock() >= finish and stillSeated()
				and visit.readingStackFrame and matchedTable:FindFirstChild("TableTop")
				and (visit.items[1].givenTool or math.random(1, 100) <= 80) then
				leaveRentalStack(visit)
				BookCarry.detach(visit.carried, character)
				visit.carried:Destroy()
				visit.carried = nil
			end
		end
		visit.readingBookIndex = nil
		visit.readingEndsAt = nil
		if character.Parent then character:SetAttribute("ReadingBookIndex", nil) end
	end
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
	if item.givenTool then
		if not item.consumed then
			local backpack = visit.player:FindFirstChildOfClass("Backpack")
			if backpack then
				local tool = BookCarry.makeTool(book, item.givenTool)
				tool:SetAttribute("BookSourcePart", book:GetAttribute("ShelfBookSource"))
				tool.Parent = backpack
			end
			book:Destroy()
		end
		return
	end
	local restored = false
	if item.acquired and not item.consumed and not book.Parent and item.shelf.Parent then
		local restoreOk, restoreResult = pcall(function()
			return restoreShelfBookFunction:Invoke(
				item.shelf,
				book,
				book:GetAttribute("ShelfBookBoard"),
				book:GetAttribute("ShelfBookCell")
			)
		end)
		if restoreOk then
			restored = restoreResult == true
		else
			warn("Shelf restoration failed for renter " .. visit.player.Name .. ":", restoreResult)
		end
		if not restored then
			if restoreOk then
				warn("No available shelf grid cell for a returned renter book in " .. item.shelf:GetFullName()
					.. "; restoring it to its original position.")
			else
				warn("Using the original shelf position for a returned renter book in " .. item.shelf:GetFullName())
			end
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

local function releaseRequest(visit)
	local book = visit.requestedBook
	if book and reservations[book] == visit then
		reservations[book] = nil
		book:SetAttribute("ReplacementReserved", nil)
	end
	visit.requestedBook = nil
end

local function releaseVisit(visit)
	if visit.released then
		return
	end
	visit.released = true
	if visit.givePrompt then visit.givePrompt:Destroy() end
	Accommodation.clear(visit)
	releaseRequest(visit)
	if visit.player.Parent ~= Players then RentalPayments.refundUnfinished(visit.player) end
	RentalPayments.finish(visit)
	if visit.player.Parent ~= Players and visit.readingStackFrame then
		leaveRentalStack(visit)
	end
	Checkout.cancel(visit)
	CheckoutLine.leave(visit)
	releaseSeat(visit)
	visit.readingBookIndex = nil
	visit.readingEndsAt = nil
	for _, item in ipairs(visit.items) do
		restoreItem(visit, item)
	end
	if visit.shelfNeedsSave and not visit.finalPlotSave and visit.plot and visit.plot.Parent and visit.player.Parent == Players then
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

-- Browsers can miss damage until checkout. Staff only offer clean copies.
local function available(book, browsing)
	local source = book:GetAttribute("ShelfBookSource")
	return book:IsA("BasePart") and book:GetAttribute("IsPlacedShelfBook") and not reservations[book]
		and not book:GetAttribute("CustomerHoldingBook")
		and (browsing or not book:GetAttribute("Damaged")) and bookPrices[source] ~= nil
end

local function wantsBook(visit, book)
	local source = book:GetAttribute("ShelfBookSource")
	if visit.tutorial then return source == "Newspaper" end
	return table.find(visit.profile.categories, bookCategories[source]) ~= nil
end

local function stockedShelves(visit, furniture)
	local shelves = {}
	local hasStock = false
	for _, shelf in ipairs(furniture:GetChildren()) do
		if shelf.Name ~= "Single Wooden Shelf" and shelf.Name ~= "Double Wooden Shelf" then continue end
		for _, book in ipairs(shelf:GetChildren()) do
			if not available(book, true) then continue end
			hasStock = true
			if wantsBook(visit, book) then
				table.insert(shelves, shelf)
				break
			end
		end
	end
	if #shelves == 0 and #visit.items == 0 then
		if hasStock and not visit.tutorial then
			addCustomerBubble(visit.character, "CustomerNoBooksBubble", {"I'll browse again another time."})
		else
			addNoBooksBubble(visit.character)
		end
	end
	return shelves
end

local function browse(visit, nav, furniture)
	local shelves = {}
	for _, shelf in ipairs(furniture:GetChildren()) do
		if shelf.Name == "Single Wooden Shelf" or shelf.Name == "Double Wooden Shelf" then
			table.insert(shelves, shelf)
		end
	end
	-- Draw a different route per visit. Only successful stops count.
	local goal = if visit.visitType == "Browser" then #shelves else math.random(2, 4)
	local stops = 0
	local last
	for i = #shelves, 1, -1 do
		if not nav.active() then return end
		local index = math.random(i)
		local shelf = shelves[index]
		shelves[index] = shelves[i]
		if shelf.Parent == furniture and nav:approachShelfFront(shelf) then
			visit.assistant = Assistant.welcome(nav, addCustomerBubble)
			local pivot = shelf:GetPivot()
			task.wait(1.5)
			if shelf.Parent == furniture and shelf:GetPivot() == pivot then
				stops += 1
				last = shelf
				if stops >= goal then return shelf end
			else
				last = nil
			end
		end
	end
	return last
end

local function askAtCounter(visit, nav, furniture, source, title, failedGuide)
	visit.assistant = nil
	local valid = CheckoutLine.approachForHelp(visit, nav, furniture)
	if not valid then return "soldOut" end
	visit.rentalStatus = "Waiting for help"
	local question = Assistant.availabilityQuestion(nav, title)
	local deadline = os.clock() + 15
	local prompt = Accommodation.prompt(visit.player, title)
	prompt.Name = "GiveRequestedBook"
	visit.givePrompt = prompt

	local function findCopy()
		for _, shelf in ipairs(furniture:GetChildren()) do
			if shelf.Name ~= "Single Wooden Shelf" and shelf.Name ~= "Double Wooden Shelf" then continue end
			for _, copy in ipairs(shelf:GetChildren()) do
				if available(copy) and copy:GetAttribute("ShelfBookSource") == source then return copy end
			end
		end
	end

	local function refreshAction()
		local stocked = Accommodation.findTool(visit.player, source) or findCopy()
		prompt.ActionText = if stocked then "Assist" else "Sorry, No Stock"
	end

	local function updateTarget()
		if Accommodation.findTool(visit.player, source) then
			releaseRequest(visit)
			Accommodation.point(visit, nav.root, title)
			prompt.ActionText = "Assist"
			prompt.Enabled = true
			return
		end
		local book = visit.requestedBook
		if book and book.Parent and book.Parent.Parent == furniture
			and book:GetAttribute("ShelfBookSource") == source and book:GetAttribute("IsPlacedShelfBook") then
			return
		end
		releaseRequest(visit)
		local copy = findCopy()
		if copy then
			visit.requestedBook = copy
			reservations[copy] = visit
			prompt.Enabled = false
			Accommodation.point(visit, copy, title)
		else
			Accommodation.clear(visit)
			prompt.ActionText = "Sorry, No Stock"
			prompt.Enabled = true
		end
	end

	prompt.Triggered:Connect(function(player)
		if player ~= visit.player or not valid() or visit.givePrompt ~= prompt
			or #visit.items > 0 or os.clock() >= deadline then return end
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not root or (root.Position - nav.root.Position).Magnitude > 8 then return end
		if player:FindFirstChild("AccommodationTarget") ~= visit.direction then return end
		if not prompt.Enabled then return end
		local tool = Accommodation.findTool(player, source)
		if prompt.ActionText == "Sorry, No Stock" then
			if tool or findCopy() then
				prompt.ActionText = "Assist"
				return
			end
			prompt.Enabled = false
			deadline = os.clock()
			addCustomerBubble(visit.character, "BookRequest", {"Thanks, I'll try again another time."})
			return
		end
		if not tool then
			if not visit.direction then deadline = os.clock() + 90 end
			updateTarget()
			return
		end
		local assets = ReplicatedStorage:FindFirstChild("ShelfBookAssets")
		local asset = assets and assets:FindFirstChild(source)
		if not asset then return end
		local book = asset:Clone()
		book:SetAttribute("RentalCount", tool:GetAttribute("RentalCount"))
		book:SetAttribute("ShelfBookSource", source)
		local item = {book = book, prices = bookPrices[source], acquired = true,
			givenTool = tool.Name, transparency = book.Transparency}
		prompt.Enabled = false
		Accommodation.clear(visit)
		reservations[book] = visit
		table.insert(visit.items, item)
		if tool.Parent == character then BookCarry.detach(tool, character) end
		tool:Destroy()
		holdBook(visit, item)
		visit.character:SetAttribute("CustomerSatisfaction", "Happy")
		addCustomerBubble(visit.character, "BookRequest", {"That's the one! Thank you!"})
	end)
	refreshAction()
	local nextRefresh = os.clock() + 0.5
	prompt.Parent = nav.root
	addCustomerBubble(visit.character, "BookRequest", {question})
	local guide
	while valid() and #visit.items == 0 and os.clock() < deadline do
		if visit.direction then
			updateTarget()
		else
			if os.clock() >= nextRefresh then
				refreshAction()
				nextRefresh = os.clock() + 0.5
			end
			prompt.Enabled = not visit.player:FindFirstChild("AccommodationTarget")
			guide = Assistant.nearest(nav, failedGuide)
			if guide then break end
		end
		task.wait(0.1)
	end
	Accommodation.clear(visit)
	releaseRequest(visit)
	visit.givePrompt = nil
	prompt:Destroy()
	CheckoutLine.leave(visit)
	if guide then return guide end
	return if #visit.items > 0 then "given" else "soldOut"
end

local function takeShelfCopy(visit, shelf, book)
	local item = {
		book = book, shelf = shelf, prices = bookPrices[book:GetAttribute("ShelfBookSource")],
		transparency = book.Transparency, canQuery = book.CanQuery, acquired = true,
		shelfLocalCFrame = shelf:GetPivot():ToObjectSpace(book.CFrame),
	}
	reservations[book] = visit
	book:SetAttribute("CustomerHoldingBook", true)
	book.Parent = nil
	book.CanQuery = false
	return item
end

local function askAssistant(visit, nav, furniture)
	if not visit.hasConcern then return end
	local guide = Assistant.nearest(nav)
	-- Only published titles can be requested.
	local interests = visit.profile.categories
	local choices = {}
	for source, category in pairs(bookCategories) do
		if bookNames[source] and table.find(interests, category) then table.insert(choices, source) end
	end
	if #choices == 0 then return end
	-- Prefer titles the store can actually supply, even on a different shelf.
	local stocked = {}
	for _, shelf in ipairs(furniture:GetChildren()) do
		if shelf.Name ~= "Single Wooden Shelf" and shelf.Name ~= "Double Wooden Shelf" then continue end
		for _, book in ipairs(shelf:GetChildren()) do
			if available(book) and wantsBook(visit, book) then
				local key = book:GetAttribute("ShelfBookSource")
				if table.find(choices, key) and not table.find(stocked, key) then table.insert(stocked, key) end
			end
		end
	end
	if #stocked > 0 then choices = stocked end
	local source = choices[math.random(#choices)]
	-- Ask for the chosen title even when a copy is on the current shelf.
	local title = bookNames[source]
	local function findBook()
		for _, shelf in ipairs(furniture:GetChildren()) do
			if shelf.Name ~= "Single Wooden Shelf" and shelf.Name ~= "Double Wooden Shelf" then continue end
			for _, book in ipairs(shelf:GetChildren()) do
				if available(book) and book:GetAttribute("ShelfBookSource") == source then
					visit.requestedBook = book
					book:SetAttribute("ReplacementReserved", true)
					reservations[book] = visit
					return book
				end
			end
		end
	end
	local function handoff(worker, book, shelf)
		local item
		local tool = BookCarry.handoff(worker, nav, book, function()
			if visit.released or reservations[book] ~= visit or book.Parent ~= shelf
				or shelf.Parent ~= furniture or book:GetAttribute("Damaged") then return false end
			-- From this point normal checkout and interrupted-visit cleanup own the copy.
			book:SetAttribute("ReplacementReserved", nil)
			item = takeShelfCopy(visit, shelf, book)
			table.insert(visit.items, item)
			visit.requestedBook = nil
			return true
		end)
		if item and nav.active() and not visit.released then
			holdBook(visit, item, tool)
		else
			tool:Destroy()
		end
		return item ~= nil
	end
	local waited = false
	local failedGuide
	while nav.active() do
		if not guide then
			if waited then return "soldOut" end
			waited = true
			guide = askAtCounter(visit, nav, furniture, source, title, failedGuide)
			if guide == "given" or guide == "soldOut" then return guide end
		end
		visit.assistant = guide
		local result = Assistant.guide(nav, guide, title, findBook, addCustomerBubble, handoff)
		if result then return result end
		releaseRequest(visit)
		failedGuide, guide = guide, nil
	end
end

-- Give each eligible title one chance, regardless of shelf order or copy count.
local function chooseShelfTitle(books, eligible)
	local seen, choices = {}, {}
	for _, book in ipairs(books) do
		if eligible(book) then
			local source = book:GetAttribute("ShelfBookSource")
			if not seen[source] then
				seen[source] = true
				table.insert(choices, book)
			end
		end
	end
	if #choices > 0 then return choices[math.random(#choices)] end
end

local function recommendBook(visit, nav, shelves)
	local shelf = shelves[math.random(#shelves)]
	local book = chooseShelfTitle(shelf:GetChildren(), function(candidate)
		return available(candidate) and wantsBook(visit, candidate)
	end)
	if not book then return end
	if Assistant.recommend(nav, visit.assistant, bookNames[book:GetAttribute("ShelfBookSource")], addCustomerBubble) then
		return book
	end
end

local function collectBooks(visit, nav, furniture, shelves, count, requested, guided, browsed)
	if #visit.items >= count then return end
	local rentedTitles = if visit.isRenter then {} else nil
	if rentedTitles then
		for _, item in ipairs(visit.items) do
			rentedTitles[bookNames[item.book:GetAttribute("ShelfBookSource")]] = true
		end
	end
	local function selectable(book)
		if not available(book, true) or not wantsBook(visit, book) then return false end
		local source = book:GetAttribute("ShelfBookSource")
		return not rentedTitles or not rentedTitles[bookNames[source] or source]
	end
	while #shelves > 0 and nav.active() do
		local preferred = requested and table.find(shelves, requested.Parent)
		if not preferred and browsed then preferred = table.find(shelves, browsed) end
		local shelf = table.remove(shelves, preferred or math.random(#shelves))
		local alreadyHere = shelf == browsed or (guided == true and requested and requested.Parent == shelf)
		browsed = nil
		if rentedTitles and #visit.items > 0 then
			local hasNewTitle = false
			for _, book in ipairs(shelf:GetChildren()) do
				if selectable(book) then
					hasNewTitle = true
					break
				end
			end
			if not hasNewTitle then continue end
		end
		local reached = alreadyHere or (nav.active() and nav:approachShelfFront(shelf))
		if not reached or shelf.Parent ~= furniture or not nav.active() then continue end
		-- Check again after walking. Another customer may have picked these up.
		local books = shelf:GetChildren()
		local first = requested and requested.Parent == shelf and selectable(requested) and requested
		if not first and not visit.tutorial then first = chooseShelfTitle(books, selectable) end
		local index = first and table.find(books, first)
		if index then books[1], books[index] = first, books[1] end
		for _, book in ipairs(books) do
			if not selectable(book) then continue end
			local source = book:GetAttribute("ShelfBookSource")
			if rentedTitles then rentedTitles[bookNames[source] or source] = true end
			local item = takeShelfCopy(visit, shelf, book)
			table.insert(visit.items, item)
			if #visit.items == 1 then holdBook(visit, item) end
			if visit.tutorial and #visit.items == 1 then
				visit.player:SetAttribute("TutorialCustomerHasBook", true)
			end
			if #visit.items == count then return end
		end
	end
end

local function returnBooks(visit, nav)
	local lastShelf
	for _, item in ipairs(visit.items) do
		if not nav.active() then return end
		if item.shelf and item.shelf ~= lastShelf then
			if not nav:approachShelfFront(item.shelf) and nav.active() and item.shelf.Parent then
				task.wait(1)
				nav:approachShelfFront(item.shelf)
			end
			lastShelf = item.shelf
		end
		if not nav.active() then return end
		restoreItem(visit, item)
	end
end

-- Prefer a different shelf, then the least-used copy. Only recommend titles
-- matching this visitor's interests and absent from the rest of their order.
local function replacementFor(visit, furniture, original)
	local source = original.book:GetAttribute("ShelfBookSource")
	local selected = {}
	for _, item in ipairs(visit.items) do
		selected[item.book:GetAttribute("ShelfBookSource")] = true
	end
	local best, rank, wear = nil, math.huge, math.huge
	for _, shelf in ipairs(furniture:GetChildren()) do
		if shelf.Name ~= "Single Wooden Shelf" and shelf.Name ~= "Double Wooden Shelf" then continue end
		for _, copy in ipairs(shelf:GetChildren()) do
			if not available(copy) then continue end
			local title = copy:GetAttribute("ShelfBookSource")
			local priority
			if title == source then
				priority = if shelf == original.shelf then 2 else 1
			elseif not selected[title] and wantsBook(visit, copy) then
				priority = if bookCategories[title] == bookCategories[source] then 3 else 4
			else
				continue
			end
			local count = copy:GetAttribute("RentalCount") or 0
			if priority < rank or (priority == rank and count < wear) then
				best, rank, wear = copy, priority, count
			end
		end
	end
	return best, rank > 2
end

local function deliverCopy(visit, nav, top, index, copy, validCounter)
	local shelf = copy.Parent
	local request = {}
	local deadline = os.clock() + 40
	local function current()
		return not request.cancelled and os.clock() < deadline and not visit.released and validCounter()
	end
	-- After pickup, ordinary visit cleanup restores the replacement if the
	-- worker cannot get back to the counter.
	request.fetch = function(worker)
		if not current() or not worker:approachShelfFront(shelf) then return false end
		if not current() or not worker.active() or copy.Parent ~= shelf or reservations[copy] ~= visit
			or copy:GetAttribute("Damaged") or shelf.Parent ~= top.Parent.Parent then return false end
		copy:SetAttribute("ReplacementReserved", nil)
		visit.items[index] = takeShelfCopy(visit, shelf, copy)
		visit.requestedBook = nil
		local tool = BookCarry.makeTool(copy, "ReplacementBook")
		local ok, delivered = pcall(function()
			tool.Parent = worker.character
			BookCarry.attach(tool, worker.character)
			local goals = {}
			local cashier = worker.character:GetAttribute("StaffRole") == "Cashier"
			for _, x in ipairs({0, -1.5, 1.5}) do
				local point = top.CFrame * Vector3.new(x, 0, -top.Size.Z / 2 - 1)
				table.insert(goals, Vector3.new(point.X, worker.y, point.Z))
			end
			if not cashier then
				for _, sign in ipairs({-1, 1}) do
					local side = top.CFrame * Vector3.new(sign * (top.Size.X / 2 + 1), 0, 0)
					table.insert(goals, Vector3.new(side.X, worker.y, side.Z))
				end
			end
			if not worker:walk(worker:floors(), goals) or not current() or not worker.active() then return false end
			worker:face(top.Position)
			addCustomerBubble(worker.character, "BookRequest", {"Here you go. I've checked this copy."})
			task.wait(0.6)
			return current() and worker.active()
		end)
		BookCarry.detach(tool, worker.character)
		tool:Destroy()
		if not ok then warn("Book handoff failed", delivered) end
		return ok and delivered
	end
	if Assistant.requestDelivery(nav, request) then
		while not request.done and current() do task.wait(0.1) end
	end
	-- A failed assistant route leaves the same reservation for the cashier.
	if current() and visit.requestedBook == copy and copy.Parent == shelf then
		request.done = false
		if Cashier.requestDelivery(top, request) then
			while not request.done and current() do task.wait(0.1) end
		end
	end
	request.cancelled = true
	releaseRequest(visit)
	return request.delivered and validCounter()
end

local counterWearChance = 0.05
local recommendationAcceptance = 0.65

-- Count arrivals at a staffed counter, not spawns that may never get there.
-- Claim each role separately so a rejoin between the two orders is safe.
local checkoutTests = {}
local function claimDamageTest(visit, top, validCounter)
	if visit.tutorial or string.lower(visit.player.Name) ~= "rhyzeeel" then return false end
	local role = visit.visitType
	if (role ~= "Buyer" and role ~= "Renter") or checkoutTests[role] then return false end
	if not Cashier.atCounter(top) or not visit.items[1].shelf then return false end
	checkoutTests[role] = true
	local key = tostring(visit.player.UserId) .. "_DamageCheckout_v1_" .. role
	local token = game:GetService("HttpService"):GenerateGUID(false)
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore("BookstoreCheckoutTests"):UpdateAsync(key, function(previous)
			if previous then return nil end
			return token
		end)
	end)
	if not ok then
		warn("Could not save one-time damage checkout test", role, result)
		task.delay(30, function() checkoutTests[role] = nil end)
		return false
	end
	if result ~= token or not validCounter() then return false end
	print("One-time damaged book checkout for rhyzeeel:", role)
	return true
end

local function inspectOrder(visit, nav, furniture, top, validCounter, firstInspection)
	local testing = firstInspection and claimDamageTest(visit, top, validCounter)
	if not validCounter() then return false end
	if testing then
		-- Show a real damaged copy first if the customer picked up several books.
		for index, item in ipairs(visit.items) do
			if not item.book:GetAttribute("Damaged") then continue end
			if index ~= 1 then
				visit.items[1], visit.items[index] = item, visit.items[1]
				holdBook(visit, item)
			end
			break
		end
		local visual = visit.carried and visit.carried:FindFirstChild("BookVisual")
		if visual then TableBooks.markDamaged(visual) end
		addCustomerBubble(visit.character, "BookRequest", {
			if visit.isRenter then "Can I rent this one? The pages look torn."
				else "I'd like to buy this, but the pages look torn.",
		})
		task.wait(1.5)
		if not validCounter() then return false end
	end
	for index, item in ipairs(visit.items) do
		local book = item.book
		local cashier = Cashier.atCounter(top)
		local simulated = testing and index == 1 and not book:GetAttribute("Damaged")
		-- Previously rented copies can have wear first noticed at the register.
		if not simulated and firstInspection and cashier and not visit.tutorial and (book:GetAttribute("RentalCount") or 0) >= damageStartsAt
			and math.random() < counterWearChance then
			book:SetAttribute("Damaged", true)
		end
		if simulated then
			-- Only the held display is damaged. Return the healthy stock copy
			-- before looking for a replacement, even if it is the last one.
			restoreItem(visit, item)
			if not validCounter() then return false end
		elseif book:GetAttribute("Damaged") then
			local source = book:GetAttribute("ShelfBookSource")
			book.Transparency = item.transparency
			TableBooks.place(top.Parent, book, source, TableBooks.stackFrame(top, -Vector3.xAxis), 0.04)
			reservations[book] = nil
			visit.shelfNeedsSave = true
		else
			continue
		end
		local copy, alternative = replacementFor(visit, furniture, item)
		if index == 1 and visit.carried then
			BookCarry.detach(visit.carried, visit.character)
			visit.carried:Destroy()
			visit.carried = nil
		end
		local speaker = cashier or visit.character
		if not copy then
			addCustomerBubble(speaker, "BookRequest", {if cashier then "Sorry, that's our last copy and it's damaged."
				else "This copy is damaged. I'll come back another day."})
			task.wait(2)
			return false
		end
		-- Hold the proposed title through the conversation and the walk.
		visit.requestedBook = copy
		reservations[copy] = visit
		copy:SetAttribute("ReplacementReserved", true)
		if alternative then
			local title = bookNames[copy:GetAttribute("ShelfBookSource")]
			addCustomerBubble(speaker, "BookRequest", {if cashier then "No other copies left. How about " .. title .. "?"
				else "This one's damaged. Is " .. title .. " available?"})
			task.wait(2)
			if not validCounter() then return false end
			local accepted = math.random() < recommendationAcceptance
			addCustomerBubble(visit.character, "BookRequest", {if accepted then "Sure, I'll try it!" else "No thanks. I'll come back later."})
			if not accepted then task.wait(1.5) return false end
		else
			addCustomerBubble(speaker, "BookRequest", {if cashier then "This copy is damaged. Let me get another one."
				else "Could I get another copy? This one's damaged."})
		end
		if not validCounter() or not copy.Parent or reservations[copy] ~= visit
			or not deliverCopy(visit, nav, top, index, copy, validCounter) then
			if nav.active() then
				addCustomerBubble(visit.character, "BookRequest", {"I'll try again another day."})
				task.wait(1.5)
			end
			return false
		end
		if index == 1 then holdBook(visit, visit.items[index]) end
	end
	return true
end

local function shop(visit, nav)
	local staffed = not visit.tutorial and Assistant.nearest(nav)
	local deadline = os.clock() + (if staffed then assistantPatience else 0)
	local furniture = nav.plot:FindFirstChild("PlacedFurniture")
	if not furniture then
		if visit.isRenter then
			addNoSeatBubble(visit.character)
		else
			addNoBooksBubble(visit.character)
		end
		return
	end
	if visit.visitType == "Browser" then
		browse(visit, nav, furniture)
		return
	end
	-- Spend any wait for a counter or seat browsing inside the shop.
	-- Do this at most once, even when both resources are occupied.
	local browsed, startedBrowsing
	local function browseOnce()
		if visit.tutorial or startedBrowsing or not nav.active() then return end
		startedBrowsing = true
		visit.rentalStatus = "Browsing"
		browsed = browse(visit, nav, furniture)
	end
	if staffed and furniture:FindFirstChild("Checkout Counter") and not CheckoutLine.available(furniture) then
		browseOnce()
	end
	while furniture:FindFirstChild("Checkout Counter") and not CheckoutLine.available(furniture)
		and os.clock() < deadline and nav.active() do
		task.wait(0.5)
	end
	if not nav.active() then return end
	if not CheckoutLine.available(furniture) then
		crowded(visit)
		return
	end
	local chair
	if visit.isRenter then
		local reason, canWait
		chair, reason, canWait = reserveSeat(visit, furniture)
		if not chair and canWait and staffed and not startedBrowsing then
			browseOnce()
			if not nav.active() then return end
			chair, reason, canWait = reserveSeat(visit, furniture)
		end
		while not chair and canWait and os.clock() < deadline and nav.active() do
			task.wait(0.5)
			if not nav.active() then return end
			chair, reason, canWait = reserveSeat(visit, furniture)
		end
		if not nav.active() then return end
		if not chair then
			addNoSeatBubble(visit.character, reason)
			return
		end
	end

	browseOnce()
	if not nav.active() then return end
	local guided = askAssistant(visit, nav, furniture)
	if guided ~= nil then browsed = nil end
	local requested = if guided == "handed" and visit.items[1] then visit.items[1].book else visit.requestedBook
	releaseRequest(visit)
	if guided == "soldOut" or not nav.active() then return end
	local shelves = if guided == "given" then {} else stockedShelves(visit, furniture)
	if #shelves == 0 and #visit.items == 0 then return end
	if #shelves > 0 and visit.assistant and not requested and visit.assistant.active() then
		requested = recommendBook(visit, nav, shelves)
	end
	if requested and visit.assistant and not visit.isRenter and math.random(100) <= extraPurchaseChance then
		visit.bookCount += 1
	end
	visit.rentalStatus = "Selecting books"
	collectBooks(visit, nav, furniture, shelves, visit.bookCount, requested, guided, browsed)
	if #visit.items == 0 then
		if nav.active() and #stockedShelves(visit, furniture) > 0 then
			warn("Customer could not reach available shelf books in " .. nav.plot.Name)
		end
		return
	end
	if not nav.active() then return end
	if visit.assistant and requested and reservations[requested] == visit then
		visit.character:SetAttribute("CustomerSatisfaction", "Happy")
		addCustomerBubble(visit.character, "BookRequest", {"Thanks for the help!", "Just what I wanted!"})
	end
	if visit.isRenter then
		visit.rentalStatus = "Checkout"
	end
	visit.character:SetAttribute("BookCount", #visit.items)
	local counterTop = CheckoutLine.join(visit, nav, furniture)
	if not counterTop then
		if nav.active() then crowded(visit) end
		return
	end
	local counter = counterTop.Parent
	if not nav.active() or not counter or counter.Parent ~= furniture then return end

	local player = visit.player
	local function validCounter()
		if not nav.active() or furniture.Parent ~= nav.plot or counter.Parent ~= furniture
			or not visit.checkoutLine or counterTop.CFrame ~= visit.checkoutLine.frame
			or counterTop.Parent ~= counter then return false end
		if chair and (chair.Parent ~= furniture or not visit.seat.Parent
			or findSeatTable(chair, furniture) ~= visit.readingTable or TableBooks.hasBooksAtSeat(visit.readingTable, visit.seat)
			or visit.seat.Disabled or visit.seat.Occupant) then return false end
		return true
	end
	local function validOrder()
		if not validCounter() then return false end
		for _, item in ipairs(visit.items) do
			if item.book:GetAttribute("Damaged") or reservations[item.book] ~= visit or not item.acquired
				or (not item.givenTool and item.shelf.Parent ~= furniture) then return false end
		end
		return true
	end
	local total
	local firstInspection = true
	while validCounter() do
		if not inspectOrder(visit, nav, furniture, counterTop, validCounter, firstInspection) or not validOrder() then return end
		total = Checkout.waitForPrint(visit, visit.isRenter, counterTop, validOrder, function()
			return CheckoutLine.pickup(visit, nav)
		end)
		if total then break end
		-- A newly flagged copy invalidates the printed prices. Rebuild only
		-- that order, without another random wear check or retrying cancellations.
		local flagged = false
		for _, item in ipairs(visit.items) do
			if item.book:GetAttribute("Damaged") then flagged = true break end
		end
		if not flagged then return end
		firstInspection = false
	end
	if not total then return end
	if visit.isRenter then
		local top = visit.readingTable:FindFirstChild("TableTop")
		if top then
			visit.readingStackFrame = TableBooks.stackFrame(top, top.CFrame:PointToObjectSpace(visit.seat.Position))
		end
		RentalPayments.pay(visit, total)
		Checkout.paid(visit)
		CheckoutLine.leave(visit)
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
			RentalPayments.refund(visit)
		end
		if visit.leftBooksOnTable then return end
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
	CheckoutLine.leave(visit)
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
	local exitDeadline = math.huge
	local function active()
		return os.clock() < exitDeadline and sessions[player] == session and player.Parent == Players and plot.Parent ~= nil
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
	-- Navigation checks active() during movement and door waits, too.
	exitDeadline = os.clock() + customerExitTimeout
	local warnedExitFailure = false
	while active() do
		local moved, result = pcall(nav.depart, nav)
		if moved and result then
			humanoid:Move(Vector3.zero)
			return
		elseif not warnedExitFailure then
			warnedExitFailure = true
			warn("Customer exit failed for " .. player.Name .. ":", if moved then "No route to the cobblestone path end." else result)
		end
		if not active() then break end
		task.wait(math.min(retryDelay, math.max(0, exitDeadline - os.clock())))
		retryDelay = math.min(retryDelay + 1, 5)
	end
	if os.clock() >= exitDeadline and character.Parent == Workspace then
		warn("Customer exit timed out for " .. player.Name .. "; despawning customer.")
	end
end

-- Forced emptying and normal departure can finish the same visit.
local function finishVisit(session, visit)
	if not session.visits[visit] then return end
	session.visits[visit] = nil
	local plot = visit.countedPlot
	plot:SetAttribute("ActiveCustomerVisits", math.max(0, (plot:GetAttribute("ActiveCustomerVisits") or 0) - 1))
end

local function startVisit(player, session, tutorial)
	local plot = getOwnedPlot(player)
	if not plot or not plot.Parent:GetAttribute("Land1Ready") then return end
	if not tutorial and plot:GetAttribute("ShopOpen") ~= true then return end
	local profile = selectCustomerType(player, tutorial)
	if not profile then return end
	renterVisitSequence += 1
	local visitType, hasConcern = selectVisitType(player, tutorial)
	local isRenter = visitType == "Renter"
	local bookCount, secondsPerBook = 0, 0
	if visitType ~= "Browser" then
		bookCount, secondsPerBook = visitDetails(isRenter, tutorial)
	end
	local visit = {
		id = renterVisitSequence,
		player = player, tutorial = tutorial, items = {},
		profile = profile, visitType = visitType, hasConcern = hasConcern,
		isRenter = isRenter, bookCount = bookCount, secondsPerBook = secondsPerBook,
		rentalStatus = "Preparing",
	}
	session.visits[visit] = true
	visit.countedPlot = plot
	plot:SetAttribute("ActiveCustomerVisits", (plot:GetAttribute("ActiveCustomerVisits") or 0) + 1)
	task.spawn(function()
		local ok, err = pcall(runVisit, visit, session, plot)
		local cleanupOk, cleanupError = pcall(releaseVisit, visit)
		if not cleanupOk then
			warn("Customer cleanup failed for " .. player.Name .. ":", cleanupError)
		end
		if visit.character then
			visit.character:Destroy()
		end
		finishVisit(session, visit)
		if not ok then warn("Customer visit failed for " .. player.Name .. ":", err) end
	end)
end

local finishingPlots = {}
stopSession = function(player, finalPlotSave, emptyShop)
	while finishingPlots[player.UserId] do task.wait() end
	local session = sessions[player]
	sessions[player] = nil
	if not session then return end
	if finalPlotSave or emptyShop then
		finishingPlots[player.UserId] = true
		RentalPayments.refundUnfinished(player)
		if emptyShop then
			local report = RentalPayments.snapshot(player)
			if report then emptyShopRefund:FireClient(player, report) end
		end
		-- Transfer every reader's books before destroying rigs or yielding to shelf restoration.
		for visit in pairs(session.visits) do
			visit.finalPlotSave = finalPlotSave
			local seat = visit.readingSeat
			if seat and seat.Occupant and seat.Occupant.Parent == visit.character then
				visit.readingStackFrame = visit.pendingStackFrame
			end
			if visit.readingStackFrame and not visit.released then
				local ok, err = pcall(leaveRentalStack, visit)
				if not ok then warn("Could not leave rental books on the table:", err) end
			end
		end
	end
	for visit in pairs(session.visits) do
		if visit.character then
			visit.character:Destroy()
		end
		local cleanupOk, cleanupError = pcall(releaseVisit, visit)
		finishVisit(session, visit)
		if not cleanupOk then
			warn("Customer cleanup failed for " .. player.Name .. ":", cleanupError)
		end
	end
	finishingPlots[player.UserId] = nil
end

local finishCustomers = Instance.new("BindableFunction")
finishCustomers.Name = "FinishPlotCustomers"
finishCustomers.OnInvoke = function(plot, resume)
	local ownerId = tonumber(plot:GetAttribute("OwnerUserId"))
	while finishingPlots[ownerId] do task.wait() end
	if resume then
		local player = Players:GetPlayerByUserId(ownerId)
		if player then updateSession(player) end
		return
	end
	for player in pairs(sessions) do
		if player.UserId == ownerId then
			stopSession(player, true)
			return
		end
	end
end
finishCustomers.Parent = script.Parent

updateSession = function(player, initialDelay)
	local stage = player:GetAttribute("CleaningTutorialStage")
	local plot = getOwnedPlot(player)
	local isTutorialCustomer = stage == "CustomerCheckout"
	local shopIsOpen = plot ~= nil and plot.Parent:GetAttribute("Land1Ready") == true
		and plot:GetAttribute("ShopOpen") == true
	if not isTutorialCustomer and not shopIsOpen then
		return
	end
	if sessions[player] or finishingPlots[player.UserId] or player.Parent ~= Players then return end
	local session = { visits = {} }
	sessions[player] = session
	task.spawn(function()
		if initialDelay and initialDelay > 0 then
			task.wait(initialDelay)
		end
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
			task.wait(if tutorial then tutorialInterval else spawnInterval)
		end
	end)
end

local function trackPlayer(player)
	player:GetAttributeChangedSignal("CleaningTutorialStage"):Connect(function()
		applyShopStatus(player)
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
	stopSession(player, true)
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
