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

button(section(mainPage, "Shortcuts"), "Open Monster Scanner", nil, nil, function()
	showTab("Combat")
end)

-- Monster scanner logic
local scannerEnabled = false
local nearestMonster = nil
local monsterList = {}

local function getMonsterData(model)
	if not model or not model:IsA("Model") then return nil end

	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local root = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart
	if not humanoid or not root or humanoid.Health <= 0 then return nil end

	local character = player.Character
	local playerRoot = character and character:FindFirstChild("HumanoidRootPart")
	if not playerRoot then return nil end

	return {
		Model = model,
		Name = model.Name,
		HP = math.floor(humanoid.Health),
		MaxHP = math.floor(humanoid.MaxHealth),
		Distance = math.floor((root.Position - playerRoot.Position).Magnitude),
	}
end

local function scanMonsters()
	local results = {}
	for _, model in ipairs(CollectionService:GetTagged("Monster")) do
		if model:IsDescendantOf(workspace) then
			local data = getMonsterData(model)
			if data then table.insert(results, data) end
		end
	end
	table.sort(results, function(a, b) return a.Distance < b.Distance end)
	monsterList = results
	nearestMonster = results[1]
	return results
end

-- Combat page
local scanner = section(combatPage, "Monster Scanner")
local switchRow = text(scanner, "Auto scan", { Size = UDim2.new(1, 0, 0, 24) })
local switch = button(switchRow, "", UDim2.fromOffset(44, 22))
switch.Position = UDim2.new(1, -44, 0, 1)
local knob = make("Frame", {
	Size = UDim2.fromOffset(16, 16),
	Position = UDim2.fromOffset(3, 3),
	BackgroundColor3 = C.White,
	BorderSizePixel = 0,
}, switch)
corner(knob, 8)

local countValue = row(scanner, "Monsters found")
local nearestValue = row(scanner, "Nearest")
local refreshButton = button(scanner, "Refresh now")

local listCard = section(combatPage, "Monster list")
local emptyLabel = text(listCard, "No monsters found", { TextColor3 = C.Gray })
local rows = {}

local function refreshList()
	countValue.Text = tostring(#monsterList)
	nearestValue.Text = nearestMonster
		and string.format("%s (%d studs)", nearestMonster.Name, nearestMonster.Distance)
		or "None"
	emptyLabel.Visible = #monsterList == 0

	for i, data in ipairs(monsterList) do
		if not rows[i] then
			rows[i] = row(listCard, "")
		end
		local label = rows[i].Parent
		label.Visible = true
		label.Text = data.Name
		label.TextColor3 = i == 1 and C.Gold or C.White
		label.Size = UDim2.new(1, 0, 0, 20)
		rows[i].Text = string.format("HP %d/%d  %d studs", data.HP, data.MaxHP, data.Distance)
	end
	for i = #monsterList + 1, #rows do
		rows[i].Parent.Visible = false
	end
end

switch.Activated:Connect(function()
	scannerEnabled = not scannerEnabled
	tween(switch, { BackgroundColor3 = scannerEnabled and C.Green or C.Button })
	tween(knob, { Position = UDim2.fromOffset(scannerEnabled and 25 or 3, 3) })
end)

refreshButton.Activated:Connect(function()
	scanMonsters()
	refreshList()
end)

-- Attack (the server script validates every hit)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local autoAttack, fastAttack = false, false
local attack = section(combatPage, "Attack")

local function toggleRow(card, name, onChange)
	local label = text(card, name, { Size = UDim2.new(1, 0, 0, 24) })
	local toggle = button(label, "OFF", UDim2.fromOffset(44, 22))
	toggle.Position = UDim2.new(1, -44, 0, 1)
	local on = false
	toggle.Activated:Connect(function()
		on = not on
		toggle.Text = on and "ON" or "OFF"
		tween(toggle, { BackgroundColor3 = on and C.Green or C.Button })
		onChange(on)
	end)
end

toggleRow(attack, "Auto attack", function(on) autoAttack = on end)
toggleRow(attack, "Fast attack", function(on) fastAttack = on end)
local targetValue = row(attack, "Target")

local sinceAttack = 0
connect(RunService.Heartbeat, function(dt)
	sinceAttack = sinceAttack + dt
	if not autoAttack then
		targetValue.Text = "-"
		return
	end
	if sinceAttack < (fastAttack and 0.17 or 0.52) then return end
	sinceAttack = 0

	local remote = ReplicatedStorage:FindFirstChild("BananaAttack")
	local target = scanMonsters()[1]
	if not remote then
		targetValue.Text = "Server script missing"
	elseif target and target.Distance <= 17 then
		targetValue.Text = target.Name
		remote:FireServer(target.Model, fastAttack)
	else
		targetValue.Text = "Out of range"
	end
end)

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

	if scannerEnabled then
		scanMonsters()
		refreshList()
	end
end)

gui.Destroying:Connect(function()
	scannerEnabled = false
	for _, connection in ipairs(connections) do
		connection:Disconnect()
	end
end)

showTab("Main")
