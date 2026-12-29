-- Vacant 1, Square 1. Local +Z opens onto the main sidewalk.
local V, C, R = Vector3.new, CFrame.new, CFrame.Angles
local rgb, M = Color3.fromRGB, Enum.Material
local beam, cedar, honey = rgb(48,32,28), rgb(99,64,48), rgb(163,103,62)
local iron, tile, ash = rgb(55,53,51), rgb(59,57,60), rgb(100,97,94)
local ivory, glass = rgb(227,218,198), rgb(119,138,145)

return function(floor)
	local model = Instance.new("Model")
	model.Name = "CedarMachiya"
	local base = floor.CFrame*C(0,floor.Size.Y/2,0)*R(0,-math.pi/2,0)
	floor.Material, floor.Color = M.Pebble, rgb(156,148,128)
	local function part(name, size, frame, color, material, solid, shape)
		local p = Instance.new("Part")
		if shape then p.Shape = shape end
		p.Name, p.Size, p.CFrame = name, size, base*frame
		p.Color, p.Material = color, material or M.Wood
		p.Anchored, p.CanTouch = true, false
		p.CanCollide, p.CanQuery = solid == true, solid == true
		p.CastShadow = size.X*size.Y*size.Z > .2
		p.Parent = model
		return p
	end
	local function box(name,x,y,z,w,h,d,color,material,solid)
		return part(name,V(w,h,d),C(x,y,z),color,material,solid)
	end
	local function boards(x,y,z,w,h,n)
		for i=1,n do
			box("Weatherboard",x,y-h/2+(i-.5)*h/n,z,w,h/n-.045,.14,
				if i%3==0 then rgb(117,76,54) else cedar)
		end
	end

	-- Recess the upper floor behind the tiled entrance canopy.
	box("Foundation",0,.49,0,21.4,.98,20.3,ash,M.Slate,true)
	box("Lower floor",0,4.89,0,21,7.82,20,beam,M.Wood,true)
	box("Upper floor",0,13.1,-2.65,19,8.6,14.7,cedar,M.WoodPlanks,true)
	boards(-5.55,4.82,10.07,9.7,7.66,10)
	boards(9.1,4.82,10.07,2.7,7.66,10)
	for _,x in ipairs({-10.4,-7.9,-5.5,-3.1,-.65,7.8,10.4}) do
		box("Post",x,4.89,10.24,.2,7.82,.2,beam)
	end
	for _,x in ipairs({1.5,5.6}) do
		box("Door frame",x,4.52,10.21,4.08,7.62,.32,cedar)
		box("Smoked glass",x,4.63,10.4,3.74,7.04,.1,rgb(57,59,59),M.SmoothPlastic)
		for i=-6,6 do
			box("Koshi slat",x+i*.282,4.62,10.51,.104,7.1,.13,honey)
		end
		for _,y in ipairs({1.02,4.03,8.12}) do
			box("Door rail",x,y,10.59,4,.32,.18,cedar)
		end
	end
	box("Brass latch",3.55,3.87,10.74,.18,.72,.15,rgb(201,151,80),M.Metal)
	box("Entry step",3.55,.45,11.42,9.2,.5,1.56,ivory,M.Concrete,true)

	-- A dark window recess with sliding panes and two visible pendant lights.
	box("Window shadow",-2,13.32,4.8,13,4.72,.22,rgb(34,29,26))
	for _,s in ipairs({-1,1}) do
		box("Upper cheek",s*9,13.1,5.8,1,8.6,2.2,cedar,M.WoodPlanks,true)
		box("Sash",-2+s*4.9,13.34,6.96,3.2,4.8,.22,beam)
		box("Pane",-2+s*4.9,13.34,7.1,2.89,4.45,.1,glass,M.Glass).Transparency = .22
		box("Pane rail",-2+s*4.9,13.25,7.2,3,.1,.12,cedar)
		for _,y in ipairs({4.8,13.1}) do
			local f = C(s*(if y<8 then 10.55 else 9.55),y,-2)*R(0,s*math.pi/2,0)
			part("Side frame",V(6.4,4,.24),f,beam)
			for i=-1,1 do
				part("Side pane",V(1.9,3.66,.1),f*C(i*2.06,0,.17),glass,M.SmoothPlastic)
			end
		end
	end
	box("Upper sill",0,10.91,5.97,19.24,.24,2.54,beam)
	box("Window header",0,15.85,5.99,19.24,.32,2.58,beam)
	box("White plaster",0,16.69,7,18.94,1.36,.2,ivory,M.SmoothPlastic)
	for _,x in ipairs({-9.3,-3.1,3.1,9.3}) do box("Beam",x,16.69,7.21,.27,1.36,.22,beam) end
	boards(0,9.93,7,18.9,1.76,4)
	boards(6.55,13.29,7,4,4.7,7)
	for i=-4,4 do box("Batten",i*2.27,9.97,7.15,.14,1.88,.18,beam) end
	for i=0,1 do
		local x,y = -2+i*.82,14.17-i*1.86
		box("Cord",x,(15.8+y)/2,5.98,.045,15.8-y,.045,iron,M.Metal)
		local lamp = part("Paper pendant",V(1.05,1.24,1.05),C(x,y,5.98),rgb(255,163,65),M.Neon,false,Enum.PartType.Ball)
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness = lamp.Color, 6, .8
		light.Parent = lamp
	end
	box("Projecting screen",6.8,12.42,7.69,4.52,2.94,.82,beam)
	for i=-8,8 do box("Screen slat",6.8+i*.26,12.42,8.18,.135,2.94,.16,honey) end
	for _,y in ipairs({10.85,13.99}) do box("Screen rail",6.8,y,8.1,4.64,.2,.38,cedar) end

	local function roof(width,y,z,run,drop)
		local len = math.sqrt(run*run+drop*drop)
		local f = C(0,y-drop/2,z+run/2)*R(math.atan(drop/run),0,0)
		part("Tile bed",V(width,.29,len),f,tile,M.Slate,true)
		part("Soffit",V(width-.2,.23,len),f*C(0,-.25,0),beam)
		for i=-12,12 do
			part("Round tile",V(len,.25,.25),f*C(i*(width-.3)/24,.16,0)*R(0,math.pi/2,0),
				ash,M.Slate,false,Enum.PartType.Cylinder)
		end
		for i=1,math.floor(len) do
			part("Tile course",V(width,.11,.1),f*C(0,.18,i-len/2),tile,M.Slate)
		end
		box("Gutter",0,y-drop-.18,z+run,width+.2,.24,.3,iron,M.Metal)
	end
	roof(23,10,7,5.2,1.47)
	roof(21.8,20,-1,10,2.35)
	roof(21.8,20,-1,-10,2.35)
	box("Roof ridge",0,20.25,-1,22.2,.52,.74,tile,M.Slate)
	for _,s in ipairs({-1,1}) do
		for _,dir in ipairs({-1,1}) do
			local gable = Instance.new("WedgePart")
			gable.Name, gable.Anchored, gable.Color = "Gable",true,ivory
			gable.Size = V(.26,2.45,8.5)
			gable.CFrame = base*C(s*9.4,18.625,-1+dir*4.25)*R(0,if dir>0 then math.pi else 0,0)
			gable.Parent = model
		end
	end
	box("Downpipe",10.76,4.3,10.48,.2,8.6,.2,iron,M.Metal)
	box("Aerial",1,21.65,-1,.065,3.3,.065,iron,M.Metal)
	box("Antenna arm",1,22.93,-1,3.6,.07,.07,iron,M.Metal)
	for i=-2,2 do box("Antenna fin",1+i*.73,22.98,-1,.05,.05,1.3,iron,M.Metal) end

	-- Street details and a stone path around the house.
	for i=-3,3 do box("Pavement",i*4,.1,12.8,3.96,.2,5.3,rgb(175,166,150),M.Concrete,true) end
	for i=0,7 do box("Side paving",13,.08,8.5-i*3,3.5,.16,2.83,ash,M.Slate,true) end
	box("Nameplate",-1.9,6.74,10.25,1.42,.64,.21,rgb(193,151,93),M.Metal)
	box("Letter box",-1.9,5.23,10.44,1.78,1.16,.72,iron,M.Metal)
	box("Mail slot",-1.9,5.42,10.84,1.55,.13,.08,ash,M.Metal)
	box("Fire cabinet",-9.45,1.84,10.92,1.22,3.28,1.3,rgb(176,38,27),M.Metal,true)
	box("Cabinet latch",-9.08,2,11.6,.1,.5,.08,ivory,M.Metal)
	box("Reed cover",-4.48,1.12,12.3,4.85,1.84,2.35,rgb(194,161,105),M.WoodPlanks,true)
	for i=-2,2 do box("Binding",-4.48+i*.94,1.15,12.3,.055,1.91,2.42,cedar) end
	for _,x in ipairs({-12.8,9.5}) do
		box("Planter",x,.83,11.8,1.92,1.26,1.85,cedar,M.Brick,true)
		for i=-1,1 do
			part("Shrub",V(1.53,2.8-math.abs(i),1.8),C(x+i*.65,2.18,11.8),rgb(83,112,60),M.Grass,false,Enum.PartType.Ball)
		end
	end
	-- Finish the street edge with a stone drain and the gas meter beside the cabinet.
	box("Kerb",0,.15,15.68,31.7,.3,.46,ash,M.Slate,true)
	for _,x in ipairs({-11,11}) do
		box("Drain",x,.22,15,3,.04,.72,iron,M.Metal)
		for i=-5,5 do box("Grate",x+i*.26,.26,15,.08,.04,.72,ash,M.Metal) end
	end
	for _,x in ipairs({-8.2,-6.95}) do
		box("Gas pipe",x,1.77,10.28,.14,3.14,.14,ash,M.Metal)
	end
	box("Gas meter",-7.57,2.56,10.63,1.34,1.21,.53,rgb(154,151,132),M.Metal)
	box("Meter dial",-7.57,2.78,10.91,.8,.29,.06,iron,M.Metal)
	box("Drain elbow",10.76,8.3,11.34,.21,.21,1.76,iron,M.Metal)

	-- The rear elevation faces the lane between the two rows of houses.
	box("Rear sill",0,8.83,-10.1,21.5,.36,.52,beam)
	box("Rear fascia",0,17.38,-10.06,19.4,.4,.44,beam)
	for _,s in ipairs({-1,1}) do
		box("Corner post",s*10.42,4.79,-10.06,.34,8.1,.33,cedar)
		box("Upper post",s*9.36,13.07,-10.06,.32,8.23,.35,beam)
		box("Side belt",s*10.48,8.79,.05,.47,.35,19.94,cedar)
		box("Side fascia",s*9.49,17.36,-1.38,.32,.38,16.92,beam)
		for _,z in ipairs({-8.7,3.9}) do
			box("Side post",s*10.52,4.9,z,.23,7.56,.26,cedar)
			box("Upper stud",s*9.54,13.1,z,.2,8,.25,beam)
		end
		for _,y in ipairs({4.8,13.1}) do
			local x = s*(if y<8 then 10.78 else 9.78)
			box("Window ledge",x,y-2.08,-2,.63,.19,6.85,cedar)
			box("Window hood",x,y+2.15,-2,1.03,.2,7.12,tile,M.Slate)
		end
	end
	local function rearScreen(x,y,w,h,door)
		box("Recess",x,y,-10.08,w,h,.16,beam)
		for _,s in ipairs({-1,1}) do
			local center = x+s*w/4
			box("Paper screen",center,y,-10.24,w/2-.32,h-.42,.16,ivory,M.SmoothPlastic)
			box("Screen stile",center,y,-10.37,.11,h-.2,.1,cedar)
			if door then box("Kick panel",center,y-h/2+.96,-10.49,w/2-.16,1.7,.14,cedar) end
		end
		local firstRail = if door then 2 else 1
		for i=firstRail,4 do box("Lattice",x,y-h/2+i*h/5,-10.47,w-.28,.1,.1,cedar) end
		box("Sill",x,y-h/2,-10.33,w+.42,.21,.58,cedar)
	end
	rearScreen(0,4.56,9,7.18,true)
	for _,x in ipairs({-5,5}) do rearScreen(x,13.1,6.6,4.4,false) end
	box("Rear awning",0,8.35,-11.05,13,.24,2.3,tile,M.Slate)
	box("Engawa",0,.79,-11.43,11.5,.42,2.56,cedar,M.WoodPlanks,true)
	for _,x in ipairs({-5,0,5}) do box("Pier",x,.29,-12.21,.58,.58,.58,ash,M.Slate,true) end
	box("Step",0,.25,-13.27,4.6,.5,1.12,ash,M.Slate,true)

	-- Keep both side passages open to the street. Corner posts join the three walls.
	local sand = rgb(190,166,129)
	box("Rear garden wall",0,2.25,-15.5,30.5,4.5,.33,sand,M.WoodPlanks,true)
	box("Rear coping",0,4.63,-15.5,31.7,.26,.79,tile,M.Slate)
	for x=-10,10,5 do box("Garden stud",x,2.25,-15.25,.2,4.5,.17,beam) end
	for _,s in ipairs({-1,1}) do
		box("Corner",s*15.5,2.25,-15.5,.5,4.5,.5,beam,M.Wood,true)
		box("Alley wall",s*15.5,1.85,-2.5,.32,3.7,25.5,sand,M.WoodPlanks,true)
		box("Alley coping",s*15.5,3.82,-2.5,.76,.24,25.5,tile,M.Slate)
		for i=0,4 do box("Fence trim",s*15.26,1.85,10-i*5,.16,3.7,.25,cedar) end
		for i=0,3 do
			box("Garden stone",s*(3.5+i*2.15),.09,-13.89,2.02,.18,1.83,ash,M.Slate,true)
		end
	end
	for i=0,8 do
		part("Stepping stone",V(.2,2.1,2.4),C(-12.6+math.sin(i)*.25,.1,8.5-i*2.68)
			*R(0,i*.36,math.pi/2),ash,M.Slate,true,Enum.PartType.Cylinder)
	end

	local function oval(name,x,y,z,w,h,d,color,material)
		return part(name,V(w,h,d),C(x,y,z),color,material,false,Enum.PartType.Ball)
	end
	for _,s in ipairs({-1,1}) do
		local x = s*8.4
		oval("Moss",x,.26,-11.68,4.7,.84,2.36,rgb(87,108,54),M.Grass)
		oval("Boulder",x+s*1.04,.64,-11.83,1.37,1.34,1.49,ash,M.Slate)
		box("Lantern base",x,.8525,-11.65,.65,1.705,.65,ash,M.Slate,true)
		local lamp = box("Garden light",x,2.375,-11.65,.95,.92,.95,rgb(255,185,102),M.Neon)
		for _,y in ipairs({1.81,2.94}) do box("Lantern rim",x,y,-11.65,1.42,.21,1.42,tile,M.Slate) end
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness = lamp.Color,7,.68
		light.Parent = lamp
	end
	-- A clipped pine overhangs the stepping stones without narrowing the walkway.
	box("Pine trunk",-14.47,3.2,3,.51,6.4,.52,cedar)
	for i=0,2 do
		local y = 4.5+i*1.69
		local z = 3+math.sin(i*3.8)*1.5
		part("Bough",V(2.23,.27,.3),C(-13.65,y-.45,3)*R(0,0,.46),cedar)
		oval("Pine bough",-13.26,y,z,4.35-i*.42,1.85,4.18,rgb(47+i*9,83+i*8,55),M.Grass)
	end
	model.Parent = floor.Parent
end
