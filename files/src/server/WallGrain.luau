-- The same tiled finish is used by the showroom, build previews and placed furniture.
local WoodGrain = {}
local transparency = 0.84
local face = Enum.NormalId
local top = {face.Top}
local frontBack = {face.Front, face.Back}
local sides = {face.Left, face.Right}
local edges = {face.Front, face.Back, face.Left, face.Right}

-- Limit overlays to exposed faces. Narrow lattice strips keep the plain base color.
local faces = {
	TableTop = top,
	DrawerFront = {face.Back},
	CabinetDoor = {face.Back},
	CounterTop = top,
	LeftCounterCabinet = edges,
	FrontCounterPanel = frontBack,
	RightSupportPanel = edges,

	-- Shelves face local +X.
	LeftSide = frontBack,
	RightSide = frontBack,
	BackPanel = sides,
	Bottom = {face.Top, face.Right},
	Top = {face.Top, face.Right},
	Shelf1 = {face.Top, face.Right},
	["Wooden Seat"] = top,
	Backrest = frontBack,

	LanternTopFrame = {face.Top, face.Front, face.Back, face.Left, face.Right},
	LanternBottomFrame = edges,
	LampFoot = {face.Right, face.Front, face.Back},
	TaperedWoodBase = frontBack,
	OuterFrame = {face.Bottom, face.Front, face.Back, face.Left, face.Right},
	GridBar = {face.Bottom},

	WindowSideFrame = frontBack,
	WindowHorizontalFrame = frontBack,
	CenterMullion = frontBack,
	WoodenWindowSideFrame = frontBack,
	WoodenWindowTopBottomFrame = frontBack,
	WoodenWindowCenterDivider = frontBack,
	WoodenDoorSideFrame = frontBack,
	WoodenDoorHeader = frontBack,
	WoodenDoorBottomFrame = frontBack,
	WoodenDoorCenterStile = frontBack,
	WoodenDoorLowerPanel = frontBack,
}

function WoodGrain.apply(part, exposedFaces)
	local wall = part:GetAttribute("WallBaseColor") ~= nil
	local selected = if wall then frontBack else exposedFaces or faces[part.Name]
	if part.Material == Enum.Material.Wood then
		-- Preserve the wood-only paint selection without doubling up on grain.
		part:SetAttribute("WoodFinish", true)
		part.Material = Enum.Material.SmoothPlastic
	end
	if not selected then return end
	for _, side in ipairs(selected) do
		local grain = Instance.new("Texture")
		grain.Name = "FurnitureWoodGrain"
		grain.Texture = "rbxassetid://9920625290"
		grain.Face = side
		grain.StudsPerTileU = 6
		grain.StudsPerTileV = 4
		grain.Transparency = transparency
		if wall then
			-- Align the pattern across the stacked panels above and below openings.
			grain.OffsetStudsV = (part.Position.Y + part.Size.Y / 2) % grain.StudsPerTileV
		end
		grain.Parent = part
	end
end

-- Textures have their own transparency, independent of the panel behind them.
function WoodGrain.syncWall(panel)
	for _, child in ipairs(panel:GetChildren()) do
		if child:IsA("Texture") and child.Name == "FurnitureWoodGrain" then
			child.Transparency = if panel.Transparency == 1 then 1 else transparency
		end
	end
end

return WoodGrain
