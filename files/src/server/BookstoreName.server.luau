local tags = game:GetService("CollectionService")
local filter = game:GetService("TextService")
local names = game:GetService("DataStoreService"):GetDataStore("BookstoreNames_v1")
local edit = Instance.new("RemoteFunction")
edit.Name = "EditBookstoreName"
edit:SetAttribute("Limit", 24)
local boards = {}

local function attach(board)
	if boards[board] then return end
	local plot = board.Parent.Parent
	local state = {plot = plot, generation = 0}
	boards[board] = state
	local function changed()
		state.generation += 1
		local generation = state.generation
		local id = plot:GetAttribute("OwnerUserId")
		plot:SetAttribute("BookstoreName", nil)
		if not id or id == 0 then return end
		task.spawn(function()
			local ok, name = pcall(function() return names:GetAsync(tostring(id)) end)
			if ok and typeof(name) == "string" and generation == state.generation and boards[board] == state then
				plot:SetAttribute("BookstoreName", name)
			end
		end)
	end
	state.connection = plot:GetAttributeChangedSignal("OwnerUserId"):Connect(changed)
	changed()
end
tags:GetInstanceAddedSignal("BookstoreEditBoard"):Connect(attach)
tags:GetInstanceRemovedSignal("BookstoreEditBoard"):Connect(function(board)
	local state = boards[board]
	if state then state.connection:Disconnect() end
	boards[board] = nil
end)
for _, board in ipairs(tags:GetTagged("BookstoreEditBoard")) do attach(board) end

function edit.OnServerInvoke(player, board, text)
	local state = boards[board]
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not state or state.plot:GetAttribute("OwnerUserId") ~= player.UserId or not root
		or (root.Position - board.Position).Magnitude > 16 then return "Stand near your own sign." end
	if typeof(text) ~= "string" or #text > 96 or not utf8.len(text) or utf8.len(text) > edit:GetAttribute("Limit") then
		return "Check the character limit."
	end
	text = text:gsub("%s+", " "):match("^%s*(.-)%s*$")
	if text == "" or text:find("%c") then return "Enter a bookstore name." end
	if state.busy or os.clock() < (state.nextEdit or 0) then return "Please wait a moment." end
	state.busy = true
	state.nextEdit = os.clock() + 2
	local generation = state.generation
	local ok, message = pcall(function()
		local result = filter:FilterStringAsync(text, player.UserId, Enum.TextFilterContext.PublicChat)
		local safe = result:GetNonChatStringForBroadcastAsync()
		if safe:find("#") or not safe:find("%S") then return "Please choose another name." end
		if generation ~= state.generation then return "Plot owner changed." end
		names:SetAsync(tostring(player.UserId), safe)
		if generation == state.generation and boards[board] == state then
			state.generation += 1
			state.plot:SetAttribute("BookstoreName", safe)
		end
		return ""
	end)
	state.busy = false
	return ok and message or "Could not save. Please try again."
end
edit.Parent = game:GetService("ReplicatedStorage")
