local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local tag = "BookstoreStaffFace"
local random = Random.new()
local blink = TweenInfo.new(0.09, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, 0, true)
local active = {}

-- The tag follows clones into both the shop and hiring previews.
local function startBlinking(face)
	if active[face] or face:IsDescendantOf(ReplicatedStorage) then return end
	local tween = TweenService:Create(face, blink, {LeftEyeClosed = 1, RightEyeClosed = 1})
	active[face] = tween
	task.spawn(function()
		while active[face] == tween do
			task.wait(random:NextNumber(2.5, 6))
			if active[face] ~= tween then return end
			tween:Play()
		end
	end)
end

CollectionService:GetInstanceRemovedSignal(tag):Connect(function(face)
	local tween = active[face]
	if tween then
		active[face] = nil
		tween:Destroy()
	end
end)
CollectionService:GetInstanceAddedSignal(tag):Connect(startBlinking)
for _, face in ipairs(CollectionService:GetTagged(tag)) do
	startBlinking(face)
end
