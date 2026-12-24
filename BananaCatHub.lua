--[[ BANANACAT HUB v1.2 ]]

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local old = playerGui:FindFirstChild("BananaCatHub")
if old then old:Destroy() end

local C = {
	Bg = Color3.fromRGB(20, 21, 27),
	Header = Color3.fromRGB(30, 31, 40),
	Card = Color3.fromRGB(33, 35, 45),
	Button = Color3.fromRGB(50, 52, 66),
	Gold = Color3.fromRGB(255, 196, 61),
	Green = Color3.fromRGB(55, 165, 95),
	Red = Color3.fromRGB(190, 62, 62),
	White = Color3.fromRGB(244, 244, 246),
	Gray = Color3.fromRGB(150, 152, 166),
}

-- UI helpers
local function make(class, props, parent)
	local o = Instance.new(class)
	if parent and o:IsA("GuiObject") then
		o.LayoutOrder = #parent:GetChildren()
	end
	for k, v in pairs(props) do o[k] = v end
	o.Parent = parent
	return o
end

local function corner(o, r)
	make("UICorner", { CornerRadius = UDim.new(0, r or 8) }, o)
end

local function list(o, gap)
	make("UIListLayout", {
		Padding = UDim.new(0, gap),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, o)
end

local function tween(o, props)
	TweenService:Create(o, TweenInfo.new(0.15), props):Play()
end

local function text(parent, str, props)
	local label = make("TextLabel", {
		Size = UDim2.new(1, 0, 0, 18),
		BackgroundTransparency = 1,
		Text = str,
		TextColor3 = C.White,
		Font = Enum.Font.GothamMedium,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
	}, parent)
	for k, v in pairs(props or {}) do label[k] = v end
	return label
end

local function button(parent, str, size, color, callback)
	local b = make("TextButton", {
		Size = size or UDim2.new(1, 0, 0, 30),
		BackgroundColor3 = color or C.Button,
		BorderSizePixel = 0,
		Text = str,
		TextColor3 = C.White,
		Font = Enum.Font.GothamBold,
		TextSize = 12,
	}, parent)
	corner(b, 7)
	if callback then b.Activated:Connect(callback) end
	return b
end

-- Window
local gui = make("ScreenGui", {
	Name = "BananaCatHub",
	ResetOnSpawn = false,
	DisplayOrder = 100,
}, playerGui)

local connections = {}
local function connect(signal, fn)
	table.insert(connections, signal:Connect(fn))
end

local main = make("Frame", {
	Size = UDim2.fromOffset(440, 300),
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	BackgroundColor3 = C.Bg,
	BorderSizePixel = 0,
}, gui)
corner(main, 12)
make("UIStroke", { Color = C.Gold, Thickness = 1.5, Transparency = 0.3 }, main)

-- Fit small screens
local scale = make("UIScale", {}, main)
local camera = workspace.CurrentCamera
local function fit()
	local v = camera.ViewportSize
	scale.Scale = math.min(1, (v.X - 24) / 440, (v.Y - 24) / 300)
end
connect(camera:GetPropertyChangedSignal("ViewportSize"), fit)
fit()

local header = make("Frame", {
	Size = UDim2.new(1, 0, 0, 44),
	BackgroundColor3 = C.Header,
	BorderSizePixel = 0,
	Active = true,
}, main)
corner(header, 12)
text(header, "🍌 BananaCat Hub", {
	Position = UDim2.fromOffset(14, 0),
	Size = UDim2.new(1, -100, 1, 0),
	TextColor3 = C.Gold,
	Font = Enum.Font.GothamBold,
	TextSize = 16,
})

local opener = button(gui, "🍌", UDim2.fromOffset(44, 44), C.Header)
opener.Position = UDim2.new(0, 12, 0.5, -22)
opener.TextSize = 22
opener.Visible = false

local function setVisible(visible)
	main.Visible = visible
	opener.Visible = not visible
end
opener.Activated:Connect(function() setVisible(true) end)

local minimize = button(header, "–", UDim2.fromOffset(30, 28), C.Button, function()
	setVisible(false)
end)
minimize.Position = UDim2.new(1, -74, 0, 8)

local close = button(header, "X", UDim2.fromOffset(30, 28), C.Red, function()
	gui:Destroy()
end)
close.Position = UDim2.new(1, -40, 0, 8)

-- Dragging
local dragInput, dragStart, startPosition
header.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch then
		dragInput, dragStart, startPosition = input, input.Position, main.Position
	end
end)
connect(UIS.InputChanged, function(input)
	if dragInput and (input == dragInput
		or input.UserInputType == Enum.UserInputType.MouseMovement) then
		local d = input.Position - dragStart
		main.Position = startPosition + UDim2.fromOffset(d.X, d.Y)
	end
end)
connect(UIS.InputEnded, function(input)
	if input == dragInput
		or input.UserInputType == Enum.UserInputType.MouseButton1 then
		dragInput = nil
	end
end)
connect(UIS.InputBegan, function(input, processed)
	if not processed and input.KeyCode == Enum.KeyCode.RightShift then
		setVisible(not main.Visible)
	end
end)

-- Sidebar and pages
local sidebar = make("Frame", {
	Position = UDim2.fromOffset(8, 52),
	Size = UDim2.new(0, 96, 1, -60),
	BackgroundTransparency = 1,
}, main)
list(sidebar, 6)

local pages = {}

local function showTab(name)
	for key, item in pairs(pages) do
		local active = key == name
		item.page.Visible = active
		tween(item.tab, {
			BackgroundColor3 = active and C.Gold or C.Card,
			TextColor3 = active and C.Bg or C.Gray,
		})
	end
end

local function createPage(name)
	local page = make("ScrollingFrame", {
		Position = UDim2.fromOffset(112, 52),
		Size = UDim2.new(1, -120, 1, -60),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 3,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		Visible = false,
	}, main)
	list(page, 8)
	local tab = button(sidebar, name, UDim2.new(1, 0, 0, 34), C.Card, function()
		showTab(name)
	end)
	pages[name] = { page = page, tab = tab }
	return page
end

local function section(page, title)
	local card = make("Frame", {
		Size = UDim2.new(1, -8, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = C.Card,
		BorderSizePixel = 0,
	}, page)
	corner(card, 9)
	list(card, 6)
	make("UIPadding", {
		PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 9),
		PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10),
	}, card)
	text(card, title, { TextColor3 = C.Gold, Font = Enum.Font.GothamBold, TextSize = 13 })
	return card
end

local function row(card, name)
	local label = text(card, name, { TextColor3 = C.Gray })
	return text(label, "-", {
		Position = UDim2.fromScale(0.4, 0),
		Size = UDim2.fromScale(0.6, 1),
		TextXAlignment = Enum.TextXAlignment.Right,
	})
end

local mainPage = createPage("Main")
local combatPage = createPage("Combat")
local settingsPage = createPage("Settings")

-- Main page
local info = section(mainPage, "Player")
local nameValue = row(info, "Name")
local healthValue = row(info, "Health")
local speedValue = row(info, "Walk speed")
nameValue.Text = player.Name

button(info, "Print to Output", nil, nil, function()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		print("Player:", player.Name)
		print("Health:", humanoid.Health)
		print("WalkSpeed:", humanoid.WalkSpeed)
	end
end)

button(section(mainPage, "Shortcuts"), "Open Combat", nil, nil, function()
	showTab("Combat")
end)

-- Monster detection: any living NPC with a Humanoid
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local humanoids = {}
local function track(o)
	if o:IsA("Humanoid") then humanoids[o] = true end
end
for _, o in ipairs(workspace:GetDescendants()) do track(o) end
connect(workspace.DescendantAdded, track)

local function scanMonsters()
	local character = player.Character
	local myRoot = character and character:FindFirstChild("HumanoidRootPart")
	local results = {}
	for humanoid in pairs(humanoids) do
		local model = humanoid.Parent
		if not model or not humanoid:IsDescendantOf(workspace) then
			humanoids[humanoid] = nil
		elseif myRoot and model:IsA("Model") and humanoid.Health > 0
			and not Players:GetPlayerFromCharacter(model) then
			local root = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart
			if root then
				table.insert(results, {
					Model = model,
					Name = model.Name,
					HP = math.floor(humanoid.Health),
					Distance = math.floor((root.Position - myRoot.Position).Magnitude),
				})
			end
		end
	end
	table.sort(results, function(x, y) return x.Distance < y.Distance end)
	return results
end

-- Combat page
local selected, selectedName = nil, nil
local farm = section(combatPage, "Farm")
local selectedValue = row(farm, "Selected")
local statusValue = row(farm, "Status")
local farmButton = button(farm, "Farm monster")

farmButton.Activated:Connect(function()
	local remote = ReplicatedStorage:FindFirstChild("BananaFarm")
	if not remote then
		statusValue.Text = "Server script missing"
	elseif player:GetAttribute("Farming") then
		remote:FireServer("stop")
	elseif selected and selected.Parent then
		remote:FireServer("start", selected)
	else
		statusValue.Text = "Select a monster"
	end
end)

local function showFarming()
	local on = player:GetAttribute("Farming") == true
	farmButton.Text = on and "Stop farming" or "Farm monster"
	farmButton.BackgroundColor3 = on and C.Green or C.Button
	statusValue.Text = on and "Farming" or "Idle"
end
connect(player:GetAttributeChangedSignal("Farming"), showFarming)
showFarming()

local listCard = section(combatPage, "Monsters (tap to select)")
local emptyLabel = text(listCard, "No monsters found", { TextColor3 = C.Gray })
local entries = {}

local function refreshList()
	local monsters = scanMonsters()
	emptyLabel.Visible = #monsters == 0
	selectedValue.Text = selectedName or "None"

	for i, data in ipairs(monsters) do
		local entry = entries[i]
		if not entry then
			entry = {}
			entry.button = button(listCard, "", UDim2.new(1, 0, 0, 28))
			entry.button.Activated:Connect(function()
				selected, selectedName = entry.model, entry.model.Name
				refreshList()
			end)
			entries[i] = entry
		end
		entry.model = data.Model
		entry.button.Visible = true
		entry.button.Text = string.format("%s  HP %d  %d studs", data.Name, data.HP, data.Distance)
		entry.button.BackgroundColor3 = data.Model == selected and C.Green or C.Button
	end
	for i = #monsters + 1, #entries do
		entries[i].button.Visible = false
	end
end

-- Settings page
local window = section(settingsPage, "Window")
button(window, "Hide hub (RightShift)", nil, nil, function() setVisible(false) end)
button(window, "Close hub", nil, C.Red, function() gui:Destroy() end)

-- Update 4 times per second
local elapsed = 0
connect(RunService.Heartbeat, function(dt)
	elapsed = elapsed + dt
	if elapsed < 0.25 then return end
	elapsed = 0

	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	healthValue.Text = humanoid
		and string.format("%d/%d", math.floor(humanoid.Health), math.floor(humanoid.MaxHealth)) or "-"
	speedValue.Text = humanoid and tostring(math.floor(humanoid.WalkSpeed)) or "-"

	if pages.Combat.page.Visible then
		refreshList()
	end
end)

gui.Destroying:Connect(function()
	for _, connection in ipairs(connections) do
		connection:Disconnect()
	end
end)

showTab("Main")
