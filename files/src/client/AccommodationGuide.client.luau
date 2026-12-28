local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local player = Players.LocalPlayer

local screen = Instance.new("ScreenGui")
screen.Name = "AccommodationGuide"
screen.ResetOnSpawn = false
screen.IgnoreGuiInset = true
screen.DisplayOrder = 3
screen.Parent = player:WaitForChild("PlayerGui")

local arrow = Instance.new("TextLabel")
arrow.AnchorPoint = Vector2.new(0.5, 0.5)
arrow.Size = UDim2.fromOffset(48, 48)
arrow.BackgroundTransparency = 1
arrow.Font = Enum.Font.GothamBold
arrow.Text = utf8.char(0x2193)
arrow.TextSize = 44
arrow.TextColor3 = Color3.fromRGB(255, 175, 199)
arrow.Visible = false
arrow.Parent = screen
local outline = Instance.new("UIStroke")
outline.Thickness = 2
outline.Color = Color3.fromRGB(43, 26, 39)
outline.Parent = arrow

local highlight = Instance.new("Highlight")
highlight.FillColor = arrow.TextColor3
highlight.FillTransparency = 0.7
highlight.OutlineColor = Color3.fromRGB(255, 249, 239)
highlight.Parent = screen

local function render()
	local direction = player:FindFirstChild("AccommodationTarget")
	local target = direction and direction.Value
	local camera = workspace.CurrentCamera
	if not camera or not target or not target:IsDescendantOf(workspace) then
		arrow.Visible = false
		highlight.Adornee = nil
		return
	end
	local shelf = target:GetAttribute("IsPlacedShelfBook")
	highlight.Adornee = if shelf then target else target.Parent
	local point = camera:WorldToViewportPoint(target.Position + Vector3.new(0, if shelf then 0.6 else 2.5, 0))
	local center = camera.ViewportSize / 2
	local edge = center - Vector2.new(34, 64)
	local delta = Vector2.new(point.X, point.Y) - center
	if point.Z < 0 then delta = -delta end
	if point.Z > 0 and math.abs(delta.X) <= edge.X and math.abs(delta.Y) <= edge.Y then
		arrow.Rotation = 0
		arrow.Position = UDim2.fromOffset(point.X, point.Y - 32 + 4 * math.sin(os.clock() * 4))
	else
		-- Keep pointing toward the destination even when it is behind the camera.
		if delta.Magnitude < 0.01 then delta = Vector2.yAxis end
		local scale = math.max(math.abs(delta.X) / math.max(edge.X, 1), math.abs(delta.Y) / math.max(edge.Y, 1))
		local pixel = center + delta / scale
		arrow.Position = UDim2.fromOffset(pixel.X, pixel.Y)
		arrow.Rotation = math.deg(math.atan2(delta.Y, delta.X)) - 90
	end
	arrow.Visible = true
end

RunService.RenderStepped:Connect(render)
