local shelfBookCellWidth = 0.15

local function getShelfBookCellCount(board)
	local usableWidth = board.Size.Z - (board.Name == "Bottom" and 0.36 or 0)
	return math.max(1, math.floor((usableWidth + 1e-4) / shelfBookCellWidth))
end

local function getShelfBookCellCFrame(board, book, cellIndex)
	local cellCount = getShelfBookCellCount(board)
	local gridWidth = cellCount * shelfBookCellWidth
	local localZ = -gridWidth / 2 + (cellIndex - 0.5) * shelfBookCellWidth
	local localX = board.Size.X / 2 - 0.5
	return board.CFrame
		* CFrame.new(localX, board.Size.Y / 2 + book.Size.Y / 2, localZ)
		* CFrame.Angles(0, math.rad(180), 0)
end

local function isShelfBookCellOccupied(shelf, boardName, cellIndex)
	local staticLayerIndex = if boardName == "Bottom" then 1 else 2
	local staticBookName = string.format("PeriodicalsLayer%dBook%02d", staticLayerIndex, cellIndex)
	for _, child in ipairs(shelf:GetChildren()) do
		if child.Name == staticBookName then
			return true
		end
		if child:GetAttribute("IsPlacedShelfBook") == true
			and child:GetAttribute("ShelfBookBoard") == boardName
			and child:GetAttribute("ShelfBookCell") == cellIndex then
			return true
		end
	end
	return false
end

return {
	count = getShelfBookCellCount,
	occupied = isShelfBookCellOccupied,
	frame = getShelfBookCellCFrame,
}
