-- Local origin is the ground between the axles. The cab faces -Z.
return function(cartonTemplate, manifest, service)
	local preview = cartonTemplate == nil
	local truck = Instance.new("Model")
	truck.Name = if service then service.name else "Mini Truck"
	truck:SetAttribute("CartonCapacity", if service then service.cartons else 4)
	local van = truck.Name == "Van"
	local boxTruck = truck.Name == "Box Truck"
	local extension = if boxTruck then 3 else (if van then 1 else 0)
	local rgb = Color3.fromRGB
	local pink, rose = rgb(255, 174, 199), rgb(223, 76, 125)
	local cream = rgb(255, 246, 222)
	local black, steel = rgb(58, 44, 59), rgb(194, 177, 188)
	local glass, gold = rgb(86, 91, 127), rgb(255, 183, 42)
	local function part(name, color, x, y, z, w, h, d, tilt)
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.CastShadow = not preview and w * h * d >= 1
		p.CanCollide, p.CanTouch, p.CanQuery = false, false, false
		p.Size = Vector3.new(w, h, d)
		p.CFrame = CFrame.new(x, y, z) * CFrame.Angles(math.rad(tilt or 0), 0, 0)
		p.Material = if color == steel then Enum.Material.Metal else Enum.Material.SmoothPlastic
		p.Color = color
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.Parent = truck
		return p
	end
	local function disc(name, color, x, y, z, width, diameter)
		part(name, color, x, y, z, width, diameter, diameter).Shape = Enum.PartType.Cylinder
	end
	part("Frame", black, 0, 1.12, extension/2, 3.45, .46, 9.4+extension)
	part("Cab", pink, 0, 2.41, -2.94, 4.5, 1.68, 3.92)
	part("CabBack", pink, 0, 4.17, -1.04, 4.48, 2.94, .16)
	part("RearWindow", glass, 0, 4.46, -.95, 3.45, 1.45, .06)
	part("Windshield", glass, 0, 4.43, -4.64, 4.18, 2.58, .1, 9)
	part("Roof", cream, 0, 5.74, -2.75, 4.58, .23, 3.7)
	part("Visor", rose, 0, 5.62, -4.56, 4.49, .09, .32)
	part("FrontBand", rose, 0, 2.21, -4.92, 4.49, .74, .09)
	part("Grille", black, 0, 2.2, -4.99, 2.27, .57, .08)
	for i = -1, 1 do
		part("Slat", steel, 0, 2.2 + i*.15, -5.04, 2.16, .04, .04)
	end
	part("Bumper", cream, 0, 1.4, -4.8, 4.61, .43, .49)
	part("TailBar", cream, 0, 1.25, 4.75+extension, 4.45, .4, .4)
	part("Bed", steel, 0, 1.68, 2.05+extension/2, 4.8, .2, 5.87+extension)
	if extension == 0 then
		part("Tailgate", pink, 0, 2.24, 4.92, 4.82, 1, .16)
		part("TailTrim", rose, 0, 2.66, 5.02, 4.84, .15, .06)
		part("TailRail", rose, 0, 3.25, 4.92, 4.88, .14, .16)
	else
		-- Enclosed bodies use the same cab and carry their manifest out of sight.
		local height = if van then 3.95 else 5.6
		local width = if van then 4.75 else 5.6
		local length = 5.85 + extension
		local center = 2.075 + extension/2
		part("CargoBody", if van then pink else cream, 0, 1.78 + height/2, center, width, height, length)
		part("CargoRoof", if van then cream else rose, 0, 1.84 + height, center, width+.08, .14, length+.04)
		part("RearSeam", steel, 0, 1.78 + height/2, 5.02+extension, .06, height, .06)
		for _, side in ipairs({-1, 1}) do
			part("BodyStripe", rose, side*(width/2+.01), 2.52, center, .05, .36, length)
			part("DoorLatch", black, side*.26, 3.05, 5.06+extension, .11, .54, .1)
			if van then
				part("SideGlass", glass, side*2.39, 4.47, center, .06, 1.65, length-.65)
				part("RearGlass", glass, side*1.15, 4.47, 5.04+extension, 1.94, 1.65, .08)
			else
				for rib = 1, 8 do
					part("BoxRib", steel, side*2.82, 5.13, center+rib-4.5, .07, 4.13, .065)
				end
			end
		end
	end
	for _, side in ipairs({-1, 1}) do
		part("Pillar", cream, side*2.14, 4.43, -4.64, .18, 2.58, .17, 9)
		part("DoorGlass", glass, side*2.13, 4.42, -2.83, .09, 2.42, 3.31)
		part("DoorFrame", cream, side*2.16, 4.42, -1.24, .17, 2.46, .23)
		part("WindowSeal", black, side*2.21, 3.25, -2.96, .1, .09, 3.72)
		part("DoorStripe", cream, side*2.26, 2.16, -2.95, .05, .37, 3.93)
		part("Handle", black, side*2.31, 2.94, -1.62, .09, .1, .48)
		part("MirrorArm", black, side*2.42, 3.72, -4.31, .57, .09, .1)
		part("Mirror", pink, side*2.67, 3.96, -4.31, .34, .61, .19)
		part("MirrorLens", steel, side*2.67, 3.96, -4.2, .28, .53, .04)
		local function roundLamp(name, color, z, diameter)
			local lamp = part(name, color, side*1.55, 2.21, z, .09, diameter, diameter)
			lamp.Shape = Enum.PartType.Cylinder
			lamp.CFrame *= CFrame.Angles(0, math.pi/2, 0)
		end
		roundLamp("LampRim", cream, -5, .74)
		roundLamp("Headlamp", rgb(255, 222, 151), -5.05, .56)
		part("Blush", rose, side*1.55, 1.71, -4.93, .43, .11, .08).Shape = Enum.PartType.Ball
		part("Indicator", gold, side*2.05, 2.21, -5, .22, .49, .16)
		part("Wiper", black, side*.99, 3.47, -4.86, 1.43, .055, .07)
		if extension == 0 then
			part("DropSide", pink, side*2.35, 2.24, 2, .14, 1, 5.8)
			part("BedTrim", rose, side*2.35, 2.69, 2, .2, .16, 5.89)
			part("BedRail", rose, side*2.35, 3.25, 2, .18, .14, 5.84)
			for _, z in ipairs({-.8, 2, 4.82}) do
				part("RailPost", pink, side*2.35, 2.97, z, .14, .48, .14)
			end
			-- A diamond and two round lobes form a raised heart on each bed panel.
			local badge = part("Heart", cream, side*2.44, 2.15, .68, .06, .42, .42)
			badge.CFrame *= CFrame.Angles(math.pi/4, 0, 0)
			for _, offset in ipairs({-.148, .148}) do
				disc("HeartLobe", cream, side*2.44, 2.298, .68+offset, .06, .42)
			end
			for _, z in ipairs({-.63, 2, 4.65}) do
				part("Hinge", steel, side*2.44, 1.84, z, .09, .29, .21)
			end
		end
		part("TailLight", rgb(199,48,35), side*1.64, 1.68, 4.98+extension, .83, .26, .09)
		for _, z in ipairs({-3.21, 3.21 + extension*.7}) do
			disc("Tire", black, side*2, .81, z, .59, 1.62)
			disc("Rim", cream, side*2.31, .81, z, .07, 1.04)
			disc("Hub", pink, side*2.36, .81, z, .07, .58)
		end
		local plate = part("Plate", gold, 0, 1.32, side*5.06 + (if side == 1 then extension else 0), 1.19, .57, .08)
		if preview then continue end
		local gui = Instance.new("SurfaceGui")
		gui.MaxDistance = 35
		gui.Face = if side == -1 then Enum.NormalId.Front else Enum.NormalId.Back
		gui.CanvasSize = Vector2.new(260, 124)
		gui.Parent = plate
		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.TextColor3 = black
		label.Font = Enum.Font.GothamBold
		label.TextScaled = true
		label.Text = "東京 480\n  12-04"
		label.Parent = gui
	end
	-- Display cargo only. Keep these separate from playable delivery inventory.
	local cargo = Instance.new("Folder")
	cargo.Name = "DisplayCargo"
	cargo.Parent = truck
	truck.WorldPivot = CFrame.identity
	if extension > 0 then return truck end
	local bedTop = 1.78
	if preview then
		-- Only used in the 60 px vehicle thumbnail.
		local colors = {rose, rgb(111, 164, 205), cream, rgb(132, 108, 174)}
		for i = 1, 4 do
			local x = if i % 2 == 1 then -1.11 else 1.11
			local z = if i <= 2 then .89 else 3.11
			part("Carton", rgb(199, 160, 117), x, bedTop+.5, z, 2.16, 1, 2.16)
			part("Books", colors[i], x, bedTop+1.27, z, 2, .54, 1.8)
		end
		return truck
	end
	local bounds, size = cartonTemplate:GetBoundingBox()
	local pivotOffset = bounds:ToObjectSpace(cartonTemplate:GetPivot())
	local rows = cartonTemplate:GetAttribute("GridRows")
	local columns = cartonTemplate:GetAttribute("GridColumns")
	local BookPrint = require(game:GetService("ReplicatedStorage"):WaitForChild("BookPrint"))
	local assets = game:GetService("ReplicatedStorage"):WaitForChild("ShelfBookAssets")
	local titles = {}
	if not manifest then
		for _, source in ipairs(assets:GetChildren()) do
			if source:IsA("BasePart") and not source:GetAttribute("BlankCover") then
				table.insert(titles, source)
			end
		end
		table.sort(titles, function(a, b) return a.Name < b.Name end)
	end
	local count = if manifest then #manifest else 4
	for i = 1, count do
		local carton = cartonTemplate:Clone()
		carton.Name = "Carton" .. i
		local base = carton.CartonBase
		local x = if count == 3 and i == 3 then 0
			else (if i % 2 == 1 then -1 else 1) * (size.X + .06)/2
		local z = 2 + (if i <= 2 then -1 else 1) * (size.Z + .06)/2
		for _, piece in ipairs(carton:GetDescendants()) do
			if piece:GetAttribute("IsCartonGridVisual") then
				piece:Destroy()
			elseif piece:IsA("SurfaceGui") then
				-- Only the outward side and rear labels can be seen over the bed.
				local visible = (piece.Face == Enum.NormalId.Back and i > 2)
					or (piece.Face == Enum.NormalId.Left and x < 0)
					or (piece.Face == Enum.NormalId.Right and x > 0)
				if visible then piece.MaxDistance = 30 else piece:Destroy() end
			elseif piece:IsA("BasePart") then
				piece.Anchored = true
				piece.CastShadow = false
				piece.CanCollide, piece.CanTouch, piece.CanQuery = false, false, false
			end
		end
		carton:PivotTo(CFrame.new(x, bedTop + size.Y/2, z) * pivotOffset)
		carton.Parent = cargo
		local occupied = if manifest then #manifest[i] else rows * columns
		local width = base.Size.X / rows
		for cell = 0, occupied - 1 do
			if not manifest and #titles == 0 then break end
			local source = if manifest then assets:FindFirstChild(manifest[i][cell + 1].Source)
				else titles[(cell + (i - 1)*5) % #titles + 1]
			if not source then continue end
			local row, column = math.floor(cell / columns), cell % columns
			local across = (row + .5) * width - base.Size.X/2
			local along = (column + .5 - columns/2) * .15
			local book = BookPrint.newStored(source)
			book.Name = "DisplayBook" .. (cell + 1)
			book.Anchored = true
			book.CanCollide, book.CanTouch, book.CanQuery = false, false, false
			book.CFrame = base.CFrame * CFrame.new(across, (base.Size.Y + book.Size.Y)/2, along)
				* CFrame.Angles(0, math.pi, 0)
			book:SetAttribute("ShelfBookSource", source.Name)
			book:SetAttribute("CartonCell", cell + 1)
			book.Parent = carton
		end
	end
	return truck
end
