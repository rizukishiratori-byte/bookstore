local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local CartonCarry = require(script.Parent:WaitForChild("CartonCarry"))
local Grid = require(script.Parent:WaitForChild("ShelfGrid"))
local Stocker = {}
local BookCarry = require(script.Parent:WaitForChild("BookCarry"))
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

local function nearestShelf(furniture, position, tried, source)
	local best, distance = nil, math.huge
	local grouped = false
	for _, shelf in ipairs(furniture:GetChildren()) do
		if tried[shelf] or not shelf:IsA("Model") then continue end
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
	local function move(frame, duration)
		if not valid() then return false end
		duration /= speed
		local tween = TweenService:Create(weld, TweenInfo.new(duration, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {C0 = frame})
		tween:Play()
		task.wait(duration + 0.03)
		tween:Cancel()
		return valid()
	end
	local function perform()
		task.wait(0.16 / speed)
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
		return create:Invoke(shelf, board.Name, cell, book:GetAttribute("ShelfBookSource"))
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
function Stocker.stockSelectedShelf(player, box, shelf, sound)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local plot = box.Parent
	local base = box:FindFirstChild("CartonBase")
	local board = shelf:FindFirstChild("Shelf1")
	if not root or not humanoid or not base or not board or not board:IsA("BasePart") then return end
	local frame = board.CFrame
	local nav = {root = root, humanoid = humanoid, plot = plot}
	local function holding()
		return player.Character == character and humanoid.Health > 0 and root.Parent == character
			and CartonCarry.holder(box) == character and box.Parent == plot and base.Parent == box
			and plot:IsDescendantOf(workspace) and tonumber(plot:GetAttribute("OwnerUserId")) == player.UserId
			and shelf.Parent == plot:FindFirstChild("PlacedFurniture") and shelf:IsDescendantOf(plot)
			and board.Parent == shelf and board.CFrame == frame and (root.Position - board.Position).Magnitude <= 8
	end
	while holding() do
		local book = nextBook(box)
		if not book then
			CartonCarry.release(character)
			return "Carton empty. All books stocked."
		end
		local row, cell = freeCell(shelf)
		if not row then return "This shelf is full. Choose another shelf." end
		if not transfer(nav, base, book, row, cell, holding, 3) then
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
	while holding() and currentBook() do
		local source = if nav.character:GetAttribute("StaffRole") == "Assistant"
			then currentBook():GetAttribute("ShelfBookSource") else nil
		local shelf = nearestShelf(furniture, nav.root.Position, tried, source)
		if not shelf then return end
		tried[shelf] = true
		if not nav:approachShelfFront(shelf, 3.25) then continue end
		local lastReach
		while holding() and shelf.Parent == furniture do
			-- Finish an in-flight placement, then help before touching the next book.
			if nav.pauseForCustomer then
				nav.pauseForCustomer()
				tried[shelf] = nil
				break
			end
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
				if nav:canWalk(nav:floors(), nav:position(), target) then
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
end

function Stocker.hasSpace(nav)
	local furniture = nav.plot:FindFirstChild("PlacedFurniture")
	return furniture and nearestShelf(furniture, nav.root.Position, {}) ~= nil
end

function Stocker.handleCarton(nav, player, box)
	local function holding()
		return nav.active() and box.Parent == nav.plot and CartonCarry.holder(box) == nav.character
	end
	task.wait(0.65)
	if holding() and nextBook(box) and (nav.inShop or nav:useEntrance(true)) then
		shelve(nav, player, box.CartonBase, holding, function()
			return nextBook(box)
		end, function()
			box:SetAttribute("DeliveryBookCount", math.max(0, box:GetAttribute("DeliveryBookCount") - 1))
		end)
	end
	local link = nav.plot:FindFirstChild("TrashCan")
	local bin = link and link.Value
	if not holding() or nextBook(box) or not bin or not nav:leave() then return end
	local target = bin.Foot.Position
	local roadX = target.X - nav.plot:GetAttribute("PlotXSign") * 3
	local goals = {}
	for _, dz in ipairs({0, -2, 2}) do
		table.insert(goals, Vector3.new(roadX, nav.y, target.Z + dz))
	end
	if not nav:walk(nav.streets, goals) or not holding() then return end
	nav:face(target)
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

local function availableReturns(model)
	local books = {}
	for _, book in ipairs(model:GetChildren()) do
		if book:IsA("BasePart") and book:GetAttribute("IsTableBook")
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

-- Keep the originals in the table save until each shelf placement succeeds.
local function collect(stack, base, book, height)
	local visual = book:Clone()
	visual:SetAttribute("IsTableBook", nil)
	for _, child in ipairs(visual:GetDescendants()) do
		if child:IsA("ClickDetector") or child:IsA("ProximityPrompt") then child:Destroy() end
	end
	local original = {book = book, visual = visual, query = book.CanQuery, alpha = {[book] = book.Transparency}}
	table.insert(stack, original)
	book:SetAttribute("CustomerHoldingBook", true)
	book.CanQuery = false
	for _, child in ipairs(book:GetDescendants()) do
		if child:IsA("Decal") then original.alpha[child] = child.Transparency end
	end
	for part in pairs(original.alpha) do part.Transparency = 1 end
	local weld = attach(visual, base, base.CFrame:ToObjectSpace(book.CFrame))
	visual.Parent = base.Parent
	local frame = CFrame.new(0, height + book.Size.Z / 2, 0) * CFrame.Angles(math.pi / 2, 0, 0)
	TweenService:Create(weld, TweenInfo.new(0.35), {C0 = frame}):Play()
	task.wait(0.4)
end

function Stocker.returnBooks(nav, player, capacity, beforeShelving)
	capacity = capacity or Stocker.capacity
	local furniture = nav.plot:FindFirstChild("PlacedFurniture")
	if not furniture then return false end
	local tables = {}
	for _, model in ipairs(furniture:GetChildren()) do
		if model:IsA("Model") and model:FindFirstChild("ReturnedBook") and #availableReturns(model) > 0 then
			table.insert(tables, model)
		end
	end
	if #tables == 0 or not Stocker.hasSpace(nav) then return false end
	if not nav.inShop and not nav:useEntrance(true) then return false end
	local chest = nav.character:FindFirstChild("UpperTorso") or nav.character:FindFirstChild("Torso")
	if not chest or not nav.active() then return false end
	-- The hand targets sit 0.24 studs above the base. Rest the stack above the palms.
	local stack, height = {}, 0.48
	local carrier = Instance.new("Model")
	carrier.Name = "StockerReturns"
	local base = Instance.new("Part")
	base.Size = Vector3.new(1, 0.1, 1.5)
	base.Transparency = 1
	attach(base, chest, CFrame.new(0, -0.6, -chest.Size.Z / 2 - 0.9))
	base.Parent = carrier
	carrier.Parent = nav.character
	local cleanupPose
	local function holding()
		return nav.active() and carrier.Parent == nav.character and #stack > 0
			and stack[#stack].book:IsDescendantOf(furniture) and furniture.Parent == nav.plot
	end
	local function run()
		for _, model in ipairs(tables) do
			if not nav.active() or #stack >= capacity then break end
			if model.Parent ~= furniture or #availableReturns(model) == 0 then continue end
			local goals = nav:approachGoals(model)
			-- Chairs can block all four sides. Also allow a diagonal approach.
			local top = model:FindFirstChild("TableTop")
			if not top then continue end
			local margin = nav.bodyWidth / 2 + 0.15
			for _, x in ipairs({-1, 1}) do
				for _, z in ipairs({-1, 1}) do
					local point = top.CFrame * Vector3.new(x * (top.Size.X / 2 + margin), 0, z * (top.Size.Z / 2 + margin))
					table.insert(goals, Vector3.new(point.X, nav.y, point.Z))
				end
			end
			if not nav:walk(nav:floors(), goals) or not nav.active() then continue end
			for _, book in ipairs(availableReturns(model)) do
				if nav.pauseForCustomer then
					nav.pauseForCustomer()
					break
				end
				if not nav.active() or #stack >= capacity then break end
				if model.Parent ~= furniture or book.Parent ~= model or book:GetAttribute("CustomerHoldingBook")
					or (book.Position - nav.root.Position).Magnitude > 6 then continue end
				nav:face(book.Position)
				if not cleanupPose then cleanupPose = BookCarry.cartonPose(nav.character, base) end
				collect(stack, base, book, height)
				height += book.Size.Z
			end
		end
		if not holding() then return false end
		if beforeShelving then beforeShelving(2) end
		shelve(nav, player, base, holding, function()
			return stack[#stack].visual
		end, function()
			table.remove(stack).book:Destroy()
		end)
		return true
	end
	local ok, result = pcall(run)
	for _, item in ipairs(stack) do
		if item.book.Parent then
			for part, alpha in pairs(item.alpha) do part.Transparency = alpha end
			item.book.CanQuery = item.query
			item.book:SetAttribute("CustomerHoldingBook", nil)
		end
	end
	if cleanupPose then cleanupPose() end
	carrier:Destroy()
	if not ok then warn("Stocker return failed", result) end
	return ok and result
end

return Stocker
