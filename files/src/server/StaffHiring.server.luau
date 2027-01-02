local Stocker = require(script.Parent:WaitForChild("Stocker"))
local Unload = require(script.Parent:WaitForChild("DeliveryUnload"))
local Receiver = require(script.Parent:WaitForChild("Receiver"))
local Cashier = require(script.Parent:WaitForChild("Cashier"))
local CheckoutLine = require(script.Parent:WaitForChild("CheckoutLine"))
local Assistant = require(script.Parent:WaitForChild("Assistant"))
local CartonCarry = require(script.Parent:WaitForChild("CartonCarry"))
local Navigation = require(script.Parent:WaitForChild("CustomerNavigation"))
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local HttpService = game:GetService("HttpService")
local store
local random = Random.new()
local sessions = {}
local busy = {}

local roles = {"Cashier", "Stocker", "Assistant", "Receiver"}
local jobs = {
	Cashier = {priorities = {"Customer Payment", "Assisting Customer"}, rate = 1200, experience = {
		"Handled lunch rushes at a bakery.", "Balanced the till at a cinema.",
		"Processed returns at a gift shop.", "Ran checkout at a stationery store.",
	}},
	Stocker = {priorities = {"Stocking Books"}, rate = 1400, experience = {
		"Restocked the morning papers at a kiosk.", "Sorted library returns by shelf code.",
		"Counted inventory at a craft store.", "Organized new arrivals at a comic shop.",
	}},
	Assistant = {priorities = {"Assisting Customer", "Returning Books"}, rate = 1600, experience = {
		"Hosted a neighborhood reading club.", "Recommended picture books to families.",
		"Curated a mystery shelf at a used bookstore.", "Helped students choose study guides.",
	}},
	Receiver = {priorities = {"Ordering & Receiving Books"}, rate = 1800, experience = {
		"Checked publisher invoices against deliveries.", "Inspected parcels for transit damage.",
		"Logged shipments at a print shop.", "Sorted incoming cartons at a warehouse.",
	}},
}
local function workPriority(person)
	local options = jobs[person.role].priorities
	return if table.find(options, person.priority) then person.priority else options[1]
end

local first = {"Aiko", "Ren", "Yui", "Sora", "Hana", "Kaito", "Emi", "Riku", "Nao", "Haru",
	"Mei", "Akira", "Yuna", "Kenji", "Mio", "Jun", "Rin", "Daichi", "Kaori", "Rei"}
local last = {"Sato", "Aoki", "Ito", "Tanaka", "Mori", "Yamada", "Saito", "Kimura", "Abe", "Kato",
	"Hayashi", "Suzuki", "Watanabe", "Inoue", "Ishida", "Kondo", "Kobayashi", "Ono", "Ueda", "Honda"}

local function ownedPlot(player)
	local land = workspace:FindFirstChild("LandLayout")
	local number = player:GetAttribute("ClaimedPlot")
	local plot = land and number and land:FindFirstChild("Land1Plot" .. tostring(number))
	if player.Parent == Players and plot and tonumber(plot:GetAttribute("OwnerUserId")) == player.UserId then
		return plot
	end
	return nil
end

local function ownsPlot(player)
	return ownedPlot(player) ~= nil
end

local function clearModels(session)
	if session and session.folder then
		session.folder:Destroy()
		session.folder = nil
	end
end

-- Build the portrait and the shop model from the same saved identity.

local rgb = Color3.fromRGB
local colors = {
	Cashier = rgb(32, 135, 83), Stocker = rgb(40, 102, 185),
	Assistant = rgb(132, 78, 175), Receiver = rgb(234, 111, 29),
}
local skins = {
	rgb(255, 216, 177), rgb(225, 167, 120), rgb(170, 109, 79), rgb(249, 193, 148),
	rgb(126, 80, 60), rgb(241, 201, 174), rgb(197, 136, 101), rgb(90, 57, 46),
}
local ink = rgb(38, 34, 43)

local templates = Instance.new("Folder")
templates.Name = "BookstoreStaffTemplates"
templates.Parent = ReplicatedStorage

local styles = {
	{
		name = "BoyBody", bundle = 69187660171670,
		heads = {459144750584312, 190686932781882},
		heightMultiplier = 1.1,
		-- Black Smart Dress Formal Suit Shoes (bundle 22340962107013)
		shoes = {left = 139386639102417, right = 137085422374727},
		-- HumanoidDescription.Head takes the DynamicHead asset inside each bundle.
		dynamicHeads = {
			[459144750584312] = 109756448261674,
			[190686932781882] = 105963045149832,
		},
		hair = {92615235859374, 83072398033915, 15610743158},
		uniforms = {
			Stocker = {id = 83817137801191, kind = Enum.AccessoryType.Jacket},
			Receiver = {id = 103557651236986, kind = Enum.AccessoryType.Shirt},
		},
	},
	{
		name = "WomanDollThin", bundle = 230898440449011,
		heads = {156762548125401, 62339835672996, 12563158379294},
		shorts = 115833143987005,
		hair = {13445564742, 135994124276740, 138259899883352, 84310006092784},
		uniforms = {
			Cashier = {
				id = 89163012515115, kind = Enum.AccessoryType.DressSkirt,
				sockColor = rgb(255, 244, 248), shoeColor = rgb(243, 235, 242),
			},
			Assistant = {id = 73252585459127, kind = Enum.AccessoryType.Shirt, detectType = true},
		},
	},
}

local function resolveHead(id)
	local found, info = pcall(function()
		return game:GetService("MarketplaceService"):GetProductInfoAsync(id, Enum.InfoType.Asset)
	end)
	if found then
		local fields = {
			[Enum.AssetType.HairAccessory.Value] = "HairAccessory",
			[Enum.AssetType.Hat.Value] = "HatAccessory",
			[Enum.AssetType.FaceAccessory.Value] = "FaceAccessory",
			[Enum.AssetType.Face.Value] = "Face",
			[Enum.AssetType.Head.Value] = "Head",
			[Enum.AssetType.DynamicHead.Value] = "Head",
		}
		local field = fields[info.AssetTypeId]
		if field then return {field = field, id = id} end
	end
	-- Marketplace head links can identify a bundle or the head asset itself.
	local ok, head = pcall(function()
		local bundle = game:GetService("AssetService"):GetBundleDetailsAsync(id)
		for _, item in ipairs(bundle.Items) do
			if item.Type == "UserOutfit" then
				local outfit = Players:GetHumanoidDescriptionFromOutfitIdAsync(item.Id)
				local asset = outfit.Head
				outfit:Destroy()
				if asset ~= 0 then return asset end
			end
		end
	end)
	return {field = "Head", id = if ok and head then head else id}
end

local function loadDescription(style)
	local details = game:GetService("AssetService"):GetBundleDetailsAsync(style.bundle)
	local description
	for _, item in ipairs(details.Items) do
		if item.Type == "UserOutfit" then
			local ok, outfit = pcall(function()
				return Players:GetHumanoidDescriptionFromOutfitIdAsync(item.Id)
			end)
			if ok then description = outfit end
			break
		end
	end
	if not description or description.Torso == 0 then
		description = description or Instance.new("HumanoidDescription")
		for _, item in ipairs(details.Items) do
			for _, field in ipairs({"Head", "Torso", "LeftArm", "RightArm", "LeftLeg", "RightLeg"}) do
				if item.Type == "Asset" and item.Name:gsub(" ", ""):sub(-#field) == field then
					description[field] = item.Id
				end
			end
		end
	end
	assert(description.Torso ~= 0, "Missing Roblox body outfit")
	if style.heightMultiplier then
		description.HeightScale *= style.heightMultiplier
	end
	description.Shirt, description.Pants, description.GraphicTShirt = 0, 0, 0
	-- Strip inherited accessories, including shoes, before layering the uniform.
	description:SetAccessories({}, true)
	style.headAssets = {}
	for index, id in ipairs(style.heads) do
		local asset = style.dynamicHeads and style.dynamicHeads[id]
		style.headAssets[index] = if asset then {field = "Head", id = asset} else resolveHead(id)
	end
	if style.shorts then
		local ok, info = pcall(function()
			return game:GetService("MarketplaceService"):GetProductInfoAsync(style.shorts, Enum.InfoType.Asset)
		end)
		style.shortsKind = Enum.AccessoryType.Shorts
		if ok and info.AssetTypeId == Enum.AssetType.PantsAccessory.Value then
			style.shortsKind = Enum.AccessoryType.Pants
		elseif ok and info.AssetTypeId == Enum.AssetType.Pants.Value then
			description.Pants = style.shorts
		end
	end
	return description
end

local function dress(base, style, role, variant, attempt)
	local description = base:Clone()
	local outfit = style.uniforms and style.uniforms[role]
	if outfit and outfit.detectType then
		local ok, info = pcall(function()
			return game:GetService("MarketplaceService"):GetProductInfoAsync(outfit.id, Enum.InfoType.Asset)
		end)
		if ok then
			local kinds = {
				[Enum.AssetType.DressSkirtAccessory.Value] = Enum.AccessoryType.DressSkirt,
				[Enum.AssetType.JacketAccessory.Value] = Enum.AccessoryType.Jacket,
				[Enum.AssetType.SweaterAccessory.Value] = Enum.AccessoryType.Sweater,
				[Enum.AssetType.TShirtAccessory.Value] = Enum.AccessoryType.TShirt,
			}
			outfit.kind = kinds[info.AssetTypeId] or outfit.kind
			outfit.detectType = false
		end
	end
	local layers = {}
	if style.shorts and description.Pants == 0 then
		table.insert(layers, {AssetId = style.shorts, AccessoryType = style.shortsKind, Order = 1})
	end
	table.insert(layers, {AssetId = outfit.id, AccessoryType = outfit.kind, Order = #layers + 1})
	if style.shoes then
		table.insert(layers, {AssetId = style.shoes.left, AccessoryType = Enum.AccessoryType.LeftShoe, Order = #layers + 1})
		table.insert(layers, {AssetId = style.shoes.right, AccessoryType = Enum.AccessoryType.RightShoe, Order = #layers + 1})
	end
	description:SetAccessories(layers, false)
	-- Cycle through the supplied pairings only if an asset cannot load.
	local pair = (variant + attempt - 2) % (#style.hair * #style.heads)
	local hairIndex = pair % #style.hair + 1
	local headIndex = math.floor(pair / #style.hair) + 1
	description.HairAccessory = string.format("%.0f", style.hair[hairIndex])
	local head = style.headAssets[headIndex]
	if head.field == "HairAccessory" then
		description.HairAccessory ..= string.format(",%.0f", head.id)
	elseif head.field == "Head" then
		description.Head = head.id
		description.Face = 0
	elseif head.field == "Face" then
		description.Face = head.id
	else
		description[head.field] = tostring(head.id)
	end
	local ok, rig = pcall(function()
		return Players:CreateHumanoidModelFromDescriptionAsync(description, Enum.HumanoidRigType.R15)
	end)
	description:Destroy()
	if not ok then error(rig) end
	local humanoid = rig:FindFirstChildOfClass("Humanoid")
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.AutoRotate = false
	humanoid.EvaluateStateMachine = false
	rig.PrimaryPart = rig.HumanoidRootPart
	rig.PrimaryPart.Anchored = true
	for _, child in ipairs(rig:GetDescendants()) do
		if child:IsA("BasePart") then
			child.CanCollide, child.CanTouch, child.CanQuery = false, false, false
		elseif child:IsA("Shirt") or child:IsA("ShirtGraphic") or child:IsA("BodyColors")
			or child:IsA("BaseScript") then
			child:Destroy()
		end
	end
	local hasTop, hairCount = false, 0
	local hasLeftShoe, hasRightShoe = false, false
	local hasShorts = rig:FindFirstChildOfClass("Pants") ~= nil
	for _, accessory in ipairs(humanoid:GetAccessories()) do
		if accessory.AccessoryType == Enum.AccessoryType.LeftShoe then hasLeftShoe = true end
		if accessory.AccessoryType == Enum.AccessoryType.RightShoe then hasRightShoe = true end
		if style.shorts and accessory.AccessoryType == style.shortsKind then hasShorts = true end
		if outfit and accessory.AccessoryType == outfit.kind then hasTop = true end
		if accessory.AccessoryType == Enum.AccessoryType.Hair then hairCount += 1 end
	end
	if style.shoes and not (hasLeftShoe and hasRightShoe) then
		rig:Destroy()
		error("Incomplete shoe pair for " .. role)
	end
	if style.shorts and not hasShorts then
		rig:Destroy()
		error("Could not load staff shorts " .. style.shorts)
	end
	local expectedHair = if head.field == "HairAccessory" then 2 else 1
	if hairCount < expectedHair or not hasTop then
		rig:Destroy()
		error(string.format("Incomplete %s outfit (hair %d/%d, head %.0f, hairstyle %.0f)",
			role, hairCount, expectedHair, head.id, style.hair[hairIndex]))
	end
	rig.Name = style.name .. role .. variant
	rig:SetAttribute("HairId", style.hair[hairIndex])
	rig:SetAttribute("HeadId", style.heads[headIndex])
	rig:SetAttribute("OutfitId", outfit.id)
	rig:SetAttribute("Expression", hairIndex)
	rig:SetAttribute("MarketplaceTop", hasTop)
	rig:SetAttribute("Shorts", hasShorts)
	-- Keep the surface beneath the uniform's knee socks opaque and color matched.
	local sockColor = if hasTop and outfit then outfit.sockColor else nil
	rig:SetAttribute("KneeSocks", sockColor ~= nil)
	local face = rig.Head:FindFirstChildOfClass("FaceControls")
	if face then face:AddTag("BookstoreStaffFace") end
	if face and not style.dynamicHeads then
		face.LeftLipCornerPuller = ({0.25, 0.55, 0.65, 0.4})[hairIndex]
		face.RightLipCornerPuller = ({0.25, 0.55, 0.22, 0.4})[hairIndex]
	end
	local shirt = colors[role]
	for _, limb in ipairs(rig:GetChildren()) do
		if not limb:IsA("BasePart") or limb == rig.PrimaryPart then continue end
		if limb.Name == "Head" or limb.Name:match("Hand$") then
			limb.Color = skins[1]
		else
			if limb:IsA("MeshPart") then limb.TextureID = "" end
			if limb.Name:match("Foot$") then
				if style.shoes then
					-- Keep the R15 feet for attachments and floor alignment only.
					limb.Transparency = 1
				else
					limb.Color = if sockColor then outfit.shoeColor else ink
				end
			elseif sockColor and limb.Name:match("LowerLeg$") then
				limb.Color = sockColor
			elseif limb.Name:match("Leg$") then
				limb.Color = if hasShorts then skins[1] else rgb(48, 54, 70)
			else
				limb.Color = shirt
			end
		end
	end
	rig:SetAttribute("StaffGender", if style == styles[2] then "Female" else "Male")
	rig.Parent = templates
end

local function identity(person)
	local seed = 17
	for i = 1, #person.name do seed = (seed * 131 + string.byte(person.name, i)) % 2147483647 end
	local rng = Random.new(seed)
	rng:NextInteger(1, 5) -- Keep the original age sequence for saved employees.
	local variation = Random.new(seed + 7919)
	local skin = skins[variation:NextInteger(1, #skins)]
	local female = person.role == "Cashier" or person.role == "Assistant"
	local style = if female then styles[2] else styles[1]
	local variant = variation:NextInteger(1, #style.hair * #style.heads)
	local gender = if female then "Female" else "Male"
	return style.name .. person.role .. variant, skin, rng, gender, style, variant
end

local function standingSpots(floor)
	local spots = {}
	-- Stand at build-cell centers so a one-cell aisle has a usable destination.
	local dx = floor.Size.X / 2 - 1
	local dz = floor.Size.Z / 2 - 1
	for x = -dx, dx, 2 do
		for z = -dz, dz, 2 do
			table.insert(spots, Vector3.new(x, 0, z))
		end
	end
	return spots
end

local function addStaffLabel(model, person)
	local head = model.Head
	local tag = Instance.new("BillboardGui")
	tag.Name = "StaffLabel"
	tag.Adornee = head
	tag.StudsOffsetWorldSpace = Vector3.new(0, head.Size.Y / 2 + 1.85, 0)
	tag.Size = UDim2.fromOffset(200, 70)
	tag.MaxDistance = 55
	tag.LightInfluence = 0

	local name = Instance.new("TextLabel")
	name.Name = "StaffName"
	name.Size = UDim2.new(1, 0, 0, 22)
	name.BackgroundTransparency = 1
	name.Font = Enum.Font.GothamBold
	name.TextSize = 16
	name.Text = person.name
	name.TextColor3 = Color3.new(1, 1, 1)
	name.TextStrokeColor3 = rgb(18, 20, 32)
	name.TextStrokeTransparency = 0.1
	name.Parent = tag

	local role = Instance.new("TextLabel")
	role.Name = "StaffRole"
	role.AnchorPoint = Vector2.new(0.5, 0)
	role.Position = UDim2.new(0.5, 0, 0, 23)
	role.Size = UDim2.fromOffset(102, 22)
	role.BackgroundColor3 = colors[person.role]
	role.BorderSizePixel = 0
	role.Font = Enum.Font.GothamBold
	role.TextSize = 14
	role.Text = person.role
	role.TextColor3 = if person.role == "Receiver" then ink else Color3.new(1, 1, 1)
	Instance.new("UICorner", role).CornerRadius = UDim.new(0.5, 0)
	role.Parent = tag
	local status = Instance.new("TextLabel")
	status.Name = "WorkStatus"
	status.Visible = false
	status:AddTag("StaffWorkStatus")
	status.AnchorPoint = Vector2.new(0.5, 0)
	status.Position = UDim2.new(0.5, 0, 0, 48)
	status.Size = UDim2.fromOffset(182, 22)
	status.BackgroundColor3 = rgb(24, 28, 42)
	status.BackgroundTransparency = 0.55
	status.BorderSizePixel = 0
	status.Font = Enum.Font.GothamMedium
	status.TextSize = 13
	status.TextTruncate = Enum.TextTruncate.AtEnd
	status.TextColor3 = Color3.new(1, 1, 1)
	status.Text = "Arriving"
	Instance.new("UICorner", status).CornerRadius = UDim.new(0.5, 0)
	status.Parent = tag
	tag.Parent = head
end

local SHIFT_HOURS = 12
local shiftStarts = {Morning = 8, ["Night Shift"] = 20}
local function clockHour()
	return Lighting:GetAttribute("DayNightClockTime") or Lighting.ClockTime
end

-- Absolute expiry survives rejoining and the weekly game clock rollover.
local function onDayOff(person)
	return (person.dayOffUntil or 0) > os.time()
end

local function onShift(person, hour)
	if onDayOff(person) then return false end
	local start = shiftStarts[person.shift]
	return start ~= nil and (hour - start) % 24 < SHIFT_HOURS
end

local function accrue(session)
	if not session.started then return end
	local now = clockHour()
	local previous = session.started
	session.started = now
	local elapsed = (now - previous) % 24
	if elapsed == 0 then return end
	for _, person in ipairs(session.staff) do
		local start = shiftStarts[person.shift]
		local model = session.folder and session.folder:FindFirstChild(person.name)
		if not start or onDayOff(person) or not model or model:GetAttribute("Leaving") or not model:GetAttribute("ClockedIn") then continue end
		-- Measure overlap in hours since shift start, including a wrap into the next day.
		local offset = (previous - start) % 24
		local hours = math.clamp(SHIFT_HOURS - offset, 0, elapsed) + math.clamp(offset + elapsed - 24, 0, SHIFT_HOURS)
		if hours > 0 then
			person.workMinutes = (person.workMinutes or 0) + hours * 60
			session.revision += 1
		end
	end
end

local function availableCarton(plot, player, box)
	return box.Parent == plot and CartonCarry.loaded(box, player.UserId) and not CartonCarry.holder(box)
end

local function stockCarton(nav, player)
	local model, plot = nav.character, nav.plot
	local choices = {}
	for _, box in ipairs(plot:GetChildren()) do
		if availableCarton(plot, player, box) then table.insert(choices, box) end
	end
	if #choices == 0 then return false, "No available cartons" end
	if not Stocker.hasSpace(nav) then return false, "Shelves full" end
	table.sort(choices, function(a, b)
		return (a.CartonBase.Position - nav.root.Position).Magnitude < (b.CartonBase.Position - nav.root.Position).Magnitude
	end)
	for _, box in ipairs(choices) do
		if not nav.active() then return end
		if not availableCarton(plot, player, box) then continue end
		model:SetAttribute("CartonActivity", "Going to carton")
		-- Received orders are owned by the plot but normally placed on the road.
		local position = box.CartonBase.Position
		local outside = false
		for _, street in ipairs(nav.streets) do
			local offset = street.CFrame:PointToObjectSpace(position)
			if math.abs(offset.X) <= street.Size.X / 2 and math.abs(offset.Z) <= street.Size.Z / 2 then
				outside = true
				break
			end
		end
		if outside and not nav:atExit() and not nav:leave() then continue end
		if not outside and not nav.inShop and not nav:useEntrance(true) then continue end
		if not nav.active() or not availableCarton(plot, player, box) then continue end
		local goals = nav:approachGoals(box)
		local area = if outside then nav.streets else nav:floors()
		if #goals == 0 or not nav:walk(area, goals) or not nav.active() or not availableCarton(plot, player, box) then continue end
		if (box.CartonBase.Position - nav.root.Position).Magnitude > 6 then continue end
		if not Stocker.hasSpace(nav) then return false, "Shelves full" end
		nav:face(box.CartonBase.Position)
		if CartonCarry.lift(model, box) then
			local count = box:GetAttribute("DeliveryBookCount")
			model:SetAttribute("CartonActivity", "Stocking books")
			Stocker.handleCarton(nav, player, box)
			CartonCarry.release(model)
			model:SetAttribute("CartonActivity", nil)
			-- Try the remaining cartons if this one couldn't be shelved or discarded.
			if not box.Parent or box:GetAttribute("DeliveryBookCount") ~= count then return true end
		end
	end
	return false, "Checking cartons"
end

local function workStockShift(nav, model, player, waitingSpot)
	while nav.active() do
		local worked, status = stockCarton(nav, player)
		if not nav.active() then break end
		model:SetAttribute("CartonActivity", status)
		if worked then continue end
		if status == "No available cartons" then
			-- Stop the idle walk when an order lands or the player drops a carton.
			local walk = table.clone(nav)
			local nextCheck = 0
			local found = false
			walk.active = function()
				if not nav.active() or found then return false end
				if os.clock() >= nextCheck then
					nextCheck = os.clock() + .4
					for _, box in ipairs(nav.plot:GetChildren()) do
						if availableCarton(nav.plot, player, box) then
							found = true
							return false
						end
					end
				end
				return true
			end
			if not nav.inShop then nav:useEntrance(true) end
			if nav.inShop and walk.active() and (nav:position() - waitingSpot).Magnitude > 2.5 then
				walk:walkToWorkSpot(waitingSpot)
			end
			if found then continue end
		end
		task.wait(.5)
	end
end

local function workReceiverShift(nav, model, player, waitingSpot)
	local retryDeliveryAt = 0
	local function deliveryReady()
		return os.clock() >= retryDeliveryAt and Receiver.pendingAction(player, nav)
	end
	local function handleDelivery()
		local receiving = Receiver.pendingAction(player, nav) == "Receive"
		model:SetAttribute("ReceiverAction", if receiving then "Receiving delivery" else "Signing delivery")
		local handled = Receiver.handleDelivery(nav, player)
		model:SetAttribute("ReceiverAction", nil)
		if not handled and not Receiver.pendingAction(player, nav) then
			-- The owner or another receiver responded while this employee approached.
			model:SetAttribute("ReceiverStatus", nil)
			return true
		end
		model:SetAttribute("ReceiverStatus", if handled then (if receiving then "Delivery received" else "Delivery signed") else "Cannot reach rider")
		if handled then return true end
		-- A blocked route to the rider should allow other work.
		retryDeliveryAt = os.clock() + 5
		return false
	end
	local function otherTask()
		if not nav.active() or Unload.pending(player, model) then return false end
		if deliveryReady() then return handleDelivery() end
		return Receiver.reorder(nav, player)
	end
	while nav.active() do
		if Unload.tryWork(player, nav) then
			-- Finish receiving at the curb before starting another stocking task.
			if nav.active() and deliveryReady() then handleDelivery() end
			continue
		end
		local worked = otherTask()
		if Unload.pending(player, model) then continue end
		if not worked and nav.active() and (nav.inShop or nav:useEntrance(true)) then
			if (nav:position() - waitingSpot).Magnitude > 2.5 then nav:walkToWorkSpot(waitingSpot) end
		end
		task.wait(2)
	end
end

-- Queue in desk-local coordinates so rotating the computer rotates all four lanes.
local function walkToPunchSpot(nav, top, frame, rank, queue, slots, unchanged)
	local floors = nav:floors()
	local start = nav:position()
	if not nav:clear(start, start) then
		nav:recoverFromBlock(floors, {Vector3.new(frame.X, nav.y, frame.Z)})
		if not unchanged() then return false end
	end
	local function point(x, z)
		local world = frame:PointToWorldSpace(Vector3.new(x, 0, z))
		return Vector3.new(world.X, nav.y, world.Z)
	end
	local function available(target)
		for i = 1, rank - 1 do
			local spot = slots[queue[i]]
			if spot and (spot - target).Magnitude < 2.7 then return false end
		end
		return true
	end
	local function try(targets)
		if not unchanged() then return false end
		local candidates = {}
		for _, target in ipairs(targets) do
			if available(target) then table.insert(candidates, target) end
		end
		if #candidates == 0 then return false end
		local route = nav:route(floors, candidates)
		if not route or not unchanged() then return false end
		local target = route[#route].point
		if not available(target) then return false end
		local employee = queue[rank]
		slots[employee] = target
		if nav:follow(floors, route) and unchanged() then return true end
		slots[employee] = nil
		return false
	end

	local x, z = top.Size.X / 2 + 1.3, top.Size.Z / 2 + 1.3
	local previous = slots[queue[rank - 1]]
	if previous then
		local offset = frame:PointToObjectSpace(previous)
		local step = if math.abs(offset.X) >= x - 0.1 then Vector3.new(math.sign(offset.X) * 3, 0, 0)
			else Vector3.new(0, 0, math.sign(offset.Z) * 3)
		local nextPoint = previous + frame:VectorToWorldSpace(step)
		if nav:canWalk(floors, previous, nextPoint) and try({nextPoint}) then return true end
	end
	local front = z + (rank - 1) * 3
	if try({point(0, front)}) or try({point(1.8, front), point(-1.8, front)}) then return true end
	-- A short aisle can fill up. Start a new lane beside the desk before
	-- trying farther positions, keeping the first employee within reach.
	for row = 0, rank - 1 do
		local side, back = x + row * 3, -z - row * 3
		if try({point(side, 0), point(-side, 0), point(0, back),
			point(side, 1.3), point(side, -1.3), point(-side, 1.3), point(-side, -1.3),
			point(1.8, back), point(-1.8, back)}) then return true end
	end
	return false
end

-- Both shift changes share one FIFO per shop. A moved desk invalidates the walk and timer.
local function punch(nav, session, entering, deadline)
	local model = nav.character
	local caption = if entering then "Punching In" else "Punching Out"
	session.punchQueue = session.punchQueue or {}
	local queue = session.punchQueue
	session.punchSlots = session.punchSlots or setmetatable({}, {__mode = "k"})
	local slots = session.punchSlots
	table.insert(queue, model)
	local function valid()
		return nav.active() and (not entering or not model:GetAttribute("Leaving"))
			and (not deadline or os.clock() < deadline)
	end
	while valid() do
		local furniture = nav.plot:FindFirstChild("PlacedFurniture")
		local desk = furniture and furniture:FindFirstChild("Computer Table")
		local top = desk and desk:FindFirstChild("TableTop")
		if not top or not top:IsA("BasePart") then
			model:SetAttribute("PunchStatus", "Waiting for computer")
			task.wait(1)
			continue
		end
		local rank = table.find(queue, model)
		local frame = top.CFrame
		local function unchanged()
			return valid() and top.Parent == desk and desk.Parent == furniture
				and furniture.Parent == nav.plot and top.CFrame == frame and queue[rank] == model
		end
		model:SetAttribute("PunchStatus", if rank == 1 then "Going to computer" else (if entering then "In line to punch in" else "In line to punch out"))
		slots[queue[rank]] = nil
		local reached = walkToPunchSpot(nav, top, frame, rank, queue, slots, unchanged)
		if not reached or not unchanged() then
			if unchanged() then model:SetAttribute("PunchStatus", "Waiting for space") end
			task.wait(0.75)
			continue
		end
		nav:face(top.Position)
		local spot = nav:position()
		if rank > 1 then
			while unchanged() and (nav:position() - spot).Magnitude < 1 do
				local crowded = false
				for i = 1, rank - 1 do
					if slots[queue[i]] and (slots[queue[i]] - spot).Magnitude < 2.4 then crowded = true break end
				end
				if crowded then break end
				task.wait(0.2)
			end
			continue
		end
		model:SetAttribute("PunchStatus", caption)
		local gui, update = Receiver.workProgress(model, caption)
		gui.Name = "StaffPunchProgress"
		local start = os.clock()
		local done = false
		while unchanged() and (nav:position() - spot).Magnitude < 1 do
			local fraction = math.min(1, (os.clock() - start) / 2)
			update(fraction)
			if fraction == 1 then
				done = true
				break
			end
			task.wait(0.1)
		end
		gui:Destroy()
		if done then
			table.remove(queue, 1)
			accrue(session)
			if entering and model:GetAttribute("StaffRole") == "Receiver" then
				model:SetAttribute("ShiftSpent", 0)
			end
			model:SetAttribute("ClockedIn", entering)
			model:SetAttribute("PunchStatus", nil)
			return true
		end
	end
	table.remove(queue, table.find(queue, model))
	slots[model] = nil
	return false
end

local function arrive(player, session, plot, model, feet)
	local folder = session.folder
	local humanoid, root = model.Humanoid, model.HumanoidRootPart
	local exitDeadline
	local function active()
		return (not exitDeadline or os.clock() < exitDeadline)
			and sessions[player] == session and session.folder == folder and folder.Parent == plot
			and model.Parent == folder and root.Parent == model and humanoid.Health > 0
			and ownedPlot(player) == plot and (not root.Anchored or model:GetAttribute("UnloadingDelivery"))
	end
	for _, part in ipairs(model:GetDescendants()) do
		if part:IsA("BasePart") then
			part.CollisionGroup = "BookstoreCustomers"
			part.CanCollide = part.Parent == model and (part == root or part.Name == "Head"
				or part.Name == "UpperTorso" or part.Name == "LowerTorso")
		end
	end
	humanoid.WalkSpeed = 7
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, false)
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Climbing, false)
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Seated, false)
	humanoid.EvaluateStateMachine = true
	root.Anchored = false
	local nav = Navigation.new(plot, model, humanoid, root, active)
	if not nav:spawn(false, folder) then return false end
	Navigation.bindWalk(humanoid, nav)
	while active() and not nav.inShop do
		if not nav:useEntrance(true) then task.wait(2) end
	end
	if not active() then return end
	if not model:GetAttribute("Leaving") and punch(nav, session, true) then
		local goal = Vector3.new(feet.X, nav.y, feet.Z)
		local role = model:GetAttribute("StaffRole")
		-- Stop role tasks at shift end without stopping the walk animation.
		local work = table.clone(nav)
		work.active = function()
			return active() and not model:GetAttribute("Leaving")
		end
		if role == "Receiver" then
			workReceiverShift(work, model, player, goal)
		elseif role == "Stocker" then
			workStockShift(work, model, player, goal)
		elseif role == "Cashier" then
			Cashier.work(work, goal, CheckoutLine.canAssist)
		else
			Assistant.work(work, goal, player)
		end
		if not active() then return end
		-- Bound the entire return trip, including a queue stalled by new arrivals.
		local deadline = os.clock() + 60
		while active() and nav:atExit() and os.clock() < deadline do
			if nav:useEntrance(true) then break end
			task.wait(2)
		end
		if not punch(nav, session, false, deadline) then
			if not active() then return end
			-- A missing or inaccessible computer must not keep a finished shift open.
			accrue(session)
			model:SetAttribute("ClockedIn", false)
		end
	end
	if not active() then return end
	model:SetAttribute("PunchStatus", "Leaving")
	exitDeadline = os.clock() + 50
	while active() do
		if nav:depart() then break end
		task.wait(1)
	end
end

local minimumReceiverLimit = 5000
local defaultReceiverLimit = 10000

local function effectiveSpendLimit(person)
	if person.role ~= "Receiver" then return nil end
	if person.unlimitedSpend then return minimumReceiverLimit end
	return math.max(minimumReceiverLimit, person.spendLimit or defaultReceiverLimit)
end

local function applyPreferences(model, person)
	model:SetAttribute("WorkPriority", workPriority(person))
	local limit = effectiveSpendLimit(person)
	-- Roster refreshes reapply preferences. Reset only on a real cap change.
	if person.role == "Receiver" and model:GetAttribute("SpendLimit") ~= limit then
		model:SetAttribute("ShiftSpent", 0)
		model:SetAttribute("SpendLimit", limit)
	end
end

local function placeStaff(player)
	local session = sessions[player]
	local plot = ownedPlot(player)
	if not session or not plot or #session.staff == 0 then return end
	if session.folder and session.folder.Parent ~= plot then clearModels(session) end
	if not session.folder then
		local folder = Instance.new("Folder")
		folder.Name = "BookstoreStaff"
		folder.Parent = plot
		session.folder = folder
	end
	-- Use distinct standing spots on unlocked floors. Staff never block navigation.
	local params = OverlapParams.new()
	params.RespectCanCollide = true
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = {plot}
	local ready, reserved = {}, {}
	local hour = clockHour()
	for _, person in ipairs(session.staff) do
		local model = session.folder:FindFirstChild(person.name)
		if not onShift(person, hour) then
			if model and not model:GetAttribute("Leaving") then
				model:SetAttribute("Leaving", true)
				model:SetAttribute("PunchStatus", "Finishing shift")
			end
		elseif model then
			applyPreferences(model, person)
			reserved[model:GetAttribute("WorkSpot")] = true
		elseif templates:FindFirstChild((identity(person))) then
			table.insert(ready, person)
		end
	end
	if #ready == 0 then return end
	local index = 1
	local progress = plot:GetAttribute("Land1SpaceProgress") or 0
	local bounds = Navigation.staffBounds(plot)
	local candidates = {}
	for level, squareName in ipairs({"Square1", "Square3", "Square2", "Square4"}) do
		if level > progress + 1 then break end
		local square = plot:FindFirstChild(squareName)
		local floor = square and square:FindFirstChild("SquareFloor")
		if not floor then continue end
		for _, offset in ipairs(standingSpots(floor)) do
			local feet = floor.Position + Vector3.yAxis * (floor.Size.Y / 2) + offset
			if reserved[feet] or not Navigation.staffPathAllowed(bounds, progress, feet, feet) then continue end
			table.insert(candidates, {feet = feet, floor = floor, distance = offset.Magnitude})
		end
	end
	-- Try the center of each unlocked area first. Relax spacing in crowded shops.
	table.sort(candidates, function(a, b) return a.distance < b.distance end)
	for _, spacing in ipairs({12, 8, 4, 2}) do
		for _, candidate in ipairs(candidates) do
			local person = ready[index]
			if not person then return end
			local feet, floor = candidate.feet, candidate.floor
			if candidate.blocked or reserved[feet] then continue end
			local tooClose = false
			for other in pairs(reserved) do
				if (feet - other).Magnitude < spacing then
					tooClose = true
					break
				end
			end
			if tooClose then continue end
			local box = CFrame.new(feet + Vector3.yAxis * 2.95)
			local blocked = false
			local clearance = Vector3.new(Navigation.bodyWidth, 5.5, Navigation.bodyWidth)
			for _, part in ipairs(workspace:GetPartBoundsInBox(box, clearance, params)) do
				if part.Transparency < 1 and part ~= floor then
					blocked = true
					break
				end
			end
			if blocked then
				candidate.blocked = true
				continue
			end
			reserved[feet] = true
			local key, skin = identity(person)
			local model = templates[key]:Clone()
			model.Name = person.name
			model.Head.Color, model.LeftHand.Color, model.RightHand.Color = skin, skin, skin
			if model:GetAttribute("MarketplaceTop") then
				model.LeftLowerArm.Color, model.RightLowerArm.Color = skin, skin
			end
			if model:GetAttribute("Shorts") then
				model.LeftUpperLeg.Color, model.RightUpperLeg.Color = skin, skin
				if not model:GetAttribute("KneeSocks") then
					model.LeftLowerLeg.Color, model.RightLowerLeg.Color = skin, skin
				end
			end
			model:SetAttribute("StaffRole", person.role)
			applyPreferences(model, person)
			if RunService:IsStudio() and person.role == "Receiver" then
				local function traceReceiver()
					local status = model:GetAttribute("PunchStatus") or model:GetAttribute("ReceiverAction")
						or model:GetAttribute("ReceiverStatus") or "Arriving"
					print("[Receiver]", model.Name, status, "priority", model:GetAttribute("WorkPriority"),
						"limit", model:GetAttribute("SpendLimit") or 0)
				end
				for _, key in ipairs({"PunchStatus", "ReceiverAction", "ReceiverStatus"}) do
					model:GetAttributeChangedSignal(key):Connect(traceReceiver)
				end
				traceReceiver()
			end
			model:SetAttribute("AvatarTemplate", key)
			model:SetAttribute("StaffOwnerId", player.UserId)
			addStaffLabel(model, person)
			model:SetAttribute("WorkSpot", feet)
			model:SetAttribute("ClockedIn", false)
			local folder = session.folder
			-- Spawn synchronously so another roster refresh sees this arrival.
			task.spawn(function()
				local ok, err = pcall(arrive, player, session, plot, model, feet)
				local queue = session.punchQueue
				local indexInLine = queue and table.find(queue, model)
				if indexInLine then table.remove(queue, indexInLine) end
				if not ok then warn("Staff shift failed", err) end
				if model.Parent == folder then accrue(session) end
				model:Destroy()
				if session.folder == folder and sessions[player] == session then
					task.delay(5, placeStaff, player)
				end
			end)
			index += 1
		end
	end
end

-- Queue only requested combinations. Each body has one worker and one cached description.
local pending = {}
local function requestTemplate(person)
	local key, _, _, _, style, variant = identity(person)
	if templates:FindFirstChild(key) or pending[key] then return end
	pending[key] = true
	style.queue = style.queue or {}
	table.insert(style.queue, {key = key, role = person.role, variant = variant})
	if style.loading then return end
	style.loading = true
	task.defer(function()
		while #style.queue > 0 do
			local job = table.remove(style.queue, 1)
			local attempts = #style.hair * #style.heads
			for attempt = 1, attempts do
				local ok, err = pcall(function()
					style.base = style.base or loadDescription(style)
					dress(style.base, style, job.role, job.variant, attempt)
				end)
				if ok then
					for player, session in pairs(sessions) do
						for _, employee in ipairs(session.staff) do
							if identity(employee) == job.key then
								task.defer(placeStaff, player)
								break
							end
						end
					end
					break
				end
				warn("Staff appearance load failed", job.key, err)
				if attempt < attempts then task.wait(attempt) end
			end
			pending[job.key] = nil
		end
		style.loading = false
	end)
end

-- The furniture showroom borrows a uniformed rig, never an employee or shift.
do
	local demo = {name = "Showroom Receiver", role = "Receiver"}
	templates:SetAttribute("ShowroomReceiver", (identity(demo)))
	requestTemplate(demo)
	local driver = {name = "Delivery Driver", role = "Stocker"}
	templates:SetAttribute("DeliveryDriver", (identity(driver)))
	requestTemplate(driver)
	local girl = {name = "Delivery Girl", role = "Assistant"}
	templates:SetAttribute("DeliveryGirl", (identity(girl)))
	requestTemplate(girl)
end

local function draw(pool)
	return table.remove(pool, random:NextInteger(1, #pool))
end

local MarketplaceService = game:GetService("MarketplaceService")
local FREE_SLOTS = 8
local MAX_SLOTS = 16
local SLOT_PACK_PASS_ID = nil -- One pass unlocks all eight extra slots.

local function refreshSlots(player, session)
	local owned = false
	if SLOT_PACK_PASS_ID then
		local ok, result = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, SLOT_PACK_PASS_ID)
		if not ok then return false end
		owned = result
	end
	session.capacity = if owned then MAX_SLOTS else FREE_SLOTS
	session.nextPass = SLOT_PACK_PASS_ID
	return true
end

local function applicants(staff)
	local used, names, pool, result = {}, {}, {}, {}
	for _, person in ipairs(staff) do used[person.name] = true end
	for _, given in ipairs(first) do
		for _, family in ipairs(last) do
			local name = given .. " " .. family
			if not used[name] then table.insert(names, name) end
		end
	end
	for _, role in ipairs(roles) do pool[role] = table.clone(jobs[role].experience) end
	local remaining = {}
	for index = 1, math.min(MAX_SLOTS, #names) do
		if #remaining == 0 then remaining = table.clone(roles) end
		local role = draw(remaining)
		table.insert(result, {name = draw(names), role = role, background = draw(pool[role])})
	end
	return result
end

-- Land1 builds and rosters follow the plot owner, not the physical plot number.
-- Older roster entries have no hire ID. Keep them readable until they are fired.
local function hireKey(person)
	return person.hireId or ("legacy:" .. person.name)
end

local function shiftIndex()
	return math.floor((clockHour() - 5) % 24 / 8)
end

local lastShift = shiftIndex()
Lighting:GetAttributeChangedSignal("DayNightClockTime"):Connect(function()
	local current = shiftIndex()
	local changed = current ~= lastShift
	lastShift = current
	for player, session in pairs(sessions) do
		accrue(session)
		-- A day off may end in the middle of a shift, even with the computer closed.
		local returning = false
		for _, person in ipairs(session.staff) do
			if person.dayOffUntil and not onDayOff(person) then
				person.dayOffUntil = nil
				returning = true
			end
		end
		if changed or returning then task.defer(placeStaff, player) end
	end
end)

local function totals(staff)
	local result = {}
	for _, person in ipairs(staff) do
		result[hireKey(person)] = {minutes = person.workMinutes or 0, paid = person.paidYen or 0, paidMinutes = person.paidMinutes}
	end
	return result
end

-- Merge only employees still in the destination roster. A delayed save must
-- never restore a fired employee or transfer time to a subsequent hire.
local function mergeMinutes(staff, saved)
	local result = {}
	for _, entry in ipairs(staff) do
		local person = table.clone(entry)
		if person.shift == "Mid-Shift" then person.shift = "Morning" end
		if person.role == "Bookseller" then person.role = "Assistant" end
		local progress = saved[hireKey(person)]
		if progress then
			person.workMinutes = math.max(person.workMinutes or 0, progress.minutes)
			if progress.paid > (person.paidYen or 0) then
				person.paidYen = progress.paid
				person.paidMinutes = progress.paidMinutes
			end
		end
		table.insert(result, person)
	end
	return result
end

local function saveProgress(session)
	if session.temporary then return true end
	while session.saving do task.wait() end
	if session.saved >= session.revision then return true end
	session.saving = true
	local revision, minutes = session.revision, totals(session.staff)
	for attempt = 1, 3 do
		local ok, err = pcall(function()
			store:UpdateAsync(session.key, function(current)
				if not current then return nil end
				return mergeMinutes(current, minutes)
			end)
		end)
		if ok then
			session.saved = math.max(session.saved, revision)
			break
		end
		warn("Could not save staff progress", session.key, err)
		if attempt < 3 then task.wait(attempt) end
	end
	session.saving = false
	return session.saved >= revision
end

local savePlotStaff = Instance.new("BindableFunction")
savePlotStaff.Name = "SavePlotStaff"
savePlotStaff.OnInvoke = function(plot)
	local ownerId = tonumber(plot:GetAttribute("OwnerUserId"))
	for player, session in pairs(sessions) do
		if player.UserId == ownerId then
			accrue(session)
			return saveProgress(session)
		end
	end
	return true
end
savePlotStaff.Parent = script.Parent

local function trackPlot(player, session, plot)
	accrue(session)
	session.started = nil
	for _, connection in ipairs(session.connections) do connection:Disconnect() end
	table.clear(session.connections)
	if not plot then return end
	local function updateClock()
		accrue(session)
		session.started = if ownedPlot(player) == plot then clockHour() else nil
	end
	table.insert(session.connections, plot:GetAttributeChangedSignal("OwnerUserId"):Connect(updateClock))
	updateClock()
end

local function profile(person, hired)
	local job = jobs[person.role]
	local template, skin, rng, gender = identity(person)
	return {name = person.name, role = person.role, background = person.background,
		age = rng:NextInteger(18, 35), gender = gender,
		template = template, skin = skin, workMinutes = math.floor(person.workMinutes or 0),
		priorities = job.priorities, priority = workPriority(person),
		spendLimit = effectiveSpendLimit(person), rate = job.rate, shift = person.shift, hired = hired}
end

local function attendance(session, person)
	local model = session.folder and session.folder:FindFirstChild(person.name)
	local progress = model and model:GetAttribute("PunchStatus")
	if progress then return progress end
	if onDayOff(person) then return "Day Off" end
	if not person.shift then return "Unassigned" end
	if not onShift(person, clockHour()) then return "Off shift" end
	if not model then
		return if templates:FindFirstChild((identity(person))) then "Waiting for space" else "Loading avatar"
	end
	return if model:GetAttribute("ClockedIn") then "Clocked in" else "Arriving"
end

local function staffActivity(session, person)
	local model = session.folder and session.folder:FindFirstChild(person.name)
	if not model or not model:GetAttribute("ClockedIn") then return end
	if model:GetAttribute("FetchingReplacement") then return "Fetching replacement book" end
	if model:GetAttribute("HelpingCustomer") then return "Assisting customer" end
	if model:FindFirstChild("DamagedReturns") then return "Cleaning damaged books" end
	if model:FindFirstChild("StockerReturns") then return model:GetAttribute("ReturnStatus") or "Returning books" end
	if model:GetAttribute("CartonActivity") then return model:GetAttribute("CartonActivity") end
	if person.role == "Cashier" then return CheckoutLine.cashierActivity(model) end
	if person.role == "Assistant" then return model:GetAttribute("ReturnStatus") or "Available to help" end
	if person.role == "Receiver" then
		return model:GetAttribute("ReceiverAction") or model:GetAttribute("ReceiverStatus") or "Checking orders"
	end
	return "Checking cartons"
end

-- Register activity lives in CheckoutLine, so sample it alongside the other roles.
-- Only replicate a change when the visible caption actually changes.
task.spawn(function()
	while task.wait(0.5) do
		for _, session in pairs(sessions) do
			local folder = session.folder
			if not folder or not folder.Parent then continue end
			for _, person in ipairs(session.staff) do
				local model = folder:FindFirstChild(person.name)
				local head = model and model:FindFirstChild("Head")
				local tag = head and head:FindFirstChild("StaffLabel")
				local label = tag and tag:FindFirstChild("WorkStatus")
				if not label then continue end
				local caption = model:GetAttribute("PunchStatus") or staffActivity(session, person) or "Arriving"
				if label.Text ~= caption then label.Text = caption end
			end
		end
	end
end)

local function snapshot(player, session)
	accrue(session)
	for _, employee in ipairs(session.staff) do requestTemplate(employee) end
	-- A placement error must not hide the profiles or undo a saved hire.
	local ok, err = pcall(placeStaff, player)
	if not ok then warn("Staff placement failed", err) end
	local staff, candidates, hired = {}, {}, {}
	for _, person in ipairs(session.staff) do
		hired[person.name] = true
		local employee = profile(person, true)
		employee.attendance = attendance(session, person)
		employee.activity = staffActivity(session, person)
		table.insert(staff, employee)
	end
	for _, person in ipairs(session.candidates) do
		table.insert(candidates, profile(person, hired[person.name] == true))
	end
	return {staff = staff, candidates = candidates, capacity = session.capacity or FREE_SLOTS,
		nextPass = session.nextPass or 0, maxSlots = MAX_SLOTS, temporary = session.temporary, placementFailed = not ok}
end

-- Keep lifetime counters monotonic for delayed saves. Only expose the unpaid period.
local function payrollEntry(person)
	local rate = jobs[person.role].rate
	local total = math.floor((person.workMinutes or 0) + 1e-6)
	local paid = person.paidYen or 0
	-- Older hires stored only the amount paid, rounded down to whole yen.
	local settled = person.paidMinutes or math.ceil(paid * 60 / rate)
	local due = math.max(0, math.floor(total * rate / 60) - paid)
	return {name = person.name, role = person.role, minutes = math.max(0, total - settled), due = due}, total
end

local function handle(player, action, name, value)
	local key = tostring(player.UserId)
	local session = sessions[player]
	if not session then
		if action ~= "List" and action ~= "Payroll" then return nil, "Reopen Hire to view applicants." end
		local ok, saved = pcall(function()
			store = store or DataStoreService:GetDataStore("Land1StaffRoster_v1")
			return store:GetAsync(key)
		end)
		if not ok and not RunService:IsStudio() then return nil, "Could not load staff. Please try again." end
		if not ownsPlot(player) then return nil, "Claim your plot first." end
		local staff = mergeMinutes((ok and saved) or {}, {})
		session = {staff = staff, candidates = applicants(staff), temporary = not ok,
			key = key, quotes = {}, connections = {}, revision = 0, saved = 0}
		sessions[player] = session
		trackPlot(player, session, ownedPlot(player))
		if action == "Payroll" then
			for _, employee in ipairs(staff) do requestTemplate(employee) end
			task.defer(placeStaff, player)
		end
	end
	if action == "List" then
		if name == "Hire" and not refreshSlots(player, session) then
			return nil, "Could not verify staff passes. Reopen Hire to retry."
		end
		return snapshot(player, session)
	end
	if action == "Payroll" then
		accrue(session)
		local rows = {}
		for _, person in ipairs(session.staff) do
			local row = payrollEntry(person)
			row.attendance = attendance(session, person)
			row.activity = staffActivity(session, person)
			table.insert(rows, row)
		end
		return rows
	end
	if action == "Quote" or action == "Pay" then
		accrue(session)
		for _, person in ipairs(session.staff) do
			if person.name ~= name then continue end
			local row, total = payrollEntry(person)
			local paid = person.paidYen or 0
			if action == "Quote" then
				session.quotes[name] = nil
				if row.due <= 0 then return nil, "No unpaid minutes yet." end
				session.quotes[name] = {key = hireKey(person), paid = paid, amount = row.due, through = total}
				return row
			end
			local quote = session.quotes[name]
			session.quotes[name] = nil
			if not quote or quote.key ~= hireKey(person) or quote.paid ~= paid or quote.through > total then
				return nil, "Select Pay again to refresh wages."
			end
			local amount = quote.amount
			local balance = player:GetAttribute("Yen")
			if not balance or balance < amount then return nil, "Not enough Yen to pay staff." end
			player:SetAttribute("Yen", balance - amount)
			person.paidYen = paid + amount
			person.paidMinutes = quote.through
			session.revision += 1
			task.defer(saveProgress, session)
			return {amount = amount, payroll = payrollEntry(person)}
		end
		return nil, "This employee is no longer available."
	end
	local assigning = action == "AssignShift"
	local shift
	local firing = action == "Fire"
	local hiring = action == "Hire"
	if hiring and #session.staff >= (session.capacity or FREE_SLOTS) then
		return nil, "All staff slots are filled."
	end
	local selected
	local pool = if hiring then session.candidates else session.staff
	for _, person in ipairs(pool) do
		if person.name == name then
			selected = person
			break
		end
	end
	if not selected then return nil, "This person is no longer available." end
	if assigning then
		if type(value) ~= "table" or not table.find(jobs[selected.role].priorities, value.priority) then
			return nil, "Choose a priority for this role."
		end
		shift = value.shift
		if shift == "Day Off" then
			if onDayOff(selected) then return nil, "This employee is already on a day off." end
		elseif shift ~= nil and not shiftStarts[shift] then
			return nil, "Choose a valid shift."
		end
		-- The remaining balance may legitimately be below the minimum shift limit.
		if selected.role == "Receiver" and value.balanceEdit == "Unchanged" then
			value.spendLimit = effectiveSpendLimit(selected)
		end
		local limit = value.spendLimit
		if selected.role == "Receiver" then
			if type(limit) ~= "number" or limit < minimumReceiverLimit or limit > 9007199254740991 or limit % 1 ~= 0 then
				return nil, "Enter a whole yen amount of at least " .. utf8.char(165) .. "5,000."
			end
		elseif limit ~= nil then
			return nil, "Only receivers have a spending limit."
		end
	end
	if hiring then
		for _, person in ipairs(session.staff) do
			if person.name == selected.name then return snapshot(player, session) end
		end
	end
	accrue(session)
	local minutes, revision = totals(session.staff), session.revision
	local hire = table.clone(selected)
	if hiring then
		hire.hireId = HttpService:GenerateGUID(false)
		hire.workMinutes = 0
	end
	local function updateRoster(staff)
		if not ownsPlot(player) then return nil end
		local updated = mergeMinutes(staff or {}, minutes)
		for index, person in ipairs(updated) do
			if person.name == selected.name then
				if not hiring and hireKey(person) ~= hireKey(selected) then return nil end
				if assigning then
					if person.role ~= selected.role then return nil end
					person.priority = value.priority
					if person.role == "Receiver" then
						person.spendLimit = if value.spendLimit == defaultReceiverLimit then nil else value.spendLimit
						person.unlimitedSpend = nil
					end
					if shift == "Day Off" then
						local rate = Lighting:GetAttribute("GameHoursPerSecond")
						person.dayOffUntil = os.time() + math.ceil(24 / (if rate and rate > 0 then rate else 1 / 60))
					elseif shift then
						person.shift = shift
						person.dayOffUntil = nil
					end
				end
				if firing then table.remove(updated, index) end
				return updated
			end
		end
		if not hiring or #updated >= (session.capacity or FREE_SLOTS) then return nil end
		table.insert(updated, hire)
		return updated
	end
	local updated
	if session.temporary then
		updated = updateRoster(session.staff)
	else
		updated = store:UpdateAsync(key, updateRoster)
	end
	if not updated then return nil, "Claim your plot first." end
	accrue(session)
	session.staff = mergeMinutes(updated, totals(session.staff))
	session.saved = math.max(session.saved, revision)
	if assigning and session.folder then
		local model = session.folder:FindFirstChild(selected.name)
		if model then
			for _, person in ipairs(session.staff) do
				if person.name == selected.name then applyPreferences(model, person) break end
			end
		end
	end
	if firing and session.folder then
		local model = session.folder:FindFirstChild(selected.name)
		if model then model:Destroy() end
	end
	return snapshot(player, session)
end

local remote = Instance.new("RemoteFunction")
remote.Name = "BookstoreStaffHiring"
remote.OnServerInvoke = function(player, action, name, value)
	if not ownsPlot(player) then return nil, "Only the plot owner can manage staff." end
	if action ~= "List" and action ~= "Hire" and action ~= "Fire" and action ~= "Pay" and action ~= "Quote" and action ~= "AssignShift" and action ~= "Payroll" then return nil, "Unknown staff action." end
	if busy[player] then return nil, "Please wait for the current request." end
	busy[player] = true
	local ok, data, message = pcall(handle, player, action, name, value)
	busy[player] = nil
	if not ok then
		warn("Staff request failed", data)
		return nil, "Could not update staff. Please try again."
	end
	if action == "List" and data then
		local list = if name == "Hire" then data.candidates else data.staff
		for _, person in ipairs(list) do requestTemplate(person) end
	end
	return data, message
end
remote.Parent = ReplicatedStorage
local function watchPlot(player)
	local function refresh()
		local session = sessions[player]
		local plot = ownedPlot(player)
		if session then
			trackPlot(player, session, plot)
			clearModels(session)
			task.defer(saveProgress, session)
			if not plot then return end
			task.defer(placeStaff, player)
		elseif plot and not busy[player] then
			busy[player] = true
			local ok, result, message = pcall(handle, player, "List")
			busy[player] = nil
			if not ok or not result then
				warn("Could not restore staff", message or result)
				task.delay(10, function()
					if not sessions[player] and ownedPlot(player) == plot then refresh() end
				end)
			end
		end
	end
	player:GetAttributeChangedSignal("ClaimedPlot"):Connect(refresh)
	player:GetAttributeChangedSignal("Land1SpaceProgress"):Connect(function()
		task.defer(placeStaff, player)
	end)
	task.defer(refresh)
end
Players.PlayerAdded:Connect(watchPlot)
for _, player in ipairs(Players:GetPlayers()) do watchPlot(player) end

task.spawn(function()
	while task.wait(60) do
		for _, session in pairs(sessions) do
			accrue(session)
			if not session.saving and session.revision > session.saved then
				task.defer(saveProgress, session)
			end
		end
	end
end)

local function finishStaff(player)
	local session = sessions[player]
	if not session then return end
	trackPlot(player, session, nil)
	clearModels(session)
	saveProgress(session)
	sessions[player] = nil
	busy[player] = nil
end

local resetStaff = Instance.new("BindableFunction")
resetStaff.Name = "ResetSavedStaff"
resetStaff.OnInvoke = function(player)
	while busy[player] do task.wait() end
	local session = sessions[player]
	if session then
		trackPlot(player, session, nil)
		clearModels(session)
		sessions[player] = nil
		while session.saving do task.wait() end
	end
	store = store or DataStoreService:GetDataStore("Land1StaffRoster_v1")
	store:RemoveAsync(tostring(player.UserId))
	return true
end
resetStaff.Parent = ReplicatedStorage

Players.PlayerRemoving:Connect(finishStaff)
game:BindToClose(function()
	local pendingSaves = 0
	for player in pairs(sessions) do
		pendingSaves += 1
		task.defer(function()
			local ok, err = pcall(finishStaff, player)
			if not ok then warn("Could not close staff session", err) end
			pendingSaves -= 1
		end)
	end
	while pendingSaves > 0 do task.wait() end
end)
