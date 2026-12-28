local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local range = 6

-- BillboardGui.MaxDistance measures from the camera, which can be zoomed out.
RunService.Heartbeat:Connect(function()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	for _, gui in ipairs(CollectionService:GetTagged("NearbyNpcLabel")) do
		local head = gui.Parent
		local npc = head and head.Parent
		local npcRoot = npc and npc:FindFirstChild("HumanoidRootPart")
		local visible = root ~= nil and npcRoot ~= nil and (root.Position - npcRoot.Position).Magnitude <= range
		if gui.Enabled ~= visible then gui.Enabled = visible end
	end
end)
