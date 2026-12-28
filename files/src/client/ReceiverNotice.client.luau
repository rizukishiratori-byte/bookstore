local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

local screen = Instance.new("ScreenGui")
screen.Name = "ReceiverOrderNotice"
screen.ResetOnSpawn = false
screen.DisplayOrder = 125
screen.Enabled = false

local card = Instance.new("Frame")
card.Name = "OrderCard"
card:SetAttribute("IgnoreResolutionScale", true)
card.AnchorPoint = Vector2.new(1, 0)
card.BackgroundColor3 = Color3.fromRGB(255, 248, 235)
card.Parent = screen
local cardScale = Instance.new("UIScale", card)
Instance.new("UICorner", card).CornerRadius = UDim.new(0, 12)
Instance.new("UIStroke", card).Color = Color3.fromRGB(202, 159, 130)

local function label(name, top, height, right, size, color)
	local text = Instance.new("TextLabel")
	text.Name = name
	text:SetAttribute("IgnoreResolutionTextScale", true)
	text.BackgroundTransparency = 1
	text.Position = UDim2.fromOffset(14, top)
	text.Size = UDim2.new(1, -14-right, 0, height)
	text.Font = Enum.Font.GothamBold
	text.TextColor3 = color
	text.TextSize = size
	text.TextXAlignment = Enum.TextXAlignment.Left
	text.Text = ""
	text.Parent = card
	return text
end

local plum = Color3.fromRGB(126, 42, 77)
local heading = label("Heading", 9, 20, 14, 15, plum)
local summary = label("Summary", 32, 19, 14, 14, Color3.fromRGB(51, 100, 70))
for _, text in ipairs({heading, summary}) do
	text.TextScaled = true
	local limit = Instance.new("UITextSizeConstraint")
	limit.MinTextSize = 10
	limit.MaxTextSize = text.TextSize
	limit.Parent = text
end

local list = Instance.new("ScrollingFrame")
list.Name = "OrderDetails"
list.BackgroundTransparency = 1
list.BorderSizePixel = 0
list.ClipsDescendants = true
list.ScrollingDirection = Enum.ScrollingDirection.Y
list.ScrollBarThickness = 4
list.ScrollBarImageColor3 = plum
list.CanvasSize = UDim2.fromOffset(0, 0)
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.Parent = card
local titles = label("Titles", 0, 0, 14, 13, Color3.fromRGB(69, 50, 53))
titles.Parent = list
titles.Position = UDim2.fromOffset(0, 0)
titles.Size = UDim2.new(1, -8, 0, 0)
titles.Font = Enum.Font.GothamMedium
titles.TextWrapped = true
titles.AutomaticSize = Enum.AutomaticSize.Y
titles.TextYAlignment = Enum.TextYAlignment.Top
screen.Parent = playerGui

local event = ReplicatedStorage:WaitForChild("BookDeliveryHistory")
local function layout()
	local viewport = screen.AbsoluteSize
	if viewport.X <= 0 or viewport.Y <= 0 then return end
	local margin = if viewport.Y < 300 or viewport.X < 320 then 6 else 12
	local width = math.max(1, viewport.X - 2 * margin)
	local height = math.max(1, viewport.Y - 2 * margin)
	local scale = math.min(1, width / 240, height / 178)
	cardScale.Scale = scale
	local top = 56
	local bottom = 12
	local content = math.max(38, math.ceil(titles.AbsoluteSize.Y / scale) + 2)
	card.Position = UDim2.new(1, -margin, 0, margin)
	card.Size = UDim2.fromOffset(math.min(360, math.floor(width / scale)),
		math.min(400, math.floor(height / scale), top + content + bottom))
	list.Position = UDim2.fromOffset(14, top)
	list.Size = UDim2.new(1, -28, 1, -top-bottom)
end
screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
titles:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)

local function yen(amount)
	local digits = tostring(amount):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
	return "\u{a5}" .. digits
end

local noticeId = 0
event.OnClientEvent:Connect(function(action, order)
	if action ~= "ReceiverOrdered" and action ~= "Reset" then return end
	noticeId += 1
	if action == "Reset" then
		screen.Enabled = false
		return
	end
	local current = noticeId
	heading.Text = "Receiver placed an order"
	summary.Text = string.format("%d %s  |  %s", order.Cartons, if order.Cartons == 1 then "carton" else "cartons", yen(order.Total))
	titles.Text = table.concat(order.Titles, "\n")
	list.CanvasPosition = Vector2.zero
	layout()
	screen.Enabled = true
	task.delay(6, function()
		if current == noticeId then screen.Enabled = false end
	end)
end)
