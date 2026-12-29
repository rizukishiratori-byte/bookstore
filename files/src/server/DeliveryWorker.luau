-- Shared by the interactive showroom and plot deliveries.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local PhysicsService = game:GetService("PhysicsService")
local BookCarry = require(script.Parent:WaitForChild("BookCarry"))
local Navigation = require(script.Parent:WaitForChild("CustomerNavigation"))
local Worker = {}

function Worker.create(templateKey)
	local templates = ReplicatedStorage:WaitForChild("BookstoreStaffTemplates", 5)
	if templates then
		local key = templates:GetAttribute(templateKey or "ShowroomReceiver")
		local source = key and templates:WaitForChild(key, 4)
		if source then return source:Clone() end
		for _, rig in ipairs(templates:GetChildren()) do
			if rig.Name:find("Receiver") or rig.Name:find("Stocker") then return rig:Clone() end
		end
	end
	-- Avatar assets can be unavailable during Studio testing.
	local description = Instance.new("HumanoidDescription")
	description.TorsoColor = Color3.fromRGB(234, 111, 29)
	description.LeftLegColor = Color3.fromRGB(48, 54, 70)
	description.RightLegColor = description.LeftLegColor
	local rig = game:GetService("Players"):CreateHumanoidModelFromDescriptionAsync(description, Enum.HumanoidRigType.R15)
	description:Destroy()
	return rig
end

function Worker.animate(truck, duration, update, active)
	local start = os.clock()
	while truck.Parent and (not active or active()) do
		local t = math.min(1, (os.clock() - start) / duration)
		update(t*t*(3-2*t))
		if t == 1 then return end
		task.wait(1/30)
	end
	error("Unloading interrupted")
end

function Worker.createRider()
	return Worker.create(if math.random(2) == 1 then "ShowroomReceiver" else "DeliveryGirl")
end

local function crewLabel(worker, isDriver, visible)
	local head = worker.Head
	local tag = Instance.new("BillboardGui")
	tag.Name = "StaffLabel"
	tag.Adornee = head
	tag.StudsOffsetWorldSpace = Vector3.new(0, head.Size.Y / 2 + 1.85, 0)
	tag.Size = UDim2.fromOffset(182, 48)
	tag.MaxDistance = 55
	tag.LightInfluence = 0
	tag.Enabled = visible

	local role = Instance.new("TextLabel")
	role.Name = "StaffRole"
	role.AnchorPoint = Vector2.new(0.5, 0)
	role.Position = UDim2.fromScale(0.5, 0)
	role.Size = UDim2.fromOffset(124, 22)
	role.BackgroundColor3 = Color3.fromRGB(132, 78, 175)
	role.BorderSizePixel = 0
	role.Font = Enum.Font.GothamBold
	role.TextSize = 14
	role.Text = if isDriver then "Driver" elseif worker:GetAttribute("StaffGender") == "Female" then "Delivery Girl" else "Delivery Boy"
	role.TextColor3 = Color3.new(1, 1, 1)
	Instance.new("UICorner", role).CornerRadius = UDim.new(0.5, 0)
	role.Parent = tag
	local status = role:Clone()
	status.Name = "WorkStatus"
	status.Position = UDim2.new(0.5, 0, 0, 26)
	status.Size = UDim2.fromOffset(182, 22)
	status.BackgroundColor3 = Color3.fromRGB(24, 28, 42)
	status.BackgroundTransparency = 0.55
	status.Font = Enum.Font.GothamMedium
	status.TextSize = 13
	status.Text = if isDriver then "Driving" else "Unloading books"
	status.Visible = false
	status:AddTag("StaffWorkStatus")
	status.Parent = tag
	tag.Parent = head
	return tag, status
end

local function protectCrewPart(part)
	if not part:IsA("BasePart") then return end
	part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
	-- Use the same player collision exclusions as shop staff, even if an
	-- avatar update restores collision on a body part.
	if PhysicsService:IsCollisionGroupRegistered("BookstoreCustomers") then
		part.CollisionGroup = "BookstoreCustomers"
	end
end

local function prepareRig(worker, name)
	worker.Archivable = false
	worker.Name = name
	worker.HumanoidRootPart.Anchored = true
	local humanoid = worker.Humanoid
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.AutoRotate = false
	humanoid.EvaluateStateMachine = false
	local shield = Instance.new("ForceField")
	shield.Name = "DeliveryProtection"
	shield.Visible = false
	shield.Parent = worker
	worker.DescendantAdded:Connect(protectCrewPart)
	for _, part in ipairs(worker:GetDescendants()) do protectCrewPart(part) end
end

local function loopAnimation(worker, id)
	local humanoid = worker.Humanoid
	local animator = humanoid:FindFirstChildOfClass("Animator") or Instance.new("Animator", humanoid)
	local animation = Instance.new("Animation")
	animation.AnimationId = id
	local loaded, track = pcall(animator.LoadAnimation, animator, animation)
	animation:Destroy()
	if loaded then
		track.Looped = true
		return track
	end
end

local seatOffset = CFrame.new(0, .71, -.1)
local sitAnimation = "rbxassetid://2506281703"
function Worker.boardPassenger(vehicle, rider, bikeSeat, setBikePose)
	local worker = rider or Worker.create()
	local driverStatus
	if not bikeSeat then
		local driver = Worker.create(if math.random(2) == 1 then "DeliveryDriver" else "DeliveryGirl")
		prepareRig(driver, "DeliveryDriver")
		driver.HumanoidRootPart.CFrame = vehicle.DriverSeat.CFrame * seatOffset
		local driverTag
		driverTag, driverStatus = crewLabel(driver, true, false)
		local driverRoot, seat = driver.HumanoidRootPart, vehicle.DriverSeat
		-- This rig is positioned directly, so Humanoid.SeatPart is never set.
		driverRoot:GetPropertyChangedSignal("CFrame"):Connect(function()
			driverTag.Enabled = (driverRoot.Position - seat.Position).Magnitude > 3
		end)
		driver.Parent = vehicle
		local drive = loopAnimation(driver, sitAnimation)
		if drive then drive:Play(0) end
	end
	prepareRig(worker, if rider then "BookDeliveryPerson" else "DeliveryPassenger")
	local label, status = crewLabel(worker, false, bikeSeat ~= nil)
	local function setStatus(activity, driving)
		status.Text = activity
		if driverStatus then driverStatus.Text = driving or activity end
	end
	local root = worker.HumanoidRootPart
	root.CFrame = if bikeSeat then bikeSeat.CFrame * CFrame.new(0, 2, 0) else vehicle.PassengerSeat.CFrame * seatOffset
	worker.Parent = vehicle
	local sit = loopAnimation(worker, sitAnimation)
	local function seated(sitting, fade)
		label.Enabled = bikeSeat ~= nil or not sitting
		if setBikePose then setBikePose(sitting) end
		if not sit then return end
		if sitting then sit:Play(fade) else sit:Stop(fade) end
	end
	seated(true, 0)
	return {worker = worker, seated = seated, bikeSeat = bikeSeat, setStatus = setStatus}
end

local grip = CFrame.new(0, -.32, -1.85)
local function motion(worker, truck, active, hold, delivery)
	hold = hold or grip
	local root = worker.HumanoidRootPart
	local walk = loopAnimation(worker, "rbxassetid://507777826")
	local function travel(goal, box)
		local start = root.CFrame
		local distance = (start.Position - goal.Position).Magnitude
		local duration = math.max(.26, distance/(if active then 9 else 6))
		local elapsed, last = 0, os.clock()
		local function ground(point)
			return Vector3.new(point.X, delivery.slots[1].Y, point.Z)
		end
		local blocked = false
		while elapsed < duration do
			if not truck.Parent or (active and not active()) then
				if blocked then delivery.blocked(worker, false) end
				error("Unloading interrupted")
			end
			local now = os.clock()
			-- Scripted rigs are anchored. Check the remaining walk even if a
			-- player sets down a carton after the courier has started moving.
			if delivery and distance > .01 and not Navigation.cartonsClear(ground(root.Position), ground(goal.Position)) then
				if not blocked then
					blocked = true
					if walk and walk.IsPlaying then walk:Stop(.1) end
					delivery.blocked(worker, true)
				end
				task.wait(.2)
				last = os.clock()
				continue
			end
			if blocked then
				blocked = false
				delivery.blocked(worker, false)
			end
			if walk and distance > .5 and not walk.IsPlaying then walk:Play(.1) end
			elapsed = math.min(duration, elapsed + now - last)
			last = now
			local t = elapsed / duration
			root.CFrame = start:Lerp(goal, t*t*(3-2*t))
			if box then box:PivotTo(root.CFrame * hold) end
			if elapsed < duration then task.wait(1/30) end
		end
		if walk and walk.IsPlaying then walk:Stop(.1) end
	end
	return travel, walk
end

-- The passenger uses the side opposite the curb, clear of both the cartons
-- and the rear door swings. Reverse the route before the truck drives away.
local function changeSeat(truck, base, home, travel, leaving, animate, crew)
	local door = truck:FindFirstChild("PassengerDoor")
	local closed = door and door:GetPivot()
	local function swing(opening)
		if not door then return end
		animate(truck, .42, function(t)
			door:PivotTo(closed * CFrame.Angles(0, 1.38 * (if opening then t else 1-t), 0))
		end)
	end
	local root = crew.worker.HumanoidRootPart
	local bikeSeat = crew.bikeSeat
	local sitting = if bikeSeat then bikeSeat.CFrame * CFrame.new(0, 2, 0) else truck.PassengerSeat.CFrame * seatOffset
	local height = base:PointToObjectSpace(home.Position).Y
	local sideX = if bikeSeat then 2.7 else 4.8
	local side = base * CFrame.new(sideX, height, base:PointToObjectSpace(sitting.Position).Z)
	local corner = home * CFrame.new(sideX, 0, 0)
	local turn = CFrame.Angles(0, math.pi, 0)
	local outward = CFrame.Angles(0, -math.pi/2, 0)
	local sill = if bikeSeat then sitting:Lerp(side * outward, .5) else base * CFrame.new(2.52, 2.9, -2.15) * outward
	local feet = side * outward
	if not leaving then
		travel(home * outward)
		travel(corner * outward)
		travel(corner)
		travel(side)
	end
	swing(true)
	if leaving then
		animate(truck, .48, function(t) root.CFrame = sitting:Lerp(sill, t) end)
		crew.seated(false, .4)
		animate(truck, .48, function(t) root.CFrame = sill:Lerp(feet, t) end)
	else
		travel(feet)
		crew.seated(true, .4)
		animate(truck, .48, function(t) root.CFrame = feet:Lerp(sill, t) end)
		animate(truck, .48, function(t) root.CFrame = sill:Lerp(sitting, t) end)
	end
	swing(false)
	if leaving then
		travel(side * turn)
		travel(corner * turn)
		travel(corner * outward:Inverse())
		travel(home * outward:Inverse())
		travel(home)
	end
end

local function markLanded(box)
	box.CartonBase.CanQuery = true
	box.CartonBase:AddTag("StaffCartonObstacle")
end

local function landingPose(box, slot)
	return slot * CFrame.new(0, box.CartonBase.Size.Y/2, 0)
end

function Worker.run(truck, base, rear, boxes, worker, player, delivery, demoCrew)
	local function animate(vehicle, duration, update)
		Worker.animate(vehicle, duration, update, delivery and delivery.active)
	end
	local root, humanoid = worker.HumanoidRootPart, worker.Humanoid
	local height = humanoid.HipHeight + root.Size.Y/2
	local bike = truck:FindFirstChild("RearBasket") ~= nil
	local pickupZ = if bike then 2.25 else rear + 4.7
	local home = base * CFrame.new(0, height, pickupZ)
	if not delivery and not demoCrew then
		prepareRig(worker, "Demo Receiver")
		crewLabel(worker, false, true)
		worker:SetAttribute("StaffRole", "Receiver")
		root.CFrame = home
		worker.Parent = truck
	end
	local travel, walk = motion(worker, truck, delivery and delivery.active, nil, delivery)
	local function awaitSignature()
		delivery.crew.setStatus("Waiting for signature", "Waiting for delivery")
		-- No inventory or seat changes here. The order owns the signature and
		-- calls this return trip only after it has released the signed cartons.
		local signing = home * CFrame.new(-1.3, 0, 1) * CFrame.Angles(0, 2.1, 0)
		if delivery.unloaded then
			root.CFrame = signing
		else
			travel(signing)
		end
		return function()
			delivery.crew.setStatus("Returning to vehicle", "Waiting for crew")
			travel(home)
			changeSeat(truck, base, home, travel, false, animate, delivery.crew)
			if walk then walk:Destroy() end
		end
	end
	if delivery then
		if delivery.unloaded then
			-- Rejoining after unloading restores the handoff without replaying it.
			delivery.crew.seated(false, 0)
			for i, box in ipairs(boxes) do
				box:PivotTo(landingPose(box, delivery.slots[i]))
				markLanded(box)
			end
			return awaitSignature()
		end
		delivery.crew.setStatus("Unloading books", "Waiting for unloading")
		changeSeat(truck, base, home, travel, true, animate, delivery.crew)
		delivery.openDoors()
	elseif demoCrew then
		demoCrew.setStatus("Unloading books", "Waiting for unloading")
		changeSeat(truck, base, home, travel, true, animate, demoCrew)
	end
	local function slide(box, goal, seconds, lift)
		local origin = box:GetPivot()
		animate(truck, seconds, function(t)
			box:PivotTo(origin:Lerp(goal, t) + Vector3.yAxis * (lift*4*t*(1-t)))
		end)
	end

	local function preparePickup(index)
		local box = boxes[index]
		local localBox = base:ToObjectSpace(box:GetPivot())
		local x = localBox.X
		local pickup = home * CFrame.new(x, 0, 0)
		travel(pickup)
		local y = localBox.Y
		if truck.Name == "Mini Truck" then
			y = 3.52
			slide(box, base * CFrame.new(x, y, localBox.Z), .35, 0)
		end
		if not bike then slide(box, base * CFrame.new(x, y, rear + 1.35), .55, .08) end
		return pickup
	end

	local staged
	-- Only the passenger works inside the door swing. Hand off behind the
	-- vehicle, then use the sidewalk beside the entire row, including old deliveries.
	local function carryToCurb(box, slot, release, index)
		local position = base:PointToObjectSpace(slot.Position)
		local floorSpot = landingPose(box, slot)
		local side = if position.X < 0 then -1 else 1
		-- Walk between the curb and the cartons, then face the storefront to drop.
		local aisleX = position.X - side * 2.65
		local backZ = math.max(if bike then 4.25 else pickupZ, position.Z + 2.25)
		local back = base * CFrame.new(0, height, backZ)
		local turn = CFrame.Angles(0, -side*math.pi/2, 0)
		local returning = CFrame.Angles(0, math.pi, 0)
		if not bike then travel(home, box) end
		travel(back * turn, box)
		local dropped = false
		local function dropOff(move, h, letGo, start)
			local corner = base * CFrame.new(aisleX, h + position.Y, backZ)
			local drop = base * CFrame.new(aisleX, h + position.Y, position.Z)
			move(corner * turn, box)
			move(corner, box)
			move(drop, box)
			move(drop * turn, box)
			slide(box, floorSpot, .42, .08)
			letGo()
			dropped = true
			markLanded(box)
			delivery.landed(floorSpot.Position)
			move(drop * returning)
			move(corner * returning)
			move(corner * turn:Inverse())
			move(start)
		end

		local helper = delivery.helper(index == 1)
		if helper then
			-- The handoff uses scripted motion. Leave it to the courier if the aisle is blocked.
			local rootPos = helper.HumanoidRootPart.Position
			local start = Vector3.new(rootPos.X, base.Y, rootPos.Z)
			local meet = base * Vector3.new(side * 3.7, 0, backZ)
			local corner = base * Vector3.new(aisleX, 0, backZ)
			local drop = base * Vector3.new(aisleX, 0, position.Z)
			if not Navigation.cartonsClear(start, meet) or not Navigation.cartonsClear(meet, corner)
				or not Navigation.cartonsClear(corner, drop) then
				delivery.finished(helper, true)
				helper = nil
			end
		end
		if helper then
			local body = helper.HumanoidRootPart
			local origin = body.CFrame
			local solids = {}
			local helperWalk, letGo, preparation
			local function working()
				return delivery.active() and body.Parent == helper and helper:IsDescendantOf(workspace)
					and helper.Humanoid.Health > 0
			end
			local ok, err = pcall(function()
				helper:SetAttribute("UnloadingDelivery", true)
				body.Anchored = true
				for _, part in ipairs(helper:GetDescendants()) do
					if part:IsA("BasePart") and part.CanCollide then
						table.insert(solids, part)
						part.CanCollide = false
					end
				end
				local h = helper.Humanoid.HipHeight + body.Size.Y/2
				local meet = base * CFrame.new(side*3.7, h, backZ) * turn:Inverse()
				-- Opposite grips keep the same carton facing throughout the exchange.
				local hold = grip * returning
				local move
				move, helperWalk = motion(helper, truck, working, hold, delivery)
				move(meet)
				letGo = BookCarry.cartonPose(helper, box.CartonBase, true)
				slide(box, meet * hold, .32, .06)
				release()
				release = nil
				-- Pull the next carton to the tail while the employee is on the curb.
				-- Only this task moves the passenger until we join it below.
				if not bike and index > 1 then
					preparation = task.spawn(function()
						local ready, result = pcall(preparePickup, index - 1)
						if ready then
							staged = result
						elseif delivery.active() then
							warn("Retrying carton pickup", result)
						end
					end)
				end
				move(meet * returning, box)
				dropOff(move, h, letGo, meet)
				letGo = nil
				move(origin)
			end)
			if letGo then letGo() end
			if helperWalk then helperWalk:Destroy() end
			if body.Parent == helper then
				body.CFrame = origin
				for _, part in ipairs(solids) do part.CanCollide = true end
				body.Anchored = false
				body.AssemblyLinearVelocity = Vector3.zero
				pcall(body.SetNetworkOwner, body, nil)
				helper:SetAttribute("UnloadingDelivery", nil)
			end
			delivery.finished(helper, not ok)
			if not ok and delivery.active() then warn("Staff handoff interrupted", err) end
			while preparation and coroutine.status(preparation) ~= "dead" do task.wait() end
			if staged and dropped then return end
			if preparation and not dropped then
				-- Rejoin the current carton if its carrier vanished during the trip.
				travel(back * turn)
				staged = nil
			end
		end
		if not dropped then
			-- A disappearing helper must neither strand the order nor duplicate a drop.
			if helper then
				release = release or BookCarry.cartonPose(worker, box.CartonBase)
				slide(box, back * turn * grip, .35, .08)
			end
			dropOff(travel, height, release, back * turn:Inverse())
		end
		travel(home)
	end

	-- Back row first on each deck. Keep an aisle down the middle for the return walk.
	for index = #boxes, 1, -1 do
		local box = boxes[index]
		local pickup
		if staged then
			pickup = staged
			staged = nil
		else
			pickup = preparePickup(index)
		end
		local localBox = base:ToObjectSpace(box:GetPivot())
		local x, y = localBox.X, localBox.Y
		local release = BookCarry.cartonPose(worker, box.CartonBase)
		if bike then
			-- Clear the lower carton before lowering the upper one into the hands.
			local liftY = math.max(y + .2, truck.RearBasket:GetPivot().Position.Y - base.Y + truck.RearBasket:GetAttribute("RimHeight") + .24)
			local lifted = base * CFrame.new(0, liftY, 0)
			slide(box, lifted, .38, 0)
			local back = base * CFrame.new(0, height, 4.25)
			local start = box:GetPivot()
			animate(truck, .48, function(t)
				root.CFrame = pickup:Lerp(back, t)
				box:PivotTo(start:Lerp(base * CFrame.new(0, liftY, 2.65), t))
			end)
			slide(box, back * grip, .36, 0)
		else
			slide(box, pickup * grip, .38, .14)
		end
		if delivery then
			carryToCurb(box, delivery.slots[index], release, index)
			continue
		end
		local side = if bike then (if index == 2 then 1 else -1) elseif x < 0 then -1 else 1
		local z = rear + 5.45 + math.floor((index - 1)/2)*2.4
		local aisle = base * CFrame.new(0, height, z)
		if not bike then travel(home, box) end
		-- Turn down the aisle before carrying the load to the drop point.
		local outward = CFrame.Angles(0, math.pi, 0)
		travel((if bike then base * CFrame.new(0, height, 4.25) else home) * outward, box)
		travel(aisle * outward, box)
		local turn = aisle * CFrame.Angles(0, -side*math.pi/2, 0)
		travel(turn, box)
		local floorSpot = turn * CFrame.new(0, box.CartonBase.Size.Y/2-height, -2.25)
		slide(box, floorSpot, .42, .08)
		release()
		local sound = ReplicatedStorage:FindFirstChild("Land1SoundEffect")
		if sound and player.Parent then sound:FireClient(player, "DeliveryBookDrop", floorSpot.Position) end
		travel(aisle)
		travel(home)
	end
	if delivery then
		delivery.closeDoors()
		return awaitSignature()
	end
	local fraction = truck:FindFirstChild("RearDoorOpenFraction")
	if fraction then animate(truck, 1, function(t) fraction.Value = 1-t end) end
	if demoCrew then
		demoCrew.setStatus("Returning to vehicle", "Waiting for crew")
		changeSeat(truck, base, home, travel, false, animate, demoCrew)
	end
	if walk then walk:Destroy() end
	task.wait(1.5)
end

return Worker
