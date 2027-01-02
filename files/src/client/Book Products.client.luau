local Players = game:GetService("Players")
local GuiService = game:GetService("GuiService")
local ContentProvider = game:GetService("ContentProvider")
local ProximityPromptService = game:GetService("ProximityPromptService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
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

local periodicalImages = require(ReplicatedStorage:WaitForChild("BookPrint")).periodicalImages
local categories = {
	{
		Title = "Periodicals",
		Subtitle = "Dated & Regularly Printed",
		Products = {
			{
				Name = "Japan Life — Weekly Magazine",
				DisplayName = "Japan Life\n日本ライフ (Nihon Life)",
				CategoryTitle = "<b>Magazines</b> (雑誌 / <i>Zasshi</i>)",
				PreviewKind = "Magazine",
				ImageAssetId = periodicalImages.MagazineCover,
				AdditionalProducts = {
					{
						Name = "Journey Japan",
						ImageAssetId = periodicalImages.JourneyJapan,
						PreviewName = "JourneyJapanPreview",
						DisplayName = "Journey Japan\n旅の日本 (Tabi no Nippon)",
					},
					{
						Name = "Gourmet Nippon",
						ImageAssetId = periodicalImages.GourmetNippon,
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
				ImageAssetId = periodicalImages.Newspaper,
				AdditionalProducts = {
					{
						Name = "Tokyo Times",
						DisplayName = "Tokyo Times\n東京タイムズ (Tokyo Taimuzu)",
						ImageAssetId = periodicalImages.TokyoTimesNewspaper,
					},
					{
						Name = "Mainichi News",
						DisplayName = "Mainichi News\n毎日新聞 (Mainichi Shimbun)",
						ImageAssetId = periodicalImages.MainichiNewspaper,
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
		Products = {
			{
				Name = "Children's Books & Picture Books",
				AdditionalProducts = {},
				Title = "<b>Children's Books & Picture Books</b> (児童書・絵本 / <i>Jidōsho / Ehon</i>)",
				Description = "Thin, colorful books with large text and big illustrations made for young kids and early readers.",
			},
			{
				Name = "Illustrated Encyclopedias",
				AdditionalProducts = {},
				Title = "<b>Illustrated Encyclopedias</b> (図鑑 / <i>Zukan</i>)",
				Description = "Thick, hardcover reference books packed with labeled pictures of animals, insects, dinosaurs, trains, or space.",
			},
			{
				Name = "Study Guides & Textbooks",
				AdditionalProducts = {},
				Title = "<b>Study Guides & Textbooks</b> (参考書・教科書 / <i>Sankōsho / Kyōkasho</i>)",
				Description = "School workbooks, dictionaries, and test-prep books used by students for studying.",
			},
			{
				Name = "Pocket Paperbacks",
				AdditionalProducts = {},
				Title = "<b>Pocket Paperbacks</b> (文庫本・新書 / <i>Bunkobon / Shinsho</i>)",
				Description = "Small, cheap, lightweight books meant for reading on trains. Bunkobon hold stories, while Shinsho hold short educational topics.",
			},
		},
	},
	{
		Title = "Fiction & Literature Categories",
		Subtitle = "Story-Based Books",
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
local receiverLimitWarning = "Enter a whole yen amount of at least " .. YEN_SYMBOL .. "5,000."
local function needsWarningSound(message)
	return message == receiverLimitWarning
		or message == "Another purchase is processing. Please try again."
		or (type(message) == "string" and message:find("Not enough Yen", 1, true) == 1)
end

local function showCartFeedback(message, isWarning)
	if isWarning and needsWarningSound(message) then
		bookProductUISoundEvent:Fire("OrderWarning")
	end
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
	showCartFeedback(message, true)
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
local currentPageRenderAction
local cartOrderPending = false
local deliveryOrders = {}
local renderOrdersPage
local showDeliveryServices
local orderAccepted
local currentPageName = "Categories"
local loadBookCartRemote = ReplicatedStorage:WaitForChild("LoadBookProductCart")
do
	local function refreshAgeSpecificBooks()
		local encoded = loadBookCartRemote:GetAttribute("AgeSpecificTitles")
		if not encoded then return end
		local ok, books = pcall(function() return game:GetService("HttpService"):JSONDecode(encoded) end)
		if ok and type(books) == "table" then
			for _, product in ipairs(categories[2].Products) do
				if not product.AdditionalProducts then continue end
				local titles = {}
				for _, book in ipairs(books) do
					if book.Type == product.Name then table.insert(titles, book) end
				end
				product.AdditionalProducts = titles
			end
		end
	end
	loadBookCartRemote:GetAttributeChangedSignal("AgeSpecificTitles"):Connect(refreshAgeSpecificBooks)
	refreshAgeSpecificBooks()
end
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
	if action == "Reset" then
		table.clear(cartItems)
	end
	if (action == "History" or action == "Reset") and type(history) == "table" then
		deliveryOrders = history
		if currentPageName == "Delivery Services" and not cartOrderPending then currentPageRenderAction() end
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

local stockLabels = {}
local function addStockLabel(parent, item)
	local label = Instance.new("TextLabel")
	label.Name = "BookStock"
	label.AnchorPoint = Vector2.new(0.5, 1)
	label.Position = UDim2.new(0.5, 0, 1, -96)
	label.Size = UDim2.new(1, -12, 0, 20)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBold
	label.TextSize = 13
	label.TextColor3 = INK
	label.Text = "Stock: …"
	label.Parent = parent
	stockLabels[label] = item.Name
	label.Destroying:Connect(function() stockLabels[label] = nil end)
	return label
end

-- Share a single request across all visible titles.
task.spawn(function()
	local remote = ReplicatedStorage:WaitForChild("GetBookStock")
	while gui.Parent do
		if gui.Enabled and next(stockLabels) then
			local ok, counts = pcall(function() return remote:InvokeServer() end)
			for label, titleName in pairs(stockLabels) do
				label.Text = if ok and type(counts) == "table"
					then "Stock: " .. tostring(counts[titleName] or 0) else "Stock: —"
			end
			task.wait(2)
		else
			task.wait(0.25)
		end
	end
end)

local function showBookPreview(parent, item)
	if item.BlankCover then
		local cover = Instance.new("Frame")
		cover.Name = "BlankCover"
		cover.AnchorPoint = Vector2.new(0.5, 0.5)
		cover.Position = UDim2.fromScale(0.5, 0.5)
		cover.Size = UDim2.fromScale(0.88, 0.88)
		cover.BackgroundColor3 = Color3.fromRGB(248, 245, 237)
		cover.BorderSizePixel = 0
		local ratio = Instance.new("UIAspectRatioConstraint")
		ratio.AspectRatio = 2 / 3
		ratio.Parent = cover
		cover.Parent = parent
		return
	end
	local preview = ReplicatedStorage:FindFirstChild(item.PreviewName)
	if preview then preview:Clone().Parent = parent end
end

showFullBookDetailsPage = function(item, category, parentProduct, initialQuantity)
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
	local quantity = initialQuantity or packQuantity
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
	thumbnail.Size = UDim2.new(0.44, -8, 1, -24)
	local stock = addStockLabel(productRow, item)
	stock.AnchorPoint = Vector2.new(0, 1)
	stock.Position = UDim2.fromScale(0, 1)
	stock.Size = UDim2.new(0.44, -8, 0, 22)
	thumbnail.BackgroundColor3 = Color3.fromRGB(232, 226, 216)
	thumbnail.BorderSizePixel = 0
	thumbnail.ScaleType = Enum.ScaleType.Fit
	thumbnail.Image = item.ImageAssetId or ""
	thumbnail.Parent = productRow
	local thumbnailCorner = Instance.new("UICorner")
	thumbnailCorner.CornerRadius = UDim.new(0, 10)
	thumbnailCorner.Parent = thumbnail
	if not item.ImageAssetId and (item.PreviewName or item.BlankCover) then
		showBookPreview(thumbnail, item)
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

		showDeliveryServices({
			remote = remote, items = item.Name, quantity = quantity, books = quantity,
			backName = "Product Details",
			back = function() showFullBookDetailsPage(item, category, parentProduct, quantity) end,
		})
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

local statusColors = {
	Preparing = Color3.fromRGB(190, 35, 45),
	Queued = Color3.fromRGB(155, 89, 20),
	["In Transit"] = Color3.fromRGB(30, 85, 185),
	Arrived = Color3.fromRGB(15, 126, 133),
	Unloading = Color3.fromRGB(126, 70, 158),
	["Needs to Sign"] = Color3.fromRGB(215, 170, 0),
	Delivered = Color3.fromRGB(20, 120, 60),
}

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
		elseif delivery.Status == "Queued" then
			timeText = "Waiting for curb"
		elseif delivery.Status == "Arrived" then
			timeText = "Receive at vehicle"
		elseif delivery.Status == "Unloading" then
			timeText = "At your storefront"
		elseif delivery.Status == "Needs to Sign" then
			timeText = "Sign with the courier"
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
	local checkboxes = {}
	local refreshSelection
	for _, entry in pairs(cartItems) do
		table.insert(entries, entry)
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
	-- Reserve 40px for selection and 68px for the action at every width.
	local columns = {
		{Name = "Product", Start = 0, Width = 0.51, Align = Enum.TextXAlignment.Left},
		{Name = "Qty.", Start = 0.51, Width = 0.17, Align = Enum.TextXAlignment.Center},
		{Name = "Price", Start = 0.68, Width = 0.32, Align = Enum.TextXAlignment.Center},
	}
	local cartCells = {}
	local function layoutCell(label, column)
		label:SetAttribute("IgnoreResolutionTextScale", true)
		label.Position = UDim2.new(column.Start, 42 - 108 * column.Start, 0, 3)
		label.Size = UDim2.new(column.Width, -108 * column.Width - 4, 1, -6)
		label.TextXAlignment = column.Align
		label.TextScaled = false
		label.TextWrapped = column.Name == "Product"
		table.insert(cartCells, label)
	end
	for _, column in ipairs(columns) do
		local label = Instance.new("TextLabel")
		label.Name = column.Name .. "Header"
		layoutCell(label, column)
		label.BackgroundTransparency = 1
		label.Font = Enum.Font.GothamBold
		label.Text = column.Name
		label.TextColor3 = Color3.new(1, 1, 1)
		label.Parent = columnHeader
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

		local checkbox = Instance.new("TextButton")
		checkbox.Name = "CartItemCheckbox"
		checkbox:SetAttribute("IgnoreResolutionScale", true)
		checkbox.Position = UDim2.new(0, 8, 0.5, -12)
		checkbox.Size = UDim2.fromOffset(24, 24)
		checkbox.BorderSizePixel = 0
		checkbox.Font = Enum.Font.GothamBold
		checkbox.TextSize = 18
		checkbox.TextColor3 = Color3.new(1, 1, 1)
		checkbox.Parent = row
		Instance.new("UICorner", checkbox).CornerRadius = UDim.new(0, 5)
		Instance.new("UIStroke", checkbox).ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		checkbox.UIStroke.Color = PLUM
		checkboxes[entry] = checkbox
		checkbox.Activated:Connect(function()
			if cartOrderPending then return end
			entry.Selected = entry.Selected == false
			refreshSelection()
		end)

		local productLabel = Instance.new("TextLabel")
		productLabel.Name = "CartProductName"
		productLabel.BackgroundTransparency = 1
		productLabel.Font = Enum.Font.GothamBold
		productLabel.Text = item.Name
		productLabel.TextColor3 = INK
		layoutCell(productLabel, columns[1])
		productLabel.Parent = row

		local quantityLabel = Instance.new("TextLabel")
		quantityLabel.Name = "CartQuantity"
		quantityLabel.BackgroundTransparency = 1
		quantityLabel.Font = Enum.Font.GothamBold
		quantityLabel.Text = tostring(entry.Quantity)
		quantityLabel.TextColor3 = INK
		layoutCell(quantityLabel, columns[2])
		quantityLabel.Parent = row

		local priceLabel = Instance.new("TextLabel")
		priceLabel.Name = "CartPrice"
		priceLabel.BackgroundTransparency = 1
		priceLabel.Font = Enum.Font.GothamBold
		priceLabel.Text = formatYen(getBookOrderTotal(item, entry.Quantity))
		priceLabel.TextColor3 = INK
		layoutCell(priceLabel, columns[3])
		priceLabel.Parent = row

		local deleteButton = Instance.new("TextButton")
		deleteButton.Name = "DeleteCartItemButton"
		deleteButton:SetAttribute("IgnoreResolutionScale", true)
		deleteButton.Position = UDim2.new(1, -62, 0.5, -17)
		deleteButton.Size = UDim2.fromOffset(54, 34)
		deleteButton.BackgroundColor3 = Color3.fromRGB(190, 72, 82)
		deleteButton.BorderSizePixel = 0
		deleteButton.Font = Enum.Font.GothamBold
		deleteButton.Text = "Delete"
		deleteButton.TextColor3 = Color3.new(1, 1, 1)
		deleteButton.TextSize = 11
		deleteButton.Parent = row
		local deleteCorner = Instance.new("UICorner")
		deleteCorner.CornerRadius = UDim.new(0, 8)
		deleteCorner.Parent = deleteButton
		deleteButton.Activated:Connect(function()
			if cartOrderPending then return end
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

	local function resizeCartText()
		local width = columnHeader.AbsoluteSize.X / computerScreenScale.Scale
		local size = math.clamp(math.floor((width - 108) / 20), 10, 15)
		for _, label in ipairs(cartCells) do
			label.TextSize = size
		end
	end
	columnHeader:GetPropertyChangedSignal("AbsoluteSize"):Connect(resizeCartText)
	resizeCartText()

	local footer = Instance.new("Frame")
	footer.Name = "CartFooter"
	footer.LayoutOrder = #entries + (if #entries == 0 then 3 else 2)
	footer.Size = UDim2.new(1, -4, 0, 46)
	footer.BackgroundTransparency = 1
	footer.Parent = list

	local totalLabel = Instance.new("TextLabel")
	totalLabel.Name = "CartTotalPrice"
	totalLabel.AnchorPoint = Vector2.new(1, 0)
	totalLabel.Position = UDim2.fromScale(1, 0)
	totalLabel.Size = UDim2.new(0.65, -10, 1, 0)
	totalLabel.BackgroundTransparency = 1
	totalLabel.Font = Enum.Font.GothamBold
	totalLabel.TextColor3 = INK
	totalLabel.TextSize = 18
	totalLabel.TextXAlignment = Enum.TextXAlignment.Right
	totalLabel.Parent = footer

	do
		local orderButton = Instance.new("TextButton")
		orderButton.Name = "OrderAllButton"
		orderButton:SetAttribute("TutorialAllowedButton", player:GetAttribute("TutorialComputerCatalog") == true)
		orderButton:SetAttribute("IgnoreResolutionScale", true)
		orderButton.Size = UDim2.fromScale(0.35, 1)
		orderButton.BackgroundColor3 = Color3.fromRGB(255, 215, 67)
		orderButton.BorderSizePixel = 0
		orderButton.Font = Enum.Font.GothamBold
		orderButton.Text = "Order"
		orderButton.TextColor3 = Color3.fromRGB(62, 43, 24)
		orderButton.TextSize = 16
		orderButton.Parent = footer
		local orderCorner = Instance.new("UICorner")
		orderCorner.CornerRadius = UDim.new(0, 9)
		orderCorner.Parent = orderButton
		refreshSelection = function()
			local total, count = 0, 0
			for entry, checkbox in pairs(checkboxes) do
				local selected = entry.Selected ~= false
				checkbox.Text = if selected then "\u{2713}" else ""
				checkbox.BackgroundColor3 = if selected then PLUM else PAPER
				if selected then
					total += getBookOrderTotal(entry.Item, entry.Quantity)
					count += 1
				end
			end
			totalLabel.Text = "Total Price: " .. formatYen(total)
			local enabled = count > 0 and not cartOrderPending
			orderButton.Interactable = enabled
			orderButton.BackgroundColor3 = if enabled then Color3.fromRGB(255, 215, 67) else Color3.fromRGB(210, 205, 201)
		end
		refreshSelection()
		orderButton.Activated:Connect(function()
			if cartOrderPending then return end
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
			local books = 0
			for _, entry in ipairs(entries) do
				if entry.Selected == false then continue end
				books += entry.Quantity
				table.insert(orderItems, {
					Name = entry.Item.Name,
					Quantity = entry.Quantity,
				})
			end
			if #orderItems == 0 then return end
			showDeliveryServices({
				remote = remote, items = orderItems, books = books,
				backName = "Cart", back = renderCartPage,
				onSuccess = function()
					for _, ordered in ipairs(orderItems) do
						local entry = cartItems[ordered.Name]
						if entry then
							entry.Quantity -= ordered.Quantity
							if entry.Quantity <= 0 then cartItems[ordered.Name] = nil end
						end
					end
					saveBookCart()
				end,
			})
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

	local action = Instance.new("TextButton")
	local tutorialTarget = category.Title == "Periodicals"
	action.Name = if tutorialTarget then "OpenPeriodicalsButton" else "OpenCategoryActionButton"
	action:SetAttribute("TutorialAllowedButton", tutorialTarget)
	action.BackgroundColor3 = GREEN
	action.BorderSizePixel = 0
	action.Font = Enum.Font.GothamBold
	action.Text = "Open"
	action.TextColor3 = Color3.new(1, 1, 1)
	action.AnchorPoint = Vector2.new(1, 0.5)
	action.Parent = button
	local actionCorner = Instance.new("UICorner")
	actionCorner.CornerRadius = UDim.new(0, 8)
	actionCorner.Parent = action

	local function openCategory()
		showProducts(category)
	end
	action.Activated:Connect(function()
		if tutorialTarget and player:GetAttribute("TutorialComputerCatalog") == true then
			task.defer(openCategory)
		else
			openCategory()
		end
	end)
	openButton.Activated:Connect(openCategory)
	local function updateCategoryLayout()
		local rowWidth = button.AbsoluteSize.X / computerScreenScale.Scale
		local layoutScale = math.clamp(rowWidth / 500, 0.78, 1)
		local rightColumnWidth = 116 * layoutScale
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
		action.Position = UDim2.new(1, -12 * layoutScale, 0.5, 0)
		action.Size = UDim2.fromOffset(104 * layoutScale, 46 * layoutScale)
		action.TextSize = 13 * layoutScale
	end
	updateCategoryLayout()
	button:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateCategoryLayout)
end

local bookTypes = require(ReplicatedStorage:WaitForChild("BookTypeCatalog")).Types
local function typeName(product)
	if product.PreviewKind == "Magazine" then return "Magazines" end
	if product.PreviewKind == "Newspaper" then return "Newspapers" end
	return product.Name
end

local function setupRobuxUnlock(robux, entry, isPending)
	robux.Name = "RobuxUnlockButton"
	robux.BorderSizePixel = 0
	local layout = Instance.new("UIListLayout", robux)
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.Padding = UDim.new(0, 4)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	local text = Instance.new("TextLabel", robux)
	text.BackgroundTransparency = 1
	text.Size = UDim2.new(0, 0, 1, 0)
	text.AutomaticSize = Enum.AutomaticSize.X
	text.Font = Enum.Font.GothamBold
	text.Text = "Unlock"
	text.TextColor3 = Color3.new(1, 1, 1)
	local icon = Instance.new("ImageLabel", robux)
	icon.LayoutOrder = 1
	icon.BackgroundTransparency = 1
	icon.Image = "rbxasset://textures/ui/common/robux_small.png"
	icon.ScaleType = Enum.ScaleType.Fit
	robux.Activated:Connect(function()
		if entry.PassId and entry.PassId > 0 then
			if not isPending() then
				game:GetService("MarketplaceService"):PromptGamePassPurchase(player, entry.PassId)
			end
			return
		end
		if entry.PassId == 0 or entry.ProductId == 0 then
			showCartFeedback("Robux purchases are not available yet.", true)
			return
		end
		if not isPending() and not player:GetAttribute(entry.Attribute) then
			game:GetService("MarketplaceService"):PromptProductPurchase(player, entry.ProductId)
		end
	end)
	return text, icon
end

local function makeLockedType(product, index, pageTitle, category, entry)
	local row = Instance.new("Frame")
	row.Name = "LockedBookType" .. index
	row.LayoutOrder = index
	row.BackgroundColor3 = PAPER
	row.BorderSizePixel = 0
	row.Size = UDim2.new(1, -8, 0, 100)
	row.Parent = list
	Instance.new("UICorner", row).CornerRadius = UDim.new(0, 11)
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Text = pageTitle or product.Name
	if entry.Yen > 0 and not product.AdditionalProducts then
		label.Text ..= "\n(No titles yet)"
	end
	label.TextColor3 = PLUM
	label.TextWrapped = true
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Font = Enum.Font.GothamBold
	label.Parent = row

	local function makeButton(name, text, color)
		local button = Instance.new("TextButton")
		button.Name = name
		button.AnchorPoint = Vector2.new(1, 0.5)
		button.BackgroundColor3 = color
		button.BorderSizePixel = 0
		button.Font = Enum.Font.GothamBold
		button.Text = text
		button.TextWrapped = true
		button.TextColor3 = Color3.new(1, 1, 1)
		Instance.new("UICorner", button).CornerRadius = UDim.new(0, 8)
		button.Parent = row
		return button
	end
	local free = entry.Yen == 0
	local newspaper = product.PreviewKind == "Newspaper"
	local yen = makeButton(if newspaper then "NewspapersPageButton" elseif free then "FreeUnlockButton" else "YenUnlockButton",
		if free then "Free Unlock" else "Unlock " .. formatYen(entry.Yen), GREEN)
	yen:SetAttribute("TutorialAllowedButton", newspaper)
	local pending = false
	yen.Activated:Connect(function()
		if pending then return end
		pending = true
		local ok, granted, message = pcall(function()
			return ReplicatedStorage:WaitForChild("UnlockBookType", 10):InvokeServer(typeName(product))
		end)
		pending = false
		if not ok or not granted then
			showCartFeedback(message or "Unlock failed. Please try again.", true)
			if newspaper and row.Parent and player:GetAttribute("TutorialComputerCatalog") then
				player:SetAttribute("TutorialCurrentButtonName", yen.Name)
			end
			return
		end
		if row.Parent and currentPageName == "Book Types" then
			showProductDetails(product, category)
		end
	end)
	local robux, text, icon
	if not free then
		robux = makeButton("RobuxUnlockButton", "", PLUM)
		text, icon = setupRobuxUnlock(robux, entry, function() return pending end)
		local changed = player:GetAttributeChangedSignal(entry.Attribute):Connect(function()
			if not pending and row.Parent and player:GetAttribute(entry.Attribute) then showProducts(category) end
		end)
		row.Destroying:Connect(function() changed:Disconnect() end)
	end
	local function resize()
		local width = row.AbsoluteSize.X / computerScreenScale.Scale
		local scale = math.clamp(width / 500, 0.78, 1)
		local column = math.min(190 * scale, math.max(112 * scale, width * 0.52))
		local gap = 8 * scale
		local w = if free then 86 * scale else (column - gap) / 2
		row.Size = UDim2.new(1, -8, 0, 100 * scale)
		label.Position = UDim2.fromOffset(14 * scale, 0)
		label.Size = UDim2.new(1, -(if free then w else column) - 30 * scale, 1, 0)
		label.TextSize = 16 * scale
		yen.Size = UDim2.fromOffset(w, 46 * scale)
		yen.Position = UDim2.new(1, if free then -12 * scale else -(w + gap + 8 * scale), 0.5, 0)
		yen.TextSize = 10 * scale
		if robux then
			robux.Size = yen.Size
			robux.Position = UDim2.new(1, -8 * scale, 0.5, 0)
			text.TextSize = 10 * scale
			icon.Size = UDim2.fromOffset(16 * scale, 16 * scale)
		end
	end
	resize()
	row:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
end

local function makeProductButton(product, index, pageTitle, category)
	local entry = bookTypes[typeName(product)]
	if not player:GetAttribute(entry.Attribute) then
		makeLockedType(product, index, pageTitle, category, entry)
		return
	end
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
	local icon = Instance.new("Frame")
	icon.Name = "ProfilePicture"
	icon.Size = UDim2.fromOffset(68, 68)
	icon.Position = UDim2.fromOffset(10, 9)
	icon.BackgroundColor3 = color:Lerp(PAPER, 0.8)
	icon.BorderSizePixel = 0
	icon.ClipsDescendants = true
	Instance.new("UICorner", icon).CornerRadius = UDim.new(0, 12)
	local head = Instance.new("Frame")
	head.Name = "IconHead"
	head.AnchorPoint = Vector2.new(0.5, 0.5)
	head.Position = UDim2.fromScale(0.5, 0.36)
	head.Size = UDim2.fromScale(0.36, 0.36)
	head.BackgroundColor3 = color
	head.BorderSizePixel = 0
	Instance.new("UICorner", head).CornerRadius = UDim.new(1, 0)
	head.Parent = icon
	local body = Instance.new("Frame")
	body.Name = "IconBody"
	body.AnchorPoint = Vector2.new(0.5, 0)
	body.Position = UDim2.fromScale(0.5, 0.58)
	body.Size = UDim2.fromScale(0.68, 0.56)
	body.BackgroundColor3 = color
	body.BorderSizePixel = 0
	Instance.new("UICorner", body).CornerRadius = UDim.new(1, 0)
	body.Parent = icon
	icon.Parent = parent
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
	if shift == "Day Off" then
		local teal = Color3.fromRGB(32, 153, 132)
		shape(-4, 0, 5, 16, teal)
		shape(4, 0, 5, 16, teal)
	elseif shift == "Night Shift" then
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

local function attendanceDisplay(state)
	if state == "Clocked in" then return "Punched In", GREEN end
	if state == "Off shift" then return "Punched Out", Color3.fromRGB(177, 43, 55) end
	if state == "Day Off" then return state, Color3.fromRGB(17, 114, 100) end
	if state == "Arriving" then return state, Color3.fromRGB(35, 100, 184) end
	return state or "Unassigned", MUTED_INK
end

local function showStaffProfiles(hiring, returnToSection)
	local shiftOrder = {"Morning", "Night Shift", "Day Off"}
	local shiftTimes = {
		Morning = "8 AM - 8 PM",
		["Night Shift"] = "8 PM - 8 AM",
	}
	local function shiftName(shift)
		return if shift == "Morning" then "Morning Shift" else shift
	end
	local function shiftLabel(shift)
		if not shiftTimes[shift] then return "Unassigned" end
		return shiftName(shift) .. "\n" .. shiftTimes[shift]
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
	local placementFailed = false
	local function refreshSummary(staff, candidates, temporary)
		local waiting, unplaced = 0, 0
		for _, employee in ipairs(staff) do
			if employee.attendance == "Loading avatar" then waiting += 1 end
			if employee.attendance == "Waiting for space" then unplaced += 1 end
		end
		local count = 0
		for _, person in ipairs(candidates) do
			if not person.hired then count += 1 end
		end
		status.Text = if hiring then tostring(count) .. " available  •  " .. #staff .. " hired"
			elseif #staff == 0 then "No staff yet. Open Hire to find applicants."
			else "Employees: " .. #staff
		if temporary then status.Text ..= "  •  Studio session only" end
		if placementFailed then
			status.Text ..= "\nStaff placement failed. Reopen Staff to retry."
		elseif waiting > 0 then
			status.Text ..= "\nWaiting for Roblox staff avatars."
		elseif unplaced > 0 then
			status.Text ..= "\nClear floor space for " .. unplaced .. " staff and reopen Staff."
		end
	end
	local unlock = {PassId = 0}
	local updates = {}
	local full, pending = false, false
	local slotCount, buySlots
	if hiring then
		local row = Instance.new("Frame")
		row.Name = "StaffSlots"
		row.BackgroundTransparency = 1
		row.Size = UDim2.new(1, -12, 0, 38)
		local layout = Instance.new("UIListLayout", row)
		layout.FillDirection = Enum.FillDirection.Horizontal
		layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
		layout.VerticalAlignment = Enum.VerticalAlignment.Center
		layout.SortOrder = Enum.SortOrder.LayoutOrder
		layout.Padding = UDim.new(0, 10)
		slotCount = Instance.new("TextLabel", row)
		slotCount.BackgroundTransparency = 1
		slotCount.Size = UDim2.fromOffset(110, 32)
		slotCount.Font = Enum.Font.GothamMedium
		slotCount.TextSize = 13
		slotCount.TextColor3 = INK
		slotCount.Text = ""
		buySlots = Instance.new("TextButton", row)
		buySlots.LayoutOrder = 1
		buySlots.Size = UDim2.fromOffset(166, 34)
		buySlots.BackgroundColor3 = PLUM
		buySlots.Text = ""
		buySlots.Visible = false
		Instance.new("UICorner", buySlots).CornerRadius = UDim.new(0, 8)
		local text, icon = setupRobuxUnlock(buySlots, unlock, function() return pending end)
		text.Text = "Buy More 8 Slots"
		text.TextSize = 14
		icon.Size = UDim2.fromOffset(18, 18)
		status.LayoutOrder = -1
		row.Parent = list
	end
	local function request(action, name, value, page)
		local ok, data, message = pcall(function()
			return remote:InvokeServer(action, name, value)
		end)
		if not (page or status).Parent then return nil end
		if not ok or not data then
			local reason = if ok then message else "Staff service unavailable. Please try again."
			if action == "List" then status.Text = reason else showCartFeedback(reason, true) end
			return nil
		end
		placementFailed = data.placementFailed
		if not page then refreshSummary(data.staff, data.candidates, data.temporary) end
		if hiring and not page then
			full = #data.staff >= data.capacity
			buySlots.Visible = data.capacity < data.maxSlots
			unlock.PassId = data.nextPass
			slotCount.Text = #data.staff .. "/" .. data.capacity .. " slots used"
			for _, update in ipairs(updates) do update() end
		end
		return data
	end
	local data = request("List", if hiring then "Hire" else "Staff")
	if not data then return end
	local punchLabels = {}
	local function updatePunch(employee)
		local line = punchLabels[employee.name]
		if not line or not line.Parent then return end
		local text, color = attendanceDisplay(employee.attendance)
		if employee.attendance == "Clocked in" and employee.activity then
			text = employee.activity
		end
		line:SetAttribute("Attendance", employee.attendance)
		line.Text = text
		line.TextColor3 = color
	end
	if hiring then
		local connection = game:GetService("MarketplaceService").PromptGamePassPurchaseFinished:Connect(function(buyer, id, purchased)
			if buyer == player and purchased and id == unlock.PassId and status.Parent then
				request("List", "Hire")
			end
		end)
		status.Destroying:Once(function() connection:Disconnect() end)
	end
	local profiles = if hiring then data.candidates else data.staff
	local roleColors = {
		Cashier = Color3.fromRGB(20, 117, 65),
		Stocker = Color3.fromRGB(33, 90, 171),
		Assistant = Color3.fromRGB(121, 58, 167),
		Receiver = Color3.fromRGB(173, 73, 9),
	}
	-- Keep the same column boundaries for the header and each employee.
	local columns = {"Employee", "Role", "Hourly", "Shift", "Work Status", "Actions"}
	local edges = {0, 0.21, 0.35, 0.47, 0.66, 0.82, 1}
	local rowHeight = 112
	local function cell(parent, column, key, text, color, bold, height)
		local line = Instance.new("TextLabel")
		line.Name = key
		line.Position = UDim2.new(edges[column], 4, 0, 4)
		line.Size = UDim2.new(edges[column + 1] - edges[column], -8, 0, height - 8)
		line.BackgroundTransparency = 1
		line.Font = if bold then Enum.Font.GothamBold else Enum.Font.GothamMedium
		line.Text = text
		line.TextColor3 = color
		line.TextScaled = true
		line.TextWrapped = true
		Instance.new("UITextSizeConstraint", line).MaxTextSize = 14
		line.Parent = parent
		return line
	end
	local header
	if not hiring and #profiles > 0 then
		status.LayoutOrder = -1
		header = Instance.new("Frame")
		header.Name = "StaffHeader"
		header.Size = UDim2.new(1, -12, 0, 46)
		header.BackgroundColor3 = PLUM
		header.BorderSizePixel = 0
		Instance.new("UICorner", header).CornerRadius = UDim.new(0, 9)
		for column, heading in ipairs(columns) do
			cell(header, column, heading, heading, Color3.new(1, 1, 1), true, 46)
		end
		header.Parent = list
	end
	for index, person in ipairs(profiles) do
		local card = Instance.new("Frame")
		card.Name = (if hiring then "StaffProfile" else "StaffRow") .. index
		card.LayoutOrder = index
		card.Size = UDim2.new(1, -12, 0, if hiring then 150 else rowHeight)
		card.BackgroundColor3 = PAPER
		card.BorderSizePixel = 0
		Instance.new("UICorner", card).CornerRadius = UDim.new(0, 10)
		Instance.new("UIStroke", card).Color = Color3.fromRGB(226, 211, 194)
		if hiring then showStaffPortrait(card, person, roleColors[person.role] or PLUM) end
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
		if hiring then
			label("FullName", person.name, 8, 25, 108, 17, INK, true)
			label("Role", person.role, 34, 21, 108, 14, roleColors[person.role] or PLUM, true)
			if person.age and person.gender then
				label("AgeGender", "Age " .. person.age .. "  •  " .. person.gender, 56, 20, 108, 13, MUTED_INK, false)
			end
			label("Background", person.background, 80, 33, 24, 13, MUTED_INK, false)
			label("Rates", "Hourly: " .. formatYen(person.rate), 114, 28, 24, 14, GREEN, true)
		else
			local name = cell(card, 1, "FullName", person.name, INK, true, rowHeight)
			name.Position = UDim2.new(0, 4, 0, 58)
			name.Size = UDim2.new(edges[2], -8, 0, 36)
			showStaffPortrait(card, person, roleColors[person.role] or PLUM)
			card.ProfilePicture.Size = UDim2.fromOffset(38, 38)
			card.ProfilePicture.Position = UDim2.new(edges[2] / 2, -19, 0, 19)
			cell(card, 2, "Role", person.role, roleColors[person.role] or PLUM, true, rowHeight)
			cell(card, 3, "Rates", formatYen(person.rate), GREEN, false, rowHeight)
			cell(card, 4, "Shift", shiftLabel(person.shift), INK, false, rowHeight)
			punchLabels[person.name] = cell(card, 5, "PunchStatus", "", GREEN, true, rowHeight)
			updatePunch(person)
		end
		local function actionButton(key, text, color, x, y, parent)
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
			button.Parent = parent or card
			return button
		end
		local red = Color3.fromRGB(177, 43, 55)
		local blue = Color3.fromRGB(35, 100, 184)
		local function openShiftPicker()
			if pending or card:FindFirstChild("ShiftPicker") then return end
			local originalShift = if not hiring and card.PunchStatus:GetAttribute("Attendance") == "Day Off"
				then "Day Off" else person.shift
			local headingLabel = card.FullName:Clone()
			local previousScroll = list.CanvasPosition
			local originalSize = card.Size
			local receiver = person.role == "Receiver"
			local compact = not hiring or card.AbsoluteSize.X / computerScreenScale.Scale < 600
			local columnWidth = if compact then 1 else 0.5
			local inset = if compact then 24 else 18
			local descriptionHeight = if hiring then 0 else 88
			local priorityTop = if not hiring then descriptionHeight + 202 elseif compact then 170 else 34
			local limitTop = priorityTop + 136
			local height = limitTop + (if receiver then 158 else 52)
			local panel = Instance.new("Frame")
			panel.Name = "ShiftPicker"
			panel.Size = UDim2.new(1, -12, 0, height)
			panel.BackgroundColor3 = PAPER
			panel.BorderSizePixel = 0
			panel.Active = true
			panel.ZIndex = 5
			Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 10)
			local border = Instance.new("UIStroke")
			border.Color = PINK
			border.Thickness = 2
			border.Parent = panel
			local function closePicker()
				if pending or not panel.Parent then return end
				if hiring then
					card.Size = originalSize
					panel:Destroy()
				else
					returnToSection()
					if currentPageName == "Staff" then list.CanvasPosition = previousScroll end
				end
			end
			if hiring then
				card.Size = UDim2.new(1, -12, 0, height)
				panel.Size = UDim2.fromScale(1, 1)
				panel.Parent = card
			else
				local function showShiftPage()
					if panel.Parent == list then return end
					clearCategoryList()
					currentPageName = "Assign Shift"
					currentPageRenderAction = showShiftPage
					title.Text = currentPageName
					subtitle.Text = person.name .. "  /  " .. person.role
					setNavigation("Staff", closePicker)
					panel.Parent = list
				end
				showShiftPage()
			end
			task.defer(function()
				if not hiring or not panel.Parent then return end
				local top = card.AbsolutePosition.Y - list.AbsolutePosition.Y
				local overflow = top + card.AbsoluteSize.Y - list.AbsoluteWindowSize.Y
				if overflow > 0 or top < 0 then
					list.CanvasPosition += Vector2.new(0, math.min(top, overflow) / computerScreenScale.Scale)
				end
			end)
			headingLabel.Position = UDim2.fromOffset(12, descriptionHeight + 6)
			headingLabel.Size = UDim2.new(1, -24, 0, 24)
			headingLabel.Text = if hiring then "Assign Shift  /  " .. person.name .. " (" .. person.role .. ")"
				else "Schedule"
			if not hiring then
				headingLabel.TextColor3 = blue
				local divider = Instance.new("Frame")
				divider.Name = "SectionDivider"
				divider.Position = UDim2.fromOffset(12, priorityTop - 10)
				divider.Size = UDim2.new(1, -24, 0, 1)
				divider.BackgroundColor3 = Color3.fromRGB(168, 202, 244)
				divider.BorderSizePixel = 0
				divider.ZIndex = 6
				divider.Parent = panel
			end
			headingLabel.ZIndex = 6
			headingLabel.Parent = panel
			local function pickerButton(key, text, color, x, y)
				local button = actionButton(key, text, color, x, y, panel)
				button.ZIndex = 6
				return button
			end
			local selectedShift = originalShift
			local shifts = {}
			local function selectShift(value)
				selectedShift = value
				for key, button in pairs(shifts) do
					button.BackgroundColor3 = if key == selectedShift then blue else Color3.fromRGB(229, 237, 249)
					local mask = button:FindFirstChild("IconMask")
					if mask then mask.BackgroundColor3 = button.BackgroundColor3 end
					button.TextColor3 = if key == selectedShift then Color3.new(1, 1, 1) else INK
				end
			end
			for index, key in ipairs(shiftOrder) do
				local caption = if key == "Day Off" then "Give Day Off     24 game hours" else shiftName(key) .. "     " .. shiftTimes[key]
				local option = pickerButton(key, caption, blue, 0, 0)
				local rowHeight = if hiring then 29 else 34
				option.Position = UDim2.fromOffset(12, descriptionHeight + 34 + (index - 1) * (rowHeight + 4))
				option.Size = UDim2.new(columnWidth, -inset, 0, rowHeight)
				local padding = Instance.new("UIPadding")
				padding.PaddingLeft = UDim.new(0, 40)
				padding.PaddingRight = UDim.new(0, 8)
				padding.Parent = option
				option.TextScaled = true
				Instance.new("UITextSizeConstraint", option).MaxTextSize = 14
				addShiftIcon(option, key)
				shifts[key] = option
				option.Activated:Connect(function()
					if not pending then selectShift(key) end
				end)
			end
			selectShift(selectedShift)

			local function note(key, text, y)
				local line = panel.FullName:Clone()
				line.Name = key
				line.Position = UDim2.fromOffset(12, y)
				line.Text = text
				line.TextColor3 = MUTED_INK
				line.Font = Enum.Font.GothamMedium
				line.Parent = panel
				return line
			end
			if not hiring then
				local descriptions = {
					Cashier = "Handles payments at checkout and helps customers find books.",
					Assistant = "Guides customers to books and returns books from tables to shelves.",
					Stocker = "Stocks shelves from your available book cartons.",
					Receiver = "Takes cartons from the courier, signs for deliveries, and reorders books.",
				}
				local jobSection = Instance.new("Frame")
				jobSection.Name = "JobDescriptionSection"
				jobSection.Position = UDim2.fromOffset(12, 10)
				jobSection.Size = UDim2.new(1, -24, 0, descriptionHeight - 20)
				jobSection.BackgroundColor3 = Color3.fromRGB(255, 240, 245)
				jobSection.BorderSizePixel = 0
				jobSection.ZIndex = 6
				Instance.new("UICorner", jobSection).CornerRadius = UDim.new(0, 8)
				Instance.new("UIStroke", jobSection).Color = PINK
				jobSection.Parent = panel
				local jobHeading = note("JobHeading", person.role .. " Job Description", 6)
				jobHeading.Parent = jobSection
				jobHeading.ZIndex = 7
				jobHeading.Font = Enum.Font.GothamBold
				jobHeading.TextColor3 = PLUM
				local description = note("JobDescription", descriptions[person.role], 29)
				description.Parent = jobSection
				description.ZIndex = 7
				description.Size = UDim2.new(1, -24, 0, 30)
			end
			local orange = Color3.fromRGB(192, 78, 8)
			local function priorityRow(control, offset, height)
				control.Position = UDim2.new(1 - columnWidth, if compact then 12 else 6, 0, priorityTop + offset)
				control.Size = UDim2.new(columnWidth, -inset, 0, height)
			end
			local heading = note("PriorityHeading", if hiring then "Staff Work Priority" else "Work Priority", priorityTop)
			heading.Font = Enum.Font.GothamBold
			heading.TextColor3 = orange
			priorityRow(heading, 0, 22)
			local hintText = if receiver then "Receivers place cartons on the ground for Stockers."
				elseif person.role == "Stocker" then "Stockers only stock shelves from received cartons."
				else "Staff will do the other task when the first choice is unavailable."
			local hint = note("Hint", hintText, priorityTop)
			priorityRow(hint, 102, 28)
			local options = {}
			local selectedPriority = person.priority
			local function selectPriority(value)
				selectedPriority = value
				for option, control in pairs(options) do
					local chosen = option == value
					control.BackgroundColor3 = if chosen then orange else Color3.fromRGB(255, 234, 211)
					control.TextColor3 = if chosen then Color3.new(1, 1, 1) else INK
					local default = if option == person.priorities[1] then " (Default)" else ""
					local source = if option == "Stocking Books" then " from Cartons"
						elseif option == "Returning Books" then " from Tables" else ""
					control.Text = (if chosen then utf8.char(0x2713) .. "  " else "") .. "Prioritize " .. option .. source .. default
				end
			end
			for i, option in ipairs(person.priorities) do
				local control = pickerButton("Priority" .. i, "", orange, 0, 0)
				priorityRow(control, 25 + (i - 1) * 39, 34)
				control.TextScaled = true
				Instance.new("UITextSizeConstraint", control).MaxTextSize = 14
				options[option] = control
				control.Activated:Connect(function()
					if not pending then selectPriority(option) end
				end)
			end
			selectPriority(selectedPriority)
			local save = pickerButton("Save", "Save", GREEN, -92, height - 46)
			local cancel = pickerButton("Cancel", "Cancel", MUTED_INK, -180, height - 46)
			local amount, displayedBalance, editingLimit
			local function readLimit()
				if not amount or amount.Text == "" then return nil end
				local digits = amount.Text:gsub(",", "")
				local value = tonumber(digits)
				if not digits:match("^%d+$") or not value or value > 9007199254740991
					or (amount.Text ~= digits and YEN_SYMBOL .. amount.Text ~= formatYen(value)) then
					return false
				end
				return value
			end
			if receiver then
				note("LimitLabel", "8-hour shift limit", limitTop)
				amount = Instance.new("TextBox")
				amount.Name = "SpendLimit"
				amount.Position = UDim2.new(0.5, -78, 0, limitTop + 28)
				amount.Size = UDim2.fromOffset(156, 38)
				amount.BackgroundColor3 = Color3.new(1, 1, 1)
				amount.Font = Enum.Font.GothamBold
				amount.TextColor3 = INK
				amount.TextSize = 16
				amount.ClipsDescendants = true
				amount.ClearTextOnFocus = false
				amount.PlaceholderText = "Min. " .. YEN_SYMBOL .. "5,000"
				amount.Text = if person.spendLimit then formatYen(person.spendLimit):sub(#YEN_SYMBOL + 1) else ""
				amount.ZIndex = 6
				Instance.new("UICorner", amount).CornerRadius = UDim.new(0, 8)
				local outline = Instance.new("UIStroke", amount)
				outline.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
				outline.Color = Color3.fromRGB(226, 211, 194)
				amount.Parent = panel
				displayedBalance = amount.Text
				local balance = note("ShiftBalance", "", limitTop + 72)
				balance.TextScaled = true
				local model
				local function refreshBalance()
					if not panel.Parent then return end
					local working = model and model:GetAttribute("ClockedIn")
					local spent = working and model:GetAttribute("ShiftSpent") or 0
					local cap = (model and model:GetAttribute("SpendLimit")) or person.spendLimit
					local edited = editingLimit or amount.Text ~= displayedBalance
					if not edited and not pending and not amount:IsFocused() then
						displayedBalance = if cap then formatYen(math.max(0, cap - spent)):sub(#YEN_SYMBOL + 1) else ""
						if amount.Text ~= displayedBalance then amount.Text = displayedBalance end
					end
					local input = readLimit()
					local replacing = edited and input ~= cap
					local label = if edited then "New shift limit" elseif working then "Remaining balance" else "8-hour shift limit"
					panel.LimitLabel.Text = label
					if edited and (not input or input < 5000) then
						balance.Text = receiverLimitWarning
						return
					end
					local total = if replacing then input else cap
					local totalText = formatYen(total)
					if working then
						local prefix = if replacing then "After save: spent " .. formatYen(0) else "Spent " .. formatYen(spent)
						balance.Text = prefix .. "  /  Shift limit " .. totalText
					else
						balance.Text = "Next shift " .. totalText
					end
				end
				amount:GetPropertyChangedSignal("Text"):Connect(refreshBalance)
				-- Show the actual cap while editing, even when the balance is lower.
				amount.Focused:Connect(function()
					if not editingLimit and amount.Text == displayedBalance then
						local cap = (model and model:GetAttribute("SpendLimit")) or person.spendLimit
						editingLimit = true
						amount.Text = if cap then formatYen(cap):sub(#YEN_SYMBOL + 1) else ""
						amount.CursorPosition = #amount.Text + 1
						amount.SelectionStart = 1
						refreshBalance()
					end
				end)
				amount.FocusLost:Connect(function()
					local cap = (model and model:GetAttribute("SpendLimit")) or person.spendLimit
					if readLimit() == cap then
						editingLimit = false
						displayedBalance = amount.Text
					end
					refreshBalance()
				end)
				-- Rebind when a new shift spawns a different rig. Purchases update immediately.
				task.spawn(function()
					local connection
					refreshBalance()
					while panel.Parent do
						local land = workspace:FindFirstChild("LandLayout")
						local plot = land and land:FindFirstChild("Land1Plot" .. tostring(player:GetAttribute("ClaimedPlot")))
						local folder = plot and plot:FindFirstChild("BookstoreStaff")
						local current = folder and folder:FindFirstChild(person.name)
						if current ~= model then
							if connection then connection:Disconnect() end
							model = current
							connection = model and model.AttributeChanged:Connect(function(key)
								if key == "ShiftSpent" or key == "SpendLimit" or key == "ClockedIn" then refreshBalance() end
							end)
							refreshBalance()
						end
						task.wait(0.5)
					end
					if connection then connection:Disconnect() end
				end)
				for _, direction in ipairs({-1, 1}) do
					local step = pickerButton(if direction < 0 then "Minus" else "Plus",
						if direction < 0 then utf8.char(0x2212) else "+", PLUM, 0, 0)
					step.Position = UDim2.new(0.5, direction * 106 - 20, 0, limitTop + 28)
					step.Size = UDim2.fromOffset(40, 38)
					step.TextSize = 21
					step.Activated:Connect(function()
						if pending then return end
						local limit = readLimit()
						if limit == false then
							showCartFeedback(receiverLimitWarning, true)
							return
						end
						-- Step the configured limit because saving a change starts a fresh budget.
						if not editingLimit and amount.Text == displayedBalance then
							limit = (model and model:GetAttribute("SpendLimit")) or person.spendLimit
						end
						local nextLimit = math.min((limit or 0) + direction * 5000, 9007199254740991)
						if nextLimit < 5000 then
							showCartFeedback(receiverLimitWarning, true)
							return
						end
						editingLimit = true
						amount.Text = formatYen(nextLimit):sub(#YEN_SYMBOL + 1)
						refreshBalance()
					end)
				end
			end
			cancel.Activated:Connect(function()
				if pending then return end
				closePicker()
				if hiring then showCartFeedback(person.name .. " hired. Assign a shift later in Staff.") end
			end)
			save.Activated:Connect(function()
				if pending then return end
				local limit = readLimit()
				local replacing = amount and (editingLimit or amount.Text ~= displayedBalance)
				if replacing and (not limit or limit < 5000) then
					showCartFeedback(receiverLimitWarning, true)
					return
				end
				pending = true
				save.Text = "Saving..."
				-- Omit an unchanged schedule so a preference edit never restarts or cancels a day off.
				local result = request("AssignShift", person.name, {
					shift = if selectedShift ~= originalShift then selectedShift else nil,
					priority = selectedPriority,
					spendLimit = limit,
					balanceEdit = if replacing then "Replace" else "Unchanged",
				}, panel)
				pending = false
				if not panel.Parent then return end
				save.Text = "Save"
				if not result then return end
				for _, employee in ipairs(result.staff) do
					if employee.name == person.name then
						person.shift = employee.shift
						person.priority = employee.priority
						person.spendLimit = employee.spendLimit
					end
				end
				closePicker()
				if selectedShift ~= originalShift and selectedShift == "Day Off" then
					showCartFeedback(person.name .. " has the next 24 game hours off.")
				elseif not person.shift then
					showCartFeedback("Preferences saved. " .. person.name .. " still needs a shift.")
				else
					showCartFeedback(person.name .. "  /  " .. person.shift .. "  /  " .. person.priority)
				end
			end)
		end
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
				button.Text = if person.hired then "Hired" elseif full then "Slot Full" else "Hire"
				button.Interactable = not full and not person.hired
				button.BackgroundColor3 = if button.Interactable then GREEN else MUTED_INK
			end
			table.insert(updates, updateButton)
			updateButton()
			button.Activated:Connect(function()
				if pending or full or person.hired then return end
				pending = true
				button.Text = "Hiring…"
				local result = request("Hire", person.name)
				pending = false
				if not status.Parent then return end
				if result then
					person.hired = true
					openShiftPicker()
				end
				updateButton()
			end)
			button.Parent = card
		else
			local assignShift = actionButton("AssignShift", "Assign Shift", blue, 0, 0)
			local fire = actionButton("FireButton", "Fire", red, 0, 0)
			for number, button in ipairs({assignShift, fire}) do
				button.Position = UDim2.new(edges[6], 3, 0, 16 + (number - 1) * 44)
				button.Size = UDim2.new(1 - edges[6], -10, 0, 36)
				button.TextScaled = true
				Instance.new("UITextSizeConstraint", button).MaxTextSize = 14
			end
			local details = Instance.new("TextButton")
			details.Name = "ToggleProfile"
			details.Size = UDim2.new(edges[2], 0, 0, rowHeight)
			details.BackgroundTransparency = 1
			details.Text = "+"
			details.Font = Enum.Font.GothamBold
			details.TextSize = 17
			details.TextColor3 = PLUM
			details.TextXAlignment = Enum.TextXAlignment.Right
			details.Parent = card
			local bio = if person.age and person.gender then "Age " .. person.age .. "  •  " .. person.gender .. "  •  " else ""
			label("Background", bio .. (person.background or ""), rowHeight, 42, 24, 13, MUTED_INK, false)
			card.Background.Visible = false
			local cancel = actionButton("Cancel", "Cancel", MUTED_INK, -180, rowHeight)
			local confirm = actionButton("Confirm", "Confirm", red, -92, rowHeight)
			label("ActionPrompt", "Fire " .. person.name .. "?", rowHeight, 36, 198, 14, red, true)
			local function expand(active)
				card.Background.Visible = active
				details.Text = if active then "−" else "+"
				card.Size = UDim2.new(1, -12, 0, rowHeight + (if active then 48 else 0))
			end
			details.Activated:Connect(function()
				if not pending and not confirm.Visible and not card:FindFirstChild("ShiftPicker") then
					expand(not card.Background.Visible)
				end
			end)
			local function confirming(active)
				expand(false)
				if active then card.Size = UDim2.new(1, -12, 0, rowHeight + 46) end
				fire.Visible = not active
				assignShift.Visible = not active
				card.ActionPrompt.Visible = active
				cancel.Visible = active
				confirm.Visible = active
				confirm.Text = "Confirm"
			end
			confirming(false)
			assignShift.Activated:Connect(function()
				if not confirm.Visible then openShiftPicker() end
			end)
			fire.Activated:Connect(function()
				if not pending and not card:FindFirstChild("ShiftPicker") then
					confirming(true)
				end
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
					punchLabels[person.name] = nil
					card:Destroy()
					if #result.staff == 0 and header then header:Destroy() end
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
			while status.Parent and next(punchLabels) do
				task.wait(1)
				if not status.Parent or not next(punchLabels) then break end
				if pending then continue end
				local ok, staff = pcall(function() return remote:InvokeServer("Payroll") end)
				if ok and staff and not pending and status.Parent then
					refreshSummary(staff, data.candidates, data.temporary)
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
						row[5].Text, row[5].TextColor3 = attendanceDisplay(employee.attendance)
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
				showStaffProfiles(name == "Hire", openSection)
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
	subtitle.Text = "Claim spaces in order, starting with Space 2."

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
				local available = spaceNumber == progress + 2
				spaceButtonLabels[spaceNumber].Text = if claimed
					then "Space " .. spaceNumber .. " — Claimed"
					elseif available then "Claim Space " .. spaceNumber .. "  ·  " .. formatYen(claimPrices[spaceNumber])
					else "Space " .. spaceNumber .. "  ·  " .. formatYen(claimPrices[spaceNumber])
						.. "\nClaim Space " .. (spaceNumber - 1) .. " first."
				spaceButtonMaps[spaceNumber].Visible = available
				spaceButtonIcons[spaceNumber].Text = if claimed then "✓" elseif available then "📍" else "🔒"
				spaceButtonIcons[spaceNumber].TextColor3 = if claimed then GREEN
					elseif available then Color3.fromRGB(241, 74, 77) else MUTED_INK
				button.Active = available
				button.Interactable = available
				button.Selectable = available
				button.AutoButtonColor = available
				spaceButtonLabels[spaceNumber].TextColor3 = if available then INK else MUTED_INK
			end
		end
	end
	refreshPlotSpaceButtons()
	applyTutorialInputLock()
end

do
	local function refreshVehicles()
		if currentPageName == "Delivery Services" and not cartOrderPending then currentPageRenderAction() end
	end
	for _, attribute in ipairs({"ArrivedVehicle", "DepartingVehicle"}) do
		player:GetAttributeChangedSignal(attribute):Connect(refreshVehicles)
	end
	for _, service in ipairs(require(ReplicatedStorage:WaitForChild("DeliveryServices"))) do
		if service.Attribute then player:GetAttributeChangedSignal(service.Attribute):Connect(refreshVehicles) end
	end
end

showDeliveryServices = function(order)
	local services = require(ReplicatedStorage:WaitForChild("DeliveryServices"))
	local busy = {}
	for _, record in ipairs(deliveryOrders) do
		local stage = record.Status
		if record.Method then
			if stage == "Preparing" or stage == "Queued" then
				busy[record.Method] = stage
			elseif stage == "In Transit" then
				busy[record.Method] = "On Its Way"
			elseif stage == "Arrived" or stage == "Unloading" or stage == "Needs to Sign" then
				busy[record.Method] = stage
			end
		end
	end
	local arrived = player:GetAttribute("ArrivedVehicle")
	local leaving = player:GetAttribute("DepartingVehicle")
	if arrived then busy[arrived] = "Arrived" end
	if leaving then busy[leaving] = "Leaving" end
	local colors = {
		Available = GREEN,
		Unavailable = MUTED_INK,
		Preparing = statusColors.Preparing,
		Queued = statusColors.Queued,
		["On Its Way"] = statusColors["In Transit"],
		Arrived = statusColors.Arrived,
		Unloading = statusColors.Unloading,
		["Needs to Sign"] = statusColors["Needs to Sign"],
		Leaving = Color3.fromRGB(180, 87, 27),
	}
	local cartons, recommended
	if order then
		local capacity = order.remote:GetAttribute("BooksPerCarton")
		if not capacity then
			showOrderWarning("Delivery information is loading. Try again.")
			return
		end
		cartons = math.ceil(order.books / capacity)
		for _, service in ipairs(services) do
			if not busy[service.name] and cartons <= service.cartons and (not service.key or player:GetAttribute(service.Attribute)) then
				recommended = service
				break
			end
		end
		if cartons > services[#services].cartons then
			showOrderWarning("Maximum " .. services[#services].cartons .. " cartons per delivery. Split your order.")
			return
		end
	end
	clearCategoryList()
	currentPageName = "Delivery Services"
	title.Text = currentPageName
	currentPageRenderAction = function() showDeliveryServices(order) end
	if order then
		setNavigation(order.backName, order.back)
		subtitle.Text = string.format("%d books | %d carton%s | Choose a vehicle to place your order",
			order.books, cartons, if cartons == 1 then "" else "s")
	else
		setNavigation("Plot", showPlotPage)
		subtitle.Text = "One-time vehicle unlocks | No delivery fees | Times in game hours"
	end
	listLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	local edges = {0, .115, .29, .39, .515, .595, .765, 1}
	local function makeRow(name, index)
		local row = Instance.new("Frame")
		row.Name = name
		row.LayoutOrder = index
		row.Size = UDim2.new(1, -12, 0, if index == 0 then 34 else 86)
		row.BackgroundColor3 = if index == 0 then PLUM elseif index % 2 == 1 then PAPER else CREAM
		row.BorderSizePixel = 0
		Instance.new("UICorner", row).CornerRadius = UDim.new(0, 9)
		row.Parent = list
		return row
	end
	local function cell(row, column, value, color, size)
		local label = Instance.new("TextLabel")
		label.Name = "Column" .. column
		label.Position = UDim2.new(edges[column], 3, 0, 3)
		label.Size = UDim2.new(edges[column+1] - edges[column], -6, 1, -6)
		label.BackgroundTransparency = 1
		label.Font = Enum.Font.GothamBold
		label.TextColor3 = color
		label.TextScaled = true
		label.Text = value
		Instance.new("UITextSizeConstraint", label).MaxTextSize = size or 15
		label.Parent = row
		return label
	end
	local white = Color3.new(1, 1, 1)
	local header = makeRow("DeliveryHeader", 0)
	for i, titleText in ipairs({"Vehicle", "Type", "Carton\nQty", "Delivery\nTime", "Fee", "Status", "Actions"}) do
		cell(header, i, titleText, white, 14)
	end
	for index, service in ipairs(services) do
		local row = makeRow(service.name, index)
		local icon = cell(row, 1, service.icon, PLUM, 32)
		local factory = service.preview and ReplicatedStorage:FindFirstChild(service.preview)
		local furniture = workspace:FindFirstChild("Furnitures")
		local bike = not service.preview and furniture and furniture:FindFirstChild("Japanese Bike")
		local model = if factory then require(factory)(nil, nil, service) elseif bike then bike:Clone() else nil
		if model and model:IsA("Model") then
			local collider = model:FindFirstChild("BikeDisplayCollider")
			if collider then collider:Destroy() end
			local preview = Instance.new("ViewportFrame")
			preview.BackgroundTransparency = 1
			preview.Size = UDim2.fromScale(1, 1)
			local camera = Instance.new("Camera")
			camera.FieldOfView = 34
			local bounds, size = model:GetBoundingBox()
			local function frameVehicle()
				local pixels = preview.AbsoluteSize
				local aspect = math.clamp(pixels.X / math.max(1, pixels.Y), .25, 1)
				local distance = size.Magnitude * 1.8 / aspect
				camera.CFrame = CFrame.lookAt(bounds.Position + Vector3.new(14, 8, -16).Unit * distance, bounds.Position)
			end
			preview:GetPropertyChangedSignal("AbsoluteSize"):Connect(frameVehicle)
			camera.Parent = preview
			preview.CurrentCamera = camera
			model.Parent = preview
			icon.Text = ""
			preview.Parent = icon
			frameVehicle()
		end
		cell(row, 2, service.name, INK)
		cell(row, 3, tostring(service.cartons), PLUM, 18)
		cell(row, 4, service.minutes .. " min", INK)
		cell(row, 5, formatYen(0), INK)
		local owned = not service.key or player:GetAttribute(service.Attribute) == true
		local fits = not order or cartons <= service.cartons
		local active = busy[service.name]
		local available = owned and fits and not active
		local status = active or (if available then "Available" else "Unavailable")
		cell(row, 6, status, colors[status], 14)
		local actions = cell(row, 7, "", PLUM)
		local function action(text, color, offset)
			local button = Instance.new("TextButton")
			button.Position = UDim2.new(0, 0, .5, offset - 17)
			button.Size = UDim2.new(1, -4, 0, 34)
			button.BackgroundColor3 = color
			button.TextColor3 = white
			button.Font = Enum.Font.GothamBold
			button.TextScaled = true
			button.Text = text
			Instance.new("UITextSizeConstraint", button).MaxTextSize = 14
			Instance.new("UICorner", button).CornerRadius = UDim.new(0, 8)
			button.Parent = actions
			return button
		end
		if not owned then
			local pending = false
			if service.Yen then
				local buy = action("Unlock " .. formatYen(service.Yen), GREEN, -19)
				buy.Activated:Connect(function()
					if pending or not buy.Interactable then return end
					pending = true
					buy.Interactable = false
					buy.Text = "Unlocking..."
					local ok, success, reason = pcall(function()
						return ReplicatedStorage:WaitForChild("UnlockBookType", 10):InvokeServer(service.key)
					end)
					pending = false
					if buy.Parent then
						buy.Interactable = true
						buy.Text = "Unlock " .. formatYen(service.Yen)
						if not ok or not success then showOrderWarning(reason or "Unlock failed. Try again.") end
					end
				end)
			end
			local robux = action("", PLUM, if service.Yen then 19 else 0)
			local text, symbol = setupRobuxUnlock(robux, service, function() return pending end)
			local function resizeUnlock()
				local scale = math.clamp(row.AbsoluteSize.X / computerScreenScale.Scale / 500, .78, 1)
				text.TextSize = 10 * scale
				symbol.Size = UDim2.fromOffset(16 * scale, 16 * scale)
			end
			resizeUnlock()
			row:GetPropertyChangedSignal("AbsoluteSize"):Connect(resizeUnlock)
		elseif not order then
			actions.Text = if service.key then "Unlocked" else "Free"
		else
			local caption = if not fits then "Too small" elseif active then "Busy" else "Place order"
			local button = action(caption, if available then PLUM else MUTED_INK, 0)
			button.Name = if service == recommended then "RecommendedDeliveryButton" else "DeliveryButton"
			button:SetAttribute("TutorialAllowedButton", service == recommended)
			button.Interactable = available
			button.Activated:Connect(function()
				if not available or cartOrderPending then return end
				cartOrderPending = true
				button.Text = "Ordering..."
				local ok, success, message = pcall(function()
					return order.remote:InvokeServer(order.items, order.quantity, service.name)
				end)
				cartOrderPending = false
				if not ok or not success then
					if currentPageName == "Delivery Services" then currentPageRenderAction() end
					-- PlotClaimUi keeps this warning visible until the curb clears.
					if ok and message == "Clear space beside the delivery vehicle." then return end
					showOrderWarning(if ok then message or "Order failed." else "Order failed. Try again.")
					return
				end
				if order.onSuccess then order.onSuccess() end
				orderAccepted()
			end)
		end
	end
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
	layout.CellPadding = UDim2.fromOffset(10, 10)
	layout.CellSize = UDim2.new(1/3, -7, 0, 120)
	layout.FillDirectionMaxCells = 3
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = grid
	makeHomeAppButton("HR", "👔", "HR", "Manage staff", 1, showHRPage).Parent = grid
	makeHomeAppButton("ExpandPlot", "🗺️", "Expand Plot", "Claim more space", 2, showExpandPlotPage).Parent = grid
	makeHomeAppButton("DeliveryServices", "🚚", "Delivery Services", "Compare and unlock vehicles", 3, function() showDeliveryServices() end).Parent = grid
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

showProducts = function(category)
	orderPanel.Visible = false
	title.Text = "Book Types"
	currentPageName = "Book Types"
	currentPageRenderAction = function()
		showProducts(category)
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
		showProducts(category)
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
	elseif product.AdditionalProducts then
		for _, item in ipairs(product.AdditionalProducts) do addThumbnail(item) end
	end
	if #thumbnailItems == 0 then
		local empty = Instance.new("TextLabel", detailPage)
		empty.BackgroundTransparency = 1
		empty.Size = UDim2.new(1, 0, 0, 72)
		empty.Text = "No titles available yet."
		empty.Font = Enum.Font.GothamMedium
		empty.TextColor3 = MUTED_INK
		empty.TextSize = 15
		applyTutorialInputLock()
		return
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

		if (item.PreviewName or item.BlankCover) and not item.ImageAssetId then
			showBookPreview(imageBox, item)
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
		addStockLabel(card, item)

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
		local cardHeight = imageHeight + nameHeight + 126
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
end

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
