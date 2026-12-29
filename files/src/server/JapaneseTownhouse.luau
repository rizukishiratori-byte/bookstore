-- Vacant 1, Square 3. Local +Z faces the central road.
local V, C, R = Vector3.new, CFrame.new, CFrame.Angles
local rgb, M = Color3.fromRGB, Enum.Material
local timber, walnut, chestnut = rgb(53,39,34), rgb(93,61,45), rgb(155,83,45)
local grey, plaster, tile = rgb(119,108,91), rgb(223,207,174), rgb(52,57,64)
local iron, silver, stone = rgb(54,57,56), rgb(158,158,146), rgb(138,134,122)
local paper, blue = rgb(218,198,158), rgb(125,151,151)

return function(floor)
	local house = Instance.new("Model")
	house.Name = "Vacant1Townhouse"
	local origin = floor.CFrame * C(0,floor.Size.Y/2,0) * R(0,-math.pi/2,0)
	floor.Material = M.Pebble
	floor.Color = rgb(167,156,134)
	local group
	local function section(name)
		group = Instance.new("Model")
		group.Name, group.Parent = name, house
	end
	local function part(name, size, frame, color, material, solid, shape)
		local p = Instance.new(if shape == "gable" then "WedgePart" else "Part")
		if shape and shape ~= "gable" then p.Shape = shape end
		p.Name, p.Size, p.CFrame = name, size, origin * frame
		p.Anchored, p.CanTouch = true, false
		p.CanCollide, p.CanQuery = solid == true, solid == true
		p.CastShadow = size.X*size.Y*size.Z > .22
		p.Color, p.Material = color, material or M.Wood
		p.Parent = group
		return p
	end
	local function box(name,x,y,z,w,h,d,color,material,solid)
		return part(name,V(w,h,d),C(x,y,z),color,material,solid)
	end
	local function rod(a,b,d,color,material)
		local up = if a.X == b.X and a.Z == b.Z then Vector3.zAxis else Vector3.yAxis
		return part("Rod",V((b-a).Magnitude,d,d),CFrame.lookAt((a+b)/2,b,up)*R(0,math.pi/2,0),
			color,material or M.Metal,false,Enum.PartType.Cylinder)
	end
	local function disc(x,y,z,d,depth,color)
		return part("Disc",V(depth,d,d),C(x,y,z)*R(0,math.pi/2,0),color,M.Metal,false,Enum.PartType.Cylinder)
	end

	section("Street terrace")
	for row=1,3 do
		for col=1,8 do
			local tone = (row*3+col)%4*4
			box("Concrete slab",-18+col*4,.055,5.5+row*3,3.94,.11,2.94,
				rgb(164+tone,157+tone,144+tone),M.Concrete,true)
		end
	end
	box("Brick alley",12.35,.06,-2.75,5.8,.12,18.5,rgb(148,99,78),M.Brick,true)
	for i=0,6 do
		box("Slate paver",-12,.07,5.5-i*2.65,3.4,.14,2.36,stone,M.Slate,true)
	end
	box("Threshold",0,.24,7.16,16.8,.48,1.9,grey,M.Concrete,true)
	box("Granite plinth",0,.4,-2,18.3,.8,16.5,stone,M.Slate,true)

	section("Timber shell")
	-- Each floor has its own cladding, window spacing and trim.
	for level,finish in ipairs({
		{walnut,M.Wood}, {grey,M.WoodPlanks}, {rgb(151,128,99),M.WoodPlanks},
	}) do
		local y = 4.3+(level-1)*7.2
		box("Storey "..level,0,y,-2,18,7.2,16,finish[1],finish[2],true)
		box("Lintel",0,y+3.52,-2,18.45,.32,16.5,timber)
		for _,s in ipairs({-1,1}) do
			local f = C(s*9.08,y,-2)*R(0,s*math.pi/2,0)
			for _,x in ipairs({-3.6,3.6}) do
				local window = f*C(x,0,0)
				part("Side frame",V(3.6,3.67,.22),window,timber)
				part("Side screen",V(3.2,3.24,.1),window*C(0,0,.15),paper,M.SmoothPlastic)
				part("Mullion",V(.13,3.3,.12),window*C(0,0,.25),walnut)
				part("Sill",V(3.8,.17,.46),window*C(0,-1.85,.08),timber)
			end
		end
		box("Rear window",0,y,-10.1,10,3.9,.22,timber)
		for i=-1,1 do box("Rear panel",i*3.2,y,-10.25,3,3.5,.12,blue,M.SmoothPlastic) end
	end
	for _,s in ipairs({-1,1}) do
		for _,z in ipairs({-10,-2,6}) do
			box("Upright",s*8.96,11.46,z,.38,21.74,.46,timber)
		end
		box("Rain pipe",s*9.34,10.8,5.6,.19,21,.19,iron,M.Metal)
	end

	section("Sliding doors")
	box("Door recess",0,3.93,6.08,16.7,6.93,.27,timber)
	for i=1,4 do
		local x = (i-2.5)*4
		local color = if i<=2 then walnut else chestnut
		box("Cedar door",x,3.24,6.26,3.92,5.48,.22,color)
		box("Frosted pane",x,4.14,6.4,3.58,3.32,.1,if i<=2 then rgb(131,152,148) else rgb(93,112,104),M.SmoothPlastic)
		for j=1,4 do box("Screen bar",x,2.48+j*.66,6.51,3.62,.085,.12,timber) end
		for j=1,2 do box("Door rail",x,.72+j*.56,6.42,3.66,.085,.09,timber) end
		box("Transom",x,6.69,6.27,3.65,1.02,.13,if i==1 then paper else rgb(84,90,72),M.SmoothPlastic)
	end
	for i=-2,2 do box("Door stile",i*4,3.85,6.54,.22,6.89,.22,timber) end
	for _,s in ipairs({-1,1}) do
		box("Pull",s*.34,3.15,6.6,.11,.85,.12,rgb(193,151,82),M.Metal)
	end

	section("Upper windows")
	local function windows(y,width,colors)
		box("Deep reveal",0,y,6.07,width+.54,4.34,.23,timber)
		local w = width/#colors
		for i,color in ipairs(colors) do
			local x = (i-(#colors+1)/2)*w
			box("Sash",x,y,6.22,w-.16,3.88,.13,color,M.SmoothPlastic)
			box("Meeting rail",x,y+.42,6.33,w-.1,.1,.11,walnut)
			box("Glass reflection",x-w*.39,y,6.302,.1,3.78,.03,rgb(180,180,155),M.SmoothPlastic)
		end
		box("Window sill",0,y-2.2,6.27,width+.93,.23,.68,walnut)
	end
	windows(11.98,12.6,{rgb(169,148,111),paper,rgb(72,93,94),blue})
	windows(18.95,9.3,{blue,rgb(174,185,174),blue})
	for i=-6,6 do box("Baluster",i*.51,17.7,6.85,.065,1.4,.07,iron,M.Metal) end
	for _,y in ipairs({17,18.4}) do box("Rail",0,y,6.85,6.4,.12,.14,iron,M.Metal) end
	for _,s in ipairs({-1,1}) do
		box("Rail bracket",s*3.1,17,6.56,.12,.12,.64,iron,M.Metal)
		for i=1,7 do box("Weatherboard",s*6.87,16.22+i*.67,6.1,3.24,.075,.15,walnut) end
	end
	box("Condenser",-5.8,8.89,6.56,3.35,1.63,1.02,rgb(206,197,172),M.Metal)
	disc(-6.36,8.89,7.1,1.34,.09,iron)
	for i=-3,3 do
		box("Fan grille",-6.36+i*.17,8.89,7.17,.045,1.29,.04,silver,M.Metal)
		box("Vent",-4.81,8.89+i*.135,7.09,.76,.052,.04,grey,M.Metal)
	end
	rod(V(-4.2,8.85,6.69),V(-3.5,8.85,6.69),.13,iron)
	rod(V(-3.5,8.85,6.69),V(-3.5,9.85,6.69),.13,iron)

	section("Gabled tile roof")
	for _,s in ipairs({-1,1}) do
		part("Gable",V(16,3.6,9),C(s*4.5,24.1,-2)*R(0,-s*math.pi/2,0),plaster,M.SmoothPlastic,true,"gable")
		local f = C(s*5,24.16,-2)*R(0,0,-s*math.atan(.4))
		part("Roof",V(10.78,.36,18.6),f,tile,M.Slate,true)
		for i=-9,9 do
			rod(f*V(-5.39,.2,i),f*V(5.39,.2,i),.155,rgb(82,85,89),M.Slate)
		end
		part("Bargeboard",V(10.92,.39,.34),f*C(0,-.2,9.25),timber)
		box("Gable strut",s*3.65,23.42,6.12,.19,2.25,.22,timber)
	end
	rod(V(0,26.32,-11.54),V(0,26.32,7.54),.54,tile,M.Slate)
	box("Gable beam",0,22.36,6.2,18,.33,.3,timber)
	box("Attic vent",0,24.32,6.2,1.58,1.45,.32,timber)
	for i=-2,2 do box("Vent slat",0,24.32+i*.22,6.4,1.17,.09,.1,grey) end
	for _,y in ipairs({7.68,14.98}) do
		local f = C(0,y,7.04)*R(.25,0,0)
		part("Tile canopy",V(19,.24,2.55),f,tile,M.Slate,true)
		for i=-12,12 do
			rod(f*V(i*.76,.13,-1.28),f*V(i*.76,.13,1.28),.16,rgb(87,88,91),M.Slate)
		end
		box("Fascia",0,y-.47,8.25,19.24,.28,.28,timber)
		for _,x in ipairs({-8,-4,0,4,8}) do box("Rafter",x,y-.54,7,.19,.26,2,walnut) end
	end

	section("Courtyard")
	box("Rear fence",0,2.28,-15.35,31,4.56,.26,walnut,M.WoodPlanks,true)
	box("Fence cap",0,4.62,-15.35,31.4,.22,.57,timber)
	for x=-15,15,5 do box("Post",x,2.33,-15.35,.32,4.66,.42,timber) end
	for _,s in ipairs({-1,1}) do
		box("Side fence",s*15.45,1.82,-4.3,.26,3.64,21.8,grey,M.WoodPlanks,true)
		box("Side cap",s*15.45,3.7,-4.3,.53,.2,21.85,timber)
	end
	box("Bench",2,1.28,-13.72,6,.3,1.62,chestnut,M.Wood,true)
	for _,x in ipairs({0,4}) do box("Bench foot",x,.58,-13.72,.52,1.16,1.4,timber,M.Wood,true) end
	for _,pos in ipairs({V(10.6,0,8.9),V(13.3,0,8.9),V(-13,0,9),V(-9,0,-13),V(10,0,-13)}) do
		part("Clay pot",V(1.33,1.52,1.52),C(pos+V(0,.76,0))*R(0,0,math.pi/2),chestnut,M.Brick,true,Enum.PartType.Cylinder)
		for i=-1,1 do
			part("Shrub",V(1.5,2.4-math.abs(i)*.9,1.65),C(pos+V(i*.61,2.05,0))*R(0,0,-i*.36),
				if i==0 then rgb(56,96,61) else rgb(93,128,67),M.Grass,false,Enum.PartType.Ball)
		end
	end

	section("Parked bicycle")
	local function bike(x,y) return V(x-6,y+.12,9.8) end
	for _,x in ipairs({-1.68,1.68}) do
		local center = bike(x,1.16)
		local function rim(i)
			local angle = i*math.pi/8
			return center+V(math.cos(angle),math.sin(angle),0)*1.1
		end
		for i=1,16 do
			rod(rim(i-1),rim(i),.127,iron)
			if i%2==0 then rod(center,rim(i),.028,silver) end
		end
	end
	local rear,front,pedal = bike(-1.68,1.16),bike(1.68,1.16),bike(-.17,.95)
	local seat,head = bike(-.54,2.37),bike(1.14,2.38)
	for _,pair in ipairs({{rear,seat},{rear,pedal},{pedal,seat},{pedal,head},{seat,head},
		{front,head},{head,bike(.94,2.98)},{seat,bike(-.59,2.65)}}) do
		rod(pair[1],pair[2],.11,silver)
	end
	box("Saddle",-6.59,2.82,9.8,.79,.17,.42,timber)
	rod(bike(.94,2.98)-V(0,0,.46),bike(.94,2.98)+V(0,0,.46),.13,iron)
	disc(-6.17,1.07,9.85,.5,.13,iron)
	rod(pedal,bike(.08,.56)+V(0,0,.42),.09,iron)
	house.Parent = floor.Parent
end
