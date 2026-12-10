local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local function disableAutomaticJump(character)
	local humanoid = character:WaitForChild("Humanoid", 10)
	if humanoid and humanoid:IsA("Humanoid") then
		humanoid.AutoJumpEnabled = false
	end
end

player.CharacterAdded:Connect(disableAutomaticJump)
if player.Character then
	task.spawn(disableAutomaticJump, player.Character)
end

local function hideRobloxTouchGui(instance)
	if instance.Name == "TouchGui" and instance:IsA("ScreenGui") then
		instance.Enabled = false
		instance:GetPropertyChangedSignal("Enabled"):Connect(function()
			if instance.Enabled then
				instance.Enabled = false
			end
		end)
	end
end

for _, child in ipairs(playerGui:GetChildren()) do
	hideRobloxTouchGui(child)
end
playerGui.ChildAdded:Connect(hideRobloxTouchGui)

local controlsGui = Instance.new("ScreenGui")
controlsGui.Name = "CustomMobileControls"
controlsGui.ResetOnSpawn = false
controlsGui.IgnoreGuiInset = false
controlsGui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
controlsGui.DisplayOrder = -1
controlsGui.Enabled = UserInputService.TouchEnabled
controlsGui.Parent = playerGui

local joystickBase = Instance.new("Frame")
joystickBase.Name = "MovementJoystick"
joystickBase.AnchorPoint = Vector2.new(0, 1)
joystickBase.Position = UDim2.new(0, 30, 1, -72)
joystickBase.Size = UDim2.fromOffset(160, 160)
joystickBase.BackgroundColor3 = Color3.fromRGB(45, 43, 55)
joystickBase.BackgroundTransparency = 0.78
joystickBase.BorderSizePixel = 0
joystickBase.Active = true
joystickBase.ZIndex = 10
joystickBase.Parent = controlsGui

local joystickBaseCorner = Instance.new("UICorner")
joystickBaseCorner.CornerRadius = UDim.new(1, 0)
joystickBaseCorner.Parent = joystickBase

local joystickBaseStroke = Instance.new("UIStroke")
joystickBaseStroke.Color = Color3.fromRGB(255, 255, 255)
joystickBaseStroke.Transparency = 0.78
joystickBaseStroke.Thickness = 2
joystickBaseStroke.Parent = joystickBase

local joystickKnob = Instance.new("Frame")
joystickKnob.Name = "JoystickKnob"
joystickKnob.AnchorPoint = Vector2.new(0.5, 0.5)
joystickKnob.Position = UDim2.fromScale(0.5, 0.5)
joystickKnob.Size = UDim2.fromOffset(66, 66)
joystickKnob.BackgroundColor3 = Color3.fromRGB(248, 180, 210)
joystickKnob.BackgroundTransparency = 0.66
joystickKnob.BorderSizePixel = 0
joystickKnob.ZIndex = 11
joystickKnob.Parent = joystickBase

local joystickKnobCorner = Instance.new("UICorner")
joystickKnobCorner.CornerRadius = UDim.new(1, 0)
joystickKnobCorner.Parent = joystickKnob

local joystickKnobStroke = Instance.new("UIStroke")
joystickKnobStroke.Color = Color3.fromRGB(255, 255, 255)
joystickKnobStroke.Transparency = 0.72
joystickKnobStroke.Thickness = 2
joystickKnobStroke.Parent = joystickKnob

local jumpButton = Instance.new("TextButton")
jumpButton.Name = "JumpButton"
jumpButton.AnchorPoint = Vector2.new(0.5, 0.5)
jumpButton.Position = UDim2.new(1, -88, 1, -130)
jumpButton.Size = UDim2.fromOffset(92, 92)
jumpButton.BackgroundColor3 = Color3.fromRGB(237, 92, 150)
jumpButton.BackgroundTransparency = 0.68
jumpButton.BorderSizePixel = 0
jumpButton.AutoButtonColor = true
jumpButton.Font = Enum.Font.GothamBold
jumpButton.Text = "↑"
jumpButton.TextColor3 = Color3.fromRGB(255, 255, 255)
jumpButton.TextSize = 44
jumpButton.TextTransparency = 0.3
jumpButton.ZIndex = 10
jumpButton.Parent = controlsGui

local jumpButtonCorner = Instance.new("UICorner")
jumpButtonCorner.CornerRadius = UDim.new(1, 0)
jumpButtonCorner.Parent = jumpButton

local jumpButtonStroke = Instance.new("UIStroke")
jumpButtonStroke.Color = Color3.fromRGB(255, 255, 255)
jumpButtonStroke.Transparency = 0.72
jumpButtonStroke.Thickness = 2
jumpButtonStroke.Parent = jumpButton

local activeJoystickInput
local joystickDirection = Vector2.zero

local function updateJoystick(position)
	local center = joystickBase.AbsolutePosition + joystickBase.AbsoluteSize / 2
	local delta = Vector2.new(position.X - center.X, position.Y - center.Y)
	local travel = math.max(1, joystickBase.AbsoluteSize.X / 2 - joystickKnob.AbsoluteSize.X / 2 - 8)
	if delta.Magnitude > travel then
		delta = delta.Unit * travel
	end
	joystickKnob.Position = UDim2.new(0.5, delta.X, 0.5, delta.Y)
	joystickDirection = Vector2.new(delta.X / travel, -delta.Y / travel)
	if joystickDirection.Magnitude > 1 then
		joystickDirection = joystickDirection.Unit
	end
end

local function resetJoystick()
	activeJoystickInput = nil
	joystickDirection = Vector2.zero
	joystickKnob.Position = UDim2.fromScale(0.5, 0.5)
end

joystickBase.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.Touch
		or input.UserInputType == Enum.UserInputType.MouseButton1 then
		activeJoystickInput = input
		updateJoystick(input.Position)
	end
end)

UserInputService.InputChanged:Connect(function(input)
	if input == activeJoystickInput then
		updateJoystick(input.Position)
	end
end)

UserInputService.InputEnded:Connect(function(input)
	if input == activeJoystickInput then
		resetJoystick()
	end
end)

local function requestJump()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return
	end
	local state = humanoid:GetState()
	if humanoid.FloorMaterial ~= Enum.Material.Air or state == Enum.HumanoidStateType.Seated then
		if state == Enum.HumanoidStateType.Seated then
			humanoid.Sit = false
		end
		humanoid.Jump = true
		humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
	end
end

jumpButton.Activated:Connect(requestJump)

RunService:BindToRenderStep("CustomMobileJoystickMovement", Enum.RenderPriority.Input.Value + 1, function()
	if not activeJoystickInput then
		return
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local camera = Workspace.CurrentCamera
	if not humanoid or not camera then
		return
	end
	local right = Vector3.new(camera.CFrame.RightVector.X, 0, camera.CFrame.RightVector.Z)
	local forward = Vector3.new(camera.CFrame.LookVector.X, 0, camera.CFrame.LookVector.Z)
	if right.Magnitude < 0.001 then
		right = Vector3.new(1, 0, 0)
	else
		right = right.Unit
	end
	if forward.Magnitude < 0.001 then
		forward = Vector3.new(0, 0, -1)
	else
		forward = forward.Unit
	end
	local moveDirection = right * joystickDirection.X + forward * joystickDirection.Y
	if moveDirection.Magnitude > 1 then
		moveDirection = moveDirection.Unit
	end
	humanoid:Move(moveDirection, false)
end)
