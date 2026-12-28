local player = game:GetService("Players").LocalPlayer
local tags = game:GetService("CollectionService")
local edit = game:GetService("ReplicatedStorage"):WaitForChild("EditBookstoreName")
local limit = edit:GetAttribute("Limit")
local gui = Instance.new("ScreenGui")
gui.Name = "BookstoreNameEditor"
gui.ResetOnSpawn = false
gui.DisplayOrder = 100
gui.Enabled = false
gui.Parent = player:WaitForChild("PlayerGui")
local panel = Instance.new("Frame")
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Position = UDim2.fromScale(0.5, 0.4)
panel.Size = UDim2.new(0.9, 0, 0, 190)
Instance.new("UISizeConstraint", panel).MaxSize = Vector2.new(380, 190)
panel.BackgroundColor3 = Color3.fromRGB(255, 237, 226)
panel.Active = true
panel.Parent = gui
Instance.new("UICorner", panel)
local function control(kind, text, x, y, width)
	local item = Instance.new(kind)
	item.Position = UDim2.new(x, 0, 0, y)
	item.Size = UDim2.new(width, 0, 0, 40)
	item.BackgroundColor3 = Color3.fromRGB(255, 185, 204)
	item.TextColor3 = Color3.fromRGB(83, 40, 27)
	item.Font = Enum.Font.GothamBold
	item.TextSize = 16
	item.Text = text
	if kind == "TextLabel" then item.BackgroundTransparency = 1 end
	Instance.new("UICorner", item)
	item.Parent = panel
	return item
end
control("TextLabel", "Bookstore name", 0, 4, 1).TextSize = 20
local box = control("TextBox", "", 0.05, 48, 0.9)
box.BackgroundColor3 = Color3.new(1, 1, 1)
box.ClearTextOnFocus = false
box.PlaceholderText = "Enter a name"
local hint = control("TextLabel", "", 0, 89, 1)
hint.TextSize = 14
local cancel = control("TextButton", "Cancel", 0.05, 132, 0.43)
cancel.BackgroundColor3 = Color3.new(1, 1, 1)
local save = control("TextButton", "Save", 0.52, 132, 0.43)
local current, busy
local function count()
	local n = utf8.len(box.Text)
	if not n then return end
	if n > limit then box.Text = box.Text:sub(1, utf8.offset(box.Text, limit + 1) - 1) end
	hint.Text = ("%d / %d characters"):format(math.min(n, limit), limit)
end
box:GetPropertyChangedSignal("Text"):Connect(count)
local function close()
	current = nil
	gui.Enabled = false
	box:ReleaseFocus()
end
cancel.Activated:Connect(close)
save.Activated:Connect(function()
	if not current or busy then return end
	busy = true
	local board = current
	hint.Text = "Saving..."
	local ok, message = pcall(function() return edit:InvokeServer(board, box.Text) end)
	busy = false
	if current ~= board then return end
	if ok and message == "" then close() else hint.Text = ok and message or "Try again." end
end)

local connections = {}
local function attach(board)
	if connections[board] then return end
	local plot = board.Parent.Parent
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Edit"
	prompt.ObjectText = "Bookstore name"
	prompt.RequiresLineOfSight = false
	prompt.MaxActivationDistance = 10
	prompt.Style = Enum.ProximityPromptStyle.Custom
	local function refresh()
		prompt.Enabled = plot:GetAttribute("OwnerUserId") == player.UserId
		if not prompt.Enabled and current == board then close() end
	end
	prompt.Triggered:Connect(function()
		if current or busy or not prompt.Enabled then return end
		current = board
		box.Text = plot:GetAttribute("BookstoreName") or ""
		count()
		gui.Enabled = true
		box:CaptureFocus()
	end)
	connections[board] = plot:GetAttributeChangedSignal("OwnerUserId"):Connect(refresh)
	refresh()
	prompt.Parent = board
end
tags:GetInstanceAddedSignal("BookstoreEditBoard"):Connect(attach)
tags:GetInstanceRemovedSignal("BookstoreEditBoard"):Connect(function(board)
	if current == board then close() end
	if connections[board] then connections[board]:Disconnect() end
	connections[board] = nil
end)
for _, board in ipairs(tags:GetTagged("BookstoreEditBoard")) do attach(board) end
