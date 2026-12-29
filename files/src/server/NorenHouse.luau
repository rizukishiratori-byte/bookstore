-- The south street runs along local +Z of Vacant 1, Square 4.
local V, C, R = Vector3.new, CFrame.new, CFrame.Angles
local rgb, M = Color3.fromRGB, Enum.Material
local ink, cedar, oak = rgb(44,32,29), rgb(99,66,47), rgb(165,111,74)
local sand, paper, glass = rgb(197,168,128), rgb(231,222,193), rgb(94,132,136)
local tile, rim, stone = rgb(62,72,78), rgb(99,113,119), rgb(153,149,139)

return function(floor)
	local model = Instance.new("Model")
	model.Name = "NorenHouse"
	local base = floor.CFrame*C(0,floor.Size.Y/2,0)
	floor.Material, floor.Color = M.Pebble, rgb(133,128,114)
	local function part(name,size,frame,color,material,solid,shape)
		local p = Instance.new(if shape=="gable" then "WedgePart" else "Part")
		if shape and shape~="gable" then p.Shape = shape end
		p.Name, p.Size, p.CFrame = name,size,base*frame
		p.Anchored, p.CanTouch = true,false
		p.CanCollide, p.CanQuery = solid==true,solid==true
		p.CastShadow = size.X*size.Y*size.Z > .2
		p.Color, p.Material = color,material or M.Wood
		p.Parent = model
		return p
	end
	local function box(name,x,y,z,w,h,d,color,material,solid)
		return part(name,V(w,h,d),C(x,y,z),color,material,solid)
	end
	local function lattice(x,y,z,w,h,count,color)
		for i=1,count do
			box("Vertical slat",x+w*((i-.5)/count-.5),y,z,.115,h,.12,color)
		end
	end
	local function glow(x,y,z)
		local bulb = part("Paper globe",V(.87,.92,.87),C(x,y,z),rgb(255,202,128),M.Neon,false,Enum.PartType.Ball)
		local light = Instance.new("PointLight")
		light.Color,light.Range,light.Brightness = bulb.Color,7,.74
		light.Parent = bulb
	end

	-- Deep porch with an offset entry behind the noren.
	box("Plinth",0,.34,-1.5,22,.68,17,stone,M.Slate,true)
	box("Ground floor",0,4.84,-1.5,22,8.32,17,ink,M.Wood,true)
	box("Porch",0,.25,9,22,.5,4,stone,M.Concrete,true)
	box("Timber threshold",6.5,.59,7.55,4.7,.18,1.1,oak)
	for _,x in ipairs({-9.9,-2.7,4.18,8.85,10.55}) do
		box("Porch post",x,4.59,7.32,.29,8.18,.48,cedar,M.Wood,true)
	end
	for _,x in ipairs({-6.3,.74}) do
		box("Shadow panel",x,3.88,7.06,6.7,6.4,.12,rgb(52,49,45))
		box("Transom",x,7.63,7.08,6.68,.94,.16,paper,M.SmoothPlastic)
		lattice(x,4.4,7.24,6.61,7.46,18,cedar)
		for _,y in ipairs({1,3.9,7.06,8.2}) do box("Cross rail",x,y,7.4,6.76,.17,.2,ink) end
	end
	box("Sliding door",6.5,4.13,7.1,4.32,6.9,.2,cedar)
	box("Door inset",6.5,4.4,7.26,3.95,5.9,.12,ink)
	lattice(6.5,4.4,7.4,3.9,5.9,11,oak)
	box("Door pull",8.13,3.72,7.55,.12,.95,.16,rim,M.Metal)
	box("Porch beam",0,8.32,9.8,22.4,.5,.48,ink)
	for _,s in ipairs({-1,1}) do
		box("Porch end",s*10.77,4.42,9,.46,7.84,4,stone,M.Concrete,true)
		box("End cap",s*10.77,8.47,9,.59,.26,4.2,ink)
	end
	-- Two fabric drops with stitched hems and a small indigo crest.
	box("Curtain rod",6.5,7.94,10,5.36,.12,.14,oak)
	for _,x in ipairs({5.32,7.68}) do
		box("Linen noren",x,5.92,10,2.3,3.92,.07,rgb(221,230,232),M.Fabric)
		box("Hem",x,4.03,10.05,2.3,.07,.04,rgb(175,190,196),M.Fabric)
	end
	local indigo = rgb(47,66,79)
	for i=-1,1 do
		part("Crest petal",V(.18,.48,.035),C(8.31,4.84,10.06)*R(0,0,i*math.pi/3),indigo,M.SmoothPlastic,false,Enum.PartType.Ball)
	end
	glow(6.5,8.15,8.54)
	for _,x in ipairs({-10.41,-6.9,-3.4,.1,3.62,9.38,10.45}) do
		box("Fence post",x,2.45,11.22,.24,4.7,.3,cedar,M.Wood,true)
		box("Metal shoe",x,.29,11.22,.28,.42,.34,tile,M.Metal)
	end
	for _,y in ipairs({.68,2.61,4.68}) do
		box("Lattice rail",-3.4,y,11.22,13.8,.2,.21,cedar,M.Wood,true)
		box("Short rail",9.9,y,11.22,.84,.2,.21,cedar)
	end
	lattice(-3.4,2.66,11.43,13.92,3.84,32,oak)
	lattice(9.9,2.66,11.43,.94,3.84,3,oak)

	-- Recessed upper window, with plaster around the opening.
	box("Upper shell",0,12.72,-2.5,21,7.44,15,sand,M.Concrete,true)
	box("Window shadow",0,12.94,5.06,14,4.36,.12,ink)
	box("Apron",0,9.96,6,21,1.92,2,sand,M.Concrete,true)
	box("Header",0,15.74,6,21,1.36,2,sand,M.Concrete,true)
	box("Belt",0,9.67,7.15,21.5,.38,.3,ink)
	for _,s in ipairs({-1,1}) do
		box("Window cheek",s*8.75,12.99,6,3.5,4.14,2,sand,M.Concrete,true)
		box("Sash",s*5.19,12.99,6.86,3.62,4.14,.24,ink)
		box("Blue glass",s*5.19,13.12,7.02,3.31,3.48,.08,glass,M.Glass)
		box("Mullion",s*5.19,13.12,7.11,.09,3.48,.1,ink)
		box("Corner beam",s*10.47,12.66,7.08,.25,7.32,.22,ink)
	end
	box("Window seat",0,10.96,6.25,14,.16,2.56,cedar)
	box("Center post",0,13.05,6.9,.16,4,.19,cedar)
	box("Pendant cord",-.95,14.36,5.95,.05,1.4,.05,ink)
	glow(-.95,13.54,5.95)
	box("Screen backing",-8.48,11.32,7.9,4.01,3.25,1.47,cedar)
	lattice(-8.48,11.35,8.74,4.08,3.65,15,oak)

	local function roof(w,y,z,run,drop)
		local len = math.sqrt(run*run+drop*drop)
		local f = C(0,y-drop/2,z+run/2)*R(math.atan(drop/run),0,0)
		part("Tile bed",V(w,.27,len),f,tile,M.Slate,true)
		part("Soffit",V(w-.27,.25,len),f*C(0,-.26,0),ink)
		for i=-13,13 do
			part("Kawara",V(len,.24,.24),f*C(i*(w-.3)/26,.16,0)*R(0,math.pi/2,0),rim,M.Slate,false,Enum.PartType.Cylinder)
		end
		for i=1,math.floor(len) do
			part("Tile joint",V(w,.08,.12),f*C(0,.17,i-len/2),rim,M.Slate)
		end
		box("Rain gutter",0,y-drop-.2,z+run,w+.24,.24,.27,tile,M.Metal)
	end
	roof(23.5,10,7.32,4.8,1.12)
	roof(24,18.8,-1.5,10.8,2.27)
	roof(24,18.8,-1.5,-10.8,2.27)
	box("Ridge",0,18.99,-1.5,24.32,.55,.62,tile,M.Slate)
	box("Rain pipe",11.18,4.31,11.97,.22,8.62,.22,tile,M.Metal)
	for _,s in ipairs({-1,1}) do
		for _,d in ipairs({-1,1}) do
			part("Gable",V(.25,2.2,8.5),C(s*10.37,17.52,-1.5+4.25*d)*R(0,if d>0 then math.pi else 0,0),sand,M.Concrete,true,"gable")
		end
		for _,y in ipairs({4.8,12.9}) do
			local side = C(s*(if y<9 then 11.11 else 10.61),y,-1.5)*R(0,s*math.pi/2,0)
			part("Side frame",V(6,3.9,.22),side,ink)
			for i=-1,1 do part("Pane",V(1.78,3.54,.1),side*C(i*1.92,0,.16),paper,M.SmoothPlastic) end
			part("Hood",V(6.54,.22,1.05),side*C(0,2.06,.34),tile,M.Slate)
			box("Rear frame",s*4.9,y,-10.12,6.6,4,.24,ink)
			for _,i in ipairs({-1,1}) do box("Rear sash",s*4.9+i*1.57,y,-10.3,2.94,3.6,.12,glass,M.SmoothPlastic) end
		end
		box("Side rail",s*10.79,8.99,-1.5,.68,.28,17,ink)
	end

	-- Stone entry, gravel alleys and a private tea terrace.
	for i=0,2 do
		box("Entry paving",6.5,.12,11.84+i*1.65,5.42,.24,1.59,stone,M.Concrete,true)
	end
	box("Rear deck",0,.49,-11.68,15,.98,3.32,cedar,M.WoodPlanks,true)
	box("Deck step",0,.245,-13.89,5,.49,1.1,stone,M.Slate,true)
	box("Rear wall",0,2.27,-15.5,31.4,4.54,.4,sand,M.Concrete,true)
	box("Wall coping",0,4.69,-15.5,31.65,.3,.74,tile,M.Slate)
	for _,s in ipairs({-1,1}) do
		box("Garden wall",s*15.5,1.9,-2.65,.4,3.8,25.3,cedar,M.WoodPlanks,true)
		box("Coping",s*15.5,3.93,-2.65,.67,.26,25.3,tile,M.Slate)
		for i=0,9 do
			box("Paver",s*13.24,.085,11.65-i*2.79,2.72,.17,2.55,stone,M.Slate,true)
		end
		for i=0,2 do
			local x = s*(8.9+i*.94)
			part("Azalea",V(2.3,2.8-i*.45,2.2),C(x,1,-12.2),rgb(65,97+i*8,56),M.Grass,false,Enum.PartType.Ball)
		end
	end
	box("Planter",-12.9,.55,14.21,3.86,1.1,2.68,stone,M.Slate,true)
	box("Trunk",-12.9,3.25,14.21,.39,4.3,.39,cedar)
	for i=0,2 do
		part("Clipped evergreen",V(4-i*.54,2.8,3),C(-12.9+math.sin(i*4)*.51,2.1+i*2.12,14.21),
			rgb(47,92+i*9,54),M.Grass,false,Enum.PartType.Ball)
	end
	model.Parent = floor.Parent
end
