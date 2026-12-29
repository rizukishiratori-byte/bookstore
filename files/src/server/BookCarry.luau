local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BookPrint = require(ReplicatedStorage:WaitForChild("BookPrint"))
local BookCarry = {}

-- Keep the physical book definitions with the server's existing book tools.
-- Source names identify the same book in inventory, cartons and shelf saves.
local pictureBooks = "Children's Books & Picture Books"
local encyclopedias = "Illustrated Encyclopedias"
local study = "Study Guides & Textbooks"
local paperbacks = "Pocket Paperbacks"
BookCarry.AgeSpecificBooks = {
	{Name = "Dream Adventure", Source = "DreamAdventure", Type = pictureBooks, ImageAssetId = "rbxassetid://132176866913584"},
	{Name = "My Adventure Journey", Source = "MyAdventureJourney", Type = pictureBooks, ImageAssetId = "rbxassetid://104438541415386"},
	{Name = "Strawberry Forest", Source = "StrawberryForest", Type = pictureBooks, ImageAssetId = "rbxassetid://133033838633012"},
	{Name = "Animal Encyclopedia", Source = "AnimalEncyclopedia", Type = encyclopedias, ImageAssetId = "rbxassetid://129927919711111"},
	{Name = "Sea Creatures Encyclopedia", Source = "SeaCreaturesEncyclopedia", Type = encyclopedias, ImageAssetId = "rbxassetid://111388198360086"},
	{Name = "Plant Encyclopedia", Source = "PlantEncyclopedia", Type = encyclopedias, ImageAssetId = "rbxassetid://111910683072707"},
	{Name = "Study Guide", Source = "StudyGuide", Type = study, ImageAssetId = "rbxassetid://105400845215230", Spine = "お\nべ\nん\nき\nょ\nう\nガ\nイ\nド"},
	{Name = "I Can Do It! Work Book", Source = "ICanDoItWorkBook", Type = study, ImageAssetId = "rbxassetid://132381274739958", Spine = "で\nき\nる\n！\nド\nリ\nル"},
	{Name = "Ready To Learn", Source = "ReadyToLearn", Type = study, ImageAssetId = "rbxassetid://79132373740728", Spine = "ま\nな\nび\nの\nじ\nゅ\nん\nび"},
	{Name = "A Story Begins with a Cat", Source = "CatStory", Type = paperbacks, ImageAssetId = "rbxassetid://134580306099534", Spine = "ね\nこ\nと\n、\nは\nじ\nま\nる\n物\n語", SpineColor = "963D91", Trim = "FFACCB"},
	{Name = "The Little Library", Source = "LittleLibrary", Type = paperbacks, ImageAssetId = "rbxassetid://109694935157307", Spine = "小\nさ\nな\n図\n書\n館", SpineColor = "53613A", Trim = "EBC382"},
	{Name = "The Library of Stars", Source = "LibraryOfStars", Type = paperbacks, ImageAssetId = "rbxassetid://121089650967375", Spine = "星\n空\nの\n図\n書\n館", SpineColor = "232959", Trim = "DEA5EE"},
}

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

local function handIK(humanoid, name, upperArm, hand, handTarget)
	local ik = Instance.new("IKControl")
	ik.Name = name
	ik.Type = Enum.IKControlType.Position
	ik.ChainRoot = upperArm
	ik.EndEffector = hand
	ik.Target = handTarget
	ik.Weight = 1
	ik.SmoothTime = 0.12
	ik.Priority = 10
	ik.Parent = humanoid
	return ik
end

-- The same arm solver used for individual books follows two side grips during the lift.
function BookCarry.cartonPose(character, base, reversed)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local controls, shoulders = {}, {}
	for _, side in ipairs({"Left", "Right"}) do
		local sign = if side == "Left" then -1 else 1
		local arm = character:FindFirstChild(side .. "UpperArm")
		local hand = character:FindFirstChild(side .. "Hand")
		if arm and hand then
			local target = Instance.new("Attachment")
			target.Name = side .. "CartonGrip"
			local facing = if reversed then -1 else 1
			target.Position = Vector3.new(facing * sign * (base.Size.X / 2 + 0.19), 0.24, facing * base.Size.Z * 0.22)
			target.Parent = base
			table.insert(controls, target)
			table.insert(controls, handIK(humanoid, side .. "CartonIK", arm, hand, target))
		else
			local torso = character:FindFirstChild("Torso")
			local shoulder = torso and torso:FindFirstChild(side .. " Shoulder")
			if shoulder then
				shoulders[shoulder] = shoulder.C0
				shoulder.C0 *= CFrame.Angles(0, 0, sign * math.rad(58))
			end
		end
	end
	return function()
		for _, control in ipairs(controls) do control:Destroy() end
		for joint, original in pairs(shoulders) do
			if joint.Parent then joint.C0 = original end
		end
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
		handIK(humanoid, "BookRightHandIK", rightUpperArm, rightHand, handTarget)
	end
end

function BookCarry.makeTool(displayPart, toolName)
	local tool = Instance.new("Tool")
	tool.Name = toolName
	tool.ToolTip = toolName
	tool.RequiresHandle = false
	tool.CanBeDropped = false
	tool:SetAttribute("IsBook", true)
	tool:SetAttribute("RentalCount", displayPart:GetAttribute("RentalCount"))
	tool:SetAttribute("Damaged", displayPart:GetAttribute("Damaged"))
	local lowerToolName = string.lower(toolName)
	local bookSourcePart = displayPart:GetAttribute("ShelfBookSource") or displayPart.Name
	if string.find(lowerToolName, "weekly magazine", 1, true) then
		bookSourcePart = "MagazineCover"
	elseif string.find(lowerToolName, "tokyo times", 1, true) then
		bookSourcePart = "TokyoTimesNewspaper"
	elseif string.find(lowerToolName, "mainichi news", 1, true) then
		bookSourcePart = "MainichiNewspaper"
	elseif lowerToolName == "journey japan" then
		bookSourcePart = "JourneyJapan"
	elseif lowerToolName == "gourmet nippon" then
		bookSourcePart = "GourmetNippon"
	end
	tool:SetAttribute("BookSourcePart", bookSourcePart)

	-- Look up the canonical title even when the pickup is named ReturnedBook
	-- or a showroom part shares a name with a different newspaper.
	local assets = ReplicatedStorage:FindFirstChild("ShelfBookAssets")
	local template = assets and assets:FindFirstChild(bookSourcePart)
	local bookVisual = BookPrint.newHeld(template or displayPart)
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

-- Use the actual customer tool throughout the pass. The assistant's left
-- arm and the weld supporting any table returns remain untouched.
function BookCarry.handoff(guide, customer, book, pickup)
	local tweenService = game:GetService("TweenService")
	local tool = BookCarry.makeTool(book, "CustomerBook")
	local visual = tool.BookVisual
	local controls = {}
	local function reach(nav, target)
		local arm = nav.character:FindFirstChild("RightUpperArm")
		local hand = nav.character:FindFirstChild("RightHand")
		if not arm or not hand then return end
		local ik = handIK(nav.humanoid, "HandoffIK", arm, hand, target)
		ik.Priority = 20
		ik.SmoothTime = .07
		table.insert(controls, ik)
		return ik
	end
	local function move(frame, seconds)
		local tween = tweenService:Create(visual, TweenInfo.new(seconds, Enum.EasingStyle.Sine,
			Enum.EasingDirection.InOut), {CFrame = frame})
		tween:Play()
		task.wait(seconds)
		return guide.active() and customer.active()
	end
	local function animate()
		guide:face(book.Position)
		customer:face(guide:position())
		local start = book.CFrame
		local outward = -start.RightVector
		local grip = Instance.new("Attachment")
		grip.Position = Vector3.new(-book.Size.X * .42, 0, 0)
		grip.Parent = book
		table.insert(controls, grip)
		local giving = reach(guide, grip)
		task.wait(.32)
		if not guide.active() or not customer.active() or not pickup() then return end
		visual.CFrame = start
		visual.Parent = workspace
		grip.Parent = visual
		if not move(start + outward * (book.Size.X + .12), .3) then return end
		-- Shift to the opposite edge so the reader can grasp the free side.
		tweenService:Create(grip, TweenInfo.new(.32), {
			Position = Vector3.new(visual.Size.X * .42, -visual.Size.Y * .14, 0),
		}):Play()
		local chest = guide.character:FindFirstChild("UpperTorso") or guide.root
		if not move(chest.CFrame * CFrame.new(.85, .25, -1.15) * CFrame.Angles(0, math.pi, -.12), .32) then return end
		-- Carry the copy around the torso when the reader is behind the assistant.
		local towardReader = customer:position() - guide:position()
		if chest.CFrame.LookVector:Dot(towardReader) < 0 then
			local side = if chest.CFrame.RightVector:Dot(towardReader) < 0 then -1 else 1
			if not move(chest.CFrame * CFrame.new(side * 1.45, .4, -.15)
				* CFrame.Angles(0, side * math.pi / 2, 0), .2) then return end
		end
		guide:face(customer:position())
		local recipient = customer.character:FindFirstChild("UpperTorso") or customer.root
		local finish = recipient.CFrame * CFrame.new(0, .16, -recipient.Size.Z / 2 - visual.Size.Z / 2 - .7)
			* CFrame.Angles(math.rad(-14), 0, 0) * CFrame.Angles(0, math.pi, 0)
		local middle = chest.Position:Lerp(recipient.Position, .5) + Vector3.yAxis * .38
		if not move(CFrame.new(middle) * finish.Rotation, .38) then return end
		reach(customer, visual.RightHandHoldPoint)
		task.wait(.22)
		if giving then giving.Enabled = false end
		move(finish, .3)
	end
	local ok, err = pcall(animate)
	for _, instance in ipairs(controls) do instance:Destroy() end
	visual.Parent = tool
	if not ok then warn("Book handoff animation failed", err) end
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
