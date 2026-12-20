-- A table can center a 2x2 seat between cells. Align adjacent seats to it.
return function(folder, moving, center, seatName)
	if not folder then return center end
	local best, distance = center, 1.011
	for _, chair in ipairs(folder:GetChildren()) do
		if chair == moving or chair.Name ~= seatName or not chair:IsA("Model") then continue end
		local frame = chair:GetBoundingBox()
		if math.abs(frame.Y - center.Y) > 0.25 then continue end
		local dx, dz = center.X - frame.X, center.Z - frame.Z
		local x, z = math.abs(dx), math.abs(dz)
		if math.min(x, z) >= 1.99 or math.max(x, z) < 0.99 then continue end
		local correction = 2 - math.max(x, z)
		if math.abs(correction) >= distance then continue end
		distance = math.abs(correction)
		best = center + (if x >= z then Vector3.xAxis * math.sign(dx) else Vector3.zAxis * math.sign(dz)) * correction
	end
	return best
end
