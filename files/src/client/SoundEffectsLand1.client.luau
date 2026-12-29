local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local ContentProvider = game:GetService("ContentProvider")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local Debris = game:GetService("Debris")

local soundEvent = ReplicatedStorage:WaitForChild("Land1SoundEffect")
local bookInteractionSoundEvent = ReplicatedStorage:WaitForChild("BookInteractionSound")
local BOOK_THUD_SOUND_ID = "rbxassetid://8418777659"
local bookProductUISoundEvent = SoundService:FindFirstChild("BookProductUISoundRequest")
if not bookProductUISoundEvent or not bookProductUISoundEvent:IsA("BindableEvent") then
	bookProductUISoundEvent = Instance.new("BindableEvent")
	bookProductUISoundEvent.Name = "BookProductUISoundRequest"
	bookProductUISoundEvent.Parent = SoundService
end

local bookThudSound = Instance.new("Sound")
bookThudSound.Name = "BookThudSound"
bookThudSound.SoundId = BOOK_THUD_SOUND_ID
bookThudSound.Volume = 0.35
bookThudSound.Parent = SoundService

local bookThudReady = false
local queuedBookThuds = 0
local function playBookThud()
	if not bookThudReady then
		queuedBookThuds += 1
		return
	end
	bookThudSound:Stop()
	bookThudSound.TimePosition = 0
	bookThudSound:Play()
end

local function markBookThudReady()
	if bookThudReady then
		return
	end
	bookThudReady = true
	while queuedBookThuds > 0 do
		queuedBookThuds -= 1
		playBookThud()
	end
end

bookThudSound.Loaded:Connect(markBookThudReady)
task.spawn(function()
	local ok = pcall(function()
		ContentProvider:PreloadAsync({bookThudSound})
	end)
	if ok and bookThudSound.IsLoaded then
		markBookThudReady()
	end
end)

local SOUND_IDS = {
	DoorOpen = "rbxassetid://6814491848",
	DoorClose = "rbxassetid://6814493519",
	ObjectDeleted = "rbxassetid://9120253941", -- Trash Can Impact 6 (SFX)
	Locked = "rbxassetid://3933383764",
	PlotClaimed = "rbxassetid://12221990",
	PlotUnclaimed = "rbxassetid://12221990",
	DeliveryArrived = "rbxassetid://9125492341", -- Door Chime (SFX)
	DeliveryComplete = "rbxassetid://101396758527961",
	SpaceBreak = "rbxassetid://9125869107",
	SpaceCleanup = "rbxassetid://9114658419",
	Clean = "rbxassetid://9114658419",
}
local BOOK_PRODUCT_UI_SOUND_IDS = {
	AddToCart = BOOK_THUD_SOUND_ID,
	DeleteWhoosh = "rbxassetid://9126229490",
	DeleteImpact = SOUND_IDS.ObjectDeleted,
	Payment = "rbxassetid://101396758527961",
	OrderAccepted = "rbxassetid://135165335432475",
	OrderWarning = "rbxassetid://138090596", -- Same warning as BookPickupWarningSound.
	DeliveryArrived = SOUND_IDS.DeliveryArrived,
	BicycleBell = "rbxassetid://9125390528",
	MiniTruckDoubleHorn = "rbxassetid://124134291878251",
}

task.spawn(function()
	local preloadSounds = {}
	for _, soundId in pairs(BOOK_PRODUCT_UI_SOUND_IDS) do
		local sound = Instance.new("Sound")
		sound.SoundId = soundId
		sound.Parent = SoundService
		table.insert(preloadSounds, sound)
	end
	pcall(function()
		ContentProvider:PreloadAsync(preloadSounds)
	end)
	for _, sound in ipairs(preloadSounds) do
		sound:Destroy()
	end
end)

local OBJECT_PLACED_SOUND_IDS = {
	"rbxassetid://9120885468", -- Wood beam thud/knock
	"rbxassetid://9120906755", -- Wood Impact 13
	"rbxassetid://9120906945", -- Wood Impact 15
}
local DELIVERY_CARTON_THUD_SOUND_ID = "rbxassetid://9120906755"

task.spawn(function()
	local preloadSounds = {}
	for _, soundId in ipairs(OBJECT_PLACED_SOUND_IDS) do
		local sound = Instance.new("Sound")
		sound.SoundId = soundId
		sound.Parent = SoundService
		table.insert(preloadSounds, sound)
	end
	pcall(function()
		ContentProvider:PreloadAsync(preloadSounds)
	end)
	for _, sound in ipairs(preloadSounds) do
		sound:Destroy()
	end
end)

local function makeSound(name, soundId, volume, parent, playbackSpeed)
	local sound = Instance.new("Sound")
	sound.Name = name
	sound.SoundId = soundId
	sound.Volume = volume
	sound.PlaybackSpeed = playbackSpeed or 1
	sound.Parent = parent
	sound.Ended:Connect(function()
		sound:Destroy()
	end)
	sound:Play()
	task.delay(8, function()
		if sound.Parent then
			sound:Destroy()
		end
	end)
	return sound
end

bookProductUISoundEvent.Event:Connect(function(effectName)
	if effectName == "AddToCart" then
		makeSound("BookProductAddToCartSound", BOOK_PRODUCT_UI_SOUND_IDS.AddToCart, 0.32, SoundService)
	elseif effectName == "Delete" then
		makeSound("BookProductDeleteThrowSound", BOOK_PRODUCT_UI_SOUND_IDS.DeleteWhoosh, 0.4, SoundService, 1.05)
		task.delay(0.22, function()
			makeSound("BookProductDeleteBinImpactSound", BOOK_PRODUCT_UI_SOUND_IDS.DeleteImpact, 0.55, SoundService, 1.05)
		end)
	elseif effectName == "OrderAccepted" then
		local sound = makeSound("BookOrderSuccess", BOOK_PRODUCT_UI_SOUND_IDS.OrderAccepted, 0.45, SoundService)
		task.delay(0.6, function()
			if sound.Parent and not sound.IsLoaded then
				sound:Destroy()
				makeSound("BookOrderSuccessFallback", SOUND_IDS.PlotClaimed, 0.42, SoundService, 1.25)
			end
		end)
	elseif effectName == "Payment" then
		makeSound("BookProductPaymentSound", BOOK_PRODUCT_UI_SOUND_IDS.Payment, 0.42, SoundService)
	elseif effectName == "Refund" then
		-- Descending minor triad, with a slower final coin ring.
		for index, speed in ipairs({1, 0.794, 0.667}) do
			task.delay((index - 1) * 0.21, function()
				makeSound("RefundCoin", BOOK_PRODUCT_UI_SOUND_IDS.Payment, 0.32, SoundService, speed)
			end)
		end
	elseif effectName == "OrderWarning" then
		makeSound("BookProductOrderWarningSound", BOOK_PRODUCT_UI_SOUND_IDS.OrderWarning, 0.23, SoundService)
	end
end)

local function playDoorSound(effectName, doorModel)
	if typeof(doorModel) ~= "Instance" or not doorModel:IsA("Model") or not doorModel:IsDescendantOf(Workspace) then
		return
	end
	local soundParent = doorModel:FindFirstChild("GateHingePivot", true)
		or doorModel:FindFirstChild("SideGateHingePivot", true)
		or doorModel.PrimaryPart
		or doorModel:FindFirstChildWhichIsA("BasePart", true)
	if not soundParent then
		return
	end

	local volume = effectName == "Locked" and 0.6 or 0.55
	local sound = makeSound("Land1" .. effectName .. "Sound", SOUND_IDS[effectName], volume, soundParent)
	sound.RollOffMinDistance = 5
	sound.RollOffMaxDistance = 36
end

local function playObjectPlacedSound(objectModel)
	if typeof(objectModel) ~= "Instance" or not objectModel:IsA("Model") or not objectModel:IsDescendantOf(Workspace) then
		return
	end
	local soundParent = objectModel:FindFirstChildWhichIsA("BasePart", true)
	if not soundParent then
		return
	end
	local soundId = OBJECT_PLACED_SOUND_IDS[math.random(1, #OBJECT_PLACED_SOUND_IDS)]
	local playbackSpeed = 0.9 + math.random() * 0.16
	local sound = makeSound("ObjectPlacedSound", soundId, 0.55, soundParent, playbackSpeed)
	sound.RollOffMinDistance = 5
	sound.RollOffMaxDistance = 38
end

local function playDeliveryCartonThud(position)
	if typeof(position) ~= "Vector3" then
		return
	end
	local soundParent = Instance.new("Part")
	soundParent.Name = "BookDeliveryCartonSoundAnchor"
	soundParent.Anchored = true
	soundParent.CanCollide = false
	soundParent.CanTouch = false
	soundParent.CanQuery = false
	soundParent.Transparency = 1
	soundParent.Size = Vector3.new(0.1, 0.1, 0.1)
	soundParent.Position = position
	soundParent.Parent = Workspace
	Debris:AddItem(soundParent, 10)
	local sound = makeSound("BookDeliveryCartonThudSound", DELIVERY_CARTON_THUD_SOUND_ID, 0.55, soundParent)
	sound.RollOffMinDistance = 5
	sound.RollOffMaxDistance = 38
end

local function playObjectDeletedSound(position)
	if typeof(position) ~= "Vector3" then
		return
	end
	local soundAnchor = Instance.new("Part")
	soundAnchor.Name = "ObjectDeletedSoundAnchor"
	soundAnchor.Anchored = true
	soundAnchor.CanCollide = false
	soundAnchor.CanTouch = false
	soundAnchor.CanQuery = false
	soundAnchor.Transparency = 1
	soundAnchor.Size = Vector3.new(0.1, 0.1, 0.1)
	soundAnchor.Position = position
	soundAnchor.Parent = Workspace
	Debris:AddItem(soundAnchor, 15)

	task.spawn(function()
		local function playLoadedSound(soundId, volume, playbackSpeed)
			local sound = Instance.new("Sound")
			sound.Name = "TrashThrowSound"
			sound.SoundId = soundId
			sound.Volume = volume
			sound.PlaybackSpeed = playbackSpeed
			sound.RollOffMinDistance = 8
			sound.RollOffMaxDistance = 72
			sound.Parent = soundAnchor

			local loaded = false
			local ok = pcall(function()
				ContentProvider:PreloadAsync({sound})
			end)
			if ok and sound.IsLoaded then
				loaded = true
			else
				local loadConnection = sound.Loaded:Connect(function()
					loaded = true
				end)
				local deadline = os.clock() + 5
				while not loaded and not sound.IsLoaded and sound.Parent and os.clock() < deadline do
					task.wait(0.1)
				end
				loaded = loaded or sound.IsLoaded
				loadConnection:Disconnect()
			end

			if loaded and sound.Parent then
				sound.Ended:Connect(function()
					sound:Destroy()
				end)
				sound:Play()
				return true
			end
			sound:Destroy()
			return false
		end

		-- A short toss whoosh followed by a hollow bin impact sells the throw.
		playLoadedSound("rbxassetid://9126229490", 0.45, 1.05)
		task.wait(0.22)
		if not playLoadedSound(SOUND_IDS.ObjectDeleted, 0.8, 1.05) then
			playLoadedSound("rbxassetid://9113708113", 0.75, 1.05) -- Can Lid Drop 16 (SFX)
		end
	end)
end

local function playSpaceBreak(spaces)
	if typeof(spaces) == "Instance" then
		spaces = {spaces}
	end
	if typeof(spaces) ~= "table" then
		return
	end

	local parts = {}
	local soundParent
	for _, space in ipairs(spaces) do
		if typeof(space) == "Instance" and space:IsA("Model") and space:IsDescendantOf(Workspace) then
			for _, descendant in ipairs(space:GetDescendants()) do
				if descendant:IsA("BasePart") then
					table.insert(parts, descendant)
					soundParent = soundParent or descendant
				end
			end
		end
	end
	if not soundParent then
		return
	end

	local breakSound = makeSound("Land1SpaceBreakSound", SOUND_IDS.SpaceBreak, 0.4, soundParent)
	breakSound.RollOffMinDistance = 6
	breakSound.RollOffMaxDistance = 42
	task.delay(0.45, function()
		if soundParent:IsDescendantOf(Workspace) then
			local cleanupSound = makeSound("Land1SpaceCleanupSound", SOUND_IDS.SpaceCleanup, 0.42, soundParent, 0.9)
			cleanupSound.RollOffMinDistance = 6
			cleanupSound.RollOffMaxDistance = 36
		end
	end)

	for _, part in ipairs(parts) do
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		local offset = Vector3.new(math.random(-18, 18) / 10, -math.random(10, 28) / 10, math.random(-18, 18) / 10)
		local rotation = CFrame.Angles(math.rad(math.random(-35, 35)), math.rad(math.random(-45, 45)), math.rad(math.random(-35, 35)))
		local tween = TweenService:Create(
			part,
			TweenInfo.new(0.72 + math.random() * 0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{CFrame = part.CFrame * CFrame.new(offset) * rotation, Transparency = 1}
		)
		task.delay(math.random() * 0.16, function()
			if part.Parent then
				tween:Play()
			end
		end)
	end
end

local function playCleanEffect(item)
	if typeof(item) ~= "Instance" or not item:IsDescendantOf(Workspace) then
		return
	end
	local part = item:IsA("BasePart") and item or item:FindFirstChildWhichIsA("BasePart", true)
	if not part then
		return
	end

	local attachment = Instance.new("Attachment")
	attachment.Name = "CleanDustAttachment"
	attachment.Parent = part
	local dust = Instance.new("ParticleEmitter")
	dust.Name = "CleanDust"
	dust.Texture = "rbxasset://textures/particles/smoke_main.dds"
	dust.Color = ColorSequence.new(Color3.fromRGB(174, 157, 132), Color3.fromRGB(220, 211, 194))
	dust.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.9),
		NumberSequenceKeypoint.new(1, 2.5),
	})
	dust.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.18),
		NumberSequenceKeypoint.new(1, 1),
	})
	dust.Lifetime = NumberRange.new(0.55, 1)
	dust.Speed = NumberRange.new(1.5, 3.5)
	dust.Drag = 3
	dust.SpreadAngle = Vector2.new(180, 180)
	dust.RotSpeed = NumberRange.new(-70, 70)
	dust.Rate = 0
	dust.Parent = attachment
	dust:Emit(24)
	Debris:AddItem(attachment, 1.5)

	local sound = makeSound("Land1CleanSound", SOUND_IDS.Clean, 0.5, part, 1.05)
	sound.RollOffMinDistance = 5
	sound.RollOffMaxDistance = 38
end

soundEvent.OnClientEvent:Connect(function(effectName, data)
	if effectName == "DeliveryBookDrop" then
		playDeliveryCartonThud(data)
		return
	end
	if effectName == "ObjectPlaced" then
		playObjectPlacedSound(data)
		return
	end
	if effectName == "ObjectDeleted" then
		playObjectDeletedSound(data)
		return
	end
	if effectName == "SpaceBreak" then
		playSpaceBreak(data)
		return
	end
	if effectName == "Clean" then
		playCleanEffect(data)
		return
	end
	if effectName == "DeliveryDeparting" then
		if data == "Japanese Bike" then
			makeSound("BicycleBell", BOOK_PRODUCT_UI_SOUND_IDS.BicycleBell, 0.6, SoundService)
		else
			makeSound("DeliveryDoubleHorn", BOOK_PRODUCT_UI_SOUND_IDS.MiniTruckDoubleHorn, 0.5, SoundService)
		end
		return
	end
	local soundId = SOUND_IDS[effectName]
	if not soundId then
		return
	end
	if effectName == "PlotClaimed" then
		makeSound("PlotClaimSuccessSound", soundId, 0.65, SoundService)
	elseif effectName == "PlotUnclaimed" then
		makeSound("PlotUnclaimSound", soundId, 0.45, SoundService, 0.8)
	elseif effectName == "DeliveryArrived" then
		if data == "Japanese Bike" then
			makeSound("BicycleBell", BOOK_PRODUCT_UI_SOUND_IDS.BicycleBell, 0.6, SoundService)
		elseif data == "Mini Truck" then
			-- The clip already contains two short beeps.
			makeSound("MiniTruckDoubleHorn", BOOK_PRODUCT_UI_SOUND_IDS.MiniTruckDoubleHorn, 0.5, SoundService)
		else
			makeSound("BookDeliveryDoorbell", soundId, 0.65, SoundService)
		end
	elseif effectName == "DeliveryComplete" then
		makeSound("BookDeliveryCompleteSound", BOOK_PRODUCT_UI_SOUND_IDS.Payment, 0.45, SoundService)
	else
		playDoorSound(effectName, data)
	end
end)

bookInteractionSoundEvent.OnClientEvent:Connect(function()
	playBookThud()
end)
