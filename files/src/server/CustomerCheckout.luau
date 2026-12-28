local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Cashier = require(script.Parent:WaitForChild("Cashier"))
local cashierSeconds = 3

local remote = Instance.new("RemoteEvent")
remote.Name = "CustomerCheckoutReceipt"

local cashierBooks = Instance.new("RemoteEvent")
cashierBooks.Name = "CashierBooks"
cashierBooks.Parent = ReplicatedStorage

local queues = {}
local monitorWarnings = setmetatable({}, {__mode = "k"})
local sequence = 0
local Checkout = {}

-- All amounts are yen. Orders are in whole boxes of 12 books.
local packQuantity = 12
local prices = {
	["Magazines"] = {UnitCost = 620, Selling = 800, Rental = 160},
	["Newspapers"] = {UnitCost = 120, Selling = 160, Rental = 40},
	["Children's Books & Picture Books"] = {UnitCost = 1090, Selling = 1400, Rental = 280},
	["Illustrated Encyclopedias"] = {UnitCost = 1720, Selling = 2200, Rental = 440},
	["Study Guides & Textbooks"] = {UnitCost = 1330, Selling = 1700, Rental = 340},
	["Pocket Paperbacks"] = {UnitCost = 580, Selling = 750, Rental = 150},
	["Manga"] = {UnitCost = 470, Selling = 600, Rental = 120},
	["Novels / Fiction"] = {UnitCost = 1250, Selling = 1600, Rental = 320},
	["Light Novels"] = {UnitCost = 620, Selling = 800, Rental = 160},
	["Historical Fiction"] = {UnitCost = 1400, Selling = 1800, Rental = 360},
	["Classical Literature"] = {UnitCost = 700, Selling = 900, Rental = 180},
	["Practical / How-To Books"] = {UnitCost = 1170, Selling = 1500, Rental = 300},
	["Business & Self-Help"] = {UnitCost = 1290, Selling = 1650, Rental = 330},
	["History & Humanities"] = {UnitCost = 1560, Selling = 2000, Rental = 400},
	["Science & Technology"] = {UnitCost = 1870, Selling = 2400, Rental = 480},
	["Art & Photography"] = {UnitCost = 2500, Selling = 3200, Rental = 640},
}
for _, price in pairs(prices) do
	price.BoxCost = price.UnitCost * packQuantity
end

-- Only titles with physical book assets can be delivered.
local products = {
	["Journey Japan"] = {Source = "JourneyJapan", Type = "Magazines"},
	["Gourmet Nippon"] = {Source = "GourmetNippon", Type = "Magazines"},
	["Japan Life — Weekly Magazine"] = {Source = "MagazineCover", Type = "Magazines"},
	["Morning Sun Newspaper"] = {Source = "Newspaper", Type = "Newspapers"},
	["Tokyo Times"] = {Source = "TokyoTimesNewspaper", Type = "Newspapers"},
	["Mainichi News"] = {Source = "MainichiNewspaper", Type = "Newspapers"},
}
for _, title in ipairs(require(script.Parent.BookCarry).AgeSpecificBooks or {}) do
	products[title.Name] = {Source = title.Source, Type = title.Type}
end
local bySource, names, categories = {}, {}, {}
for title, product in pairs(products) do
	prices[title] = prices[product.Type]
	bySource[product.Source] = prices[title]
	names[product.Source] = title
	categories[product.Source] = product.Type
end

Checkout.BookPrices = {
	PackQuantity = packQuantity, ByName = prices, BySource = bySource, Products = products,
	TitleBySource = names, CategoryBySource = categories,
}

local function formatYen(amount)
	local digits = tostring(math.floor(amount))
	local grouped = digits:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
	return utf8.char(165) .. grouped
end

local function updateCounterMonitor(counterTop, status, total)
	local counter = counterTop and counterTop.Parent
	local surface = counter and counter:FindFirstChild("CheckoutMonitorSurface", true)
	local display = surface and surface:FindFirstChild("MonitorDisplay")
	local totalLabel = display and display:FindFirstChild("CheckoutMonitorTotal")
	local statusLabel = display and display:FindFirstChild("CheckoutMonitorStatus")
	if not totalLabel or not totalLabel:IsA("TextLabel")
		or not statusLabel or not statusLabel:IsA("TextLabel") then
		if counter and not monitorWarnings[counter] then
			monitorWarnings[counter] = true
			warn("Checkout monitor display is missing from " .. counter:GetFullName())
		end
		return
	end
	totalLabel.Text = formatYen(total or 0)
	statusLabel.Text = status
end

local function makeReceipt(visit, renting)
	sequence += 1
	local receipt = {
		id = sequence, orderType = if renting then "Rent" else "Buy",
		customer = visit.profile.name, lines = {}, total = 0,
	}
	local bySource = {}
	for _, item in ipairs(visit.items) do
		local source = item.book:GetAttribute("ShelfBookSource")
		local line = bySource[source]
		if not line then
			line = {
				product = names[source] or source, qty = 0,
				price = if renting then item.prices.Rental else item.prices.Selling,
			}
			bySource[source] = line
			table.insert(receipt.lines, line)
		end
		line.qty += 1
		receipt.total += line.price
	end
	return receipt
end

local interactionDistance = 10

local function nearby(player, order)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	return root and order.counterTop.Parent
		and (root.Position - order.counterTop.Position).Magnitude <= interactionDistance
end

local function close(player, order)
	if not order.waiting then return end
	order.waiting = false
	order.open = false
	if player.Parent == Players then remote:FireClient(player, "Close") end
end

-- Only send display data. The reserved books stay in the customer's visit.
local function showCashierBooks(order, duration)
	local visit = order.visit
	local belt = order.counterTop.Parent:FindFirstChild("CheckoutBelt")
	local held = visit.carried and visit.carried:FindFirstChild("BookVisual")
	if not belt or not held then return end
	local sources = {}
	for _, item in ipairs(visit.items) do
		table.insert(sources, item.book:GetAttribute("ShelfBookSource"))
	end
	cashierBooks:FireAllClients(order.receipt.id, belt, held, order.cashier, sources,
		workspace:GetServerTimeNow(), duration)
	order.showingBooks = true
end

-- Each counter has its own front customer. The player has one receipt UI.
local function selectCounter(player, queue)
	local first = queue[1]
	if not first or first.requested or (first.open and nearby(player, first)) then return end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not root then return end
	local best, distance = 1, math.huge
	for index, order in ipairs(queue) do
		if order.cashier or not order.counterTop.Parent then continue end
		local gap = (root.Position - order.counterTop.Position).Magnitude
		if gap <= interactionDistance and gap < distance then
			best, distance = index, gap
		end
	end
	if best ~= 1 then
		close(player, first)
		queue[1], queue[best] = queue[best], first
	end
end

function Checkout.cancel(visit)
	local player = visit.player
	local queue = queues[player]
	if not queue then return end
	for index, order in ipairs(queue) do
		if order.visit == visit then
			if order.showingBooks then
				-- Only a completed sale sends the register's sound source.
				cashierBooks:FireAllClients(order.receipt.id, if order.paid and order.cashier then order.counterTop else nil)
			end
			if not order.paid then
				updateCounterMonitor(order.counterTop, "READY", 0)
			end
			order.cancelled = true
			table.remove(queue, index)
			if #queue == 0 then queues[player] = nil end
			close(player, order)
			return
		end
	end
end

-- The client only supplies the displayed ticket number. Commit in the
-- customer's own task so inventory and payment change together.
remote.OnServerEvent:Connect(function(player, action, id)
	local queue = queues[player]
	local order = queue and queue[1]
	if not order or order.requested then return end
	if action == "Ready" then
		-- Refresh the prompt if the client loaded after the customer arrived.
		close(player, order)
		return
	end
	if not order.waiting or order.receipt.id ~= id then return end
	if not nearby(player, order) then
		close(player, order)
		return
	end
	if action == "Open" and not order.open then
		order.open = true
		remote:FireClient(player, "Show", order.receipt)
	elseif action == "Print" and order.open then
		order.requested = true
	end
end)
remote.Parent = ReplicatedStorage

function Checkout.waitForPrint(visit, renting, counterTop, valid, approachBelt)
	local player = visit.player
	local order = { visit = visit, receipt = makeReceipt(visit, renting), counterTop = counterTop }
	local queue = queues[player] or {}
	queues[player] = queue
	table.insert(queue, order)
	updateCounterMonitor(counterTop, "AWAITING PAYMENT", order.receipt.total)
	while not order.cancelled and valid() do
		-- Both paths finish in this visit's payment code. Never credit yen here.
		if order.requested or (order.cashier and os.clock() >= order.finishAt) then
			-- Manual receipts also need a visible stack before the customer walks over.
			if order.requested and not order.showingBooks then
				showCashierBooks(order, 1)
				if order.showingBooks then task.wait(0.8) end
			end
			if order.cancelled or not valid() or not approachBelt() or order.cancelled or not valid() then break end
			if order.showingBooks then
				cashierBooks:FireAllClients(order.receipt.id, "Pickup")
				task.wait(0.7)
			end
			if order.cancelled or not valid() then break end
			return order.receipt.total
		end
		local cashier = if visit.tutorial then nil else Cashier.atCounter(counterTop)
		if cashier ~= order.cashier then
			if order.showingBooks then cashierBooks:FireAllClients(order.receipt.id) end
			order.showingBooks = false
			order.cashier = cashier
			if cashier then
				close(player, order)
				order.finishAt = os.clock() + cashierSeconds
				updateCounterMonitor(counterTop, "PROCESSING", order.receipt.total)
				showCashierBooks(order, cashierSeconds)
			else
				updateCounterMonitor(counterTop, "AWAITING PAYMENT", order.receipt.total)
			end
		end
		if cashier then
			task.wait(0.1)
			continue
		end
		selectCounter(player, queue)
		if queue[1] == order then
			if not nearby(player, order) then
				close(player, order)
			elseif not order.waiting then
				order.waiting = true
				remote:FireClient(player, "Waiting", order.receipt.id, counterTop, interactionDistance)
			end
		end
		task.wait(0.1)
	end
	Checkout.cancel(visit)
	return nil
end

function Checkout.paid(visit)
	local player = visit.player
	-- Staffed counters can finish independently of the player's selected receipt.
	for _, order in ipairs(queues[player] or {}) do
		if order.visit ~= visit then continue end
		order.paid = true
		updateCounterMonitor(order.counterTop, "PAID", order.receipt.total)
		if not order.cashier then remote:FireClient(player, "Printed", order.receipt.id) end
		Checkout.cancel(visit)
		return
	end
end

return Checkout
