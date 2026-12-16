local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local remote = ReplicatedStorage:WaitForChild("CustomerCheckoutReceipt")
local gui = Instance.new("ScreenGui")
gui.Name = "CheckoutDetailsScreen"
gui.DisplayOrder = 55
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

local ink = Color3.fromRGB(54, 38, 47)
local plum = Color3.fromRGB(117, 42, 76)
local muted = Color3.fromRGB(115, 96, 98)
local paper = Color3.fromRGB(255, 250, 233)
local green = Color3.fromRGB(33, 109, 81)
local width = 360
local function box(parent, name, x, y, w, h, color)
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.Position = UDim2.fromOffset(x, y)
	frame.Size = UDim2.fromOffset(w, h)
	frame.BackgroundColor3 = color
	frame.BorderSizePixel = 0
	frame:SetAttribute("IgnoreResolutionScale", true)
	frame.Parent = parent
	return frame
end

local function text(parent, name, value, x, y, w, h, size, font, color, align)
	local label = Instance.new("TextLabel")
	label.Name = name
	label.Position = UDim2.fromOffset(x, y)
	label.Size = UDim2.fromOffset(w, h)
	label.BackgroundTransparency = 1
	label.Text = value
	label.Font = font
	label.TextSize = size
	label.TextColor3 = color
	label.TextXAlignment = align or Enum.TextXAlignment.Left
	label.TextWrapped = true
	label:SetAttribute("IgnoreResolutionTextScale", true)
	label.Parent = parent
	return label
end

local function rule(parent, y)
	for x = 20, 334, 9 do
		box(parent, "Dash", x, y, 5, 1, muted)
	end
end

local function yen(amount)
	local digits = tostring(math.floor(amount))
	local grouped = digits:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
	return utf8.char(165) .. grouped
end

local right = Enum.TextXAlignment.Right
local center = Enum.TextXAlignment.Center
local bold = Enum.Font.GothamBold
local mono = Enum.Font.Code
local panel = box(gui, "Receipt", 0, 0, width, 1, paper)
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Visible = false
local scale = Instance.new("UIScale")
scale.Parent = panel

local function resize()
	local size = gui.AbsoluteSize
	scale.Scale = math.clamp(math.min((size.X - 24) / width, (size.Y - 32) / panel.Size.Y.Offset), 0.1, 1)
	local scaledWidth = width * scale.Scale
	local scaledHeight = panel.Size.Y.Offset * scale.Scale
	local centerX = size.X - scaledWidth / 2 - 14
	centerX = math.max(scaledWidth / 2 + 14, centerX)
	local centerY = math.max(scaledHeight / 2 + 14, size.Y * 0.08)
	panel.Position = UDim2.fromOffset(centerX, centerY)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)

local currentId
local printedUntil = 0
local generation = 0
local function render(receipt)
	for _, child in ipairs(panel:GetChildren()) do
		if child:IsA("GuiObject") then child:Destroy() end
	end
	currentId = receipt.id
	local subtotalY = 184 + 46 * #receipt.lines
	local height = subtotalY + 170
	panel.Size = UDim2.fromOffset(width, height)
	resize()
	box(panel, "Header", 0, 0, width, 44, plum)
	text(panel, "Title", "Checkout Details", 18, 0, 213, 44, 18, bold, paper)
	text(panel, "Number", string.format("#%05d", receipt.id), 232, 0, 108, 44, 17, mono, paper, right)
	text(panel, "Store", "B O O K S T O R E", 0, 53, width, 28, 20, bold, ink, center)
	text(panel, "Customer", receipt.customer .. "  /  " .. os.date("%H:%M"), 0, 80, width, 21, 15, mono, muted, center)
	rule(panel, 109)
	text(panel, "OrderTypeLabel", "Order Type", 20, 117, 130, 25, 15, bold, ink)
	text(panel, "OrderType", if receipt.orderType == "Rent" then "RENTING" else "BUYING",
		0, 117, width, 25, 17, bold, plum, center)
	rule(panel, 149)
	text(panel, "ProductHeader", "PRODUCT", 20, 154, 172, 24, 14, mono, muted)
	text(panel, "QtyHeader", "QTY", 198, 154, 44, 24, 14, mono, muted, center)
	text(panel, "PriceHeader", "PRICE / EA", 246, 154, 94, 24, 14, mono, muted, right)
	for index, line in ipairs(receipt.lines) do
		local y = 181 + (index - 1) * 46
		text(panel, "Product", line.product, 20, y, 176, 44, 15, Enum.Font.GothamMedium, ink)
		text(panel, "Qty", tostring(line.qty), 198, y, 44, 44, 18, mono, ink, center)
		text(panel, "Price", yen(line.price), 246, y, 94, 44, 18, mono, ink, right)
	end
	rule(panel, subtotalY)
	text(panel, "TotalLabel", "Total Price", 20, subtotalY + 8, 148, 34, 19, bold, ink)
	text(panel, "TotalPrice", yen(receipt.total), 168, subtotalY + 8, 172, 34, 25, bold, plum, right)
	local random = Random.new(receipt.id)
	local x = 99
	while x < 258 do
		local bar = random:NextInteger(1, 4)
		box(panel, "Barcode", x, subtotalY + 51, bar, 21, ink)
		x += bar + random:NextInteger(1, 3)
	end
	text(panel, "Status", "AWAITING PAYMENT", 0, subtotalY + 76, width, 20, 14, mono, muted, center)
	local button = Instance.new("TextButton")
	button.Name = "PrintReceipt"
	button.Position = UDim2.fromOffset(20, subtotalY + 104)
	button.Size = UDim2.fromOffset(320, 46)
	button.BackgroundColor3 = green
	button.TextColor3 = Color3.new(1, 1, 1)
	button.Font = bold
	button.TextSize = 17
	button.Text = "Print Receipt"
	button:SetAttribute("IgnoreResolutionTextScale", true)
	button.Parent = panel
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = button
	for i = 0, 29 do
		local tooth = box(panel, "PaperEdge", i * 12 + 2, height - 4, 8, 8, paper)
		tooth.Rotation = 45
	end
	button.Activated:Connect(function()
		if currentId ~= receipt.id or not button.Interactable then return end
		button.Interactable = false
		button.Text = "Printing..."
		remote:FireServer("Print", receipt.id)
	end)
	local targetPosition = panel.Position
	panel.Position = UDim2.new(
		targetPosition.X.Scale,
		targetPosition.X.Offset,
		targetPosition.Y.Scale,
		targetPosition.Y.Offset - 18
	)
	panel.Visible = true
	TweenService:Create(panel, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{Position = targetPosition}):Play()
end

local prompt
local function clearPrompt()
	if prompt then
		prompt:Destroy()
		prompt = nil
	end
end

remote.OnClientEvent:Connect(function(action, payload, counterTop, distance)
	if action == "Waiting" then
		clearPrompt()
		if not counterTop then
			-- The counter may still be streaming in after a teleport.
			local version = generation
			task.delay(1, function()
				if version == generation and not prompt then remote:FireServer("Ready") end
			end)
			return
		end
		prompt = Instance.new("ProximityPrompt")
		prompt.Name = "CheckoutUsePrompt"
		prompt.ObjectText = "Checkout Counter"
		prompt.ActionText = "View Receipt"
		prompt.KeyboardKeyCode = Enum.KeyCode.E
		prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
		prompt.MaxActivationDistance = distance
		prompt.RequiresLineOfSight = false
		prompt.Triggered:Connect(function()
			remote:FireServer("Open", payload)
		end)
		prompt.Parent = counterTop
	elseif action == "Printed" and currentId == payload then
		currentId = nil
		printedUntil = os.clock() + 0.8
		panel.PrintReceipt.Text = "Receipt Printed"
		panel.Status.Text = "PAID"
		panel.Status.TextColor3 = green
		local sounds = SoundService:FindFirstChild("BookProductUISoundRequest")
		if sounds then sounds:Fire("Payment") end
	elseif action == "Show" or action == "Close" then
		clearPrompt()
		generation += 1
		local version = generation
		task.delay(math.max(0, printedUntil - os.clock()), function()
			if version ~= generation then return end
			if action == "Show" then
				render(payload)
			else
				currentId = nil
				panel.Visible = false
			end
		end)
	end
end)
remote:FireServer("Ready")
