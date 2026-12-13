local Players = game:GetService("Players")
local GuiService = game:GetService("GuiService")
local ContentProvider = game:GetService("ContentProvider")
local ProximityPromptService = game:GetService("ProximityPromptService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local setTutorialStageEvent = ReplicatedStorage:WaitForChild("SetCleaningTutorialStage")
local bookProductUISoundEvent = SoundService:WaitForChild("BookProductUISoundRequest")

local CREAM = Color3.fromRGB(255, 247, 231)
local PAPER = Color3.fromRGB(255, 252, 245)
local INK = Color3.fromRGB(58, 43, 48)
local MUTED_INK = Color3.fromRGB(124, 101, 102)
local PLUM = Color3.fromRGB(129, 45, 78)
local PINK = Color3.fromRGB(238, 160, 185)
local GREEN = Color3.fromRGB(82, 126, 91)
local YEN_SYMBOL = utf8.char(165)
local bookPrices = {
	["Japan Life — Weekly Magazine"] = 2400,
	["Morning Sun Newspaper"] = 2400,
	["Tokyo Times"] = 3000,
	["Mainichi News"] = 4200,
}
local BOOK_PACK_QUANTITY = 12
local MAX_BOOK_ORDER_QUANTITY = 1200
local function getBookPackQuantity(item)
	return tonumber(item.PackQuantity) or BOOK_PACK_QUANTITY
end

local function getBookOrderTotal(item, quantity)
	local packQuantity = getBookPackQuantity(item)
	local packPrice = bookPrices[item.Name] or tonumber(item.Price) or 0
	return packPrice * (quantity / packQuantity)
end

local categories = {
	{
		Title = "Periodicals",
		Subtitle = "Dated & Regularly Printed",
		Unlock = {Free = true},
		Products = {
			{
				Name = "Japan Life — Weekly Magazine",
				Price = 2400,
				PackQuantity = 12,
				SellingPrice = 250,
				DisplayName = "Japan Life\n日本ライフ (Nihon Life)",
				CategoryTitle = "<b>Magazines</b> (雑誌 / <i>Zasshi</i>)",
				PreviewKind = "Magazine",
				ImageAssetId = "rbxassetid://97948252714949",
				CatalogTitle = "<b>Japan Life · Weekly Magazine</b><br/>日本ライフ (Nihon Life) · 週刊マガジン (Shūkan Magajin)",
				Title = "<b>Magazines</b> (雑誌 / <i>Zasshi</i>)",
				Description = "Glossy, colorful weekly or monthly booklets covering fashion, video games, anime news, cars, or local food spots.",
			},
			{
				Name = "Morning Sun Newspaper",
				Price = 2400,
				PackQuantity = 12,
				SellingPrice = 250,
				DisplayName = "Morning Sun Newspaper\n朝日新聞 (Asahi Shimbun)",
				CategoryTitle = "<b>Newspapers</b> (新聞 / <i>Shinbun</i>)",
				PreviewKind = "Newspaper",
				ImageAssetId = "rbxassetid://88547770033440",
				AdditionalProducts = {
					{
						Name = "Tokyo Times",
						Price = 3000,
						PackQuantity = 12,
						SellingPrice = 300,
						DisplayName = "Tokyo Times\n東京タイムズ (Tokyo Taimuzu)",
						ImageAssetId = "rbxassetid://77867205231204",
					},
					{
						Name = "Mainichi News",
						Price = 4200,
						PackQuantity = 12,
						SellingPrice = 350,
						DisplayName = "Mainichi News\n毎日新聞 (Mainichi Shimbun)",
						ImageAssetId = "rbxassetid://111973439578008",
					},
				},
				CatalogTitle = "<b>Choose Books!</b><br/>朝日新聞 (Asahi Shimbun)",
				Title = "<b>Newspapers</b> (新聞 / <i>Shinbun</i>)",
				Description = "Large, folded black-and-white newsprint sheets printed daily with current events, weather, sports scores, and business news.",
			},
		},
	},
	{
		Title = "Age-Specific & Format Categories",
		Subtitle = "By Size or Reader",
		Unlock = {YenPrice = 10000, ProductId = 3740873592},
		Products = {
			{
				Name = "Children's Books & Picture Books",
				Title = "<b>Children's Books & Picture Books</b> (児童書・絵本 / <i>Jidōsho / Ehon</i>)",
				Description = "Thin, colorful books with large text and big illustrations made for young kids and early readers.",
			},
			{
				Name = "Illustrated Encyclopedias",
				Title = "<b>Illustrated Encyclopedias</b> (図鑑 / <i>Zukan</i>)",
				Description = "Thick, hardcover reference books packed with labeled pictures of animals, insects, dinosaurs, trains, or space.",
			},
			{
				Name = "Study Guides & Textbooks",
				Title = "<b>Study Guides & Textbooks</b> (参考書・教科書 / <i>Sankōsho / Kyōkasho</i>)",
				Description = "School workbooks, dictionaries, and test-prep books used by students for studying.",
			},
			{
				Name = "Pocket Paperbacks",
				Title = "<b>Pocket Paperbacks</b> (文庫本・新書 / <i>Bunkobon / Shinsho</i>)",
				Description = "Small, cheap, lightweight books meant for reading on trains. Bunkobon hold stories, while Shinsho hold short educational topics.",
			},
		},
	},
	{
		Title = "Fiction & Literature Categories",
		Subtitle = "Story-Based Books",
		Unlock = {YenPrice = 15000, ProductId = 3740732160},
		Products = {
			{
				Name = "Manga",
				Title = "<b>Manga</b> (漫画 / <i>Manga</i>)",
				Description = "Japanese graphic novels and comic books told through black-and-white artwork and speech bubbles. They are grouped by target audience, such as action stories for teens or slice-of-life stories for adults.",
			},
			{
				Name = "Novels / Fiction",
				Title = "<b>Novels / Fiction</b> (小説 / <i>Shōsetsu</i>)",
				Description = "Pure text storybooks without comic panels. This includes serious literature, romance, murder mysteries, sci-fi, and everyday drama.",
			},
			{
				Name = "Light Novels",
				Title = "<b>Light Novels</b> (ライトノベル / <i>Raito Noberu</i>)",
				Description = "Easy-to-read young adult novels filled with fast dialogue and occasional anime-style illustrations. They usually focus on fantasy, magic, or school life.",
			},
			{
				Name = "Historical Fiction",
				Title = "<b>Historical Fiction</b> (時代小説 / <i>Jidai Shōsetsu</i>)",
				Description = "Made-up stories set in old Japan, typically featuring samurai, ninjas, merchants, or life in the Edo period.",
			},
			{
				Name = "Classical Literature",
				Title = "<b>Classical Literature</b> (古典 / <i>Koten</i>)",
				Description = "Very old, famous Japanese stories, court diaries, and poetry collections written hundreds of years ago.",
			},
		},
	},
	{
		Title = "Non-Fiction & Practical Categories",
		Subtitle = "Real-World Books",
		Unlock = {YenPrice = 20000, ProductId = 3740889192},
		Products = {
			{
				Name = "Practical / How-To Books",
				Title = "<b>Practical / How-To Books</b> (実用書 / <i>Jitsuyōsho</i>)",
				Description = "Everyday instruction books that teach useful skills. Common topics include cooking recipes, gardening, home cleaning, crafts, and travel guides.",
			},
			{
				Name = "Business & Self-Help",
				Title = "<b>Business & Self-Help</b> (ビジネス・自己啓発 / <i>Bijinesu / Jiko Keihatsu</i>)",
				Description = "Books about making money, running a company, time management, or improving personal habits and mindset.",
			},
			{
				Name = "History & Humanities",
				Title = "<b>History & Humanities</b> (歴史・人文 / <i>Rekishi / Jinbun</i>)",
				Description = "Factual books about real past events, wars, philosophy, psychology, and world cultures.",
			},
			{
				Name = "Science & Technology",
				Title = "<b>Science & Technology</b> (理工・コンピュータ / <i>Rikō / Konpyūta</i>)",
				Description = "Educational books covering math, space, medicine, nature, and computer programming.",
			},
			{
				Name = "Art & Photography",
				Title = "<b>Art & Photography</b> (芸術・写真集 / <i>Geijutsu / Shashinshū</i>)",
				Description = "Large, visually heavy books showcasing paintings, architecture, fashion design, or scenic photography.",
			},
		},
	},
}

local gui = Instance.new("ScreenGui")
gui.Name = "BookProductsComputerGui"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 80
gui.Enabled = false
gui.Parent = playerGui

local feedbackGui = Instance.new("ScreenGui")
feedbackGui.Name = "BookProductsFeedbackGui"
feedbackGui.ResetOnSpawn = false
feedbackGui.IgnoreGuiInset = true
feedbackGui.DisplayOrder = 120
feedbackGui.Parent = playerGui

local feedbackFrame = Instance.new("Frame")
feedbackFrame.Name = "CartActionFeedback"
feedbackFrame.AnchorPoint = Vector2.new(0.5, 0.5)
feedbackFrame.Position = UDim2.fromScale(0.5, 0.5)
feedbackFrame.Size = UDim2.new(0.8, 0, 0, 82)
feedbackFrame.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
feedbackFrame.BackgroundTransparency = 1
feedbackFrame.BorderSizePixel = 0
feedbackFrame.Visible = false
feedbackFrame.Parent = feedbackGui
local feedbackSizeConstraint = Instance.new("UISizeConstraint")
feedbackSizeConstraint.MinSize = Vector2.new(240, 82)
feedbackSizeConstraint.MaxSize = Vector2.new(480, 82)
feedbackSizeConstraint.Parent = feedbackFrame
local feedbackCorner = Instance.new("UICorner")
feedbackCorner.CornerRadius = UDim.new(0, 14)
feedbackCorner.Parent = feedbackFrame
local feedbackStroke = Instance.new("UIStroke")
feedbackStroke.Color = Color3.fromRGB(226, 245, 229)
feedbackStroke.Thickness = 2
feedbackStroke.Transparency = 1
feedbackStroke.Parent = feedbackFrame

local feedbackIcon = Instance.new("TextLabel")
feedbackIcon.Name = "CheckIcon"
feedbackIcon.Position = UDim2.fromOffset(16, 0)
feedbackIcon.Size = UDim2.fromOffset(52, 82)
feedbackIcon.BackgroundTransparency = 1
feedbackIcon.Font = Enum.Font.GothamBold
feedbackIcon.Text = utf8.char(10003)
feedbackIcon.TextColor3 = Color3.fromRGB(75, 220, 115)
feedbackIcon.TextSize = 34
feedbackIcon.TextTransparency = 1
feedbackIcon.Parent = feedbackFrame

local feedbackText = Instance.new("TextLabel")
feedbackText.Name = "Message"
feedbackText.Position = UDim2.fromOffset(72, 8)
feedbackText.Size = UDim2.new(1, -88, 1, -16)
feedbackText.BackgroundTransparency = 1
feedbackText.Font = Enum.Font.GothamBold
feedbackText.TextColor3 = Color3.new(1, 1, 1)
feedbackText.TextSize = 16
feedbackText.TextWrapped = true
feedbackText.TextXAlignment = Enum.TextXAlignment.Left
feedbackText.TextYAlignment = Enum.TextYAlignment.Center
feedbackText.TextTransparency = 1
feedbackText.Parent = feedbackFrame

local cartFeedbackQueue = {}
local isShowingCartFeedback = false
local function showCartFeedback(message)
	table.insert(cartFeedbackQueue, message)
	if isShowingCartFeedback then
		return
	end
	isShowingCartFeedback = true
	task.spawn(function()
		while #cartFeedbackQueue > 0 do
			feedbackText.Text = table.remove(cartFeedbackQueue, 1)
			feedbackFrame.BackgroundTransparency = 0.25
			feedbackStroke.Transparency = 0
			feedbackIcon.TextTransparency = 0
			feedbackText.TextTransparency = 0
			feedbackFrame.Visible = true
			task.wait(2.35)
			local fadeInfo = TweenInfo.new(0.15)
			TweenService:Create(feedbackFrame, fadeInfo, {BackgroundTransparency = 1}):Play()
			TweenService:Create(feedbackStroke, fadeInfo, {Transparency = 1}):Play()
			TweenService:Create(feedbackIcon, fadeInfo, {TextTransparency = 1}):Play()
			TweenService:Create(feedbackText, fadeInfo, {TextTransparency = 1}):Play()
			task.wait(0.15)
			feedbackFrame.Visible = false
		end
		isShowingCartFeedback = false
	end)
end

local function applyTutorialInputLock()
	local tutorialActive = player:GetAttribute("TutorialComputerCatalog") == true
	for _, descendant in ipairs(gui:GetDescendants()) do
		if not descendant:IsA("GuiButton") then
			continue
		end
		if tutorialActive then
			if descendant:GetAttribute("TutorialInputStateSaved") ~= true then
				descendant:SetAttribute("TutorialInputStateSaved", true)
				descendant:SetAttribute("TutorialSavedActive", descendant.Active)
				descendant:SetAttribute("TutorialSavedInteractable", descendant.Interactable)
				descendant:SetAttribute("TutorialSavedSelectable", descendant.Selectable)
				descendant:SetAttribute("TutorialSavedAutoButtonColor", descendant.AutoButtonColor)
			end
			local currentButtonName = player:GetAttribute("TutorialCurrentButtonName")
			local isAllowed = descendant:GetAttribute("TutorialAllowedButton") == true
				and (currentButtonName == nil or descendant.Name == currentButtonName)
			descendant.Active = isAllowed
			descendant.Interactable = isAllowed
			descendant.Selectable = isAllowed
			descendant.AutoButtonColor = isAllowed
		elseif descendant:GetAttribute("TutorialInputStateSaved") == true then
			descendant.Active = descendant:GetAttribute("TutorialSavedActive") == true
			descendant.Interactable = descendant:GetAttribute("TutorialSavedInteractable") == true
			descendant.Selectable = descendant:GetAttribute("TutorialSavedSelectable") == true
			descendant.AutoButtonColor = descendant:GetAttribute("TutorialSavedAutoButtonColor") == true
			descendant:SetAttribute("TutorialInputStateSaved", nil)
			descendant:SetAttribute("TutorialSavedActive", nil)
			descendant:SetAttribute("TutorialSavedInteractable", nil)
			descendant:SetAttribute("TutorialSavedSelectable", nil)
			descendant:SetAttribute("TutorialSavedAutoButtonColor", nil)
		end
	end
end

player:GetAttributeChangedSignal("TutorialComputerCatalog"):Connect(function()
	if player:GetAttribute("TutorialComputerCatalog") == true then
		for _, descendant in ipairs(gui:GetDescendants()) do
			if descendant:IsA("GuiButton") then
				descendant:SetAttribute("TutorialAllowedButton", false)
			end
		end
	else
		for _, descendant in ipairs(gui:GetDescendants()) do
			if descendant.Name == "MorningSunTutorialArrow" then
				descendant:Destroy()
			end
		end
	end
	applyTutorialInputLock()
end)

player:GetAttributeChangedSignal("TutorialCurrentButtonName"):Connect(applyTutorialInputLock)

local dimmer = Instance.new("Frame")
dimmer.Name = "ScreenDimmer"
dimmer.Size = UDim2.fromScale(1, 1)
dimmer.BackgroundColor3 = Color3.fromRGB(18, 18, 24)
dimmer.BackgroundTransparency = 1
dimmer.BorderSizePixel = 0
dimmer:SetAttribute("IgnoreResolutionScale", true)
dimmer.Parent = gui

local screen = Instance.new("Frame")
screen.Name = "ComputerScreen"
screen.AnchorPoint = Vector2.new(0.5, 0.5)
screen.Position = UDim2.fromScale(0.5, 0.53)
screen.Size = UDim2.new(0.88, 0, 0.84, 0)
screen.BackgroundColor3 = Color3.fromRGB(43, 40, 45)
screen.BorderSizePixel = 0
screen.Parent = dimmer

local orderPanel = Instance.new("Frame")
orderPanel.Name = "OrderDetailsSideScreen"
orderPanel.AnchorPoint = Vector2.new(1, 0.5)
orderPanel.BackgroundColor3 = CREAM
orderPanel.BorderSizePixel = 0
orderPanel.Visible = false
orderPanel.Parent = dimmer
local orderPanelCorner = Instance.new("UICorner")
orderPanelCorner.CornerRadius = UDim.new(0, 12)
orderPanelCorner.Parent = orderPanel
local orderPanelStroke = Instance.new("UIStroke")
orderPanelStroke.Color = Color3.fromRGB(21, 20, 24)
orderPanelStroke.Thickness = 4
orderPanelStroke.Parent = orderPanel
local orderPanelScale = Instance.new("UIScale")
orderPanelScale.Name = "ResponsiveScale"
orderPanelScale.Parent = orderPanel

local screenSize = Instance.new("UISizeConstraint")
screenSize.MinSize = Vector2.new(260, 280)
screenSize.MaxSize = Vector2.new(860, 620)
screenSize.Parent = screen
local computerScreenAspectRatio = 4.5 / 3

local computerScreenScale = Instance.new("UIScale")
computerScreenScale.Name = "ResponsiveScale"
computerScreenScale.Parent = screen
local screenCorner
local screenStroke
local innerCorner
local inner
local viewportConnection
local function updateComputerScreenScale()
	if viewportConnection then
		viewportConnection:Disconnect()
		viewportConnection = nil
	end
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	local function applyScale()
		local viewport = camera.ViewportSize
		local safeInsets = GuiService:GetGuiInset()
		local responsiveScale = math.clamp(math.min(viewport.X / 1280, (viewport.Y - safeInsets.Y) / 720), 0.72, 1.15)
		orderPanelScale.Scale = responsiveScale
		local panelWidth
		local panelHeight
		dimmer.Position = UDim2.fromOffset(0, 0)
		dimmer.Size = UDim2.fromScale(1, 1)
		if math.min(viewport.X, viewport.Y) <= 700 then
			-- Keep the compact, right-aligned 4.5:3 layout on smaller screens.
			screen.AnchorPoint = Vector2.new(1, 0)
			panelWidth = math.max(1, math.min(viewport.X, viewport.Y * computerScreenAspectRatio))
			panelHeight = panelWidth / computerScreenAspectRatio
			screen.Position = UDim2.new(1, 0, 0, 0)
			screen.Size = UDim2.fromOffset(panelWidth, panelHeight)
		else
			-- Keep the larger-screen panel compact, 4.5:3, and aligned to the right.
			panelHeight = math.min(viewport.Y * 0.68, viewport.X * 0.68 / computerScreenAspectRatio)
			panelWidth = panelHeight * computerScreenAspectRatio
			screen.AnchorPoint = Vector2.new(1, 0.5)
			screen.Position = UDim2.new(1, 0, 0.5, 0)
			screen.Size = UDim2.fromOffset(panelWidth, panelHeight)
		end
		local sideWidth = math.clamp(panelWidth * 0.54, 215, 350)
		local sideHeight = math.clamp(panelHeight * 0.7, 265, 430)
		orderPanel.Size = UDim2.fromOffset(sideWidth, sideHeight)
		orderPanel.AnchorPoint = Vector2.new(0, 0.5)
		local function positionOrderPanel()
			local left = if math.min(viewport.X, viewport.Y) <= 700 then 8
				else math.max(8, screen.AbsolutePosition.X - orderPanel.AbsoluteSize.X - 12)
			orderPanel.Position = UDim2.fromOffset(left, screen.AbsolutePosition.Y + screen.AbsoluteSize.Y / 2)
		end
		task.defer(positionOrderPanel)
		screenSize.MinSize = Vector2.new(0, 0)
		screenSize.MaxSize = Vector2.new(viewport.X, viewport.Y)
		screenCorner.CornerRadius = UDim.new(0, 20)
		screenStroke.Thickness = 5
		inner.Position = UDim2.fromOffset(12, 12)
		inner.Size = UDim2.new(1, -24, 1, -24)
		innerCorner.CornerRadius = UDim.new(0, 12)
		computerScreenScale.Scale = 1
	end
	viewportConnection = camera:GetPropertyChangedSignal("ViewportSize"):Connect(applyScale)
	applyScale()
end
Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(updateComputerScreenScale)

screenCorner = Instance.new("UICorner")
screenCorner.CornerRadius = UDim.new(0, 20)
screenCorner.Parent = screen

screenStroke = Instance.new("UIStroke")
screenStroke.Color = Color3.fromRGB(21, 20, 24)
screenStroke.Thickness = 5
screenStroke.Parent = screen

inner = Instance.new("Frame")
inner.Name = "Display"
inner.Position = UDim2.fromOffset(12, 12)
inner.Size = UDim2.new(1, -24, 1, -24)
inner.BackgroundColor3 = CREAM
inner.BorderSizePixel = 0
inner.ClipsDescendants = true
inner.Parent = screen

innerCorner = Instance.new("UICorner")
innerCorner.CornerRadius = UDim.new(0, 12)
innerCorner.Parent = inner
updateComputerScreenScale()

local topBar = Instance.new("Frame")
topBar.Name = "TopBar"
topBar.Size = UDim2.new(1, 0, 0, 58)
topBar.BackgroundColor3 = PLUM
topBar.BorderSizePixel = 0
topBar.Parent = inner

local topBarCorner = Instance.new("UICorner")
topBarCorner.CornerRadius = UDim.new(0, 12)
topBarCorner.Parent = topBar

local title = Instance.new("TextLabel")
title.Name = "BookProductsTitle"
title.Position = UDim2.fromOffset(16, 5)
title.Size = UDim2.new(1, -180, 0, 25)
title.BackgroundTransparency = 1
title.Font = Enum.Font.GothamBold
title.Text = "Categories"
title.TextColor3 = Color3.new(1, 1, 1)
title.TextSize = 18
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = topBar

local subtitle = Instance.new("TextLabel")
subtitle.Name = "CatalogSubtitle"
subtitle.Position = UDim2.fromOffset(17, 30)
subtitle.Size = UDim2.new(1, -182, 0, 22)
subtitle.BackgroundTransparency = 1
subtitle:SetAttribute("IgnoreResolutionTextScale", true)
subtitle.Font = Enum.Font.GothamMedium
subtitle.Text = "Browse the bookstore catalog"
subtitle.TextColor3 = Color3.fromRGB(255, 221, 232)
subtitle.TextSize = 11
subtitle.TextWrapped = true
subtitle.TextXAlignment = Enum.TextXAlignment.Left
subtitle.TextYAlignment = Enum.TextYAlignment.Center
subtitle.Parent = topBar

local closeButton = Instance.new("TextButton")
closeButton.Name = "BookProductsCloseButton"
closeButton.AnchorPoint = Vector2.new(1, 0.5)
closeButton.Position = UDim2.new(1, -13, 0.5, 0)
closeButton.Size = UDim2.fromOffset(34, 34)
closeButton.BackgroundColor3 = Color3.fromRGB(255, 231, 239)
closeButton.BorderSizePixel = 0
closeButton.Font = Enum.Font.GothamBold
closeButton.Text = "×"
closeButton.TextColor3 = PLUM
closeButton.TextSize = 23
closeButton.AutoButtonColor = true
closeButton.Parent = topBar

local closeCorner = Instance.new("UICorner")
closeCorner.CornerRadius = UDim.new(0, 11)
closeCorner.Parent = closeButton

local cartButton = Instance.new("TextButton")
cartButton.Name = "CartButton"
cartButton:SetAttribute("UseResolutionScale", true)
cartButton.AnchorPoint = Vector2.new(1, 0.5)
cartButton.Position = UDim2.new(1, -68, 0.5, 0)
cartButton.Size = UDim2.fromOffset(94, 34)
cartButton.BackgroundColor3 = Color3.fromRGB(255, 215, 67)
cartButton.BorderSizePixel = 0
cartButton.Font = Enum.Font.GothamBold
cartButton.Text = "🛒 Cart"
cartButton.TextColor3 = Color3.fromRGB(62, 43, 24)
cartButton.TextSize = 15
cartButton.AutoButtonColor = true
cartButton.Parent = topBar

local cartCorner = Instance.new("UICorner")
cartCorner.CornerRadius = UDim.new(0, 10)
cartCorner.Parent = cartButton

local backButton = Instance.new("TextButton")
backButton.Name = "BackToCategoriesButton"
backButton.Position = UDim2.fromOffset(18, 68)
backButton.Size = UDim2.fromOffset(160, 26)
backButton.BackgroundColor3 = Color3.fromRGB(242, 224, 218)
backButton.BorderSizePixel = 0
backButton.Font = Enum.Font.GothamBold
backButton.Text = ""
backButton.TextColor3 = PLUM
backButton.TextSize = 14
backButton.TextXAlignment = Enum.TextXAlignment.Left
backButton.Visible = false
backButton.Parent = inner

local function addBackButtonIcon(button)
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, 36)
	padding.PaddingRight = UDim.new(0, 8)
	padding.Parent = button
	local icon = Instance.new("TextLabel")
	icon.Name = "BackIcon"
	icon.Position = UDim2.fromOffset(7, 0)
	icon.Size = UDim2.new(0, 18, 1, 0)
	icon.BackgroundTransparency = 1
	icon.Font = Enum.Font.GothamBold
	icon.Text = utf8.char(8592)
	icon.TextColor3 = button.TextColor3
	icon.TextSize = 19
	icon.TextXAlignment = Enum.TextXAlignment.Center
	icon.ZIndex = button.ZIndex + 1
	icon.Parent = button
end

addBackButtonIcon(backButton)

local function setBackButtonDestination(destinationPageName)
	local instanceName = string.gsub(destinationPageName, "[^%w]", "")
	backButton.Name = "BackTo" .. instanceName .. "Button"
	backButton.Text = ""
end

setBackButtonDestination("Categories")

local backCorner = Instance.new("UICorner")
backCorner.CornerRadius = UDim.new(0, 8)
backCorner.Parent = backButton

local list = Instance.new("ScrollingFrame")
list.Name = "CategoryList"
list.Position = UDim2.fromOffset(18, 68)
list.Size = UDim2.new(1, -36, 1, -86)
list.BackgroundTransparency = 1
list.BorderSizePixel = 0
list.ScrollBarThickness = 6
list.ScrollBarImageColor3 = PINK
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.CanvasSize = UDim2.new()
list.ScrollingDirection = Enum.ScrollingDirection.Y
list.Parent = inner

local listPadding = Instance.new("UIPadding")
listPadding.PaddingBottom = UDim.new(0, 10)
listPadding.PaddingRight = UDim.new(0, 5)
listPadding.Parent = list

local listLayout = Instance.new("UIListLayout")
listLayout.Padding = UDim.new(0, 11)
listLayout.SortOrder = Enum.SortOrder.LayoutOrder
listLayout.Parent = list

local function clearCategoryList()
	for _, child in ipairs(list:GetChildren()) do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
end

local function addMorningSunTutorialArrow(button)
	local screenGui = button:FindFirstAncestorOfClass("ScreenGui")
	if not screenGui or screenGui:FindFirstChild("MorningSunTutorialArrow") then
		return
	end
	local arrow = Instance.new("TextLabel")
	arrow.Name = "MorningSunTutorialArrow"
	arrow.AnchorPoint = Vector2.new(0.5, 1)
	arrow.Size = UDim2.fromOffset(64, 72)
	arrow.BackgroundTransparency = 1
	arrow.Font = Enum.Font.GothamBlack
	arrow.Text = utf8.char(8595)
	arrow.TextColor3 = Color3.fromRGB(255, 255, 255)
	arrow.TextSize = 58
	arrow.TextStrokeColor3 = Color3.fromRGB(255, 105, 180)
	arrow.TextStrokeTransparency = 0
	arrow.ZIndex = 101
	arrow:SetAttribute("IgnoreResolutionTextScale", true)
	arrow:SetAttribute("IgnoreResolutionScale", true)
	arrow.Parent = screenGui
	local function updateArrow()
		if button.Parent and arrow.Parent then
			local relativePosition = button.AbsolutePosition - screenGui.AbsolutePosition
			arrow.Position = UDim2.fromOffset(
				relativePosition.X + button.AbsoluteSize.X / 2,
				relativePosition.Y + 8
			)
		end
	end
	updateArrow()
	local positionConnection = button:GetPropertyChangedSignal("AbsolutePosition"):Connect(updateArrow)
	local sizeConnection = button:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateArrow)
	button.Destroying:Connect(function()
		positionConnection:Disconnect()
		sizeConnection:Disconnect()
		if arrow.Parent then
			arrow:Destroy()
		end
	end)
	TweenService:Create(arrow, TweenInfo.new(0.55, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {
		TextTransparency = 0.45,
	}):Play()
end

local showProducts
local showProductDetails
local formatYen
local showCartPage
local showFullBookDetailsPage
local cartItems = {}
local currentPageName = "Categories"
local cartReturnPageName = "Categories"
local currentPageRenderAction
local function showBookOrderPage(item, category, parentProduct)
	if showFullBookDetailsPage then
		showFullBookDetailsPage(item, category, parentProduct)
		return
	end
	for _, child in ipairs(orderPanel:GetChildren()) do
		if child:IsA("GuiObject") and child ~= orderPanel then
			child:Destroy()
		end
	end
	orderPanel.Visible = true
	local page = Instance.new("ScrollingFrame")
	page.Name = "BookOrderPage"
	page.Position = UDim2.fromOffset(8, 8)
	page.Size = UDim2.new(1, -16, 1, -16)
	page.BackgroundColor3 = CREAM
	page.BorderSizePixel = 0
	page.CanvasSize = UDim2.fromOffset(0, 224)
	page.ScrollBarThickness = 4
	page.ScrollBarImageColor3 = PINK
	page.ScrollingDirection = Enum.ScrollingDirection.Y
	page.Parent = orderPanel
	local quantity = getBookPackQuantity(item)
	local quantityLabel = Instance.new("TextLabel")
	quantityLabel.Name = "OrderQuantity"
	quantityLabel.Position = UDim2.new(0.5, -24, 0, 98)
	quantityLabel.Size = UDim2.fromOffset(48, 32)
	quantityLabel.BackgroundTransparency = 1
	quantityLabel.Font = Enum.Font.GothamBold
	quantityLabel.TextColor3 = INK
	quantityLabel.TextSize = 16
	quantityLabel.Parent = page
	local quantityTitle = Instance.new("TextLabel")
	quantityTitle.Name = "QuantityTitle"
	quantityTitle.Position = UDim2.new(0, 0, 0, 134)
	quantityTitle.Size = UDim2.new(1, 0, 0, 28)
	quantityTitle.BackgroundTransparency = 1
	quantityTitle.Font = Enum.Font.GothamBold
	quantityTitle.Text = "Quantity"
	quantityTitle.TextColor3 = PLUM
	quantityTitle.TextSize = 14
	quantityTitle.TextXAlignment = Enum.TextXAlignment.Center
	quantityTitle.Parent = page
	local orderDetailsTitle = Instance.new("TextLabel")
	orderDetailsTitle.Name = "OrderDetailsTitle"
	orderDetailsTitle.Position = UDim2.new(0, 0, 0, 0)
	orderDetailsTitle.Size = UDim2.new(1, 0, 0, 42)
	orderDetailsTitle.BackgroundColor3 = PLUM
	orderDetailsTitle.BorderSizePixel = 0
	orderDetailsTitle.Font = Enum.Font.GothamBold
	orderDetailsTitle.Text = item.DisplayName or item.Name
	orderDetailsTitle.TextColor3 = Color3.new(1, 1, 1)
	orderDetailsTitle.TextSize = 13
	orderDetailsTitle.TextWrapped = true
	orderDetailsTitle.TextXAlignment = Enum.TextXAlignment.Center
	orderDetailsTitle.Parent = page
	local orderDetailsCorner = Instance.new("UICorner")
	orderDetailsCorner.CornerRadius = UDim.new(0, 8)
	orderDetailsCorner.Parent = orderDetailsTitle
	local backOrderButton = Instance.new("TextButton")
	backOrderButton.Name = "BackToBookDetailsButton"
	backOrderButton.Position = UDim2.new(0, 6, 0, 184)
	backOrderButton.Size = UDim2.new(0.46, -8, 0, 32)
	backOrderButton.BackgroundColor3 = Color3.fromRGB(73, 80, 99)
	backOrderButton.Font = Enum.Font.GothamBold
	backOrderButton.Text = ""
	backOrderButton.TextColor3 = Color3.new(1, 1, 1)
	backOrderButton.TextSize = 10
	backOrderButton.TextXAlignment = Enum.TextXAlignment.Left
	backOrderButton.Parent = page
	addBackButtonIcon(backOrderButton)
	local backOrderCorner = Instance.new("UICorner")
	backOrderCorner.CornerRadius = UDim.new(0, 6)
	backOrderCorner.Parent = backOrderButton
	backOrderButton.Activated:Connect(function()
		orderPanel.Visible = false
	end)
	local totalLabel = Instance.new("TextBox")
	totalLabel.Name = "OrderTotal"
	totalLabel.Position = UDim2.new(0, 8, 0, 54)
	totalLabel.Size = UDim2.new(1, -16, 0, 36)
	totalLabel.BackgroundColor3 = PAPER
	totalLabel.BorderSizePixel = 1
	totalLabel.BorderColor3 = Color3.fromRGB(190, 176, 165)
	totalLabel.ClearTextOnFocus = false
	totalLabel.TextEditable = false
	totalLabel.TextXAlignment = Enum.TextXAlignment.Center
	totalLabel.TextYAlignment = Enum.TextYAlignment.Center
	totalLabel.Font = Enum.Font.GothamBold
	totalLabel.TextColor3 = INK
	totalLabel.TextSize = 13
	totalLabel.ZIndex = 3
	totalLabel.Parent = page
	local totalCorner = Instance.new("UICorner")
	totalCorner.CornerRadius = UDim.new(0, 8)
	totalCorner.Parent = totalLabel
	local totalStroke = Instance.new("UIStroke")
	totalStroke.Color = Color3.fromRGB(190, 176, 165)
	totalStroke.Transparency = 0
	totalStroke.Thickness = 1
	totalStroke.Parent = totalLabel
	local function updateOrderLabels()
		quantityLabel.Text = tostring(quantity)
		totalLabel.Text = "Total Price: " .. formatYen(getBookOrderTotal(item, quantity))
	end
	local function makeQuantityButton(text, x, delta)
		local button = Instance.new("TextButton")
		button.Size = UDim2.fromOffset(34, 30)
		button.Position = UDim2.new(0.5, x, 0, 98)
		button.BackgroundColor3 = if delta < 0 then Color3.fromRGB(190, 72, 82) else GREEN
		button.Font = Enum.Font.GothamBold
		button.Text = text
		button.TextColor3 = Color3.new(1, 1, 1)
		button.TextSize = 17
		button.Parent = page
		local quantityCorner = Instance.new("UICorner")
		quantityCorner.CornerRadius = UDim.new(0, 8)
		quantityCorner.Parent = button
		button.Activated:Connect(function()
			quantity = math.clamp(quantity + delta * getBookPackQuantity(item), getBookPackQuantity(item), MAX_BOOK_ORDER_QUANTITY)
			updateOrderLabels()
		end)
	end
	makeQuantityButton("−", -82, -1)
	makeQuantityButton("+", 40, 1)
	local orderButton = Instance.new("TextButton")
	orderButton.Name = "AddBookToCartButton"
	orderButton:SetAttribute("TutorialAllowedButton", player:GetAttribute("TutorialComputerCatalog") == true
		and item.Name == "Morning Sun Newspaper")
	orderButton.Position = UDim2.new(0.54, 2, 0, 184)
	orderButton.Size = UDim2.new(0.46, -8, 0, 32)
	orderButton.BackgroundColor3 = Color3.fromRGB(255, 215, 67)
	orderButton.Font = Enum.Font.GothamBold
	orderButton.Text = "🛒 Add to Cart"
	orderButton.TextColor3 = Color3.fromRGB(62, 43, 24)
	orderButton.TextSize = 10
	orderButton.Parent = page
	local orderCorner = Instance.new("UICorner")
	orderCorner.CornerRadius = UDim.new(0, 8)
	orderCorner.Parent = orderButton
	orderButton.Activated:Connect(function()
		local existing = cartItems[item.Name]
		if existing then
			existing.Quantity = math.clamp(existing.Quantity + quantity, getBookPackQuantity(item), MAX_BOOK_ORDER_QUANTITY)
		else
			cartItems[item.Name] = {
				Item = item,
				Category = category,
				Quantity = quantity,
			}
		end
		bookProductUISoundEvent:Fire("AddToCart")
		showCartFeedback("Added to cart: " .. item.Name)
		subtitle.Text = item.Name .. " added to cart."
		orderPanel.Visible = false
	end)
	updateOrderLabels()
end
local showCategories
local activeCategory
local backAction
local unlockedCategories = {}
local purchaseRemote = ReplicatedStorage:WaitForChild("BookCategoryPurchase")

local function refreshUnlockStatuses()
	local ok, statuses = pcall(function()
		return purchaseRemote:InvokeServer("Status")
	end)
	if not ok or type(statuses) ~= "table" then
		return false
	end
	for categoryName, isUnlocked in pairs(statuses) do
		unlockedCategories[categoryName] = isUnlocked == true
	end
	return true
end

formatYen = function(amount)
	return YEN_SYMBOL .. tostring(math.floor(amount))
end

showFullBookDetailsPage = function(item, category, parentProduct)
	local returnProduct = parentProduct
	if category and type(category.Products) == "table" then
		for _, categoryProduct in ipairs(category.Products) do
			if categoryProduct == parentProduct or categoryProduct.Name == (parentProduct and parentProduct.Name)
				or categoryProduct.Name == item.Name then
				returnProduct = categoryProduct
				break
			end
			for _, relatedProduct in ipairs(categoryProduct.AdditionalProducts or {}) do
				if relatedProduct.Name == item.Name then
					returnProduct = categoryProduct
					break
				end
			end
			if returnProduct == categoryProduct then
				break
			end
		end
	end
	returnProduct = returnProduct or item
	orderPanel.Visible = false
	title.Text = "Product Details"
	currentPageName = "Product Details"
	currentPageRenderAction = function()
		showFullBookDetailsPage(item, category, parentProduct)
	end
	clearCategoryList()
	list.CanvasPosition = Vector2.zero
	listLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.Position = UDim2.fromOffset(18, 102)
	list.Size = UDim2.new(1, -36, 1, -120)
	activeCategory = category
	backButton.Visible = true
	setBackButtonDestination("Products")
	subtitle.Text = item.DisplayName or item.Name
	backAction = function()
		showProductDetails(returnProduct, category)
	end

	local unitPrice = bookPrices[item.Name] or tonumber(item.Price) or 0
	local packQuantity = getBookPackQuantity(item)
	local sellingPrice = tonumber(item.SellingPrice) or 0
	local quantity = packQuantity
	local detailPage = Instance.new("Frame")
	detailPage.Name = "BookDetailsPage"
	detailPage.Size = UDim2.new(0.92, 0, 0, 0)
	detailPage.AutomaticSize = Enum.AutomaticSize.Y
	detailPage.BackgroundColor3 = PAPER
	detailPage.BorderSizePixel = 0
	detailPage.Parent = list
	local detailCorner = Instance.new("UICorner")
	detailCorner.CornerRadius = UDim.new(0, 12)
	detailCorner.Parent = detailPage
	local detailStroke = Instance.new("UIStroke")
	detailStroke.Color = Color3.fromRGB(232, 208, 199)
	detailStroke.Parent = detailPage
	local detailSizeConstraint = Instance.new("UISizeConstraint")
	detailSizeConstraint.MaxSize = Vector2.new(760, 1000)
	detailSizeConstraint.Parent = detailPage
	local detailPadding = Instance.new("UIPadding")
	detailPadding.PaddingTop = UDim.new(0, 14)
	detailPadding.PaddingBottom = UDim.new(0, 14)
	detailPadding.PaddingLeft = UDim.new(0, 14)
	detailPadding.PaddingRight = UDim.new(0, 14)
	detailPadding.Parent = detailPage
	local detailLayout = Instance.new("UIListLayout")
	detailLayout.Padding = UDim.new(0, 12)
	detailLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	detailLayout.SortOrder = Enum.SortOrder.LayoutOrder
	detailLayout.Parent = detailPage

	local titleLabel = Instance.new("TextLabel")
	titleLabel.Name = "BookDetailsTitle"
	titleLabel.LayoutOrder = 1
	titleLabel.Size = UDim2.new(1, 0, 0, 48)
	titleLabel.BackgroundTransparency = 1
	titleLabel.Font = Enum.Font.GothamBold
	titleLabel.Text = item.DisplayName or item.Name
	titleLabel.TextColor3 = PLUM
	titleLabel.TextSize = 19
	titleLabel.TextWrapped = true
	titleLabel.TextXAlignment = Enum.TextXAlignment.Center
	titleLabel.Parent = detailPage

	local productRow = Instance.new("Frame")
	productRow.Name = "BookDetailsContent"
	productRow:SetAttribute("UseResolutionScale", true)
	productRow.LayoutOrder = 2
	productRow.Size = UDim2.new(0.92, 0, 0, 220)
	productRow.BackgroundTransparency = 1
	productRow.Parent = detailPage

	local thumbnail = Instance.new("ImageLabel")
	thumbnail.Name = "BookDetailsThumbnail"
	thumbnail.Position = UDim2.new(0, 0, 0, 0)
	thumbnail.Size = UDim2.new(0.44, -8, 1, 0)
	thumbnail.BackgroundColor3 = Color3.fromRGB(232, 226, 216)
	thumbnail.BorderSizePixel = 0
	thumbnail.ScaleType = Enum.ScaleType.Fit
	thumbnail.Image = item.ImageAssetId or ""
	thumbnail.Parent = productRow
	local thumbnailCorner = Instance.new("UICorner")
	thumbnailCorner.CornerRadius = UDim.new(0, 10)
	thumbnailCorner.Parent = thumbnail
	if not item.ImageAssetId then
		local placeholder = Instance.new("TextLabel")
		placeholder.Name = "BookDetailsThumbnailPlaceholder"
		placeholder.Size = UDim2.fromScale(1, 1)
		placeholder.BackgroundTransparency = 1
		placeholder.Font = Enum.Font.GothamBold
		placeholder.Text = item.Name
		placeholder.TextColor3 = PLUM
		placeholder.TextScaled = true
		placeholder.TextWrapped = true
		placeholder.Parent = thumbnail
	end

	local controls = Instance.new("Frame")
	controls.Name = "BookDetailsControls"
	controls.Position = UDim2.new(0.46, 0, 0, 0)
	controls.Size = UDim2.new(0.54, 0, 1, 0)
	controls.BackgroundColor3 = Color3.fromRGB(255, 247, 231)
	controls.BorderSizePixel = 0
	controls.Parent = productRow
	local controlsCorner = Instance.new("UICorner")
	controlsCorner.CornerRadius = UDim.new(0, 10)
	controlsCorner.Parent = controls
	local priceLabel = Instance.new("TextLabel")
	priceLabel.Name = "BookUnitPrice"
	priceLabel.Position = UDim2.new(0, 8, 0.12, 0)
	priceLabel.Size = UDim2.new(1, -16, 0, 30)
	priceLabel.BackgroundTransparency = 1
	priceLabel.Font = Enum.Font.GothamBold
	priceLabel.Text = tostring(packQuantity) .. " pcs / pack: " .. formatYen(unitPrice)
	priceLabel.TextColor3 = INK
	priceLabel.TextSize = 13
	priceLabel.TextWrapped = true
	priceLabel.Parent = controls
	local sellingPriceLabel = Instance.new("TextLabel")
	sellingPriceLabel.Name = "BookSellingPrice"
	sellingPriceLabel.Position = UDim2.new(0, 8, 0.29, 0)
	sellingPriceLabel.Size = UDim2.new(1, -16, 0, 34)
	sellingPriceLabel.BackgroundTransparency = 1
	sellingPriceLabel.Font = Enum.Font.GothamMedium
	sellingPriceLabel.Text = "Selling price: " .. formatYen(sellingPrice) .. "/pc"
	sellingPriceLabel.TextColor3 = GREEN
	sellingPriceLabel.TextSize = 12
	sellingPriceLabel.TextWrapped = true
	sellingPriceLabel.Parent = controls

	local quantityLabel = Instance.new("TextLabel")
	quantityLabel.Name = "BookQuantityLabel"
	quantityLabel.AnchorPoint = Vector2.new(0.5, 0.5)
	quantityLabel.Position = UDim2.new(0.5, 0, 0.53, 0)
	quantityLabel.Size = UDim2.new(1, -76, 0, 42)
	quantityLabel.BackgroundTransparency = 1
	quantityLabel.Font = Enum.Font.GothamBold
	quantityLabel.TextColor3 = INK
	quantityLabel.TextSize = 18
	quantityLabel.Parent = controls
	local totalPriceLabel = Instance.new("TextLabel")
	totalPriceLabel.Name = "BookOrderTotalPrice"
	totalPriceLabel.Position = UDim2.new(0, 8, 0.76, 0)
	totalPriceLabel.Size = UDim2.new(1, -16, 0, 32)
	totalPriceLabel.BackgroundTransparency = 1
	totalPriceLabel.Font = Enum.Font.GothamBold
	totalPriceLabel.TextColor3 = INK
	totalPriceLabel.TextSize = 14
	totalPriceLabel.TextWrapped = true
	totalPriceLabel.Parent = controls

	local function updateQuantityDisplay()
		quantityLabel.Text = "Qty: " .. tostring(quantity)
		totalPriceLabel.Text = "Total: " .. formatYen(getBookOrderTotal(item, quantity))
	end
	local function makeQuantityButton(name, text, anchorX, delta)
		local button = Instance.new("TextButton")
		button.Name = name
		button.AnchorPoint = Vector2.new(0.5, 0.5)
		button.Position = UDim2.new(anchorX, 0, 0.53, 0)
		button.Size = UDim2.fromOffset(34, 36)
		button.BackgroundColor3 = PLUM
		button.BorderSizePixel = 0
		button.Font = Enum.Font.GothamBold
		button.Text = text
		button.TextColor3 = Color3.new(1, 1, 1)
		button.TextSize = 22
		button.Parent = controls
		local buttonCorner = Instance.new("UICorner")
		buttonCorner.CornerRadius = UDim.new(0, 8)
		buttonCorner.Parent = button
		button.Activated:Connect(function()
			quantity = math.clamp(
				quantity + delta * packQuantity,
				packQuantity,
				MAX_BOOK_ORDER_QUANTITY
			)
			updateQuantityDisplay()
		end)
	end
	makeQuantityButton("DecreaseQuantityButton", utf8.char(8722), 0.18, -1)
	makeQuantityButton("IncreaseQuantityButton", "+", 0.82, 1)
	updateQuantityDisplay()

	local addButton = Instance.new("TextButton")
	addButton.Name = "AddBookToCartButton"
	addButton:SetAttribute("TutorialAllowedButton", player:GetAttribute("TutorialComputerCatalog") == true
		and item.Name == "Morning Sun Newspaper")
	addButton:SetAttribute("UseResolutionScale", true)
	addButton.LayoutOrder = 3
	addButton.Size = UDim2.new(0.92, 0, 0, 46)
	addButton.BackgroundColor3 = Color3.fromRGB(255, 215, 67)
	addButton.BorderSizePixel = 0
	addButton.Font = Enum.Font.GothamBold
	addButton.Text = "🛒  Add to Cart"
	addButton.TextColor3 = Color3.fromRGB(62, 43, 24)
	addButton.TextSize = 16
	addButton.Parent = detailPage
	local addCorner = Instance.new("UICorner")
	addCorner.CornerRadius = UDim.new(0, 9)
	addCorner.Parent = addButton

	local cartDetails = Instance.new("Frame")
	cartDetails.Name = "CartDetailsPreview"
	cartDetails.LayoutOrder = 4
	cartDetails.Size = UDim2.new(0.92, 0, 0, 0)
	cartDetails.AutomaticSize = Enum.AutomaticSize.Y
	cartDetails.BackgroundColor3 = CREAM
	cartDetails.BorderSizePixel = 0
	cartDetails.Parent = detailPage
	local cartDetailsCorner = Instance.new("UICorner")
	cartDetailsCorner.CornerRadius = UDim.new(0, 9)
	cartDetailsCorner.Parent = cartDetails
	local cartDetailsPadding = Instance.new("UIPadding")
	cartDetailsPadding.PaddingTop = UDim.new(0, 10)
	cartDetailsPadding.PaddingBottom = UDim.new(0, 10)
	cartDetailsPadding.PaddingLeft = UDim.new(0, 10)
	cartDetailsPadding.PaddingRight = UDim.new(0, 10)
	cartDetailsPadding.Parent = cartDetails
	local cartDetailsLayout = Instance.new("UIListLayout")
	cartDetailsLayout.Padding = UDim.new(0, 5)
	cartDetailsLayout.SortOrder = Enum.SortOrder.LayoutOrder
	cartDetailsLayout.Parent = cartDetails
	local cartHeading = Instance.new("TextLabel")
	cartHeading.Name = "CartDetailsHeading"
	cartHeading.LayoutOrder = 1
	cartHeading.Size = UDim2.new(1, 0, 0, 26)
	cartHeading.BackgroundTransparency = 1
	cartHeading.Font = Enum.Font.GothamBold
	cartHeading.Text = "Cart Details"
	cartHeading.TextColor3 = PLUM
	cartHeading.TextSize = 16
	cartHeading.TextXAlignment = Enum.TextXAlignment.Left
	cartHeading.Parent = cartDetails

	local cartTotal = 0
	local cartEntries = {}
	for _, entry in pairs(cartItems) do
		table.insert(cartEntries, entry)
	end
	table.sort(cartEntries, function(left, right)
		return left.Item.Name < right.Item.Name
	end)
	if #cartEntries == 0 then
		local emptyLabel = Instance.new("TextLabel")
		emptyLabel.Name = "CartDetailsEmpty"
		emptyLabel.LayoutOrder = 2
		emptyLabel.Size = UDim2.new(1, 0, 0, 24)
		emptyLabel.BackgroundTransparency = 1
		emptyLabel.Font = Enum.Font.Gotham
		emptyLabel.Text = "Your cart is empty."
		emptyLabel.TextColor3 = MUTED_INK
		emptyLabel.TextSize = 13
		emptyLabel.TextXAlignment = Enum.TextXAlignment.Left
		emptyLabel.Parent = cartDetails
	else
		local columnHeader = Instance.new("Frame")
		columnHeader.Name = "CartDetailsColumnHeader"
		columnHeader.LayoutOrder = 2
		columnHeader.Size = UDim2.new(1, 0, 0, 22)
		columnHeader.BackgroundTransparency = 1
		columnHeader.Parent = cartDetails
		for _, column in ipairs({
			{Name = "Product", Position = 0, Width = 0.55, Align = Enum.TextXAlignment.Left},
			{Name = "Qty.", Position = 0.56, Width = 0.16, Align = Enum.TextXAlignment.Center},
			{Name = "Price", Position = 0.73, Width = 0.27, Align = Enum.TextXAlignment.Right},
		}) do
			local label = Instance.new("TextLabel")
			label.Name = column.Name .. "Header"
			label.Position = UDim2.new(column.Position, 0, 0, 0)
			label.Size = UDim2.new(column.Width, 0, 1, 0)
			label.BackgroundTransparency = 1
			label.Font = Enum.Font.GothamBold
			label.Text = column.Name
			label.TextColor3 = MUTED_INK
			label.TextSize = 12
			label.TextXAlignment = column.Align
			label.Parent = columnHeader
		end
		for index, entry in ipairs(cartEntries) do
			local unitPrice = bookPrices[entry.Item.Name] or tonumber(entry.Item.Price) or 0
			local packQuantity = getBookPackQuantity(entry.Item)
			local lineTotal = unitPrice * (entry.Quantity / packQuantity)
			cartTotal += lineTotal
			local row = Instance.new("Frame")
			row.Name = "CartDetailsItem" .. tostring(index)
			row.LayoutOrder = index + 2
			row.Size = UDim2.new(1, 0, 0, 24)
			row.BackgroundTransparency = 1
			row.Parent = cartDetails
			for _, column in ipairs({
				{Name = "Product", Text = entry.Item.Name, Position = 0, Width = 0.55, Align = Enum.TextXAlignment.Left},
				{Name = "Quantity", Text = tostring(entry.Quantity), Position = 0.56, Width = 0.16, Align = Enum.TextXAlignment.Center},
				{Name = "Price", Text = formatYen(lineTotal), Position = 0.73, Width = 0.27, Align = Enum.TextXAlignment.Right},
			}) do
				local label = Instance.new("TextLabel")
				label.Name = column.Name
				label.Position = UDim2.new(column.Position, 0, 0, 0)
				label.Size = UDim2.new(column.Width, 0, 1, 0)
				label.BackgroundTransparency = 1
				label.Font = Enum.Font.Gotham
				label.Text = column.Text
				label.TextColor3 = INK
				label.TextSize = 12
				label.TextTruncate = Enum.TextTruncate.AtEnd
				label.TextXAlignment = column.Align
				label.Parent = row
			end
		end
	end
	local cartTotalRow = Instance.new("Frame")
	cartTotalRow.Name = "CartDetailsTotal"
	cartTotalRow.LayoutOrder = #cartEntries + (if #cartEntries == 0 then 2 else 3)
	cartTotalRow.Size = UDim2.new(1, 0, 0, 24)
	cartTotalRow.BackgroundTransparency = 1
	cartTotalRow.Parent = cartDetails
	local cartTotalLabel = Instance.new("TextLabel")
	cartTotalLabel.Name = "Label"
	cartTotalLabel.Size = UDim2.new(1, 0, 1, 0)
	cartTotalLabel.BackgroundTransparency = 1
	cartTotalLabel.Font = Enum.Font.GothamBold
	cartTotalLabel.Text = "Total Price: " .. formatYen(cartTotal)
	cartTotalLabel.TextColor3 = INK
	cartTotalLabel.TextSize = 14
	cartTotalLabel.TextXAlignment = Enum.TextXAlignment.Left
	cartTotalLabel.Parent = cartTotalRow

	addButton.Activated:Connect(function()
		local existing = cartItems[item.Name]
		if existing then
			existing.Quantity = math.clamp(existing.Quantity + quantity, packQuantity, MAX_BOOK_ORDER_QUANTITY)
		else
			cartItems[item.Name] = {
				Item = item,
				Category = category,
				Quantity = quantity,
			}
		end
		bookProductUISoundEvent:Fire("AddToCart")
		showCartFeedback("Added to cart: " .. item.Name)
		subtitle.Text = item.Name .. " added to cart."
		if player:GetAttribute("TutorialComputerCatalog") == true then
			task.defer(showFullBookDetailsPage, item, category, parentProduct)
		else
			showFullBookDetailsPage(item, category, parentProduct)
		end
	end)
	applyTutorialInputLock()
end

local cartReturnAction
local function renderCartPage()
	orderPanel.Visible = false
	title.Text = "Cart"
	currentPageName = "Cart"
	clearCategoryList()
	list.CanvasPosition = Vector2.zero
	listLayout.HorizontalAlignment = Enum.HorizontalAlignment.Left
	activeCategory = nil
	backButton.Visible = true
	setBackButtonDestination(cartReturnPageName)
	subtitle.Text = "Your selected books"
	list.Position = UDim2.fromOffset(18, 102)
	list.Size = UDim2.new(1, -36, 1, -120)
	backAction = function()
		if cartReturnAction then
			cartReturnAction()
		else
			showCategories()
		end
	end

	local entries = {}
	local total = 0
	for _, entry in pairs(cartItems) do
		table.insert(entries, entry)
		total += getBookOrderTotal(entry.Item, entry.Quantity)
	end
	table.sort(entries, function(left, right)
		return left.Item.Name < right.Item.Name
	end)

	local columnHeader = Instance.new("Frame")
	columnHeader.Name = "CartColumnHeader"
	columnHeader.Size = UDim2.new(1, -4, 0, 34)
	columnHeader.BackgroundColor3 = PLUM
	columnHeader.BorderSizePixel = 0
	columnHeader.LayoutOrder = 1
	columnHeader.Parent = list
	local headerCorner = Instance.new("UICorner")
	headerCorner.CornerRadius = UDim.new(0, 8)
	headerCorner.Parent = columnHeader
	for _, column in ipairs({
		{Name = "Product", Position = 0, Width = 0.32, Align = Enum.TextXAlignment.Left},
		{Name = "Qty.", Position = 0.33, Width = 0.1, Align = Enum.TextXAlignment.Center},
		{Name = "Price", Position = 0.44, Width = 0.18, Align = Enum.TextXAlignment.Right},
	}) do
		local label = Instance.new("TextLabel")
		label.Name = column.Name .. "Header"
		label.Position = UDim2.new(column.Position, 8, 0, 0)
		label.Size = UDim2.new(column.Width, -12, 1, 0)
		label.BackgroundTransparency = 1
		label.Font = Enum.Font.GothamBold
		label.Text = column.Name
		label.TextColor3 = Color3.new(1, 1, 1)
		label.TextSize = 14
		label.TextXAlignment = column.Align
		label.Parent = columnHeader
	end

	local function orderCartEntry(entry, playPaymentSound)
		local remote = ReplicatedStorage:FindFirstChild("OrderBookProduct")
		if not remote then
			subtitle.Text = "Ordering is unavailable right now."
			return false
		end
		local ok, success, message = pcall(function()
			return remote:InvokeServer(entry.Item.Name, entry.Quantity)
		end)
		if not ok or not success then
			subtitle.Text = tostring(if ok then message or "Order failed." else "Order failed. Try again.")
			return false
		end
		cartItems[entry.Item.Name] = nil
		if playPaymentSound ~= false then
			bookProductUISoundEvent:Fire("Payment")
		end
		showCartFeedback(tostring(message or ("Order successful: " .. entry.Item.Name)))
		return true
	end

	for index, entry in ipairs(entries) do
		local item = entry.Item
		local row = Instance.new("Frame")
		row.Name = "CartItem_" .. tostring(index)
		row.Size = UDim2.new(1, -4, 0, 60)
		row.BackgroundColor3 = PAPER
		row.BorderSizePixel = 0
		row.LayoutOrder = index + 1
		row.Parent = list
		local rowCorner = Instance.new("UICorner")
		rowCorner.CornerRadius = UDim.new(0, 9)
		rowCorner.Parent = row
		local rowStroke = Instance.new("UIStroke")
		rowStroke.Color = Color3.fromRGB(232, 208, 199)
		rowStroke.Parent = row

		local productLabel = Instance.new("TextLabel")
		productLabel.Name = "CartProductName"
		productLabel.Position = UDim2.new(0, 10, 0, 5)
		productLabel.Size = UDim2.new(0.32, -12, 1, -10)
		productLabel.BackgroundTransparency = 1
		productLabel.Font = Enum.Font.GothamBold
		productLabel.Text = item.Name
		productLabel.TextColor3 = INK
		productLabel.TextSize = 13
		productLabel.TextTruncate = Enum.TextTruncate.AtEnd
		productLabel.TextXAlignment = Enum.TextXAlignment.Left
		productLabel.Parent = row

		local quantityLabel = Instance.new("TextLabel")
		quantityLabel.Name = "CartQuantity"
		quantityLabel.Position = UDim2.new(0.33, 0, 0, 5)
		quantityLabel.Size = UDim2.new(0.1, 0, 1, -10)
		quantityLabel.BackgroundTransparency = 1
		quantityLabel.Font = Enum.Font.GothamBold
		quantityLabel.Text = tostring(entry.Quantity)
		quantityLabel.TextColor3 = INK
		quantityLabel.TextSize = 14
		quantityLabel.TextXAlignment = Enum.TextXAlignment.Center
		quantityLabel.Parent = row

		local priceLabel = Instance.new("TextLabel")
		priceLabel.Name = "CartPrice"
		priceLabel.Position = UDim2.new(0.44, 0, 0, 5)
		priceLabel.Size = UDim2.new(0.18, -4, 1, -10)
		priceLabel.BackgroundTransparency = 1
		priceLabel.Font = Enum.Font.GothamBold
		priceLabel.Text = formatYen(getBookOrderTotal(item, entry.Quantity))
		priceLabel.TextColor3 = INK
		priceLabel.TextSize = 14
		priceLabel.TextXAlignment = Enum.TextXAlignment.Right
		priceLabel.Parent = row

		local actionsFrame = Instance.new("Frame")
		actionsFrame.Name = "CartItemActions"
		actionsFrame.Position = UDim2.new(0.64, 2, 0, 10)
		actionsFrame.Size = UDim2.new(0.34, -10, 0, 40)
		actionsFrame.BackgroundTransparency = 1
		actionsFrame.Parent = row
		local actionsLayout = Instance.new("UIListLayout")
		actionsLayout.FillDirection = Enum.FillDirection.Horizontal
		actionsLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
		actionsLayout.SortOrder = Enum.SortOrder.LayoutOrder
		actionsLayout.Padding = UDim.new(0, 6)
		actionsLayout.Parent = actionsFrame

		local orderEntryButton = Instance.new("TextButton")
		orderEntryButton.Name = "OrderItemButton"
		orderEntryButton:SetAttribute("UseResolutionScale", true)
		orderEntryButton.LayoutOrder = 1
		orderEntryButton.Size = UDim2.new(0.5, -3, 1, 0)
		orderEntryButton.BackgroundColor3 = Color3.fromRGB(255, 215, 67)
		orderEntryButton.BorderSizePixel = 0
		orderEntryButton.Font = Enum.Font.GothamBold
		orderEntryButton.Text = "Order"
		orderEntryButton.TextColor3 = Color3.fromRGB(62, 43, 24)
		orderEntryButton.TextSize = 11
		orderEntryButton.Parent = actionsFrame
		local orderEntryCorner = Instance.new("UICorner")
		orderEntryCorner.CornerRadius = UDim.new(0, 8)
		orderEntryCorner.Parent = orderEntryButton
		orderEntryButton.Activated:Connect(function()
			if orderCartEntry(entry) then
				renderCartPage()
			end
		end)

		local deleteButton = Instance.new("TextButton")
		deleteButton.Name = "DeleteCartItemButton"
		deleteButton:SetAttribute("UseResolutionScale", true)
		deleteButton.LayoutOrder = 2
		deleteButton.Size = UDim2.new(0.5, -3, 1, 0)
		deleteButton.BackgroundColor3 = Color3.fromRGB(190, 72, 82)
		deleteButton.BorderSizePixel = 0
		deleteButton.Font = Enum.Font.GothamBold
		deleteButton.Text = "Delete"
		deleteButton.TextColor3 = Color3.new(1, 1, 1)
		deleteButton.TextSize = 11
		deleteButton.Parent = actionsFrame
		local deleteCorner = Instance.new("UICorner")
		deleteCorner.CornerRadius = UDim.new(0, 8)
		deleteCorner.Parent = deleteButton
		deleteButton.Activated:Connect(function()
			cartItems[item.Name] = nil
			bookProductUISoundEvent:Fire("Delete")
			showCartFeedback("Deleted from cart: " .. item.Name)
			renderCartPage()
		end)
	end

	local footerOrder = #entries + (if #entries == 0 then 3 else 2)
	local totalLabel = Instance.new("TextLabel")
	totalLabel.Name = "CartTotalPrice"
	totalLabel.LayoutOrder = footerOrder
	totalLabel.Size = UDim2.new(1, -4, 0, 38)
	totalLabel.BackgroundTransparency = 1
	totalLabel.Font = Enum.Font.GothamBold
	totalLabel.Text = "Total Price: " .. formatYen(total)
	totalLabel.TextColor3 = INK
	totalLabel.TextSize = 18
	totalLabel.TextXAlignment = Enum.TextXAlignment.Right
	totalLabel.Parent = list

	local orderAllButton = Instance.new("TextButton")
	orderAllButton.Name = "OrderAllButton"
	orderAllButton:SetAttribute("TutorialAllowedButton", player:GetAttribute("TutorialComputerCatalog") == true)
	orderAllButton:SetAttribute("UseResolutionScale", true)
	orderAllButton.LayoutOrder = footerOrder + 1
	orderAllButton.Size = UDim2.new(1, -4, 0, 46)
	orderAllButton.BackgroundColor3 = Color3.fromRGB(255, 215, 67)
	orderAllButton.BorderSizePixel = 0
	orderAllButton.Font = Enum.Font.GothamBold
	orderAllButton.Text = "Order All"
	orderAllButton.TextColor3 = Color3.fromRGB(62, 43, 24)
	orderAllButton.TextSize = 16
	orderAllButton.Parent = list
	local orderAllCorner = Instance.new("UICorner")
	orderAllCorner.CornerRadius = UDim.new(0, 9)
	orderAllCorner.Parent = orderAllButton
	orderAllButton.Activated:Connect(function()
		if #entries == 0 then
			subtitle.Text = "Your cart is empty."
			return
		end
		local remote = ReplicatedStorage:FindFirstChild("OrderBookProduct")
		if not remote then
			subtitle.Text = "Ordering is unavailable right now."
			return
		end
		local orderItems = {}
		for _, entry in ipairs(entries) do
			table.insert(orderItems, {
				Name = entry.Item.Name,
				Quantity = entry.Quantity,
			})
		end
		local ok, success, message = pcall(function()
			return remote:InvokeServer(orderItems)
		end)
		if not ok or not success then
			local failureMessage = tostring(if ok then message or "Order failed." else "Order failed. Try again.")
			renderCartPage()
			subtitle.Text = failureMessage
			return
		end
		local finishedTutorialOrder = player:GetAttribute("TutorialComputerCatalog") == true
			and cartItems["Morning Sun Newspaper"] ~= nil
		for _, entry in ipairs(entries) do
			cartItems[entry.Item.Name] = nil
		end
		bookProductUISoundEvent:Fire("Payment")
		showCartFeedback(tostring(message or "Order successful!"))
		renderCartPage()
		subtitle.Text = tostring(message or "Books delivered to your plot!")
		if finishedTutorialOrder then
			setTutorialStageEvent:FireServer("BooksDelivered")
			player:SetAttribute("TutorialComputerCatalog", false)
		end
	end)

	if #entries == 0 then
		local emptyMessage = Instance.new("TextLabel")
		emptyMessage.Name = "CartEmptyMessage"
		emptyMessage.LayoutOrder = 2
		emptyMessage.Size = UDim2.new(1, -4, 0, 72)
		emptyMessage.BackgroundTransparency = 1
		emptyMessage.Font = Enum.Font.GothamMedium
		emptyMessage.Text = "Your cart is empty."
		emptyMessage.TextColor3 = MUTED_INK
		emptyMessage.TextSize = 16
		emptyMessage.Parent = list
	end
	applyTutorialInputLock()
end

showCartPage = function()
	renderCartPage()
end

cartButton.Activated:Connect(function()
	cartReturnAction = currentPageRenderAction
	cartReturnPageName = currentPageName
	showCartPage()
end)

local function tryUnlockCategory(category, action)
	local ok, unlocked, message = pcall(function()
		return purchaseRemote:InvokeServer(action, category.Title)
	end)
	if ok and unlocked then
		unlockedCategories[category.Title] = true
		showCategories()
		subtitle.Text = category.Title .. " unlocked!"
		return true
	end
	subtitle.Text = if ok then tostring(message or "Could not unlock this category.") else "Purchase failed. Try again."
	return false
end

local function makeCategoryButton(category, index)
	local button = Instance.new("Frame")
	button.Name = "CategoryButton" .. index
	button.LayoutOrder = index
	button.Size = UDim2.new(1, -8, 0, 100)
	button.BackgroundColor3 = PAPER
	button.BorderSizePixel = 0
	button.Parent = list

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 12)
	corner.Parent = button

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(226, 211, 194)
	stroke.Thickness = 1.25
	stroke.Parent = button

	local accent = Instance.new("Frame")
	accent.Name = "CategoryAccent"
	accent.Position = UDim2.fromOffset(0, 10)
	accent.Size = UDim2.new(0, 4, 1, -20)
	accent.BackgroundColor3 = if index % 2 == 0 then GREEN else PLUM
	accent.BorderSizePixel = 0
	accent.Parent = button
	local accentCorner = Instance.new("UICorner")
	accentCorner.CornerRadius = UDim.new(1, 0)
	accentCorner.Parent = accent

	local openButton = Instance.new("TextButton")
	openButton.Name = "OpenCategoryButton"
	openButton.Size = UDim2.new(1, -190, 1, 0)
	openButton.BackgroundTransparency = 1
	openButton.BorderSizePixel = 0
	openButton.AutoButtonColor = true
	openButton.Text = ""
	openButton:SetAttribute("TutorialAllowedButton", false)
	openButton.Parent = button

	local badge = Instance.new("Frame")
	badge.Name = "NumberBadge"
	badge.AnchorPoint = Vector2.new(0, 0.5)
	badge.Position = UDim2.new(0, 13, 0.5, 0)
	badge.Size = UDim2.fromOffset(42, 42)
	badge.BackgroundColor3 = if index % 2 == 0 then GREEN else PINK
	badge.BorderSizePixel = 0
	badge.Parent = openButton

	local badgeCorner = Instance.new("UICorner")
	badgeCorner.CornerRadius = UDim.new(1, 0)
	badgeCorner.Parent = badge

	local number = Instance.new("TextLabel")
	number.Name = "Number"
	number.Size = UDim2.fromScale(1, 1)
	number.BackgroundTransparency = 1
	number.Font = Enum.Font.GothamBold
	number.Text = tostring(index)
	number.TextColor3 = Color3.new(1, 1, 1)
	number.TextSize = 20
	number.Parent = badge

	local categoryTitle = Instance.new("TextLabel")
	categoryTitle.Name = "CategoryTitle"
	categoryTitle.Position = UDim2.new(0, 64, 0, 8)
	categoryTitle.Size = UDim2.new(1, -74, 0, 38)
	categoryTitle.BackgroundTransparency = 1
	categoryTitle.Font = Enum.Font.GothamBold
	categoryTitle.Text = category.Title
	categoryTitle.TextColor3 = INK
	categoryTitle.TextSize = 16
	categoryTitle.TextWrapped = true
	categoryTitle.TextXAlignment = Enum.TextXAlignment.Left
	categoryTitle.TextYAlignment = Enum.TextYAlignment.Center
	categoryTitle.Parent = openButton
	local categoryTitleConstraint = Instance.new("UITextSizeConstraint")
	categoryTitleConstraint.MinTextSize = 12
	categoryTitleConstraint.MaxTextSize = 15
	categoryTitleConstraint.Parent = categoryTitle
	local categorySubtitle = Instance.new("TextLabel")
	categorySubtitle.Name = "CategorySubtitle"
	categorySubtitle.Position = UDim2.new(0, 65, 0, 48)
	categorySubtitle.Size = UDim2.new(1, -75, 0, 18)
	categorySubtitle.BackgroundTransparency = 1
	categorySubtitle.Font = Enum.Font.GothamMedium
	categorySubtitle.Text = string.upper(category.Subtitle or "BOOKSTORE COLLECTION")
	categorySubtitle.TextColor3 = MUTED_INK
	categorySubtitle.TextSize = 9
	categorySubtitle.TextTruncate = Enum.TextTruncate.AtEnd
	categorySubtitle.TextXAlignment = Enum.TextXAlignment.Left
	categorySubtitle.Parent = openButton

	local purchaseButtons = {}
	local robuxButtonText
	local robuxIcon
	local function makePurchaseButton(name, label, color, callback)
		local purchaseButton = Instance.new("TextButton")
		purchaseButton.Name = name
		purchaseButton.BackgroundColor3 = color
		purchaseButton.BorderSizePixel = 0
		purchaseButton.Font = Enum.Font.GothamBold
		purchaseButton.Text = label
		purchaseButton.TextColor3 = Color3.new(1, 1, 1)
		purchaseButton.TextSize = 12
		purchaseButton.TextWrapped = true
		purchaseButton.Parent = button
		local tutorialTarget = category.Title == "Periodicals"
			and ((name == "FreeUnlockButton" and unlockedCategories[category.Title] ~= true)
				or (name == "OpenCategoryActionButton" and unlockedCategories[category.Title] == true))
		purchaseButton:SetAttribute("TutorialAllowedButton", tutorialTarget)
		local purchaseCorner = Instance.new("UICorner")
		purchaseCorner.CornerRadius = UDim.new(0, 8)
		purchaseCorner.Parent = purchaseButton
		purchaseButton.Activated:Connect(function()
			if tutorialTarget and player:GetAttribute("TutorialComputerCatalog") == true then
				task.defer(callback)
			else
				callback()
			end
		end)
		table.insert(purchaseButtons, purchaseButton)
		return purchaseButton
	end

	local function updateCategoryLayout()
		local layoutScale = math.clamp(button.AbsoluteSize.X / 500, 0.78, 1)
		local rightColumnWidth = math.min(
			190 * layoutScale,
			math.max(112 * layoutScale, button.AbsoluteSize.X * 0.52)
		)
		local buttonGap = 8 * layoutScale
		button.Size = UDim2.new(1, -8, 0, 100 * layoutScale)
		openButton.Size = UDim2.new(1, -rightColumnWidth, 1, 0)
		badge.Position = UDim2.new(0, 13 * layoutScale, 0.5, 0)
		badge.Size = UDim2.fromOffset(42 * layoutScale, 42 * layoutScale)
		number.TextSize = 20 * layoutScale
		accent.Position = UDim2.fromOffset(0, 10 * layoutScale)
		accent.Size = UDim2.new(0, 4 * layoutScale, 1, -20 * layoutScale)
		categoryTitle.Position = UDim2.new(0, 68 * layoutScale, 0, 6 * layoutScale)
		categoryTitle.Size = UDim2.new(1, -78 * layoutScale, 0, 38 * layoutScale)
		categoryTitle.TextSize = 16 * layoutScale
		categoryTitleConstraint.MinTextSize = 12 * layoutScale
		categoryTitleConstraint.MaxTextSize = 16 * layoutScale
		categorySubtitle.Position = UDim2.new(0, 69 * layoutScale, 0, 46 * layoutScale)
		categorySubtitle.Size = UDim2.new(1, -79 * layoutScale, 0, 18 * layoutScale)
		categorySubtitle.TextSize = 9 * layoutScale
		if robuxButtonText then
			robuxButtonText.TextSize = 10 * layoutScale
		end
		if robuxIcon then
			robuxIcon.Size = UDim2.fromOffset(16 * layoutScale, 16 * layoutScale)
		end
		for buttonIndex, purchaseButton in ipairs(purchaseButtons) do
			local buttonWidth
			local rightOffset
			if #purchaseButtons == 1 then
				buttonWidth = math.min(86 * layoutScale, rightColumnWidth - 16 * layoutScale)
				rightOffset = -12 * layoutScale
			else
				buttonWidth = (rightColumnWidth - buttonGap) / 2
				rightOffset = if buttonIndex == 1
					then -(buttonWidth + buttonGap + 8 * layoutScale)
					else -8 * layoutScale
			end
			purchaseButton.Position = UDim2.new(1, rightOffset, 0.5, 0)
			purchaseButton.AnchorPoint = Vector2.new(1, 0.5)
			purchaseButton.Size = UDim2.fromOffset(buttonWidth, 46 * layoutScale)
			purchaseButton.TextSize = 10 * layoutScale
		end
	end

	local isUnlocked = unlockedCategories[category.Title] == true
	if isUnlocked then
		makePurchaseButton("OpenCategoryActionButton", "Open", GREEN, function()
			showProducts(category)
		end)
	elseif category.Unlock.Free then
		makePurchaseButton("FreeUnlockButton", "Free Unlock", GREEN, function()
			tryUnlockCategory(category, "UnlockFree")
		end)
	else
		makePurchaseButton("YenUnlockButton", "Unlock " .. formatYen(category.Unlock.YenPrice), GREEN, function()
			tryUnlockCategory(category, "BuyWithYen")
		end)
		local robuxButton = makePurchaseButton("RobuxUnlockButton", "", PLUM, function()
			MarketplaceService:PromptProductPurchase(player, category.Unlock.ProductId)
		end)
		local robuxButtonContents = Instance.new("Frame")
		robuxButtonContents.Name = "RobuxButtonContents"
		robuxButtonContents.Size = UDim2.fromScale(1, 1)
		robuxButtonContents.BackgroundTransparency = 1
		robuxButtonContents.Parent = robuxButton
		local robuxContentLayout = Instance.new("UIListLayout")
		robuxContentLayout.FillDirection = Enum.FillDirection.Horizontal
		robuxContentLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
		robuxContentLayout.VerticalAlignment = Enum.VerticalAlignment.Center
		robuxContentLayout.Padding = UDim.new(0, 3)
		robuxContentLayout.Parent = robuxButtonContents
		robuxButtonText = Instance.new("TextLabel")
		robuxButtonText.Name = "UnlockWithText"
		robuxButtonText.AutomaticSize = Enum.AutomaticSize.X
		robuxButtonText.Size = UDim2.new(0, 0, 1, 0)
		robuxButtonText.BackgroundTransparency = 1
		robuxButtonText.Font = Enum.Font.GothamBold
		robuxButtonText.Text = "Unlock"
		robuxButtonText.TextColor3 = Color3.new(1, 1, 1)
		robuxButtonText.TextSize = 10
		robuxButtonText.Parent = robuxButtonContents
		robuxIcon = Instance.new("ImageLabel")
		robuxIcon.Name = "RobuxIcon"
		robuxIcon.Size = UDim2.fromOffset(16, 16)
		robuxIcon.BackgroundTransparency = 1
		robuxIcon.Image = "rbxasset://textures/ui/common/robux_small.png"
		robuxIcon.ImageColor3 = Color3.new(1, 1, 1)
		robuxIcon.ScaleType = Enum.ScaleType.Fit
		robuxIcon.Parent = robuxButtonContents
	end
	updateCategoryLayout()
	button:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateCategoryLayout)

	openButton.Activated:Connect(function()
		if unlockedCategories[category.Title] then
			showProducts(category)
		else
			subtitle.Text = "Use an unlock button to access this category."
		end
	end)
end

local function makeProductButton(product, index, pageTitle)
	local button = Instance.new("TextButton")
	button.Name = "ProductButton" .. index
	button.LayoutOrder = index
	button.Size = UDim2.new(1, -8, 0, 0)
	button.AutomaticSize = Enum.AutomaticSize.Y
	button.BackgroundColor3 = PAPER
	button.BorderSizePixel = 0
	button.AutoButtonColor = false
	button.Active = true
	button.Interactable = true
	button.Selectable = true
	button.Text = ""
	button.Parent = list
	local tutorialTarget = product.Name == "Morning Sun Newspaper"
	button:SetAttribute("TutorialAllowedButton", tutorialTarget)
	if tutorialTarget then
		button.Name = "NewspapersPageButton"
	end

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 11)
	corner.Parent = button

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(232, 208, 199)
	stroke.Thickness = 1
	stroke.Parent = button

	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0, 12)
	padding.PaddingBottom = UDim.new(0, 12)
	padding.PaddingLeft = UDim.new(0, 14)
	padding.PaddingRight = UDim.new(0, 14)
	padding.Parent = button

	local contentLayout = Instance.new("UIListLayout")
	contentLayout.Padding = UDim.new(0, 6)
	contentLayout.SortOrder = Enum.SortOrder.LayoutOrder
	contentLayout.Parent = button

	local productTitle = Instance.new("TextLabel")
	productTitle.Name = "ProductTitle"
	productTitle.LayoutOrder = 1
	productTitle.Size = UDim2.new(1, 0, 0, 0)
	productTitle.AutomaticSize = Enum.AutomaticSize.Y
	productTitle.BackgroundTransparency = 1
	productTitle.Active = false
	productTitle.Font = Enum.Font.GothamBold
	productTitle.RichText = true
	productTitle.Text = pageTitle or product.CategoryTitle or product.Title
	productTitle.TextColor3 = PLUM
	productTitle.TextSize = 17
	productTitle.TextWrapped = true
	productTitle.TextXAlignment = Enum.TextXAlignment.Left
	productTitle.Parent = button

	local productDescription = Instance.new("TextLabel")
	productDescription.Name = "ProductDescription"
	productDescription.LayoutOrder = 2
	productDescription.Size = UDim2.new(1, 0, 0, 0)
	productDescription.AutomaticSize = Enum.AutomaticSize.Y
	productDescription.BackgroundTransparency = 1
	productDescription.Active = false
	productDescription.Font = Enum.Font.Gotham
	productDescription.Text = product.Description
	productDescription.TextColor3 = INK
	productDescription.TextSize = 15
	productDescription.TextWrapped = true
	productDescription.TextXAlignment = Enum.TextXAlignment.Left
	productDescription.Parent = button

	local lastProductSelectionAt = -math.huge
	local function openSelectedProduct()
		local now = os.clock()
		if now - lastProductSelectionAt < 0.3 then
			return
		end
		lastProductSelectionAt = now
		if tutorialTarget and player:GetAttribute("TutorialComputerCatalog") == true then
			task.defer(showProductDetails, product, category)
		else
			showProductDetails(product, category)
		end
	end
	button.Activated:Connect(openSelectedProduct)
	button.InputBegan:Connect(function(input)
		if tutorialTarget and player:GetAttribute("TutorialComputerCatalog") == true then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			local startPosition = Vector2.new(input.Position.X, input.Position.Y)
			local largestMovement = 0
			local movementConnection = UserInputService.InputChanged:Connect(function(changedInput)
				if changedInput == input then
					local currentPosition = Vector2.new(changedInput.Position.X, changedInput.Position.Y)
					largestMovement = math.max(largestMovement, (currentPosition - startPosition).Magnitude)
				end
			end)
			input.Changed:Connect(function()
				if input.UserInputState ~= Enum.UserInputState.End then
					return
				end
				movementConnection:Disconnect()
				local endPosition = Vector2.new(input.Position.X, input.Position.Y)
				largestMovement = math.max(largestMovement, (endPosition - startPosition).Magnitude)
				if largestMovement <= 12 then
					openSelectedProduct()
				end
			end)
		end
	end)
end

showCategories = function()
	orderPanel.Visible = false
	title.Text = "Categories"
	currentPageName = "Categories"
	currentPageRenderAction = showCategories
	clearCategoryList()
	listLayout.HorizontalAlignment = Enum.HorizontalAlignment.Left
	activeCategory = nil
	backAction = nil
	backButton.Visible = false
	list.Position = UDim2.fromOffset(18, 68)
	list.Size = UDim2.new(1, -36, 1, -86)
	subtitle.Text = "Browse the bookstore catalog"
	for index, category in ipairs(categories) do
		makeCategoryButton(category, index)
	end
	applyTutorialInputLock()
end

showProducts = function(category)
	orderPanel.Visible = false
	title.Text = "Book Types"
	currentPageName = "Book Types"
	currentPageRenderAction = function()
		showProducts(category)
	end
	listLayout.HorizontalAlignment = Enum.HorizontalAlignment.Left
	if not unlockedCategories[category.Title] then
		subtitle.Text = "Unlock this category before browsing its books."
		return
	end
	clearCategoryList()
	activeCategory = category
	backAction = showCategories
	backButton.Visible = true
	list.Position = UDim2.fromOffset(18, 102)
	list.Size = UDim2.new(1, -36, 1, -120)
	setBackButtonDestination("Categories")
	subtitle.Text = category.Title
	for index, product in ipairs(category.Products) do
		local pageTitle
		if category.Title == "Periodicals" then
			pageTitle = if product.PreviewKind == "Magazine" then "Magazine" else "Newspaper"
		end
		makeProductButton(product, index, pageTitle)
	end
	applyTutorialInputLock()
end

showProductDetails = function(product, category)
	orderPanel.Visible = false
	title.Text = "Products"
	currentPageName = "Products"
	currentPageRenderAction = function()
		showProductDetails(product, category)
	end
	clearCategoryList()
	listLayout.HorizontalAlignment = Enum.HorizontalAlignment.Left
	activeCategory = category
	backAction = function()
		showProducts(category)
	end
	backButton.Visible = true
	setBackButtonDestination("Book Types")
	subtitle.Text = product.DisplayName or product.Name

	local detailPage = Instance.new("Frame")
	detailPage.Name = "ProductDetailPage"
	detailPage.LayoutOrder = 1
	detailPage.Size = UDim2.new(1, -8, 0, 0)
	detailPage.AutomaticSize = Enum.AutomaticSize.Y
	detailPage.BackgroundColor3 = PAPER
	detailPage.BorderSizePixel = 0
	detailPage.Parent = list

	local detailCorner = Instance.new("UICorner")
	detailCorner.CornerRadius = UDim.new(0, 12)
	detailCorner.Parent = detailPage

	local detailStroke = Instance.new("UIStroke")
	detailStroke.Color = Color3.fromRGB(232, 208, 199)
	detailStroke.Thickness = 1
	detailStroke.Parent = detailPage

	local detailPadding = Instance.new("UIPadding")
	detailPadding.PaddingTop = UDim.new(0, 18)
	detailPadding.PaddingBottom = UDim.new(0, 18)
	detailPadding.PaddingLeft = UDim.new(0, 18)
	detailPadding.PaddingRight = UDim.new(0, 18)
	detailPadding.Parent = detailPage

	local detailLayout = Instance.new("UIListLayout")
	detailLayout.Padding = UDim.new(0, 10)
	detailLayout.SortOrder = Enum.SortOrder.LayoutOrder
	detailLayout.Parent = detailPage

	local thumbnailItems = {}
	local seenThumbnailNames = {}
	local function addThumbnail(item)
		if item and type(item.Name) == "string" and not seenThumbnailNames[item.Name] then
			seenThumbnailNames[item.Name] = true
			table.insert(thumbnailItems, item)
		end
	end
	if product.PreviewKind == "Magazine" then
		addThumbnail(product)
	elseif product.PreviewKind == "Newspaper" then
		addThumbnail(product)
		for _, relatedProduct in ipairs(product.AdditionalProducts or {}) do
			addThumbnail(relatedProduct)
		end
	elseif category and type(category.Products) == "table" then
		for _, categoryProduct in ipairs(category.Products) do
			addThumbnail(categoryProduct)
			for _, relatedProduct in ipairs(categoryProduct.AdditionalProducts or {}) do
				addThumbnail(relatedProduct)
			end
		end
	end
	if #thumbnailItems == 0 then
		addThumbnail(product)
		for _, relatedProduct in ipairs(product.AdditionalProducts or {}) do
			addThumbnail(relatedProduct)
		end
	end

	local thumbnailGrid = Instance.new("Frame")
	thumbnailGrid.Name = "ProductThumbnailGrid"
	thumbnailGrid.LayoutOrder = 1
	thumbnailGrid.Size = UDim2.new(1, 0, 0, 0)
	thumbnailGrid.BackgroundTransparency = 1
	thumbnailGrid.Parent = detailPage

	local thumbnailCards = {}
	for index, item in ipairs(thumbnailItems) do
		local isTutorialNewspaper = item.Name == "Morning Sun Newspaper"
		local card = Instance.new("Frame")
		card.Name = "ProductThumbnailCard" .. index
		card.BackgroundColor3 = PAPER
		card.BorderSizePixel = 0
		card.ClipsDescendants = true
		card.Active = false
		card.Parent = thumbnailGrid

		local cardCorner = Instance.new("UICorner")
		cardCorner.CornerRadius = UDim.new(0, 10)
		cardCorner.Parent = card

		local cardStroke = Instance.new("UIStroke")
		cardStroke.Color = Color3.fromRGB(232, 208, 199)
		cardStroke.Thickness = 1
		cardStroke.Parent = card

		local imageBox = Instance.new("Frame")
		imageBox.Name = "ProductImageBox"
		imageBox.Position = UDim2.fromOffset(6, 6)
		imageBox.Size = UDim2.new(1, -12, 0, 0)
		imageBox.BackgroundColor3 = Color3.fromRGB(232, 226, 216)
		imageBox.BorderSizePixel = 0
		imageBox.ClipsDescendants = true
		imageBox.Parent = card

		if item.ImageAssetId then
			local thumbnail = Instance.new("ImageLabel")
			thumbnail.Name = "ProductThumbnail"
			thumbnail.Size = UDim2.fromScale(1, 1)
			thumbnail.BackgroundTransparency = 1
			thumbnail.Image = item.ImageAssetId
			thumbnail.ScaleType = Enum.ScaleType.Fit
			thumbnail.ImageColor3 = Color3.new(1, 1, 1)
			thumbnail.ImageTransparency = 0
			thumbnail.Parent = imageBox
			task.spawn(function()
				local fetchStatus
				local success, loadError = pcall(function()
					ContentProvider:PreloadAsync({thumbnail}, function(_, status)
						fetchStatus = status
					end)
				end)
				if not success or fetchStatus ~= Enum.AssetFetchStatus.Success then
					warn("Failed to load periodical product thumbnail:", loadError or fetchStatus)
				end
			end)
		else
			local placeholder = Instance.new("TextLabel")
			placeholder.Name = "ProductPlaceholder"
			placeholder.Size = UDim2.fromScale(1, 1)
			placeholder.BackgroundTransparency = 1
			placeholder.Font = Enum.Font.GothamBold
			placeholder.Text = item.Name
			placeholder.TextColor3 = PLUM
			placeholder.TextScaled = true
			placeholder.TextWrapped = true
			placeholder.Parent = imageBox
		end
		local packBadge = Instance.new("TextLabel")
		packBadge.Name = "ProductPackSizeBadge"
		packBadge.AnchorPoint = Vector2.new(1, 0)
		packBadge.Position = UDim2.new(1, -6, 0, 6)
		packBadge.Size = UDim2.fromOffset(62, 22)
		packBadge.BackgroundColor3 = Color3.fromRGB(255, 215, 67)
		packBadge.BorderSizePixel = 0
		packBadge.Font = Enum.Font.GothamBold
		packBadge.Text = tostring(getBookPackQuantity(item)) .. " pcs"
		packBadge.TextColor3 = Color3.fromRGB(62, 43, 24)
		packBadge.TextSize = 12
		packBadge.ZIndex = 2
		packBadge.Parent = imageBox
		local packBadgeCorner = Instance.new("UICorner")
		packBadgeCorner.CornerRadius = UDim.new(0, 6)
		packBadgeCorner.Parent = packBadge

		local priceLabel = Instance.new("TextLabel")
		priceLabel.Name = "ProductPrice"
		priceLabel.AnchorPoint = Vector2.new(0.5, 1)
		priceLabel.Position = UDim2.new(0.5, 0, 1, -52)
		priceLabel.Size = UDim2.new(1, -12, 0, 24)
		priceLabel.BackgroundColor3 = GREEN
		priceLabel.BorderSizePixel = 0
		priceLabel.Font = Enum.Font.GothamBold
		priceLabel.Text = formatYen(bookPrices[item.Name] or tonumber(item.Price) or 0)
			.. " / " .. tostring(getBookPackQuantity(item)) .. " pcs"
		priceLabel.TextColor3 = Color3.new(1, 1, 1)
		priceLabel.TextSize = 14
		priceLabel.Parent = card
		local priceCorner = Instance.new("UICorner")
		priceCorner.CornerRadius = UDim.new(0, 6)
		priceCorner.Parent = priceLabel
		local sellingPriceLabel = Instance.new("TextLabel")
		sellingPriceLabel.Name = "ProductSellingPrice"
		sellingPriceLabel.AnchorPoint = Vector2.new(0.5, 1)
		sellingPriceLabel.Position = UDim2.new(0.5, 0, 1, -25)
		sellingPriceLabel.Size = UDim2.new(1, -12, 0, 22)
		sellingPriceLabel.BackgroundTransparency = 1
		sellingPriceLabel.Font = Enum.Font.GothamMedium
		sellingPriceLabel.Text = "Selling price: " .. formatYen(tonumber(item.SellingPrice) or 0) .. "/pc"
		sellingPriceLabel.TextColor3 = INK
		sellingPriceLabel.TextSize = 12
		sellingPriceLabel.TextTruncate = Enum.TextTruncate.AtEnd
		sellingPriceLabel.Parent = card

		local name = Instance.new("TextLabel")
		name.Name = "ProductDisplayName"
		name:SetAttribute("IgnoreResolutionTextScale", true)
		name.BackgroundTransparency = 1
		name.Font = Enum.Font.GothamBold
		name.Text = item.DisplayName or item.Name
		name.TextColor3 = PLUM
		name.TextSize = 16
		name.TextWrapped = true
		name.TextXAlignment = Enum.TextXAlignment.Center
		name.TextYAlignment = Enum.TextYAlignment.Center
		name.Parent = card

		table.insert(thumbnailCards, {
			Card = card,
			ImageBox = imageBox,
			Name = name,
			Price = priceLabel,
			SellingPrice = sellingPriceLabel,
		})
		local openButton = Instance.new("TextButton")
		openButton.Name = if isTutorialNewspaper then "MorningSunBookButton" else "OpenProductDetailsButton" .. index
		openButton.Size = UDim2.fromScale(1, 1)
		openButton.BackgroundTransparency = 1
		openButton.BorderSizePixel = 0
		openButton.AutoButtonColor = false
		openButton.Text = ""
		openButton.ZIndex = 10
		openButton:SetAttribute("TutorialAllowedButton", isTutorialNewspaper)
		openButton.Parent = card
		if isTutorialNewspaper and player:GetAttribute("TutorialComputerCatalog") == true then
			addMorningSunTutorialArrow(openButton)
		end
		openButton.Activated:Connect(function()
			task.defer(showFullBookDetailsPage, item, category, product)
		end)
	end

	local function updateThumbnailGridLayout()
		local gridWidth = thumbnailGrid.AbsoluteSize.X
		if gridWidth <= 0 then
			return
		end
		local gap = 12
		local columnCount = playerGui:GetAttribute("BookProductsThumbnailColumns")
		if columnCount ~= 2 and columnCount ~= 3 then
			columnCount = 3
		end
		local cardWidth = (gridWidth - gap * (columnCount - 1)) / columnCount
		local imageHeight = math.max(20, (cardWidth - 12) / 2)
		local nameHeight = if gridWidth < 380 then 76 elseif gridWidth < 520 then 64 else 48
		local cardHeight = imageHeight + nameHeight + 86
		for index, elements in ipairs(thumbnailCards) do
			local column = (index - 1) % columnCount
			local row = math.floor((index - 1) / columnCount)
			elements.Card.Size = UDim2.new(1 / columnCount, -gap * (columnCount - 1) / columnCount, 0, cardHeight)
			elements.Card.Position = UDim2.new(column / columnCount, column * gap / columnCount, 0, row * (cardHeight + gap))
			elements.ImageBox.Size = UDim2.new(1, -12, 0, imageHeight)
			elements.Name.Position = UDim2.fromOffset(6, imageHeight + 10)
			elements.Name.Size = UDim2.new(1, -12, 0, nameHeight)
			elements.Name.TextSize = if gridWidth < 380 then 10 elseif gridWidth < 520 then 12 else 16
			elements.Price.TextSize = math.clamp(cardWidth / 11, 10, 14)
			elements.SellingPrice.TextSize = math.clamp(cardWidth / 12, 9, 12)
		end
		local rowCount = math.ceil(#thumbnailCards / columnCount)
		thumbnailGrid.Size = UDim2.new(1, 0, 0, rowCount * cardHeight + math.max(0, rowCount - 1) * gap)
	end
	thumbnailGrid:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateThumbnailGridLayout)
	task.defer(updateThumbnailGridLayout)
	applyTutorialInputLock()
end

backButton.Activated:Connect(function()
	if player:GetAttribute("TutorialComputerCatalog") ~= true and backAction then
		backAction()
	end
end)

local opened = false
local function closeCatalog()
	if player:GetAttribute("TutorialComputerCatalog") == true then
		return
	end
	player:SetAttribute("TutorialComputerCatalog", false)
	orderPanel.Visible = false
	if not opened then
		return
	end
	opened = false
	local fade = TweenService:Create(dimmer, TweenInfo.new(0.16), {BackgroundTransparency = 1})
	fade:Play()
	fade.Completed:Once(function()
		if not opened then
			gui.Enabled = false
		end
	end)
end

local function openCatalog()
	showCategories()
	opened = true
	gui.Enabled = true
	dimmer.BackgroundTransparency = 1
	local targetPosition = screen.Position
	local startingPosition = UDim2.new(
		targetPosition.X.Scale,
		targetPosition.X.Offset,
		targetPosition.Y.Scale,
		targetPosition.Y.Offset + 14
	)
	screen.Position = startingPosition
	TweenService:Create(dimmer, TweenInfo.new(0.2), {BackgroundTransparency = 0.32}):Play()
	TweenService:Create(screen, TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Position = targetPosition,
	}):Play()
	task.spawn(function()
		if refreshUnlockStatuses() and opened and currentPageName == "Categories" then
			showCategories()
		end
	end)
end

MarketplaceService.PromptProductPurchaseFinished:Connect(function(userId, productId, isPurchased)
	if userId ~= player.UserId or not isPurchased then
		return
	end
	local purchasedCategory
	for _, category in ipairs(categories) do
		if category.Unlock and category.Unlock.ProductId == productId then
			purchasedCategory = category
			break
		end
	end
	if not purchasedCategory then
		return
	end
	task.spawn(function()
		for _ = 1, 5 do
			task.wait(1)
			if refreshUnlockStatuses() and unlockedCategories[purchasedCategory.Title] then
				if opened then
					showCategories()
					subtitle.Text = purchasedCategory.Title .. " unlocked!"
				end
				return
			end
		end
	end)
end)

closeButton.Activated:Connect(closeCatalog)
UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if opened and not gameProcessed and input.KeyCode == Enum.KeyCode.Escape then
		closeCatalog()
	end
end)

local boundPrompts = setmetatable({}, {__mode = "k"})

local function isTutorialComputerMode()
	local stage = player:GetAttribute("CleaningTutorialStage")
	return player:GetAttribute("CleaningTutorialActive") == true
		or stage == "BuildMode"
		or stage == "ComputerReached"
		or stage == "BooksDelivered"
		or stage == "BookCollected"
end

local function isLand1Computer(computer)
	if not computer then
		return false
	end
	local land = Workspace:FindFirstChild("LandLayout")
	return land ~= nil and computer:IsDescendantOf(land)
end

local function updateComputerPromptAvailability(prompt)
	local promptState = boundPrompts[prompt]
	if not promptState then
		return
	end
	local computer = prompt:FindFirstAncestor("Computer Table")
	local hasTutorialArrow = computer ~= nil and computer:FindFirstChild("TutorialComputerArrow", true) ~= nil
	local restrictedTutorialComputer = isTutorialComputerMode() and isLand1Computer(computer)
	prompt.Enabled = promptState.OriginalEnabled and (not restrictedTutorialComputer or hasTutorialArrow)
end

local function refreshComputerPromptAvailability()
	for prompt in pairs(boundPrompts) do
		if prompt.Parent then
			updateComputerPromptAvailability(prompt)
		end
	end
end

player:GetAttributeChangedSignal("CleaningTutorialActive"):Connect(refreshComputerPromptAvailability)
player:GetAttributeChangedSignal("CleaningTutorialStage"):Connect(refreshComputerPromptAvailability)

Workspace.DescendantAdded:Connect(function(descendant)
	if descendant.Name == "TutorialComputerArrow" then
		task.defer(refreshComputerPromptAvailability)
	end
end)

Workspace.DescendantRemoving:Connect(function(descendant)
	if descendant.Name == "TutorialComputerArrow" then
		task.defer(refreshComputerPromptAvailability)
	end
end)

local function bindPrompt(prompt)
	if not prompt:IsA("ProximityPrompt") or prompt.Name ~= "BookProductsUsePrompt"
		or boundPrompts[prompt] then
		return
	end
	boundPrompts[prompt] = {OriginalEnabled = prompt.Enabled}
	updateComputerPromptAvailability(prompt)
	prompt.Triggered:Connect(function(triggeringPlayer)
		if triggeringPlayer == nil or triggeringPlayer == player then
			local computer = prompt:FindFirstAncestor("Computer Table")
			local isTutorialTarget = isTutorialComputerMode() and isLand1Computer(computer)
			local tutorialArrow = isTutorialTarget and computer:FindFirstChild("TutorialComputerArrow", true)
			if isTutorialTarget and not tutorialArrow then
				updateComputerPromptAvailability(prompt)
				return
			end
			local playerGui = player:FindFirstChildOfClass("PlayerGui")
			if playerGui then
				for _, descendant in ipairs(playerGui:GetDescendants()) do
					if descendant:IsA("GuiButton") and descendant.Name == "BuildModeButton" then
						descendant:SetAttribute("ForceVisibleForTutorial", false)
						descendant:SetAttribute("HiddenForCleaningTutorial", false)
						break
					end
				end
			end
			if tutorialArrow then
				player:SetAttribute("TutorialComputerCatalog", true)
				setTutorialStageEvent:FireServer("ComputerReached")
				tutorialArrow:Destroy()
			end
			openCatalog()
		end
	end)
end

local function bindComputer(model)
	if not model:IsA("Model") or model.Name ~= "Computer Table" then
		return
	end
	local anchor = model:FindFirstChild("TableTop") or model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
	if not anchor or not anchor:IsA("BasePart") then
		return
	end
	local prompt = anchor:FindFirstChild("BookProductsUsePrompt")
	if not prompt then
		prompt = Instance.new("ProximityPrompt")
		prompt.Name = "BookProductsUsePrompt"
		prompt.ActionText = "Use"
		prompt.ObjectText = "Computer"
		prompt.KeyboardKeyCode = Enum.KeyCode.E
		prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
		prompt.HoldDuration = 0
		prompt.MaxActivationDistance = 10
		prompt.RequiresLineOfSight = false
		prompt.UIOffset = Vector2.new(0, -28)
		prompt.Parent = anchor
	end
	bindPrompt(prompt)
end

for _, descendant in ipairs(Workspace:GetDescendants()) do
	if descendant:IsA("Model") and descendant.Name == "Computer Table" then
		bindComputer(descendant)
	end
end

Workspace.DescendantAdded:Connect(function(descendant)
	if descendant:IsA("ProximityPrompt") and descendant.Name == "BookProductsUsePrompt" then
		task.defer(bindPrompt, descendant)
	elseif descendant:IsA("Model") and descendant.Name == "Computer Table" then
		task.defer(bindComputer, descendant)
	end
end)
