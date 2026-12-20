local BookCarry = {}

function BookCarry.detach(tool, character)
	local bookVisual = tool:FindFirstChild("BookVisual")
	local chest = character and (character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso"))
	local chestWeld = bookVisual and bookVisual:FindFirstChild("ChestBookWeld")
	if chestWeld then
		chestWeld:Destroy()
	end
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local rightHandIK = humanoid and humanoid:FindFirstChild("BookRightHandIK")
	if rightHandIK then
		rightHandIK:Destroy()
	end
	local handTarget = chest and chest:FindFirstChild("BookRightHandTarget")
	if handTarget then
		handTarget:Destroy()
	end
	if bookVisual and bookVisual:IsA("BasePart") then
		bookVisual.Anchored = true
	end
end

function BookCarry.attach(tool, character)
	local bookVisual = tool:FindFirstChild("BookVisual")
	local chest = character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
	if not bookVisual or not bookVisual:IsA("BasePart") or not chest or not chest:IsA("BasePart") then
		return
	end
	local existingWeld = bookVisual:FindFirstChild("ChestBookWeld")
	if existingWeld then
		existingWeld:Destroy()
	end
	bookVisual.Anchored = false
	local frontOffset = chest.Size.Z / 2 + bookVisual.Size.Z / 2 + 0.70
	bookVisual.CFrame = chest.CFrame * CFrame.new(0, 0.16, -frontOffset) *
		CFrame.Angles(math.rad(-14), 0, 0) * CFrame.Angles(0, math.rad(180), 0)
	local weld = Instance.new("WeldConstraint")
	weld.Name = "ChestBookWeld"
	weld.Part0 = chest
	weld.Part1 = bookVisual
	weld.Parent = bookVisual

	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local rightUpperArm = character:FindFirstChild("RightUpperArm") or character:FindFirstChild("Torso")
	local rightHand = character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm")
	local holdPoint = bookVisual:FindFirstChild("RightHandHoldPoint")
	if humanoid and rightUpperArm and rightHand and holdPoint and holdPoint:IsA("Attachment") then
		local existingIK = humanoid:FindFirstChild("BookRightHandIK")
		if existingIK then
			existingIK:Destroy()
		end
		local existingTarget = chest:FindFirstChild("BookRightHandTarget")
		if existingTarget then
			existingTarget:Destroy()
		end
		local handTargetFrontOffset = chest.Size.Z / 2 + bookVisual.Size.Z / 2 + 0.67
		local handTargetBookCFrame = chest.CFrame * CFrame.new(0, 0.16, -handTargetFrontOffset) *
			CFrame.Angles(math.rad(-14), 0, 0) * CFrame.Angles(0, math.rad(180), 0)
		local handTarget = Instance.new("Attachment")
		handTarget.Name = "BookRightHandTarget"
		handTarget.Position = chest.CFrame:PointToObjectSpace(
			handTargetBookCFrame:PointToWorldSpace(holdPoint.Position)
		)
		handTarget.Parent = chest
		local rightHandIK = Instance.new("IKControl")
		rightHandIK.Name = "BookRightHandIK"
		rightHandIK.Type = Enum.IKControlType.Position
		rightHandIK.ChainRoot = rightUpperArm
		rightHandIK.EndEffector = rightHand
		rightHandIK.Target = handTarget
		rightHandIK.Weight = 1
		rightHandIK.SmoothTime = 0.12
		rightHandIK.Priority = 10
		rightHandIK.Parent = humanoid
	end
end

function BookCarry.makeTool(displayPart, toolName)
	local tool = Instance.new("Tool")
	tool.Name = toolName
	tool.ToolTip = toolName
	tool.RequiresHandle = false
	tool.CanBeDropped = false
	tool:SetAttribute("IsBook", true)
	local lowerToolName = string.lower(toolName)
	local bookSourcePart = displayPart:GetAttribute("ShelfBookSource") or displayPart.Name
	if string.find(lowerToolName, "weekly magazine", 1, true) then
		bookSourcePart = "MagazineCover"
	elseif string.find(lowerToolName, "tokyo times", 1, true) then
		bookSourcePart = "TokyoTimesNewspaper"
	elseif string.find(lowerToolName, "mainichi news", 1, true) then
		bookSourcePart = "MainichiNewspaper"
	end
	tool:SetAttribute("BookSourcePart", bookSourcePart)

	local bookVisual = displayPart:Clone()
	bookVisual.Name = "BookVisual"
	bookVisual:SetAttribute("IsPlacedShelfBook", nil)
	bookVisual:SetAttribute("IsTableBook", nil)
	bookVisual.Anchored = true
	bookVisual.CanCollide = false
	bookVisual.CanTouch = false
	bookVisual.CanQuery = false
	bookVisual.Massless = true
	-- The book is turned 180 degrees on the player's chest, so its local X and Z sides are reversed.
	local positionMarkers = {
		RightHandHoldPoint = Vector3.new(
			-bookVisual.Size.X * 0.42,
			-bookVisual.Size.Y * 0.4,
			bookVisual.Size.Z / 2 + 0.06
		),
		PlayerUp = Vector3.new(0, bookVisual.Size.Y / 2, 0),
		PlayerDown = Vector3.new(0, -bookVisual.Size.Y / 2, 0),
		PlayerLeft = Vector3.new(bookVisual.Size.X / 2, 0, 0),
		PlayerRight = Vector3.new(-bookVisual.Size.X / 2, 0, 0),
		PlayerFront = Vector3.new(0, 0, -bookVisual.Size.Z / 2 - 0.2),
		PlayerBack = Vector3.new(0, 0, bookVisual.Size.Z / 2 + 0.2),
		FrontCoverCenter = Vector3.new(0, 0, -bookVisual.Size.Z / 2),
		BackCoverCenter = Vector3.new(0, 0, bookVisual.Size.Z / 2),
		SpineEdgeCenter = Vector3.new(-bookVisual.Size.X / 2, 0, 0),
		PageEdgeCenter = Vector3.new(bookVisual.Size.X / 2, 0, 0),
	}
	local markerAttachments = {}
	for markerName, position in pairs(positionMarkers) do
		local marker = Instance.new("Attachment")
		marker.Name = markerName
		marker.Position = position
		marker.Parent = bookVisual
		markerAttachments[markerName] = marker
	end
	for _, descendant in ipairs(bookVisual:GetDescendants()) do
		if descendant:IsA("BillboardGui") or descendant:IsA("ProximityPrompt")
			or descendant:IsA("ClickDetector") then
			descendant:Destroy()
		end
	end
	bookVisual.Parent = tool
	return tool
end

function BookCarry.readingPose(character, tool, chairName)
	local originals = {}
	local angles = if chairName == "Sitting Cushion" then {
		Neck = -18, LeftHip = 85, RightHip = 85, LeftKnee = -80, RightKnee = -80,
	} else {}
	for _, joint in ipairs(character:GetDescendants()) do
		local angle = angles[joint.Name]
		if angle and joint:IsA("Motor6D") then
			originals[joint] = joint.C0
			joint.C0 *= CFrame.Angles(math.rad(angle), 0, 0)
		end
	end
	local visual = tool:FindFirstChild("BookVisual")
	local target = Instance.new("Attachment")
	target.Position = Vector3.new(visual.Size.X * 0.42, -visual.Size.Y * 0.4, visual.Size.Z / 2)
	target.Parent = visual
	local left = Instance.new("IKControl")
	left.Name = "ReadingLeftHandIK"
	left.Type = Enum.IKControlType.Position
	left.ChainRoot = character:FindFirstChild("LeftUpperArm")
	left.EndEffector = character:FindFirstChild("LeftHand")
	left.Target = target
	left.SmoothTime = 0.2
	left.Parent = character:FindFirstChildOfClass("Humanoid")
	return function()
		left:Destroy()
		target:Destroy()
		for joint, original in pairs(originals) do
			if joint.Parent then joint.C0 = original end
		end
	end
end

return BookCarry
