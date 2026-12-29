local player = game:GetService("Players").LocalPlayer
local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")
local playerGui = player:WaitForChild("PlayerGui")
local remote = game:GetService("ReplicatedStorage"):WaitForChild("RentalRefundDetails")
while player:GetAttribute("Land1ProgressReady") ~= true do
	player:GetAttributeChangedSignal("Land1ProgressReady"):Wait()
end
local details

local gui = Instance.new("ScreenGui")
gui.Name = "RentalRefundSummary"
gui.Enabled = false
gui:GetPropertyChangedSignal("Enabled"):Connect(function()
	playerGui:SetAttribute("RefundDetailsVisible", gui.Enabled)
end)
gui.ResetOnSpawn = false
gui.DisplayOrder = 160
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

local shade = Instance.new("TextButton")
shade.Size = UDim2.fromScale(1, 1)
shade.Text = ""
shade.BackgroundTransparency = 1
shade.AutoButtonColor = false
shade.Modal = true
shade.Selectable = false
shade.Parent = gui

local card = Instance.new("Frame")
card.AnchorPoint = Vector2.new(0.5, 0.5)
card.Position = UDim2.fromScale(0.5, 0.5)
card.Size = UDim2.fromOffset(400, 312)
card.BackgroundColor3 = Color3.fromRGB(255, 250, 233)
card.Parent = gui
Instance.new("UICorner", card).CornerRadius = UDim.new(0, 16)
local border = Instance.new("UIStroke")
border.Color = Color3.fromRGB(240, 113, 170)
border.Thickness = 3
border.Parent = card
local scale = Instance.new("UIScale", card)
local function resize()
	scale.Scale = math.min(1, shade.AbsoluteSize.X / 428, shade.AbsoluteSize.Y / 336)
end
shade:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)

local ink = Color3.fromRGB(54, 38, 47)
local plum = Color3.fromRGB(117, 42, 76)
local function label(text, x, y, width, height, size, color, alignment)
	local line = Instance.new("TextLabel")
	line.BackgroundTransparency = 1
	line.Position = UDim2.fromOffset(x, y)
	line.Size = UDim2.fromOffset(width, height)
	line.Text = text
	line.TextWrapped = true
	line.TextXAlignment = alignment
	line.TextColor3 = color
	line.Font = Enum.Font.GothamBold
	line.TextSize = size
	line.Parent = card
	return line
end

label("You must compensate the customers you left behind. Refund details are listed below.",
	22, 12, 356, 78, 17, plum, Enum.TextXAlignment.Center)
local function row(title, value, y, color)
	label(title, 24, y, 210, 34, 16, color, Enum.TextXAlignment.Left)
	return label(value, 234, y, 142, 34, 17, color, Enum.TextXAlignment.Right)
end
local customers = row("Renters", "", 98, ink)
local products = row("Products", "", 134, ink)
local divider = Instance.new("Frame")
divider.Position = UDim2.fromOffset(24, 180)
divider.Size = UDim2.fromOffset(352, 1)
divider.BorderSizePixel = 0
divider.BackgroundColor3 = Color3.fromRGB(218, 184, 181)
divider.Parent = card
local function yen(amount)
	local digits = tostring(amount):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
	return "¥" .. digits
end
local price = row("TOTAL REFUNDED PRICE:", "", 192, plum)

local function animateRefund(amount)
	local panel = playerGui:WaitForChild("ScreenGUI"):WaitForChild("CashPanel")
	local offset = panel:WaitForChild("RefundDisplayOffset")
	-- Count down to the balance confirmed by the server.
	offset.Value = amount
	playerGui:SetAttribute("RefundProcessing", nil)
	local loss = Instance.new("TextLabel")
	loss.Name = "RefundAmount"
	loss.AnchorPoint = Vector2.new(0.5, 1)
	loss.Position = UDim2.new(0.5, 0, 0, -6)
	loss.Size = UDim2.new(1, 0, 0, 32)
	loss.BackgroundTransparency = 1
	loss.Text = "-" .. yen(amount)
	loss.Font = Enum.Font.GothamBold
	loss.TextScaled = true
	loss.TextColor3 = Color3.fromRGB(255, 96, 105)
	loss.TextStrokeColor3 = Color3.fromRGB(67, 19, 35)
	loss.TextTransparency = 1
	loss.ZIndex = panel.ZIndex + 5
	Instance.new("UITextSizeConstraint", loss).MaxTextSize = 26
	loss.Parent = panel
	local sounds = SoundService:FindFirstChild("BookProductUISoundRequest")
	if sounds then sounds:Fire("Refund") end
	TweenService:Create(loss, TweenInfo.new(0.3, Enum.EasingStyle.Quad), {
		Position = UDim2.new(0.5, 0, 0, -24), TextTransparency = 0, TextStrokeTransparency = 0.2,
	}):Play()
	task.wait(0.4)
	TweenService:Create(offset, TweenInfo.new(0.75, Enum.EasingStyle.Quad), {Value = 0}):Play()
	task.wait(0.8)
	local fade = TweenService:Create(loss, TweenInfo.new(0.4), {
		Position = UDim2.new(0.5, 0, 0, -44), TextTransparency = 1, TextStrokeTransparency = 1,
	})
	fade:Play()
	fade.Completed:Wait()
	loss:Destroy()
end

local okay = Instance.new("TextButton")
okay.Name = "RefundButton"
okay.Text = "Refund"
okay.Size = UDim2.fromOffset(352, 46)
okay.Position = UDim2.fromOffset(24, 244)
okay.BackgroundColor3 = Color3.fromRGB(176, 56, 107)
okay.TextColor3 = Color3.new(1, 1, 1)
okay.Font = Enum.Font.GothamBold
okay.TextSize = 18
okay.Parent = card
Instance.new("UICorner", okay).CornerRadius = UDim.new(0, 10)
local generation = 0
local insufficient = false
local function refresh(report)
	generation += 1
	local request = generation
	report = report or remote:InvokeServer("Read")
	if request ~= generation then return end
	details = report
	insufficient = false
	shade.Visible = true
	gui.Enabled = report ~= nil
	if not report then return end
	customers.Text = tostring(report.Customers)
	products.Text = tostring(report.Products)
	price.Text = yen(if report.Due > 0 then report.Due else report.Total)
	okay.Text = if report.Due > 0 then "Refund" else "Already refunded · Okay"
	okay.Active = true
	resize()
end
okay.Activated:Connect(function()
	if not okay.Active or not details then return end
	okay.Active = false
	local id = details.Id
	okay.Text = "Processing..."
	playerGui:SetAttribute("RefundProcessing", true)
	local ok, accepted, result = pcall(remote.InvokeServer, remote, "Refund", id)
	if not ok or accepted ~= true or result == 0 then
		playerGui:SetAttribute("RefundProcessing", nil)
	end
	if ok and accepted == true then
		if details and details.Id == id then
			generation += 1
			gui.Enabled = false
			details = nil
		end
		if result > 0 then animateRefund(result) end
	elseif result == "Refresh" then
		refresh()
	elseif result == "Not enough Yen" then
		-- Keep the bill visible while allowing players to earn the balance.
		shade.Visible = false
		okay.Text = "Not enough Yen — Retry Refund"
		okay.Active = true
		insufficient = true
	else
		okay.Text = "Try again"
		okay.Active = true
	end
end)
gui.Parent = playerGui
game:GetService("ReplicatedStorage"):WaitForChild("EmptyShopRefund").OnClientEvent:Connect(refresh)
player:GetAttributeChangedSignal("Yen"):Connect(function()
	if insufficient and details and (player:GetAttribute("Yen") or 0) >= details.Due then
		refresh()
	end
end)
player:GetAttributeChangedSignal("ClaimedPlot"):Connect(function()
	if player:GetAttribute("ClaimedPlot") then refresh() end
end)
refresh()
