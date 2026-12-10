local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local weeklyMagazineName = "Japan Life " .. utf8.char(0x2014) .. " Weekly Magazine"
local products = {
	[weeklyMagazineName] = {Price = 2400, Source = "MagazineCover"},
	["Morning Sun Newspaper"] = {Price = 2400, Source = "Newspaper"},
	["Tokyo Times"] = {Price = 3000, Source = "TokyoTimesNewspaper"},
	["Mainichi News"] = {Price = 4200, Source = "MainichiNewspaper"},
}
local packQuantity = 12
local maxOrderQuantity = 1200
local maxBookTypesPerOrder = 4
local orderLocks = {}

local cartonCellWidth = 0.15
local cartonWidth = 2
local cartonDepth = 2
local cartonGridColumns = 12
local cartonGridRows = 2
local cartonCellCount = cartonGridColumns * cartonGridRows

local orderFunction = ReplicatedStorage:FindFirstChild("OrderBookProduct")
if not orderFunction then
	orderFunction = Instance.new("RemoteFunction")
	orderFunction.Name = "OrderBookProduct"
	orderFunction.Parent = ReplicatedStorage
end

local function normalizeOrderRequest(itemNameOrItems, quantity)
	local requestedItems = {}
	if type(itemNameOrItems) == "string" then
		table.insert(requestedItems, {Name = itemNameOrItems, Quantity = quantity})
	elseif type(itemNameOrItems) == "table" then
		for _, item in ipairs(itemNameOrItems) do
			if type(item) ~= "table" then
				return nil, "Invalid order item."
			end
			table.insert(requestedItems, {Name = item.Name, Quantity = item.Quantity})
		end
	else
		return nil, "Invalid order request."
	end
	if #requestedItems == 0 or #requestedItems > maxBookTypesPerOrder then
		return nil, "Your order is empty or contains too many book types."
	end

	local seen = {}
	local normalized = {}
	local totalCost = 0
	local totalQuantity = 0
	for _, item in ipairs(requestedItems) do
		local product = products[item.Name]
		local itemQuantity = tonumber(item.Quantity)
		if not product or not itemQuantity or itemQuantity % 1 ~= 0
			or itemQuantity < packQuantity or itemQuantity > maxOrderQuantity
			or itemQuantity % packQuantity ~= 0 then
			return nil, "Order quantity must be 12, 24, 36, and so on."
		end
		if seen[item.Name] then
			return nil, "Each book can only appear once in an order."
		end
		seen[item.Name] = true
		table.insert(normalized, {
			Name = item.Name,
			Quantity = itemQuantity,
			Product = product,
		})
		totalQuantity += itemQuantity
		totalCost += product.Price * (itemQuantity / packQuantity)
	end
	return normalized, totalCost, totalQuantity
end

local function getPlayerPlot(player)
	local land = Workspace:FindFirstChild("LandLayout")
	local plotNumber = tonumber(player:GetAttribute("ClaimedPlot"))
	local plot = land and plotNumber and land:FindFirstChild("Land1Plot" .. tostring(plotNumber))
	if not plot or tonumber(plot:GetAttribute("OwnerUserId")) ~= player.UserId then
		return nil
	end
	return land, plot
end

local function getCellCoordinates(cell)
	local row = math.floor((cell - 1) / cartonGridColumns)
	local column = (cell - 1) % cartonGridColumns
	local x = -cartonWidth / 2 + (row + 0.5) * (cartonWidth / cartonGridRows)
	local gridDepth = cartonGridColumns * cartonCellWidth
	local z = -gridDepth / 2 + (column + 0.5) * cartonCellWidth
	return x, z
end

local function getCartonTemplate()
	local productArea = Workspace:FindFirstChild("Book Products Area")
	local carton = productArea and productArea:FindFirstChild("JapaneseBookCarton")
	local assets = ReplicatedStorage:FindFirstChild("ShelfBookAssets")
	if not carton or not carton:IsA("Model") or not assets then
		return nil
	end
	return carton, assets
end

local function getCartonSpawnFrame(player, plot, land, template, cartonNumber)
	local landOrigin = land:GetAttribute("LandOrigin")
	local plotXSign = tonumber(plot:GetAttribute("PlotXSign"))
	local gateFrontX = tonumber(plot:GetAttribute("PlotGateFrontX"))
	local gateCenterZ = tonumber(plot:GetAttribute("PlotGateCenterZ"))
	local square1 = plot:FindFirstChild("Square1")
	local floor = square1 and square1:FindFirstChild("SquareFloor")
	if typeof(landOrigin) ~= "Vector3" or not plotXSign or not gateFrontX or not gateCenterZ
		or not floor or not floor:IsA("BasePart") then
		return nil
	end

	-- The first carton sits road-side of the owned plot's entrance. Extra cartons
	-- form neat rows from the entrance into the plot without overlapping.
	local cartonsPerRow = 8
	local spacing = 2.5
	local cartonIndex = cartonNumber - 1
	local row = math.floor(cartonIndex / cartonsPerRow)
	local column = cartonIndex % cartonsPerRow
	local cartonSize = template:GetExtentsSize()
	local roadSideX = landOrigin.X + gateFrontX - plotXSign * (cartonSize.X / 2 + 0.15)
	local plotCenterX = tonumber(plot:GetAttribute("PlotCenterX"))
	local plotWidth = tonumber(plot:GetAttribute("PlotWidth"))
	if not plotCenterX or not plotWidth then
		return nil
	end
	local farInsideX = plotCenterX + plotXSign * (plotWidth / 2 - cartonSize.X / 2 - 1)
	local x = math.clamp(
		roadSideX + row * spacing * plotXSign,
		math.min(roadSideX, farInsideX),
		math.max(roadSideX, farInsideX)
	)
	local z = landOrigin.Z + gateCenterZ + column * spacing * plotXSign
	local y = floor.Position.Y + floor.Size.Y / 2
	return CFrame.new(x, y, z)
end

local function createDeliveryCarton(player, plot, land, template, assets, cartonNumber, books)
	local spawnFrame = getCartonSpawnFrame(player, plot, land, template, cartonNumber)
	if not spawnFrame then
		return nil, "Your delivery area is still loading. Try again."
	end
	local carton = template:Clone()
	carton.Name = "BookDeliveryCarton_" .. tostring(cartonNumber)
	carton:SetAttribute("IsDeliveryCarton", true)
	carton:SetAttribute("DeliveryOwnerUserId", player.UserId)
	carton:SetAttribute("DeliveryCartonNumber", cartonNumber)
	carton:SetAttribute("DeliveryBookCount", #books)
	for _, child in ipairs(carton:GetChildren()) do
		if child:GetAttribute("IsCartonBook") == true then
			child:Destroy()
		end
	end
	local base = carton:FindFirstChild("CartonBase")
	if not base or not base:IsA("BasePart") then
		carton:Destroy()
		return nil, "The delivery carton is unavailable. Try again."
	end
	base.CanQuery = true
	carton:PivotTo(spawnFrame * CFrame.new(0, base.Size.Y / 2, 0))
	carton.Parent = plot

	for cell, product in ipairs(books) do
		local source = assets:FindFirstChild(product.Source)
		if not source or not source:IsA("BasePart") then
			carton:Destroy()
			return nil, "A book design is unavailable. Try again."
		end
		local x, z = getCellCoordinates(cell)
		local book = source:Clone()
		book.Name = "CartonBook_" .. tostring(cell)
		for _, descendant in ipairs(book:GetDescendants()) do
			if descendant:IsA("BillboardGui") then
				descendant:Destroy()
			end
		end
		book.Anchored = true
		book.CanCollide = false
		book.CanTouch = false
		book.CanQuery = true
		book.Massless = true
		book.CFrame = base.CFrame
			* CFrame.new(x, base.Size.Y / 2 + book.Size.Y / 2, z)
			* CFrame.Angles(0, math.rad(180), 0)
		book:SetAttribute("IsCartonBook", true)
		book:SetAttribute("IsDeliveryCartonBook", true)
		book:SetAttribute("CartonCell", cell)
		book:SetAttribute("ShelfBookSource", product.Source)
		book:SetAttribute("DeliveryOwnerUserId", player.UserId)
		book.Parent = carton
	end
	return carton
end

local function createDelivery(player, items, totalQuantity)
	local land, plot = getPlayerPlot(player)
	if not plot then
		return false, "Claim your plot before ordering books."
	end
	local template, assets = getCartonTemplate()
	if not template then
		return false, "The delivery carton is still loading. Try again."
	end
	local spawnedCartons = {}
	local itemIndex = 1
	local remainingForItem = items[1].Quantity
	local cartonNumber = 0
	while itemIndex <= #items do
		cartonNumber += 1
		local books = {}
		while #books < cartonCellCount and itemIndex <= #items do
			table.insert(books, {Source = items[itemIndex].Product.Source})
			remainingForItem -= 1
			if remainingForItem <= 0 then
				itemIndex += 1
				remainingForItem = if items[itemIndex] then items[itemIndex].Quantity else 0
			end
		end
		local carton, message = createDeliveryCarton(
			player,
			plot,
			land,
			template,
			assets,
			cartonNumber,
			books
		)
		if not carton then
			for _, spawnedCarton in ipairs(spawnedCartons) do
				spawnedCarton:Destroy()
			end
			return false, message
		end
		table.insert(spawnedCartons, carton)
	end
	return true, "Delivered " .. tostring(totalQuantity) .. " books in " .. tostring(cartonNumber) .. " cartons."
end

orderFunction.OnServerInvoke = function(player, itemNameOrItems, quantity)
	if orderLocks[player.UserId] then
		return false, "Please wait for your current order to finish."
	end
	orderLocks[player.UserId] = true
	local function finish(success, message)
		orderLocks[player.UserId] = nil
		return success, message
	end

	local items, totalCost, totalQuantity = normalizeOrderRequest(itemNameOrItems, quantity)
	if not items then
		return finish(false, totalCost)
	end
	local yen = tonumber(player:GetAttribute("Yen"))
	if not yen then
		return finish(false, "Your Yen balance is unavailable.")
	end
	if yen < totalCost then
		return finish(false, "Not enough Yen.")
	end
	local delivered, message = createDelivery(player, items, totalQuantity)
	if not delivered then
		return finish(false, message)
	end
	player:SetAttribute("Yen", yen - totalCost)
	return finish(true, message)
end

Players.PlayerRemoving:Connect(function(player)
	orderLocks[player.UserId] = nil
end)
