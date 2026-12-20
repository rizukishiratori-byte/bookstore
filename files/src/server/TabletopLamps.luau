-- Resolve support from the current placement so old saves and individually
-- repositioned lamps use the same rules as newly placed lamps.
return function(support, tabletops)
	local lamps = {}
	if not support then return lamps end
	for _, top in ipairs(tabletops) do
		if not top:IsDescendantOf(support) then continue end
		for _, lamp in ipairs(support.Parent:GetChildren()) do
			if lamp.Name ~= "Table Lamp" or not lamp:IsA("Model") then continue end
			local frame, size = lamp:GetBoundingBox()
			local bottom = frame.Position - Vector3.new(0, size.Y / 2, 0)
			local point = top.CFrame:PointToObjectSpace(bottom)
			if math.abs(point.Y - top.Size.Y / 2) <= 0.05
				and math.abs(point.X) <= top.Size.X / 2
				and math.abs(point.Z) <= top.Size.Z / 2 then
				lamps[lamp] = support:GetPivot():ToObjectSpace(lamp:GetPivot())
			end
		end
	end
	return lamps
end
