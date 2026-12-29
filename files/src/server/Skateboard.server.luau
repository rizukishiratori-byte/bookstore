local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

-- Permanent equipment is separate from the six book/carton tools.
local template = Instance.new("Model")
template.Name = "Skateboard"
local rgb = Color3.fromRGB
local berry, grip, cream = rgb(227, 71, 126), rgb(44, 33, 59), rgb(255, 230, 174)
local metal = rgb(142, 153, 175)
local function piece(name, size, frame, color, cylinder)
	local part = Instance.new("Part")
	part.Name = name
	if cylinder then part.Shape = Enum.PartType.Cylinder end
	part.Size, part.CFrame, part.Color = size, frame, color
	part.Material = if color == metal then Enum.Material.Metal else Enum.Material.SmoothPlastic
	part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
	part.Massless = true
	part.Parent = template
	if template.PrimaryPart then
		local weld = Instance.new("WeldConstraint")
		weld.Part0, weld.Part1 = template.PrimaryPart, part
		weld.Parent = part
	else
		template.PrimaryPart = part
	end
	return part
end

-- Keep the original deck length as the grip gets wider.
local crop = Vector2.new(104, 384)
local width = 1.2
local length = crop.Y / crop.X
local straight = length - width
local shell = width + .12
piece("Deck", Vector3.new(shell, .14, straight), CFrame.identity, berry)
piece("Grip", Vector3.new(width, .04, straight), CFrame.new(0, .09, 0), grip)
for _, side in ipairs({-1, 1}) do
	local endFrame = CFrame.new(0, 0, side * straight / 2) * CFrame.Angles(0, 0, math.pi/2)
	piece("DeckEnd", Vector3.new(.14, shell, shell), endFrame, berry, true)
	piece("GripEnd", Vector3.new(.04, width, width), endFrame + Vector3.yAxis * .09, grip, true)
	local z = side * straight * .43
	piece("Truck", Vector3.new(.48, .2, .46), CFrame.new(0, -.16, z), metal)
	piece("Axle", Vector3.new(width + .02, .13, .13), CFrame.new(0, -.27, z), metal, true)
	for _, x in ipairs({-1, 1}) do
		piece("Wheel", Vector3.new(.25, .42, .42), CFrame.new(x * (width / 2 - .01), -.27, z), cream, true)
		piece("Hub", Vector3.new(.04, .22, .22), CFrame.new(x * (width / 2 + .12), -.27, z), berry, true)
	end
end

-- Use the measured 420px asset thumbnail so crop coordinates are independent
-- of the uploaded image's native resolution and padding.
local function deckPrint(name, face, y, sourceX)
	-- Front/back keep canvas X across the deck and canvas Y along its length.
	local frame = CFrame.new(0, y, 0) * CFrame.Angles(math.pi / 2, 0, 0)
	local surface = piece(name, Vector3.new(width, length, .02), frame, grip)
	surface.Transparency = 1
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Artwork"
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = crop.Y / length
	gui.LightInfluence = .5
	gui.MaxDistance = 100
	gui.Parent = surface
	local image = Instance.new("ImageLabel")
	image.Name = "Print"
	image.BackgroundTransparency = 1
	image.Image = "rbxthumb://type=Asset&id=80492586590674&w=420&h=420"
	image.ImageRectOffset = Vector2.new(sourceX, 18)
	image.ImageRectSize = crop
	-- Fill the wider grip with the entire source crop on both faces.
	image.ScaleType = Enum.ScaleType.Stretch
	image.Size = UDim2.fromScale(1, 1)
	Instance.new("UICorner", image).CornerRadius = UDim.new(.5, 0)
	image.Parent = gui
end
deckPrint("GuitarPrint", Enum.NormalId.Front, .105, 84)
deckPrint("SkullPrint", Enum.NormalId.Back, -.065, 227)
template.Parent = ReplicatedStorage

-- Use a faster board knock for takeoff and a short, hollow impact on touchdown.
local function boardImpact(name, playbackSpeed, volume)
	local sound = Instance.new("Sound")
	sound.Name = name
	sound.SoundId = "rbxassetid://9125953259"
	sound.PlaybackSpeed = playbackSpeed
	sound.Volume = volume
	sound.RollOffMinDistance = 10
	sound.RollOffMaxDistance = 55
	sound.Parent = template.PrimaryPart
	return sound
end
boardImpact("SkatePop", 1.55, .5)
local landing = boardImpact("SkateLand", .78, .8)
-- Keep the initial knock and cut off the trailing wheel rattle.
landing.PlaybackRegionsEnabled = true
landing.PlaybackRegion = NumberRange.new(0, .14)
local landingEQ = Instance.new("EqualizerSoundEffect")
landingEQ.LowGain = 3
landingEQ.HighGain = -12
landingEQ.Parent = landing

-- Layer the brighter wheel rattle over the low landing knock.
local crunch = boardImpact("SkateCrunch", 1.2, .75)
crunch.PlaybackRegionsEnabled = true
crunch.PlaybackRegion = NumberRange.new(.14, .46)
local crunchEQ = Instance.new("EqualizerSoundEffect")
crunchEQ.LowGain = -12
crunchEQ.MidGain = 2
crunchEQ.Parent = crunch

local remote = Instance.new("RemoteEvent")
remote.Name = "SetSkateboarding"
local rides, lastMount = {}, {}
local speed = 32
local cycleSeconds = 1.12
local clearance = .59 -- Deck top to bottom of wheels.
local transition = TweenInfo.new(.28, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)

local function restoreMovement(ride)
	local humanoid = ride.humanoid
	if not ride.height or not humanoid.Parent then return end
	if humanoid.WalkSpeed == ride.appliedSpeed then humanoid.WalkSpeed = ride.speed end
	if math.abs(humanoid.HipHeight - ride.height - ride.clearance) < .001 then
		humanoid.HipHeight = ride.height
	end
	ride.height = nil
end

-- Reconstruct the resting hand position independent of the current walk animation.
local function rigLinks(character)
	local links = {}
	for _, joint in ipairs(character:GetDescendants()) do
		if (joint:IsA("Motor6D") or joint:IsA("AnimationConstraint")) and joint.Part1 then
			links[joint.Part1] = joint
		end
	end
	return links
end

local function restingHand(links, root, hand, pitch, bend)
	local part, frame = hand, CFrame.identity
	for _ = 1, 8 do
		if part == root then return frame end
		local joint = links[part]
		if not joint then break end
		local offset = joint.C0
		local name = joint.Name:gsub(" ", "")
		if name == "RightElbow" then
			offset = CFrame.new(offset.Position) * CFrame.Angles(bend, 0, 0) * offset.Rotation
		elseif name == "RightShoulder" then
			offset = CFrame.new(offset.Position) * CFrame.Angles(pitch, 0, .15) * offset.Rotation
		end
		frame = offset * joint.C1:Inverse() * frame
		part = joint.Part0
	end
	return root.CFrame:ToObjectSpace(hand.CFrame)
end
local function changeMode(ride, moving, jumping)
	local humanoid, mount = ride.humanoid, ride.mount
	if ride.tween then ride.tween:Cancel() end
	ride.moving = moving
	local target
	if moving then
		ride.height, ride.speed = humanoid.HipHeight, humanoid.WalkSpeed
		humanoid.HipHeight = ride.height + ride.clearance
		ride.appliedSpeed = ride.speed
		ride.pushStart = workspace:GetServerTimeNow() + transition.Time
		ride.board:SetAttribute("PushStart", ride.pushStart)
		target = ride.deck
	else
		restoreMovement(ride)
		target = ride.grip
	end
	ride.board:SetAttribute("Riding", moving)
	if jumping then
		mount.C0 = target
		return
	end
	local tween = TweenService:Create(mount, transition, {C0 = target})
	ride.tween = tween
	tween:Play()
end

local function jump(ride)
	if ride.airborne or ride.humanoid.Health <= 0 or ride.root.Anchored or ride.humanoid.Sit then return end
	ride.airborne = true
	ride.board.PrimaryPart.SkateLand:Stop()
	ride.board.PrimaryPart.SkateCrunch:Stop()
	ride.board.PrimaryPart.SkatePop:Play()
	ride.idle = 0
	if not ride.moving then
		changeMode(ride, true, true)
	elseif ride.tween then
		ride.tween:Cancel()
		ride.mount.C0 = ride.deck
	end
	local previous = ride.lastTrick
	local trick = math.random(1, if previous then 4 else 5)
	if previous and trick >= previous then trick += 1 end
	ride.lastTrick = trick
	ride.board:SetAttribute("JumpTrick", trick)
end

local function dismount(player)
	local ride = rides[player]
	if not ride then return end
	rides[player] = nil
	for _, connection in ipairs(ride.connections) do connection:Disconnect() end
	if ride.tween then ride.tween:Cancel() end
	restoreMovement(ride)
	ride.board:Destroy()
end

remote.OnServerEvent:Connect(function(player, enabled)
	if enabled == false then dismount(player) return end
	if enabled ~= true or rides[player] or os.clock() - (lastMount[player] or -1) < .2 then return end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local hand = character and (character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm"))
	if not hand or not root or not humanoid or humanoid.Health <= 0 or humanoid.Sit or root.Anchored
		or humanoid.WalkSpeed <= 0 or character:GetAttribute("StockingShelf") then return end
	lastMount[player] = os.clock()
	humanoid:UnequipTools()
	local board = template:Clone()
	local ride = {board = board, humanoid = humanoid, root = root, hand = hand,
		moving = false, idle = 0, connections = {}}
	rides[player] = ride
	local feet = root.Size.Y / 2 + humanoid.HipHeight
	if humanoid.RigType == Enum.HumanoidRigType.R6 then
		local leg = character:FindFirstChild("Left Leg")
		feet += if leg then leg.Size.Y else 2
	end
	local handOffset = if hand.Name == "Right Arm" then -.4 else -.15
	local palmOffset = Vector3.new(hand.Size.X * .25, hand.Size.Y * handOffset, 0)
	-- Raise the carrying hand until the upright deck is 20% longer.
	local low, high = .12, math.pi / 2
	local links = rigLinks(character)
	local contact = restingHand(links, root, hand, low, 0) * palmOffset
	local targetLength = (feet + contact.Y) * 1.2
	-- Keep the upper arm near the torso and lift the palm with the elbow.
	local hasElbow = links[hand] and links[links[hand].Part0]
		and links[links[hand].Part0].Name == "RightElbow"
	local function carryAngles(angle)
		if hasElbow then return -.2, angle end
		return angle, 0
	end
	if hasElbow then low, high = .2, math.rad(145) end
	for _ = 1, 10 do
		local angle = (low + high) / 2
		local point = restingHand(links, root, hand, carryAngles(angle)) * palmOffset
		if feet + point.Y < targetLength then
			low = angle
		else
			high = angle
		end
	end
	local pitch, bend = carryAngles(high)
	contact = restingHand(links, root, hand, pitch, bend) * palmOffset
	board:SetAttribute("CarryPitch", pitch)
	board:SetAttribute("CarryBend", bend)
	local boardLength = math.max(feet + contact.Y, feet * .25)
	local scale = boardLength / (straight + shell)
	board:ScaleTo(scale)
	board:SetAttribute("BoardScale", scale)
	ride.clearance = clearance * scale
	ride.deck = CFrame.new(0, -feet - .11 * scale, 0)
	-- Anchor the tail at foot level so idle arm motion cannot swing it underground.
	local center = Vector3.new(contact.X, -feet + boardLength / 2, contact.Z)
	ride.grip = CFrame.fromMatrix(center, Vector3.zAxis, -Vector3.xAxis, -Vector3.yAxis)
	board:PivotTo(root.CFrame * ride.grip)
	local mount = Instance.new("Motor6D")
	mount.Name = "BoardMount"
	mount.Part0, mount.Part1, mount.C0 = root, board.PrimaryPart, ride.grip
	mount.Parent = board.PrimaryPart
	ride.mount = mount
	board:SetAttribute("FootHeight", feet)
	board:SetAttribute("CycleSeconds", cycleSeconds)
	board:SetAttribute("Riding", false)
	board:AddTag("EquippedSkateboard")
	board.Parent = character
	local function stop()
		if rides[player] == ride then dismount(player) end
	end
	ride.connections = {
		humanoid.Died:Connect(stop),
		humanoid.StateChanged:Connect(function(_, state)
			if rides[player] == ride and state == Enum.HumanoidStateType.Jumping then jump(ride) end
		end),
		humanoid.Seated:Connect(function(sitting) if sitting then stop() end end),
		character.ChildAdded:Connect(function(child) if child:IsA("Tool") then stop() end end),
		player.CharacterRemoving:Connect(stop),
	}
end)
-- Observe replicated horizontal motion rather than trusting a client speed request.
RunService.Heartbeat:Connect(function(dt)
	for player, ride in pairs(rides) do
		local root, humanoid = ride.root, ride.humanoid
		if not root.Parent or not ride.hand.Parent or not ride.board.Parent or not humanoid.Parent then
			dismount(player)
			continue
		end
		local v = root.AssemblyLinearVelocity
		local state = humanoid:GetState()
		if state == Enum.HumanoidStateType.Jumping or humanoid.FloorMaterial == Enum.Material.Air then
			-- Network-owned rigs can replicate the ascent after the brief Jumping state.
			if state == Enum.HumanoidStateType.Freefall and v.Y > 7 then jump(ride) end
			continue
		end
		if ride.airborne then
			ride.airborne = false
			ride.board.PrimaryPart.SkatePop:Stop()
			ride.board.PrimaryPart.SkateLand:Play()
			ride.board.PrimaryPart.SkateCrunch:Play()
			ride.board:SetAttribute("JumpTrick", nil)
		end
		local moving = v.X*v.X + v.Z*v.Z > (if ride.moving then .25 else 1)
		if moving and not root.Anchored and humanoid.WalkSpeed > 0 then
			ride.idle = 0
			if not ride.moving then changeMode(ride, true) end
			-- Accelerate on the right-foot stroke and coast between pushes.
			local cycles = (workspace:GetServerTimeNow() - ride.pushStart) / cycleSeconds
			if cycles >= .27 and humanoid.WalkSpeed == ride.appliedSpeed then
				local target = if cycles % 1 >= .27 and cycles % 1 < .65 then speed else speed - 3
				if target ~= ride.appliedSpeed then
					humanoid.WalkSpeed = target
					ride.appliedSpeed = target
				end
			end
		elseif ride.moving then
			ride.idle += dt
			if ride.idle >= .35 then changeMode(ride, false) end
		end
	end
end)
Players.PlayerRemoving:Connect(function(player)
	dismount(player)
	lastMount[player] = nil
end)
remote.Parent = ReplicatedStorage
