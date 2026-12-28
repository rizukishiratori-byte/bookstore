-- Published to Build Mode by loadBuildHelper. Both sides measure the boards independent of
-- the model pivot, books, and which way the shelf faces.
local ShelfStack = {}
local tolerance = 0.02

function ShelfStack.isShelf(name)
	return name == "Single Wooden Shelf" or name == "Double Wooden Shelf"
end

function ShelfStack.bounds(model)
	if ShelfStack.isShelf(model.Name) then
		local top, bottom = model:FindFirstChild("Top"), model:FindFirstChild("Bottom")
		if top and bottom then
			local center = (top.Position + bottom.Position) / 2
			local height = top.Position.Y - bottom.Position.Y + (top.Size.Y + bottom.Size.Y) / 2
			return CFrame.new(center) * top.CFrame.Rotation, Vector3.new(top.Size.X, height, top.Size.Z)
		end
	end
	return model:GetBoundingBox()
end

function ShelfStack.fits(top, frame, size)
	local center = top.CFrame:PointToObjectSpace(frame.Position)
	return math.abs(frame.RightVector:Dot(top.CFrame.RightVector)) >= 0.999
		and math.abs(center.X) + size.X / 2 <= top.Size.X / 2 + tolerance
		and math.abs(center.Z) + size.Z / 2 <= top.Size.Z / 2 + tolerance
end

-- A broad-phase hit on a neighboring shelf (including its books) only blocks
-- placement when the two shelf bodies actually intersect.
function ShelfStack.canTouch(part, frame, size, support)
	-- The supporting shelf and its contents are below the placement plane.
	if part:IsDescendantOf(support.Parent) then return true end
	if part:FindFirstAncestor("BookstoreStaff") then return true end
	if part.Name == "BuildModeCeilingLightSelectHitbox" then return true end
	local model = part:FindFirstAncestor("Single Wooden Shelf") or part:FindFirstAncestor("Double Wooden Shelf")
	if not model then return false end
	local other, extent = ShelfStack.bounds(model)
	local center = other:PointToObjectSpace(frame.Position)
	local right = other:VectorToObjectSpace(frame.RightVector)
	local look = other:VectorToObjectSpace(frame.LookVector)
	local width = math.abs(right.X) * size.X + math.abs(look.X) * size.Z
	local depth = math.abs(right.Z) * size.X + math.abs(look.Z) * size.Z
	-- Older saved pivots include the front grid trim. Allow a small edge
	-- discrepancy without admitting another shelf in the same grid cell.
	local edgeTolerance = 0.08
	return math.abs(center.Y) >= (extent.Y + size.Y) / 2 - tolerance
		or math.abs(center.X) >= (extent.X + width) / 2 - edgeTolerance
		or math.abs(center.Z) >= (extent.Z + depth) / 2 - edgeTolerance
end

return ShelfStack
