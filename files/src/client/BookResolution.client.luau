local tags = game:GetService("CollectionService")
local BookPrint = require(game:GetService("ReplicatedStorage"):WaitForChild("BookPrint"))
local assets = game:GetService("ReplicatedStorage"):WaitForChild("ShelfBookAssets")
local tag = "StoredBook"
local face = Enum.NormalId
local active = {}
local nearby = {}
local templates = {}
local smallTemplates = {}
local smallPixels = 10

-- Minimal edge details for closely packed books.
local function makeSmallFace(asset, side)
	local spine = asset:FindFirstChild("BookRightSpine")
	local design = spine and spine:FindFirstChild("SpineDesign")
	local title = design and design:FindFirstChild("SpineTitle")
	if not title then return end
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Small" .. side.Name
	gui.Face = side
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.LightInfluence = 1
	gui.Active = false
	local mark = Instance.new("Frame")
	mark.BorderSizePixel = 0
	if side == face.Left then
		local accent = design:FindFirstChild("SpineAccent")
		mark.BackgroundColor3 = if accent then accent.BackgroundColor3 else title.TextColor3
		mark.Position = UDim2.fromScale(0, 0.13)
		mark.Size = UDim2.fromScale(1, 0.15)
	else
		mark.BackgroundColor3 = asset.Color
		mark.Size = UDim2.fromScale(1, 1)
	end
	mark.Parent = gui
	return gui
end

local function clear(book)
	nearby[book] = nil
	local faces = active[book]
	if not faces then return end
	active[book] = nil
	for _, gui in pairs(faces) do gui:Destroy() end
end

local function show(book, asset, side, visible, pixels)
	local faces = active[book]
	local current = faces and faces[side]
	if not visible then
		if current then
			current:Destroy()
			faces[side] = nil
			if not next(faces) then active[book] = nil end
		end
		return
	end
	-- Packed covers still show the illustration through gaps in a row.
	local cover = side == face.Front or side == face.Back
	local small = pixels == smallPixels and not cover
	local cache = if small then smallTemplates else templates
	if not cache[asset] then cache[asset] = {} end
	local template = cache[asset][side]
	if not template then
		template = if small then makeSmallFace(asset, side) else BookPrint.makeFace(asset, side)
		if not template then return end
		cache[asset][side] = template
	end
	if current and current.PixelsPerStud == pixels and current.Name == template.Name then return end
	if current then current:Destroy() end
	local gui = template:Clone()
	gui.Archivable = false
	gui.PixelsPerStud = pixels
	if not faces then
		faces = {}
		active[book] = faces
	end
	faces[side] = gui
	gui.Parent = book
end

-- Rebuild nearby occupancy once per container per pass so pickups expose the next cover.
local function occupancy(parent, board, rows)
	if not rows[parent] then rows[parent] = {} end
	local key = board or "Carton"
	local row = rows[parent][key]
	if row then return row end
	row = {}
	rows[parent][key] = row
	for _, child in ipairs(parent:GetChildren()) do
		local cell = child:GetAttribute(if board then "ShelfBookCell" else "CartonCell")
		if cell and child:GetAttribute("ShelfBookBoard") == board
			and child:IsA("BasePart") and child.Transparency < 1 then
			row[cell] = true
		end
	end
	return row
end

local function refresh(book, camera, eye, rows)
	if not book:IsDescendantOf(workspace) or book.Transparency == 1 then
		clear(book)
		return
	end
	local close = (book.Position - eye).Magnitude <= (if nearby[book] then 29 else 24)
	if not close then
		-- Distant stored books already have their spine color on the part.
		-- Keep the existing full print during a visible handoff.
		if not book:FindFirstChild("StockerBookGrip") then
			clear(book)
			return
		end
		local point = camera:WorldToViewportPoint(book.Position)
		local size = camera.ViewportSize
		if point.Z <= 0 or point.X < -64 or point.X > size.X + 64
			or point.Y < -64 or point.Y > size.Y + 64 then
			clear(book)
			return
		end
	end
	nearby[book] = close or nil
	local board = book:GetAttribute("ShelfBookBoard")
	local cell = book:GetAttribute(if board then "ShelfBookCell" else "CartonCell")
	local source = book:GetAttribute("ShelfBookSource")
	local asset = source and assets:FindFirstChild(source)
	if not cell or not asset then return end
	local view = book.CFrame:PointToObjectSpace(eye)
	local held = not board and book:FindFirstChild("StockerBookGrip")
	local sidePixels = if held then BookPrint.fullPixels elseif board then 65 else 35
	local halfHeight = book.Size.Y / 2
	show(book, asset, face.Top, view.Y > halfHeight, sidePixels)
	show(book, asset, face.Bottom, view.Y < -halfHeight, sidePixels)
	-- A player or stocker can lift a book straight from its carton without a Tool.
	if held then
		show(book, asset, face.Front, true, BookPrint.fullPixels)
		show(book, asset, face.Back, true, BookPrint.fullPixels)
		show(book, asset, face.Left, true, BookPrint.fullPixels)
		show(book, asset, face.Right, true, BookPrint.fullPixels)
		return
	end
	local row = occupancy(book.Parent, board, rows)
	local columns = not board and book.Parent:GetAttribute("GridColumns")
	-- Both grids turn books 180 degrees. Front points toward increasing cell numbers.
	local first = columns and (cell - 1) % columns == 0
	local last = columns and cell % columns == 0
	local coverPixels = if board then 25 else 35
	local spinePixels = if board then BookPrint.fullPixels else 75
	-- Leave a minimal print in the gaps between books, even on packed rows.
	show(book, asset, face.Front, view.Z < 0,
		if last or not row[cell + 1] then coverPixels else smallPixels)
	show(book, asset, face.Back, view.Z > 0,
		if first or not row[cell - 1] then coverPixels else smallPixels)
	show(book, asset, face.Left, view.X < 0,
		if not columns or not row[cell + columns] then spinePixels else smallPixels)
	show(book, asset, face.Right, view.X > 0,
		if columns and not row[cell - columns] then sidePixels else smallPixels)
end

tags:GetInstanceRemovedSignal(tag):Connect(clear)
while script.Parent do
	local camera = workspace.CurrentCamera
	if camera then
		local eye = camera.CFrame.Position
		local rows = {}
		local start = os.clock()
		for _, book in ipairs(tags:GetTagged(tag)) do
			if book:HasTag(tag) then refresh(book, camera, eye, rows) end
			if os.clock() - start >= 0.002 then
				task.wait()
				start = os.clock()
			end
		end
	end
	task.wait(0.35)
end
