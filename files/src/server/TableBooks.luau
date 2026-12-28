local TableBooks = {}

function TableBooks.markDamaged(book)
	book:SetAttribute("Damaged", true)
	if book:GetAttribute("IsPlacedShelfBook") then book.Name = "DamagedShelfBook" end
	if book:FindFirstChild("DamageHighlight") then return end
	local highlight = Instance.new("Highlight")
	highlight.Name = "DamageHighlight"
	highlight.FillColor = Color3.fromRGB(235, 35, 43)
	highlight.FillTransparency = 0.52
	highlight.OutlineColor = Color3.fromRGB(255, 56, 60)
	highlight.DepthMode = Enum.HighlightDepthMode.Occluded
	highlight.Parent = book
end

-- Local -Z faces the reader. All layers share the same footprint.
function TableBooks.stackFrame(top, p)
	local side = if math.abs(p.X) > math.abs(p.Z) then Vector3.xAxis * math.sign(p.X)
		else Vector3.zAxis * (if p.Z < 0 then -1 else 1)
	local depth = if side.X == 0 then top.Size.Z else top.Size.X
	-- A 1 x 1.5 cover sits flush with the edge of the 4 x 4 tabletop.
	-- Adjacent readers' stacks meet at a corner without sharing any area.
	local distance = math.max(0, depth / 2 - 0.75)
	return CFrame.lookAt(Vector3.zero, side) * CFrame.new(0, top.Size.Y / 2, -distance)
end

local function inStack(frame, book)
	local p = frame:PointToObjectSpace(book.Position)
	return math.abs(p.X) < 0.01 and math.abs(p.Z) < 0.01, p.Y
end

function TableBooks.hasBooksAtSeat(model, seat)
	local top = model:FindFirstChild("TableTop")
	if not top then return true end
	if not model:FindFirstChild("ReturnedBook") then return false end
	local frame = top.CFrame * TableBooks.stackFrame(top, top.CFrame:PointToObjectSpace(seat.Position))
	for _, book in ipairs(model:GetChildren()) do
		if book:IsA("BasePart") and book:GetAttribute("IsTableBook") and inStack(frame, book) then
			return true
		end
	end
	return false
end

function TableBooks.place(model, book, source, base, height)
	-- A rental keeps its original physical part when it leaves the shelf.
	if book:HasTag("StoredBook") then
		local asset = game:GetService("ReplicatedStorage").ShelfBookAssets[source]
		book:RemoveTag("StoredBook")
		book.Color = asset.Color
		book.CastShadow = asset.CastShadow
		for _, face in ipairs(asset:GetChildren()) do
			if face:IsA("SurfaceGui") then face:Clone().Parent = book end
		end
		if asset:HasTag("AdventureBookCover") then
			book:SetAttribute("CoverSource", asset:GetAttribute("CoverSource"))
			book:AddTag("AdventureBookCover")
		end
	end
	-- Several customers may finish together. Check occupied layers in this
	-- stack without closing pickup gaps or relying on the saved book order.
	local top = model:FindFirstChild("TableTop") or model.CounterTop
	local frame = top.CFrame * base
	local layers = {}
	for _, other in ipairs(model:GetChildren()) do
		if other:IsA("BasePart") and other:GetAttribute("IsTableBook") then
			local sameStack, y = inStack(frame, other)
			if sameStack then
				local half = other.Size.Z / 2
				table.insert(layers, {bottom = y - half, top = y + half})
			end
		end
	end
	table.sort(layers, function(a, b) return a.bottom < b.bottom end)
	height = math.max(0, height)
	for _, layer in ipairs(layers) do
		if height + book.Size.Z <= layer.bottom + 0.0001 then break end
		height = math.max(height, layer.top)
	end
	for _, child in ipairs(book:GetDescendants()) do
		if child:IsA("ClickDetector") or child:IsA("ProximityPrompt") or child:IsA("BillboardGui") then
			child:Destroy()
		end
	end
	book.Name = "ReturnedBook"
	book:SetAttribute("IsPlacedShelfBook", nil)
	book:SetAttribute("ShelfBookBoard", nil)
	book:SetAttribute("ShelfBookCell", nil)
	book:SetAttribute("CustomerHoldingBook", nil)
	book:SetAttribute("ShelfBookSource", source)
	book:SetAttribute("IsTableBook", true)
	if book:GetAttribute("Damaged") then TableBooks.markDamaged(book) end
	book.Anchored = true
	book.CanCollide = false
	book.CanTouch = false
	book.CanQuery = true
	book.CFrame = frame * CFrame.new(0, height + book.Size.Z / 2, 0) * CFrame.Angles(math.pi / 2, 0, 0)
	book.Parent = model
end

return TableBooks
