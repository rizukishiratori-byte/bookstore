-- Set a unique developer product ID for each paid type when available.
local types = {
	Magazines = {Yen = 0},
	Newspapers = {Yen = 0},
	["Children's Books & Picture Books"] = {Yen = 5000, ProductId = 0},
	["Illustrated Encyclopedias"] = {Yen = 10000, ProductId = 0},
	["Study Guides & Textbooks"] = {Yen = 15000, ProductId = 0},
	["Pocket Paperbacks"] = {Yen = 20000, ProductId = 0},
	Manga = {Yen = 30000, ProductId = 0},
	["Novels / Fiction"] = {Yen = 40000, ProductId = 0},
	["Light Novels"] = {Yen = 50000, ProductId = 0},
	["Historical Fiction"] = {Yen = 60000, ProductId = 0},
	["Classical Literature"] = {Yen = 70000, ProductId = 0},
	["Practical / How-To Books"] = {Yen = 90000, ProductId = 0},
	["Business & Self-Help"] = {Yen = 110000, ProductId = 0},
	["History & Humanities"] = {Yen = 130000, ProductId = 0},
	["Science & Technology"] = {Yen = 140000, ProductId = 0},
	["Art & Photography"] = {Yen = 150000, ProductId = 0},
}

local byId = {}
for name, entry in pairs(types) do
	entry.Attribute = "BookType_" .. name:gsub("%W", "")
	if entry.ProductId and entry.ProductId > 0 then
		assert(not byId[entry.ProductId], "Duplicate book type product ID")
		byId[entry.ProductId] = name
	end
end
-- Share the purchase ledger and receipt routing without adding vehicles to book menus.
local unlocks = table.clone(types)
for _, service in ipairs(require(script.Parent:WaitForChild("DeliveryServices"))) do
	if service.key then
		unlocks[service.key] = service
		if service.ProductId > 0 then
			assert(not byId[service.ProductId], "Duplicate vehicle product ID")
			byId[service.ProductId] = service.key
		end
	end
end
return {Types = types, Unlocks = unlocks, ById = byId}
