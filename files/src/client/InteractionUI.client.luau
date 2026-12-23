local Players = game:GetService("Players")
local Prompts = game:GetService("ProximityPromptService")
local Input = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local TextService = game:GetService("TextService")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local plum = Color3.fromRGB(43, 26, 39)
local rose = Color3.fromRGB(255, 175, 199)
local cream = Color3.fromRGB(255, 249, 239)
local muted = Color3.fromRGB(229, 196, 211)
local visible = {}

local function round(parent, radius)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = parent
end

local function label(parent, name, font, size, color)
	local text = Instance.new("TextLabel")
	text.Name = name
	text.Font = font
	text.TextSize = size
	text.TextColor3 = color
	text.TextXAlignment = Enum.TextXAlignment.Left
	text.TextTruncate = Enum.TextTruncate.AtEnd
	text.BackgroundTransparency = 1
	text.Text = ""
	text.Parent = parent
	return text
end

local function card(target, interactive)
	local gui = Instance.new("BillboardGui")
	gui.Name = "BookstoreInteraction"
	gui.ResetOnSpawn = false
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.Active = interactive
	gui.Adornee = target

	local panel = Instance.new(if interactive then "TextButton" else "Frame")
	panel.Name = "Interaction"
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.new(1, -4, 1, -4)
	panel.BackgroundColor3 = plum
	panel.BackgroundTransparency = 0.06
	panel.BorderSizePixel = 0
	if interactive then
		panel.Text = ""
		panel.AutoButtonColor = false
	end
	panel.Parent = gui
	round(panel, 10)
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = rose
	stroke.Transparency = 0.42
	stroke.Parent = panel

	local badge = label(panel, "Control", Enum.Font.GothamBold, 14, plum)
	badge.TextXAlignment = Enum.TextXAlignment.Center
	badge.BackgroundColor3 = rose
	badge.BackgroundTransparency = 0
	badge.BorderSizePixel = 0
	badge.AnchorPoint = Vector2.new(0, 0.5)
	badge.Position = UDim2.new(0, 7, 0.5, 0)
	round(badge, 7)
	local action = label(panel, "Action", Enum.Font.GothamBold, 14, cream)
	local object = label(panel, "Object", Enum.Font.GothamMedium, 11, muted)

	local function update(key, verb, subject, offset, touch)
		local keyWidth = if #key > 2 then 38 else 28
		local left = keyWidth + 15
		local height = if touch then 52 elseif subject == "" then 40 else 46
		local width = math.clamp(left + 18 + math.max(
			TextService:GetTextSize(verb, 14, action.Font, Vector2.new(1000, 50)).X,
			TextService:GetTextSize(subject, 11, object.Font, Vector2.new(1000, 50)).X
		), 116, 242)
		gui.Size = UDim2.fromOffset(width, height)
		gui.SizeOffset = Vector2.new(offset.X / width, -offset.Y / height)
		badge.Text = key
		badge.TextSize = if #key > 2 then 11 else 14
		badge.Size = UDim2.fromOffset(keyWidth, 28)
		action.Text = verb
		action.Size = UDim2.new(1, -left - 7, 0, 18)
		action.Position = UDim2.new(0, left, 0.5, if subject == "" then -9 else -16)
		object.Text = subject
		object.Size = UDim2.new(1, -left - 7, 0, 14)
		object.Position = UDim2.new(0, left, 0.5, 1)
	end
	gui.Parent = playerGui
	return gui, panel, update
end

local function hide(prompt)
	local cleanup = visible[prompt]
	if cleanup then
		visible[prompt] = nil
		cleanup()
	end
end

local customerRows = {WaitForBook = -1, GiveRequestedBook = 0, NoStockForBook = 1}
local function show(prompt, inputType)
	hide(prompt)
	local target = prompt.Parent
	if not target then return end
	if target:IsA("Model") then target = target.PrimaryPart or target:FindFirstChildWhichIsA("BasePart", true) end
	if not target then return end
	local touch = inputType == Enum.ProximityPromptInputType.Touch
	local gui, button, update = card(target, true)
	local track = Instance.new("Frame")
	track.Name = "HoldTrack"
	track.Position = UDim2.new(0, 9, 1, -3)
	track.Size = UDim2.new(1, -18, 0, 2)
	track.BackgroundColor3 = rose
	track.BackgroundTransparency = 0.8
	track.BorderSizePixel = 0
	track.Parent = button
	local function refresh()
		track.Visible = prompt.HoldDuration > 0
		local key
		if touch then
			key = if prompt.HoldDuration > 0 then "Hold" else "Tap"
		elseif inputType == Enum.ProximityPromptInputType.Gamepad then
			key = prompt.GamepadKeyCode.Name:gsub("^Button", "")
		else
			key = Input:GetStringForKeyCode(prompt.KeyboardKeyCode)
			if key == "" then key = prompt.KeyboardKeyCode.Name end
		end
		local row = customerRows[prompt.Name]
		local offset = if row then Vector2.new(0, row * (if touch then 55 else 49)) else prompt.UIOffset
		update(key, prompt.ActionText, prompt.ObjectText, offset, touch)
	end
	refresh()
	local progress = Instance.new("Frame")
	progress.Name = "HoldProgress"
	progress.Size = UDim2.fromOffset(0, 2)
	progress.BackgroundColor3 = rose
	progress.BorderSizePixel = 0
	progress.Parent = track
	local tween, pressed
	local function reset()
		if tween then tween:Cancel() end
		progress.Size = UDim2.fromOffset(0, 2)
	end
	local connections = {}
	local function listen(signal, callback)
		table.insert(connections, signal:Connect(callback))
	end
	for _, property in ipairs({"ActionText", "ObjectText", "UIOffset", "KeyboardKeyCode", "GamepadKeyCode", "HoldDuration"}) do
		listen(prompt:GetPropertyChangedSignal(property), refresh)
	end
	listen(prompt.PromptButtonHoldBegan, function()
		reset()
		tween = TweenService:Create(progress, TweenInfo.new(prompt.HoldDuration, Enum.EasingStyle.Linear),
			{Size = UDim2.fromScale(1, 1)})
		tween:Play()
	end)
	listen(prompt.PromptButtonHoldEnded, reset)
	listen(prompt.Triggered, reset)

	-- Roblox still handles keyboard/gamepad controls and validates every activation.
	local function release()
		if not pressed then return end
		pressed = nil
		if prompt.Parent then prompt:InputHoldEnd() end
	end
	listen(button.MouseEnter, function()
		button.BackgroundColor3 = Color3.fromRGB(70, 38, 57)
	end)
	listen(button.MouseLeave, function()
		button.BackgroundColor3 = plum
		if pressed and pressed.UserInputType == Enum.UserInputType.MouseButton1 then release() end
	end)
	listen(button.InputBegan, function(input)
		if pressed or not (touch or prompt.ClickablePrompt) then return end
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			pressed = input
			prompt:InputHoldBegin()
		end
	end)
	listen(Input.InputEnded, function(input)
		if input == pressed or (pressed and input.UserInputType == Enum.UserInputType.MouseButton1
			and pressed.UserInputType == input.UserInputType) then release() end
	end)
	listen(Input.WindowFocusReleased, release)
	listen(prompt.Destroying, function() hide(prompt) end)
	visible[prompt] = function()
		for _, connection in ipairs(connections) do connection:Disconnect() end
		release()
		reset()
		gui:Destroy()
	end
end

Prompts.PromptShown:Connect(show)
Prompts.PromptHidden:Connect(hide)
local function customize(instance)
	if instance:IsA("ProximityPrompt") then
		instance.Style = Enum.ProximityPromptStyle.Custom
	end
end
workspace.DescendantAdded:Connect(customize)
for _, instance in ipairs(workspace:GetDescendants()) do customize(instance) end

-- Direct clicks keep their original target. A single passive hint follows the pointer.
local clickActions = {
	BookPickupClickDetector = "Pick up book",
	BookShelfPickupClickDetector = "Pick up book",
	PlaceHeldBookClickDetector = "Place book",
	WoodenDoorClickDetector = "Slide door",
	WindowPanelClickDetector = "Slide window",
}
local mouse = player:GetMouse()
local hint, _, updateHint = card(nil, false)
hint.Enabled = false
local function refreshHint()
	if not Input.MouseEnabled or Input:GetLastInputType() == Enum.UserInputType.Touch
		or player:GetAttribute("BuildModeOpen") then
		hint.Enabled = false
		return
	end
	local target = mouse.Target
	local detector = target and target:FindFirstChildOfClass("ClickDetector")
	local action = detector and clickActions[detector.Name]
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not action or not root
		or (root.Position - mouse.Hit.Position).Magnitude > detector.MaxActivationDistance then
		hint.Enabled = false
		return
	end
	if detector.Name == "PlaceHeldBookClickDetector" then
		local tool = character:FindFirstChildOfClass("Tool")
		if character:GetAttribute("HoldingCarton") and not character:GetAttribute("StockingShelf") then
			action = "Stock Books"
		elseif not tool or not tool:GetAttribute("IsBook") then
			hint.Enabled = false
			return
		end
	end
	if hint.Adornee ~= target or not hint.Enabled or hint.Interaction.Action.Text ~= action then
		hint.Adornee = target
		updateHint("Click", action, "", Vector2.new(0, -42), false)
		hint.Enabled = true
	end
end
while true do
	refreshHint()
	task.wait(0.12)
end
