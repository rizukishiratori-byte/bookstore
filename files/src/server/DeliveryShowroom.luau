-- A repeatable preview using only the parked vehicle's display models.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Worker = require(script.Parent:WaitForChild("DeliveryWorker"))
local Showroom = {}
local basketRim = 1.12

function Showroom.attach(truck, base, rear, rack)
	local anchor = Instance.new("Attachment")
	anchor.Archivable = false
	anchor.Position = if rack then Vector3.new(0, 1.55, 1.4) else Vector3.new(0, 1.8, .25)
	anchor.Parent = rack or truck.TailBar
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Unload"
	prompt.ObjectText = truck.Name
	prompt.MaxActivationDistance = 9
	prompt.RequiresLineOfSight = false
	prompt.HoldDuration = .25
	prompt.Parent = anchor
	local crew
	if not rack then
		prompt.Enabled = false
		-- Let the remaining vehicles park while staff templates load.
		task.defer(function()
			local ok, result = pcall(Worker.boardPassenger, truck)
			if ok then crew = result else warn("Showroom crew unavailable", result) end
			if truck.Parent then prompt.Enabled = true end
		end)
	end
	local busy = false
	prompt.Triggered:Connect(function(player)
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if busy or not root or (root.Position - anchor.WorldPosition).Magnitude > 11 then return end
		busy = true
		prompt.Enabled = false
		local worker
		local seatedPose = crew and crew.worker.HumanoidRootPart.CFrame
		local door = truck:FindFirstChild("PassengerDoor")
		local closedPose = door and door:GetPivot()
		local originals, solids, boxes = {}, {}, {}
		local ok, err = pcall(function()
			worker = if crew then crew.worker else Worker.createRider()
			for i = 1, #truck.DisplayCargo:GetChildren() do
				local box = truck.DisplayCargo["Carton" .. i]
				boxes[i] = box
				originals[box] = box:GetPivot()
				for _, part in ipairs(box:GetDescendants()) do
					if part:IsA("BasePart") and part.CanCollide then
						solids[part] = true
						part.CanCollide = false
					end
				end
			end
			Worker.run(truck, base, rear, boxes, worker, player, nil, crew)
		end)
		if worker and not crew then worker:Destroy() end
		if not truck.Parent then return end
		if not ok and crew then
			if door then door:PivotTo(closedPose) end
			crew.worker.HumanoidRootPart.CFrame = seatedPose
			crew.seated(true, 0)
		end
		for box, pose in pairs(originals) do box:PivotTo(pose) end
		for part in pairs(solids) do part.CanCollide = true end
		local fraction = truck:FindFirstChild("RearDoorOpenFraction")
		if fraction and fraction.Value < 1 then
			local start = fraction.Value
			Worker.animate(truck, 1, function(t) fraction.Value = start + (1-start)*t end)
		end
		if not ok then warn("Showroom unloading failed", truck.Name, err) end
		busy = false
		prompt.Enabled = true
	end)
end

local function makeRearBasket(bike, pose)
	local basket = Instance.new("Model")
	basket.Name = "RearBasket"
	basket:SetAttribute("RimHeight", basketRim)
	local enamel = Color3.fromRGB(54, 46, 59)
	local function metal(name, size, frame)
		local part = Instance.new("Part")
		part.Name = name
		part.Size = size
		part.CFrame = pose * frame
		part.Color = enamel
		part.Material = Enum.Material.Metal
		part.Anchored = true
		part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
		part.CastShadow = false
		part.Parent = basket
		return part
	end
	local function wire(name, a, b, diameter)
		local frame = CFrame.lookAt((a+b)/2, b) * CFrame.Angles(0, math.pi/2, 0)
		local rod = metal(name, Vector3.new((b-a).Magnitude + diameter, diameter, diameter), frame)
		rod.Shape = Enum.PartType.Cylinder
	end
	local rack = metal("Rack", Vector3.new(2.32, .1, 2.32), CFrame.new(0, -.11, 0))
	-- The mesh flares outward above the 2.16-stud carton footprint.
	local function corner(side, t)
		local r = 1.15 + .14*t
		return Vector3.new(side*r, -.06 + (basketRim+.06)*t, r)
	end
	for face = 0, 3 do
		local turn = CFrame.Angles(0, face*math.pi/2, 0)
		for row = 0, 4 do
			local t = row/4
			wire("BasketRail", turn * corner(-1, t), turn * corner(1, t), if row == 4 then .085 else .035)
		end
		for col = -4, 3 do
			local x = col/4
			wire("BasketWire", turn * corner(x, 0), turn * corner(x, 1), if col == -4 then .065 else .032)
		end
	end
	for _, side in ipairs({-1, 1}) do
		local foot = Vector3.new(side*.29, -1.22, .1)
		for _, z in ipairs({-.82, .82}) do
			wire("RearStay", foot, Vector3.new(side*.46, -.15, z), .075)
		end
	end
	metal("ReflectorMount", Vector3.new(.62, .23, .08), CFrame.new(0, .53, 1.25))
	local reflector = metal("Reflector", Vector3.new(.52, .15, .04), CFrame.new(0, .53, 1.31))
	reflector.Color = Color3.fromRGB(224, 52, 65)
	reflector.Material = Enum.Material.SmoothPlastic
	-- The basket pivot is the loading point, independent of the moving cartons.
	rack.PivotOffset = rack.CFrame:ToObjectSpace(pose)
	basket.PrimaryPart = rack
	basket.Parent = bike
	return rack
end

function Showroom.stackBike(bike, carton, assets, floorY)
	local printBook = require(ReplicatedStorage:WaitForChild("BookPrint"))
	local titles = {}
	for _, book in ipairs(assets:GetChildren()) do
		if book:IsA("BasePart") and not book:GetAttribute("BlankCover") then
			table.insert(titles, book)
		end
	end
	assert(#titles > 0, "No display book designs")
	table.sort(titles, function(a, b) return a.Name < b.Name end)

	local pose = carton:GetPivot()
	local rack = makeRearBasket(bike, pose)
	local cargo = Instance.new("Folder")
	cargo.Name = "DisplayCargo"
	cargo.Archivable = false
	cargo.Parent = bike
	local boxes = {carton, carton:Clone()}
	local rows, columns = carton:GetAttribute("GridRows"), carton:GetAttribute("GridColumns")
	for index, box in ipairs(boxes) do
		box.Name = "Carton" .. index
		local bottom = box.CartonBase
		local height = 1
		for cell = 0, rows * columns - 1 do
			local source = titles[(cell + (index-1)*rows*columns) % #titles + 1]
			local book = printBook.newStored(source)
			book.Name = "DisplayBook" .. (cell+1)
			book.Anchored = true
			book.CanCollide, book.CanQuery, book.CanTouch = false, false, false
			local x = ((math.floor(cell / columns) + .5) / rows - .5) * bottom.Size.X
			local z = (cell % columns + .5 - columns/2) * .15
			book.CFrame = bottom.CFrame * CFrame.new(x, (bottom.Size.Y + book.Size.Y)/2, z)
				* CFrame.Angles(0, math.pi, 0)
			book:SetAttribute("ShelfBookSource", source.Name)
			book:SetAttribute("CartonCell", cell+1)
			book.Parent = box
			height = math.max(height, bottom.Size.Y + book.Size.Y)
		end
		box:PivotTo(pose)
		box.Parent = cargo
		pose *= CFrame.new(0, height + .01, 0)
	end
	local origin = Vector3.new(rack.Position.X, floorY, rack.Position.Z)
	Showroom.attach(bike, CFrame.lookAt(origin, origin + rack.CFrame.LookVector), 0, rack)
end

return Showroom
