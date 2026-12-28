-- Apply once to original artwork, before making shelf, carton or handheld copies.
local BookPrint = {}

-- These catalog images contain both sides of each issue.
BookPrint.periodicalImages = {
	MagazineCover = "rbxassetid://97948252714949",
	JourneyJapan = "rbxassetid://131216687794112",
	GourmetNippon = "rbxassetid://131755711848455",
	Newspaper = "rbxassetid://88547770033440",
	TokyoTimesNewspaper = "rbxassetid://77867205231204",
	MainichiNewspaper = "rbxassetid://111973439578008",
}

function BookPrint.soften(color)
	-- Keep dark ink intact. Compress bright colors without shifting their hue.
	local peak = math.max(color.R, color.G, color.B)
	local ink = 0.35
	if peak <= ink then return color end
	local scale = (ink + (peak - ink) * 0.52) / peak
	return Color3.new(color.R * scale, color.G * scale, color.B * scale)
end

function BookPrint.prepare(face)
	face.LightInfluence = 1
	for _, item in ipairs(face:GetDescendants()) do
		if item:IsA("GuiObject") then
			if item.BackgroundTransparency < 1 then
				item.BackgroundColor3 = BookPrint.soften(item.BackgroundColor3)
			end
			if item:IsA("TextLabel") then
				item.TextColor3 = BookPrint.soften(item.TextColor3)
			elseif item:IsA("ImageLabel") then
				item.ImageColor3 = BookPrint.soften(item.ImageColor3)
			end
		elseif item:IsA("UIStroke") then
			item.Color = BookPrint.soften(item.Color)
		end
	end
end

-- Replicate only the physical book. Nearby clients supply the visible print.
function BookPrint.newStored(source)
	local book = Instance.new("Part")
	book.Size = source.Size
	book.Material = source.Material
	book.CastShadow = false
	book.TopSurface = Enum.SurfaceType.Smooth
	book.BottomSurface = Enum.SurfaceType.Smooth
	local side = source:FindFirstChild("BookRightSpine")
	local spine = side and side:FindFirstChild("SpineDesign")
	book.Color = if spine then spine.BackgroundColor3 else source.Color
	book:AddTag("StoredBook")
	return book
end

local face = Enum.NormalId
BookPrint.fullPixels = 100

-- Left start, right start and page width in the 1536 x 1024 catalog spreads.
-- Relative cropping also works when Roblox resizes a texture for the device.
local defaultCrop = {52, 804, 688}
local pictureCrop = {68, 800, 676}
local magazineCrop = {88, 804, 648}
local crops = {
	DreamAdventure = pictureCrop, MyAdventureJourney = pictureCrop, StrawberryForest = pictureCrop,
	MagazineCover = magazineCrop, JourneyJapan = magazineCrop, GourmetNippon = magazineCrop,
	Newspaper = {148, 800, 592},
	MainichiNewspaper = {72, 808, 660},
	TokyoTimesNewspaper = {68, 804, 668},
}

local function addCoverImage(label, asset, side)
	local image = asset:GetAttribute("CoverImage")
	if not image then return end
	local crop = crops[asset.Name] or defaultCrop
	local left = side == face.Front
	if asset.Name == "TokyoTimesNewspaper" then left = not left end
	local x = if left then crop[1] else crop[2]
	local width = crop[3]
	-- The title underneath remains visible while the image loads.
	label.ClipsDescendants = true
	local art = Instance.new("ImageLabel")
	art.Name = "CoverArt"
	art.BackgroundTransparency = 1
	art.Position = UDim2.fromScale(-x / width, -16 / 992)
	art.Size = UDim2.fromScale(1536 / width, 1024 / 992)
	art.ScaleType = Enum.ScaleType.Stretch
	art.Image = image
	art.ZIndex = 2
	art.Parent = label
end

-- The full editions are 100 pixels per stud. All stored artwork uses relative sizes.
function BookPrint.makeFace(asset, side)
	if side == face.Top or side == face.Bottom or side == face.Right then
		local edge = asset:FindFirstChild("BookPaperEdge" .. side.Name)
		if not edge then return end
		local copy = edge:Clone()
		copy.Active = false
		return copy
	end

	local spine = asset:FindFirstChild("BookRightSpine")
	local design = spine and spine:FindFirstChild("SpineDesign")
	local title = design and design:FindFirstChild("SpineTitle")
	if not title then return end
	local gui = Instance.new("SurfaceGui")
	gui.Name = "BookPrint" .. side.Name
	gui.Face = side
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = BookPrint.fullPixels
	gui.LightInfluence = 1
	gui.Active = false

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BorderSizePixel = 0
	label.BackgroundColor3 = design.BackgroundColor3
	label.TextColor3 = title.TextColor3
	label.Font = title.Font
	label.TextScaled = true
	label.TextWrapped = true
	label.Text = title.Text
	label.Parent = gui
	if side ~= face.Left then
		label.Text = title.Text:gsub("\n", "")
		addCoverImage(label, asset, side)
	end
	return gui
end

-- Build a physical copy without cloning the illustrated GUI trees or their
-- AdventureBookCover tag. Only the original spine and paper edges carry over.
function BookPrint.newHeld(asset)
	if not asset:GetAttribute("CoverImage") then return asset:Clone() end
	local book = Instance.new("Part")
	book.Name = asset.Name
	book.Size = asset.Size
	book.CFrame = asset.CFrame
	book.Color = asset.Color
	book.Material = asset.Material
	book.CastShadow = asset.CastShadow
	book.TopSurface = asset.TopSurface
	book.BottomSurface = asset.BottomSurface
	for _, child in ipairs(asset:GetChildren()) do
		if child:IsA("SurfaceGui") and child.Face ~= face.Front and child.Face ~= face.Back then
			child:Clone().Parent = book
		end
	end
	for _, side in ipairs({face.Front, face.Back}) do
		local cover = BookPrint.makeFace(asset, side)
		if cover then cover.Parent = book end
	end
	return book
end

return BookPrint
