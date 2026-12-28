local TweenService = game:GetService("TweenService")
local BookCarry = require(script.Parent:WaitForChild("BookCarry"))
local CartonCarry = {}
local holders = {}
local carried = {}
local inventory = {}
local storage = game:GetService("ServerStorage")

function CartonCarry.received(carton, ownerId)
	if not carton:IsA("Model") or not carton:GetAttribute("IsDeliveryCarton")
		or not carton:GetAttribute("DeliveryReceived") or carton:GetAttribute("DeliveryOwnerUserId") ~= ownerId
		or not carton:FindFirstChild("CartonBase") then return false end
	return true
end

function CartonCarry.loaded(carton, ownerId)
	if not CartonCarry.received(carton, ownerId) then return false end
	for _, item in ipairs(carton:GetChildren()) do
		if item:GetAttribute("IsDeliveryCartonBook") then return true end
	end
	return false
end

function CartonCarry.holder(carton)
	return holders[carton]
end

-- Keep the real carton and its books under the delivery plot for order tracking.
function CartonCarry.lift(character, carton, tool, inventoryPlot)
	local chest = character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local base = carton:FindFirstChild("CartonBase")
	if not chest or not humanoid or humanoid.Health <= 0 or not base
		or carried[character] or holders[carton] or inventory[carton] ~= tool
		or character:FindFirstChildOfClass("Tool") ~= tool then return false end
	local home = carton:GetPivot()
	local plot = inventoryPlot or carton.Parent
	local parts, joints, connections = {}, {}, {}
	local cleanupPose, tween
	local function release()
		if holders[carton] ~= character then return end
		holders[carton], carried[character] = nil, nil
		for _, connection in ipairs(connections) do connection:Disconnect() end
		if tween then tween:Cancel() end
		if cleanupPose then cleanupPose() end
		for _, joint in ipairs(joints) do joint:Destroy() end
		if carton.Parent then
			for part, state in pairs(parts) do
				if part.Parent then
					part.Anchored = true
					part.CFrame = state.home
					part.CanQuery = state.query
					part.CanCollide = state.collide
					part.Massless = state.massless
				end
			end
			carton:SetAttribute("CarryHome", nil)
		end
		if character.Parent then character:SetAttribute("HoldingCarton", nil) end
	end
	holders[carton], carried[character] = character, release
	carton:SetAttribute("CarryHome", home)
	character:SetAttribute("HoldingCarton", true)
	local function join(first, second, offset)
		local weld = Instance.new("Weld")
		weld.Name = "CartonGrip"
		weld.C0 = offset
		weld.Part0, weld.Part1 = first, second
		weld.Parent = second
		table.insert(joints, weld)
		return weld
	end
	local ok, err = pcall(function()
		for _, part in ipairs(carton:GetDescendants()) do
			if not part:IsA("BasePart") then continue end
			parts[part] = {collide = part.CanCollide, massless = part.Massless, query = part.CanQuery, home = part.CFrame}
			part.CanCollide = false
			if not part:GetAttribute("IsCartonGridVisual") then part.CanQuery = true end
			part.Massless = true
			if part ~= base then join(base, part, base.CFrame:ToObjectSpace(part.CFrame)) end
		end
		local hold = CFrame.new(0, -chest.Size.Y * 0.52, -(chest.Size.Z + base.Size.Z) / 2 - 0.12)
		local start = chest.CFrame:ToObjectSpace(base.CFrame)
		if inventoryPlot then
			-- Position the entire carton in storage before it becomes visible to players.
			local offset = chest.CFrame * hold * base.CFrame:Inverse()
			for part, state in pairs(parts) do part.CFrame = offset * state.home end
			start = hold
		end
		for part in pairs(parts) do part.Anchored = false end
		local grip = join(chest, base, start)
		if inventoryPlot then carton.Parent = inventoryPlot end
		cleanupPose = BookCarry.cartonPose(character, base)
		if not inventoryPlot then
			tween = TweenService:Create(grip, TweenInfo.new(0.55, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {C0 = hold})
			tween:Play()
		end
	end)
	if not ok then
		warn("Carton lift failed", err)
		release()
		return false
	end
	table.insert(connections, humanoid.Died:Connect(release))
	table.insert(connections, character.Destroying:Connect(release))
	table.insert(connections, character.AncestryChanged:Connect(function()
		if not character:IsDescendantOf(workspace) then release() end
	end))
	table.insert(connections, character.ChildAdded:Connect(function(child)
		if child:IsA("Tool") and child ~= tool then release() end
	end))
	table.insert(connections, carton.Destroying:Connect(release))
	table.insert(connections, plot:GetAttributeChangedSignal("OwnerUserId"):Connect(release))
	return true
end

function CartonCarry.release(character)
	if carried[character] then carried[character]() end
end

function CartonCarry.hasSpace(player)
	local count = 0
	for _, container in pairs({player.Character, player:FindFirstChildOfClass("Backpack")}) do
		for _, child in ipairs(container:GetChildren()) do
			if child:IsA("Tool") then count += 1 end
		end
	end
	return count < 6
end

function CartonCarry.putDown(carton)
	local tool = inventory[carton]
	if not tool then return end
	local holder = holders[carton]
	if holder then CartonCarry.release(holder) end
	inventory[carton] = nil
	carton:SetAttribute("InInventory", nil)
	tool:Destroy()
end

-- The tool represents the original delivery. Never clone its books into a second save.
function CartonCarry.store(player, carton, equip)
	local backpack = player:FindFirstChildOfClass("Backpack")
	local plot = carton.Parent
	if not backpack or not plot or inventory[carton] or holders[carton]
		or not CartonCarry.received(carton, player.UserId) or not CartonCarry.hasSpace(player) then return false end
	local tool = Instance.new("Tool")
	tool.RequiresHandle = false
	tool.CanBeDropped = false
	tool:SetAttribute("IsDeliveryCarton", true)
	local function updateCount()
		local count = carton:GetAttribute("DeliveryBookCount") or 0
		tool.Name = "Carton (" .. count .. ")"
		tool:SetAttribute("DeliveryBookCount", count)
	end
	inventory[carton] = tool
	carton:SetAttribute("InInventory", true)
	carton.Parent = storage
	updateCount()
	local countChanged = carton:GetAttributeChangedSignal("DeliveryBookCount"):Connect(updateCount)
	local destroyed = carton.Destroying:Connect(function()
		inventory[carton] = nil
		tool:Destroy()
	end)
	tool.Destroying:Connect(function()
		countChanged:Disconnect()
		destroyed:Disconnect()
		if inventory[carton] ~= tool then return end
		inventory[carton] = nil
		local holder = holders[carton]
		if holder then CartonCarry.release(holder) end
		if carton.Parent then
			carton:SetAttribute("InInventory", nil)
			if carton.Parent == storage and plot.Parent then carton.Parent = plot end
		end
	end)
	tool.Unequipped:Connect(function()
		if inventory[carton] ~= tool or not carton.Parent then return end
		local holder = holders[carton]
		if holder then CartonCarry.release(holder) end
		carton.Parent = storage
	end)
	local firstPickup = equip
	tool.Equipped:Connect(function()
		local character = player.Character
		if inventory[carton] ~= tool or not character or tool.Parent ~= character or not carton.Parent then return end
		if tonumber(plot:GetAttribute("OwnerUserId")) ~= player.UserId then return end
		local inventoryPlot = if firstPickup then nil else plot
		if firstPickup then carton.Parent = plot end
		firstPickup = false
		if not CartonCarry.lift(character, carton, tool, inventoryPlot) then
			carton.Parent = storage
			tool.Parent = backpack
		end
	end)
	tool.Parent = backpack
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if equip and humanoid then humanoid:EquipTool(tool) end
	return true
end

return CartonCarry
