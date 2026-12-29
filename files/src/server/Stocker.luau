local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BookPrint = require(ReplicatedStorage:WaitForChild("BookPrint"))
local TweenService = game:GetService("TweenService")
local CartonCarry = require(script.Parent:WaitForChild("CartonCarry"))
local Grid = require(script.Parent:WaitForChild("ShelfGrid"))
local Stocker = {}
local BookCarry = require(script.Parent:WaitForChild("BookCarry"))
local TableBooks = require(script.Parent:WaitForChild("TableBooks"))
Stocker.capacity = 3

local function nextBook(box)
	local first
	for _, book in ipairs(box:GetChildren()) do
		if book:IsA("BasePart") and book:GetAttribute("IsDeliveryCartonBook")
			and (not first or book:GetAttribute("CartonCell") < first:GetAttribute("CartonCell")) then
			first = book
		end
	end
	return first
end

local function freeCell(shelf)
	for _, name in ipairs({"Shelf1", "Bottom"}) do
		local board = shelf:FindFirstChild(name)
		if not board or not board:IsA("BasePart") then continue end
		for cell = 1, Grid.count(board) do
			if not Grid.occupied(shelf, name, cell) then return board, cell end
		end
	end
end

-- Cartons and loose returns share one reservation per shelf, including both rows.
local shelfWorkers = setmetatable({}, {__mode = "k"})

local function nearestShelf(furniture, position, tried, source)
	local best, distance = nil, math.huge
	local grouped = false
	for _, shelf in ipairs(furniture:GetChildren()) do
		if tried[shelf] or not shelf:IsA("Model") then continue end
		if shelfWorkers[shelf] and shelfWorkers[shelf].character.Parent then continue end
		if shelf.Name ~= "Single Wooden Shelf" and shelf.Name ~= "Double Wooden Shelf" then continue end
		local d = (shelf:GetPivot().Position - position).Magnitude
		local matches = false
		if source then
			for _, book in ipairs(shelf:GetChildren()) do
				if book:GetAttribute("IsPlacedShelfBook") and book:GetAttribute("ShelfBookSource") == source then
					matches = true
					break
				end
			end
		end
		if ((matches and not grouped) or (matches == grouped and d < distance)) and freeCell(shelf) then
			best, distance, grouped = shelf, d, matches
		end
	end
	return best
end

-- Both the carton and the loose stack use a weld relative to the carrier base.
local function transfer(nav, base, book, board, cell, holding, speed)
	speed = speed or 1
	local weld = book:FindFirstChild("CartonGrip")
	local create = ReplicatedStorage:FindFirstChild("CreatePlacedShelfBook")
	if not weld or not create then return false end
	local shelf = board.Parent
	local origin = weld.C0
	local boardFrame = board.CFrame
	local destination = Grid.frame(board, book, cell)
	local hand = nav.humanoid:FindFirstChild("RightCartonIK")
	local originalTarget = hand and hand.Target
	local grip = Instance.new("Attachment")
	grip.Name = "StockerBookGrip"
	grip.Position = Vector3.new(0, book.Size.Y * 0.2, 0)
	grip.Parent = book
	if hand then hand.Target = grip end
	local function valid()
		return holding() and book.Parent == base.Parent and weld.Parent == book
			and board.Parent == shelf and shelf.Parent == nav.plot:FindFirstChild("PlacedFurniture")
			and shelf:IsDescendantOf(nav.plot) and board.CFrame == boardFrame
			and (nav.root.Position - destination.Position).Magnitude < 8
	end
	local deadline = os.clock()
	local function waitPhase(duration)
		if not nav.stockCharacter then
			task.wait(duration)
			return true
		end
		deadline += duration
		while os.clock() < deadline do
			if not valid() then return false end
			task.wait()
		end
		return valid()
	end
	local function move(frame, duration)
		if not valid() then return false end
		duration /= speed
		local tween = TweenService:Create(weld, TweenInfo.new(duration, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {C0 = frame})
		tween:Play()
		local completed = waitPhase(duration + 0.03)
		tween:Cancel()
		return completed and valid()
	end
	local function perform()
		if nav.stockCharacter then
			nav.stockCharacter:SetAttribute("StockBookDuration", (0.16 + 0.29 + 0.32 + 0.25 + 0.24) / speed + 4 * 0.03)
			nav.stockCharacter:SetAttribute("StockBookStarted", workspace:GetServerTimeNow())
		end
		if not waitPhase(0.16 / speed) then return end
		local raised = origin + Vector3.yAxis * 1.25
		if not move(raised, 0.29) then return end
		local front = destination + boardFrame.RightVector * 1.05
		-- Clear the rim before lowering the book to the bottom row.
		local lift = math.max(0, base.Position.Y + book.Size.Y / 2 + 1.1 - front.Position.Y)
		if not move(base.CFrame:ToObjectSpace(front + Vector3.yAxis * lift), 0.32) then return end
		if not move(base.CFrame:ToObjectSpace(front), 0.25) then return end
		if not move(base.CFrame:ToObjectSpace(destination), 0.24) then return end
		-- Another worker or the player may have filled this slot during the reach.
		if Grid.occupied(shelf, board.Name, cell) then return end
		if book:GetAttribute("Damaged") then return false end
		return create:Invoke(shelf, board.Name, cell, book:GetAttribute("ShelfBookSource"), book:GetAttribute("RentalCount"))
	end
	local ok, placed = pcall(perform)
	if hand and hand.Parent then hand.Target = originalTarget end
	grip:Destroy()
	if not ok then warn("Stocker shelf placement failed", placed) end
	if not ok or not placed or not valid() then
		if ok and placed then placed:Destroy() end
		if weld.Parent == book then weld.C0 = origin end
		return false
	end
	book:Destroy()
	return true
end

-- Coalesce consecutive shelf edits, including edits by multiple Stockers.
local pendingSave = {}
local function queueSave(player, plot)
	if pendingSave[plot] == player then return end
	pendingSave[plot] = player
	task.delay(3, function()
		if pendingSave[plot] ~= player then return end
		pendingSave[plot] = nil
		if tonumber(plot:GetAttribute("OwnerUserId")) ~= player.UserId then return end
		local save = ReplicatedStorage:FindFirstChild("SavePlotBuildForShelfEdit")
		if save then
			local ok, result = pcall(function() return save:Invoke(player, plot) end)
			if not ok or not result then warn("Could not save Stocker shelf edits", plot.Name) end
		end
	end)
end

-- Player transfers stay on the selected shelf, even if other shelves have space.
local playerStockSpeed = 2
function Stocker.stockSelectedShelf(player, box, shelf, sound, session)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local plot = box.Parent
	local base = box:FindFirstChild("CartonBase")
	local board = shelf:FindFirstChild("Shelf1")
	if not root or not humanoid or not base or not board or not board:IsA("BasePart") then return end
	local frame = board.CFrame
	local nav = {root = root, humanoid = humanoid, plot = plot, stockCharacter = character}
	local function holding()
		return not session.cancelled and player.Character == character and humanoid.Health > 0 and root.Parent == character
			and CartonCarry.holder(box) == character and box.Parent == plot and base.Parent == box
			and plot:IsDescendantOf(workspace) and tonumber(plot:GetAttribute("OwnerUserId")) == player.UserId
			and shelf.Parent == plot:FindFirstChild("PlacedFurniture") and shelf:IsDescendantOf(plot)
			and board.Parent == shelf and board.CFrame == frame and (root.Position - board.Position).Magnitude <= 8
	end
	while holding() do
		local book = nextBook(box)
		if not book then
			return "Carton empty. All books stocked."
		end
		local row, cell = freeCell(shelf)
		if not row then return "This shelf is full. Choose another shelf." end
		if not transfer(nav, base, book, row, cell, holding, playerStockSpeed) then
			if holding() then return "Move closer to the middle of the shelf and try again." end
			return
		end
		box:SetAttribute("DeliveryBookCount", math.max(0, (box:GetAttribute("DeliveryBookCount") or 1) - 1))
		queueSave(player, plot)
		sound:FireClient(player)
	end
end

local function shelve(nav, player, base, holding, currentBook, commit)
	local furniture = nav.plot:FindFirstChild("PlacedFurniture")
	if not furniture then return end
	local tried = {}
	local function stockShelf(shelf, claim)
		-- Different shelves can share an aisle or the same corner.
		local function spaceFree(point)
			for otherShelf, other in pairs(shelfWorkers) do
				if other ~= claim and otherShelf.Parent == furniture and other.character.Parent then
					if other.point and (other.point - point).Magnitude < 2.6 then return false end
					if other.root.Parent then
						local delta = other.root.Position - point
						if Vector3.new(delta.X, 0, delta.Z).Magnitude < 2.2 then return false end
					end
				end
			end
			return true
		end
		local function reserve(point)
			if not spaceFree(point) then return false end
			claim.point = point
			return true
		end
		if not nav:approachShelfFront(shelf, 3.25, spaceFree, reserve) then return end
		local lastReach
		while holding() and shelf.Parent == furniture do
			-- Release the shelf claim before starting an escort.
			if nav.pauseForCustomer then return end
			if not reserve(nav:position()) then return end
			local book = currentBook()
			if not book then return end
			local board, cell = freeCell(shelf)
			if not board then break end
			-- Follow the row sideways on wide shelves, keeping the next book near the right hand.
			local slot = Grid.frame(board, book, cell).Position
			local side = -board.CFrame.LookVector
			local lateral = (slot - nav.root.Position):Dot(side)
			if math.abs(lateral) > 1.45 and (not lastReach or (slot - lastReach).Magnitude > 1) then
				lastReach = slot
				local target = nav:position() + side * math.clamp(lateral + 0.65, -3, 3)
				if nav:canWalk(nav:floors(), nav:position(), target) and reserve(target) then
					nav:move(target)
					if not holding() or shelf.Parent ~= furniture then return end
					nav:face(nav:position() - board.CFrame.RightVector)
					continue
				end
			end
			if transfer(nav, base, book, board, cell, holding) then
				commit()
				queueSave(player, nav.plot)
				task.wait(0.25)
			elseif not Grid.occupied(shelf, board.Name, cell) then
				break
			end
		end
	end

	while holding() and currentBook() do
		-- A request can interrupt the walk as well as the gap between books.
		-- Keep the carrier alive and retry from the end of the escort.
		if nav.pauseForCustomer then
			nav.pauseForCustomer()
			table.clear(tried)
			continue
		end
		local source = if nav.character:GetAttribute("StaffRole") == "Assistant"
			then currentBook():GetAttribute("ShelfBookSource") else nil
		local shelf = nearestShelf(furniture, nav.root.Position, tried, source)
		if not shelf then return end
		tried[shelf] = true
		local claim = {character = nav.character, root = nav.root}
		shelfWorkers[shelf] = claim
		local ok, err = pcall(stockShelf, shelf, claim)
		if shelfWorkers[shelf] == claim then shelfWorkers[shelf] = nil end
		if not ok then
			warn("Staff stocking failed", err)
			return
		end
	end
end

function Stocker.hasSpace(nav)
	local furniture = nav.plot:FindFirstChild("PlacedFurniture")
	return furniture and nearestShelf(furniture, nav.root.Position, {}, nil) ~= nil
end

local function walkToBin(nav, holding)
	local link = nav.plot:FindFirstChild("TrashCan")
	local bin = link and link.Value
	if not bin or not holding() or not nav:leave() then return end
	local target = bin.Foot.Position
	local roadX = target.X - nav.plot:GetAttribute("PlotXSign") * 3
	local goals = {}
	for _, dz in ipairs({0, -2, 2}) do
		table.insert(goals, Vector3.new(roadX, nav.y, target.Z + dz))
	end
	if not nav:walk(nav.streets, goals) or not holding() then return end
	nav:face(target)
	return bin, target
end

function Stocker.handleCarton(nav, player, box, riderWaiting)
	local function holding()
		return nav.active() and box.Parent == nav.plot and CartonCarry.holder(box) == nav.character
	end
	task.wait(0.65)
	if holding() and nextBook(box) and (nav.inShop or nav:useEntrance(true)) then
		shelve(nav, player, box.CartonBase, holding, function()
			if riderWaiting and riderWaiting() then return nil end
			return nextBook(box)
		end, function()
			box:SetAttribute("DeliveryBookCount", math.max(0, box:GetAttribute("DeliveryBookCount") - 1))
		end)
	end
	if nextBook(box) then return end
	local bin, target = walkToBin(nav, holding)
	if not bin then return end
	local grip = box.CartonBase:FindFirstChild("CartonGrip")
	if grip and grip.Part0 then
		local drop = grip.Part0.CFrame:PointToObjectSpace(bin.Rim.Position)
		TweenService:Create(grip, TweenInfo.new(0.4), {C0 = CFrame.new(drop)}):Play()
	end
	task.wait(0.45)
	if holding() and bin.Parent and not nextBook(box) and (nav.root.Position - target).Magnitude < 6 then
		CartonCarry.release(nav.character)
		box:Destroy()
	end
end

local function availableReturns(model, cleaning)
	local books = {}
	for _, book in ipairs(model:GetChildren()) do
		if book:IsA("BasePart") and (book:GetAttribute("IsTableBook") or (cleaning and book:GetAttribute("IsPlacedShelfBook")))
			and (book:GetAttribute("Damaged") == true) == cleaning
			and not book:GetAttribute("CustomerHoldingBook") and book:GetAttribute("ShelfBookSource") then
			table.insert(books, book)
		end
	end
	table.sort(books, function(a, b) return a.Position.Y > b.Position.Y end)
	return books
end

local function attach(part, parent, offset)
	part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
	part.Massless = true
	part.CFrame = parent.CFrame * offset
	part.Anchored = false
	local weld = Instance.new("Weld")
	weld.Name = "CartonGrip"
	weld.Part0, weld.Part1, weld.C0 = parent, part, offset
	weld.Parent = part
	return weld
end

-- Reserve the table slot for saves and interruptions without leaving any
-- part of the book's artwork in the scene while the staff member carries it.
local function collect(stack, base, book, height)
	local source = book:GetAttribute("ShelfBookSource")
	local visual = BookPrint.newHeld(ReplicatedStorage.ShelfBookAssets[source])
	visual:SetAttribute("ShelfBookSource", source)
	visual:SetAttribute("IsTableBook", nil)
	for _, child in ipairs(visual:GetDescendants()) do
		if child:IsA("ClickDetector") or child:IsA("ProximityPrompt") then child:Destroy() end
	end
	local slot = Instance.new("Part")
	slot.Name = if book:GetAttribute("IsPlacedShelfBook") then "CleanupReservation" else "ReturnedBook"
	slot.Size, slot.CFrame = book.Size, book.CFrame
	slot.Anchored, slot.Transparency, slot.CastShadow = true, 1, false
	slot.CanCollide, slot.CanTouch, slot.CanQuery = false, false, false
	for _, key in ipairs({"IsTableBook", "IsPlacedShelfBook", "ShelfBookBoard", "ShelfBookCell"}) do
		slot:SetAttribute(key, book:GetAttribute(key))
	end
	slot:SetAttribute("CustomerHoldingBook", true)
	slot:SetAttribute("ShelfBookSource", book:GetAttribute("ShelfBookSource"))
	for _, key in ipairs({"RentalCount", "Damaged", "CleanupTest"}) do
		slot:SetAttribute(key, book:GetAttribute(key))
		visual:SetAttribute(key, book:GetAttribute(key))
	end
	slot.Parent = book.Parent
	table.insert(stack, {book = book, visual = visual, slot = slot, origin = book.Parent})
	book.Parent = nil
	local weld = attach(visual, base, base.CFrame:ToObjectSpace(book.CFrame))
	visual.Parent = base.Parent
	local frame = CFrame.new(0, height + book.Size.Z / 2, 0) * CFrame.Angles(math.pi / 2, 0, 0)
	TweenService:Create(weld, TweenInfo.new(0.35), {C0 = frame}):Play()
	task.wait(0.4)
end

-- A table may be against a locked edge with chairs on its remaining sides.
-- Search the walkable aisle for a position within reach of an actual book.
local function approachReturns(nav, model, books, alignToStart)
	if #books == 0 then return end
	if books[1]:GetAttribute("IsPlacedShelfBook") then
		if not nav:approachShelfFront(model) then return end
		return function(book, position, range)
			return book.Parent == model and book:GetAttribute("Damaged")
				and not book:GetAttribute("CustomerHoldingBook") and (position - book.Position).Magnitude <= range
		end
	end
	local top = model:FindFirstChild("TableTop") or model:FindFirstChild("CounterTop")
	if not top then return end
	local ray = RaycastParams.new()
	ray.FilterType = Enum.RaycastFilterType.Exclude
	ray.FilterDescendantsInstances = {nav.character, model}
	ray.CollisionGroup = nav.routeGroup
	ray.RespectCanCollide = true
	local function reachable(book, rootPosition, range)
		if book.Parent ~= model or book:GetAttribute("CustomerHoldingBook")
			or (book.Position - rootPosition).Magnitude > range then return false end
		local shoulder = rootPosition + Vector3.yAxis
		local target = book.Position + Vector3.yAxis * 0.2
		return not workspace:Raycast(shoulder, target - shoulder, ray)
	end
	local function canReachFrom(point, arrived)
		-- Reserve room for the last step when planning. At rest, use the
		-- real rig height and the same reach limit as the pickup itself.
		local rootPosition = if arrived then nav.root.Position else point + Vector3.yAxis * nav.standingHeight
		local range = if arrived then 6 else 5.7
		for _, book in ipairs(books) do
			if reachable(book, rootPosition, range) then return nav:clear(point, point) end
		end
		return false
	end
	local access = {
		center = Vector3.new(top.Position.X, nav.y, top.Position.Z),
		alignToStart = alignToStart,
		canReachFrom = canReachFrom,
	}
	if canReachFrom(nav:position(), true) then return reachable end
	if nav:walk(nav:floors(), {}, 0.2, access) then return reachable end
end

-- Claim before pathfinding, since route searches and pickup animations yield.
local returnWorkers = setmetatable({}, {__mode = "k"})
local function collectReturns(nav, player, capacity, cleaning, reposition)
	capacity = capacity or Stocker.capacity
	local active = nav.active
	local furniture = nav.plot:FindFirstChild("PlacedFurniture")
	if not furniture then return false end
	local tables = {}
	for _, model in ipairs(furniture:GetChildren()) do
		if not returnWorkers[model] and model:IsA("Model") and (model:FindFirstChild("ReturnedBook") or (cleaning and model:FindFirstChild("DamagedShelfBook")))
			and #availableReturns(model, cleaning) > 0 then
			table.insert(tables, model)
		end
	end
	if #tables == 0 then return false end
	local origin = nav.root.Position
	table.sort(tables, function(a, b)
		return (a:GetPivot().Position - origin).Magnitude < (b:GetPivot().Position - origin).Magnitude
	end)
	if not nav.inShop and not nav:useEntrance(true) then return false, "Trying to enter store" end
	local chest = nav.character:FindFirstChild("UpperTorso") or nav.character:FindFirstChild("Torso")
	if not chest or not active() then return false end
	-- The hand targets sit 0.24 studs above the base. Rest the stack above the palms.
	local stack, height = {}, 0.48
	local carrier = Instance.new("Model")
	carrier.Name = "StockerReturns"
	if cleaning then carrier.Name = "DamagedReturns" end
	local base = Instance.new("Part")
	base.Size = Vector3.new(1, 0.1, 1.5)
	base.Transparency = 1
	local carryGrip = attach(base, chest, CFrame.new(0, -0.6, -chest.Size.Z / 2 - 0.9))
	base.Parent = carrier
	if not cleaning and not nav.character:GetAttribute("ReturnStatus") then
		nav.character:SetAttribute("ReturnStatus", "Finding table")
	end
	local cleanupPose
	local function holding()
		return active() and carrier.Parent == nav.character and #stack > 0
			and furniture.Parent == nav.plot
			and (not cleaning or stack[#stack].slot:IsDescendantOf(furniture))
	end
	local claimed
	local function releaseTable()
		if claimed then
			returnWorkers[claimed] = nil
			claimed = nil
		end
	end
	local function run()
		for _, model in ipairs(tables) do
			releaseTable()
			if not active() or #stack >= capacity then break end
			if model.Parent ~= furniture or returnWorkers[model] then continue end
			claimed = model
			returnWorkers[model] = true
			local reachable = approachReturns(nav, model, availableReturns(model, cleaning), nav.alignReturnRoute)
			if not reachable or not active() then continue end
			for _, book in ipairs(availableReturns(model, cleaning)) do
				if nav.pauseForCustomer then
					releaseTable()
					nav.pauseForCustomer()
					break
				end
				if not active() or #stack >= capacity then break end
				if model.Parent ~= furniture or not reachable(book, nav.root.Position, 6) then continue end
				nav:face(book.Position)
				if not cleanupPose then
					carrier.Parent = nav.character
					cleanupPose = BookCarry.cartonPose(nav.character, base)
				end
				collect(stack, base, book, height)
				height += book.Size.Z
			end
			-- Deliver this table's stack promptly instead of touring every table.
			if #stack > 0 and nav.character:GetAttribute("StaffRole") == "Assistant" then break end
		end
		releaseTable()
		if not holding() then return false end
		if cleaning then
			local bin, target = walkToBin(nav, holding)
			if not bin then return false end
			local drop = chest.CFrame:PointToObjectSpace(bin.Rim.Position)
			TweenService:Create(carryGrip, TweenInfo.new(0.4), {C0 = CFrame.new(drop)}):Play()
			task.wait(0.45)
			if not holding() or not bin.Parent or (nav.root.Position - target).Magnitude >= 6 then return false end
			for _, item in ipairs(stack) do
				item.slot:Destroy()
				item.book:Destroy()
			end
			table.clear(stack)
			queueSave(player, nav.plot)
			return true
		end
		local function currentBook()
			return stack[#stack].visual
		end
		local function commit()
			local item = table.remove(stack)
			item.slot:Destroy()
			item.book:Destroy()
		end
		-- Keep the live carrier, hand pose and table reservations across
		-- partial batches, full shelves, route failures and customer escorts.
		local failures = 0
		local nextPositionCheck = 0
		while holding() do
			if nav.pauseForCustomer then
				nav.pauseForCustomer()
				nextPositionCheck = 0
				continue
			end
			local before = #stack
			local space = Stocker.hasSpace(nav)
			if space then
				nav.character:SetAttribute("ReturnStatus", nil)
				shelve(nav, player, base, holding, currentBook, commit)
				if not holding() then break end
				if #stack < before then failures = 0 end
			end
			local blocked = space and Stocker.hasSpace(nav)
			failures = if blocked then failures + 1 else 0
			if reposition and (failures >= 3 or (not blocked and os.clock() >= nextPositionCheck)) then
				reposition(nav, blocked)
				nextPositionCheck = os.clock() + 6
				failures = 0
				if not holding() then break end
				if nav.pauseForCustomer then continue end
			end
			nav.waitingForShelf = true
			nav.character:SetAttribute("ReturnStatus", if blocked then "Finding shelf access" else "Waiting for shelf space")
			local retryAt = os.clock() + (if blocked then 2 + failures else 1) + math.random() * .3
			repeat task.wait(.15) until nav.pauseForCustomer or not holding() or os.clock() >= retryAt
			nav.waitingForShelf = nil
		end
		return #stack == 0
	end
	local ok, result = pcall(run)
	nav.waitingForShelf = nil
	releaseTable()
	for _, item in ipairs(stack) do
		if item.slot.Parent then
			item.book.CFrame = item.slot.CFrame
			item.book.Parent = item.slot.Parent
		elseif not cleaning and furniture.Parent == nav.plot
			and tonumber(nav.plot:GetAttribute("OwnerUserId")) == player.UserId then
			-- If a reservation was removed during the shift, restore the
			-- original copy to a free layer instead of discarding it.
			local model = item.origin
			if model.Parent ~= furniture then
				for _, candidate in ipairs(furniture:GetChildren()) do
					if candidate:FindFirstChild("TableTop") or candidate:FindFirstChild("CounterTop") then
						model = candidate
						break
					end
				end
			end
			local top = model:FindFirstChild("TableTop") or model:FindFirstChild("CounterTop")
			if top and model.Parent == furniture then
				TableBooks.place(model, item.book, item.book:GetAttribute("ShelfBookSource"),
					TableBooks.stackFrame(top, Vector3.xAxis), 0)
				queueSave(player, nav.plot)
			else
				item.book.Parent = furniture
				warn("No return table remains for", item.book:GetAttribute("ShelfBookSource"))
			end
		else
			item.book:Destroy()
		end
		item.slot:Destroy()
	end
	if cleanupPose then cleanupPose() end
	carrier:Destroy()
	if not ok then warn("Stocker return failed", result) end
	if not cleaning and (not ok or not result) then
		for _, model in ipairs(tables) do
			if model.Parent == furniture and not returnWorkers[model] and #availableReturns(model, false) > 0 then
				if #stack > 0 then return false, "Cannot reach shelf" end
				return false, "Cannot reach table"
			end
		end
	end
	return ok and result
end

function Stocker.returnBooks(nav, player, capacity, reposition)
	return collectReturns(nav, player, capacity, false, reposition)
end

function Stocker.cleanDamaged(nav, player)
	return collectReturns(nav, player, Stocker.capacity, true)
end

return Stocker
