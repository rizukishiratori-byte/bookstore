local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local player = Players.LocalPlayer
local range = 6

-- Each player sees nearby work statuses independently of their camera zoom.
while true do
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	for _, status in ipairs(CollectionService:GetTagged("StaffWorkStatus")) do
		local staff = status:FindFirstAncestorOfClass("Model")
		local staffRoot = staff and staff:FindFirstChild("HumanoidRootPart")
		local nearby = root ~= nil and staffRoot ~= nil and staffRoot:IsDescendantOf(workspace)
			and (root.Position - staffRoot.Position).Magnitude <= range
		if status.Visible ~= nearby then status.Visible = nearby end
	end
	task.wait(0.1)
end
