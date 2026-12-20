local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local remote = Instance.new("RemoteEvent")
remote.Name = "CustomerCheckoutReceipt"

local names = {
	Newspaper = "Morning Sun Newspaper",
	MagazineCover = "Japan Life — Weekly Magazine",
	TokyoTimesNewspaper = "Tokyo Times",
	MainichiNewspaper = "Mainichi News",
}

local queues = {}
local monitorWarnings = setmetatable({}, {__mode = "k"})
local sequence = 0
local Checkout = {}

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
				price = if renting then item.price / 2 else item.price,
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

-- Each counter has its own front customer. The player has one receipt UI.
local function selectCounter(player, queue)
	local first = queue[1]
	if not first or first.requested or (first.open and nearby(player, first)) then return end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not root then return end
	local best, distance = 1, math.huge
	for index, order in ipairs(queue) do
		if not order.counterTop.Parent then continue end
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

function Checkout.waitForPrint(visit, renting, counterTop, valid)
	local player = visit.player
	local order = { visit = visit, receipt = makeReceipt(visit, renting), counterTop = counterTop }
	local queue = queues[player] or {}
	queues[player] = queue
	table.insert(queue, order)
	updateCounterMonitor(counterTop, "AWAITING PAYMENT", order.receipt.total)
	while not order.cancelled and valid() do
		selectCounter(player, queue)
		if queue[1] == order then
			if order.requested then return order.receipt.total end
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
	local queue = queues[player]
	local order = queue and queue[1]
	if order and order.visit == visit then
		order.paid = true
		updateCounterMonitor(order.counterTop, "PAID", order.receipt.total)
		remote:FireClient(player, "Printed", order.receipt.id)
		Checkout.cancel(visit)
	end
end

return Checkout
