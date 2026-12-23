return function(makePart, map, base, number)
	local can = Instance.new("Model")
	can.Name = "PlotTrashCan" .. number
	local metal = Color3.fromRGB(48, 50, 52)

	local function cylinder(name, diameter, height, y, color, material)
		makePart({
			Name = name,
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(height, diameter, diameter),
			CFrame = CFrame.new(base + Vector3.new(0, y, 0)) * CFrame.Angles(0, 0, math.pi / 2),
			Color = color,
			Material = material,
			CanCollide = false,
		}, can)
	end

	cylinder("Foot", 1.4, 0.16, 0.08, metal, Enum.Material.Metal)
	cylinder("Body", 1.32, 1.8, 1.06, Color3.fromRGB(139, 94, 62), Enum.Material.Wood)
	cylinder("Band", 1.36, 0.1, 1.68, metal, Enum.Material.Metal)
	cylinder("Rim", 1.5, 0.18, 2.05, metal, Enum.Material.Metal)
	cylinder("Opening", 1.12, 0.02, 2.14, Color3.fromRGB(14, 15, 16), Enum.Material.SmoothPlastic)
	can.Parent = map
	return can
end
