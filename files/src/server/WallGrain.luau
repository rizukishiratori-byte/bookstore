return function(wallPart)
	local baseColor = wallPart:GetAttribute("WallBaseColor") or wallPart.Color
	local enabled = true
	for _, child in ipairs(wallPart:GetChildren()) do
		if child:IsA("SurfaceGui") and child.Name == "SeamlessWoodGrain" then
			enabled = child.Enabled
			child:Destroy()
		end
	end
	local pixelsPerStud = 12
	local darkGrain = baseColor:Lerp(Color3.fromRGB(105, 68, 43), 0.32)
	local lightGrain = baseColor:Lerp(Color3.fromRGB(255, 226, 190), 0.24)
	local tileWidth = 2
	local tileCount = math.max(1, math.ceil(wallPart.Size.X / tileWidth))
	local boardsPerTile = 3
	local strokesPerBoard = 2
	local verticalSegments = 4
	for _, face in ipairs({Enum.NormalId.Front, Enum.NormalId.Back}) do
		local surfaceGui = Instance.new("SurfaceGui")
		surfaceGui.Name = "SeamlessWoodGrain"
		surfaceGui.Face = face
		surfaceGui.Enabled = enabled
		surfaceGui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		surfaceGui.PixelsPerStud = pixelsPerStud
		surfaceGui.CanvasSize = Vector2.new(wallPart.Size.X * pixelsPerStud, wallPart.Size.Y * pixelsPerStud)
		surfaceGui.LightInfluence = 1
		surfaceGui.AlwaysOnTop = false
		surfaceGui.Parent = wallPart
		local canvas = Instance.new("Frame")
		canvas.Name = "WoodGrainCanvas"
		canvas.Size = UDim2.fromScale(1, 1)
		canvas.BackgroundTransparency = 1
		canvas.Parent = surfaceGui
		local boardWidth = tileWidth / boardsPerTile
		for tileIndex = 0, tileCount - 1 do
			for boardIndex = 0, boardsPerTile - 1 do
				local boardLeft = tileIndex * tileWidth + boardIndex * boardWidth
				local panel = Instance.new("Frame")
				panel.Name = "OakBoardTone"
				panel.BorderSizePixel = 0
				panel.BackgroundColor3 = if (tileIndex + boardIndex) % 2 == 0
					then baseColor:Lerp(Color3.fromRGB(224, 196, 158), 0.22)
					else baseColor:Lerp(Color3.fromRGB(255, 226, 190), 0.16)
				panel.BackgroundTransparency = 0.72
				panel.Position = UDim2.new(boardLeft / wallPart.Size.X, 0, 0, 0)
				panel.Size = UDim2.new(boardWidth / wallPart.Size.X, 0, 1, 0)
				panel.Parent = canvas
				local boardRight = boardLeft + boardWidth
				if boardRight < wallPart.Size.X then
					local seam = Instance.new("Frame")
					seam.Name = "OakBoardJoin"
					seam.BorderSizePixel = 0
					seam.BackgroundColor3 = darkGrain
					seam.BackgroundTransparency = 0.82
					seam.Position = UDim2.new(boardRight / wallPart.Size.X, 0, 0, 0)
					seam.Size = UDim2.new(0.01 / wallPart.Size.X, 0, 1, 0)
					seam.Parent = canvas
				end
				for strokeIndex = 1, strokesPerBoard do
					local baseX = boardLeft + boardWidth * (0.12 + (strokeIndex - 0.5) * 0.76 / strokesPerBoard)
					local isDark = strokeIndex == 2 or strokeIndex == 4
					local lineColor = if isDark then darkGrain else lightGrain
					local lineTransparency = if isDark then 0.62 else 0.75
					local lineWidth = if isDark then 0.009 else 0.0055
					for segmentIndex = 0, verticalSegments - 1 do
						local y = segmentIndex / verticalSegments
						local midY = y + 0.5 / verticalSegments
						local phase = (tileIndex * boardsPerTile + boardIndex) * 1.31 + strokeIndex * 1.7
						local bend = math.sin(midY * math.pi * 4 + phase) * 0.012
							+ math.sin(midY * math.pi * 10 + phase * 0.7) * 0.004
						local grain = Instance.new("Frame")
						grain.Name = "OakGrainStroke"
						grain.BorderSizePixel = 0
						grain.BackgroundColor3 = lineColor
						grain.BackgroundTransparency = lineTransparency
						grain.Position = UDim2.new((baseX + bend) / wallPart.Size.X, 0, y, 0)
						grain.Size = UDim2.new(lineWidth / wallPart.Size.X, 0, 1 / verticalSegments + 0.002, 0)
						grain.Parent = canvas
					end
				end
			end
		end
	end
end
