local Accommodation = {}

function Accommodation.findTool(player, source)
	for _, container in pairs({player.Character, player:FindFirstChildOfClass("Backpack")}) do
		for _, tool in ipairs(container:GetChildren()) do
			if tool:IsA("Tool") and tool:GetAttribute("IsBook") and tool:GetAttribute("BookSourcePart") == source
				and not tool:GetAttribute("Damaged") and tool:FindFirstChild("BookVisual") then return tool end
		end
	end
end

function Accommodation.prompt(player, title)
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Assist"
	prompt.ObjectText = title
	prompt.MaxActivationDistance = 8
	prompt.RequiresLineOfSight = false
	prompt:SetAttribute("RequestOwner", player.UserId)
	return prompt
end

function Accommodation.isTargetShelf(player, shelf)
	local direction = player:FindFirstChild("AccommodationTarget")
	local book = direction and direction.Value
	return book and shelf and book.Parent == shelf and book:GetAttribute("IsPlacedShelfBook")
end

function Accommodation.take(player, shelf)
	if not Accommodation.isTargetShelf(player, shelf) then return false end
	local book = player.AccommodationTarget.Value
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if root and humanoid and (root.Position - book.Position).Magnitude <= 8 and Accommodation.pickup
		and not character:GetAttribute("HoldingCarton") and not Accommodation.findTool(player, book:GetAttribute("ShelfBookSource")) then
		humanoid:UnequipTools()
		Accommodation.pickup(player, shelf, book, 8)
	end
	return true
end

function Accommodation.clear(visit)
	if visit.shelfPrompt then visit.shelfPrompt:Destroy() end
	if visit.direction then visit.direction:Destroy() end
	visit.direction, visit.shelfPrompt = nil, nil
end

function Accommodation.point(visit, target, title)
	if visit.direction and visit.direction.Value == target then return end
	if visit.shelfPrompt then
		visit.shelfPrompt:Destroy()
		visit.shelfPrompt = nil
	end
	if not visit.direction then
		visit.direction = Instance.new("ObjectValue")
		visit.direction.Name = "AccommodationTarget"
		visit.direction:SetAttribute("Source", target:GetAttribute("ShelfBookSource"))
		visit.direction.Parent = visit.player
	end
	visit.direction.Value = target
	if target == visit.requestedBook then
		local prompt = Accommodation.prompt(visit.player, title)
		prompt.Name = "HandleRequestedBook"
		prompt.ActionText = "Handle Books"
		prompt.Triggered:Connect(function(player)
			if player == visit.player and visit.requestedBook == target then
				Accommodation.take(player, target.Parent)
			end
		end)
		visit.shelfPrompt = prompt
		prompt.Parent = target
	end
end

return Accommodation
