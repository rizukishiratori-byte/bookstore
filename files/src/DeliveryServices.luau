-- Real minutes cover preparation and travel together.
-- Set unique developer product IDs for Robux unlocks. Nil Yen means Robux only.
local services = {
	{name = "Japanese Bike", icon = "🚲", cartons = 2, minutes = 3, driveSpeed = 18},
	{name = "Mini Truck", icon = "🛻", Yen = 25000, ProductId = 0, cartons = 4, minutes = 3, driveSpeed = 48, preview = "MiniTruck"},
	{name = "Van", icon = "🚐", Yen = 50000, ProductId = 0, cartons = 6, minutes = 2, driveSpeed = 48, preview = "MiniTruck"},
	{name = "Box Truck", icon = "🚚", ProductId = 0, preview = "MiniTruck", cartons = 12, minutes = 1, driveSpeed = 48},
}
for index, service in ipairs(services) do
	if index > 1 then
		service.key = "Vehicle:" .. service.name
		service.Attribute = "Vehicle_" .. service.name:gsub("%W", "")
	end
end
return services
