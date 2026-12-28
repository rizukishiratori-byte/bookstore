local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BookPrint = require(ReplicatedStorage:WaitForChild("BookPrint"))
local RunService = game:GetService("RunService")
local remote = ReplicatedStorage:WaitForChild("CashierBooks")
local assets = ReplicatedStorage:WaitForChild("ShelfBookAssets")
local active = {}

local function cashierSound(name, assetId, volume)
	local sound = Instance.new("Sound")
	sound.Name = name
	sound.SoundId = "rbxassetid://" .. assetId
	sound.Volume = volume
	sound.RollOffMinDistance = 6
	sound.RollOffMaxDistance = 38
	return sound
end

local scanner = cashierSound("CashierScan", "9118778037", 0.28)
local register = cashierSound("CashierRegister", "131886985", 0.45)
task.spawn(function()
	game:GetService("ContentProvider"):PreloadAsync({scanner, register})
end)

local function playAt(template, part)
	local sound = template:Clone()
	sound.Parent = part
	game:GetService("Debris"):AddItem(sound, 6)
	sound:Play()
end

local function smooth(t)
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

local function arc(from, to, t, height)
	return from:Lerp(to, t) + Vector3.yAxis * (4 * height * t * (1 - t))
end

local function displayPart(part, folder)
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.Parent = folder
	return part
end

local function cashierHand(cashier, belt)
	local humanoid = cashier:FindFirstChildOfClass("Humanoid")
	local arm = cashier:FindFirstChild("RightUpperArm")
	local hand = cashier:FindFirstChild("RightHand")
	if not humanoid or not arm or not hand then return end
	local target = Instance.new("Attachment")
	target.Name = "CheckoutGrip"
	target.Parent = belt
	local ik = Instance.new("IKControl")
	ik.Name = "CashierRightHandIK"
	ik.Type = Enum.IKControlType.Position
	ik.ChainRoot = arm
	ik.EndEffector = hand
	ik.Target = target
	ik.SmoothTime = 0.08
	ik.Weight = 0
	ik.Parent = humanoid
	return ik, target
end

remote.OnClientEvent:Connect(function(id, belt, held, cashier, sources, started, duration)
	if belt == "Pickup" then
		if active[id] then active[id].pickupAt = os.clock() end
		return
	end
	-- An ID alone cancels. An ID and counter alone confirm payment.
	if active[id] then active[id].stop() end
	if not sources then
		if belt and belt.Parent then playAt(register, belt) end
		return
	end
	if not belt or not held or #sources == 0 then return end

	local folder = Instance.new("Folder")
	folder.Name = "CashierBooks"
	local books = {}
	local height = 0
	for _, source in ipairs(sources) do
		local asset = assets:FindFirstChild(source)
		if not asset then
			folder:Destroy()
			return
		end
		local book = displayPart(BookPrint.newHeld(asset), folder)
		for _, child in ipairs(book:GetDescendants()) do
			if child:IsA("BillboardGui") or child:IsA("ClickDetector") or child:IsA("ProximityPrompt") then
				child:Destroy()
			end
		end
		table.insert(books, {part = book, layer = height + book.Size.Z / 2})
		height += book.Size.Z
	end
	local scan = displayPart(Instance.new("Part"), folder)
	scan.Name = "ScanLine"
	scan.Material = Enum.Material.Neon
	scan.Color = Color3.fromRGB(95, 255, 178)
	scan.CastShadow = false

	-- The held book stays welded. Hide its printed faces as well as the part.
	local transparency = held.LocalTransparencyModifier
	held.LocalTransparencyModifier = 1
	local covers = {}
	for _, face in ipairs(held:GetChildren()) do
		if face:IsA("SurfaceGui") and face.Enabled then
			table.insert(covers, face)
			face.Enabled = false
		end
	end
	local ik, target
	if cashier then ik, target = cashierHand(cashier, belt) end
	local customer = held:FindFirstAncestorOfClass("Model")
	local humanoid = customer and customer:FindFirstChildOfClass("Humanoid")
	local hand = humanoid and humanoid:FindFirstChild("BookRightHandIK")
	local holdPoint = held:FindFirstChild("RightHandHoldPoint")
	local originalTarget, originalWeight, grip
	if hand and holdPoint then
		originalTarget, originalWeight = hand.Target, hand.Weight
		grip = holdPoint:Clone()
		grip.Parent = books[1].part
		hand.Target = grip
	end
	local connection
	local function stop()
		active[id] = nil
		if connection then connection:Disconnect() end
		if ik then ik:Destroy() end
		if target then target:Destroy() end
		if grip and hand.Parent and hand.Target == grip then
			hand.Target = originalTarget
			hand.Weight = originalWeight
		end
		folder:Destroy()
		if held.Parent then held.LocalTransparencyModifier = transparency end
		for _, face in ipairs(covers) do
			if face.Parent then face.Enabled = true end
		end
	end
	local display = {stop = stop}
	active[id] = display

	local flat = CFrame.Angles(math.pi / 2, 0, 0)
	local first, last = books[1], books[#books]
	local scanned = 0
	local function render()
		-- Hold the scanned stack on the belt until the server confirms arrival.
		local t = math.min(0.8, (workspace:GetServerTimeNow() - started) / duration)
		if display.pickupAt then t = 0.8 + (os.clock() - display.pickupAt) / 3 end
		if t >= 1 or not belt.Parent or not held.Parent or (cashier and not cashier.Parent) then
			stop()
			return
		end
		local surface = belt.CFrame * CFrame.new(0, belt.Size.Y / 2, 0)
		local drop = smooth(t / 0.18)
		local passes = (t - 0.22) / 0.54 * #books
		local crossed = math.min(#books, math.floor(passes + 0.5))
		if crossed > scanned then
			scanned = crossed
			playAt(scanner, belt)
		end
		local pickup = smooth((t - 0.8) / 0.2)
		-- Rotate the entire pile about its top cover during both handoffs.
		local stack
		if drop < 1 then
			stack = arc(held.CFrame, surface * CFrame.new(0, height - first.layer, 0.85) * flat, drop, 0.55)
		elseif pickup > 0 then
			stack = arc(surface * CFrame.new(0, last.layer, -0.85) * flat, held.CFrame, pickup, 0.75)
		end
		scan.Transparency = 1
		for index, entry in ipairs(books) do
			local book, layer = entry.part, entry.layer
			if stack then
				local depth = if drop < 1 then layer - first.layer else last.layer - layer
				book.CFrame = stack * CFrame.new(0, 0, depth)
				continue
			end
			-- Take the top book off the customer's pile and stack it by the cashier.
			local incoming = surface * CFrame.new(0, height - layer, 0.85) * flat
			local outgoing = surface * CFrame.new(0, layer, -0.85) * flat
			local pass = math.clamp(passes - (index - 1), 0, 1)
			if pass > 0 and pass < 1 then
				-- Lift clear of both piles before crossing the scanner.
				local across = smooth((pass - 0.18) / 0.64)
				local lift = smooth(pass / 0.22) * smooth((1 - pass) / 0.22)
				local frame = incoming:Lerp(outgoing, across)
				local y = (height - layer) * (1 - across) + layer * across
				book.CFrame = frame + surface.UpVector * ((height + 0.1 - y) * lift)
				local sweep = math.clamp((pass - 0.26) / 0.48, 0, 1)
				scan.Size = Vector3.new(book.Size.X + 0.06, 0.035, 0.02)
				scan.CFrame = book.CFrame * CFrame.new(0, (sweep - 0.5) * book.Size.Y, -book.Size.Z / 2 - 0.02)
				scan.Transparency = 1 - math.sin(math.pi * sweep)
			else
				book.CFrame = if pass == 0 then incoming else outgoing
			end
		end
		if grip and hand.Parent then
			if pickup > 0 and grip.Parent ~= last.part then grip.Parent = last.part end
			hand.Weight = originalWeight * (1 - smooth(drop) + smooth(pickup))
		end
		if ik then
			local reach = math.clamp(passes, 0, #books)
			local stroke = math.sin(reach * math.pi) ^ 2
			target.Position = Vector3.new(0.35, 0.24 + height * reach / #books, -1.38 + 0.48 * stroke)
			ik.Weight = smooth((t - 0.12) / 0.17) * smooth((0.89 - t) / 0.14)
		end
	end
	connection = RunService.PreRender:Connect(render)
	render()
	if active[id] then folder.Parent = workspace end
end)
