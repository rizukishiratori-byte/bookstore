local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local land
local musicZone
repeat
	land = Workspace:FindFirstChild("LandLayout")
	musicZone = land and land:GetAttribute("Land1Ready") == true and land:FindFirstChild("Land1MusicZone")
	if not musicZone then
		task.wait(0.25)
	end
until musicZone

local music = Instance.new("Sound")
music.Name = "Land1JapaneseBackgroundMusic"
music.SoundId = "rbxassetid://1848354536"
music.Looped = true
music.Volume = 0
music.Parent = SoundService

local insideLand1 = false
local transitionId = 0
local fadeTween

local function setMusicForZone(isInside)
	if insideLand1 == isInside then
		return
	end
	insideLand1 = isInside
	transitionId += 1
	local thisTransition = transitionId
	if fadeTween then
		fadeTween:Cancel()
	end

	if isInside then
		if not music.IsPlaying then
			music.Volume = 0
			music:Play()
		end
		fadeTween = TweenService:Create(music, TweenInfo.new(1.5, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {Volume = 0.18})
		fadeTween:Play()
	else
		fadeTween = TweenService:Create(music, TweenInfo.new(1.5, Enum.EasingStyle.Sine, Enum.EasingDirection.In), {Volume = 0})
		fadeTween.Completed:Connect(function()
			if transitionId == thisTransition and not insideLand1 then
				music:Stop()
			end
		end)
		fadeTween:Play()
	end
end

local elapsed = 0
RunService.Heartbeat:Connect(function(deltaTime)
	elapsed += deltaTime
	if elapsed < 0.25 then
		return
	end
	elapsed = 0

	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		setMusicForZone(false)
		return
	end

	local localPosition = musicZone.CFrame:PointToObjectSpace(root.Position)
	local isInside = math.abs(localPosition.X) <= musicZone.Size.X / 2
		and math.abs(localPosition.Z) <= musicZone.Size.Z / 2
	setMusicForZone(isInside)
end)
