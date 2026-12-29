-- Local origin is the ground between the axles. The cab faces -Z.
return function(cartonTemplate, manifest, service, showroom)
	local preview = cartonTemplate == nil
	local truck = Instance.new("Model")
	truck.Name = if service then service.name else "Mini Truck"
	truck:SetAttribute("CartonCapacity", if service then service.cartons else 4)
	local van = truck.Name == "Van"
	local detailedVan = van and not preview
	local boxTruck = truck.Name == "Box Truck"
	local detailedBox = boxTruck and not preview
	local tierHeight = 2.7
	local extension = if boxTruck then 3 else (if van then 2.5 else 0)
	local rearZ = 5 + extension
	local rgb = Color3.fromRGB
	local pink, rose = rgb(255, 174, 199), rgb(223, 76, 125)
	local cream = rgb(255, 246, 222)
	local black, steel = rgb(58, 44, 59), rgb(194, 177, 188)
	local glass, gold = rgb(86, 91, 127), rgb(255, 183, 42)
	if van then
		-- Two-tone enamel, dark window rubber and warm ivory trim.
		pink, rose = rgb(255, 171, 198), rgb(187, 56, 104)
		cream, glass = rgb(255, 245, 211), rgb(78, 70, 101)
		black, steel = rgb(53, 39, 54), rgb(195, 173, 185)
	end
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
	local function lettering(panel, face, text, color)
		if preview then return end
		local gui = Instance.new("SurfaceGui")
		gui.Name = "VanLettering"
		gui.Face = face
		gui.MaxDistance = 65
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 100
		gui.Parent = panel
		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(.94, .86)
		label.Position = UDim2.fromScale(.03, .07)
		label.BackgroundTransparency = 1
		label.Font = Enum.Font.GothamBold
		label.TextScaled = true
		label.TextColor3 = color
		label.Text = text
		label.Parent = gui
	end
	part("Frame", black, 0, 1.12, extension/2, 3.45, .46, 9.4+extension)
	local passenger = manifest ~= nil or showroom
	part("Cab", pink, 0, 2.41, -2.94, 4.5, 1.68, 3.92)
	part("CabBack", pink, 0, 4.17, -1.04, 4.48, 2.94, .16)
	part("RearWindow", glass, 0, 4.46, -.95, 3.45, 1.45, .06)
	local windshield = part("Windshield", glass, 0, 4.43, -4.64, 4.18, 2.58, .1, 9)
	if passenger then
		windshield.Transparency = .47
		-- The cab faces -Z. Leave both footwells clear beneath the dashboard.
		truck.Cab.Size = Vector3.new(4.5, .18, 3.92)
		truck.Cab.Position = Vector3.new(0, 1.66, -2.94)
		part("Dash", pink, 0, 2.41, -4.72, 4.5, 1.68, .36)
		part("DriverDoor", pink, -2.17, 2.41, -2.76, .16, 1.68, 3.54)
		for _, side in ipairs({-1, 1}) do
			part(if side < 0 then "DriverSeat" else "PassengerSeat", black, side*1.05, 2.1, -2.09, 1.84, .72, 1.63)
		end
		part("SteeringColumn", steel, -1.05, 3, -4, .16, .16, 1.25, -18)
		local hub = CFrame.new(-1.05, 3.19, -3.4) * CFrame.Angles(-.55, 0, 0)
		for i = 1, 12 do
			local rim = part("SteeringWheel", black, 0, 0, 0, .32, .09, .09)
			rim.CFrame = hub * CFrame.Angles(0, 0, math.rad(i*30)) * CFrame.new(0, .51, 0)
		end
		part("WheelSpoke", black, -1.05, 3.19, -3.4, 1, .12, .12)
	end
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
		-- The display box truck has an open rear and two cargo decks.
		local height = if van then 3.95 else 5.6
		local width = if van then 4.75 else 5.6
		local length = 5.85 + extension
		local center = 2.075 + extension/2
		if detailedVan then
			-- Leave room for two 2.16-stud cartons across and three rows deep.
			for _, side in ipairs({-1, 1}) do
				part("CargoWall", pink, side*2.32, 3.755, center, .11, height, length)
				part("InnerRail", cream, side*2.24, 4.45, center, .05, .12, length-.3)
				local door = Instance.new("Model")
				door.Name = if side < 0 then "LeftRearDoor" else "RightRearDoor"
				door.Parent = truck
				local function panel(name, color, x, y, z, w, h, d)
					part(name, color, side*x, y, z, w, h, d).Parent = door
				end
				panel("RearDoor", pink, 1.18, 3.64, rearZ+.08, 2.33, 3.7, .14)
				panel("DoorStripe", cream, 1.18, 2.52, rearZ+.16, 2.33, .31, .04)
				panel("DoorLatch", black, .26, 3.05, rearZ+.2, .11, .54, .1)
				panel("InnerPanel", cream, 1.18, 2.68, rearZ-.01, 2.05, 1.38, .05)
				panel("PullHandle", black, .52, 3.08, rearZ-.07, .45, .09, .09)
				for _, face in ipairs({-1, 1}) do
					panel("RearGlassSeal", black, 1.18, 4.45, rearZ+.08+face*.08, 2.08, 1.76, .05)
					panel("RearGlass", glass, 1.18, 4.45, rearZ+.08+face*.115, 1.94, 1.62, .04)
				end
				for _, y in ipairs({2.15, 5.1}) do
					panel("Hinge", steel, 2.35, y, rearZ+.08, .11, .38, .16)
				end
				local hinge = CFrame.new(side*2.35, 3.64, rearZ+.08)
				door.WorldPivot = hinge
				door:SetAttribute("ClosedHinge", hinge)
				door:SetAttribute("Swing", side * math.rad(108))
				-- Measure the full open footprint before the showroom chooses a spot.
				if showroom then door:PivotTo(hinge * CFrame.Angles(0, door:GetAttribute("Swing"), 0)) end
			end
			part("RearHeader", pink, 0, 5.61, rearZ-.04, width, .22, .16)
			local lamp = part("CargoLamp", cream, 0, 5.67, rearZ-2.4, 1.8, .06, .32)
			lamp.Material = Enum.Material.Neon
			local light = Instance.new("PointLight")
			light.Color, light.Range, light.Brightness = cream, 5, 1.1
			light.Parent = lamp
		elseif detailedBox then
			local deckCenter = if showroom then rearZ - 3.5 else rearZ - 4.36
			part("CargoWall", cream, 0, 1.78 + height/2, -.77, width, height, .15)
			part("CargoStep", steel, 0, 1.78 + tierHeight - .07, deckCenter, 5.36, .14, if showroom then 6.94 else 8.64)
			part("RearHeader", rose, 0, 7.26, rearZ, width, .22, .18)
			for _, side in ipairs({-1, 1}) do
				part("CargoWall", cream, side*2.74, 1.78 + height/2, center, .12, height, length)
				local door = Instance.new("Model")
				door.Name = if side < 0 then "LeftRearDoor" else "RightRearDoor"
				door.Parent = truck
				local function panel(name, color, x, y, depth, w, h, d)
					part(name, color, side*x, y, rearZ + depth, w, h, d).Parent = door
				end
				panel("RearDoor", cream, 1.4, 4.47, .12, 2.76, 5.32, .14)
				panel("DoorStripe", rose, 1.4, 2.52, .2, 2.76, .36, .04)
				panel("LockRod", steel, .42, 4.47, .24, .09, 4.95, .09)
				panel("Latch", black, .68, 3.16, .3, .65, .13, .1)
				for _, y in ipairs({2.22, 4.47, 6.72}) do
					panel("Hinge", steel, 2.76, y, .12, .16, .36, .21)
					panel("InsideBrace", steel, 1.4, y, .02, 2.58, .1, .07)
				end
				local hinge = CFrame.new(side*2.76, 4.47, rearZ+.12)
				local swing = side * math.rad(108)
				door.WorldPivot = hinge
				door:SetAttribute("ClosedHinge", hinge)
				door:SetAttribute("Swing", swing)
				-- Park with clearance for both leaves before the showroom animation.
				if showroom then door:PivotTo(hinge * CFrame.Angles(0, swing, 0)) end
				for _, z in ipairs({-.76, rearZ-.06}) do
					part("CornerPost", cream, side*2.73, 1.78 + height/2, z, .16, height, .17)
				end
				part("DeckTrim", rose, side*2.74, 1.78 + tierHeight - .07, center, .17, .16, length)
				part("Sill", cream, side*2.73, 1.75, center, .16, .21, length)
			end
			for tier = 1, 2 do
				local y = 1.78 + tier * tierHeight - .2
				local lamp = part("CargoLamp", cream, 0, y, deckCenter, .24, .06, 5.9)
				lamp.Material = Enum.Material.Neon
				local light = Instance.new("PointLight")
				light.Color, light.Range, light.Brightness = cream, 5, .85
				light.Parent = lamp
			end
		else
			part("CargoBody", if van then pink else cream, 0, 1.78 + height/2, center, width, height, length)
		end
		part("CargoRoof", if van then cream else rose, 0, 1.84 + height, center, width+.08, .14, length+.04)
		if van then
			part("CabJoin", pink, 0, 3.72, -.92, 4.56, 3.95, .24)
			part("RoofJoin", cream, 0, 5.77, -.92, 4.62, .19, .22)
			for rib = -2, 2 do
				part("RoofRib", cream, rib*.78, 5.88, center, .09, .055, length-.55)
			end
			part("BrakeLamp", rgb(207, 56, 42), 0, 5.52, rearZ+.04, 1.05, .15, .08)
			if not detailedVan then part("RearTrim", cream, 0, 2.52, rearZ+.04, 4.75, .31, .08) end
		end
		if not detailedVan and not detailedBox then part("RearSeam", steel, 0, 1.78 + height/2, 5.02+extension, .06, height, .06) end
		for _, side in ipairs({-1, 1}) do
			part("BodyStripe", rose, side*(width/2+.01), 2.52, center, .05, .36, length)
			if not detailedVan and not detailedBox then part("DoorLatch", black, side*.26, 3.05, 5.06+extension, .11, .54, .1) end
			if van then
				local face = if side < 0 then Enum.NormalId.Left else Enum.NormalId.Right
				-- Sliding side door and fixed rear panel with a red sun and open book.
				part("DoorTrack", rose, side*2.4, 3.33, (rearZ+1.1)/2, .08, .09, rearZ-1.36)
				for _, z in ipairs({-.69, 2.65}) do
					part("DoorSeal", rose, side*2.4, 3.72, z, .05, 3.7, .044)
				end
				part("SlideHandle", cream, side*2.46, 3.04, -.17, .13, .13, .62)
				part("DoorWindowSeal", black, side*2.41, 4.5, .98, .09, 1.92, 2.97)
				part("SideGlass", glass, side*2.47, 4.5, .98, .05, 1.73, 2.79)
				part("WindowDivider", black, side*2.51, 4.5, 1.52, .045, 1.8, .075)
				local signZ = (2.65 + rearZ) / 2
				part("SignPanel", cream, side*2.42, 4.5, signZ, .09, 1.96, rearZ-3.05)
				disc("RisingSun", rgb(213, 66, 48), side*2.49, 5.06, signZ, .06, .62)
				for _, page in ipairs({-1, 1}) do
					part("BookPage", rose, side*2.54, 4.83, signZ+page*.32, .045, .2, .64, -page*12)
				end
				local sign = part("BookDelivery", cream, side*2.48, 4.07, signZ, .045, .77, 2.72)
				lettering(sign, face, utf8.char(0x66F8, 0x7C4D, 0x914D, 0x9001), rose)
				part("IvoryStripe", cream, side*2.43, 2.52, center, .045, .23, length)
				if not detailedVan then
					part("RearGlassSeal", black, side*1.15, 4.47, rearZ+.015, 2.08, 1.8, .05)
					part("RearGlass", glass, side*1.15, 4.47, 5.04+extension, 1.94, 1.65, .08)
				end
			else
				for rib = 1, 8 do
					part("BoxRib", steel, side*2.82, 5.13, center+rib-4.5, .07, 4.13, .065)
				end
			end
		end
	end
	for _, side in ipairs({-1, 1}) do
		part("Pillar", cream, side*2.14, 4.43, -4.64, .18, 2.58, .17, 9)
		local door = truck
		if passenger and side == 1 then
			door = Instance.new("Model")
			door.Name = "PassengerDoor"
			door.WorldPivot = CFrame.new(2.2, 2.41, -4.53)
			door.Parent = truck
			part("DoorPanel", pink, 2.17, 2.41, -2.76, .16, 1.68, 3.54).Parent = door
		end
		local window = part("DoorGlass", glass, side*2.13, 4.42, -2.83, .09, 2.42, 3.31)
		window.Parent = door
		if passenger then window.Transparency = .57 end
		part("DoorFrame", cream, side*2.16, 4.42, -1.24, .17, 2.46, .23).Parent = door
		part("WindowSeal", black, side*2.21, 3.25, -2.96, .1, .09, 3.72).Parent = door
		part("DoorStripe", cream, side*2.26, 2.16, -2.95, .05, .37, 3.93).Parent = door
		part("Handle", black, side*2.31, 2.94, -1.62, .09, .1, .48).Parent = door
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
		label.Text = "東京 480\n  " .. (if van then "12-06" else "12-04")
		label.Parent = gui
	end
	-- Display cargo only. Keep these separate from playable delivery inventory.
	local cargo = Instance.new("Folder")
	cargo.Name = "DisplayCargo"
	cargo.Parent = truck
	truck.WorldPivot = CFrame.identity
	if extension > 0 and not detailedVan and not detailedBox then return truck end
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
	local count = if manifest then #manifest elseif detailedBox then 12 elseif detailedVan then 6 else 4
	-- Live box trucks fit four pairs per deck. The showroom displays three.
	local liveBox = detailedBox and not showroom
	local pairsPerDeck = if liveBox then 4 else 3
	for i = 1, math.min(count, 16) do
		local carton = cartonTemplate:Clone()
		carton.Name = "Carton" .. i
		local base = carton.CartonBase
		local x = if count == 3 and i == 3 then 0
			else (if i % 2 == 1 then -1 else 1) * (size.X + .06)/2
		local rowIndex = math.floor((i - 1) / 2) % pairsPerDeck
		local z = if liveBox then rearZ - 4.36 + (rowIndex - 1.5) * 2.16
			elseif detailedVan or detailedBox then rearZ - 3.42 + (rowIndex - 1) * (size.Z + .06)
			else 2 + (if i <= 2 then -1 else 1) * (size.Z + .06)/2
		-- Raise the inner rows so the rear view shows all six stacks.
		local rise = if detailedBox then math.floor((i - 1) / (pairsPerDeck * 2)) * tierHeight
			elseif detailedVan and showroom then (2 - rowIndex) * .56 else 0
		if not detailedBox and rise > 0 and i % 2 == 1 then
			part("CargoStep", rose, 0, bedTop + rise/2, z, 4.45, rise, size.Z)
		end
		for _, piece in ipairs(carton:GetDescendants()) do
			if piece:GetAttribute("IsCartonGridVisual") then
				piece:Destroy()
			elseif piece:IsA("SurfaceGui") then
				-- Only the outward side and rear labels can be seen over the bed.
				local visible = (piece.Face == Enum.NormalId.Back and (detailedVan or i > 2))
					or (piece.Face == Enum.NormalId.Left and x < 0)
					or (piece.Face == Enum.NormalId.Right and x > 0)
				if visible then piece.MaxDistance = 30 else piece:Destroy() end
			elseif piece:IsA("BasePart") then
				piece.Anchored = true
				piece.CastShadow = false
				piece.CanCollide, piece.CanTouch, piece.CanQuery = false, false, false
			end
		end
		carton:PivotTo(CFrame.new(x, bedTop + rise + size.Y/2, z) * pivotOffset)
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
