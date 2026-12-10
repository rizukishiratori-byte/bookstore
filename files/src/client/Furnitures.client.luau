local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
Workspace:WaitForChild("Furnitures")
Workspace:WaitForChild("Book Products Area")
local landLayout = Workspace:WaitForChild("LandLayout")
local billboards = {}

local function getBillboardPosition(billboard)
	local adornee = billboard.Adornee
	if adornee and adornee:IsA("Attachment") then
		return adornee.WorldPosition
	elseif adornee and adornee:IsA("BasePart") then
		return adornee.Position
	end
	local parent = billboard.Parent
	if parent and parent:IsA("BasePart") then
		return parent.Position
	elseif parent and parent:IsA("Model") then
		return parent:GetPivot().Position
	end
	return nil
end

local function getPlotAtPosition(position)
	for _, plot in ipairs(landLayout:GetChildren()) do
		local centerX = plot:GetAttribute("PlotCenterX")
		local centerZ = plot:GetAttribute("PlotCenterZ")
		local width = plot:GetAttribute("PlotWidth")
		local depth = plot:GetAttribute("PlotDepth")
		if typeof(centerX) == "number" and typeof(centerZ) == "number"
			and typeof(width) == "number" and typeof(depth) == "number"
			and math.abs(position.X - centerX) <= width / 2
			and math.abs(position.Z - centerZ) <= depth / 2 then
			return plot
		end
	end
	return nil
end

local function findFurnitureZone(instance)
	local furnitureLand = Workspace:FindFirstChild("Furnitures")
	local bookProductsArea = Workspace:FindFirstChild("Book Products Area")
	local current = instance.Parent
	while current and current ~= Workspace do
		if current == furnitureLand then
			return {Kind = "Floor", Area = furnitureLand}
		elseif current == bookProductsArea then
			return {Kind = "Floor", Area = bookProductsArea}
		end
		current = current.Parent
	end
	if not string.find(instance.Name, "Floating", 1, true) then
		return nil
	end
	local position = getBillboardPosition(instance)
	local plot = position and getPlotAtPosition(position)
	if plot then
		return {Kind = "Plot", Plot = plot}
	end
	return nil
end

local function addBillboard(instance)
	if not instance:IsA("BillboardGui") then
		return
	end
	local zone = findFurnitureZone(instance)
	if zone then
		instance.Enabled = false
		billboards[instance] = zone
	end
end

for _, descendant in ipairs(Workspace:GetDescendants()) do
	addBillboard(descendant)
end
Workspace.DescendantAdded:Connect(addBillboard)
Workspace.DescendantRemoving:Connect(function(instance)
	billboards[instance] = nil
end)

local elapsed = 0
RunService.Heartbeat:Connect(function(deltaTime)
	elapsed += deltaTime
	if elapsed < 0.15 then
		return
	end
	elapsed = 0

	local character = player.Character
	local rootPart = character and character:FindFirstChild("HumanoidRootPart")
	local rootPosition = rootPart and rootPart.Position
	for billboard, zone in pairs(billboards) do
		if billboard.Parent then
			local inside = false
			if rootPosition and zone.Kind == "Floor" and zone.Area.Parent == Workspace then
				local floor = zone.Area:FindFirstChild("GrayFloor")
				if floor and floor:IsA("BasePart") then
					local localPosition = floor.CFrame:PointToObjectSpace(rootPosition)
					inside = math.abs(localPosition.X) <= floor.Size.X / 2
						and math.abs(localPosition.Z) <= floor.Size.Z / 2
						and localPosition.Y >= -1
						and localPosition.Y <= 50
				end
			elseif rootPosition and zone.Kind == "Plot" and zone.Plot.Parent then
				local centerX = zone.Plot:GetAttribute("PlotCenterX")
				local centerZ = zone.Plot:GetAttribute("PlotCenterZ")
				local width = zone.Plot:GetAttribute("PlotWidth")
				local depth = zone.Plot:GetAttribute("PlotDepth")
				inside = typeof(centerX) == "number" and typeof(centerZ) == "number"
					and typeof(width) == "number" and typeof(depth) == "number"
					and math.abs(rootPosition.X - centerX) <= width / 2
					and math.abs(rootPosition.Z - centerZ) <= depth / 2
			end
			billboard.Enabled = inside
		else
			billboards[billboard] = nil
		end
	end
end)

local kneelingPoses = {
	[Enum.HumanoidRigType.R15] = {
		-- Fold both legs underneath the body in a seiza pose.
		lefthip = CFrame.Angles(math.rad(95), 0, math.rad(-3)),
		righthip = CFrame.Angles(math.rad(95), 0, math.rad(3)),
		leftknee = CFrame.Angles(math.rad(-165), 0, 0),
		rightknee = CFrame.Angles(math.rad(-165), 0, 0),
		leftankle = CFrame.Angles(math.rad(60), 0, 0),
		rightankle = CFrame.Angles(math.rad(60), 0, 0),
		waist = CFrame.Angles(math.rad(4), 0, 0),
		leftshoulder = CFrame.Angles(math.rad(-12), 0, math.rad(-5)),
		rightshoulder = CFrame.Angles(math.rad(-12), 0, math.rad(5)),
		leftelbow = CFrame.Angles(math.rad(-18), 0, 0),
		rightelbow = CFrame.Angles(math.rad(-18), 0, 0),
		leftwrist = CFrame.identity,
		rightwrist = CFrame.identity,
		neck = CFrame.Angles(math.rad(-2), 0, 0),
	},
	[Enum.HumanoidRigType.R6] = {
		lefthip = CFrame.Angles(math.rad(90), 0, math.rad(-3)),
		righthip = CFrame.Angles(math.rad(90), 0, math.rad(3)),
		rootjoint = CFrame.Angles(math.rad(4), 0, 0),
		leftshoulder = CFrame.Angles(math.rad(-12), 0, math.rad(-5)),
		rightshoulder = CFrame.Angles(math.rad(-12), 0, math.rad(5)),
		leftelbow = CFrame.Angles(math.rad(-18), 0, 0),
		rightelbow = CFrame.Angles(math.rad(-18), 0, 0),
		neck = CFrame.Angles(math.rad(-2), 0, 0),
	},
}

local activeKneelingPoses = {}
local function normalizeJointName(name)
	return string.lower(string.gsub(name, "[^%w]", ""))
end

local function beginKneelingPose(humanoid, character)
	local motors = {}
	for _, descendant in ipairs(character:GetDescendants()) do
		if descendant:IsA("Motor6D") then
			table.insert(motors, descendant)
		end
	end
	local animateScript = character:FindFirstChild("Animate")
	local animateWasDisabled = nil
	if animateScript then
		animateWasDisabled = animateScript.Disabled
	end
	if animateScript and animateScript:IsA("LocalScript") then
		-- The default Animate script continually restarts the standard seated
		-- animation. Disable it while this custom pose is active.
		animateScript.Disabled = true
	end
	local animator = humanoid:FindFirstChildOfClass("Animator")
	if animator then
		for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
			track:Stop(0.1)
		end
	end
	activeKneelingPoses[humanoid] = {
		Motors = motors,
		Pose = kneelingPoses[humanoid.RigType] or kneelingPoses[Enum.HumanoidRigType.R15],
		AnimateScript = animateScript,
		AnimateWasDisabled = animateWasDisabled,
		BaseC0 = (function()
			local baseC0 = {}
			for _, motor in ipairs(motors) do
				baseC0[motor] = motor.C0
			end
			return baseC0
		end)(),
	}
end

-- Apply after the character animation step so the default Seat sit animation
-- cannot overwrite the custom seiza pose before it is rendered.
RunService:BindToRenderStep("CushionKneelingPose", Enum.RenderPriority.Character.Value + 1, function()
	local seatedHumanoids = {}
	for _, currentPlayer in ipairs(Players:GetPlayers()) do
		local character = currentPlayer.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local seatPart = humanoid and humanoid.SeatPart
		if humanoid and seatPart and seatPart.Name == "CushionSeat" then
			seatedHumanoids[humanoid] = true
			if not activeKneelingPoses[humanoid] then
				beginKneelingPose(humanoid, character)
			end
		end
	end

	for humanoid, poseState in pairs(activeKneelingPoses) do
		if seatedHumanoids[humanoid] and humanoid.Parent then
			for _, motor in ipairs(poseState.Motors) do
				if motor.Parent then
					local poseOffset = poseState.Pose[normalizeJointName(motor.Name)]
					if poseOffset then
						motor.C0 = poseState.BaseC0[motor] * poseOffset
					end
					motor.Transform = CFrame.identity
				end
			end
		else
			if poseState.AnimateScript and poseState.AnimateScript.Parent and poseState.AnimateWasDisabled == false then
				poseState.AnimateScript.Disabled = false
			end
			for _, motor in ipairs(poseState.Motors) do
				if motor.Parent then
					motor.C0 = poseState.BaseC0[motor]
					motor.Transform = CFrame.identity
				end
			end
			activeKneelingPoses[humanoid] = nil
		end
	end
end)
