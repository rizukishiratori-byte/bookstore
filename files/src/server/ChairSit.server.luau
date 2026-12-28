local Workspace = game:GetService("Workspace")
local request = Instance.new("RemoteEvent")
request.Name = "RequestFurnitureSit"
request:SetAttribute("SitDistance", 6)
request.Parent = game:GetService("ReplicatedStorage")

local seatTypes = {ChairSeat = "Wooden Chair", CushionSeat = "Sitting Cushion"}
local bound = setmetatable({}, {__mode = "k"})

local function available(seat)
	return not seat.Disabled and not seat.Occupant and seat.CollisionGroup ~= "BookstoreReservedSeats"
end

local function bindSeat(seat)
	if not seat:IsA("Seat") or not seat.Parent or seatTypes[seat.Name] ~= seat.Parent.Name then return end
	seat.CanTouch = false
	if bound[seat] then return end
	bound[seat] = true
	local function refresh()
		if available(seat) then
			seat:AddTag("AvailableFurnitureSeat")
		else
			seat:RemoveTag("AvailableFurnitureSeat")
		end
	end
	for _, property in ipairs({"Occupant", "Disabled", "CollisionGroup"}) do
		seat:GetPropertyChangedSignal(property):Connect(refresh)
	end
	refresh()
end

request.OnServerEvent:Connect(function(player, seat)
	if typeof(seat) ~= "Instance" or not bound[seat] or not seat:IsDescendantOf(Workspace)
		or seatTypes[seat.Name] ~= seat.Parent.Name or not available(seat) then return end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not humanoid or humanoid.Health <= 0 or humanoid.Sit or humanoid.SeatPart then return end
	if not root or (root.Position - seat.Position).Magnitude > request:GetAttribute("SitDistance") then return end
	seat:Sit(humanoid)
end)

Workspace.DescendantAdded:Connect(bindSeat)
for _, instance in ipairs(Workspace:GetDescendants()) do
	bindSeat(instance)
end
