-- Draw once per client. Physical copies inherit the tag, not hundreds of replicated GUI objects.
local tags = game:GetService("CollectionService")
local BookPrint = require(game:GetService("ReplicatedStorage"):WaitForChild("BookPrint"))
local tag = "AdventureBookCover"
local rgb = Color3.fromHex
local plum, violet, lilac = rgb("68207D"), rgb("9446B3"), rgb("CE99E5")
local ink, brown, honey = rgb("432037"), rgb("73351E"), rgb("C97731")
local white, ivory, peach = rgb("FFFCFC"), rgb("FFF2D5"), rgb("FFD2AD")
local gold, sun, orange = rgb("FFB92D"), rgb("FFF17B"), rgb("DF7024")
local rose, blue = rgb("FF9587"), rgb("9088E4")

local function draw(face, source)
	local journey = source == "MyAdventureJourney"
	local forest = source == "StrawberryForest"
	local animals = source == "AnimalEncyclopedia"
	local sea = source == "SeaCreaturesEncyclopedia"
	local plants = source == "PlantEncyclopedia"
	local guide = source == "StudyGuide"
	local workbook = source == "ICanDoItWorkBook"
	local ready = source == "ReadyToLearn"
	local study = guide or workbook or ready
	local spring, library, night = source == "CatStory", source == "LittleLibrary", source == "LibraryOfStars"
	local paperback = spring or library or night
	local pink, berry, leaf = rgb("E62779"), rgb("ED244B"), rgb("377A32")
	local plum = if forest then rgb("CB145A") else plum
	local violet = if forest then rgb("FB5888") else violet
	local back = face == Enum.NormalId.Back
	local gui = Instance.new("SurfaceGui")
	gui.Name = source .. face.Name .. "Cover"
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 100
	gui.LightInfluence = 1
	gui.MaxDistance = 55
	gui.Active = false
	local page = Instance.new("Frame")
	page.Name = source .. "Art"
	page.Size = UDim2.fromScale(1, 1)
	page.BackgroundColor3 = Color3.fromRGB(232, 228, 221)
	page.BorderSizePixel = 0
	page.ClipsDescendants = true
	page.Parent = gui
	local sky = Instance.new("UIGradient")
	sky.Rotation = if back then 86 else 60
	sky.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, rgb("ABA1F3")),
		ColorSequenceKeypoint.new(0.24, rgb("B5AEFA")),
		ColorSequenceKeypoint.new(0.47, rgb("FFE6E7")),
		ColorSequenceKeypoint.new(0.7, if back then ivory else rgb("9AA8F8")),
		ColorSequenceKeypoint.new(1, rgb("FFDCAB")),
	})
	if journey or forest or animals or plants or sea or study then
		sky.Rotation = 90
		sky.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, rgb("65BFFF")),
			ColorSequenceKeypoint.new(0.29, rgb("91D4FF")),
			ColorSequenceKeypoint.new(0.46, white),
			ColorSequenceKeypoint.new(0.7, rgb("B8E2FF")),
			ColorSequenceKeypoint.new(1, ivory),
		})
	end
	sky.Parent = page

	-- Match the periodicals' 200 x 300 layout on a 100 x 150 pixel face.
	local function layout(x, y)
		return UDim2.fromScale(x / 200, y / 300)
	end
	local pixelScale = gui.PixelsPerStud / 200
	local layer = 1
	local function shape(name, x, y, w, h, color, angle, radius, outline, weight)
		local part = Instance.new("Frame")
		layer += 1
		part.ZIndex = layer
		part.Name = name
		part.Position = layout(x, y)
		part.Size = layout(math.max(w, 1 / pixelScale), math.max(h, 1 / pixelScale))
		part.Rotation = angle or 0
		part.BackgroundColor3 = color
		part.BorderSizePixel = 0
		if radius then
			local corner = Instance.new("UICorner")
			corner.CornerRadius = UDim.new(math.min(radius / math.min(w, h), 0.5), 0)
			corner.Parent = part
		end
		if outline then
			local stroke = Instance.new("UIStroke")
			stroke.Color = outline
			stroke.Thickness = (weight or 0.85) * pixelScale
			stroke.Parent = part
		end
		part.Parent = page
		return part
	end
	local function oval(name, x, y, w, h, color, angle, edge)
		return shape(name, x, y, w, h, color, angle, math.min(w, h) / 2, edge)
	end
	local function text(value, x, y, w, h, color, edge, weight, angle)
		local t = Instance.new("TextLabel")
		layer += 1
		t.Name = value
		t.ZIndex = layer
		t.Position = layout(x, y)
		t.Size = layout(w, h)
		t.Rotation = angle or 0
		t.BackgroundTransparency = 1
		t.Text = value
		t.Font = Enum.Font.GothamBold
		t.TextScaled = true
		t.TextColor3 = color
		if edge then
			local stroke = Instance.new("UIStroke")
			stroke.Color = edge
			stroke.Thickness = (weight or 0.6) * pixelScale
			stroke.Parent = t
		end
		t.Parent = page
		return t
	end
	local function star(x, y, size, angle)
		text("★", x, y, size, size, sun, gold, math.max(0.4, size / 20), angle)
	end
	local function tower(x, y, w, h)
		shape("Turret", x, y, w, h, ivory, 0, 1, violet)
		text("▲", x - w * 0.3, y - w * 1.48, w * 1.6, w * 1.85, violet, plum, 0.5)
		oval("Window", x + w * 0.32, y + 2, w * 0.36, w * 0.62, plum)
		shape("Pennant", x + w / 2, y - w * 1.5, w * 0.65, 1.3, plum)
	end
	local function castle(x, y)
		shape("Keep", x, y, 30, 12, rgb("E4B3E8"), 0, 2, violet)
		tower(x + 10, y - 15, 9, 23)
		tower(x, y - 4, 7, 16)
		tower(x + 23, y - 6, 7, 18)
		oval("Gate", x + 11, y + 4, 7, 10, plum)
	end
	local function countryside()
		for i = 0, 4 do
			local x = if i % 2 == 0 then -21 else 161
			local y = 63 + i * 32
			oval("Cloud", x, y, 51, 26, white)
			oval("Cloud", x + 17, y + 13, 44, 18, white)
		end
		for i = 0, 2 do
			text("▲", i * 85 - 40, 198 + (i % 2) * 9, 138, 57, rgb("59A5E4"))
			text("▲", i * 85 - 21, 202 + (i % 2) * 9, 100, 51, rgb("88C2EF"))
		end
		shape("Lake", 0, 245, 200, 55, rgb("69C3F9"))
		for i = 0, 7 do
			oval("Ripple", 53 + (i * 29 % 72), 248 + i * 4, 12 + i, 1, white)
		end
		for i = 0, 14 do
			local x = i * 14
			oval("Trees", x - 9, 237 - math.abs(x - 100) * 0.18, 25, 20,
				if i % 2 == 0 then rgb("398C66") else rgb("60AC57"))
		end
		oval("Riverbank", 109, 240, 131, 27, rgb("76B448"), -15)
		oval("Meadow", -49, 259, 209, 65, rgb("B1D947"), 17)
	end
	local function daisies()
		for _, p in ipairs({{10,253,21},{39,272,12},{65,270,14},{83,280,11},{170,242,14},{187,232,11}}) do
			local x, y, s = p[1], p[2], p[3]
			shape("Stem", x + s / 2, y + s / 2, 1, s, rgb("418239"), 8)
			text("✿", x, y, s, s, white)
			oval("Pollen", x + s * 0.36, y + s * 0.36, s * 0.28, s * 0.28, gold)
		end
		shape("Ribbon", 71, 285, 153, 48, violet, -17, 2, white, 2)
		shape("Trim", 81, 291, 135, 3, white, -17)
	end
	local function strawberry(x, y, size, angle)
		oval("Strawberry", x, y, size, size * 1.1, berry, angle, rgb("A42C31"))
		for _, p in ipairs({{0.18,0.35},{0.48,0.49},{0.76,0.36},{0.32,0.72},{0.62,0.8}}) do
			oval("Seed", x + size * p[1], y + size * p[2], 1, 2, gold, angle)
		end
		for _, side in ipairs({-1,1}) do
			oval("Leaf", x + size * (0.2 + side * 0.21), y - 1, size * 0.6, size * 0.22, leaf, side * 28)
		end
		oval("Stem", x + size * 0.45, y - 4, 2, 6, leaf, 25)
	end
	local function bow(x, y)
		oval("BowLeft", x - 10, y - 4, 11, 10, berry, 22, brown)
		oval("BowRight", x, y - 5, 11, 10, berry, -25, brown)
		oval("Knot", x - 2, y - 2, 5, 6, rgb("FF7785"), 0, brown)
	end
	if journey or forest or animals or plants then countryside() end
	if animals or plants or sea or study or paperback then
		local skyBlue = rgb("548DD3")
		local green, tangerine, cocoa = rgb("20863D"), rgb("FF8611"), rgb("523126")
		local fur, sand, grass = rgb("ED9943"), rgb("FFDB91"), rgb("8CC944")
		local function paw(x,y,color)
			oval("Pad",x+2,y+4,8,6,color)
			for i=0,3 do oval("Toe",x+i*3,y+math.abs(i-1.5)*1.6,2.5,3,color) end
		end
		local function sticker(value,x,y,w,h,fill,edge,angle)
			text(value,x,y,w,h,white,white,5,angle)
			text(value,x,y,w,h,fill,edge,1.45,angle)
		end
		local function explorerEyes(x,y)
			oval("Brow",x-2,y-5,12,2,cocoa,-11)
			oval("Sclera",x-2,y-1,15,17,white,-16)
			oval("Iris",x,y,11,15,ink,-16)
			oval("Amber",x+3,y+7,8,7,honey,-16)
			oval("Pupil",x+3,y+2,6,10,cocoa,-16)
			oval("Lashes",x-3,y-1,14,2,ink,-18)
			oval("Catchlight",x+2,y+1,4,5,white)
			oval("Sparkle",x+8,y+10,2,2,white)
			oval("Blush",x-2,y+16,11,4,rose).BackgroundTransparency=.45
		end
		local function smile(x,y)
			oval("Smile",x,y,14,13,berry,-14,brown)
			oval("Teeth",x+1,y+1,11,3,white,-14)
			oval("Tongue",x+3,y+7,10,6,rose,-14)
		end
		local function seriesBook(x,y)
			for _, side in ipairs({-1,1}) do
				local left = x+side*4
				shape("Binding",left,y,8,10,ivory,-side*9,1,brown)
				for i=1,3 do shape("Line",left+1,y+i*2,6,.8,honey,-side*9) end
			end
		end
		local function woodSign(x,y,w,h,rows)
			shape("Wood",x,y,w,h,sand,-2,4,brown,1.5)
			for i=1,rows do
				local top = y+(i-1)*h/rows
				shape("Grain",x+4,top+3,w-8,1,ivory,-2).BackgroundTransparency=.4
				if i>1 then shape("Seam",x+1,top,w-2,1,honey,-2) end
			end
		end
		local function animal(kind, x, y, s, coat)
			local panda = kind == "Panda"
			local rabbit = kind == "Rabbit"
			local ears = if panda then ink else coat
			local function dot(name, a, b, w, h, c, angle, border)
				oval(name, x + s*a, y + s*b, s*w, s*h, c, angle, border)
			end
			local puppy = kind == "Puppy"
			local rust = kind == "RedPanda"
			dot(kind.."Body", .13,.58,.76,.75,if panda or rust then ink else coat,0,cocoa)
			dot("Chest",.29,.65,.44,.61,if rust then cocoa else ivory)
			for _, side in ipairs({-1,1}) do
				local e = .5 + side*.31
				local h = if rabbit then .72 else .34
				if puppy or rust then
					text("▲",x+(e-.2)*s,y-.26*s,.4*s,.51*s,ears,cocoa,1,side*21)
					text("▲",x+(e-.12)*s,y-.14*s,.24*s,.29*s,if rust then ivory else rose,nil,nil,side*21)
				else
					dot("Ear",e-.14,.18-h,.28,h,ears,side*22,cocoa)
					if not panda then dot("InnerEar",e-.07,.24-h,.14,h*.65,rose,side*22) end
				end
				if panda then dot("Arm",e-.14,.68,.26,.47,ink,side*35) end
				dot("Paw",e-.13,1.04,.26,.26,if panda then ink else ivory,0,cocoa)
			end
			dot(kind,0,0,1,.84,coat,0,cocoa)
			if puppy or rust then dot("Blaze",.39,0,.22,.64,ivory,-8) end
			dot("Muzzle",.08,.39,.84,.43,ivory)
			for _, side in ipairs({-1,1}) do
				local e = .5 + side*.22
				if rust or puppy then dot("Brow",e-.07,.14,.14,.08,ivory,side*15) end
				if panda then dot("Patch",e-.13,.19,.26,.31,ink,-side*30) end
				dot("Eye",e-.06,.27,.12,.16,if panda then brown else ink)
				dot("Iris",e-.035,.37,.075,.05,honey)
				dot("Glint",e-.04,.28,.045,.05,white)
			end
			if puppy then
				dot("Mouth",.4,.56,.23,.21,berry,-8,cocoa)
				dot("Tongue",.43,.66,.17,.11,rose)
			end
			dot("Nose",.43,.44,.14,.09,ink)
			text("ω",x+s*.33,y+s*.46,s*.34,s*.21,cocoa)
		end
		local function barcode()
			shape("Barcode",131,5,63,30,white,0,3)
			for i = 0, 13 do
				shape("Bar",134+i*4,8,if i%3 == 0 then 2.8 else 2,18,ink)
			end
			text("9 772941 002945",132,26,61,7,ink)
		end
		if paperback then
			local navy, moss, sakura = rgb("24275B"), rgb("59613C"), rgb("FFACCE")
			local accent = if night then navy elseif library then moss else rgb("903887")
			local paper = if night then lilac elseif library then ivory else sakura
			local lettering = if night then ivory else cocoa
			local edge = if night then navy else ivory
			local wood = if night then rgb("59446E") else rgb("B67B58")
			sky.Rotation = 90
			sky.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0,if night then rgb("181948") elseif library and back then ivory else rgb("93C7FF")),
				ColorSequenceKeypoint.new(.55,if night then rgb("5051B3") elseif library then ivory else rgb("FFE3F0")),
				ColorSequenceKeypoint.new(1,if night then sakura else sand),
			})
			local function flowers(x,y,count)
				for i=1,count do
					local a,b=x+(i*19)%43,y+(i*11)%39
					oval("Leaf",a-6,b+5,17,7,if night then navy else moss,i*37)
					text("✿",a,b,15,15,paper,if night then violet else rose,.55,i*28)
					oval("Heart",a+6,b+6,3,3,gold)
				end
			end
			local function stack(x,y)
				for i=0,2 do
					shape("Binding",x+i*2,y+i*12,64,13,if i==1 then wood else accent,2,2,ink)
					shape("Pages",x+2+i*2,y+3+i*12,56,8,ivory,2,1)
					shape("Line",x+4+i*2,y+7+i*12,52,1,peach,2)
				end
			end
			local function cat(x,y,sitting)
				local coat = if night then rgb("A27D89") else fur
				if sitting then
					local c = if spring then coat else ink
					oval("Haunch",x+4,y+18,36,37,c,-22,cocoa)
					for _,d in ipairs({0,19}) do text("▲",x+d,y-6,13,18,c,cocoa,1,if d==0 then -23 else 23) end
					oval("Head",x,y,32,28,c,0,cocoa)
					if spring then oval("Bib",x+4,y+20,14,33,ivory,-12) end
					oval("Tail",x+10,y+48,34,8,c,-6,cocoa)
					return
				end
				oval("CurledCat",x,y+4,58,32,coat,0,cocoa)
				oval("Chest",x+4,y+11,44,24,ivory)
				local h = if night then x+20 else x+2
				for _,d in ipairs({0,24}) do
					text("▲",h+d,y-6,14,19,coat,cocoa,1,if d==0 then -26 else 26)
					text("▲",h+3+d,y,8,10,rose)
				end
				oval("Head",h,y,38,28,ivory,0,cocoa)
				oval("Calico",h+14,y,23,12,coat,22)
				for _,d in ipairs({7,24}) do
					oval("ClosedEye",h+d,y+14,7,2,ink,10)
					oval("Paw",h+d-3,y+28,13,8,ivory,0,brown)
				end
				text("ω",h+14,y+15,10,8,cocoa)
				oval("Nose",h+18,y+16,3,2,rose)
			end
			local function town(y)
				oval("Hill",-21,y+5,248,68,if night then navy else rgb("9296B2"))
				for i=0,6 do
					local x,t=i*30-4,y+10+(i*17)%19
					shape("House",x,t,29,25,if night then wood else rgb("CA9DAB"))
					text("▲",x-5,t-16,39,21,if night then navy else rgb("916998"))
					for d=1,2 do shape("Window",x+d*10-4,t+6,5,8,sun) end
				end
			end
			if night then
				for i=1,39 do
					oval("Stardust",(i*73)%198,(i*31)%229,1+i%2,1+i%2,ivory)
				end
				local mx = if back then 14 else 119
				oval("Moon",mx,12,51,51,ivory,0,sun)
				if back then oval("Crescent",mx+11,5,45,45,navy) end
				for _,x in ipairs({13,53,178}) do
					local y = if back then (x*7)%80 else 108+x%60
					shape("String",x,0,.6,y,lilac)
					star(x-7,y-6,14,8)
				end
			elseif spring then
				oval("Bough",-5,0,16,160,brown,18)
				oval("Branch",26,-8,9,102,brown,52)
				flowers(0,11,12)
				flowers(13,39,7)
				for i=1,13 do oval("Petal",i*15,35+i*37%166,4,8,sakura,i*49) end
			end
			if back then
				town(212)
				if not spring then
					text("▲",166,177,22,39,accent)
					shape("Steeple",171,211,12,35,wood)
					shape("Light",175,215,4,10,sun)
				end
				shape("Wall",0,263,200,37,wood)
				if night then stack(134,258) end
				cat(130,if night then 203 else 208,true)
				flowers(-5,232,10)
				flowers(169,230,6)
				if library then
					flowers(-13,33,6)
					for i,color in ipairs({skyBlue,berry}) do
						shape("MiniBook",167,68+(i-1)*74,25,32,color,24,3,cocoa)
						shape("Bookplate",174,75+(i-1)*74,13,4,ivory,24)
					end
				end
				barcode()
				if not night then
					text("ポケット文庫",7,10,64,17,accent,ivory,2,-6)
					oval("Rule",11,29,51,2,accent,-8)
				end
				local opening = if spring then "ふとした出会いが、\nきっと 特別な物語に変わる──"
					elseif library then "この小さな図書館には、\nたくさんの物語がある──"
					else "この図書館には、\nふしぎな本がある──"
				local body = if spring then "これは、猫と少女がつむぐ\nやさしくて、ちょっぴり不思議な\n日常の物語。\n\nページをめくるたび、\nきっと また、あしたが待っている。"
					elseif library then "本を開けば、きっと見つかる。\n知らなかった世界、\n忘れていた気持ち、\nそして、もう一つの自分。\n\nさあ、ページをめくって。\nはじまりは、いつもここから──"
					else "ページをめくるたび、\nきっと、見つかる。\n知らなかった世界、\nそして、もうひとりの自分。\n\nさあ、本の旅に出かけよう。"
				text(opening,30,69,140,32,lettering,edge,1.4)
				for _,x in ipairs({39,114}) do oval("Rule",x,108,47,1.5,if spring then pink else sand) end
				if spring then paw(94,102,pink) elseif night then star(93,101,14,0) else seriesBook(96,103) end
				text(body,31,118,138,79,lettering,edge,1)
				shape("Hem",0,279,200,24,if night then violet else accent,if spring then -9 else 0,nil,ivory,2)
				if library then
					for i=0,12 do shape("Check",i*16,280,8,20,white).BackgroundTransparency=.82 end
					shape("Stripe",0,288,200,8,white).BackgroundTransparency=.82
				end
				if not spring then seriesBook(96,284) end
				return gui
			end
			if spring then
				town(153)
				shape("Fence",89,211,125,18,wood,14,1,ivory)
				oval("Grass",-22,216,240,115,rgb("A6BC58"))
			else
				oval("Arch",44,0,156,197,if night then navy else ivory,0,wood).BackgroundTransparency=.8
				shape("Mullion",158,0,4,216,wood)
				shape("Crossbar",43,184,157,4,wood)
				shape("Shelf",0,0,42,300,wood)
				for row=0,5 do
					for col=0,4 do
						local color = ({accent,paper,wood,if night then violet else skyBlue,lilac})[(row+col)%5+1]
						shape("Book",col*7,12+row*44+col%3*3,7,35-col%3*3,color,0,1,ink)
					end
					shape("Board",0,47+row*44,42,5,wood,0,nil,ink)
				end
				if night then
					oval("Glow",6,69,45,53,gold).BackgroundTransparency=.68
					shape("Lamp",17,78,22,30,sun,0,4,ink,2)
					text("▲",10,61,36,22,navy,ink,1)
					oval("Light",21,84,13,16,white)
					shape("Frame",27,78,2,31,brown)
					oval("Base",14,105,28,7,navy,0,ink)
				else
					flowers(-9,12,9)
					flowers(163,135,7)
					stack(156,195)
				end
			end
			shape("Series",5,6,91,19,if library then ivory else accent,0,9,paper,1.6)
			text("ポケット文庫",10,8,63,14,if library then cocoa else white)
			seriesBook(79,10)
			shape("Issue",156,4,43,18,accent,0,7,paper)
			text(if spring then "No.001" elseif library then "No.002" else "No.003",158,6,39,14,white)
			if spring then
				text("ねこと、",75,27,110,34,cocoa,white,3)
				text("はじまる",99,60,83,23,cocoa,white,2)
				text("物語",110,82,81,36,pink,white,3)
				paw(88,92,rose)
				oval("Rule",112,120,76,2,pink,-5)
			else
				if library then seriesBook(108,29) end
				text(if night then "星空の" else "小さな",74,38,101,33,lettering,edge,3)
				text("図書館",68,70,120,39,if night then sakura else cocoa,edge,3)
				text(if night then "～本と、きみと、夜の魔法～" else "～本がつなぐ、やさしい世界～",89,111,108,13,lettering,edge,1)
				star(55,65,13,8)
			end
			local hair = if night then ink else cocoa
			local dy = if spring then -14 else 0
			local function reader()
				for i=0,4 do oval("Curl",13+i*15,152+dy,31,68,hair,44-i*20,ink) end
				oval("Hair",23,123+dy,92,86,hair,-12,ink)
				oval("Skirt",9,228,111,59,ink,-9)
				oval("Blouse",32,191+dy,62,68,if night then ink else ivory,23,cocoa)
				oval("Neck",61,183+dy,20,35,peach,0,brown)
				oval("Face",54,142+dy,59,55,peach,if library then 14 else -18,brown)
				oval("Ear",49,179+dy,14,11,peach,0,brown)
				for i=0,4 do
					oval("Fringe",39+i*13,129+dy,19,if library then 43 else 37-i*4,hair,42-i*17)
					oval("Shine",48+i*12,138+dy,3,6,rgb("98665C"),30-i*12)
				end
				if library then
					for _,x in ipairs({73,98}) do oval("Lash",x,174,11,2,ink,12) end
					oval("CatPin",34,145,16,11,ivory,0,ink)
					for _,x in ipairs({34,44}) do
						text("▲",x,141,6,8,ivory)
						oval("Eye",x+2,149,2,2,ink)
					end
				else
					explorerEyes(75,160+dy)
					explorerEyes(98,151+dy)
					text(if night then "★" else "✿",35,146+dy,17,17,if night then sun else sakura,ink,1)
				end
				text("◡",if library then 84 else 95,if library then 183 else 174+dy,10,8,brown)
				oval("Collar",43,201+dy,41,10,ink,26)
				bow(78,216+dy)
				if not library then
					oval("Sleeve",36,208+dy,32,39,if night then ink else ivory,30,ink)
					oval("Arm",60,222+dy,27,16,peach,37,brown)
					oval("Forearm",74,191+dy,15,48,peach,-6,brown)
					oval("Palm",62,188+dy,24,11,peach,16,brown)
				else
					oval("Arm",44,231,48,15,peach,18,brown)
				end
				local bx = if library then 72 elseif night then 102 else 86
				for i=0,1 do
					local x,y=bx+i*34,208+dy
					local tilt=if i==0 then 15 else -12
					shape("Paper",x,y,35,39,ivory,tilt,2,brown)
					shape("Binding",x,y+4,36,39,accent,tilt,2,ink,1.5)
					shape("Foil",x+3,y+7,29,1,paper,tilt)
				end
				paw(bx+12,225+dy,paper)
				for i=0,2 do oval("Finger",bx+59,223+dy+i*4,10,4,peach,-18,brown) end
				for i=1,0,-1 do
					local x = (if night then 92 else 58)+i*23
					oval("Thigh",x-12,244,54,30,peach,-38,cocoa)
					oval("Knee",x+20,228,31,56,peach,-34,cocoa)
					oval("Sock",x+43,255,24,61,ink,-39,cocoa)
					if spring then oval("Loafer",x+61,287,34,13,cocoa,12,ink) end
				end
			end
			reader()
			if night then
				stack(3,268)
				cat(5,232,false)
				flowers(159,241,9)
			elseif library then
				stack(137,260)
				cat(139,224,false)
				flowers(-5,247,13)
			else
				cat(139,234,false)
				text("きっと、\nこの物語が、\nはじまる──",6,244,59,36,white,ink,2)
				flowers(26,277,6)
			end
			return gui
		end
		if study then
			local navy, red = rgb("254485"), rgb("BA2547")
			local trim = if workbook then rgb("FFCF30") else rgb("8850AA")
			local cream, blush = rgb("FFF9F2"), rgb("FFDFEB")
			local function leaves(x,y,side)
				oval("Stem",x,y,2,49,leaf,side*16)
				for i=0,4 do
					local d = if i%2==0 then 1 else -1
					oval("Leaf",x-7+d*6+side*(5-2*i),y+i*8,16,8,
						if d==1 then grass else green,-d*38,leaf)
				end
			end
			local ribbon = if ready then rgb("FF95BC") else trim
			local title = if guide then "おべんきょう" elseif ready then "まなびの" else "できる！"
			local sub = if guide then "ガイド" elseif ready then "じゅんび" else "ドリル"
			local issue = if guide then "101" elseif ready then "007" else "005"
			local function notebook(x,y,w)
				for i = 0,1 do
					local angle = if i == 0 then 8 else -8
					local left = x+i*w*.49
					shape("Binding",left-1,y+2,w*.52,w*.32,plum,angle,2,cocoa)
					shape("Paper",left,y,w*.5,w*.31,cream,angle,2,brown)
					for j = 1,3 do
						shape("Rule",left+w*.05,y+j*w*.075,w*.4,1,rgb("E4BCB9"),angle)
					end
				end
			end
			local function stack(x,y)
				for i,color in ipairs({green,berry,navy}) do
					local left,top = x+i*5,y-i*16
					shape("Textbook",left,top,73,17,color,6,3,cocoa)
					shape("Pages",left+3,top+4,67,10,cream,6,1)
					shape("PaperEdge",left+4,top+9,64,1,peach,6)
					shape("Cover",left,top-3,73,7,color,6,2,cocoa)
					if i == 3 then
						shape("Hardback",left+3,top-7,67,10,skyBlue,6,2,navy)
					end
				end
			end
			local function cat(x,y,asleep)
				local furColor = if ready then rgb("9E7569") else fur
				if asleep then
					oval("CurledTail",x+18,y+3,42,24,furColor,0,cocoa)
					oval("TailTip",x+39,y+15,19,10,ivory,-20)
				else
					oval("Chest",x+2,y+19,44,35,ivory,0,cocoa)
					if not ready then
						oval("Scarf",x+2,y+32,46,9,red,6,cocoa)
						oval("Bell",x+16,y+38,7,7,gold,0,brown)
						oval("BellSlot",x+18,y+41,3,1,brown)
					end
				end
				for _, side in ipairs({-1,1}) do
					local ex = x+16+side*16
					text("▲",ex,y-8,16,22,furColor,cocoa,1,side*23)
					text("▲",ex+4,y-3,9,14,rose,nil,nil,side*23)
				end
				oval("Kitten",x,y,48,37,furColor,0,cocoa)
				oval("Bib",x+3,y+13,42,23,ivory)
				oval("Blaze",x+17,y+1,14,26,ivory)
				for _, dx in ipairs({9,31}) do
					oval("ClosedEye",x+dx,y+12,9,3,ink,if dx==9 then -12 else 12)
					oval("Cheek",x+dx-1,y+17,8,3,rose).BackgroundTransparency=.42
					local py = if asleep then 30 elseif workbook and dx==9 then 24 else 44
					local px = if workbook and dx==9 then x-7 else x+dx-4
					oval("Paw",px,y+py,13,9,ivory,6,cocoa)
					if workbook and dx==9 then oval("Pad",px+3,y+py+2,6,4,rose) end
				end
				if not asleep then
					oval("Mouth",x+18,y+21,12,11,red,0,cocoa)
					oval("Tongue",x+20,y+26,8,6,rose)
				end
				text("ω",x+16,y+14,17,14,cocoa)
				oval("Nose",x+22,y+16,4,3,brown)
			end
			local function footer()
				shape("Hem",0,281,200,20,ribbon,0,nil,white,2)
				for i = 0,12 do
					shape("Check",i*16,282,7,18,white).BackgroundTransparency = .78
				end
				shape("Check",0,288,200,6,white).BackgroundTransparency = .77
				if back then
					if guide then
						star(19,282,15,8)
						star(47,287,9,-15)
						star(181,285,12,10)
					else
						paw(16,284,if ready then plum else orange)
						paw(34,288,if ready then plum else orange)
					end
				end
			end
			for _, p in ipairs({{7,56},{140,22},{60,96},{12,175},{155,141}}) do
				oval("Cloud",p[1],p[2],62,25,white)
				oval("Cloud",p[1]+12,p[2]-9,31,24,white)
			end
			if back then
				leaves(7,if workbook then 81 else 186,1)
				leaves(191,if ready then 143 else 189,-1)
				if not workbook then
					oval("PaperGlow",32,if ready then 68 else 88,143,95,cream).BackgroundTransparency=.22
				end
				barcode()
				text(title,5,6,62,17,if workbook then orange else plum,white,2)
				text(sub,9,22,53,15,if workbook then navy else plum,white,2)
				oval("Underline",9,38,53,3,gold,-5)
				shape("Desk",0,244,200,56,rgb("EAB088"))
				if workbook then
					shape("WoodFrame",39,55,155,145,sand,-4,4,brown,2)
					shape("Blackboard",45,61,143,133,rgb("304D47"),-4,2,cocoa)
					shape("ChalkTray",32,188,166,8,honey,1,2,cocoa)
					shape("ChalkStick",68,184,19,5,cream,1,1)
					text("☆",157,61,17,18,sun)
					text("☆",169,132,13,14,sun)
					text("まなぶって",82,70,91,22,white,nil,nil,-4)
					text("たのしい！",79,94,107,29,rose,nil,nil,-4)
					oval("Chalk",90,124,76,3,sun,-5)
					text("いっしょに\nがんばろう！",96,132,84,35,white)
					shape("Note",13,91,62,84,ivory,-10,2,honey)
					shape("Tape",28,89,21,6,skyBlue,-17)
					shape("Tape",56,86,9,12,gold,17)
					for i,line in ipairs({"よむ","かく","かんがえる","できる!"}) do
						local x,y = 13+i*3,89+i*17
						shape("Checkbox",x,y,9,9,white,-10,1,navy)
						text("✓",x,y-5,13,15,berry,berry,.6,-10)
						shape("Rule",x,y+12,51,.7,peach,-10)
						text(line,x+11,y-4,40,11,if i==4 then berry else cocoa,nil,nil,-10).TextXAlignment = Enum.TextXAlignment.Left
					end
					stack(37,269)
				else
					notebook(9,59,46)
					star(68,45,18,8)
					shape("Stand",170,72,4,23,honey)
					oval("Base",159,92,27,6,honey,0,cocoa)
					oval("Globe",152,47,39,39,skyBlue,0,navy)
					oval("Land",156,53,14,10,grass,-22)
					oval("Land",171,60,12,19,grass,18)
					oval("Island",159,66,6,12,grass,-21)
					oval("GlobeShine",157,52,7,4,white,-33).BackgroundTransparency=.45
					star(130,48,11,-9)
					local y = if ready then 67 else 92
					text(if ready then "まなぶって、" else "まなぶことは、",56,y,95,21,cocoa,white,2)
					if ready then
						sticker("たのしい！",48,90,112,29,pink,berry,-4)
						text("いっしょに がんばろう！",35,121,136,17,cocoa,white,2)
					else
						text("きっと",36,121,48,20,cocoa,white,2)
						sticker("たのしい！",86,112,98,29,pink,berry,-4)
						text("いっぽずつ、\nいっしょに がんばろう！",53,151,102,27,cocoa,white,2)
						text("♡",172,145,18,19,pink,nil,nil,15)
					end
					oval("Underline",41,if ready then 142 else 145,115,3,if ready then pink else gold,-5)
					stack(110,273)
					if ready then
						shape("Checklist",54,151,92,75,ivory,-4,5,honey)
						for i,line in ipairs({"よむ力","かんがえる力","まなぶ力","つたえる力"}) do
							star(63,144+i*14,11,0)
							text(line,78,144+i*14,60,11,cocoa).TextXAlignment = Enum.TextXAlignment.Left
						end
						text("を のばそう！",63,212,72,12,berry)
						cat(136,190,true)
					end
				end
				if not ready then
					local x = if workbook then 155 else 15
					for i,color in ipairs({skyBlue,gold,rose,plum}) do
						shape("Pen",x+i*7,179+i%2*8,6,54,color,(i-2.5)*12,2,cocoa)
					end
					shape("Cup",x,213,37,41,if workbook then ivory else gold,0,6,brown)
					if workbook then paw(x+14,228,rose) else star(x+9,223,20,0) end
				end
				footer()
				return gui
			end
			if guide then
				shape("GraphPaper",0,0,200,180,ivory)
				for i = 1,10 do
					shape("Grid",i*19,0,1,180,peach)
					shape("Grid",0,i*18,200,1,peach)
				end
			end
			if workbook then
				oval("TitleCloud",-8,36,218,100,cream)
				shape("Gingham",0,0,200,14,gold)
				for i=0,12 do shape("Check",i*16,0,8,14,white).BackgroundTransparency=.68 end
			else
				shape("Bookcase",0,111,37,109,honey,0,2,brown)
				local colors = {rose,skyBlue,lilac,grass,peach}
				for row=0,2 do
					for col,color in ipairs(colors) do
						local x,y = col*6-3,116+row*33
						shape("Book",x,y+col%3*2,5,25-col%3*2,color,0,1,brown,.4)
						shape("Band",x,y+7,5,2,ivory)
					end
					shape("Shelf",0,141+row*33,37,4,sand,0,nil,brown)
				end
			end
			if ready then
				shape("WindowFrame",145,104,55,111,skyBlue,0,1,honey,3)
				shape("Mullion",170,105,3,109,sand)
				shape("Sill",144,207,56,6,sand,0,1,honey)
				for i=0,5 do oval("Blossoms",147+i*9,193-i%3*8,14,15,blush) end
			end
			shape("Series",0,0,143,26,if workbook then cream else trim,0,9)
			if guide then
				for i=0,9 do oval("Scallop",i*14,17,15,11,trim) end
			elseif ready then
				for i=0,16 do shape("Stitch",4+i*8,23,4,1,ivory) end
			end
			text(if guide then "はじめての べんきょう" else "はじめての まなび",6,4,108,17,if workbook then cocoa else white)
			notebook(117,8,20)
			shape("Issue",156,0,44,23,trim,0,6)
			text("No."..issue,158,4,40,14,if workbook then cocoa else white)
			if workbook then
				oval("Lightbulb",12,75,23,23,sun,-16,honey)
				text("♡",16,80,15,16,honey)
				shape("Socket",21,95,10,8,lilac,-20,2,ink)
				for i=-1,1 do oval("Ray",18+i*12,66+i*i*3,2,6,gold,36*i) end
				for _,x in ipairs({10,186}) do oval("Burst",x,40,4,17,rose,if x==10 then -40 else 40) end
			else
				shape("Pencil",15,32,8,41,gold,32,2,brown)
				shape("Highlight",15,33,2,36,sun,32)
				oval("Eraser",24,31,9,7,rose,32,brown)
				shape("Ferrule",22,37,9,3,lilac,32,1,ink)
				text("▼",1,65,9,10,cocoa,nil,nil,32)
				shape("Cap",178,34,15,8,plum,15,2,ink)
				shape("Mortarboard",171,29,26,7,rgb("604678"),14,2,ink)
				shape("Tassel",194,34,1,12,honey)
				oval("TasselEnd",193,43,4,6,gold)
			end
			star(15,81,18,-10)
			star(178,84,15,8)
			sticker(title,30,31,if workbook then 151 else 141,44,if workbook then gold else pink,if workbook then orange else berry,-4)
			sticker(sub,42,72,137,36,if workbook then skyBlue else violet,if workbook then navy else plum,-2)
			if ready then text("♛",86,24,21,15,sun,gold,1) end
			if not guide then
				for _,x in ipairs({32,176}) do shape("RibbonTail",x,116,16,16,if workbook then pink else gold,30,2) end
			end
			shape("Banner",38,111,149,21,if workbook then rose else sun,-3,7,if workbook then pink else gold)
			text(if guide then "～まなびを たのしく はじめよう！～" elseif ready then "～たのしく まなんで せいちょうしよう！～" else "～たのしく まなんで じょうずになる！～",41,114,143,14,cocoa,nil,nil,-3)
			local bubble = if ready then pink elseif guide then blush else ivory
			oval("Callout",141,139,58,47,bubble,0,trim)
			for i=0,9 do
				local a=i*math.pi/5
				oval("Scallop",163+23*math.cos(a),155+18*math.sin(a),14,14,bubble)
			end
			text(if ready then "べんきょうで\nもっと\nたのしく！" else "いっしょに\nがんばろう！",144,146,52,29,if ready then white else cocoa)
			if not guide then text("♥",164,174,11,10,if ready then white else pink) end
			shape("Desk",0,251,200,49,rgb("E5AB78"))
			oval("Curls",12,165,131,81,ink,-9)
			for i=0,4 do
				oval("Lock",13+i*8,172+i*6,21,61,cocoa,42-i*4,ink)
				oval("HairLight",16+i*8,184+i*6,3,26,rgb("955B50"),42-i*4)
			end
			oval("Hair",33,135,99,97,cocoa,-12,ink)
			oval("Blouse",61,209,79,65,white,0,brown)
			oval("Neck",87,202,25,24,peach,0,brown)
			oval("Ear",53,193,16,14,peach,0,brown)
			oval("EarShadow",56,196,8,7,rose)
			oval("Face",58,155,71,62,peach,-13,brown)
			for i=0,4 do
				oval("Bangs",45+i*14,144,24,32-i*2,cocoa,32-i*15)
				oval("Shine",57+i*13,150+i%2*2,3,6,rgb("AA7061"),32-i*15)
			end
			if ready then
				for _,dx in ipairs({44,52}) do oval("BunnyEar",dx,153,5,12,ivory,dx-48,cocoa) end
				oval("BunnyPin",42,161,17,13,ivory,0,brown)
				for _,dx in ipairs({46,53}) do oval("Eye",dx,165,2,3,cocoa) end
				text("ω",48,167,6,5,cocoa)
			else
				text(if guide then "✿" else "★",41,155,22,22,if workbook then sun else rose,honey,1)
			end
			for _,x in ipairs({77,110}) do
				local y = if x==77 then 181 else 174
				if x==77 and not guide then
					oval("Wink",x,y+5,15,4,ink,-13)
				else
					oval("EyeWhite",x-2,y-1,15,18,white,-16)
					oval("Eye",x,y,12,16,ink,-16)
					oval("Iris",x+3,y+8,8,7,honey,-16)
					oval("Pupil",x+3,y+3,6,9,cocoa,-16)
					oval("Lash",x-3,y-2,15,3,ink,-18)
					oval("Glint",x+2,y+1,4,5,white)
					oval("Spark",x+8,y+11,2,2,white)
				end
				oval("Blush",x,y+17,10,3,rose).BackgroundTransparency=.35
			end
			oval("Nose",101,188,2,1,honey)
			oval("Smile",96,194,15,13,red,-12,brown)
			oval("Tongue",99,201,10,6,rose)
			for _,side in ipairs({-1,1}) do
				oval("Collar",79+side*13,220,35,10,navy,-side*34)
				oval("SailorStripe",80+side*13,222,32,1,ivory,-side*34)
				shape("BowTail",96+side*6,234,9,16,red,-side*20,1,ink)
				oval("Bow",92+side*10,228,19,16,red,side*20,cocoa)
			end
			bow(101,235)
			if workbook then
				oval("RaisedArm",118,214,39,14,peach,-47,brown)
				oval("Fist",142,195,18,18,peach,0,brown)
				for i=0,2 do oval("Knuckle",141+i*5,196+i*2,6,8,peach,34,brown) end
				oval("Thumb",142,202,10,6,peach,25,brown)
			else
				local x = if ready then 74 else 126
				oval("Arm",x,204,13,51,peach,if ready then 10 else -15,brown)
				oval("Hand",x-3,199,16,13,peach,0,brown)
				for i=0,2 do oval("Finger",x+i*3,196+i,4,10,peach,if ready then -38 else 30,brown) end
			end
			footer()
			notebook(65,262,97)
			if workbook then oval("CorrectionMark",126,270,13,7,white,-13,berry).BackgroundTransparency=1 end
			if guide then
				oval("WritingArm",40,244,47,15,peach,6,brown)
				shape("Pencil",79,231,5,42,rose,-40,1,brown)
				oval("Hand",72,246,18,14,peach,0,brown)
			end
			cat(147,219,false)
			local labels = if guide then {"国語","算数","理科","社会"} else {"こくご","さんすう","りか","しゃかい"}
			if ready then table.insert(labels,"せいかつ") end
			for i,line in ipairs(labels) do
				local y = 206+i*15
				shape("Subject",4,y,52,15,({berry,skyBlue,green,if guide then violet else orange,violet})[i],0,5,white)
				if not guide then
					text(({"▤","△","♙","◎","★"})[i],6,y+2,11,11,white)
				end
				text(line,if guide then 8 else 18,y+1,if guide then 44 else 35,12,white)
			end
			return gui
		end
		if plants or sea then
			local navy, aqua, coral = rgb("163C83"), rgb("138FDA"), rgb("FF746A")
			local accent = if sea then navy else green
			local function fish(x,y)
				text("◀",x+22,y,13,18,tangerine,cocoa,1)
				oval("Fin",x+9,y-3,12,7,orange,12,cocoa)
				oval("Clownfish",x,y,27,18,tangerine,0,cocoa)
				for _, dx in ipairs({9,19}) do oval("Stripe",x+dx,y+1,4,16,white,-10) end
				oval("Fin",x+13,y+8,7,6,orange,28,cocoa)
				oval("Eye",x+4,y+5,3,4,ink)
				oval("Glint",x+5,y+6,1,1,white)
				oval("Smile",x+1,y+11,5,1,brown,-13)
			end
			local function bloom(x,y,r,color,center)
				for i = 0, 7 do
					local a = i*math.pi/4
					oval("Petal",x+r*(math.cos(a)-.38),y+r*(math.sin(a)-.7),r*.76,r*1.4,color,i*45+90)
				end
				oval("Disk",x-r*.64,y-r*.64,r*1.28,r*1.28,center)
			end
			if sea then
				sky.Color = ColorSequence.new({
					ColorSequenceKeypoint.new(0,rgb("BCEBFF")),
					ColorSequenceKeypoint.new(.48,rgb("48C2FF")),
					ColorSequenceKeypoint.new(1,rgb("1552AD")),
				})
				for i = -2, 2 do
					shape("Sunbeam",94+i*38,-20,12,166,white,-i*13).BackgroundTransparency = .84
				end
				for i = 1, 22 do
					local x,y,d = (i*47)%192,(i*83)%248,5+i%4*2
					oval("Bubble",x,y,d,d,white,0,white).BackgroundTransparency = .8
					oval("Spark",x+1,y+1,2,2,white)
				end
				oval("Sandbank",-20,265,248,66,sand)
				for i = 0, 10 do
					local x = i*19
					local y = 273-math.abs(100-x)*.55
					local color = ({coral,grass,lilac})[i%3+1]
					oval("Reef",x,y,8,66,color,10)
					oval("Branch",x-4,y+9,7,24,color,-40)
					oval("CoralTip",x+9,y+3,5,21,color,39)
					oval("CoralLight",x+3,y+1,2,8,ivory,12).BackgroundTransparency=.45
					oval("Rock",x-11,282-i%3*6,38,30,blue)
				end
				local y = if back then 57 else 86
				oval("Shell",1,y,42,25,rgb("788043"),-20,cocoa)
				for i = 0, 2 do oval("Scute",6+i*10,y+9-i*3,9,10,brown,20) end
				oval("Belly",4,y+17,41,10,sand,-13,cocoa)
				oval("Flipper",13,y+19,10,28,rgb("979257"),36,cocoa)
				oval("Turtle",34,y-1,20,20,sand,0,cocoa)
				oval("Eye",45,y+3,4,6,ink)
				oval("Glint",46,y+4,2,2,white)
				oval("Smile",45,y+12,8,1,brown,-8)
				for i=0,3 do oval("Scale",22-i*3,y+21+i*5,4,5,brown,36) end
				local jx,jy = if back then 168 else 6, if back then 179 else 7
				for i = 0, 3 do
					oval("Tentacle",jx+i*6,jy+10,3,22,lilac,14-i*6)
					oval("Tendril",jx+i*6-2,jy+28,2,12,white,24-i*6)
				end
				oval("Jellyfish",jx-4,jy,28,17,if back then rose else lilac,-12,white)
				oval("Shine",jx+2,jy+3,8,3,white,-20)
				fish(159,if back then 53 else 157)
				if back then
					for _,p in ipairs({{7,45},{13,50},{168,85},{15,145},{105,215}}) do
						oval("Shoal",p[1],p[2],8,4,navy).BackgroundTransparency=.35
						text("◀",p[1]+7,p[2],4,4,navy)
					end
				else
					oval("Dolphin",176,101,37,58,skyBlue,-39,navy)
					oval("Belly",181,111,18,46,white,-40)
					oval("Beak",166,103,21,9,skyBlue,26,navy)
					oval("Smile",173,111,11,6,rose,15,navy)
					oval("Eye",188,108,3,4,navy)
					oval("Flipper",182,128,8,17,navy,35)
				end
			else
				oval("Hill",-30,203,290,130,rgb("C3DC62"),-5)
				for _, x in ipairs({9,184}) do
					oval("TreeTrunk",x,156,6,58,honey,6)
					for i=0,4 do oval("Canopy",x-25+i*7,137+i%2*6,29,32,if i%2==0 then leaf else grass) end
				end
				for i = 0, 12 do
					local x = i*16
					oval("Bush",x-17,230+i%3*11,45,80,if i%2==0 then green else grass,18)
					if i<4 or i>9 then
						oval("Leaf",x-5,if back then 35+i%3*9 else 11,24,12,grass,i*41,leaf)
					end
				end
				if back then
					oval("LadybugLeaf",143,62,64,24,grass,10,leaf)
					oval("Vein",147,73,57,2,leaf,10)
					for _,x in ipairs({162,168}) do oval("Antenna",x,47,1,8,ink,-26) end
					oval("Ladybug",165,53,23,17,berry,35,ink)
					oval("Head",161,51,9,9,ink)
					oval("Glint",163,53,3,3,white)
					for i = 0, 2 do oval("Spot",170+i*5,56+i%2*6,4,4,ink) end
					for i = 0, 2 do strawberry(9+i*23,255+i%2*12,24,12) end
					bloom(179,232,19,rose,gold)
					oval("Stamen",171,211,3,23,berry,-32)
					for i=0,3 do oval("Pollen",164+i*2,209+i%2*3,3,3,gold) end
					for i=0,2 do bloom(15+i*16,222+i%2*14,6,white,gold) end
				else
					bloom(15,139,12,gold,brown)
					for i=0,6 do bloom(177+i%3*8,169+math.floor(i/3)*8,4,if i%2==0 then lilac else rose,violet) end
					for _, side in ipairs({-1,1}) do
						oval("Wing",22+side*7,80,13,23,gold,side*37,cocoa)
					end
					oval("Butterfly",27,86,4,19,cocoa,12)
				end
			end
			if back then
				text("はじめての ずかん",5,7,70,14,navy,white,1)
				text("Hajimete no Zukan",6,22,68,8,navy)
				shape("Rule",78,16,46,2,accent)
				barcode()
				if sea then
					text("うみには",67,88,94,29,navy,white,3)
					text("どんな いきものが",42,119,145,24,pink,white,3)
					text("いるのかな？",64,144,111,23,navy,white,3)
					text("いっしょに さがして、\nまなぼう！",75,172,83,26,cocoa,white,2)
					oval("RayWing",0,180,62,22,navy,38)
					oval("RayWing",6,207,65,21,navy,36)
					oval("Manta",6,193,66,23,navy,0,ink)
					oval("Belly",16,207,51,9,white,-6)
					oval("Eye",50,196,4,4,ink)
					oval("Seahorse",151,221,12,32,gold,-8,brown)
					oval("Snout",141,220,21,10,gold,-20,brown)
					oval("Eye",153,220,3,4,ink)
					text("の",145,246,18,16,gold,brown,1)
				else
					text("しょくぶつの",44,73,118,26,berry,white,3)
					text("ふしぎを",65,99,80,22,berry,white,3)
					text("みつけよう！",49,121,114,25,leaf,white,3)
					woodSign(65,153,88,72,5)
					for i,line in ipairs({"はな","き","やさい","くだもの","くさ"}) do
						oval("Leaf",76,149+i*13,10,6,green,-30)
						text(line,94,145+i*13,48,13,cocoa).TextXAlignment = Enum.TextXAlignment.Left
					end
					for i = 0, 3 do bloom(85+i*22,255+i%2*21,7,white,gold) end
				end
				return gui
			end
			if plants then
				shape("Gingham",0,0,200,16,sun)
				for i=0,10 do shape("Check",i*15,0,7,16,white).BackgroundTransparency=.5 end
				shape("Check",0,5,151,6,white).BackgroundTransparency=.5
			end
			shape("Series",36,5,108,21,if plants then sand else ivory,0,10,if plants then honey else white)
			text("はじめての ずかん",39,8,83,15,cocoa)
			seriesBook(126,10)
			shape("Issue",151,0,50,22,if sea then plum else green,0,6)
			text(if sea then "No.012" else "No.003",154,4,43,13,white)
			if sea then
				sticker("うみの",57,24,104,37,aqua,navy,-3)
				sticker("いきもの",48,59,127,32,pink,berry,-2)
				sticker("ずかん",73,90,89,28,violet,plum,-2)
				for _,x in ipairs({43,167}) do oval("Ray",x,38,4,15,sun,if x==43 then -34 else 34,gold) end
			else
				sticker("しょくぶつ",20,27,164,45,pink,berry,-2)
				sticker("ずかん",58,70,112,36,green,leaf,-2)
			end
			local sy = if sea then 119 else 107
			woodSign(44,sy,132,17,1)
			text(if sea then "～うみの なかまを しろう！～" else "～しぜんの いろいろな しょくぶつ～",47,sy+2,126,13,cocoa)
			local hair = if sea then ink else cocoa
			oval("Curls",15,166,106,66,hair,-30)
			for i=0,3 do
				oval("Lock",22+i*9,167+i*8,18,60,hair,43-i*6,ink)
				oval("Shine",25+i*9,182+i*8,2,20,honey,43-i*6).BackgroundTransparency=.6
			end
			oval("Hair",40,139,86,82,hair,-12)
			oval("Blouse",65,207,66,71,white,-10,ink)
			oval("Neck",85,201,20,21,peach,0,brown)
			oval("Ear",57,195,16,13,peach,0,cocoa)
			oval("EarShadow",60,199,8,5,rose)
			oval("Sleeve",107,200,31,26,white,-30,cocoa)
			oval("Arm",123,184,42,13,peach,-45,cocoa)
			oval("Hand",152,173,12,13,peach,0,cocoa)
			oval("Face",64,156,62,58,peach,-15,cocoa)
			for i = 0, 4 do
				oval("Fringe",51+i*13,147,22,34-i*3,hair,36-i*16)
				oval("Highlight",60+i*13,152+i%2*3,3,7,honey,36-i*16).BackgroundTransparency=.5
			end
			explorerEyes(79,180)
			explorerEyes(108,173)
			smile(98,192)
			if sea then
				oval("PointingFinger",160,155,5,23,peach,38,brown)
				for i=0,2 do oval("Finger",158,173+i*4,7,4,peach,12,brown) end
				oval("Angelfish",26,211,26,20,gold,0,navy)
				text("▶",19,212,12,17,gold,navy,1)
				for _,x in ipairs({31,39}) do oval("Stripe",x,212,4,18,navy,-15) end
				oval("Eye",47,217,3,3,ink)
				star(38,159,22,8)
				for _, side in ipairs({-1,1}) do
					oval("Collar",82+side*13,218,35,10,navy,-side*30)
					oval("Trim",82+side*13,220,33,1,white,-side*30)
					shape("Ribbon",96+side*7,230,9,17,navy,-side*18,2,ink)
					oval("Bow",91+side*9,225,17,11,navy,-side*20,ink)
				end
				oval("Knot",96,226,8,8,skyBlue,0,ink)
				oval("Skirt",67,253,70,22,navy)
				for i = 0, 7 do
					local x = 131+i*10
					oval("Arm",x,242,10,32,coral,(3.5-i)*18,brown)
					oval("Sucker",x+4,262-i%2*5,3,3,peach)
				end
				oval("Octopus",146,208,52,50,coral,0,brown)
				oval("Shine",154,214,12,4,peach,-30)
				for _, x in ipairs({157,181}) do
					oval("Eye",x,230,5,8,ink)
					oval("Glint",x+1,231,2,2,white)
				end
				text("◡",166,235,12,10,cocoa)
				text("★",78,261,37,35,coral,brown,1,12)
				for i=0,4 do oval("Spot",96+7*math.cos(i*1.257),278+7*math.sin(i*1.257),2,2,ivory) end
				for i=-2,2 do oval("Shell",141+i*3,279,6,14,rgb("FFC1DE"),i*22,violet) end
			else
				oval("StrawHat",33,132,73,37,sand,-32,honey)
				oval("Hatband",30,150,80,10,berry,-32)
				oval("Brim",15,151,114,14,sand,-32,brown)
				bow(42,165)
				shape("Dress",76,220,47,44,berry,0,8)
				for _,x in ipairs({79,112}) do
					shape("Strap",x,209,5,19,berry,-18,2,brown)
					oval("Button",x+1,223,5,5,gold,0,brown)
				end
				bloom(100,234,4,ivory,gold)
				oval("Skirt",53,248,87,39,berry)
				oval("PuffSleeve",63,217,25,31,ivory,0,cocoa)
				oval("Arm",77,241,13,41,peach,-21,cocoa)
				oval("Stem",157,140,4,61,leaf)
				oval("Leaf",143,159,16,7,green,30,leaf)
				for i=0,2 do oval("Finger",156,173+i*4,9,5,peach,-18,brown) end
				bloom(158,139,13,gold,brown)
				oval("SeedHeart",153,134,10,10,honey)
				animal("Puppy",139,222,53,fur)
				oval("Scarf",143,265,46,10,berry)
				paw(160,265,white)
				bloom(119,286,10,rose,gold)
				for _,x in ipairs({76,144,179}) do bloom(x,288,6,white,gold) end
			end
			oval("Seal",6,241,58,51,ivory,0,if sea then aqua else gold)
			for i,line in ipairs({"たのしく","まなべる","ずかん！"}) do
				text(line,11,234+i*13,48,12,({navy,pink,leaf})[i])
			end
			return gui
		end
		for i = 0, 11 do
			local x = if i%2 == 0 then -14 else 164
			oval("Foliage",x,145+i*9,54,42,if i%3 == 0 then grass else green)
		end
		oval("Tail",6,78,15,4,rgb("4487C7"),-32,ink)
		oval("Bird",13,68,24,12,rgb("4487C7"),-18,cocoa)
		oval("Breast",22,74,13,6,ivory,-20)
		oval("Wing",11,58,11,20,rgb("639BDA"),-39,cocoa)
		oval("Eye",30,70,3,3,ink)
		text("▶",35,68,8,9,gold)
		if back then
			text("はじめての ずかん",5,7,73,14,green,white,1)
			text("Hajimete no Zukan",6,22,70,8,green)
			shape("Rule",78,16,48,2,green)
			barcode()
			text("いろんな",28,78,61,22,cocoa,white,2,-6)
			text("どうぶつ",89,68,75,27,tangerine,white,2)
			text("を",163,78,16,20,cocoa,white,2)
			text("みつけて、しろう！",33,97,146,23,cocoa,white,2,-3)
			oval("Underline",42,122,119,3,gold,-5)
			woodSign(30,139,92,69,4)
			for i, line in ipairs({"どうぶつの くらし","すみか","たべもの","からだの ひみつ"}) do
				paw(34,128+i*16,brown)
				text(line,48,127+i*16,69,12,cocoa).TextXAlignment = Enum.TextXAlignment.Left
			end
			animal("Panda",144,142,44,white)
			oval("Bamboo",130,162,41,4,green,36)
			for i=0,2 do oval("Leaf",126+i*6,151+i*4,14,5,grass,i*32,leaf) end
			oval("Paw",149,163,10,11,ink)
			for i=0,4 do oval("Ripple",87+i*7,231+i*7,29,2,white).BackgroundTransparency=.45 end
			oval("Log",1,254,96,18,brown,-7)
			oval("Woodgrain",10,259,81,3,honey,-7)
			oval("Tail",7,224,48,22,orange,-20,cocoa)
			for i = 0, 2 do oval("Stripe",13+10*i,228-i*3,5,19,brown,22) end
			animal("RedPanda",41,219,34,orange)
			for _, x in ipairs({154,176}) do
				oval("Antler",x,202,4,25,cocoa,if x==154 then -24 else 24)
				oval("Fork",x+1,203,3,13,cocoa,if x==154 then 24 else -24)
			end
			animal("Fawn",145,219,41,rgb("CB8041"))
			for i=0,3 do oval("Spot",154+i*6,255+i%2*4,4,3,ivory) end
		else
			shape("Series",0,0,200,21,green)
			text("はじめての ずかん",6,3,109,15,white)
			seriesBook(123,5)
			shape("Divider",156,0,1,21,ivory)
			text("No.001",159,4,38,13,white)
			sticker("どうぶつ",28,21,155,51,tangerine,orange,-2)
			sticker("ずかん",60,67,106,38,green,leaf,-1)
			paw(47,87,tangerine)
			paw(181,30,tangerine)
			for _,side in ipairs({-1,1}) do oval("Wing",177+side*5,73,9,14,gold,side*32,cocoa) end
			oval("Butterfly",180,78,3,12,cocoa,-16)
			woodSign(50,106,126,18,1)
			text("～いろんな いきものを しろう！～",53,108,120,13,cocoa,nil,nil,-2)
			oval("Neck",6,119,19,72,sand,12,brown)
			for i = 0, 4 do oval("Spot",16-i*2,132+i*10,8,7,honey) end
			for _, x in ipairs({18,30}) do oval("Horn",x,93,5,15,brown,-10) end
			oval("Giraffe",12,103,34,21,sand,20,brown)
			oval("Ear",7,100,11,5,sand,25,brown)
			oval("Muzzle",33,115,12,8,honey,25)
			oval("Nostril",41,117,2,2,cocoa)
			oval("Eye",30,110,4,5,ink)
			oval("Glint",31,111,2,2,white)
			oval("Elephant",169,115,45,49,rgb("AAA2B0"),0,cocoa)
			oval("Ear",190,115,20,33,rgb("C5BACC"),15,cocoa)
			oval("Trunk",145,134,40,12,rgb("AAA2B0"),15,cocoa)
			oval("TrunkTip",144,128,7,11,rgb("AAA2B0"),-26)
			oval("Tusk",169,143,12,4,ivory,-28)
			oval("Eye",180,128,4,5,ink)
			animal("Panda",165,165,32,white)
			for i=0,3 do oval("Curl",31+i*6,157+i*12,20,50,cocoa,42-i*8,ink) end
			oval("Hair",46,126,98,109,cocoa,8,ink)
			oval("Sleeve",113,188,43,28,ivory,-35,brown)
			oval("Arm",136,172,40,14,peach,-44,brown)
			oval("Finger",163,153,6,22,peach,34,brown)
			for i=0,2 do oval("Knuckle",161,167+i*4,9,5,peach,12,brown) end
			oval("Shirt",67,201,68,70,ivory,0,brown)
			shape("Overalls",75,219,55,51,rgb("416F9B"),0,10,cocoa)
			for _,x in ipairs({80,115}) do
				shape("Strap",x,202,8,23,rgb("416F9B"),-24,2,ink)
				oval("Button",x+4,218,5,5,gold,0,brown)
			end
			oval("Ear",64,186,15,13,peach,0,brown)
			oval("Face",68,145,72,62,peach,-10,brown)
			for i = 0, 4 do oval("Fringe",60+i*14,134,23,31-i*2,cocoa,30-i*12) end
			text("✿",53,145,22,22,sun,honey,1)
			explorerEyes(86,166)
			explorerEyes(118,159)
			smile(102,183)
			for _, side in ipairs({-1,1}) do
				shape("Pages",90+side*11,221,23,28,ivory,-side*10,2,brown)
				shape("FieldGuide",90+side*11,224,23,29,rgb("95D1B4"),-side*10,2,brown)
				oval("Hand",97+side*21,240,13,11,peach,0,brown)
			end
			shape("Bookplate",83,229,15,13,ivory,8,1)
			paw(85,230,honey)
			oval("Forearm",77,245,36,10,peach,19,brown)
			animal("Puppy",9,198,65,fur)
			shape("Scarf",19,253,47,11,berry,8,4)
			paw(52,254,white)
			animal("Rabbit",161,231,32,white)
			oval("BushyTail",151,254,22,25,honey,21,brown)
			oval("Curl",157,259,9,12,fur,17,brown)
			animal("Squirrel",136,255,23,honey)
			oval("Seal",7,251,44,44,berry,0,ivory)
			text("たのしく\nまなべる\nずかん！",10,256,38,33,white)
		end
		for i = 0, 7 do
			text("✿",54+i*20,271+i%3*6,13,13,white,gold,1)
		end
		shape("Ribbon",98,287,121,34,grass,-14,1,white,2)
		shape("Trim",98,285,121,5,gold,-14)
		return gui
	end
	if forest and not back then
		shape("IssueBand", 0, 0, 200, 21, pink)
		shape("Divider", 157, 0, 1, 21, ivory)
		text("こどものための えほん", 9, 4, 99, 13, white)
		text("No.205", 160, 4, 37, 13, white)
		for _, side in ipairs({-1,1}) do
			for i = 0, 2 do
				oval("Ray", 92 + side * (75 + i * 3), 32 + i * 9, 17 - 2 * i, 5, gold, side * (-51 + i * 24), white)
			end
		end
		text("ゆめみる", 34, 20, 134, 41, pink, white, 2.8, -2)
		strawberry(20, 79, 14, -18)
		text("いちご", 34, 56, 92, 39, berry, white, 2.6, -3)
		text("の", 125, 61, 27, 33, orange, white, 2.6)
		text("森", 153, 55, 35, 40, leaf, white, 2.6, 3)
		text("— YUMEMIRU ICHIGO NO MORI —", 31, 94, 145, 10, plum)
		text("2026", 9, 105, 30, 13, plum)
		text("12", 7, 116, 34, 26, plum)
		text("月号", 13, 140, 23, 11, plum)
		shape("DateRule", 50, 107, 1, 41, pink)
		text("いっしょにみつけよう！", 57, 108, 96, 14, brown, brown, 0.35)
		text("すてきなもの ♪", 65, 124, 74, 13, brown)
		castle(162, 133)
		oval("Hill", 110, 153, 141, 62, rgb("71AE4D"), -21)
		oval("SunnyHill", 117, 167, 136, 63, rgb("A9D151"), -24)
		oval("Path", 148, 159, 31, 5, ivory, -28)
		oval("Path", 144, 173, 43, 8, ivory, 20)
		oval("Meadow", -42, 198, 301, 115, rgb("97BF40"), -8)
		for _, pos in ipairs({{7,61},{27,158}}) do
			local x,y = pos[1],pos[2]
			for _, side in ipairs({-1,1}) do
				oval("Wing", x + 4 * side, y, 7, 10, sun, 35 * side, orange)
				oval("Wing", x + 3 * side, y + 8, 5, 5, gold, 0, orange)
			end
			oval("Butterfly", x + 2, y + 3, 2, 9, brown, -12)
		end
		for _, p in ipairs({{0,220,15},{24,226,16},{145,218,14},{166,205,22},{182,250,20}}) do
			strawberry(p[1], p[2], p[3], 17)
		end
		-- Long chestnut hair, puff sleeves and a rose pinafore.
		local hair, shadow = rgb("804E44"), rgb("552E30")
		oval("Hair", 60, 142, 79, 79, hair, -12, shadow)
		oval("Curls", 45, 178, 73, 30, shadow, -32)
		oval("Curls", 97, 174, 51, 32, shadow, 32)
		oval("Blouse", 92, 195, 41, 49, ivory, -12, brown)
		oval("Sleeve", 125, 190, 25, 20, ivory, -42, brown)
		oval("Arm", 136, 177, 37, 12, peach, -39, brown)
		oval("Hand", 164, 168, 13, 11, peach, -17, brown)
		oval("Finger", 166, 163, 16, 5, peach, -46, brown)
		oval("Thumb", 164, 170, 9, 4, peach, 28, brown)
		shape("Pinafore", 98, 211, 35, 29, rgb("F5516C"), -9, 5, brown)
		oval("Skirt", 79, 229, 84, 34, rgb("F9566D"), -8, shadow)
		oval("Hem", 94, 239, 68, 20, berry, -11)
		for _, leg in ipairs({{133,232},{115,239}}) do
			local x,y = leg[1],leg[2]
			oval("Knee", x, y, 19, 33, peach, -35, brown)
			oval("Sock", x + 10, y + 15, 17, 20, white, -34, brown)
			oval("Shoe", x + 16, y + 24, 22, 14, hair, -20, shadow)
			oval("Sole", x + 18, y + 33, 22, 4, shadow, -20)
		end
		oval("Sleeve", 88, 207, 21, 22, ivory, 15, brown)
		oval("Arm", 97, 224, 11, 34, peach, -8, brown)
		oval("Hand", 93, 251, 16, 8, peach, -12, brown)
		oval("Face", 79, 151, 53, 51, peach, -14, brown)
		oval("Ear", 77, 187, 12, 11, peach, 0, brown)
		for _, lock in ipairs({{62,154,24,42,38},{76,145,17,43,30},{91,142,13,33,8},{104,141,13,25,-17},{116,142,13,28,-37}}) do
			oval("Fringe", lock[1], lock[2], lock[3], lock[4], hair, lock[5], shadow)
		end
		bow(73, 154)
		bow(116, 209)
		for _, eye in ipairs({{94,169},{116,163}}) do
			local x,y = eye[1],eye[2]
			oval("Eye", x, y, 11, 14, white, -19, shadow)
			oval("Iris", x + 3, y + 1, 8, 12, ink)
			oval("Glint", x + 4, y + 2, 3, 4, white)
		end
		oval("Cheek", 92, 184, 9, 4, rose)
		oval("Smile", 109, 181, 13, 12, brown, -13)
		oval("Tongue", 111, 187, 10, 6, rose, -10)
		-- Spaniel puppy with floppy ears and a red neckerchief.
		oval("Puppy", 34, 220, 43, 43, ivory, -9, brown)
		oval("Bandana", 34, 227, 42, 14, berry, 17, brown)
		oval("Head", 33, 194, 50, 38, rgb("FFBB73"), -8, brown)
		oval("Ear", 26, 197, 17, 29, honey, 34, brown)
		oval("Blaze", 55, 195, 13, 27, ivory, -26)
		oval("Muzzle", 44, 210, 39, 21, ivory, -9)
		for _, x in ipairs({53,69}) do
			oval("PuppyEye", x, 206, 6, 8, ink)
			oval("Glint", x + 1, 207, 2, 2, white)
		end
		oval("Nose", 63, 212, 6, 4, ink)
		oval("Tongue", 63, 217, 8, 7, rose, 0, brown)
		daisies()
		oval("Sunshine", -27, 255, 148, 33, ivory, 4)
		shape("Badge", 7, 243, 32, 14, pink, 0, 6)
		text("特集", 10, 244, 26, 12, white)
		text("いちご だいすき！", 6, 259, 111, 16, brown)
		text("～おいしい たからもの～", 15, 277, 89, 9, brown)
		strawberry(4, 288, 15, 15)
		return gui
	end
	if journey and not back then
		local red, scarlet, hair = rgb("AF1D2F"), rgb("EE3F37"), rgb("69311F")
		shape("IssueBand", 0, 0, 200, 21, plum)
		shape("Divider", 157, 0, 1, 21, lilac)
		text("こども・ものがたり・えほん", 10, 4, 108, 13, white)
		text("No.101", 160, 4, 37, 13, white)
		for _, side in ipairs({-1, 1}) do
			for i = 0, 2 do
				oval("Sunbeam", 91 + side * (75 + 4 * i), 33 + 10 * i, 20 - 3 * i, 5, gold,
					side * (47 * -1 + i * 29), white)
			end
		end
		text("ぼくの", 44, 19, 112, 42, gold, white, 2.7, -2)
		text("ぼくの", 44, 19, 112, 42, gold, orange, 0.95, -2)
		text("ぼうけんの旅", 13, 54, 175, 41, plum, white, 2.7, -2)
		text("— BOKU NO BOUKEN NO TABI —", 26, 94, 152, 10, plum)
		text("2026", 9, 106, 30, 12, plum)
		text("11", 9, 117, 30, 25, plum)
		text("月号", 12, 141, 23, 10, plum)
		shape("DateRule", 51, 107, 1, 42, plum)
		text("ゆめをさがして", 60, 109, 101, 16, ink, ink, 0.4)
		text("～いっしょに、すすみ！～", 64, 127, 91, 10, brown)
		for i, label in ipairs({"ぼうけんのはじまり", "ふしぎなもり", "みんなのきぼう"}) do
			shape("Bullet", 9, 144 + 10 * i, 5, 5, plum)
			text(label, 17, 142 + 10 * i, 55, 8, ink).TextXAlignment = Enum.TextXAlignment.Left
		end
		castle(165, 139)
		oval("HighHill", 120, 153, 120, 60, rgb("64A746"), -23)
		oval("SunnyHill", 130, 167, 108, 66, rgb("ACD74C"), -23)
		oval("Trail", 158, 164, 31, 5, ivory, -21)
		oval("Trail", 153, 174, 33, 7, ivory, 20)
		oval("Trail", 161, 187, 42, 9, ivory, -20)
		-- Explorer's red cape, shirt and leather satchel.
		oval("Cape", 77, 215, 109, 39, red, 12, ink)
		oval("CapeFold", 113, 221, 68, 21, scarlet, 20)
		shape("Trousers", 96, 246, 45, 29, rgb("526250"), -6, 7, brown)
		shape("Tunic", 97, 202, 42, 51, ivory, -6, 8, brown)
		oval("LeftSleeve", 86, 216, 18, 34, ivory, 30, brown)
		oval("LeftHand", 79, 242, 15, 22, peach, 30, brown)
		shape("Strap", 113, 206, 5, 48, honey, 39, 1, brown)
		shape("Belt", 95, 245, 45, 6, brown, -6)
		shape("Buckle", 118, 244, 8, 6, honey, -6, 1, gold)
		shape("Bag", 133, 236, 13, 20, honey, -9, 4, brown)
		oval("RightSleeve", 131, 201, 29, 19, ivory, -35, brown)
		oval("PointingArm", 149, 193, 30, 12, peach, -32, brown)
		oval("Fist", 169, 191, 14, 13, peach, -15, brown)
		oval("IndexFinger", 168, 187, 21, 5, peach, -33, brown)
		oval("Thumb", 168, 194, 9, 4, peach, 17, brown)
		oval("Hair", 75, 148, 70, 60, hair, -10, ink)
		oval("Face", 87, 155, 56, 54, peach, -14, brown)
		oval("Ear", 87, 193, 12, 12, peach, 0, brown)
		oval("EarBlush", 90, 196, 6, 5, rose)
		for _, lock in ipairs({{72,164,23,32,23},{78,152,21,39,48},{94,142,17,34,43},
			{105,146,14,33,-23},{120,145,14,29,-43},{132,148,10,25,-55}}) do
			oval("Fringe", lock[1], lock[2], lock[3], lock[4], hair, lock[5], brown)
		end
		oval("HairLight", 78, 159, 24, 4, honey, -38)
		for _, pos in ipairs({{105,177},{128,173}}) do
			local x, y = pos[1], pos[2]
			oval("Eye", x, y, 11, 14, white, -12, ink)
			oval("Iris", x + 3, y + 1, 8, 11, ink, -12)
			oval("Sparkle", x + 4, y + 2, 3, 4, white)
		end
		oval("Cheek", 102, 193, 8, 4, rose)
		oval("Smile", 119, 191, 13, 11, ink, -9)
		oval("Tongue", 121, 196, 9, 6, rose, -9)
		oval("Scarf", 90, 207, 53, 13, red, -8, ink)
		oval("ScarfFold", 95, 209, 41, 5, scarlet, -8)
		-- Corgi companion with cream muzzle and matching neckerchief.
		oval("Puppy", 32, 219, 43, 43, gold, 8, brown)
		oval("Chest", 40, 230, 30, 31, ivory)
		oval("Bandana", 24, 226, 51, 12, scarlet, 14, brown)
		for _, x in ipairs({29, 53}) do
			text("▲", x, 185, 22, 28, gold, brown, 1, x - 44)
			text("▲", x + 6, 193, 10, 12, rose)
		end
		oval("PuppyHead", 33, 198, 45, 34, gold, -9, brown)
		oval("Blaze", 53, 199, 11, 22, ivory, -26)
		oval("Muzzle", 43, 213, 37, 18, ivory, -9)
		for _, x in ipairs({49, 65}) do
			oval("PuppyEye", x, 209, 5, 7, ink)
			oval("Glint", x + 1, 210, 2, 2, white)
		end
		oval("Nose", 60, 215, 6, 4, ink)
		oval("PuppySmile", 59, 220, 8, 6, rose, -8, brown)
		oval("Grass", -24, 254, 266, 84, rgb("D0DF56"), 8)
		daisies()
		oval("Sunshine", -22, 252, 134, 34, rgb("FFE595"), 4)
		shape("Badge", 7, 243, 32, 14, plum, 0, 6)
		text("特集", 10, 244, 26, 12, white)
		text("ゆうきをだして", 8, 260, 94, 16, ink, ivory, 1)
		text("～きっとできるよ～", 20, 277, 70, 9, ink)
		return gui
	end
	if back then
		if not journey and not forest then
			for i = 0, 5 do
				oval("Cloud", i * 40 - 24, -19, 78, 51 + (i % 3) * 6, rgb("F8DFF1"))
				oval("Mist", i * 42 - 30, 219 + (i % 2) * 10, 80, 61, rgb("D9B9F1"))
			end
		end
		text(if journey or forest then "こどもの絵本" else "えほんの世界", 6, 7, 61, 14, plum, plum, 0.3)
		text(if journey or forest then "KODOMO NO EHON" else "Ehon no Sekai", 8, 21, 55, 8, plum)
		shape("Rule", 71, 15, 55, 1, plum)
		shape("Barcode", 135, 5, 59, 28, white, 0, 2)
		for i = 0, 9 do
			shape("Bar", 139 + i * 5, 8, if i % 3 == 0 then 3 else 2, 17, ink)
		end
		text("9 772941 002945", 136, 25, 57, 6, ink)
		if forest then
			shape("Branch", 150, 67, 70, 11, brown, 34, 4)
			for i = 0, 5 do
				oval("Canopy", 119 + 14*i, 60 - 5*i, 41, 30, leaf)
				oval("Leaves", 123 + 14*i, 48 - 4*i, 36, 29, rgb("B8D548"))
			end
			local feather = rgb("749BD1")
			oval("Tail", 21, 72, 20, 6, feather, -24, ink)
			oval("Bluebird", 29, 57, 32, 21, feather, -25, ink)
			oval("Belly", 34, 63, 25, 14, ivory, -24)
			oval("Head", 43, 47, 21, 20, feather, -10, ink)
			oval("Cheek", 48, 54, 16, 13, ivory)
			oval("Eye", 53, 56, 3, 3, ink)
			oval("Beak", 60, 59, 6, 3, gold, 0, brown)
			for i = 0, 2 do oval("Wing", 15 + 3*i, 51 + 5*i, 29 - 3*i, 8, feather, 35, rgb("414984")) end
			star(80, 47, 14, 7)
			star(11, 96, 16, -9)
			star(184, 125, 11, 12)
			star(12, 167, 13, 8)
			text("ゆめといっしょに、", 39, 102, 132, 23, plum, white, 1.2)
			text("はじめる", 65, 125, 78, 21, brown, white, 1.2)
			text("すてきな ものがたり！", 25, 146, 169, 23, brown, white, 1.2)
			oval("Flourish", 56, 176, 111, 4, violet, -5)
			oval("Field", -23, 236, 260, 90, rgb("C1DB54"), -6)
			oval("Path", 119, 239, 56, 7, ivory, -20)
			oval("Path", 119, 254, 70, 11, ivory, 18)
			for i = 0, 3 do oval("Pine", 86 + i * 14, 210 - i * 5, 12, 28 + i * 4, leaf) end
			shape("Cottage", 138, 204, 45, 25, ivory, 0, 1, brown)
			shape("Chimney", 141, 188, 7, 18, honey)
			shape("Roof", 136, 195, 49, 15, rgb("EE5960"), 6, 2, brown)
			text("▲", 129, 187, 37, 28, ivory, berry, 1.4)
			shape("Door", 144, 214, 9, 15, honey, 0, 2, brown)
			for _, x in ipairs({163,175}) do shape("Window", x, 215, 5, 7, blue, 0, 1, brown) end
			shape("Fence", 46, 244, 72, 3, honey, -5)
			for i = 0, 5 do shape("Post", 46 + i*14, 240 - i, 4, 12, peach, 0, 1, brown) end
			for _, p in ipairs({{0,231,17},{27,244,16},{12,261,25},{58,275,21},{113,273,15},{173,252,17}}) do
				strawberry(p[1], p[2], p[3], 18)
			end
			daisies()
			return gui
		end
		-- Striped airship with a suspended wooden gondola.
		oval("Tail", 176, 54, 21, 8, violet, -20, ink)
		for _, angle in ipairs({-29, 7, 28}) do
			shape("Rigging", 161 - angle * 0.55, 70, 0.9, 22, ink, angle)
		end
		oval("Balloon", 128, 43, 57, 36, violet, -12, ink)
		oval("Silk", 134, 43, 45, 36, ivory, -12)
		oval("Stripe", 143, 43, 27, 36, lilac, -12)
		oval("Highlight", 136, 48, 31, 5, white, -12).BackgroundTransparency = 0.48
		shape("Hull", 148, 88, 35, 15, honey, -12, 7, brown)
		shape("Rail", 145, 86, 39, 4, gold, -12, 2, brown)
		shape("Cabin", 171, 81, 8, 6, honey, -12, 1, brown)
		if journey then
			shape("Flagpole", 171, 36, 1, 12, brown, -10)
			oval("Flag", 171, 36, 15, 5, violet, 8, plum)
			star(13, 78, 20, -12)
			star(81, 42, 12, 6)
			star(182, 105, 10, -9)
			text("さあ、", 70, 96, 61, 24, ink, ink, 0.5)
			text("いっしょに", 46, 122, 114, 28, plum, plum, 0.6)
			text("夢の世界へ！", 34, 150, 147, 30, ink, ink, 0.6)
			oval("Flourish", 55, 184, 111, 4, violet, -5)
			star(12, 184, 16, 12)
			star(170, 189, 14, -12)
			daisies()
			return gui
		end
		star(27, 45, 18, -10)
		star(48, 75, 10, 12)
		star(106, 35, 11, 8)
		star(7, 108, 11, 8)
		text("さあ、", 70, 96, 61, 24, ink, ink, 0.45)
		text("ゆめ", 29, 117, 55, 29, plum, plum, 0.6)
		text("の世界へ", 83, 117, 91, 29, ink, ink, 0.6)
		text("出かけよう！", 41, 147, 127, 25, ink, ink, 0.5)
		oval("Flourish", 47, 176, 111, 3, violet, -4)
		star(12, 172, 16, -8)
		star(158, 169, 18, 10)
		star(73, 198, 12, -5)
		castle(118, 215)
		for i = 0, 6 do
			oval("Cloud", 34 * i - 21, 224 + (i % 3) * 6, 59, 50, ivory)
		end
		shape("Footer", 0, 268, 200, 32, plum)
		for _, side in ipairs({-1, 1}) do
			local x = if side < 0 then 9 else 99
			for i = 0, 3 do
				oval("Glow", 96 + side * (13 + i * 9), 211 + i * 5, 5, 55, sun, side * (14 + 9 * i))
			end
			shape("Binding", x - 3, 259, 95, 22, plum, -side * 6, 5, ink)
			for i = 0, 4 do
				shape("Pages", x + i, 254 - i * 2, 91 - i * 2, 21, if i == 4 then white else ivory,
					-side * (4 + i * 2), 6, honey, 0.5)
			end
		end
		oval("Booklight", 96, 228, 8, 45, white)
		shape("Ribbon", -6, 284, 215, 30, violet, -5, 3, plum)
		for i = 0, 19 do shape("Stitch", i * 11, 297 - i, 6, 0.7, lilac, -5) end
		star(5, 281, 14, 14)
		star(175, 269, 18, -6)
		star(184, 226, 12, 10)
	else
		local grass, leaf, moss = rgb("ADCA54"), rgb("65974A"), rgb("355E40")
		shape("Tree", -12, 8, 24, 142, brown, 14)
		for i = 0, 5 do oval("Leaves", i * 16 - 27, -10 + (i % 3) * 8, 52, 47, if i % 2 == 0 then moss else leaf) end
		for i = 0, 3 do oval("Cloud", i * 50 - 18, 70 + i * 7, 87, 43, ivory, -8).BackgroundTransparency = 0.32 end
		shape("IssueBand", 0, 0, 200, 21, plum)
		shape("Divider", 156, 0, 1, 21, lilac)
		text("友情・夢・勇気・成長", 10, 4, 98, 13, white)
		text("No.208", 159, 4, 38, 13, white)
		text("ゆめを", 26, 25, 73, 31, plum, white, 2.6, -4)
		text("かなえる", 98, 24, 91, 33, gold, white, 2.5, 4)
		text("かなえる", 98, 24, 91, 33, gold, orange, 0.7, 4)
		text("ちいさなヒーロー", 16, 54, 178, 33, plum, white, 2.6, 1)
		text("— Yume o Kanaeru Chiisana Hero —", 22, 86, 156, 9, ink)
		text("2026", 9, 96, 31, 13, plum)
		text("11", 9, 107, 31, 26, plum)
		text("月号", 12, 132, 26, 10, plum)
		shape("DateRule", 51, 99, 1, 35, plum)
		text("～ちいさな勇気が", 65, 100, 85, 13, ink, ink, 0.28)
		text("大きな夢をつなぐ～", 70, 114, 86, 13, ink, ink, 0.28)
		oval("Starlight", 130, 134, 58, 4, ivory, -22)
		star(165, 103, 31, 7)
		castle(164, 179)
		oval("Hills", 82, 198, 157, 60, leaf, -12)
		oval("Meadow", 74, 208, 164, 87, grass, -8)
		oval("Path", 158, 209, 33, 5, ivory, -27)
		oval("Path", 158, 223, 58, 11, ivory, 20)
		for i = 0, 5 do oval("Bush", -16 + i * 9, 152 + i * 9, 37, 40, if i % 2 == 0 then grass else leaf) end
		oval("Bank", -45, 244, 262, 95, rgb("F1DF87"), 8)
		-- Orange kitten with a bell and a white bib.
		oval("Tail", 8, 231, 30, 10, gold, -25, brown)
		oval("Cat", 23, 212, 36, 42, gold, -12, brown)
		oval("Bib", 35, 222, 20, 32, white, -12)
		for _, x in ipairs({15, 40}) do
			text("▲", x, 181, 21, 28, gold, brown, 1, x - 27)
			text("▲", x + 6, 189, 10, 12, rose)
		end
		oval("CatFace", 16, 193, 46, 33, gold, -8, brown)
		oval("Muzzle", 27, 205, 34, 19, white, -10)
		text("⌒  ⌒", 25, 199, 32, 14, brown, brown, 0.4, -8)
		text("ω", 38, 208, 12, 10, brown)
		oval("Nose", 41, 207, 4, 3, rose)
		shape("Collar", 26, 225, 30, 3, rgb("CA363B"), -4, 1)
		oval("Bell", 43, 224, 7, 7, sun, 0, brown)
		-- Seated hero, cape, raised hand and purple high-tops.
		local hair = rgb("75391F")
		oval("Cape", 50, 193, 67, 56, plum, -17, ink)
		oval("Sleeve", 99, 181, 41, 17, white, -31, ink)
		oval("Arm", 126, 169, 26, 12, peach, -44, brown)
		oval("Hand", 140, 160, 11, 12, peach, 0, brown)
		oval("Finger", 143, 156, 14, 4, peach, -46, brown)
		oval("Shirt", 74, 197, 42, 49, ivory, -10, ink)
		oval("Hair", 44, 137, 70, 64, hair, -12, ink)
		oval("Face", 57, 144, 61, 55, peach, -16, brown)
		oval("Ear", 53, 178, 13, 13, peach, 0, brown)
		for _, lock in ipairs({{40,153,26,37,23},{48,141,21,34,41},{63,132,19,35,42},{77,134,15,25,-30},{92,132,14,27,-46}}) do
			oval("Fringe", lock[1], lock[2], lock[3], lock[4], hair, lock[5], brown)
		end
		oval("HairLight", 53, 144, 26, 4, honey, -31)
		for _, eye in ipairs({{77,164},{100,157}}) do
			local x, y = eye[1], eye[2]
			oval("Eye", x, y, 12, 15, white, -20, brown)
			oval("Iris", x + 3, y, 8, 12, ink, -20)
			oval("Spark", x + 4, y + 1, 3, 4, white)
		end
		oval("Cheek", 75, 181, 9, 4, rose, -12)
		oval("Smile", 94, 177, 12, 10, brown, -19)
		oval("Tongue", 97, 182, 8, 5, rose, -19)
		oval("Hood", 61, 194, 45, 15, violet, 8, plum)
		star(92, 195, 12, 8)
		oval("Shorts", 70, 228, 58, 27, brown, -10, ink)
		for _, leg in ipairs({{112,212},{86,219}}) do
			local x, y = leg[1], leg[2]
			oval("Knee", x, y, 25, 40, peach, -30, brown)
			oval("Sock", x + 13, y + 20, 16, 21, white, -32, ink)
			oval("Sole", x + 14, y + 32, 36, 15, white, 9, ink)
			oval("Sneaker", x + 13, y + 28, 29, 15, violet, 8, plum)
			oval("Toe", x + 35, y + 34, 14, 10, white, 12)
			for i = 0, 2 do shape("Lace", x + 21 + i * 3, y + 31 + i, 1, 6, white, 23) end
		end
		oval("Sleeve", 65, 206, 16, 27, white, 22, ink)
		oval("Arm", 72, 224, 28, 11, peach, -7, brown)
		oval("Hand", 92, 222, 12, 12, peach, 0, brown)
		shape("Badge", 7, 249, 32, 14, plum, 0, 6)
		text("特集", 10, 250, 26, 12, white)
		text("ゆめへのいっぽ", 8, 264, 88, 15, ink, ivory, 0.8)
		text("～きっとできるよ～", 17, 281, 66, 8, ink)
		shape("Ribbon", 84, 286, 134, 40, violet, -15, 2, white, 2)
		shape("Trim", 86, 291, 131, 2, ivory, -15)
		star(164, 282, 12, 12)
		star(185, 277, 9, 5)
	end
	return gui
end

-- Stored copies use lightweight print in BookResolution. Only full editions reach here.
local templates = {}
local decorated = {}

local function removeArt(book)
	local covers = decorated[book]
	if not covers then return end
	decorated[book] = nil
	for _, cover in ipairs(covers) do cover:Destroy() end
end

local function refresh(book, eye)
	if not book:IsDescendantOf(workspace) or book.Transparency == 1 then
		removeArt(book)
		return
	end
	local distance = (book.Position - eye).Magnitude
	if decorated[book] then
		if distance > 60 then removeArt(book) end
		return
	end
	local source = book:GetAttribute("CoverSource")
	if distance > 55 or not source then return end
	if not templates[source] then
		templates[source] = {draw(Enum.NormalId.Front, source), draw(Enum.NormalId.Back, source)}
		for _, template in ipairs(templates[source]) do BookPrint.prepare(template) end
	end
	local covers = {templates[source][1]:Clone(), templates[source][2]:Clone()}
	decorated[book] = covers
	for _, cover in ipairs(covers) do
		cover.Archivable = false
		cover.Parent = book
	end
end

tags:GetInstanceRemovedSignal(tag):Connect(removeArt)
tags:GetInstanceAddedSignal(tag):Connect(function(book)
	local camera = workspace.CurrentCamera
	if camera then refresh(book, camera.CFrame.Position) end
end)
while script.Parent do
	local camera = workspace.CurrentCamera
	if camera then
		local eye = camera.CFrame.Position
		local start = os.clock()
		for _, book in ipairs(tags:GetTagged(tag)) do
			if book:HasTag(tag) then refresh(book, eye) end
			if os.clock() - start >= 0.002 then
				task.wait()
				start = os.clock()
			end
		end
	end
	task.wait(0.35)
end
