local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local noticeEvent = ReplicatedStorage:WaitForChild("PlotClaimNotice")

local gui = Instance.new("ScreenGui")
gui.Name = "PlotClaimGui"
gui.ResetOnSpawn = false
gui.DisplayOrder = 20
gui.Parent = player:WaitForChild("PlayerGui")

local message = Instance.new("TextLabel")
message.Name = "PlotClaimMessage"
message.AnchorPoint = Vector2.new(0.5, 0)
message.Position = UDim2.new(0.5, 0, 0.08, 0)
message.Size = UDim2.new(0.9, 0, 0, 52)
message.BackgroundTransparency = 1
message.BorderSizePixel = 0
message.TextColor3 = Color3.fromRGB(255, 255, 255)
message.TextSize = 32
message.TextScaled = false
message.TextWrapped = true
message.Font = Enum.Font.GothamBold
message.TextStrokeTransparency = 0
message.TextStrokeColor3 = Color3.fromRGB(126, 34, 76)
message.ZIndex = 2
message.Visible = false
message.Parent = gui

-- Keep delivery obstructions independent of timed notices.
local warningGui = Instance.new("ScreenGui")
warningGui.Name = "DeliverySpaceGui"
warningGui.ResetOnSpawn = false
warningGui.DisplayOrder = 79 -- Just behind the computer screen (80).
warningGui.Parent = gui.Parent
local spaceWarning = message:Clone()
spaceWarning.Name = "DeliverySpaceWarning"
spaceWarning.Position = message.Position + UDim2.fromOffset(0, 56)
spaceWarning.TextScaled = true
local sizeLimit = Instance.new("UITextSizeConstraint")
sizeLimit.MaxTextSize = 32
sizeLimit.Parent = spaceWarning
spaceWarning.Parent = warningGui
local function updateSpaceWarning()
	local warning = player:GetAttribute("DeliverySpaceWarning")
	spaceWarning.Text = warning or ""
	spaceWarning.Visible = warning ~= nil
end
player:GetAttributeChangedSignal("DeliverySpaceWarning"):Connect(updateSpaceWarning)
updateSpaceWarning()

local noticeVersion = 0
local function showNotice(text, duration)
	noticeVersion += 1
	local version = noticeVersion
	message.Text = text
	if text == "Locked" then
		message.TextColor3 = Color3.fromRGB(255, 55, 75)
		message.TextStrokeColor3 = Color3.fromRGB(95, 10, 30)
	else
		message.TextColor3 = Color3.fromRGB(255, 255, 255)
		message.TextStrokeColor3 = Color3.fromRGB(126, 34, 76)
	end
	message.Visible = true
	if duration then
		task.delay(duration, function()
			if noticeVersion == version then
				message.Visible = false
			end
		end)
	end
end

local function showJoinHint()
	if player:GetAttribute("ClaimedPlot") == nil then
		showNotice("Go to any Mailbox and claim a Plot", 10)
	end
end

local function playConfetti()
	local colors = {
		Color3.fromRGB(255, 105, 160),
		Color3.fromRGB(255, 215, 95),
		Color3.fromRGB(173, 113, 255),
		Color3.fromRGB(110, 220, 190),
		Color3.fromRGB(255, 255, 255),
	}

	for _ = 1, 48 do
		local startX = 0.5 + math.random(-18, 18) / 100
		local piece = Instance.new("Frame")
		piece.Name = "ConfettiPiece"
		piece.AnchorPoint = Vector2.new(0.5, 0.5)
		piece.Position = UDim2.fromScale(startX, 0.16)
		piece.Size = UDim2.fromOffset(math.random(5, 10), math.random(8, 15))
		piece.BackgroundColor3 = colors[math.random(1, #colors)]
		piece.BorderSizePixel = 0
		piece.Rotation = math.random(0, 360)
		piece.ZIndex = 1
		piece.Parent = gui

		local endX = math.clamp(startX + math.random(-35, 35) / 100, 0.02, 0.98)
		local tween = TweenService:Create(
			piece,
			TweenInfo.new(math.random(18, 30) / 10, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{
				Position = UDim2.fromScale(endX, 1.12),
				Rotation = piece.Rotation + math.random(-540, 540),
				BackgroundTransparency = 0.2,
			}
		)
		tween.Completed:Connect(function()
			piece:Destroy()
		end)
		tween:Play()
	end
end

showJoinHint()
player:GetAttributeChangedSignal("ClaimedPlot"):Connect(function()
	if player:GetAttribute("ClaimedPlot") == nil and not message.Visible then
		showJoinHint()
	end
end)

noticeEvent.OnClientEvent:Connect(function(text, duration)
	showNotice(text, duration or 2)
	if string.find(text, "successfully claimed", 1, true) then
		playConfetti()
	end
	if player:GetAttribute("ClaimedPlot") == nil then
		task.delay(duration or 2, showJoinHint)
	end
end)
