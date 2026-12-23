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
local claimSpaceRemote = ReplicatedStorage:WaitForChild("ClaimPlotSpaceFromComputer")
assert(claimSpaceRemote:IsA("RemoteFunction"), "ClaimPlotSpaceFromComputer must be a RemoteFunction.")
local shopControlRemote = ReplicatedStorage:WaitForChild("BookstoreShopControl")
assert(shopControlRemote:IsA("RemoteFunction"), "BookstoreShopControl must be a RemoteFunction.")
local rentersLiveDetailsRemote = ReplicatedStorage:WaitForChild("GetRentersLiveDetails")
assert(rentersLiveDetailsRemote:IsA("RemoteFunction"), "GetRentersLiveDetails must be a RemoteFunction.")

local CREAM = Color3.fromRGB(255, 247, 231)
local PAPER = Color3.fromRGB(255, 252, 245)
local INK = Color3.fromRGB(58, 43, 48)
local MUTED_INK = Color3.fromRGB(124, 101, 102)
local PLUM = Color3.fromRGB(129, 45, 78)
local PINK = Color3.fromRGB(238, 160, 185)
local GREEN = Color3.fromRGB(82, 126, 91)
local YEN_SYMBOL = utf8.char(165)
local bookPrices
local BOOK_PACK_QUANTITY = 12
local MAX_BOOK_ORDER_QUANTITY = 1200
local function getBookPackQuantity(item)
	return tonumber(item.PackQuantity) or BOOK_PACK_QUANTITY
end

local function getBookOrderTotal(item, quantity)
	local packQuantity = getBookPackQuantity(item)
	local packPrice = bookPrices[item.Name].BoxCost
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
				DisplayName = "Japan Life\n日本ライフ (Nihon Life)",
				CategoryTitle = "<b>Magazines</b> (雑誌 / <i>Zasshi</i>)",
				PreviewKind = "Magazine",
				ImageAssetId = "rbxassetid://97948252714949",
				AdditionalProducts = {
					{
						Name = "Journey Japan",
						ImageAssetId = "rbxassetid://131216687794112",
						PreviewName = "JourneyJapanPreview",
						DisplayName = "Journey Japan\n旅の日本 (Tabi no Nippon)",
					},
					{
						Name = "Gourmet Nippon",
						ImageAssetId = "rbxassetid://131755711848455",
						DisplayName = "Gourmet Nippon\nグルメ日本",
						PreviewName = "GourmetNipponPreview",
					},
				},
				CatalogTitle = "<b>Japan Life · Weekly Magazine</b><br/>日本ライフ (Nihon Life) · 週刊マガジン (Shūkan Magajin)",
				Title = "<b>Magazines</b> (雑誌 / <i>Zasshi</i>)",
				Description = "Glossy, colorful weekly or monthly booklets covering fashion, video games, anime news, cars, or local food spots.",
			},
			{
				Name = "Morning Sun Newspaper",
				DisplayName = "Morning Sun Newspaper\n朝日新聞 (Asahi Shimbun)",
				CategoryTitle = "<b>Newspapers</b> (新聞 / <i>Shinbun</i>)",
				PreviewKind = "Newspaper",
				ImageAssetId = "rbxassetid://88547770033440",
				AdditionalProducts = {
					{
						Name = "Tokyo Times",
						DisplayName = "Tokyo Times\n東京タイムズ (Tokyo Taimuzu)",
						ImageAssetId = "rbxassetid://77867205231204",
					},
					{
						Name = "Mainichi News",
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
local feedbackSuccessColor = Color3.fromRGB(75, 220, 115)
local feedbackWarningColor = Color3.fromRGB(255, 91, 91)

local feedbackIcon = Instance.new("TextLabel")
feedbackIcon.Name = "CheckIcon"
feedbackIcon.Position = UDim2.fromOffset(16, 0)
feedbackIcon.Size = UDim2.fromOffset(52, 82)
feedbackIcon.BackgroundTransparency = 1
feedbackIcon.Font = Enum.Font.GothamBold
feedbackIcon.Text = utf8.char(10003)
feedbackIcon.TextColor3 = feedbackSuccessColor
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
local function showCartFeedback(message, isWarning)
	table.insert(cartFeedbackQueue, {
		Message = message,
		IsWarning = isWarning == true,
	})
	if isShowingCartFeedback then
		return
	end
	isShowingCartFeedback = true
	task.spawn(function()
		while #cartFeedbackQueue > 0 do
			local feedback = table.remove(cartFeedbackQueue, 1)
			local feedbackColor = if feedback.IsWarning then feedbackWarningColor else feedbackSuccessColor
			feedbackText.Text = feedback.Message
			feedbackIcon.Text = if feedback.IsWarning then "!" else utf8.char(10003)
			feedbackIcon.TextColor3 = feedbackColor
			feedbackStroke.Color = feedbackColor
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

local function showOrderWarning(message)
	if message == "Not enough Yen."
		or message == "Please receive your current delivery before placing another order." then
		showCartFeedback(message, true)
		bookProductUISoundEvent:Fire("OrderWarning")
	end
end

local function applyTutorialInputLock()
	local tutorialActive = player:GetAttribute("TutorialComputerCatalog") == true
	for _, descendant in ipairs(gui:GetDescendants()) do
		if not descendant:IsA("GuiButton") or descendant:GetAttribute("CatalogBackButton") then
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

-- Lay out desktop pages in one coordinate system. Scale the whole window
-- so fixed-size text, buttons and scroll rows grow with the display.
local desktopSize = Vector2.new(960, 640)
local computerScreenAspectRatio = desktopSize.X / desktopSize.Y

local computerScreenScale = Instance.new("UIScale")
computerScreenScale.Name = "ResponsiveScale"
computerScreenScale.Parent = screen
local function updateComputerScreenScale()
	local viewport = dimmer.AbsoluteSize
	if viewport.X <= 0 or viewport.Y <= 0 then return end
	local desktopRoom = math.min(viewport.X, viewport.Y) - 700
	local compact = desktopRoom <= 0
	gui:SetAttribute("ScaleContentsTogether", not compact)
	if compact then
		-- Keep the existing top-right compact layout on smaller screens.
		local panelWidth = math.min(viewport.X, viewport.Y * computerScreenAspectRatio)
		local panelHeight = panelWidth / computerScreenAspectRatio
		computerScreenScale.Scale = 1
		screen.AnchorPoint = Vector2.new(1, 0)
		screen.Position = UDim2.new(1, 0, 0, 0)
		screen.Size = UDim2.fromOffset(panelWidth, panelHeight)
		local safeInsets = GuiService:GetGuiInset()
		orderPanelScale.Scale = math.clamp(math.min(viewport.X / 1280, (viewport.Y - safeInsets.Y) / 720), 0.72, 1.15)
		orderPanel.Size = UDim2.fromOffset(math.clamp(panelWidth * 0.54, 215, 350), math.clamp(panelHeight * 0.7, 265, 430))
		orderPanel.AnchorPoint = Vector2.new(0, 0.5)
		orderPanel.Position = UDim2.fromOffset(8, panelHeight / 2)
		return
	end

	local sideWidth, gap = 350, 12
	local totalWidth = desktopSize.X + (if orderPanel.Visible then sideWidth + gap else 0)
	-- Introduce margins gradually so a 701px window doesn't shrink the panel.
	local width = viewport.X - math.min(viewport.X * 0.10, desktopRoom / 2)
	local height = viewport.Y - math.min(viewport.Y * 0.12, desktopRoom / 2)
	local scale = math.min(width / totalWidth, height / desktopSize.Y)
	screen.AnchorPoint = Vector2.new(1, 0.5)
	screen.Position = UDim2.new(1, 0, 0.5, 0)
	screen.Size = UDim2.fromOffset(desktopSize.X, desktopSize.Y)
	computerScreenScale.Scale = scale
	orderPanelScale.Scale = scale
	orderPanel.Size = UDim2.fromOffset(sideWidth, 430)
	orderPanel.AnchorPoint = Vector2.new(1, 0.5)
	orderPanel.Position = UDim2.new(1, -(desktopSize.X + gap) * scale, 0.5, 0)
end
dimmer:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateComputerScreenScale)
orderPanel:GetPropertyChangedSignal("Visible"):Connect(updateComputerScreenScale)

local screenCorner = Instance.new("UICorner")
screenCorner.CornerRadius = UDim.new(0, 20)
screenCorner.Parent = screen

local screenStroke = Instance.new("UIStroke")
screenStroke.Color = Color3.fromRGB(21, 20, 24)
screenStroke.Thickness = 5
screenStroke.Parent = screen

local inner = Instance.new("Frame")
inner.Name = "Display"
inner.Position = UDim2.fromOffset(12, 12)
inner.Size = UDim2.new(1, -24, 1, -24)
inner.BackgroundColor3 = CREAM
inner.BorderSizePixel = 0
inner.ClipsDescendants = true
inner.Parent = screen

local innerCorner = Instance.new("UICorner")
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
title.Size = UDim2.new(1, -286, 0, 25)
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
subtitle.Size = UDim2.new(1, -288, 0, 22)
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

local ordersButton = Instance.new("TextButton")
ordersButton.Name = "OrdersButton"
ordersButton:SetAttribute("UseResolutionScale", true)
ordersButton.AnchorPoint = Vector2.new(1, 0.5)
ordersButton.Position = UDim2.new(1, -170, 0.5, 0)
ordersButton.Size = UDim2.fromOffset(94, 34)
ordersButton.BackgroundColor3 = Color3.fromRGB(238, 145, 58)
ordersButton.BorderSizePixel = 0
ordersButton.Font = Enum.Font.GothamBold
ordersButton.Text = "📦 Orders"
ordersButton.TextColor3 = Color3.fromRGB(62, 43, 24)
ordersButton.TextSize = 14
ordersButton.AutoButtonColor = true
ordersButton.Visible = false
ordersButton.Parent = topBar
local ordersCorner = Instance.new("UICorner")
ordersCorner.CornerRadius = UDim.new(0, 10)
ordersCorner.Parent = ordersButton

local backButton = Instance.new("TextButton")
backButton.Name = "BackToCategoriesButton"
backButton.Position = UDim2.fromOffset(18, 62)
backButton.Size = UDim2.fromOffset(120, 36)
backButton.ZIndex = 12
backButton.BackgroundColor3 = Color3.fromRGB(242, 224, 218)
backButton.BorderSizePixel = 0
backButton.Font = Enum.Font.GothamBold
backButton.Text = ""
backButton.TextColor3 = PLUM
backButton.TextSize = 14
backButton.TextXAlignment = Enum.TextXAlignment.Left
backButton.Visible = false
backButton.Parent = inner

local function styleBackButton(button)
	button.Text = utf8.char(8592) .. " Back"
	button.TextXAlignment = Enum.TextXAlignment.Center
	button:SetAttribute("CatalogBackButton", true)
end

styleBackButton(backButton)

local function setBackButtonDestination(destinationPageName)
	local instanceName = string.gsub(destinationPageName, "[^%w]", "")
	backButton.Name = "BackTo" .. instanceName .. "Button"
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
	list.CanvasPosition = Vector2.zero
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
local deliveryOrders = {}
local renderOrdersPage
local orderAccepted
local currentPageName = "Categories"
local loadBookCartRemote = ReplicatedStorage:WaitForChild("LoadBookProductCart")
-- Price replication must never delay binding the computer's Use prompt.
local function pricesReady()
	if bookPrices then return true end
	local encoded = loadBookCartRemote:GetAttribute("CatalogPrices")
	if not encoded then
		showCartFeedback("Book prices are still loading. Please try again.", true)
		return false
	end
	bookPrices = game:GetService("HttpService"):JSONDecode(encoded)
	return true
end
local updateBookCartEvent = ReplicatedStorage:WaitForChild("UpdateBookProductCart")
local bookCartLoaded = false
local bookCartLoading = false
local bookCartLoadSignal = Instance.new("BindableEvent")

local function findBookProduct(productName)
	for _, category in ipairs(categories) do
		for _, product in ipairs(category.Products) do
			if product.Name == productName then
				return product, category
			end
			for _, additionalProduct in ipairs(product.AdditionalProducts or {}) do
				if additionalProduct.Name == productName then
					return additionalProduct, category
				end
			end
		end
	end
	return nil
end

local function ensureBookCartLoaded()
	if bookCartLoaded then
		return true
	end
	if bookCartLoading then
		bookCartLoadSignal.Event:Wait()
		return bookCartLoaded
	end
	bookCartLoading = true
	local callOk, loaded, savedCart = pcall(function()
		return loadBookCartRemote:InvokeServer()
	end)
	if callOk and loaded and type(savedCart) == "table" then
		table.clear(cartItems)
		for _, entry in ipairs(savedCart) do
			if type(entry) == "table" and type(entry.Name) == "string" then
				local item, category = findBookProduct(entry.Name)
				local quantity = tonumber(entry.Quantity)
				if item and category and quantity and quantity % BOOK_PACK_QUANTITY == 0
					and quantity >= BOOK_PACK_QUANTITY and quantity <= MAX_BOOK_ORDER_QUANTITY then
					cartItems[item.Name] = {
						Item = item,
						Category = category,
						Quantity = quantity,
					}
				end
			end
		end
		bookCartLoaded = true
		if currentPageName == "Cart" and showCartPage then
			showCartPage()
		end
	else
		warn("Could not load saved book cart:", if callOk then savedCart else loaded)
	end
	bookCartLoading = false
	bookCartLoadSignal:Fire()
	return bookCartLoaded
end

local function saveBookCart()
	if not bookCartLoaded then
		return
	end
	local snapshot = {}
	for _, entry in pairs(cartItems) do
		table.insert(snapshot, {
			Name = entry.Item.Name,
			Quantity = entry.Quantity,
		})
	end
	updateBookCartEvent:FireServer(snapshot)
end

task.spawn(ensureBookCartLoaded)

local deliveryHistoryEvent = ReplicatedStorage:WaitForChild("BookDeliveryHistory")
deliveryHistoryEvent.OnClientEvent:Connect(function(action, history)
	if action == "History" and type(history) == "table" then
		deliveryOrders = history
		if currentPageName == "Orders" then
			renderOrdersPage()
		end
	elseif action == "DeliverySigned" then
		showCartFeedback("Books delivered to your plot!")
		if player:GetAttribute("CleaningTutorialStage") == "ComputerReached" then
			for _, item in ipairs(history) do
				if item.Name == "Morning Sun Newspaper" then
					setTutorialStageEvent:FireServer("BooksDelivered")
					player:SetAttribute("TutorialComputerCatalog", false)
					break
				end
			end
		end
	end
end)
deliveryHistoryEvent:FireServer()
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
	styleBackButton(backOrderButton)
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
		if not ensureBookCartLoaded() then
			subtitle.Text = "Your saved cart could not be loaded. Try again."
			return
		end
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
		saveBookCart()
		bookProductUISoundEvent:Fire("AddToCart")
		showCartFeedback("Added to cart: " .. item.Name)
		subtitle.Text = item.Name .. " added to cart."
		orderPanel.Visible = false
	end)
	updateOrderLabels()
end
local showCategories
local showHomeScreen
local backAction
local function updateBackButton()
	local enabled = backAction ~= nil and player:GetAttribute("TutorialComputerCatalog") ~= true
	backButton.Visible = enabled
	backButton.Active = enabled
	backButton.Interactable = enabled
	backButton.Selectable = enabled
	backButton.AutoButtonColor = enabled
end

local function setNavigation(destination, action)
	backAction = action
	if destination then setBackButtonDestination(destination) end
	local top = if action then 102 else 68
	list.Position = UDim2.fromOffset(18, top)
	list.Size = UDim2.new(1, -36, 1, -top - 18)
	updateBackButton()
end

player:GetAttributeChangedSignal("TutorialComputerCatalog"):Connect(updateBackButton)
local unlockedCategories = {}
local purchaseRemote = ReplicatedStorage:WaitForChild("BookCategoryPurchase")

local function refreshUnlockStatuses()
	if player:GetAttribute("BookCategoryUnlock_Periodicals") then
		unlockedCategories.Periodicals = true
	end
	local ok, statuses = pcall(function()
		return purchaseRemote:InvokeServer("Status")
	end)
	if not ok or type(statuses) ~= "table" then
		return false
	end
	for categoryName, isUnlocked in pairs(statuses) do
		-- A status request started before Free Unlock can finish after it.
		if categoryName ~= "Periodicals" or isUnlocked then
			unlockedCategories[categoryName] = isUnlocked == true
		end
	end
	return true
end

formatYen = function(amount)
	local formatted = tostring(math.floor(amount))
	while true do
		local updated, replacements = formatted:gsub("^(%d+)(%d%d%d)", "%1,%2")
		if replacements == 0 then
			break
		end
		formatted = updated
	end
	return YEN_SYMBOL .. formatted
end

local function addPriceColumns(parent, prices, top, color)
	local function column(x, title, amount)
		local label = Instance.new("TextLabel")
		label.Name = title:gsub(" ", "")
		label.Position = UDim2.new(x, 5, top.Scale, top.Offset)
		label.Size = UDim2.new(0.5, -10, 0, 38)
		label.BackgroundTransparency = 1
		label.Font = Enum.Font.GothamMedium
		label.Text = title .. "\n" .. formatYen(amount)
		label.TextColor3 = color
		label.TextScaled = true
		local limit = Instance.new("UITextSizeConstraint")
		limit.MaxTextSize = 13
		limit.Parent = label
		label.Parent = parent
	end
	column(0, "Sell Price", prices.Selling)
	column(0.5, "Rent Price", prices.Rental)
end

local function showMagazinePreview(parent, item)
	local preview = ReplicatedStorage:FindFirstChild(item.PreviewName)
	if preview then preview:Clone().Parent = parent end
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
	listLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	subtitle.Text = item.DisplayName or item.Name
	setNavigation("Products", function()
		showProductDetails(returnProduct, category)
	end)

	local prices = bookPrices[item.Name]
	local packQuantity = getBookPackQuantity(item)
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
	if not item.ImageAssetId and item.PreviewName then
		showMagazinePreview(thumbnail, item)
	elseif not item.ImageAssetId then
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
	priceLabel.Position = UDim2.new(0, 8, 0, 4)
	priceLabel.Size = UDim2.new(1, -16, 0, 46)
	priceLabel.BackgroundTransparency = 1
	priceLabel.Font = Enum.Font.GothamBold
	priceLabel.Text = "Box (" .. tostring(packQuantity) .. " pcs): " .. formatYen(prices.BoxCost)
	priceLabel.TextColor3 = INK
	priceLabel.TextSize = 13
	priceLabel.TextWrapped = true
	priceLabel.Parent = controls
	addPriceColumns(controls, prices, UDim.new(0, 48), GREEN)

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

	local actionButtons = Instance.new("Frame")
	actionButtons.Name = "BookDetailsActions"
	actionButtons.LayoutOrder = 3
	actionButtons.Size = UDim2.new(0.92, 0, 0, 46)
	actionButtons.BackgroundTransparency = 1
	actionButtons.Parent = detailPage

	-- Let the row size both buttons together and keep a 10px gap.
	local actionButtonSize = UDim2.new(0.5, -5, 1, 0)
	local addButton = Instance.new("TextButton")
	addButton.Name = "AddBookToCartButton"
	addButton:SetAttribute("TutorialAllowedButton", player:GetAttribute("TutorialComputerCatalog") == true
		and item.Name == "Morning Sun Newspaper")
	addButton:SetAttribute("IgnoreResolutionScale", true)
	addButton.Size = actionButtonSize
	addButton.BackgroundColor3 = Color3.fromRGB(255, 215, 67)
	addButton.BorderSizePixel = 0
	addButton.Font = Enum.Font.GothamBold
	addButton.Text = "🛒  Add to Cart"
	addButton.TextColor3 = Color3.fromRGB(62, 43, 24)
	addButton.TextSize = 16
	addButton.Parent = actionButtons
	local addCorner = Instance.new("UICorner")
	addCorner.CornerRadius = UDim.new(0, 9)
	addCorner.Parent = addButton

	local orderButton = Instance.new("TextButton")
	orderButton.Name = "OrderBookNowButton"
	orderButton:SetAttribute("IgnoreResolutionScale", true)
	orderButton.Position = UDim2.new(0.5, 5, 0, 0)
	orderButton.Size = actionButtonSize
	orderButton.BackgroundColor3 = GREEN
	orderButton.BorderSizePixel = 0
	orderButton.Font = Enum.Font.GothamBold
	orderButton.Text = "Order"
	orderButton.TextColor3 = Color3.new(1, 1, 1)
	orderButton.TextSize = 16
	orderButton.Parent = actionButtons
	local orderCorner = Instance.new("UICorner")
	orderCorner.CornerRadius = UDim.new(0, 9)
	orderCorner.Parent = orderButton
	orderButton.Activated:Connect(function()
		local remote = ReplicatedStorage:FindFirstChild("OrderBookProduct")
		if not remote or not remote:IsA("RemoteFunction") then
			subtitle.Text = "Ordering is unavailable right now."
			return
		end

		orderButton.Active = false
		orderButton.Interactable = false
		orderButton.AutoButtonColor = false
		orderButton.Text = "Ordering..."
		local ok, success, message = pcall(function()
			return remote:InvokeServer(item.Name, quantity)
		end)
		orderButton.Active = true
		orderButton.Interactable = true
		orderButton.AutoButtonColor = true
		orderButton.Text = "Order"

		if not ok or not success then
			local failureMessage = tostring(if ok then message or "Order failed." else "Order failed. Try again.")
			if currentPageName == "Product Details" then
				subtitle.Text = failureMessage
			end
			showOrderWarning(failureMessage)
			return
		end

		orderAccepted()
	end)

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
			local lineTotal = getBookOrderTotal(entry.Item, entry.Quantity)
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
		if not ensureBookCartLoaded() then
			subtitle.Text = "Your saved cart could not be loaded. Try again."
			return
		end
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
		saveBookCart()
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
local latestCatalogReturnAction
local latestCatalogReturnPageName = "Categories"

local function rememberLatestCatalogPage()
	if currentPageName == "Home" or currentPageName == "Categories" or currentPageName == "Book Types"
		or currentPageName == "Products" or currentPageName == "Product Details" then
		latestCatalogReturnAction = currentPageRenderAction
		latestCatalogReturnPageName = currentPageName
	end
	if not latestCatalogReturnAction then
		latestCatalogReturnAction = showCategories
	end
end

local function createDeliveryDetailsCard(parent, name, layoutOrder)
	local deliveryDetails = Instance.new("Frame")
	deliveryDetails.Name = name
	deliveryDetails.LayoutOrder = layoutOrder
	deliveryDetails.Size = UDim2.new(1, -4, 0, 0)
	deliveryDetails.AutomaticSize = Enum.AutomaticSize.Y
	deliveryDetails.BackgroundColor3 = CREAM
	deliveryDetails.BorderSizePixel = 0
	deliveryDetails.Parent = parent
	local deliveryCorner = Instance.new("UICorner")
	deliveryCorner.CornerRadius = UDim.new(0, 8)
	deliveryCorner.Parent = deliveryDetails
	local deliveryPadding = Instance.new("UIPadding")
	deliveryPadding.PaddingTop = UDim.new(0, 9)
	deliveryPadding.PaddingBottom = UDim.new(0, 9)
	deliveryPadding.PaddingLeft = UDim.new(0, 10)
	deliveryPadding.PaddingRight = UDim.new(0, 10)
	deliveryPadding.Parent = deliveryDetails
	local deliveryLayout = Instance.new("UIListLayout")
	deliveryLayout.Padding = UDim.new(0, 4)
	deliveryLayout.SortOrder = Enum.SortOrder.LayoutOrder
	deliveryLayout.Parent = deliveryDetails

	local deliveryHeading = Instance.new("TextLabel")
	deliveryHeading.Name = name .. "Heading"
	deliveryHeading.LayoutOrder = 1
	deliveryHeading.Size = UDim2.new(1, 0, 0, 22)
	deliveryHeading.BackgroundTransparency = 1
	deliveryHeading.Font = Enum.Font.GothamBold
	deliveryHeading.Text = "Delivery Details"
	deliveryHeading.TextColor3 = PLUM
	deliveryHeading.TextSize = 15
	deliveryHeading.TextXAlignment = Enum.TextXAlignment.Left
	deliveryHeading.Parent = deliveryDetails

	local tableHeader = Instance.new("Frame")
	tableHeader.Name = name .. "TableHeader"
	tableHeader.LayoutOrder = 2
	tableHeader.Size = UDim2.new(1, 0, 0, 26)
	tableHeader.BackgroundColor3 = PLUM
	tableHeader.BorderSizePixel = 0
	tableHeader.Parent = deliveryDetails
	local tableHeaderCorner = Instance.new("UICorner")
	tableHeaderCorner.CornerRadius = UDim.new(0, 6)
	tableHeaderCorner.Parent = tableHeader
	local columns = {
		{Name = "Method", Position = 0, Width = 0.15},
		{Name = "Products", Position = 0.15, Width = 0.23},
		{Name = "Qty.", Position = 0.38, Width = 0.08},
		{Name = "Price", Position = 0.46, Width = 0.14},
		{Name = "Status", Position = 0.60, Width = 0.16},
		{Name = "TIME", Position = 0.76, Width = 0.24},
	}
	local function alignColumn(label, column)
		local inset = 0.005
		label.Position = UDim2.fromScale(column.Position + inset, 0)
		label.Size = UDim2.fromScale(column.Width - 2 * inset, 1)
		label.TextXAlignment = Enum.TextXAlignment.Left
		-- Let narrow columns fit below the computer UI's usual 12px text minimum.
		label:SetAttribute("IgnoreResolutionTextScale", true)
		label.TextScaled = true
		local textSize = Instance.new("UITextSizeConstraint")
		textSize.MinTextSize = 8
		textSize.MaxTextSize = 12
		textSize.Parent = label
	end
	for _, column in ipairs(columns) do
		local headerLabel = Instance.new("TextLabel")
		headerLabel.Name = column.Name .. "Header"
		alignColumn(headerLabel, column)
		headerLabel.BackgroundTransparency = 1
		headerLabel.Font = Enum.Font.GothamBold
		headerLabel.Text = column.Name
		headerLabel.TextColor3 = Color3.new(1, 1, 1)
		headerLabel.Parent = tableHeader
	end

	local deliveries = #deliveryOrders > 0 and deliveryOrders or {
		{
			Method = "Japanese bike",
			Products = "No orders yet",
			Quantity = "-",
			Price = 0,
			Status = "No delivery",
		},
	}

	local statusColors = {
		Preparing = Color3.fromRGB(190, 35, 45),
		["In Transit"] = Color3.fromRGB(30, 85, 185),
		["Needs to Sign"] = Color3.fromRGB(215, 170, 0),
		Delivered = Color3.fromRGB(20, 120, 60),
	}

	-- The server appends new orders and removes the oldest from the front.
	for index = 1, #deliveries do
		local delivery = deliveries[#deliveries - index + 1]
		local row = Instance.new("Frame")
		row.Name = name .. "Row" .. tostring(index)
		row.LayoutOrder = index + 2
		row.Size = UDim2.new(1, 0, 0, 66)
		row.BackgroundColor3 = PAPER
		row.BorderSizePixel = 0
		row.Parent = deliveryDetails
		local rowCorner = Instance.new("UICorner")
		rowCorner.CornerRadius = UDim.new(0, 5)
		rowCorner.Parent = row
		local rowStroke = Instance.new("UIStroke")
		rowStroke.Color = Color3.fromRGB(232, 208, 199)
		rowStroke.Transparency = 0.5
		rowStroke.Parent = row

		local timeText = "—"
		if delivery.DeliveredTime then
			timeText = "Delivered at " .. delivery.DeliveredTime
		elseif delivery.RemainingSeconds then
			timeText = "Paused"
		elseif delivery.EstimatedTime and delivery.Status ~= "Cancelled" and delivery.Status ~= "Delivered" then
			timeText = "Receive at " .. delivery.EstimatedTime
		end
		local values = {delivery.Method or "Japanese bike", delivery.Products, tostring(delivery.Quantity),
			formatYen(delivery.Price), delivery.Status, timeText}
		for i, column in ipairs(columns) do
			local cell = Instance.new("TextLabel")
			cell.Name = column.Name
			alignColumn(cell, column)
			cell.BackgroundTransparency = 1
			cell.Font = if column.Name == "Status" then Enum.Font.GothamBold else Enum.Font.Gotham
			cell.Text = tostring(values[i] or "")
			cell.TextColor3 = if column.Name == "Status" then (statusColors[delivery.Status] or PLUM) else INK
			cell.TextWrapped = true
			cell.TextTruncate = Enum.TextTruncate.AtEnd
			cell.Parent = row
		end
	end
end

local function renderCartPage()
	orderPanel.Visible = false
	title.Text = "Cart"
	currentPageName = "Cart"
	clearCategoryList()
	listLayout.HorizontalAlignment = Enum.HorizontalAlignment.Left
	setNavigation(cartReturnPageName, cartReturnAction or showCategories)
	subtitle.Text = "Your selected books"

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

	local function orderCartEntry(entry)
		if not ensureBookCartLoaded() then
			subtitle.Text = "Your saved cart could not be loaded. Try again."
			return false
		end
		local remote = ReplicatedStorage:FindFirstChild("OrderBookProduct")
		if not remote then
			subtitle.Text = "Ordering is unavailable right now."
			return false
		end
		local ok, success, message = pcall(function()
			return remote:InvokeServer({{Name = entry.Item.Name, Quantity = entry.Quantity}})
		end)
		if not ok or not success then
			local failureMessage = tostring(if ok then message or "Order failed." else "Order failed. Try again.")
			if currentPageName == "Cart" then
				subtitle.Text = failureMessage
			end
			showOrderWarning(failureMessage)
			return false
		end
		cartItems[entry.Item.Name] = nil
		saveBookCart()
		orderAccepted()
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
			if orderCartEntry(entry) and currentPageName == "Cart" then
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
			if not ensureBookCartLoaded() then
				subtitle.Text = "Your saved cart could not be loaded. Try again."
				return
			end
			cartItems[item.Name] = nil
			saveBookCart()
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

	if #entries >= 2 then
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
			if not ensureBookCartLoaded() then
				subtitle.Text = "Your saved cart could not be loaded. Try again."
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
				if currentPageName == "Cart" then
					renderCartPage()
					subtitle.Text = failureMessage
				end
				showOrderWarning(failureMessage)
				return
			end
			for _, entry in ipairs(entries) do
				cartItems[entry.Item.Name] = nil
			end
			saveBookCart()
			orderAccepted()
		end)
	end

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
	if not pricesReady() then return end
	if not ensureBookCartLoaded() then
		subtitle.Text = "Your saved cart could not be loaded. Try again."
		return
	end
	renderCartPage()
end

local ordersReturnPageName = "Categories"
local ordersReturnAction
renderOrdersPage = function()
	local scrollPosition = if currentPageName == "Orders" then list.CanvasPosition else Vector2.zero
	orderPanel.Visible = false
	title.Text = "Orders"
	currentPageName = "Orders"
	currentPageRenderAction = renderOrdersPage
	clearCategoryList()
	listLayout.HorizontalAlignment = Enum.HorizontalAlignment.Left
	setNavigation(ordersReturnPageName, ordersReturnAction or showCategories)
	subtitle.Text = "Delivery information for your book orders"
	createDeliveryDetailsCard(list, "OrdersDeliveryDetails", 1)
	list.CanvasPosition = scrollPosition
	applyTutorialInputLock()
end

player:GetAttributeChangedSignal("ClaimedPlot"):Connect(function()
	if currentPageName == "Cart" then
		renderCartPage()
	elseif currentPageName == "Orders" then
		renderOrdersPage()
	end
end)

cartButton.Activated:Connect(function()
	if currentPageName == "Cart" then return end
	rememberLatestCatalogPage()
	cartReturnAction = latestCatalogReturnAction
	cartReturnPageName = latestCatalogReturnPageName
	showCartPage()
end)

local function openDeliveryDetails()
	if currentPageName == "Orders" then return end
	rememberLatestCatalogPage()
	ordersReturnAction = latestCatalogReturnAction
	ordersReturnPageName = latestCatalogReturnPageName
	renderOrdersPage()
end
ordersButton.Activated:Connect(openDeliveryDetails)

orderAccepted = function()
	bookProductUISoundEvent:Fire("OrderAccepted")
	showCartFeedback("Your order is being prepared.")
	openDeliveryDetails()
end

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
		local rowWidth = button.AbsoluteSize.X / computerScreenScale.Scale
		local layoutScale = math.clamp(rowWidth / 500, 0.78, 1)
		local rightColumnWidth = math.min(
			190 * layoutScale,
			math.max(112 * layoutScale, rowWidth * 0.52)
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
			if category.Unlock.Free then
				tryUnlockCategory(category, "UnlockFree")
			else
				subtitle.Text = "Use an unlock button to access this category."
			end
		end
	end)
end

local function makeProductButton(product, index, pageTitle, category)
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
		if not button.Parent or currentPageName ~= "Book Types" then return end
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

local function makeHomeAppButton(name, iconText, titleText, descriptionText, order, activate)
	local button = Instance.new("TextButton")
	button.Name = name .. "HomeButton"
	button.LayoutOrder = order
	button.BackgroundColor3 = PAPER
	button.BorderSizePixel = 0
	button.AutoButtonColor = true
	button.Text = ""
	button.Parent = list

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 12)
	corner.Parent = button

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(226, 211, 194)
	stroke.Thickness = 1.25
	stroke.Parent = button

	local icon = Instance.new("TextLabel")
	icon.Name = "AppIcon"
	icon.AnchorPoint = Vector2.new(0.5, 0)
	icon.Position = UDim2.new(0.5, 0, 0, 10)
	icon.Size = UDim2.fromOffset(54, 54)
	icon.BackgroundColor3 = Color3.fromRGB(255, 235, 240)
	icon.BorderSizePixel = 0
	icon.Font = Enum.Font.Gotham
	icon.Text = iconText
	icon.TextColor3 = PLUM
	icon.TextSize = 34
	icon:SetAttribute("IgnoreResolutionTextScale", true)
	icon.Parent = button
	local iconCorner = Instance.new("UICorner")
	iconCorner.CornerRadius = UDim.new(1, 0)
	iconCorner.Parent = icon

	local label = Instance.new("TextLabel")
	label.Name = "AppTitle"
	label.Position = UDim2.new(0, 4, 0, 66)
	label.Size = UDim2.new(1, -8, 0, 24)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBold
	label.Text = titleText
	label.TextColor3 = INK
	label.TextSize = 14
	label.TextWrapped = true
	label.TextXAlignment = Enum.TextXAlignment.Center
	label:SetAttribute("IgnoreResolutionTextScale", true)
	label.Parent = button

	local description = Instance.new("TextLabel")
	description.Name = "AppDescription"
	description.Position = UDim2.new(0, 4, 0, 91)
	description.Size = UDim2.new(1, -8, 0, 20)
	description.BackgroundTransparency = 1
	description.Font = Enum.Font.Gotham
	description.Text = descriptionText
	description.TextColor3 = MUTED_INK
	description.TextSize = 10
	description.TextWrapped = true
	description.TextXAlignment = Enum.TextXAlignment.Center
	description.Parent = button

	button.Activated:Connect(activate)
	return button
end

local function showStaffPortrait(parent, person, color)
	local view = Instance.new("ViewportFrame")
	view.Name = "ProfilePicture"
	view.Size = UDim2.fromOffset(68, 68)
	view.Position = UDim2.fromOffset(10, 9)
	view.BackgroundColor3 = color:Lerp(PAPER, 0.8)
	view.BorderSizePixel = 0
	view.Ambient = Color3.fromRGB(185, 180, 183)
	view.LightColor = Color3.fromRGB(255, 242, 224)
	view.LightDirection = Vector3.new(1, -1, 1)
	Instance.new("UICorner", view).CornerRadius = UDim.new(0, 12)
	local camera = Instance.new("Camera")
	camera.FieldOfView = 27
	camera.CFrame = CFrame.lookAt(Vector3.new(-1.25, 4.15, -7.2), Vector3.new(0, 3.87, 0))
	camera.Parent = view
	view.CurrentCamera = camera
	local world = Instance.new("WorldModel")
	world.Parent = view
	local initials = Instance.new("TextLabel")
	initials.Size = UDim2.fromScale(1, 1)
	initials.BackgroundTransparency = 1
	initials.Font = Enum.Font.GothamBold
	initials.TextSize = 24
	initials.TextColor3 = color
	initials.Text = person.name:sub(1, 1) .. (person.name:match(" (%w)") or "")
	initials.Parent = view
	view.Parent = parent
	if not person.template then return end
	task.spawn(function()
		local folder = ReplicatedStorage:WaitForChild("BookstoreStaffTemplates", 10)
		local source = folder and folder:FindFirstChild(person.template)
		while folder and view.Parent and not source do
			source = folder:WaitForChild(person.template, 5)
		end
		if not source or not view.Parent then return end
		for _, name in ipairs({"HumanoidRootPart", "Head", "LeftHand", "RightHand", "LeftLowerArm", "RightLowerArm",
			"UpperTorso", "LeftUpperLeg", "RightUpperLeg", "LeftLowerLeg", "RightLowerLeg"}) do
			if not source:WaitForChild(name, 5) or not view.Parent then return end
		end
		local rig = source:Clone()
		rig.Head.Color, rig.LeftHand.Color, rig.RightHand.Color = person.skin, person.skin, person.skin
		if rig:GetAttribute("MarketplaceTop") then
			rig.LeftLowerArm.Color, rig.RightLowerArm.Color = person.skin, person.skin
		end
		if rig:GetAttribute("Shorts") then
			rig.LeftUpperLeg.Color, rig.RightUpperLeg.Color = person.skin, person.skin
			if not rig:GetAttribute("KneeSocks") then
				rig.LeftLowerLeg.Color, rig.RightLowerLeg.Color = person.skin, person.skin
			end
		end
		local head = rig.Head
		local focus = head.Position - Vector3.yAxis * head.Size.Y * 0.32
		local distance = math.max(head.Size.X * 2, head.Size.Y * 2.9) / (2 * math.tan(math.rad(camera.FieldOfView / 2)))
		local facing = rig.HumanoidRootPart.CFrame
		local direction = (facing.LookVector + facing.RightVector * 0.18 + Vector3.yAxis * 0.05).Unit
		camera.CFrame = CFrame.lookAt(focus + direction * distance, focus)
		initials:Destroy()
		rig.Parent = world
	end)
end

local function addShiftIcon(button, shift)
	local function shape(x, y, w, h, color, rotation)
		local part = Instance.new("Frame")
		part.AnchorPoint = Vector2.new(0.5, 0.5)
		part.Position = UDim2.new(0, -18 + x, 0.5, y)
		part.Size = UDim2.fromOffset(w, h)
		part.BackgroundColor3 = color
		part.BorderSizePixel = 0
		part.Rotation = rotation or 0
		part.ZIndex = button.ZIndex + 1
		Instance.new("UICorner", part).CornerRadius = UDim.new(1, 0)
		part.Parent = button
		return part
	end
	local mask
	if shift == "Night Shift" then
		shape(0, 0, 19, 19, Color3.fromRGB(157, 126, 226))
		mask = shape(5, -4, 17, 17, button.BackgroundColor3)
	else
		local morning = shift == "Morning"
		local gold = Color3.fromRGB(236, 148, 24)
		local center = if morning then 4 else 0
		shape(0, center, 12, 12, gold)
		for step = 0, (if morning then 4 else 7) do
			local angle = step * math.pi / 4
			shape(10 * math.cos(angle), center - 10 * math.sin(angle), 4, 2, gold, -45 * step)
		end
		if morning then
			mask = shape(0, 8, 24, 10, button.BackgroundColor3)
			shape(0, 4, 24, 2, gold).ZIndex = button.ZIndex + 3
			shape(0, 8, 14, 2, gold).ZIndex = button.ZIndex + 3
		end
	end
	if mask then
		mask.Name = "IconMask"
		mask.ZIndex = button.ZIndex + 2
	end
end

local function showStaffProfiles(hiring)
	local shiftOrder = {"Morning", "Mid-Shift", "Night Shift"}
	local shiftTimes = {
		Morning = "5 AM - 1 PM",
		["Mid-Shift"] = "1 PM - 9 PM",
		["Night Shift"] = "9 PM - 5 AM",
	}
	local function shiftLabel(shift)
		if not shiftTimes[shift] then return "Shift: Unassigned" end
		return "Shift: " .. shift .. " (" .. shiftTimes[shift] .. ")"
	end
	local remote = ReplicatedStorage:FindFirstChild("BookstoreStaffHiring")
	local status = Instance.new("TextLabel")
	status.Name = "StaffStatus"
	status.Size = UDim2.new(1, -12, 0, 36)
	status.BackgroundTransparency = 1
	status.Font = Enum.Font.GothamMedium
	status.TextColor3 = MUTED_INK
	status.TextSize = 13
	status.TextWrapped = true
	status.Text = "Loading profiles…"
	status.Parent = list
	if not remote then
		status.Text = "Staff service unavailable. Reopen this page to retry."
		return
	end
	local function request(action, name, shift)
		local ok, data, message = pcall(function()
			return remote:InvokeServer(action, name, shift)
		end)
		if not status.Parent then return nil end
		if not ok or not data then
			local reason = if ok then message else "Staff service unavailable. Please try again."
			if action == "List" then status.Text = reason else showCartFeedback(reason, true) end
			return nil
		end
		local count = 0
		for _, person in ipairs(data.candidates) do
			if not person.hired then count += 1 end
		end
		status.Text = if hiring then tostring(count) .. " available  •  " .. #data.staff .. " hired"
			elseif #data.staff == 0 then "No staff yet. Open Hire to find applicants."
			else "Employees: " .. #data.staff
		if data.temporary then status.Text ..= "  •  Studio session only" end
		if data.placementFailed then
			status.Text ..= "\nStaff placement failed. Reopen Staff to retry."
		elseif (data.waiting or 0) > 0 then
			status.Text ..= "\nWaiting for Roblox staff avatars."
		elseif (data.unplaced or 0) > 0 then
			status.Text ..= "\nClear floor space for " .. data.unplaced .. " staff and reopen Staff."
		end
		return data
	end
	local data = request("List", if hiring then "Hire" else "Staff")
	if not data then return end
	local pending = false
	local punchLabels = {}
	local function updatePunch(employee)
		local line = punchLabels[employee.name]
		if not line or not line.Parent then return end
		local punchedIn = employee.attendance == "Clocked in"
		line.Text = if punchedIn then "Status: Punched In" else "Status: Punched Out"
		line.TextColor3 = if punchedIn then GREEN else Color3.fromRGB(177, 43, 55)
	end
	local profiles = if hiring then data.candidates else data.staff
	local roleColors = {
		Cashier = Color3.fromRGB(20, 117, 65),
		Stocker = Color3.fromRGB(33, 90, 171),
		Assistant = Color3.fromRGB(121, 58, 167),
		Receiver = Color3.fromRGB(173, 73, 9),
	}
	for index, person in ipairs(profiles) do
		local card = Instance.new("Frame")
		card.Name = "StaffProfile" .. index
		card.LayoutOrder = index
		card.Size = UDim2.new(1, -12, 0, if hiring then 150 else 216)
		card.BackgroundColor3 = PAPER
		card.BorderSizePixel = 0
		Instance.new("UICorner", card).CornerRadius = UDim.new(0, 10)
		Instance.new("UIStroke", card).Color = Color3.fromRGB(226, 211, 194)
		if person.template then
			showStaffPortrait(card, person, roleColors[person.role] or PLUM)
		else
			status.Text = "Update the StaffHiring server script to enable portraits."
		end
		local function label(key, text, top, height, width, size, color, bold)
			local line = Instance.new("TextLabel")
			line.Name = key
			local offset = if person.template and top < 80 then 76 else 0
			line.Position = UDim2.fromOffset(12 + offset, top)
			line.Size = UDim2.new(1, -width - offset, 0, height)
			line.BackgroundTransparency = 1
			line.Text = text
			line.TextColor3 = color
			line.TextXAlignment = Enum.TextXAlignment.Left
			line.Font = if bold then Enum.Font.GothamBold else Enum.Font.Gotham
			line.TextScaled = true
			line.TextWrapped = true
			Instance.new("UITextSizeConstraint", line).MaxTextSize = size
			line.Parent = card
		end
		local inset = if hiring then 108 else 144
		label("FullName", person.name, 8, 25, inset, 17, INK, true)
		label("Role", person.role, 34, 21, inset, 14, roleColors[person.role] or PLUM, true)
		if person.age and person.gender then
			label("AgeGender", "Age " .. person.age .. "  •  " .. person.gender, 56, 20, inset, 13, MUTED_INK, false)
		end
		label("Background", person.background, if hiring then 80 else 92, 33, if hiring then 24 else inset, 13, MUTED_INK, false)
		label("Rates", "Hourly: " .. formatYen(person.rate), if hiring then 114 else 126, 28, if hiring then 24 else inset, 14, GREEN, true)
		if hiring then
			local button = Instance.new("TextButton")
			button.Name = "HireButton"
			button.Position = UDim2.new(1, -92, 0, 25)
			button.Size = UDim2.fromOffset(80, 36)
			button.Font = Enum.Font.GothamBold
			button.TextSize = 14
			button.TextColor3 = Color3.new(1, 1, 1)
			Instance.new("UICorner", button).CornerRadius = UDim.new(0, 8)
			local function updateButton()
				button.Text = if person.hired then "Hired" else "Hire"
				button.Interactable = not person.hired
				button.BackgroundColor3 = if person.hired then MUTED_INK else GREEN
			end
			updateButton()
			button.Activated:Connect(function()
				if pending or person.hired then return end
				pending = true
				button.Text = "Hiring…"
				local result = request("Hire", person.name)
				pending = false
				if not status.Parent then return end
				if result then
					person.hired = true
					showCartFeedback("Hired " .. person.name .. " as " .. person.role .. ".")
				end
				updateButton()
			end)
			button.Parent = card
		else
			local function actionButton(key, text, color, x, y)
				local button = Instance.new("TextButton")
				button.Name = key
				button.Text = text
				button.Font = Enum.Font.GothamBold
				button.TextSize = 14
				button.TextColor3 = Color3.new(1, 1, 1)
				button.BackgroundColor3 = color
				button.Position = UDim2.new(1, x, 0, y)
				button.Size = UDim2.fromOffset(80, 36)
				Instance.new("UICorner", button).CornerRadius = UDim.new(0, 8)
				button.Parent = card
				return button
			end
			local red = Color3.fromRGB(177, 43, 55)
			local blue = Color3.fromRGB(35, 100, 184)
			local assignShift = actionButton("AssignShift", "Assign Shift", blue, -124, 68)
			assignShift.Size = UDim2.fromOffset(112, 36)
			label("Shift", shiftLabel(person.shift), 155, 22, 24, 13, INK, false)
			label("PunchStatus", "", 180, 22, 24, 13, GREEN, true)
			punchLabels[person.name] = card.PunchStatus
			updatePunch(person)
			local fire = actionButton("FireButton", "Fire", red, -124, 112)
			fire.Size = assignShift.Size
			for _, button in ipairs({assignShift, fire}) do
				button.TextScaled = true
				Instance.new("UITextSizeConstraint", button).MaxTextSize = 14
			end
			local cancel = actionButton("Cancel", "Cancel", MUTED_INK, -180, 205)
			local confirm = actionButton("Confirm", "Confirm", red, -92, 205)
			label("ActionPrompt", "Fire " .. person.name .. "?", 180, 24, 24, 14, red, true)
			local function confirming(active)
				card.Size = UDim2.new(1, -12, 0, if active then 252 else 216)
				fire.Visible = not active
				assignShift.Visible = not active
				card.PunchStatus.Visible = not active
				card.ActionPrompt.Visible = active
				cancel.Visible = active
				confirm.Visible = active
				confirm.Text = "Confirm"
			end
			confirming(false)
			assignShift.Activated:Connect(function()
				if pending or confirm.Visible or card:FindFirstChild("ShiftPicker") then return end
				local panel = Instance.new("Frame")
				panel.Name = "ShiftPicker"
				panel.Size = UDim2.fromScale(1, 1)
				panel.BackgroundColor3 = PAPER
				panel.BorderSizePixel = 0
				panel.Active = true
				panel.ZIndex = 5
				Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 10)
				local border = Instance.new("UIStroke")
				border.Color = PINK
				border.Thickness = 2
				border.Parent = panel
				panel.Parent = card
				local title = card.FullName:Clone()
				title.Position = UDim2.fromOffset(12, 6)
				title.Size = UDim2.new(1, -24, 0, 24)
				title.Text = "Assign Shift  /  " .. person.name
				title.ZIndex = 6
				title.Parent = panel
				local function pickerButton(key, text, color, x, y)
					local button = actionButton(key, text, color, x, y)
					button.ZIndex = 6
					button.Parent = panel
					return button
				end
				local selected = person.shift
				local options = {}
				local save = pickerButton("Assign", "Assign", blue, -92, 170)
				local close = pickerButton("Cancel", "Cancel", MUTED_INK, -180, 170)
				local function selectShift(value)
					selected = value
					save.Interactable = selected ~= nil
					save.BackgroundTransparency = if selected then 0 else 0.45
					for key, button in pairs(options) do
						button.BackgroundColor3 = if key == selected then blue else Color3.fromRGB(229, 237, 249)
						local mask = button:FindFirstChild("IconMask")
						if mask then mask.BackgroundColor3 = button.BackgroundColor3 end
						button.TextColor3 = if key == selected then Color3.new(1, 1, 1) else INK
					end
				end
				for index, key in ipairs(shiftOrder) do
					local option = pickerButton(key, key .. "     " .. shiftTimes[key], blue, 0, 0)
					option.Position = UDim2.fromOffset(12, 36 + (index - 1) * 44)
					option.Size = UDim2.new(1, -24, 0, 36)
					local padding = Instance.new("UIPadding")
					padding.PaddingLeft = UDim.new(0, 40)
					padding.PaddingRight = UDim.new(0, 8)
					padding.Parent = option
					option.TextScaled = true
					Instance.new("UITextSizeConstraint", option).MaxTextSize = 14
					addShiftIcon(option, key)
					options[key] = option
					option.Activated:Connect(function()
						if not pending then selectShift(key) end
					end)
				end
				selectShift(selected)
				close.Activated:Connect(function()
					if not pending then panel:Destroy() end
				end)
				save.Activated:Connect(function()
					if pending or not selected then return end
					pending = true
					save.Text = "Saving..."
					local result = request("AssignShift", person.name, selected)
					pending = false
					if not panel.Parent then return end
					save.Text = "Assign"
					if not result then return end
					for _, employee in ipairs(result.staff) do
						if employee.name == person.name then
							updatePunch(employee)
							person.shift = employee.shift
							card.Shift.Text = shiftLabel(person.shift)
							break
						end
					end
					panel:Destroy()
					showCartFeedback(person.name .. " assigned to " .. selected .. ".")
				end)
			end)
			fire.Activated:Connect(function()
				if not pending then confirming(true) end
			end)
			cancel.Activated:Connect(function()
				if not pending then confirming(false) end
			end)
			confirm.Activated:Connect(function()
				if pending or not confirm.Visible then return end
				pending = true
				confirm.Text = "Saving..."
				local result = request("Fire", person.name)
				pending = false
				if not status.Parent then return end
				if result then
					card:Destroy()
					showCartFeedback(person.name .. " has been fired.")
					return
				end
				confirming(false)
			end)
		end
		card.Parent = list
	end
	if not hiring and next(punchLabels) then
		task.spawn(function()
			while status.Parent do
				task.wait(1)
				if not status.Parent then break end
				if pending then continue end
				local ok, staff = pcall(function() return remote:InvokeServer("Payroll") end)
				if ok and staff and not pending and status.Parent then
					for _, employee in ipairs(staff) do updatePunch(employee) end
				end
			end
		end)
	end
end

local function showPayroll()
	local red = Color3.fromRGB(177, 43, 55)
	local columns = {"Name", "Role", "Hours Worked", "Overall Salary", "Status", "Payment"}
	local widths = {0.19, 0.15, 0.14, 0.17, 0.16, 0.19}
	local rows = {}
	local pending = false
	local paymentVersion = 0
	local function makeRow(index)
		local frame = Instance.new("Frame")
		frame.Name = if index == 0 then "PayrollHeader" else "PayrollRow" .. index
		frame.LayoutOrder = index
		frame.Size = UDim2.new(1, -12, 0, if index == 0 then 46 else 62)
		frame.BackgroundColor3 = if index == 0 then PLUM else PAPER
		frame.BorderSizePixel = 0
		Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 9)
		local row = {frame = frame}
		local left = 0
		for column, heading in ipairs(columns) do
			local cell = Instance.new(if index > 0 and column == 6 then "TextButton" else "TextLabel")
			cell.Name = heading
			cell.Position = UDim2.new(left, 4, 0, 5)
			cell.Size = UDim2.new(widths[column], -8, 1, -10)
			cell.BackgroundTransparency = 1
			cell.Font = if index == 0 or column >= 5 then Enum.Font.GothamBold else Enum.Font.GothamMedium
			cell.Text = heading
			cell.TextColor3 = if index == 0 then Color3.new(1, 1, 1) else INK
			cell.TextScaled = true
			cell.TextWrapped = true
			Instance.new("UITextSizeConstraint", cell).MaxTextSize = 14
			cell.Parent = frame
			row[column] = cell
			left += widths[column]
		end
		frame.Parent = list
		return row
	end
	local header = makeRow(0).frame
	local function request(action, name)
		local ok, result, reason = pcall(function()
			local remote = ReplicatedStorage:WaitForChild("BookstoreStaffHiring", 5)
			if not remote or not header.Parent then return nil, "Payroll unavailable." end
			return remote:InvokeServer(action, name)
		end)
		if not header.Parent then return nil end
		if not ok or not result then
			local message = if ok then reason else "Payroll unavailable. Please try again."
			if action == "Payroll" then subtitle.Text = message else showCartFeedback(message, true) end
			return nil
		end
		return result
	end
	local function setPayment(row, due)
		local button = row[6]
		button.Interactable = due > 0
		button.BackgroundTransparency = if due > 0 then 0 else 1
		button.TextColor3 = if due > 0 then Color3.new(1, 1, 1) else GREEN
		button.Text = if due > 0 then "PAY\n" .. formatYen(due) else "PAID"
	end
	local function updateWages(row, entry)
		row.due = entry.due
		row[3].Text = string.format("%dh %02dm", math.floor(entry.minutes / 60), entry.minutes % 60)
		row[4].Text = formatYen(entry.due)
		if not row.confirming then setPayment(row, entry.due) end
	end
	local function addEmployee(index)
		local row = makeRow(index)
		local button = row[6]
		button.BackgroundColor3 = red
		Instance.new("UICorner", button).CornerRadius = UDim.new(0, 8)
		local cancel = button:Clone()
		cancel.Name = "CancelPayment"
		cancel.Position = row[4].Position
		cancel.Size = row[4].Size
		cancel.BackgroundColor3 = MUTED_INK
		cancel.BackgroundTransparency = 0
		cancel.TextColor3 = Color3.new(1, 1, 1)
		cancel.Text = "Cancel"
		cancel.Visible = false
		cancel.Parent = row.frame
		local function reset()
			row.confirming = false
			row[4].Visible = true
			cancel.Visible = false
			pending = false
		end
		cancel.Activated:Connect(function()
			if pending or not cancel.Visible then return end
			setPayment(row, row.due)
			reset()
		end)
		button.Activated:Connect(function()
			if pending then return end
			paymentVersion += 1
			if cancel.Visible then
				pending = true
				cancel.Visible = false
				button.Text = "Paying..."
				local result = request("Pay", row.employee)
				if not header.Parent then return end
				if result then
					updateWages(row, result.payroll)
					showCartFeedback("Paid " .. row.employee .. " " .. formatYen(result.amount) .. ".")
				end
				setPayment(row, row.due)
				reset()
				return
			end
			if row.due <= 0 then return end
			pending = true
			local quote = request("Quote", row.employee)
			if not quote then pending = false return end
			updateWages(row, quote)
			row[4].Visible = false
			cancel.Visible = true
			row.confirming = true
			pending = false
			button.Text = "Confirm\n" .. formatYen(quote.due)
		end)
		rows[index] = row
		return row
	end
	subtitle.Text = "Loading payroll..."
	task.spawn(function()
		while header.Parent do
			if not pending then
				local version = paymentVersion
				local staff = request("Payroll")
				if staff and version == paymentVersion and not pending then
					subtitle.Text = if #staff == 0 then "No staff yet. Open Hire to find applicants." else "Review wages"
					for index, employee in ipairs(staff) do
						if rows[index] and rows[index].employee ~= employee.name then
							rows[index].frame:Destroy()
							rows[index] = nil
						end
						local row = rows[index] or addEmployee(index)
						row.employee = employee.name
						row[1].Text = employee.name
						row[2].Text = employee.role
						local punchedIn = employee.attendance == "Clocked in"
						row[5].Text = if punchedIn then "Punched In" else "Punched Out"
						row[5].TextColor3 = if punchedIn then GREEN else red
						updateWages(row, employee)
					end
					for index = #rows, #staff + 1, -1 do
						rows[index].frame:Destroy()
						rows[index] = nil
					end
				end
			end
			task.wait(1)
		end
	end)
end

local showPlotPage
local function showHRPage()
	orderPanel.Visible = false
	title.Text = "HR"
	currentPageName = "HR"
	currentPageRenderAction = showHRPage
	cartButton.Visible = false
	ordersButton.Visible = false
	clearCategoryList()
	listLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	setNavigation("Plot", showPlotPage)
	subtitle.Text = "Staff management"

	local function addSection(name, icon, description, order)
		local function openSection()
			clearCategoryList()
			title.Text = name
			currentPageName = name
			currentPageRenderAction = openSection
			setNavigation("HR", showHRPage)
			subtitle.Text = description
			if name == "Payroll" then
				showPayroll()
			else
				showStaffProfiles(name == "Hire")
			end
			applyTutorialInputLock()
		end
		local button = makeHomeAppButton(name, icon, name, description, order, openSection)
		button.Size = UDim2.new(1, -12, 0, 68)
		button.AppIcon.AnchorPoint = Vector2.new(0, 0.5)
		button.AppIcon.Position = UDim2.new(0, 12, 0.5, 0)
		button.AppIcon.Size = UDim2.fromOffset(46, 46)
		button.AppIcon.TextSize = 28
		button.AppTitle.Position = UDim2.fromOffset(72, 11)
		button.AppTitle.Size = UDim2.new(1, -84, 0, 24)
		button.AppTitle.TextXAlignment = Enum.TextXAlignment.Left
		button.AppDescription.Position = UDim2.fromOffset(72, 35)
		button.AppDescription.Size = UDim2.new(1, -84, 0, 20)
		button.AppDescription.TextSize = 12
		button.AppDescription.TextXAlignment = Enum.TextXAlignment.Left
	end
	addSection("Hire", "📋", "Find new staff", 1)
	addSection("Staff", "👥", "Manage employees", 2)
	addSection("Payroll", "💴", "Review wages", 3)
	applyTutorialInputLock()
end

local refreshPlotSpaceButtons
local function showExpandPlotPage()
	orderPanel.Visible = false
	title.Text = "Expand Plot"
	currentPageName = "Expand Plot"
	currentPageRenderAction = showExpandPlotPage
	cartButton.Visible = false
	ordersButton.Visible = false
	clearCategoryList()
	listLayout.HorizontalAlignment = Enum.HorizontalAlignment.Left
	setNavigation("Plot", showPlotPage)
	subtitle.Text = "Manage your bookstore spaces"

	local existingConfirmation = inner:FindFirstChild("PlotSpacePurchaseConfirmation")
	if existingConfirmation then
		existingConfirmation:Destroy()
	end
	local confirmationOverlay = Instance.new("Frame")
	confirmationOverlay.Name = "PlotSpacePurchaseConfirmation"
	confirmationOverlay.Size = UDim2.fromScale(1, 1)
	confirmationOverlay.BackgroundColor3 = Color3.fromRGB(32, 24, 29)
	confirmationOverlay.BackgroundTransparency = 0.35
	confirmationOverlay.BorderSizePixel = 0
	confirmationOverlay.Active = true
	confirmationOverlay.Visible = false
	confirmationOverlay.ZIndex = 30
	confirmationOverlay.Parent = inner

	local confirmationPanel = Instance.new("Frame")
	confirmationPanel.Name = "ConfirmationPanel"
	confirmationPanel.AnchorPoint = Vector2.new(0.5, 0.5)
	confirmationPanel.Position = UDim2.fromScale(0.5, 0.5)
	confirmationPanel.Size = UDim2.new(0.86, 0, 0, 178)
	confirmationPanel.BackgroundColor3 = PAPER
	confirmationPanel.BorderSizePixel = 0
	confirmationPanel.ZIndex = 31
	confirmationPanel.Parent = confirmationOverlay
	local confirmationSize = Instance.new("UISizeConstraint")
	confirmationSize.MinSize = Vector2.new(260, 178)
	confirmationSize.MaxSize = Vector2.new(400, 178)
	confirmationSize.Parent = confirmationPanel
	local confirmationCorner = Instance.new("UICorner")
	confirmationCorner.CornerRadius = UDim.new(0, 12)
	confirmationCorner.Parent = confirmationPanel
	local confirmationStroke = Instance.new("UIStroke")
	confirmationStroke.Color = Color3.fromRGB(226, 211, 194)
	confirmationStroke.Thickness = 1.5
	confirmationStroke.Parent = confirmationPanel

	local confirmationMessage = Instance.new("TextLabel")
	confirmationMessage.Name = "ConfirmationMessage"
	confirmationMessage.Position = UDim2.fromOffset(18, 18)
	confirmationMessage.Size = UDim2.new(1, -36, 0, 82)
	confirmationMessage.BackgroundTransparency = 1
	confirmationMessage.Font = Enum.Font.GothamBold
	confirmationMessage.TextColor3 = INK
	confirmationMessage.TextSize = 18
	confirmationMessage.TextWrapped = true
	confirmationMessage.ZIndex = 32
	confirmationMessage.Parent = confirmationPanel

	local cancelPurchaseButton = Instance.new("TextButton")
	cancelPurchaseButton.Name = "CancelPurchaseButton"
	cancelPurchaseButton.Position = UDim2.new(0, 16, 1, -58)
	cancelPurchaseButton.Size = UDim2.new(0.5, -24, 0, 40)
	cancelPurchaseButton.BackgroundColor3 = Color3.fromRGB(226, 220, 213)
	cancelPurchaseButton.BorderSizePixel = 0
	cancelPurchaseButton.Font = Enum.Font.GothamBold
	cancelPurchaseButton.Text = "Cancel"
	cancelPurchaseButton.TextColor3 = INK
	cancelPurchaseButton.TextSize = 15
	cancelPurchaseButton.ZIndex = 32
	cancelPurchaseButton.Parent = confirmationPanel
	local cancelPurchaseCorner = Instance.new("UICorner")
	cancelPurchaseCorner.CornerRadius = UDim.new(0, 8)
	cancelPurchaseCorner.Parent = cancelPurchaseButton

	local confirmPurchaseButton = Instance.new("TextButton")
	confirmPurchaseButton.Name = "ConfirmPurchaseButton"
	confirmPurchaseButton.Position = UDim2.new(0.5, 8, 1, -58)
	confirmPurchaseButton.Size = UDim2.new(0.5, -24, 0, 40)
	confirmPurchaseButton.BackgroundColor3 = PLUM
	confirmPurchaseButton.BorderSizePixel = 0
	confirmPurchaseButton.Font = Enum.Font.GothamBold
	confirmPurchaseButton.Text = "Confirm Purchase"
	confirmPurchaseButton.TextColor3 = Color3.new(1, 1, 1)
	confirmPurchaseButton.TextSize = 14
	confirmPurchaseButton.ZIndex = 32
	confirmPurchaseButton.Parent = confirmationPanel
	local confirmPurchaseCorner = Instance.new("UICorner")
	confirmPurchaseCorner.CornerRadius = UDim.new(0, 8)
	confirmPurchaseCorner.Parent = confirmPurchaseButton

	local spaceButtons = {}
	local spaceButtonLabels = {}
	local spaceButtonIcons = {}
	local spaceButtonMaps = {}
	local claimPrices = {[2] = 25000, [3] = 45000, [4] = 65000}
	local selectedSpaceNumber
	for index, spaceNumber in ipairs({2, 3, 4}) do
		local button = Instance.new("TextButton")
		button.Name = "ClaimSpace" .. spaceNumber .. "Button"
		button.LayoutOrder = index
		button.Size = UDim2.new(1, -8, 0, 62)
		button.BackgroundColor3 = PAPER
		button.BorderSizePixel = 0
		button.Text = ""
		button.Parent = list
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 10)
		corner.Parent = button
		local stroke = Instance.new("UIStroke")
		stroke.Color = Color3.fromRGB(226, 211, 194)
		stroke.Thickness = 1.25
		stroke.Parent = button

		local label = Instance.new("TextLabel")
		label.Name = "ButtonLabel"
		label.Position = UDim2.fromOffset(16, 0)
		label.Size = UDim2.new(1, -72, 1, 0)
		label.BackgroundTransparency = 1
		label.Font = Enum.Font.GothamBold
		label.TextColor3 = INK
		label.TextSize = 17
		label.TextWrapped = true
		label.TextXAlignment = Enum.TextXAlignment.Left
		label.Parent = button

		local mapBadge = Instance.new("Frame")
		mapBadge.Name = "ButtonMapIcon"
		mapBadge.AnchorPoint = Vector2.new(1, 0.5)
		mapBadge.Position = UDim2.new(1, -7, 0.5, 0)
		mapBadge.Size = UDim2.fromOffset(48, 46)
		mapBadge.BackgroundColor3 = Color3.fromRGB(229, 242, 255)
		mapBadge.BorderSizePixel = 0
		mapBadge.ZIndex = button.ZIndex + 1
		mapBadge.Parent = button
		local mapBadgeCorner = Instance.new("UICorner")
		mapBadgeCorner.CornerRadius = UDim.new(1, 0)
		mapBadgeCorner.Parent = mapBadge

		local mapBoard = Instance.new("Frame")
		mapBoard.Name = "MapGrid"
		mapBoard.Position = UDim2.fromOffset(4, 22)
		mapBoard.Size = UDim2.new(1, -8, 0, 20)
		mapBoard.BackgroundColor3 = Color3.fromRGB(133, 195, 66)
		mapBoard.BorderSizePixel = 0
		mapBoard.ZIndex = mapBadge.ZIndex
		mapBoard.Parent = mapBadge
		local mapBoardCorner = Instance.new("UICorner")
		mapBoardCorner.CornerRadius = UDim.new(0, 5)
		mapBoardCorner.Parent = mapBoard
		local mapBoardStroke = Instance.new("UIStroke")
		mapBoardStroke.Color = Color3.new(1, 1, 1)
		mapBoardStroke.Thickness = 2
		mapBoardStroke.Parent = mapBoard
		for column = 1, 2 do
			local gridLine = Instance.new("Frame")
			gridLine.Name = "VerticalGridLine" .. column
			gridLine.Position = UDim2.new(column / 3, -1, 0, 2)
			gridLine.Size = UDim2.new(0, 2, 1, -4)
			gridLine.BackgroundColor3 = Color3.new(1, 1, 1)
			gridLine.BorderSizePixel = 0
			gridLine.ZIndex = mapBoard.ZIndex + 1
			gridLine.Parent = mapBoard
		end
		local horizontalGridLine = Instance.new("Frame")
		horizontalGridLine.Name = "HorizontalGridLine"
		horizontalGridLine.Position = UDim2.new(0, 2, 0.5, -1)
		horizontalGridLine.Size = UDim2.new(1, -4, 0, 2)
		horizontalGridLine.BackgroundColor3 = Color3.new(1, 1, 1)
		horizontalGridLine.BorderSizePixel = 0
		horizontalGridLine.ZIndex = mapBoard.ZIndex + 1
		horizontalGridLine.Parent = mapBoard

		local icon = Instance.new("TextLabel")
		icon.Name = "ButtonIcon"
		icon.AnchorPoint = Vector2.new(1, 0.5)
		icon.Position = UDim2.new(1, -16, 0.5, 0)
		icon.Size = UDim2.fromOffset(28, 34)
		icon.BackgroundTransparency = 1
		icon.Font = Enum.Font.GothamBold
		icon.Text = "📍"
		icon.TextColor3 = Color3.fromRGB(241, 74, 77)
		icon.TextSize = 24
		icon.ZIndex = mapBoard.ZIndex + 2
		icon.Parent = button

		spaceButtons[spaceNumber] = button
		spaceButtonLabels[spaceNumber] = label
		spaceButtonIcons[spaceNumber] = icon
		spaceButtonMaps[spaceNumber] = mapBadge

		button.Activated:Connect(function()
			if not button.Active then
				return
			end
			selectedSpaceNumber = spaceNumber
			confirmationMessage.Text = "Are you sure you want to buy Space "
				.. spaceNumber .. " for " .. formatYen(claimPrices[spaceNumber]) .. "?"
			confirmationOverlay.Visible = true
		end)
	end

	cancelPurchaseButton.Activated:Connect(function()
		selectedSpaceNumber = nil
		confirmationOverlay.Visible = false
	end)

	confirmPurchaseButton.Activated:Connect(function()
		local spaceNumber = selectedSpaceNumber
		if not spaceNumber then
			return
		end
		selectedSpaceNumber = nil
		confirmationOverlay.Visible = false
		local button = spaceButtons[spaceNumber]
		if not button or not button.Parent or not button.Active then
			return
		end
		button.Active = false
		button.AutoButtonColor = false
		spaceButtonLabels[spaceNumber].Text = "Claiming Space " .. spaceNumber .. "..."
		spaceButtonIcons[spaceNumber].Text = "…"
		spaceButtonMaps[spaceNumber].Visible = false
		task.spawn(function()
			local ok, claimed, resultMessage = pcall(function()
				return claimSpaceRemote:InvokeServer(spaceNumber)
			end)
			if ok and claimed == true then
				showCartFeedback("Space " .. spaceNumber .. " unlocked! You can build there now.")
				bookProductUISoundEvent:Fire("Payment")
			end
			if not button.Parent then
				return
			end
			if not ok then
				subtitle.Text = "Claim request failed. Please try again."
				warn("Could not request Space " .. spaceNumber .. " from the computer:", claimed)
			else
				subtitle.Text = tostring(resultMessage)
			end
			refreshPlotSpaceButtons()
		end)
	end)

	local comingSoon = Instance.new("TextButton")
	comingSoon.Name = "ExtendPlotComingSoonButton"
	comingSoon.LayoutOrder = 4
	comingSoon.Size = UDim2.new(1, -8, 0, 62)
	comingSoon.BackgroundColor3 = Color3.fromRGB(226, 220, 213)
	comingSoon.BorderSizePixel = 0
	comingSoon.Text = ""
	comingSoon.Active = false
	comingSoon.AutoButtonColor = false
	comingSoon.Parent = list
	local comingSoonCorner = Instance.new("UICorner")
	comingSoonCorner.CornerRadius = UDim.new(0, 10)
	comingSoonCorner.Parent = comingSoon
	local comingSoonLabel = Instance.new("TextLabel")
	comingSoonLabel.Name = "ButtonLabel"
	comingSoonLabel.Position = UDim2.fromOffset(16, 0)
	comingSoonLabel.Size = UDim2.new(1, -72, 1, 0)
	comingSoonLabel.BackgroundTransparency = 1
	comingSoonLabel.Font = Enum.Font.GothamBold
	comingSoonLabel.Text = "Extend Plot (COMING SOON!)"
	comingSoonLabel.TextColor3 = MUTED_INK
	comingSoonLabel.TextSize = 16
	comingSoonLabel.TextWrapped = true
	comingSoonLabel.TextXAlignment = Enum.TextXAlignment.Left
	comingSoonLabel.Parent = comingSoon
	local comingSoonIcon = Instance.new("TextLabel")
	comingSoonIcon.Name = "ButtonIcon"
	comingSoonIcon.AnchorPoint = Vector2.new(1, 0.5)
	comingSoonIcon.Position = UDim2.new(1, -16, 0.5, 0)
	comingSoonIcon.Size = UDim2.fromOffset(28, 34)
	comingSoonIcon.BackgroundTransparency = 1
	comingSoonIcon.Font = Enum.Font.GothamBold
	comingSoonIcon.Text = "⌛"
	comingSoonIcon.TextColor3 = MUTED_INK
	comingSoonIcon.TextSize = 22
	comingSoonIcon.Parent = comingSoon

	refreshPlotSpaceButtons = function()
		if currentPageName ~= "Expand Plot" then
			return
		end
		local progress = tonumber(player:GetAttribute("Land1SpaceProgress")) or 0
		for spaceNumber, button in pairs(spaceButtons) do
			if button.Parent then
				local claimed = progress >= spaceNumber - 1
				spaceButtonLabels[spaceNumber].Text = if claimed
					then "Space " .. spaceNumber .. " — Claimed"
					else "Claim Space " .. spaceNumber .. "  ·  " .. formatYen(claimPrices[spaceNumber])
				spaceButtonMaps[spaceNumber].Visible = not claimed
				spaceButtonIcons[spaceNumber].Text = if claimed then "✓" else "📍"
				spaceButtonIcons[spaceNumber].TextColor3 = if claimed then GREEN else Color3.fromRGB(241, 74, 77)
				button.Active = not claimed
				button.AutoButtonColor = not claimed
				spaceButtonLabels[spaceNumber].TextColor3 = if claimed then MUTED_INK else INK
			end
		end
	end
	refreshPlotSpaceButtons()
	applyTutorialInputLock()
end

showPlotPage = function()
	orderPanel.Visible = false
	title.Text = "Plot"
	currentPageName = "Plot"
	currentPageRenderAction = showPlotPage
	cartButton.Visible = false
	ordersButton.Visible = false
	clearCategoryList()
	listLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	setNavigation("Home", showHomeScreen)
	subtitle.Text = "Manage your bookstore"

	local grid = Instance.new("Frame")
	grid.Name = "PlotAppGrid"
	grid.LayoutOrder = 1
	grid.Size = UDim2.new(1, -8, 0, 124)
	grid.BackgroundTransparency = 1
	grid.Parent = list
	local layout = Instance.new("UIGridLayout")
	layout.CellPadding = UDim2.fromOffset(10, 0)
	layout.CellSize = UDim2.new(0.5, -5, 0, 120)
	layout.FillDirectionMaxCells = 2
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = grid
	makeHomeAppButton("HR", "👔", "HR", "Manage staff", 1, showHRPage).Parent = grid
	makeHomeAppButton("ExpandPlot", "🗺️", "Expand Plot", "Claim more space", 2, showExpandPlotPage).Parent = grid
	applyTutorialInputLock()
end

player:GetAttributeChangedSignal("Land1SpaceProgress"):Connect(function()
	if refreshPlotSpaceButtons then
		refreshPlotSpaceButtons()
	end
end)

local renterDetailsRefreshToken = 0
local function showRentersLiveDetails()
	renterDetailsRefreshToken += 1
	local refreshToken = renterDetailsRefreshToken
	orderPanel.Visible = false
	title.Text = "Renters Live Details"
	currentPageName = "Renters"
	currentPageRenderAction = showRentersLiveDetails
	cartButton.Visible = false
	ordersButton.Visible = false
	clearCategoryList()
	listLayout.HorizontalAlignment = Enum.HorizontalAlignment.Left
	setNavigation("Home", showHomeScreen)
	subtitle.Text = "Live rental activity — updates every second"

	local tableFrame = Instance.new("Frame")
	tableFrame.Name = "RenterDetailsTable"
	tableFrame.LayoutOrder = 1
	tableFrame.Size = UDim2.new(1, -8, 0, 0)
	tableFrame.AutomaticSize = Enum.AutomaticSize.Y
	tableFrame.BackgroundColor3 = PAPER
	tableFrame.BorderSizePixel = 0
	tableFrame.Parent = list
	local tableCorner = Instance.new("UICorner")
	tableCorner.CornerRadius = UDim.new(0, 8)
	tableCorner.Parent = tableFrame
	local tableStroke = Instance.new("UIStroke")
	tableStroke.Color = Color3.fromRGB(226, 211, 194)
	tableStroke.Thickness = 1.25
	tableStroke.Parent = tableFrame
	local tableLayout = Instance.new("UIListLayout")
	tableLayout.Padding = UDim.new(0, 0)
	tableLayout.SortOrder = Enum.SortOrder.LayoutOrder
	tableLayout.Parent = tableFrame

	local columns = {
		{Name = "Customer Type", Position = 0, Width = 0.16, Align = Enum.TextXAlignment.Left},
		{Name = "Product", Position = 0.16, Width = 0.3, Align = Enum.TextXAlignment.Left},
		{Name = "Qty.", Position = 0.46, Width = 0.08, Align = Enum.TextXAlignment.Center},
		{Name = "Rent Price", Position = 0.54, Width = 0.16, Align = Enum.TextXAlignment.Right},
		{Name = "Reading", Position = 0.7, Width = 0.13, Align = Enum.TextXAlignment.Center},
		{Name = "Remaining Time", Position = 0.83, Width = 0.17, Align = Enum.TextXAlignment.Right},
	}

	local function addTableCells(row, textColor, font, textSize, order)
		local cells = {}
		for index, column in ipairs(columns) do
			local cell = Instance.new("TextLabel")
			cell.Name = column.Name:gsub("%W", "") .. (order and "Value" or "Header")
			cell.Position = UDim2.new(column.Position, 6, 0, 0)
			cell.Size = UDim2.new(column.Width, -12, 1, 0)
			cell.BackgroundTransparency = 1
			cell.Font = font
			cell.LayoutOrder = index
			cell.TextColor3 = textColor
			cell.TextSize = textSize
			cell.TextWrapped = true
			cell.TextXAlignment = column.Align
			cell.TextYAlignment = Enum.TextYAlignment.Center
			cell.Parent = row
			if order then
				cells[column.Name] = cell
			else
				cell.Text = column.Name
			end
		end
		return cells
	end

	local tableHeader = Instance.new("Frame")
	tableHeader.Name = "Header"
	tableHeader.LayoutOrder = 1
	tableHeader.Size = UDim2.new(1, 0, 0, 42)
	tableHeader.BackgroundColor3 = PLUM
	tableHeader.BorderSizePixel = 0
	tableHeader.Parent = tableFrame
	local headerCorner = Instance.new("UICorner")
	headerCorner.CornerRadius = UDim.new(0, 8)
	headerCorner.Parent = tableHeader
	addTableCells(tableHeader, PAPER, Enum.Font.GothamBold, 11)

	local rowsContainer = Instance.new("Frame")
	rowsContainer.Name = "Rows"
	rowsContainer.LayoutOrder = 2
	rowsContainer.Size = UDim2.new(1, 0, 0, 0)
	rowsContainer.AutomaticSize = Enum.AutomaticSize.Y
	rowsContainer.BackgroundTransparency = 1
	rowsContainer.Parent = tableFrame
	local rowsLayout = Instance.new("UIListLayout")
	rowsLayout.Padding = UDim.new(0, 0)
	rowsLayout.SortOrder = Enum.SortOrder.LayoutOrder
	rowsLayout.Parent = rowsContainer

	local emptyState = Instance.new("TextLabel")
	emptyState.Name = "RenterLiveStatus"
	emptyState.LayoutOrder = 1
	emptyState.Size = UDim2.new(1, 0, 0, 58)
	emptyState.BackgroundTransparency = 1
	emptyState.Font = Enum.Font.GothamMedium
	emptyState.Text = "Loading renter details..."
	emptyState.TextColor3 = MUTED_INK
	emptyState.TextSize = 14
	emptyState.TextWrapped = true
	emptyState.TextXAlignment = Enum.TextXAlignment.Center
	emptyState.TextYAlignment = Enum.TextYAlignment.Center
	emptyState.Parent = rowsContainer

	local rowsById = {}
	local function createRenterRow(order)
		local row = Instance.new("Frame")
		row.Name = "RenterRow"
		row.LayoutOrder = order + 1
		row.Size = UDim2.new(1, 0, 0, 62)
		row.BackgroundTransparency = 1
		row.Parent = rowsContainer
		local cells = addTableCells(row, INK, Enum.Font.GothamMedium, 12, order)
		local divider = Instance.new("Frame")
		divider.Name = "Divider"
		divider.AnchorPoint = Vector2.new(0, 1)
		divider.Position = UDim2.new(0, 0, 1, 0)
		divider.Size = UDim2.new(1, 0, 0, 1)
		divider.BackgroundColor3 = Color3.fromRGB(226, 211, 194)
		divider.BorderSizePixel = 0
		divider.Parent = row
		return row, cells
	end

	task.spawn(function()
		local warnedAboutFailure = false
		while refreshToken == renterDetailsRefreshToken and currentPageName == "Renters" and gui.Enabled do
			local ok, renters, errorMessage = pcall(function()
				return rentersLiveDetailsRemote:InvokeServer()
			end)
			if not ok then
				emptyState.Text = "Unable to load renter details. Retrying..."
				emptyState.Visible = true
				if not warnedAboutFailure then
					warnedAboutFailure = true
					warn("Could not load renter details:", renters)
				end
			elseif type(renters) ~= "table" then
				emptyState.Text = tostring(errorMessage or "Claim a plot to view renter details.")
				emptyState.Visible = true
			else
				warnedAboutFailure = false
				local seenIds = {}
				for order, renter in ipairs(renters) do
					local id = tonumber(renter.id)
					if not id then
						continue
					end
					seenIds[id] = true
					local rowData = rowsById[id]
					if not rowData then
						local row, cells = createRenterRow(order)
						rowData = {row = row, cells = cells}
						rowsById[id] = rowData
					end
					rowData.row.LayoutOrder = order + 1
					local productDescriptions = {}
					for _, product in ipairs(renter.products or {}) do
						table.insert(productDescriptions, tostring(product.name) .. " ×" .. tostring(product.quantity))
					end
					local remainingText
					if type(renter.remainingSeconds) == "number" then
						local seconds = math.max(0, math.ceil(renter.remainingSeconds))
						remainingText = string.format("%02d:%02d", math.floor(seconds / 60), seconds % 60)
					elseif renter.status == "Returning books" then
						remainingText = "Returning books"
					else
						remainingText = "Not started"
					end
					rowData.cells["Customer Type"].Text = tostring(renter.customerType or "—")
					rowData.cells.Product.Text = #productDescriptions > 0 and table.concat(productDescriptions, ", ") or "Selecting books"
					rowData.cells["Qty."].Text = tostring(renter.quantity or 0)
					rowData.cells["Rent Price"].Text = formatYen(tonumber(renter.rentPriceTotal) or 0)
					if type(renter.readingBookIndex) == "number" and type(renter.readingBookCount) == "number" then
						rowData.cells.Reading.Text = string.format(
							"%d/%d",
							renter.readingBookIndex,
							renter.readingBookCount
						)
					else
						rowData.cells.Reading.Text = "—"
					end
					rowData.cells["Remaining Time"].Text = remainingText
				end
				for id, rowData in pairs(rowsById) do
					if not seenIds[id] then
						rowData.row:Destroy()
						rowsById[id] = nil
					end
				end
				emptyState.Visible = #renters == 0
				if #renters == 0 then
					emptyState.Text = "No active renters right now."
				end
			end
			task.wait(1)
		end
	end)
	applyTutorialInputLock()
end

showHomeScreen = function()
	orderPanel.Visible = false
	title.Text = "Home"
	currentPageName = "Home"
	currentPageRenderAction = showHomeScreen
	cartButton.Visible = true
	ordersButton.Visible = true
	clearCategoryList()
	listLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	setNavigation(nil, nil)
	subtitle.Text = "Choose an app"

	local appGrid = Instance.new("Frame")
	appGrid.Name = "HomeAppGrid"
	appGrid.LayoutOrder = 1
	appGrid.Size = UDim2.new(1, -8, 0, 124)
	appGrid.BackgroundTransparency = 1
	appGrid.Parent = list
	local gridLayout = Instance.new("UIGridLayout")
	gridLayout.CellPadding = UDim2.fromOffset(10, 0)
	gridLayout.CellSize = UDim2.new(1 / 3, -10, 0, 120)
	gridLayout.FillDirectionMaxCells = 3
	gridLayout.SortOrder = Enum.SortOrder.LayoutOrder
	gridLayout.Parent = appGrid

	makeHomeAppButton("Catalog", "📚", "Book Shop", "Browse books", 1, function()
		showCategories()
	end).Parent = appGrid
	makeHomeAppButton("Plot", "🏡", "Plot", "Your bookstore", 2, function()
		showPlotPage()
	end).Parent = appGrid
	makeHomeAppButton("Customer", "👥", "Customer", "Your visitors", 3, function()
		showRentersLiveDetails()
	end).Parent = appGrid

	local shopIsOpen = false
	local shopStatusLoaded = false
	local canManageShop = false
	local requestPending = false
	local emptyShopPending = false
	local shopControlRow = Instance.new("Frame")
	shopControlRow.Name = "ShopControlButtons"
	shopControlRow.LayoutOrder = 2
	shopControlRow.Size = UDim2.new(1, -8, 0, 46)
	shopControlRow.BackgroundTransparency = 1
	shopControlRow.Parent = list
	local shopControlLayout = Instance.new("UIListLayout")
	shopControlLayout.FillDirection = Enum.FillDirection.Horizontal
	shopControlLayout.SortOrder = Enum.SortOrder.LayoutOrder
	shopControlLayout.Padding = UDim.new(0, 8)
	shopControlLayout.Parent = shopControlRow

	local shopToggleButton = Instance.new("TextButton")
	shopToggleButton.Name = "ShopOpenToggleButton"
	shopToggleButton.LayoutOrder = 1
	shopToggleButton.Size = UDim2.new(0.65, -4, 1, 0)
	shopToggleButton.BackgroundColor3 = Color3.fromRGB(180, 180, 180)
	shopToggleButton.BorderSizePixel = 0
	shopToggleButton.Font = Enum.Font.GothamBold
	shopToggleButton.Text = "Loading shop status..."
	shopToggleButton.TextColor3 = Color3.new(1, 1, 1)
	shopToggleButton.TextSize = 15
	shopToggleButton.Parent = shopControlRow
	local shopToggleCorner = Instance.new("UICorner")
	shopToggleCorner.CornerRadius = UDim.new(0, 10)
	shopToggleCorner.Parent = shopToggleButton

	local emptyShopButton = Instance.new("TextButton")
	emptyShopButton.Name = "EmptyShopButton"
	emptyShopButton.LayoutOrder = 2
	emptyShopButton.Size = UDim2.new(0.35, -4, 1, 0)
	emptyShopButton.BackgroundColor3 = Color3.fromRGB(238, 145, 58)
	emptyShopButton.BorderSizePixel = 0
	emptyShopButton.Font = Enum.Font.GothamBold
	emptyShopButton.Text = "Empty Shop"
	emptyShopButton.TextColor3 = Color3.new(1, 1, 1)
	emptyShopButton.TextSize = 13
	emptyShopButton.Active = false
	emptyShopButton.Interactable = false
	emptyShopButton.AutoButtonColor = false
	emptyShopButton.Parent = shopControlRow
	local emptyShopCorner = Instance.new("UICorner")
	emptyShopCorner.CornerRadius = UDim.new(0, 10)
	emptyShopCorner.Parent = emptyShopButton

	local emptyShopConfirmation = Instance.new("Frame")
	emptyShopConfirmation.Name = "EmptyShopConfirmation"
	emptyShopConfirmation.Position = UDim2.fromScale(0, 0)
	emptyShopConfirmation.Size = UDim2.fromScale(1, 1)
	emptyShopConfirmation.BackgroundColor3 = Color3.fromRGB(32, 24, 29)
	emptyShopConfirmation.BackgroundTransparency = 1
	emptyShopConfirmation.BorderSizePixel = 0
	emptyShopConfirmation.Active = true
	emptyShopConfirmation.Visible = false
	emptyShopConfirmation.ZIndex = 100
	emptyShopConfirmation.Parent = inner
	local emptyShopConfirmationPanel = Instance.new("Frame")
	emptyShopConfirmationPanel.Name = "ConfirmationPanel"
	emptyShopConfirmationPanel.AnchorPoint = Vector2.new(0.5, 0.5)
	emptyShopConfirmationPanel.Position = UDim2.fromScale(0.5, 0.5)
	emptyShopConfirmationPanel.Size = UDim2.new(0.9, 0, 0, 164)
	emptyShopConfirmationPanel.BackgroundColor3 = PAPER
	emptyShopConfirmationPanel.BorderSizePixel = 0
	emptyShopConfirmationPanel.ZIndex = 101
	emptyShopConfirmationPanel.Parent = emptyShopConfirmation
	local emptyShopPanelSize = Instance.new("UISizeConstraint")
	emptyShopPanelSize.MinSize = Vector2.new(220, 164)
	emptyShopPanelSize.MaxSize = Vector2.new(420, 164)
	emptyShopPanelSize.Parent = emptyShopConfirmationPanel
	local emptyShopPanelCorner = Instance.new("UICorner")
	emptyShopPanelCorner.CornerRadius = UDim.new(0, 12)
	emptyShopPanelCorner.Parent = emptyShopConfirmationPanel
	local emptyShopPanelStroke = Instance.new("UIStroke")
	emptyShopPanelStroke.Color = Color3.fromRGB(226, 211, 194)
	emptyShopPanelStroke.Thickness = 1.5
	emptyShopPanelStroke.Parent = emptyShopConfirmationPanel
	local emptyShopConfirmationMessage = Instance.new("TextLabel")
	emptyShopConfirmationMessage.Name = "ConfirmationMessage"
	emptyShopConfirmationMessage.Position = UDim2.fromOffset(14, 14)
	emptyShopConfirmationMessage.Size = UDim2.new(1, -28, 0, 78)
	emptyShopConfirmationMessage.BackgroundTransparency = 1
	emptyShopConfirmationMessage.Font = Enum.Font.GothamBold
	emptyShopConfirmationMessage.Text = "Emptying your shop will cause customers to request refunds."
	emptyShopConfirmationMessage.TextColor3 = INK
	emptyShopConfirmationMessage.TextSize = 16
	emptyShopConfirmationMessage.TextWrapped = true
	emptyShopConfirmationMessage.ZIndex = 102
	emptyShopConfirmationMessage.Parent = emptyShopConfirmationPanel

	local cancelEmptyShopButton = Instance.new("TextButton")
	cancelEmptyShopButton.Name = "CancelEmptyShopButton"
	cancelEmptyShopButton.Position = UDim2.new(0, 14, 1, -54)
	cancelEmptyShopButton.Size = UDim2.new(0.5, -20, 0, 40)
	cancelEmptyShopButton.BackgroundColor3 = Color3.fromRGB(73, 80, 99)
	cancelEmptyShopButton.BorderSizePixel = 0
	cancelEmptyShopButton.Font = Enum.Font.GothamBold
	cancelEmptyShopButton.Text = "No"
	cancelEmptyShopButton.TextColor3 = Color3.new(1, 1, 1)
	cancelEmptyShopButton.TextSize = 14
	cancelEmptyShopButton.ZIndex = 102
	cancelEmptyShopButton.Parent = emptyShopConfirmationPanel
	local cancelEmptyShopCorner = Instance.new("UICorner")
	cancelEmptyShopCorner.CornerRadius = UDim.new(0, 8)
	cancelEmptyShopCorner.Parent = cancelEmptyShopButton

	local confirmEmptyShopButton = Instance.new("TextButton")
	confirmEmptyShopButton.Name = "ConfirmEmptyShopButton"
	confirmEmptyShopButton.Position = UDim2.new(0.5, 6, 1, -54)
	confirmEmptyShopButton.Size = UDim2.new(0.5, -20, 0, 40)
	confirmEmptyShopButton.BackgroundColor3 = Color3.fromRGB(190, 72, 82)
	confirmEmptyShopButton.BorderSizePixel = 0
	confirmEmptyShopButton.Font = Enum.Font.GothamBold
	confirmEmptyShopButton.Text = "Yes"
	confirmEmptyShopButton.TextColor3 = Color3.new(1, 1, 1)
	confirmEmptyShopButton.TextSize = 14
	confirmEmptyShopButton.ZIndex = 102
	confirmEmptyShopButton.Parent = emptyShopConfirmationPanel
	local confirmEmptyShopCorner = Instance.new("UICorner")
	confirmEmptyShopCorner.CornerRadius = UDim.new(0, 8)
	confirmEmptyShopCorner.Parent = confirmEmptyShopButton

	local function updateShopToggleButton()
		if requestPending then
			shopToggleButton.Text = "Updating shop..."
			shopToggleButton.BackgroundColor3 = Color3.fromRGB(130, 130, 130)
		elseif not shopStatusLoaded or not canManageShop then
			shopToggleButton.Text = if shopStatusLoaded then "Shop unavailable" else "Loading shop status..."
			shopToggleButton.BackgroundColor3 = Color3.fromRGB(130, 130, 130)
		elseif shopIsOpen then
			shopToggleButton.Text = "■  CLOSE SHOP"
			shopToggleButton.BackgroundColor3 = Color3.fromRGB(190, 72, 82)
		else
			shopToggleButton.Text = "▶  OPEN SHOP"
			shopToggleButton.BackgroundColor3 = GREEN
		end
		local canEmptyShop = shopStatusLoaded and canManageShop and not requestPending and not emptyShopPending
		emptyShopButton.Active = canEmptyShop
		emptyShopButton.Interactable = canEmptyShop
		emptyShopButton.AutoButtonColor = canEmptyShop
		emptyShopButton.BackgroundTransparency = if canEmptyShop then 0 else 0.35
	end

	shopToggleButton.Activated:Connect(function()
		if requestPending or not shopStatusLoaded or not canManageShop then
			return
		end
		requestPending = true
		updateShopToggleButton()
		local ok, success, result = pcall(function()
			return shopControlRemote:InvokeServer("SetOpen", not shopIsOpen)
		end)
		requestPending = false
		if not ok then
			warn("Could not update bookstore status:", success)
			subtitle.Text = "Unable to update shop status. Try again."
		elseif success ~= true then
			subtitle.Text = tostring(result or "Unable to update shop status.")
		else
			shopIsOpen = result == true
			subtitle.Text = if shopIsOpen then "Your shop is open." else "Your shop is closed."
		end
		updateShopToggleButton()
	end)

	emptyShopButton.Activated:Connect(function()
		if requestPending or emptyShopPending or not shopStatusLoaded or not canManageShop then
			return
		end
		emptyShopConfirmation.Visible = true
	end)
	cancelEmptyShopButton.Activated:Connect(function()
		emptyShopConfirmation.Visible = false
	end)
	confirmEmptyShopButton.Activated:Connect(function()
		if emptyShopPending then
			return
		end
		emptyShopConfirmation.Visible = false
		emptyShopPending = true
		updateShopToggleButton()
		local ok, success, result = pcall(function()
			return shopControlRemote:InvokeServer("EmptyShop")
		end)
		emptyShopPending = false
		if not ok then
			warn("Could not empty bookstore:", success)
			subtitle.Text = "Unable to send customers out. Try again."
		elseif success ~= true then
			subtitle.Text = tostring(result or "Unable to send customers out.")
		else
			local kickedCount = tonumber(result) or 0
			subtitle.Text = if kickedCount == 0 then "There are no customers to send out."
				else "Sent " .. tostring(kickedCount) .. " customers out of your shop."
		end
		updateShopToggleButton()
	end)

	task.spawn(function()
		local ok, success, result = pcall(function()
			return shopControlRemote:InvokeServer("Status")
		end)
		if currentPageName ~= "Home" or not shopToggleButton.Parent then
			return
		end
		shopStatusLoaded = true
		if not ok then
			warn("Could not load bookstore status:", success)
		elseif success == true then
			canManageShop = true
			shopIsOpen = result == true
		else
			subtitle.Text = tostring(result or "Shop status is unavailable.")
		end
		updateShopToggleButton()
		applyTutorialInputLock()
	end)
	applyTutorialInputLock()
end

showCategories = function()
	orderPanel.Visible = false
	title.Text = "Categories"
	currentPageName = "Categories"
	currentPageRenderAction = showCategories
	cartButton.Visible = true
	ordersButton.Visible = true
	clearCategoryList()
	listLayout.HorizontalAlignment = Enum.HorizontalAlignment.Left
	setNavigation("Home", showHomeScreen)
	subtitle.Text = "Browse the bookstore catalog"
	for index, category in ipairs(categories) do
		makeCategoryButton(category, index)
	end
	applyTutorialInputLock()
end

showProducts = function(category, returningFromProduct)
	if not returningFromProduct and not unlockedCategories[category.Title] then
		showCategories()
		subtitle.Text = "Unlock this category before browsing its books."
		return
	end
	orderPanel.Visible = false
	title.Text = "Book Types"
	currentPageName = "Book Types"
	currentPageRenderAction = function()
		showProducts(category, true)
	end
	listLayout.HorizontalAlignment = Enum.HorizontalAlignment.Left
	clearCategoryList()
	setNavigation("Categories", showCategories)
	subtitle.Text = category.Title
	for index, product in ipairs(category.Products) do
		local pageTitle
		if category.Title == "Periodicals" then
			pageTitle = if product.PreviewKind == "Magazine" then "Magazine" else "Newspaper"
		end
		makeProductButton(product, index, pageTitle, category)
	end
	applyTutorialInputLock()
end

showProductDetails = function(product, category)
	if not pricesReady() then return end
	orderPanel.Visible = false
	title.Text = "Products"
	currentPageName = "Products"
	currentPageRenderAction = function()
		showProductDetails(product, category)
	end
	clearCategoryList()
	listLayout.HorizontalAlignment = Enum.HorizontalAlignment.Left
	setNavigation("Book Types", function()
		showProducts(category, true)
	end)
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
	if product.PreviewKind == "Magazine" or product.PreviewKind == "Newspaper" then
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

		if item.PreviewName and not item.ImageAssetId then
			showMagazinePreview(imageBox, item)
		elseif item.ImageAssetId then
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
		priceLabel.Position = UDim2.new(0.5, 0, 1, -54)
		priceLabel.Size = UDim2.new(1, -12, 0, 38)
		priceLabel.BackgroundColor3 = GREEN
		priceLabel.BorderSizePixel = 0
		priceLabel.Font = Enum.Font.GothamBold
		local prices = bookPrices[item.Name]
		priceLabel.Text = "Box (" .. tostring(getBookPackQuantity(item)) .. " pcs): " .. formatYen(prices.BoxCost)
		priceLabel.TextColor3 = Color3.new(1, 1, 1)
		priceLabel.TextSize = 14
		priceLabel.TextWrapped = true
		priceLabel.Parent = card
		local priceCorner = Instance.new("UICorner")
		priceCorner.CornerRadius = UDim.new(0, 6)
		priceCorner.Parent = priceLabel
		addPriceColumns(card, prices, UDim.new(1, -48), INK)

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
			task.defer(function()
				if openButton.Parent and currentPageName == "Products" then
					showFullBookDetailsPage(item, category, product)
				end
			end)
		end)
	end

	local function updateThumbnailGridLayout()
		-- AbsoluteSize is in display pixels, while card offsets are in panel units.
		local gridWidth = thumbnailGrid.AbsoluteSize.X / computerScreenScale.Scale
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
		local cardHeight = imageHeight + nameHeight + 102
		for index, elements in ipairs(thumbnailCards) do
			local column = (index - 1) % columnCount
			local row = math.floor((index - 1) / columnCount)
			elements.Card.Size = UDim2.new(1 / columnCount, -gap * (columnCount - 1) / columnCount, 0, cardHeight)
			elements.Card.Position = UDim2.new(column / columnCount, column * gap / columnCount, 0, row * (cardHeight + gap))
			elements.ImageBox.Size = UDim2.new(1, -12, 0, imageHeight)
			elements.Name.Position = UDim2.fromOffset(6, imageHeight + 10)
			elements.Name.Size = UDim2.new(1, -12, 0, nameHeight)
			elements.Price.TextSize = math.clamp(cardWidth / 12, 9, 14)
			elements.Name.TextSize = if gridWidth < 380 then 10 elseif gridWidth < 520 then 12 else 16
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

playerGui:GetAttributeChangedSignal("RefundDetailsVisible"):Connect(function()
	if playerGui:GetAttribute("RefundDetailsVisible") then
		opened = false
		orderPanel.Visible = false
		gui.Enabled = false
	end
end)

local function openCatalog()
	if playerGui:GetAttribute("RefundDetailsVisible") then return end
	opened = true
	gui.Enabled = true
	updateComputerScreenScale()
	showHomeScreen()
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

local function getComputerPlot(computer)
	local ancestor = computer and computer.Parent
	while ancestor and ancestor ~= Workspace do
		if ancestor.Name:match("^Land1Plot%d+$") then
			return ancestor
		end
		ancestor = ancestor.Parent
	end
	return nil
end

local function isPlayersComputer(computer)
	local plot = getComputerPlot(computer)
	return plot ~= nil and tonumber(plot:GetAttribute("OwnerUserId")) == player.UserId
end

local function updateComputerPromptAvailability(prompt)
	local promptState = boundPrompts[prompt]
	if not promptState then
		return
	end
	local computer = prompt:FindFirstAncestor("Computer Table")
	local hasTutorialArrow = computer ~= nil and computer:FindFirstChild("TutorialComputerArrow", true) ~= nil
	local restrictedTutorialComputer = isTutorialComputerMode() and isLand1Computer(computer)
	prompt.Enabled = promptState.OriginalEnabled and isPlayersComputer(computer)
		and (not restrictedTutorialComputer or hasTutorialArrow)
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

local function bindComputerPlotOwnership(model, prompt)
	local promptState = boundPrompts[prompt]
	if not promptState then
		return
	end
	local plot = getComputerPlot(model)
	if promptState.Plot == plot then
		return
	end
	if promptState.OwnerConnection then
		promptState.OwnerConnection:Disconnect()
		promptState.OwnerConnection = nil
	end
	promptState.Plot = plot
	if plot then
		promptState.OwnerConnection = plot:GetAttributeChangedSignal("OwnerUserId"):Connect(refreshComputerPromptAvailability)
	end
end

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
			if not isPlayersComputer(computer) then
				updateComputerPromptAvailability(prompt)
				return
			end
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
	local prompt
	for _, descendant in ipairs(model:GetDescendants()) do
		if descendant:IsA("ProximityPrompt") and descendant.Name == "BookProductsUsePrompt" then
			prompt = descendant
			break
		end
	end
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
	end
	prompt.Parent = anchor
	bindPrompt(prompt)
	bindComputerPlotOwnership(model, prompt)
	for _, descendant in ipairs(model:GetDescendants()) do
		if descendant:IsA("ProximityPrompt") and descendant ~= prompt then
			descendant.Enabled = false
		end
	end
end

for _, descendant in ipairs(Workspace:GetDescendants()) do
	if descendant:IsA("Model") and descendant.Name == "Computer Table" then
		bindComputer(descendant)
	end
end

Workspace.DescendantAdded:Connect(function(descendant)
	if descendant:IsA("ProximityPrompt") then
		local computer = descendant:FindFirstAncestor("Computer Table")
		if computer then
			task.defer(bindComputer, computer)
		elseif descendant.Name == "BookProductsUsePrompt" then
			task.defer(bindPrompt, descendant)
		end
	elseif descendant:IsA("Model") and descendant.Name == "Computer Table" then
		task.defer(bindComputer, descendant)
	end
end)
