-- Real orders keep their display models separate from inventory until the courier receives a signature.
local Worker = require(script.Parent:WaitForChild("DeliveryWorker"))
local Unload = {}

-- Staff claim a delivery between tasks, after releasing any stock they held.
local jobs = {}

local function eligible(player, folder, model)
	local role = model:GetAttribute("StaffRole")
	return model.Parent == folder and model:GetAttribute("StaffOwnerId") == player.UserId
		and role == "Receiver" and model:GetAttribute("ClockedIn")
		and not model:GetAttribute("Leaving") and model:FindFirstChild("HumanoidRootPart") ~= nil
		and model:FindFirstChild("Humanoid") ~= nil and model.Humanoid.Health > 0
end

Unload.boardPassenger = Worker.boardPassenger
Unload.createRider = Worker.createRider

-- Reserve one place for a Receiver. Staff keep their normal navigation and finish
-- any held stock before walking to the rear of the delivery vehicle.
function Unload.pending(player, model)
	local job = jobs[player]
	if not job or job.failed[model] or not eligible(player, job.folder, model) then return false end
	local role = model:GetAttribute("StaffRole")
	return not job.claims[role]
end

function Unload.tryWork(player, nav)
	local model = nav.character
	if not Unload.pending(player, model) then return false end
	local job = jobs[player]
	local role = model:GetAttribute("StaffRole")
	job.claims[role] = model
	model:SetAttribute("CartonActivity", "Unloading books")
	local ok, err = pcall(function()
		if not nav:leave() or jobs[player] ~= job then return end
		local function point(x, z)
			local pos = (job.home * CFrame.new(job.side * x, 0, z)).Position
			return Vector3.new(pos.X, nav.y, pos.Z)
		end
		-- Walk alongside the body instead of crossing through the cargo bay.
		local offset = 3.7
		local goal = point(offset, 3.4)
		local route = table.clone(nav)
		route.active = function() return jobs[player] == job and nav.active() end
		if job.base:PointToObjectSpace(nav:position()).Z < job.rear then
			route:walk(nav.streets, {point(5, -job.rear), point(6.5, -job.rear)})
		end
		route:walk(nav.streets, {goal, point(offset, 1.5), point(offset, 0)})
		if not route.active() or (nav:position() - goal).Magnitude > 5 then return end
		nav:face(job.home.Position)
		job.ready[role] = model
		-- A shift ending during a carry must not start the punch-out walk mid-drop.
		while jobs[player] == job and (job.carrying == model or nav.active()) do task.wait(.1) end
	end)
	model:SetAttribute("CartonActivity", nil)
	job.failed[model] = true
	job.claims[role], job.ready[role] = nil, nil
	if not ok then warn("Staff unloading route failed", err) end
	return true
end

local function requestStaff(player, plot, base, rear, home, side)
	local folder = plot:FindFirstChild("BookstoreStaff")
	if not folder then return end
	local job = {
		folder = folder,
		base = base, rear = rear, home = home, side = side,
		claims = {}, ready = {}, failed = {},
	}
	jobs[player] = job
	return job
end

local function nextHelper(player, job)
	local model = job.ready.Receiver
	if model and eligible(player, job.folder, model) then return model end
end

local function doors(vehicle, base, opening, active)
	local left, right = vehicle.LeftRearDoor, vehicle.RightRearDoor
	local function swing(door, amount)
		local hinge = base * door:GetAttribute("ClosedHinge")
		-- Stop parallel to the truck so an open leaf stays out of the curb lane.
		local angle = math.clamp(door:GetAttribute("Swing"), -math.pi/2, math.pi/2)
		door:PivotTo(hinge * CFrame.Angles(0, amount * angle, 0))
	end
	Worker.animate(vehicle, 1, function(t)
		local fraction = if opening then t else 1 - t
		swing(left, fraction)
		swing(right, fraction)
	end, active)
end

function Unload.prepareVisual(box)
	box:SetAttribute("IsDeliveryCarton", nil)
	box:SetAttribute("DeliveryReceived", nil)
	for _, part in ipairs(box:GetDescendants()) do
		if part:GetAttribute("IsCartonGridVisual") then
			part:Destroy()
		elseif part:IsA("BasePart") then
			part.Anchored = true
			part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
		end
	end
end

function Unload.play(vehicle, cargo, crew, slots, active, makeVisual, landed, player, plot, unloaded, beginUnloading, pathBlocked)
	local bike = crew.bikeSeat ~= nil
	local base = vehicle:GetPivot()
	local rear = 0
	if bike then
		local rack = vehicle.RearBasket:GetPivot()
		local road = plot.Parent.MainRoad
		local ground = Vector3.new(rack.X, road.Position.Y + road.Size.Y / 2, rack.Z)
		-- Align the walking aisle with the road, independent of the basket mesh.
		base = CFrame.lookAt(ground, ground + Vector3.zAxis * plot:GetAttribute("PlotXSign"))
	else
		local bumper = vehicle.TailBar
		rear = base:PointToObjectSpace(bumper.Position).Z + bumper.Size.Z/2
	end

	local staging = Instance.new("Folder")
	staging.Name = "UnloadingCartons"
	staging.Parent = vehicle
	local boxes = {}
	for index = 1, #slots do
		local box = cargo:FindFirstChild("Carton" .. index)
		if not box then
			-- Older saved orders may exceed the current two-deck display capacity.
			box = makeVisual(index)
			if not box then return false end
			Unload.prepareVisual(box)
			box:PivotTo(base * CFrame.new(0, 1.84, rear + 1.35))
		end
		box.Parent = staging
		boxes[index] = box
	end
	cargo:Destroy()

	-- The worker removes the highest numbered box first, filling the far end first.
	table.sort(slots, function(a, b)
		local left = base:PointToObjectSpace(a.Position)
		local right = base:PointToObjectSpace(b.Position)
		if math.abs(left.Z - right.Z) > .01 then return left.Z > right.Z end
		return math.abs(left.X) < math.abs(right.X)
	end)
	local home = base * CFrame.new(0, 0, if bike then 4.25 else rear + 4.7)
	local side = if base:PointToObjectSpace(slots[1].Position).X < 0 then -1 else 1
	local job = if unloaded then nil else requestStaff(player, plot, base, rear, home, side)
	local delivery = {slots = slots, active = active, landed = landed, crew = crew, unloaded = unloaded}
	local waiting = {}
	function delivery.blocked(worker, blocked)
		waiting[worker] = blocked or nil
		pathBlocked(next(waiting) ~= nil)
	end
	function delivery.openDoors()
		beginUnloading()
		if vehicle:FindFirstChild("LeftRearDoor") then doors(vehicle, base, true, active) end
	end
	function delivery.helper(lastCarton)
		if not job then return end
		local model = nextHelper(player, job)
		-- Give staff already walking out a short chance to help with small orders.
		local deadline = os.clock() + 4
		while lastCarton and not model and next(job.claims) and active() and os.clock() < deadline do
			task.wait(.1)
			model = nextHelper(player, job)
		end
		if model then job.carrying = model end
		return model
	end
	function delivery.finished(model, failed)
		job.carrying = nil
		if failed then
			job.failed[model] = true
			local role = model:GetAttribute("StaffRole")
			if role and job.ready[role] == model then job.ready[role] = nil end
		end
	end
	function delivery.closeDoors()
		if vehicle:FindFirstChild("LeftRearDoor") then doors(vehicle, base, false, active) end
	end
	local ok, board = pcall(Worker.run, vehicle, base, rear, boxes, crew.worker, nil, delivery)
	-- Keep the receiver here until the courier is ready to sign.
	if jobs[player] == job then jobs[player] = nil end
	if not active() then return nil end
	if not ok then
		warn("Delivery interrupted", board)
		return nil
	end
	return board
end

return Unload
