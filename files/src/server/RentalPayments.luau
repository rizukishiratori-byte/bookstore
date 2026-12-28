-- Shared by customer cleanup and the final Yen save, which can run in either order.
local RentalPayments = {}
local HttpService = game:GetService("HttpService")
RentalPayments.changed = Instance.new("BindableEvent")
local pending = {}
local previous = setmetatable({}, {__mode = "k"})
local current = setmetatable({}, {__mode = "k"})

function RentalPayments.loadNotice(player, notice)
	if type(notice) == "table" and (tonumber(notice.Customers) or 0) > 0 then
		-- Older reports were charged automatically before they were shown.
		notice.Due = notice.Due or 0
		notice.Id = notice.Id or HttpService:GenerateGUID(false)
		previous[player] = notice
	end
end

function RentalPayments.beginPayment(player)
	if current[player] then
		previous[player] = RentalPayments.snapshot(player)
		current[player] = nil
	end
end

function RentalPayments.acknowledge(player)
	previous[player] = nil
end

function RentalPayments.reset(player)
	previous[player], current[player] = nil, nil
end

-- Keep new claims separate from a report that is being paid.
function RentalPayments.snapshot(player)
	local old, new = previous[player], current[player]
	if not new then return old end
	return {
		Customers = new.Customers + (old and old.Customers or 0),
		Products = new.Products + (old and old.Products or 0),
		Total = new.Total + (old and old.Total or 0),
		Due = new.Total + (old and old.Due or 0),
		Id = new.Id,
	}
end

function RentalPayments.pay(visit, amount)
	pending[visit] = amount
	local player = visit.player
	player:SetAttribute("Yen", player:GetAttribute("Yen") + amount)
end

function RentalPayments.finish(visit)
	pending[visit] = nil
end

function RentalPayments.refund(visit, report)
	local amount = pending[visit]
	if not amount then return end
	pending[visit] = nil
	local player = visit.player
	if report then
		local summary = current[player] or {Customers = 0, Products = 0, Total = 0}
		summary.Id = HttpService:GenerateGUID(false)
		summary.Customers += 1
		summary.Products += #visit.items
		summary.Total += amount
		current[player] = summary
		return
	end
	player:SetAttribute("Yen", math.max(0, player:GetAttribute("Yen") - amount))
end

local function needsRefund(visit, amount)
	-- The final reading timer may have elapsed between polling ticks.
	return amount > 0 and not (visit.readingBookIndex == #visit.items and visit.readingEndsAt
		and os.clock() >= visit.readingEndsAt)
end

function RentalPayments.hasUnfinishedRefund(player)
	for visit, amount in pairs(pending) do
		if visit.player == player and needsRefund(visit, amount) then return true end
	end
	return false
end

function RentalPayments.refundUnfinished(player)
	local changed = false
	for visit, amount in pairs(pending) do
		if visit.player == player then
			if not needsRefund(visit, amount) then
				RentalPayments.finish(visit)
			else
				RentalPayments.refund(visit, true)
				changed = true
			end
		end
	end
	if changed then RentalPayments.changed:Fire(player) end
end

return RentalPayments
