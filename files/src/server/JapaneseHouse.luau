-- Vacant 1, Square 2. The garden gate faces the side street.
local V, C, R = Vector3.new, CFrame.new, CFrame.Angles
local rgb, mat = Color3.fromRGB, Enum.Material
local wood, plaster, slate = mat.Wood, mat.SmoothPlastic, mat.Slate
local ink, cedar, oak = rgb(52,34,31), rgb(103,58,39), rgb(152,94,59)
local cream, paper, glass = rgb(228,208,172), rgb(255,225,177), rgb(68,74,77)
local tile, edge, stone = rgb(54,58,67), rgb(86,89,96), rgb(124,117,105)
local moss, leaf = rgb(83,105,58), rgb(57,90,58)

return function(lot)
	local house = Instance.new("Model")
	house.Name = "Vacant1JapaneseHouse"
	local origin = lot.CFrame * C(0, lot.Size.Y / 2, 0) * R(0, math.pi, 0)
	-- Scale about the ground plane so the garden stays level with the street.
	local scale = math.min(lot.Size.X / 66, lot.Size.Z / 64)
	local gateLift = math.max(0, 6.5 / scale - 7.72)
	-- Extend the two stories between their beams, keeping the steps and roof pitches intact.
	local lowerRise, upperRise = 6, 5
	local outdoorHeight = 1 + (lowerRise + upperRise) / 26.94
	local heightFactor, anchorY = 1, 0
	local function raised(point)
		return V(point.X, anchorY + (point.Y-anchorY)*heightFactor, point.Z)
	end
	local function storyHeight(y)
		return y + lowerRise * math.clamp((y-2)/8, 0, 1)
			+ upperRise * math.clamp((y-12.5)/7.5, 0, 1)
	end
	local random = Random.new(610)
	local group
	local function section(name)
		group = Instance.new("Model")
		group.Name = name
		group.Parent = house
	end
	local function part(name, size, frame, color, material, solid, shape)
		if group.Name == "Cedar frame" or group.Name == "Shoji and balcony" then
			local bottom = storyHeight(frame.Y - size.Y/2)
			local top = storyHeight(frame.Y + size.Y/2)
			size = V(size.X, top-bottom, size.Z)
			frame += V(0, (top+bottom)/2 - frame.Y, 0)
		elseif group.Name == "Kawara roofs" then
			frame += V(0, if frame.Y < 16 then lowerRise else lowerRise + upperRise, 0)
		end
		local p = Instance.new(if shape == "Gable" then "WedgePart" else "Part")
		if shape and shape ~= "Gable" then p.Shape = shape end
		p.Name, p.Size, p.CFrame = name, size, origin * frame
		p.Anchored, p.CanTouch = true, false
		p.CanCollide, p.CanQuery = solid == true, solid == true
		p.Color, p.Material = color, material or wood
		p.CastShadow = size.X * size.Y * size.Z > .45
		p.Parent = group
		return p
	end
	local function box(name, x,y,z, w,h,d, color, material, solid)
		return part(name,V(w,h*heightFactor,d),C(raised(V(x,y,z))),color,material,solid)
	end
	local function rod(name, a,b, diameter, color, material)
		a,b = raised(a),raised(b)
		local frame = CFrame.lookAt((a+b)/2,b, if a.X == b.X and a.Z == b.Z then Vector3.zAxis else Vector3.yAxis)
		return part(name,V((b-a).Magnitude,diameter,diameter),frame * R(0,math.pi/2,0),
			color,material,false,Enum.PartType.Cylinder)
	end
	local function oval(name, pos, size, color, material)
		return part(name,V(size.X,size.Y*heightFactor,size.Z),C(raised(pos)) * R(0,random:NextNumber(0,math.pi),0),color,material,false,Enum.PartType.Ball)
	end

	section("Cedar frame")
	box("Stone footing",0,.74,-5,34.5,1.48,24.5,stone,slate,true)
	box("Plaster walls",0,11,-5,34,19,24,cream,plaster,true)
	for _,y in ipairs({1.6,10.6,12,20.35}) do
		box("Ring beam",0,y,-5,34.6,.48,24.6,ink)
	end
	for _,x in ipairs({-17,-10,-4,4,10,17}) do
		box("Front post",x,11,7.2,.48,19.4,.55,ink)
		box("Rear post",x,11,-17.12,.42,19.4,.38,ink)
	end
	for _,side in ipairs({-1,1}) do
		for _,z in ipairs({-15,-9,-3,3}) do
			box("Side post",side*17.1,11,z,.32,19.2,.42,cedar)
		end
		part("Gable",V(34,4.6,12),C(0,22.8,-5+side*6) * R(0,if side==1 then math.pi else 0,0),cream,plaster,true,"Gable")
		box("King post",side*17.1,22.6,-5,.33,4.7,.55,ink)
		for _,y in ipairs({6,16}) do
			for _,z in ipairs({-12,0}) do
				local f = C(side*17.22,y,z) * R(0,side*math.pi/2,0)
				part("Side frame",V(4.6,5.5,.3),f,ink)
				part("Rice paper",V(4.1,5,.16),f*C(0,0,.2),paper,plaster)
				for i=-1,1 do
					part("Side lattice",V(.13,5,.15),f*C(i,0,.32),cedar)
				end
				part("Crosspiece",V(4.1,.18,.15),f*C(0,0,.32),cedar)
			end
		end
	end

	-- Vertical battens and recessed paper panels on the sliding doors.
	local function screen(x,y,z,w,h,backing,door)
		local dir = if z > 0 then 1 else -1
		box("Recess",x,y,z,w,h,.24,ink)
		box("Screen",x,y,z+dir*.15,w-.46,h-.44,.1,backing,plaster)
		local count = math.ceil(w/1.65)
		for i=1,count-1 do
			box("Kumiko",x+w*(i/count-.5),y,z+dir*.26,.11,h-.26,.13,cedar)
		end
		for i=1,4 do
			box("Kumiko",x,y+h*(i/5-.5),z+dir*.28,w-.3,.105,.14,cedar)
		end
		if door then
			box("Lower door panel",x,y-h/2+1,z+dir*.32,w-.4,1.65,.2,oak)
			box("Door stile",x,y,z+dir*.42,.24,h,.24,ink)
			box("Brass pull",x+.39,y-.6,z+dir*.47,.12,.86,.12,rgb(201,153,83),mat.Metal)
		end
	end
	section("Shoji and balcony")
	screen(0,6,7.22,8,8.4,glass,true)
	for _,s in ipairs({-1,1}) do
		screen(s*7,6,7.16,5.65,8.3,paper,true)
		screen(s*13.5,6,7.16,6.55,8.3,glass,false)
		screen(s*5,16,7.18,9.7,7.6,paper,false)
		screen(s*6,6,-17.25,8,8,glass,true)
		screen(s*6,16,-17.25,8,6,paper,false)
		box("Storm shutter",s*13.55,16.1,7.2,6.5,7.8,.36,cedar)
		for i=-5,5 do
			box("Shutter rib",s*13.55+i*.54,16.1,7.45,.16,7.7,.2,ink)
		end
	end
	box("Balcony",0,12.15,8.1,23,.44,2.7,cedar,wood,true)
	for i=-13,13 do
		box("Baluster",i*.84,13.9,9.3,.14,3.25,.17,ink)
	end
	for _,y in ipairs({12.6,15.42}) do
		box("Hand rail",0,y,9.3,22.8,.24,.32,ink)
		for _,s in ipairs({-1,1}) do
			box("Return rail",s*11.15,y,8.3,.23,.24,2.2,ink)
		end
	end
	box("Engawa",0,1.32,9.2,35,.52,4.35,cedar,mat.WoodPlanks,true)
	for _,x in ipairs({-16,-8,0,8,16}) do
		box("Veranda pier",x,.53,10.8,.95,1.06,.95,stone,slate,true)
	end
	for _,x in ipairs({-16,-9,9,16}) do
		box("Veranda post",x,5.8,10.8,.46,8.5,.46,ink,wood,true)
	end
	for i=1,2 do
		box("Granite step",0,i*.26,14.3-i*1.18,9-i,i*.52,1.54,stone,slate,true)
	end

	section("Kawara roofs")
	-- The shallow lower courses flare outward below the steeper main pitch.
	local function pitch(width, y,z, drop,run, trim)
		local length = math.sqrt(drop*drop+run*run)
		local f = C(0,y-drop/2,z+run/2) * R(math.atan(drop/run),0,0)
		part("Rafter bed",V(width-.22,.48,length),f*C(0,-.26,0),ink)
		part("Tile field",V(width,.28,length+.16),f,tile,slate,true)
		local n = math.floor(width/1.18)
		for i=0,n do
			local x = width*(i/n-.5)
			rod("Tile roll",f*V(x,.15,-length/2),f*V(x,.15,length/2),.26,edge,slate)
		end
		for i=1,math.floor(length/2) do
			part("Tile course",V(width,.08,.12),f*C(0,.16,i*1.9-length/2),edge,slate)
		end
		if trim then
			box("Eave beam",0,y-drop-.43,z+run,width+.4,.55,.42,ink)
			rod("Eave caps",V(-width/2,y-drop,z+run),V(width/2,y-drop,z+run),.46,edge,slate)
		end
	end
	for _,s in ipairs({-1,1}) do
		pitch(38,25.7,-5,4.8,s*12,false)
		pitch(38,20.9,-5+s*12,.72,s*3.6,true)
		pitch(37,11.95,-5+s*12,1.6,s*5,true)
		box("Ridge finial",s*18.6,26.28,-5,.65,1.32,1.2,edge,slate)
		for _,side in ipairs({-1,1}) do
			-- Raised verge and swept tile ends at the four roof corners.
			local bend = V(side*18.9,21.05,-5+s*12)
			local tip = V(side*18.9,20.84,-5+s*15.7)
			rod("Verge",V(side*18.9,25.91,-5),bend,.52,edge,slate)
			rod("Swept tip",bend,tip,.55,edge,slate)
			rod("Corner cap",V(side*16,20.2,-5+s*15.6),tip,.46,edge,slate)
		end
	end
	box("Ridge",0,25.93,-5,38,.65,1.1,tile,slate)
	rod("Ridge cap",V(-19.5,26.41,-5),V(19.5,26.41,-5),.55,edge,slate)

	section("Garden walls")
	-- Rebuild the sloping gate tiles from the taller posts before scaling the upright pieces.
	for _,s in ipairs({-1,1}) do
		pitch(14,(9.6+gateLift)*outdoorHeight,30,1.05*outdoorHeight,s*2.1,true)
	end
	heightFactor = outdoorHeight
	local rearZ, sideX, cornerWidth = -30, 30.6, 1.48
	local sideStart = rearZ + .55
	for _,s in ipairs({-1,1}) do
		-- Both runs terminate against the same corner post.
		local x = s*sideX
		box("Rear corner",x,3.5,rearZ,cornerWidth,7,1.1,ink,wood,true)
		box("Tile coping",x,5.94,(sideStart+31)/2,1.48,.48,31-sideStart,tile,slate)
		local start = sideStart
		for z=-20,30,10 do
			local finish = z-.3
			box("Side wall",x,3.6,(start+finish)/2,.8,4.2,finish-start,cream,plaster,true)
			box("Stone base",x,.75,(start+finish)/2,1,1.5,finish-start,stone,slate,true)
			box("Fence post",x,2.85,z,1.08,5.7,.6,ink,wood,true)
			start = z+.3
		end
		box("Street wall",s*18,1.68,30,25,3.36,.82,stone,slate,true)
		box("Fence cap",s*18,3.47,30,25.6,.33,1.18,tile,slate)
		for i=1,15 do
			box("Cedar picket",s*(5.3+i*1.57),4.4,30,.96,1.86,.26,cedar)
		end
		box("Fence rail",s*18,5.24,30,25.2,.24,.46,ink)
		box("Gate post",s*5.5,(8.5+gateLift)/2,30,.94,8.5+gateLift,.94,ink,wood,true)
		box("Gate footing",s*5.5,.7,30,1.36,1.4,1.36,stone,slate,true)
	end
	box("Gate lintel",0,8+gateLift,30,13,.56,.82,cedar)
	local innerEdge = sideX - cornerWidth/2
	box("Back coping",0,7.25,rearZ,sideX*2+cornerWidth,.5,1.6,tile,slate)
	local left = -innerEdge
	for x=-25,30,5 do
		local right = if x == 30 then innerEdge else x-.25
		box("Back wall",(left+right)/2,3.5,rearZ,right-left,7,.85,cedar,mat.WoodPlanks,true)
		if x < 30 then box("Back post",x,3.5,rearZ,.5,7,1.1,ink,wood,true) end
		left = x+.25
	end

	section("Courtyard and stepping stones")
	heightFactor = 1
	box("Entry gravel",0,.025,22,14,.05,19.8,rgb(165,150,129),mat.Pebble)
	for i=0,8 do
		local z = 14.9+i*2
		local split = .7*math.sin(i*2)
		for _,s in ipairs({-1,1}) do
			local w = 3.4-s*split
			box("Flagstone",split+s*(w/2+.05),.095,z,w,.19,1.86,
				if i%3==s+1 then stone else rgb(139,135,123),slate,true)
		end
	end
	-- Side path wraps around to a private gravel court behind the house.
	box("Dry garden",0,.03,-23.5,54,.06,11.7,rgb(191,178,153),mat.Pebble)
	local function step(x,z)
		part("Stepping stone",V(.22,2.55,3.2),C(x,.1,z)*R(0,random:NextNumber(-.4,.4),math.pi/2),
			stone,slate,true,Enum.PartType.Cylinder)
	end
	for i=1,6 do step(3+i*3,19+math.sin(i)) end
	for i=0,12 do step(22+math.sin(i*1.4)*.6,16-i*3) end
	for i=0,5 do step(20-i*3,-22+math.cos(i)) end
	box("Rear deck",0,.78,-18.7,21,1.56,3.4,cedar,mat.WoodPlanks,true)
	box("Rear step",5,.38,-21,5,.76,1.36,stone,slate,true)
	heightFactor = outdoorHeight
	oval("Pond",V(-9,.1,-24.6),V(8,.24,8),rgb(45,99,99),mat.Glass).Transparency = .14
	for i=1,13 do
		local angle = i*math.pi*2/13
		oval("Pond stone",V(-9+4*math.cos(angle),.25,-24.6+4*math.sin(angle)),
			V(2.4,random:NextNumber(.75,1.5),1.65),stone,slate)
	end
	for i=1,5 do
		oval("Lily pad",V(-9+math.cos(i)*2,.25,-24.5+math.sin(i)*2),V(.98,.09,.85),moss,mat.Grass)
	end

	section("Lanterns")
	local function lantern(x,y,z, hanging)
		-- Hanging lanterns extend downward from the veranda beam.
		anchorY = if hanging then y+2.1 else 0
		if hanging then
			rod("Hanger",V(x,y+1,z),V(x,y+2.1,z),.09,ink)
		else
			box("Lantern foot",x,.28,z,2,.56,2,stone,slate,true)
			box("Lantern stem",x,1.36,z,.78,2.2,.78,stone,slate,true)
		end
		local trim = if hanging then ink else stone
		local lamp = box("Lantern light",x,y,z,1.24,1.56,1.24,rgb(255,182,99),mat.Neon)
		for _,s in ipairs({-1,1}) do
			box("Lantern rim",x,y+s*.84,z,1.62,.22,1.62,trim,slate)
		end
		if not hanging then
			box("Stone cap",x,y+1.12,z,2.25,.38,2.25,stone,slate)
			oval("Finial",V(x,y+1.48,z),V(.73,.8,.73),stone,slate)
		end
		local glow = Instance.new("PointLight")
		glow.Color, glow.Range, glow.Brightness = lamp.Color, 9, .85
		glow.Parent = lamp
	end
	lantern(-5.5,7.6+lowerRise,10.6,true)
	lantern(5.5,7.6+lowerRise,10.6,true)
	lantern(6.6,3.22,24,false)
	lantern(-7,3.22,16,false)
	lantern(-2,3.22,-24,false)

	section("Maples and moss")
	anchorY = 0
	local function tree(x,z,scale,colors)
		local function at(a,b,c) return V(x,0,z)+V(a,b,c)*scale end
		local fork = at(-.8,5,0)
		rod("Trunk",at(0,0,0),fork,1.05*scale,ink)
		for i,tip in ipairs({at(-4,8,1),at(3.8,8.8,1.5),at(1,10,-3),at(-2,11,-1),at(.2,13,.5)}) do
			local elbow = fork:Lerp(tip,.57)+V(0,scale,0)
			rod("Branch",fork,elbow,.56*scale,cedar)
			rod("Twig",elbow,tip,.28*scale,ink)
			oval("Canopy",tip,V(7.8,3.4,6.5)*scale,colors[i%3+1],mat.Grass)
			oval("Leaf tips",tip+V(1,1.05,.2)*scale,V(5,2.25,5.5)*scale,colors[(i+1)%3+1],mat.Grass)
		end
	end
	local reds = {rgb(150,52,34),rgb(199,74,36),rgb(224,115,46)}
	local greens = {leaf,rgb(76,116,65),rgb(109,133,70)}
	tree(-15,20,1.17,reds)
	tree(24,23,.87,greens)
	tree(-22,-20,1,greens)
	tree(15,-24,.78,reds)
	for _,p in ipairs({V(-14,0,20),V(-23,0,12),V(-24,0,-3),V(15,0,16),V(24,0,24),
		V(13,0,26),V(-20,0,-22),V(13,0,-25),V(27,0,3),V(-13,0,27)}) do
		oval("Moss bank",p,V(8,1.3,7),moss,mat.Grass)
		for i=-1,1 do
			oval("Azalea",p+V(i*1.85,.92,math.sin(i*3)),V(3.4,random:NextNumber(2,4),3.4),greens[i+2],mat.Grass)
		end
		oval("Boulder",p+V(1,.4,-2),V(2.8,2.1,2),stone,slate)
	end
	for i=1,22 do
		local pos = C(random:NextNumber(-6,3),.21,random:NextNumber(15,28))
		part("Fallen leaf",V(.32,.04,.5),pos*R(0,i*1.2,0),reds[i%3+1],plaster)
	end
	house.WorldPivot = origin
	house:ScaleTo(scale)
	house.Parent = lot.Parent
end
