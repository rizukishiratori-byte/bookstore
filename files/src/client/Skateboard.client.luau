-- Apply the riding stance after Roblox animates the rig. This runs for every
-- visible rider, leaving normal input, jumping and camera controls intact.
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local player = game:GetService("Players").LocalPlayer
local riders = {}
local tag = "EquippedSkateboard"

-- Roblox drives footsteps from humanoid velocity even when Animate is paused.
local function updateFootsteps(ride, riding)
	local sound = riding and ride.root and ride.root:FindFirstChild("Running") or nil
	if sound and not (sound:IsA("Sound") or sound:IsA("AudioPlayer")) then sound = nil end
	if sound ~= ride.mutedSteps then
		local previous = ride.mutedSteps
		if previous and previous.Parent then previous.Volume = ride.stepVolume end
		ride.mutedSteps = sound
		ride.stepVolume = sound and sound.Volume
	end
	if sound and sound.Volume ~= 0 then sound.Volume = 0 end
end

local function updateWheels(ride, deck, riding)
	local sound = ride.wheels
	local humanoid = ride.humanoid
	local moving = riding and deck and ride.root and ride.root.Parent and humanoid and humanoid.Parent
		and humanoid.Health > 0 and humanoid.FloorMaterial ~= Enum.Material.Air
		and humanoid:GetState() ~= Enum.HumanoidStateType.Jumping
	local velocity = moving and ride.root.AssemblyLinearVelocity or Vector3.zero
	local speed = Vector3.new(velocity.X, 0, velocity.Z).Magnitude
	if speed < 1 then
		if sound and sound.Playing then sound:Stop() end
		return
	end
	if not sound or sound.Parent ~= deck then
		if sound then sound:Destroy() end
		sound = Instance.new("Sound")
		sound.Name = "SkateboardRoll"
		sound.SoundId = "rbxassetid://9125955711"
		sound.Looped = true
		sound.RollOffMinDistance = 10
		sound.RollOffMaxDistance = 55
		sound.Parent = deck
		ride.wheels = sound
	end
	local fraction = math.min(speed / 32, 1)
	sound.Volume = .42 * fraction
	sound.PlaybackSpeed = .75 + .4 * fraction
	if not sound.Playing then sound:Play() end
end

local function setRiding(ride, riding)
	updateFootsteps(ride, riding)
	if not riding then
		local animate = ride.pausedAnimate
		ride.pausedAnimate = nil
		if animate and animate.Parent then animate.Enabled = true end
		return
	end
	local character = ride.character
	if character ~= player.Character or ride.pausedAnimate then return end
	local animate = character:FindFirstChild("Animate")
	if not animate or not animate:IsA("LocalScript") or not animate.Enabled then return end
	ride.pausedAnimate = animate
	animate.Enabled = false
	-- Disabling Animate doesn't stop loops that are already playing.
	local animator = ride.humanoid and ride.humanoid:FindFirstChildOfClass("Animator")
	if animator then
		for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
			local priority = track.Priority
			if priority == Enum.AnimationPriority.Core or priority == Enum.AnimationPriority.Movement
				or priority == Enum.AnimationPriority.Idle then
				track:Stop(.1)
			end
		end
	end
end

local function add(board)
	local character = board.Parent
	if riders[board] or not character or not character:IsA("Model") then return end
	local joints = {}
	local ride = {character = character, joints = joints, lean = 0, applied = {}, blend = 0, phase = 0, push = 0}
	local function register(part)
		if part:IsA("Motor6D") or part:IsA("AnimationConstraint") then
			joints[part.Name:gsub(" ", "")] = part
		elseif part.Name == "HumanoidRootPart" and part:IsA("BasePart") then
			ride.root = part
		elseif part:IsA("Humanoid") then
			ride.humanoid = part
		end
	end
	for _, part in ipairs(character:GetDescendants()) do register(part) end
	ride.added = character.DescendantAdded:Connect(register)
	riders[board] = ride
end

local function reset(ride)
	for joint, pose in pairs(ride.applied) do
		if joint.Parent then joint.Transform = pose end
	end
	table.clear(ride.applied)
end
CollectionService:GetInstanceAddedSignal(tag):Connect(add)
CollectionService:GetInstanceRemovedSignal(tag):Connect(function(board)
	local ride = riders[board]
	if ride then
		ride.added:Disconnect()
		if ride.wheels then ride.wheels:Destroy() end
		reset(ride)
		setRiding(ride, false)
	end
	riders[board] = nil
end)
for _, board in ipairs(CollectionService:GetTagged(tag)) do add(board) end

RunService.PreAnimation:Connect(function()
	for _, ride in pairs(riders) do reset(ride) end
end)

local function pose(ride, joint, transform, weight)
	if not joint or not joint.Parent then return end
	ride.applied[joint] = joint.Transform
	joint.Transform = joint.Transform:Lerp(transform, weight or ride.blend)
end

local function rotate(ride, joint, rotation, weight)
	if not joint then return end
	local basis = joint.C0.Rotation
	pose(ride, joint, basis:Inverse() * rotation * basis, weight)
end

local function align(a, b)
	local axis = a:Cross(b)
	if axis.Magnitude < .0001 then return CFrame.identity end
	return CFrame.fromAxisAngle(axis.Unit, math.atan2(axis.Magnitude, a:Dot(b)))
end

-- Solve in root space so both soles reach their targets on scaled R15 rigs.
local function leg(ride, torso, side, sole, yaw)
	local joints = ride.joints
	local hip, knee, ankle = joints[side.."Hip"], joints[side.."Knee"], joints[side.."Ankle"]
	if not hip or not hip.Part1 then return end
	local facing = CFrame.Angles(0, yaw, 0)
	local start = torso * hip.C0
	if not knee or not ankle or not ankle.Part1 then
		-- R6 has a single rigid leg. Keep it attached at the hip.
		local direction = sole - start.Position
		local tilt = align(-Vector3.yAxis, direction)
		pose(ride, hip, start.Rotation:Inverse() * tilt * facing * hip.C1.Rotation)
		return
	end
	local foot = CFrame.new(sole + Vector3.yAxis * (ankle.Part1.Size.Y / 2)) * facing
	local target = (foot * ankle.C1).Position
	local upper = knee.C0.Position - hip.C1.Position
	local lower = ankle.C0.Position - knee.C1.Position
	local a, b = upper.Magnitude, lower.Magnitude
	local delta = target - start.Position
	if a < .01 or b < .01 or delta.Magnitude < .01 then return end
	local axis = delta.Unit
	local length = math.clamp(delta.Magnitude, math.abs(a-b) + .001, a+b - .001)
	local along = (length*length + a*a - b*b) / (2*length)
	local forward = facing.LookVector
	local pole = forward - axis * forward:Dot(axis)
	if pole.Magnitude < .001 then return end
	local bend = axis * along + pole.Unit * math.sqrt(math.max(0, a*a - along*along))
	local thigh = align(facing * upper, bend) * facing
	local shin = align(facing * lower, axis * length - bend) * facing
	pose(ride, hip, start.Rotation:Inverse() * thigh * hip.C1.Rotation)
	pose(ride, knee, (thigh * knee.C0.Rotation):Inverse() * shin * knee.C1.Rotation)
	pose(ride, ankle, (shin * ankle.C0.Rotation):Inverse() * facing * ankle.C1.Rotation)
end

local function smooth(t)
	t = math.clamp(t, 0, 1)
	return t*t*(3-2*t)
end

-- Rotate only the visual rig and deck. The character's movement and camera
-- keep their normal heading even during a full body spin.
local function jumpPose(board, ride, dt)
	local trick = board:GetAttribute("JumpTrick")
	local humanoid = ride.humanoid
	local mount = ride.joints.BoardMount
	if not trick or not mount or mount.Part0 ~= ride.root
		or (humanoid.FloorMaterial ~= Enum.Material.Air and humanoid:GetState() ~= Enum.HumanoidStateType.Jumping) then
		ride.airTime = nil
		return 0, 0, 0
	end
	local gravity = math.max(workspace.Gravity, 1)
	local launch = if humanoid.UseJumpPower then humanoid.JumpPower else math.sqrt(2 * gravity * humanoid.JumpHeight)
	local duration = math.clamp(2 * launch / gravity, .25, 1.4)
	-- Use vertical velocity to catch up when the jump replicates mid-flight.
	local elapsed = (launch - ride.root.AssemblyLinearVelocity.Y) / gravity
	ride.airTime = math.max((ride.airTime or 0) + dt, elapsed)
	local t = math.clamp(ride.airTime / duration, 0, 1)
	local tuck = smooth(t / .24) * smooth((.94 - t) / .24)
	local angle = 2 * math.pi * smooth((t - .1) / .72)
	local spin, flip, body = 0, 0, 0
	if trick == 1 then
		flip = angle -- Kickflip
	elseif trick == 2 then
		flip = -angle -- Heelflip
	elseif trick == 3 then
		spin = angle -- 360 shove-it
	elseif trick == 4 then
		spin, flip = -angle, angle -- Tre flip
	else
		spin, body = angle, angle -- Rider and deck turn together
	end
	local lift = if trick == 5 then .52*tuck else -.14*tuck
	pose(ride, mount, CFrame.new(0, lift, 0) * CFrame.Angles(0, spin, 0) * CFrame.Angles(0, 0, flip), 1)
	return tuck, body, if trick == 5 then lift else .88*tuck
end

RunService.PreSimulation:Connect(function(dt)
	for board, ride in pairs(riders) do
		local root, joints, humanoid = ride.root, ride.joints, ride.humanoid
		local base = joints.Root or joints.RootJoint
		local riding = board:GetAttribute("Riding")
		updateWheels(ride, board.PrimaryPart, riding)
		if not root or not root.Parent or not humanoid then continue end
		setRiding(ride, riding)
		if not base then continue end
		ride.blend = math.clamp(ride.blend + (if riding then dt else -dt)/.28, 0, 1)
		local tuck, bodySpin, footLift = jumpPose(board, ride, dt)
		if ride.airTime then
			ride.blend = 1
			ride.push = 0
		end
		if ride.blend == 0 then
			ride.phase, ride.push, ride.lean = 0, 0, 0
			pose(ride, base, CFrame.identity, 1)
			pose(ride, joints.Waist, CFrame.identity, 1)
			rotate(ride, joints.RightShoulder, CFrame.Angles(board:GetAttribute("CarryPitch") or .12, 0, .15), 1)
			rotate(ride, joints.RightElbow, CFrame.Angles(board:GetAttribute("CarryBend") or 0, 0, 0), 1)
			rotate(ride, joints.RightWrist, CFrame.identity, 1)
			continue
		end

		local velocity = root.AssemblyLinearVelocity
		local speed = math.clamp(Vector3.new(velocity.X, 0, velocity.Z).Magnitude / 32, 0, 1)
		local turn = math.clamp(root.AssemblyAngularVelocity.Y * .045, -.19, .19) * speed
		ride.lean += (turn - ride.lean) * (1 - math.exp(-10 * dt))
		local pushing = riding and not ride.airTime and ride.blend == 1 and speed > .03 and humanoid.FloorMaterial ~= Enum.Material.Air
		if pushing then
			local now = workspace:GetServerTimeNow()
			local elapsed = math.max(0, now - (board:GetAttribute("PushStart") or now))
			ride.phase = (elapsed / board:GetAttribute("CycleSeconds")) % 1
		end
		ride.push = math.clamp(ride.push + (if pushing then dt else -dt) * 8, 0, 1)
		if ride.push == 0 then ride.phase = 0 end

		-- Reach outside the deck, plant, sweep backward, then lift for the glide.
		local t = ride.phase
		local out = smooth(t/.18) * (1 - smooth((t-.55)/.22)) * ride.push
		local plant = smooth((t-.17)/.1) * (1 - smooth((t-.46)/.1)) * smooth((out-.92)/.08)
		local sweep = smooth((t-.24)/.25)
		local feet = board:GetAttribute("FootHeight") or 3
		local scale = board:GetAttribute("BoardScale") or 1
		local drop = (if joints.RightKnee then .075 + .44*out + .54*plant else .26*plant) * scale
		local spin = CFrame.Angles(0, bodySpin, 0)
		local rise = if joints.RightKnee then .22*tuck else footLift
		local shift = spin * CFrame.new(.31*out, rise-drop, 0) * CFrame.Angles(0, -1.15 + .58*out, 0)
		local torso = shift * base.C0 * base.C1:Inverse()
		pose(ride, base, base.C0:Inverse() * shift * base.C0)
		leg(ride, torso, "Left", spin * Vector3.new(-.08, -feet + footLift, -.64 * scale), bodySpin - .58)
		leg(ride, torso, "Right", spin * Vector3.new(.10 + 1.15*out, -feet + footLift + (.19*out - .78*plant) * scale,
			.65 * scale + (-1.12 + 1.72*sweep)*out), bodySpin - 1.12*(1-out))
		rotate(ride, joints.Waist, CFrame.Angles(-.08 - .25*out - .24*tuck, .47 - .22*out, ride.lean))
		rotate(ride, joints.Neck, CFrame.Angles(.06 + .16*out, .65 - .33*out, 0))
		local swing = (.5 - sweep) * out * .55
		local spread = .24 + .12*speed + .32*tuck
		rotate(ride, joints.LeftShoulder, CFrame.Angles(.1 + swing, 0, -spread - ride.lean))
		rotate(ride, joints.RightShoulder, CFrame.Angles(.1 - swing, 0, spread - ride.lean))
		rotate(ride, joints.LeftElbow, CFrame.Angles(.25, 0, 0))
		rotate(ride, joints.RightElbow, CFrame.Angles(.25, 0, 0))
	end
end)
