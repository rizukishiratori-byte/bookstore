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

local function show(prompt, inputType)
	hide(prompt)
	local owner = prompt:GetAttribute("RequestOwner")
	if owner and owner ~= player.UserId then return end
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
		if prompt.Name == "StockShelfFromCarton" then
			key = "Hold"
		elseif touch then
			key = if prompt.HoldDuration > 0 then "Hold" else "Tap"
		elseif inputType == Enum.ProximityPromptInputType.Gamepad then
			key = prompt.GamepadKeyCode.Name:gsub("^Button", "")
		else
			key = Input:GetStringForKeyCode(prompt.KeyboardKeyCode)
			if key == "" then key = prompt.KeyboardKeyCode.Name end
		end
		update(key, prompt.ActionText, prompt.ObjectText, prompt.UIOffset, touch)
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
	if prompt.Name == "StockShelfFromCarton" then
		local character = player.Character
		local function syncProgress()
			reset()
			button.Action.Text = if prompt:GetAttribute("StockHeld") then "Stocking..." else prompt.ActionText
			local started = character and character:GetAttribute("StockBookStarted")
			if not started or not prompt:GetAttribute("StockHeld") then return end
			local duration = character:GetAttribute("StockBookDuration")
			if not duration then return end
			local elapsed = math.clamp(workspace:GetServerTimeNow() - started, 0, duration)
			progress.Size = UDim2.fromScale(elapsed / duration, 1)
			if elapsed >= duration then return end
			tween = TweenService:Create(progress, TweenInfo.new(duration - elapsed, Enum.EasingStyle.Linear),
				{Size = UDim2.fromScale(1, 1)})
			tween:Play()
		end
		if character then
			listen(character:GetAttributeChangedSignal("StockBookStarted"), syncProgress)
			listen(character:GetAttributeChangedSignal("StockBookDuration"), syncProgress)
		end
		listen(prompt:GetAttributeChangedSignal("StockHeld"), syncProgress)
		syncProgress()
	else
		listen(prompt.PromptButtonHoldBegan, function()
			reset()
			tween = TweenService:Create(progress, TweenInfo.new(prompt.HoldDuration, Enum.EasingStyle.Linear),
				{Size = UDim2.fromScale(1, 1)})
			tween:Play()
		end)
	end
	listen(prompt.PromptButtonHoldEnded, reset)
	listen(prompt.Triggered, reset)

	-- InventoryGUI owns both the button and world hit test for this hold.
	local stocking = prompt.Name == "StockShelfFromCarton"
	if stocking then gui.Name = "StockShelfButton" end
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
		if not stocking and pressed and pressed.UserInputType == Enum.UserInputType.MouseButton1 then release() end
	end)
	listen(button.InputBegan, function(input)
		if stocking or pressed or not (touch or prompt.ClickablePrompt) then return end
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
		local owner = instance:GetAttribute("RequestOwner")
		if owner and owner ~= player.UserId then
			instance.Enabled = false
			instance:GetPropertyChangedSignal("Enabled"):Connect(function()
				if instance.Enabled then instance.Enabled = false end
			end)
		end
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
	if target and target:GetAttribute("IsCartonBook") and target.Parent
		and (target.Parent:GetAttribute("InInventory") or target.Parent:GetAttribute("CarryHome")) then
		hint.Enabled = false
		return
	end
	local detector = target and target:FindFirstChildOfClass("ClickDetector")
	local action = detector and clickActions[detector.Name]
	if detector and detector.Name == "BookShelfPickupClickDetector" and target:GetAttribute("Damaged") then
		action = "Clean"
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not action or not root
		or (root.Position - mouse.Hit.Position).Magnitude > detector.MaxActivationDistance then
		hint.Enabled = false
		return
	end
	local direction = player:FindFirstChild("AccommodationTarget")
	local book = direction and direction.Value
	if book and book:GetAttribute("IsPlacedShelfBook") and book.Parent and target:IsDescendantOf(book.Parent) then
		hint.Enabled = false
		return
	end
	if detector.Name == "PlaceHeldBookClickDetector" then
		local tool = character:FindFirstChildOfClass("Tool")
		if character:GetAttribute("HoldingCarton") or not tool or not tool:GetAttribute("IsBook") then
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
local collection = game:GetService("CollectionService")
local sitCard, sitButton, updateSit = card(nil, true)
sitCard.Enabled = false
local function sitRoot()
	if not Prompts.Enabled or player:GetAttribute("BuildModeOpen") then return end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.Health > 0 and not humanoid.Sit and not humanoid.SeatPart then
		return character:FindFirstChild("HumanoidRootPart")
	end
end

local function nearbySeat(hit)
	local root = sitRoot()
	local request = game.ReplicatedStorage:FindFirstChild("RequestFurnitureSit")
	if not root or not request then return end
	local distance = request:GetAttribute("SitDistance")
	local nearest
	for _, seat in ipairs(collection:GetTagged("AvailableFurnitureSeat")) do
		if not seat:IsDescendantOf(workspace) or (hit and not hit:IsDescendantOf(seat.Parent)) then continue end
		local d = (root.Position - seat.Position).Magnitude
		if d <= distance then nearest, distance = seat, d end
	end
	return nearest, request
end

local function canUseSitKey()
	if not Input.KeyboardEnabled or Input:GetFocusedTextBox() then return false end
	for prompt in pairs(visible) do
		if prompt.Enabled and prompt.KeyboardKeyCode == Enum.KeyCode.E then return false end
	end
	return true
end

local function refreshSit()
	local seat = nearbySeat()
	sitCard.Enabled = seat ~= nil
	if not seat then return end
	sitCard.Adornee = seat
	local touch = Input:GetLastInputType() == Enum.UserInputType.Touch
	local key = if touch then "Tap" elseif canUseSitKey() then "E" else "Click"
	updateSit(key, "Sit", seat.Parent.Name, Vector2.zero, touch)
end

local function sitOnDisplayedSeat()
	local seat = sitCard.Adornee
	if not seat or not sitCard.Enabled then return end
	local target, request = nearbySeat(seat)
	if target == seat then request:FireServer(seat) end
end
sitButton.Activated:Connect(sitOnDisplayedSeat)

-- A deliberate world tap also works on the visible chair or cushion mesh.
local function tapFurniture(position, processed)
	local camera = workspace.CurrentCamera
	if processed or not camera or not sitRoot() then return end
	local ray = camera:ScreenPointToRay(position.X, position.Y)
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = {player.Character}
	params.FilterType = Enum.RaycastFilterType.Exclude
	local hit = workspace:Raycast(ray.Origin, ray.Direction * 512, params)
	if not hit then return end
	local seat, request = nearbySeat(hit.Instance)
	if seat then request:FireServer(seat) end
end
Input.TouchTapInWorld:Connect(tapFurniture)
Input.InputBegan:Connect(function(input, processed)
	if input.KeyCode == Enum.KeyCode.E and not processed and canUseSitKey() then
		sitOnDisplayedSeat()
	elseif input.UserInputType == Enum.UserInputType.MouseButton1 then
		tapFurniture(input.Position, processed)
	end
end)

while true do
	refreshSit()
	refreshHint()
	task.wait(0.12)
end
