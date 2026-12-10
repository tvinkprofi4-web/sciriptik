local __SNOWHUB_BODY = [====[
local __SELF_BODY = ...
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")
local MarketplaceService = game:GetService("MarketplaceService")
local VirtualInputManager = game:GetService("VirtualInputManager")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Stats = game:GetService("Stats")
local Debris = game:GetService("Debris")

local okVU, VirtualUser = pcall(function() return game:GetService("VirtualUser") end)
local env = (getgenv and getgenv()) or _G

local CACHE_FILE = "SnowHub_v10_AutoCache.lua"
local FLAG_FILE = "SnowHub_v10_AutoFlag.txt"
local GAMEID_FILE = "SnowHub_v10_GameId.txt"

-- [[ ПРОВЕРКА ИГРЫ: ТОЛЬКО RIVALS И ЕГО ПОД-СЕРВЕРА ]]
local function isRivalsGame()
	if game.GameId == 6035872082 or game.PlaceId == 17625359962 then
		return true
	end
	if env.SNOWHUB_GAMEID and game.GameId == env.SNOWHUB_GAMEID then
		return true
	end
	local okG, savedId = pcall(function()
		if isfile and readfile and isfile(GAMEID_FILE) then
			return tonumber(readfile(GAMEID_FILE))
		end
		return nil
	end)
	if okG and savedId and savedId ~= 0 and game.GameId == savedId then
		return true
	end
	local ok, info = pcall(function()
		return MarketplaceService:GetProductInfo(game.PlaceId)
	end)
	if ok and info and type(info.Name) == "string" and string.find(string.upper(info.Name), "RIVALS", 1, true) then
		return true
	end
	return false
end

if not isRivalsGame() then
	warn("[SNOW HUB] Скрипт предназначен только для игры RIVALS.")
	pcall(function()
		game:GetService("StarterGui"):SetCore("SendNotification", {
			Title = "SNOW HUB",
			Text = "Этот скрипт работает только в RIVALS.",
			Duration = 6,
		})
	end)
	return
end

-- Запоминаем GameId текущего Rivals (важно для арен 1v1 в модах)
env.SNOWHUB_GAMEID = game.GameId
pcall(function()
	if writefile then
		writefile(GAMEID_FILE, tostring(game.GameId))
		if type(__SELF_BODY) == "string" and #__SELF_BODY > 100 then
			writefile(CACHE_FILE, __SELF_BODY)
		end
	end
end)

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

while not workspace.CurrentCamera do
	task.wait()
end
local camera = workspace.CurrentCamera

-- [[ ПАЛИТРА ]]
local PALETTE = {
	Window = Color3.fromRGB(16, 30, 52),
	Border = Color3.fromRGB(48, 82, 126),
	Card = Color3.fromRGB(24, 43, 72),
	Btn = Color3.fromRGB(30, 54, 88),
	TrackOff = Color3.fromRGB(70, 95, 130),
	ToggleOn = Color3.fromRGB(47, 158, 107),
	Title = Color3.fromRGB(224, 244, 255),
	Text = Color3.fromRGB(236, 246, 255),
	SubText = Color3.fromRGB(166, 188, 214),
	TabText = Color3.fromRGB(196, 214, 236),
	Gold = Color3.fromRGB(246, 204, 96),
	Ice = Color3.fromRGB(150, 224, 255),
	White = Color3.new(1, 1, 1),
	Green = Color3.fromRGB(47, 158, 107),
	Red = Color3.fromRGB(229, 72, 77),
	Blue = Color3.fromRGB(94, 184, 255),
}

local ACCENTS = {
	{ Name = "Red", Label = "Красный", Color = Color3.fromRGB(229, 72, 77), Button = Color3.fromRGB(200, 50, 58) },
	{ Name = "Green", Label = "Зелёный", Color = Color3.fromRGB(47, 158, 107), Button = Color3.fromRGB(38, 134, 90) },
	{ Name = "Gold", Label = "Золотой", Color = Color3.fromRGB(244, 201, 93), Button = Color3.fromRGB(198, 152, 42) },
	{ Name = "Blue", Label = "Голубой", Color = Color3.fromRGB(94, 184, 255), Button = Color3.fromRGB(46, 136, 214) },
}

local CONFIG = {
	Title = "SNOW HUB",
	Subtitle = "Rivals New Year",
	Version = "v10.1",
	ToggleKey = Enum.KeyCode.G,
	HideAllKey = Enum.KeyCode.P,
	Accent = "Red",
	Width = 900,
	Height = 580,
	Transparency = 0.08,
	MenuScale = 1.0,
	Blur = true,
	BlurSize = 10,
	Snowfall = true,
	Garland = true,
	GarlandMode = "Wave",
	Ornaments = true,
	ButtonSounds = true,
	SoundVolume = 0.6,
	CompactMode = false,
	Notifications = true,
}
local CONFIG_DEFAULTS = table.clone(CONFIG)

local currentAccent = ACCENTS[1]
local accentHooks = {}

local function onAccent(hook)
	table.insert(accentHooks, hook)
	hook(true)
end

local function setAccent(name)
	for _, a in ipairs(ACCENTS) do
		if a.Name == name then
			currentAccent = a
			CONFIG.Accent = name
			for _, hook in ipairs(accentHooks) do
				hook(false)
			end
			return true
		end
	end
	return false
end

local state = {
	onClose = {},
	connections = {},
	uiRefreshers = {},
	allHidden = false,
	saveAll = nil,
	resetAll = nil,
	setStealth = nil,
	updateUI = nil,
}

local CTX = {
	AIM = nil,
	AIM_DEFAULTS = nil,
	refreshers = {},
	cosmeticsFolder = nil,
	onEnemyHit = nil,
	onEnemyKill = nil,
	onConfigChanged = nil,
	hitFlashUntil = setmetatable({}, { __mode = "k" }),
}

local function trackConn(conn)
	if conn then
		table.insert(state.connections, conn)
	end
	return conn
end

local function applyFont(inst, weight)
	local ok = pcall(function()
		local w = Enum.FontWeight.Medium
		if weight == "ExtraBold" then w = Enum.FontWeight.ExtraBold
		elseif weight == "Bold" then w = Enum.FontWeight.Bold
		elseif weight == "SemiBold" then w = Enum.FontWeight.SemiBold
		end
		inst.FontFace = Font.new("rbxasset://fonts/families/Nunito.json", w, Enum.FontStyle.Normal)
	end)
	if not ok then
		inst.Font = (weight == "Bold" or weight == "ExtraBold") and Enum.Font.GothamBold or Enum.Font.GothamMedium
	end
end

local function create(className, props)
	local inst = Instance.new(className)
	if inst:IsA("GuiObject") then
		inst.BorderSizePixel = 0
	end
	local parent = props.Parent
	local weight = props._Weight
	props.Parent = nil
	props._Weight = nil
	for k, v in pairs(props) do
		inst[k] = v
	end
	if weight and (inst:IsA("TextLabel") or inst:IsA("TextButton") or inst:IsA("TextBox")) then
		applyFont(inst, weight)
	end
	inst.Parent = parent
	return inst
end

local function tween(obj, dur, goal, style, dir)
	local t = TweenService:Create(obj, TweenInfo.new(dur, style or Enum.EasingStyle.Quint, dir or Enum.EasingDirection.Out), goal)
	t:Play()
	return t
end

local function corner(parent, r)
	return create("UICorner", { CornerRadius = UDim.new(0, r or 12), Parent = parent })
end

local function round(parent)
	return create("UICorner", { CornerRadius = UDim.new(1, 0), Parent = parent })
end

local function stroke(parent, color, thickness, transparency)
	return create("UIStroke", {
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Color = color or PALETTE.Border,
		Thickness = thickness or 1.5,
		Transparency = transparency or 0,
		Parent = parent,
	})
end

local function padding(parent, t, r, b, l)
	return create("UIPadding", {
		PaddingTop = UDim.new(0, t or 0),
		PaddingRight = UDim.new(0, r or 0),
		PaddingBottom = UDim.new(0, b or 0),
		PaddingLeft = UDim.new(0, l or 0),
		Parent = parent,
	})
end

local function label(props)
	props.BackgroundTransparency = 1
	props.TextColor3 = props.TextColor3 or PALETTE.Text
	props.TextSize = props.TextSize or 14
	props.TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Left
	props._Weight = props._Weight or "SemiBold"
	return create("TextLabel", props)
end

local function isPress(input)
	return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
end

local function isMove(input)
	return input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch
end

local GUI_NAME = "SnowHub_NewYear_v10"

local function getSafeGuiParent()
	local okHui, hui = pcall(function() return gethui and gethui() end)
	if okHui and hui then return hui end
	local okCg, cg = pcall(function() return game:GetService("CoreGui") end)
	if okCg and cg then return cg end
	return playerGui
end
local guiParent = getSafeGuiParent()

for _, oldName in ipairs({ GUI_NAME, "SnowHub_NewYear_v9", "SnowHub_Unique_v8", "SnowHub_v7.1", "AimHud", "AimESP" }) do
	local found = guiParent:FindFirstChild(oldName) or playerGui:FindFirstChild(oldName)
	if found then pcall(function() found:Destroy() end) end
	local oldBlur = Lighting:FindFirstChild(oldName .. "_Blur")
	if oldBlur then pcall(function() oldBlur:Destroy() end) end
end
local oldCos = workspace:FindFirstChild("SnowHubCosmetics")
if oldCos then pcall(function() oldCos:Destroy() end) end

local gui = create("ScreenGui", {
	Name = GUI_NAME,
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	DisplayOrder = 10000,
	Parent = guiParent,
})
pcall(function() gui.ScreenInsets = Enum.ScreenInsets.None end)

local blur = create("BlurEffect", { Name = GUI_NAME .. "_Blur", Size = 0, Parent = Lighting })
gui.Destroying:Connect(function()
	pcall(function() blur:Destroy() end)
	for _, conn in ipairs(state.connections) do
		pcall(function() conn:Disconnect() end)
	end
	for _, cleanup in ipairs(state.onClose) do
		pcall(cleanup)
	end
end)

local function playClick(pitch)
	if not CONFIG.ButtonSounds or state.allHidden or CONFIG.SoundVolume <= 0 then return end
	pcall(function()
		local s = Instance.new("Sound")
		s.SoundId = "rbxassetid://6895079853"
		s.Volume = CONFIG.SoundVolume * 0.35
		s.PlaybackSpeed = pitch or 1.05
		s.Parent = gui
		s:Play()
		Debris:AddItem(s, 0.5)
	end)
end

-- [[ УВЕДОМЛЕНИЯ ]]
local toastHolder = create("Frame", {
	Name = "Notifications",
	AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.new(1, -20, 1, -20),
	Size = UDim2.new(0, 290, 1, -40),
	BackgroundTransparency = 1,
	ZIndex = 30,
	Parent = gui,
})
create("UIListLayout", {
	VerticalAlignment = Enum.VerticalAlignment.Bottom,
	Padding = UDim.new(0, 8),
	SortOrder = Enum.SortOrder.LayoutOrder,
	Parent = toastHolder,
})

local toastCount = 0
local function notify(title, text, duration)
	if not CONFIG.Notifications or state.allHidden then return end
	duration = duration or 3
	toastCount += 1

	local wrap = create("Frame", {
		Size = UDim2.new(1, 0, 0, 0),
		BackgroundTransparency = 1,
		LayoutOrder = toastCount,
		Parent = toastHolder,
	})
	local toast = create("TextButton", {
		Position = UDim2.fromOffset(320, 0),
		Size = UDim2.new(1, 0, 0, 62),
		BackgroundColor3 = PALETTE.Window,
		BackgroundTransparency = 0.04,
		AutoButtonColor = false,
		Text = "",
		Parent = wrap,
	})
	corner(toast, 14)
	stroke(toast, currentAccent.Color, 1.8, 0.15)

	label({
		Position = UDim2.fromOffset(14, 9),
		Size = UDim2.new(1, -28, 0, 18),
		Text = "❄ " .. title,
		TextSize = 14,
		TextColor3 = PALETTE.Title,
		_Weight = "ExtraBold",
		Parent = toast,
	})
	label({
		Position = UDim2.fromOffset(14, 30),
		Size = UDim2.new(1, -28, 0, 16),
		Text = text,
		TextSize = 12,
		TextColor3 = PALETTE.SubText,
		Parent = toast,
	})

	tween(wrap, 0.28, { Size = UDim2.new(1, 0, 0, 62) })
	tween(toast, 0.4, { Position = UDim2.fromOffset(0, 0) }, Enum.EasingStyle.Back)

	local closed = false
	local function close()
		if closed then return end
		closed = true
		local anim = tween(toast, 0.3, { Position = UDim2.fromOffset(320, 0) }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		anim.Completed:Connect(function()
			if wrap.Parent then wrap:Destroy() end
		end)
	end
	toast.MouseButton1Click:Connect(close)
	task.delay(duration, close)
end

-- [[ ГЛАВНОЕ ОКНО С НОВОГОДНИМИ УКРАШЕНИЯМИ ]]
local holder = create("Frame", {
	Name = "Holder",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(CONFIG.Width, CONFIG.Height),
	BackgroundTransparency = 1,
	Visible = false,
	Parent = gui,
})
local fitScale = create("UIScale", { Parent = holder })

local window = create("Frame", {
	Name = "Window",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
	Parent = holder,
})
local popScale = create("UIScale", { Scale = 0, Parent = window })

local TOP_H = 88
local SIDEBAR_W = 190

local main = create("Frame", {
	Name = "Main",
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = PALETTE.Window,
	BackgroundTransparency = CONFIG.Transparency,
	ClipsDescendants = true,
	Active = true,
	ZIndex = 2,
	Parent = window,
})
corner(main, 24)
local mainStroke = stroke(main, PALETTE.Ice, 2.2, 0.15)
local borderGrad = create("UIGradient", {
	Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, PALETTE.Ice),
		ColorSequenceKeypoint.new(0.35, PALETTE.Border),
		ColorSequenceKeypoint.new(0.7, PALETTE.White),
		ColorSequenceKeypoint.new(1, PALETTE.Ice),
	}),
	Parent = mainStroke,
})

state.freeMouse = create("TextButton", {
	Name = "FreeMouse",
	Modal = true,
	Visible = false,
	Size = UDim2.fromOffset(1, 1),
	BackgroundTransparency = 1,
	Text = "",
	AutoButtonColor = false,
	Parent = main,
})

-- [[ ЖИВОЙ СНЕГОПАД В ОКНЕ ]]
local snowLayer = create("Frame", {
	Name = "SnowLayer",
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
	ClipsDescendants = true,
	ZIndex = 2,
	Visible = CONFIG.Snowfall,
	Parent = main,
})

local snowflakes = {}
do
	local glyphs = { "❄", "❅", "❆", "•" }
	for _ = 1, 26 do
		local depth = math.random(1, 3)
		local sz = 8 + depth * 4
		local flake = create("TextLabel", {
			Position = UDim2.fromScale(math.random(), math.random()),
			Size = UDim2.fromOffset(sz, sz),
			BackgroundTransparency = 1,
			Text = glyphs[math.random(1, #glyphs)],
			TextSize = sz,
			TextColor3 = PALETTE.Title,
			TextTransparency = 0.25 + (3 - depth) * 0.2,
			Parent = snowLayer,
		})
		table.insert(snowflakes, {
			Inst = flake,
			X = flake.Position.X.Scale,
			Y = flake.Position.Y.Scale,
			SpeedY = (0.03 + depth * 0.022),
			Drift = (0.008 + depth * 0.007),
			RotSpeed = math.random(-35, 35),
			Phase = math.random() * 6.28,
		})
	end
end

-- [[ ГИРЛЯНДА, СОСУЛЬКИ И ЁЛОЧНЫЕ ШАРЫ ]]
local garlandFrame = create("Frame", {
	Name = "Garland",
	Position = UDim2.fromOffset(0, 0),
	Size = UDim2.new(1, 0, 0, 48),
	BackgroundTransparency = 1,
	ZIndex = 6,
	Visible = CONFIG.Garland,
	Parent = main,
})

local ornamentLayer = create("Frame", {
	Name = "Ornaments",
	Position = UDim2.fromOffset(0, 0),
	Size = UDim2.new(1, 0, 0, 140),
	BackgroundTransparency = 1,
	ZIndex = 7,
	Visible = CONFIG.Ornaments,
	Parent = main,
})

local garlandBulbs = {}
do
	local arches = 8
	local archW = CONFIG.Width / arches
	local bulbColors = { PALETTE.Red, PALETTE.Gold, PALETTE.Blue, PALETTE.Green }
	local segSteps = 7

	local function bezierY(t)
		return ((1 - t) ^ 2) * 7 + 2 * (1 - t) * t * 33 + (t ^ 2) * 7
	end

	for a = 0, arches - 1 do
		local xStart = a * archW
		for s = 0, segSteps - 1 do
			local t1 = s / segSteps
			local t2 = (s + 1) / segSteps
			local p1 = Vector2.new(xStart + t1 * archW, bezierY(t1))
			local p2 = Vector2.new(xStart + t2 * archW, bezierY(t2))
			local mid = (p1 + p2) * 0.5
			local diff = p2 - p1

			local seg = create("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(mid.X / CONFIG.Width, 0, 0, mid.Y),
				Size = UDim2.fromOffset(diff.Magnitude + 1.5, 3),
				Rotation = math.deg(math.atan2(diff.Y, diff.X)),
				BackgroundColor3 = PALETTE.Green,
				ZIndex = 6,
				Parent = garlandFrame,
			})
			round(seg)
		end

		local bx = (xStart + archW * 0.5) / CONFIG.Width
		local col = bulbColors[(a % #bulbColors) + 1]

		local outerHalo = create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(bx, 0, 0, 24),
			Size = UDim2.fromOffset(26, 26),
			BackgroundColor3 = col,
			BackgroundTransparency = 0.78,
			ZIndex = 6,
			Parent = garlandFrame,
		})
		round(outerHalo)

		local halo = create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(bx, 0, 0, 24),
			Size = UDim2.fromOffset(18, 18),
			BackgroundColor3 = col,
			BackgroundTransparency = 0.6,
			ZIndex = 6,
			Parent = garlandFrame,
		})
		round(halo)

		local bulb = create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(bx, 0, 0, 24),
			Size = UDim2.fromOffset(11, 11),
			BackgroundColor3 = col,
			ZIndex = 7,
			Parent = garlandFrame,
		})
		round(bulb)

		table.insert(garlandBulbs, { Halo = halo, Outer = outerHalo, Bulb = bulb, BaseColor = col, Phase = a * 0.85, Index = a })
	end
end

local baubles = {}
do
	local icicleXs = { 0.06, 0.11, 0.19, 0.28, 0.41, 0.54, 0.67, 0.76, 0.85, 0.93 }
	for i, xScale in ipairs(icicleXs) do
		local h = 10 + ((i * 7) % 14)
		local ic = create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(xScale, 0, 0, 0),
			Size = UDim2.fromOffset(5, h),
			BackgroundColor3 = PALETTE.Ice,
			BackgroundTransparency = 0.35,
			ZIndex = 7,
			Parent = ornamentLayer,
		})
		round(ic)
		create("UIGradient", {
			Rotation = 90,
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.15),
				NumberSequenceKeypoint.new(1, 0.85),
			}),
			Parent = ic,
		})
	end

	local toyDefs = {
		{ X = 0.035, Len = 32, Size = 22, TopCol = Color3.fromRGB(255, 115, 120), BotCol = Color3.fromRGB(165, 25, 35), Phase = 0.2 },
		{ X = 0.585, Len = 22, Size = 18, TopCol = Color3.fromRGB(255, 228, 130), BotCol = Color3.fromRGB(185, 128, 20), Phase = 1.6 },
		{ X = 0.825, Len = 28, Size = 20, TopCol = Color3.fromRGB(130, 220, 255), BotCol = Color3.fromRGB(32, 110, 190), Phase = 3.1 },
	}
	for _, td in ipairs(toyDefs) do
		local pivot = create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(td.X, 0, 0, 2),
			Size = UDim2.fromOffset(4, td.Len + td.Size + 8),
			BackgroundTransparency = 1,
			ZIndex = 7,
			Parent = ornamentLayer,
		})
		create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.5, 0),
			Size = UDim2.fromOffset(1.5, td.Len),
			BackgroundColor3 = PALETTE.Gold,
			BackgroundTransparency = 0.25,
			Parent = pivot,
		})
		local cap = create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, td.Len - 2),
			Size = UDim2.fromOffset(8, 5),
			BackgroundColor3 = PALETTE.Gold,
			ZIndex = 8,
			Parent = pivot,
		})
		corner(cap, 2)
		local ball = create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, td.Len + 2),
			Size = UDim2.fromOffset(td.Size, td.Size),
			BackgroundColor3 = PALETTE.White,
			ZIndex = 8,
			Parent = pivot,
		})
		round(ball)
		create("UIGradient", {
			Rotation = 45,
			Color = ColorSequence.new(td.TopCol, td.BotCol),
			Parent = ball,
		})
		stroke(ball, PALETTE.White, 1, 0.65)
		local shine = create("Frame", {
			Position = UDim2.fromScale(0.22, 0.18),
			Size = UDim2.fromScale(0.28, 0.28),
			BackgroundColor3 = PALETTE.White,
			BackgroundTransparency = 0.35,
			ZIndex = 9,
			Parent = ball,
		})
		round(shine)

		table.insert(baubles, { Pivot = pivot, Phase = td.Phase, Angle = 0 })
	end
end

-- [[ ШАПКА ОКНА ]]
local topBar = create("Frame", {
	Name = "TopBar",
	Position = UDim2.fromOffset(0, 38),
	Size = UDim2.new(1, 0, 0, 50),
	BackgroundTransparency = 1,
	ZIndex = 5,
	Parent = main,
})

local titleRow = create("Frame", {
	Position = UDim2.fromOffset(42, 0),
	Size = UDim2.new(0, 480, 1, 0),
	BackgroundTransparency = 1,
	Parent = topBar,
})
create("UIListLayout", {
	FillDirection = Enum.FillDirection.Horizontal,
	VerticalAlignment = Enum.VerticalAlignment.Center,
	Padding = UDim.new(0, 10),
	SortOrder = Enum.SortOrder.LayoutOrder,
	Parent = titleRow,
})

label({
	Size = UDim2.fromOffset(30, 30),
	Text = "❄",
	TextSize = 26,
	TextColor3 = PALETTE.Title,
	TextXAlignment = Enum.TextXAlignment.Center,
	_Weight = "ExtraBold",
	LayoutOrder = 1,
	Parent = titleRow,
})

label({
	Size = UDim2.fromOffset(0, 28),
	AutomaticSize = Enum.AutomaticSize.X,
	Text = CONFIG.Title,
	TextSize = 20,
	TextColor3 = PALETTE.Text,
	_Weight = "ExtraBold",
	LayoutOrder = 2,
	Parent = titleRow,
})

local verPill = create("Frame", {
	Size = UDim2.fromOffset(0, 22),
	AutomaticSize = Enum.AutomaticSize.X,
	BackgroundColor3 = PALETTE.Btn,
	LayoutOrder = 3,
	Parent = titleRow,
})
round(verPill)
padding(verPill, 0, 10, 0, 10)
label({
	Size = UDim2.fromScale(0, 1),
	AutomaticSize = Enum.AutomaticSize.X,
	Text = CONFIG.Subtitle .. " " .. CONFIG.Version,
	TextSize = 11,
	TextColor3 = PALETTE.Gold,
	_Weight = "ExtraBold",
	Parent = verPill,
})

local statusPill = create("Frame", {
	Size = UDim2.fromOffset(0, 22),
	AutomaticSize = Enum.AutomaticSize.X,
	BackgroundColor3 = PALETTE.Btn,
	LayoutOrder = 4,
	Parent = titleRow,
})
round(statusPill)
padding(statusPill, 0, 10, 0, 10)
local statusLabel = label({
	Size = UDim2.fromScale(0, 1),
	AutomaticSize = Enum.AutomaticSize.X,
	Text = "● Активен",
	TextSize = 11,
	TextColor3 = PALETTE.Green,
	_Weight = "ExtraBold",
	Parent = statusPill,
})

local hoveringTopBtn = false
local function makeTopBtn(text, offsetRight)
	local b = create("TextButton", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, offsetRight, 0.5, 0),
		Size = UDim2.fromOffset(38, 38),
		BackgroundColor3 = PALETTE.Btn,
		AutoButtonColor = false,
		Text = text,
		TextSize = 18,
		TextColor3 = PALETTE.Text,
		_Weight = "ExtraBold",
		Parent = topBar,
	})
	corner(b, 12)
	b.MouseEnter:Connect(function()
		hoveringTopBtn = true
		tween(b, 0.18, { BackgroundColor3 = PALETTE.Border })
	end)
	b.MouseLeave:Connect(function()
		hoveringTopBtn = false
		tween(b, 0.18, { BackgroundColor3 = PALETTE.Btn })
	end)
	return b
end

local closeButton = makeTopBtn("×", -24)
local minimizeButton = makeTopBtn("—", -70)

-- [[ ОСНОВНОЕ ТЕЛО ОКНА ]]
local body = create("Frame", {
	Name = "Body",
	Position = UDim2.fromOffset(0, TOP_H + 6),
	Size = UDim2.new(1, 0, 1, -(TOP_H + 6)),
	BackgroundTransparency = 1,
	ZIndex = 4,
	Parent = main,
})
padding(body, 0, 24, 18, 24)

local sidebar = create("Frame", {
	Name = "Sidebar",
	Size = UDim2.new(0, SIDEBAR_W, 1, 0),
	BackgroundTransparency = 1,
	Parent = body,
})
create("UIListLayout", {
	Padding = UDim.new(0, 6),
	SortOrder = Enum.SortOrder.LayoutOrder,
	Parent = sidebar,
})

local rightArea = create("Frame", {
	Name = "RightArea",
	Position = UDim2.fromOffset(SIDEBAR_W + 18, 0),
	Size = UDim2.new(1, -(SIDEBAR_W + 18), 1, 0),
	BackgroundTransparency = 1,
	Parent = body,
})

local FOOTER_H = 48
local pagesHolder = create("Frame", {
	Name = "Pages",
	Size = UDim2.new(1, 0, 1, -(FOOTER_H + 12)),
	BackgroundTransparency = 1,
	ClipsDescendants = true,
	Parent = rightArea,
})

local footer = create("Frame", {
	Name = "Footer",
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.fromScale(0, 1),
	Size = UDim2.new(1, 0, 0, FOOTER_H),
	BackgroundTransparency = 1,
	Parent = rightArea,
})

local accentRow = create("Frame", {
	Size = UDim2.new(0, 320, 1, 0),
	BackgroundTransparency = 1,
	Parent = footer,
})
create("UIListLayout", {
	FillDirection = Enum.FillDirection.Horizontal,
	VerticalAlignment = Enum.VerticalAlignment.Center,
	Padding = UDim.new(0, 8),
	SortOrder = Enum.SortOrder.LayoutOrder,
	Parent = accentRow,
})

label({
	Size = UDim2.fromOffset(0, 20),
	AutomaticSize = Enum.AutomaticSize.X,
	Text = "Цвет акцента",
	TextSize = 13,
	TextColor3 = PALETTE.SubText,
	LayoutOrder = 1,
	Parent = accentRow,
})

local accentButtons = {}
for idx, acc in ipairs(ACCENTS) do
	local circleBtn = create("TextButton", {
		Size = UDim2.fromOffset(34, 34),
		BackgroundColor3 = acc.Color,
		AutoButtonColor = false,
		Text = "",
		LayoutOrder = idx + 1,
		Parent = accentRow,
	})
	round(circleBtn)
	local s = stroke(circleBtn, PALETTE.White, 2.5, acc.Name == CONFIG.Accent and 0 or 1)
	table.insert(accentButtons, { Name = acc.Name, Stroke = s })
	circleBtn.MouseButton1Click:Connect(function()
		playClick(1.1)
		setAccent(acc.Name)
		if state.saveAll then state.saveAll(true) end
	end)
end

onAccent(function(instant)
	for _, b in ipairs(accentButtons) do
		local active = b.Name == currentAccent.Name
		if instant then
			b.Stroke.Transparency = active and 0 or 1
		else
			tween(b.Stroke, 0.2, { Transparency = active and 0 or 1 })
		end
	end
end)

local saveBtn = create("TextButton", {
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, 0, 0.5, 0),
	Size = UDim2.fromOffset(124, 42),
	BackgroundColor3 = currentAccent.Button,
	AutoButtonColor = false,
	Text = "Сохранить",
	TextSize = 14,
	TextColor3 = PALETTE.White,
	_Weight = "ExtraBold",
	Parent = footer,
})
corner(saveBtn, 14)
onAccent(function(instant)
	if instant then
		saveBtn.BackgroundColor3 = currentAccent.Button
	else
		tween(saveBtn, 0.25, { BackgroundColor3 = currentAccent.Button })
	end
end)

local resetBtn = create("TextButton", {
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -134, 0.5, 0),
	Size = UDim2.fromOffset(112, 42),
	BackgroundColor3 = PALETTE.Window,
	BackgroundTransparency = 1,
	AutoButtonColor = false,
	Text = "Сбросить",
	TextSize = 14,
	TextColor3 = PALETTE.Text,
	_Weight = "Bold",
	Parent = footer,
})
corner(resetBtn, 14)
stroke(resetBtn, PALETTE.TrackOff, 2, 0)

saveBtn.MouseButton1Click:Connect(function()
	playClick(1.15)
	if state.saveAll then state.saveAll(false) end
end)

resetBtn.MouseButton1Click:Connect(function()
	playClick(0.9)
	if state.resetAll then state.resetAll() end
end)

-- [[ КОНСТРУКТОР ВКЛАДОК И ВИДЖЕТОВ ]]
local tabs = {}
local selectedTab = nil
local orderCounter = 0
local function nextOrder()
	orderCounter += 1
	return orderCounter
end

local function refreshTabs(dur)
	for _, tab in ipairs(tabs) do
		local active = (tab == selectedTab)
		tween(tab.Button, dur, {
			BackgroundTransparency = active and 0 or 1,
			BackgroundColor3 = currentAccent.Button,
		})
		tween(tab.Label, dur, { TextColor3 = active and PALETTE.White or PALETTE.TabText })
		tween(tab.Icon, dur, { TextColor3 = active and PALETTE.White or PALETTE.TabText })
	end
end
onAccent(function(instant)
	refreshTabs(instant and 0 or 0.25)
end)

local function selectTab(tab)
	if selectedTab == tab then return end
	selectedTab = tab
	for _, other in ipairs(tabs) do
		other.Page.Visible = (other == tab)
	end
	refreshTabs(0.22)
	tab.Page.CanvasPosition = Vector2.new(0, 0)
end

local function createTab(title, iconGlyph)
	local btn = create("TextButton", {
		Name = title,
		Size = UDim2.new(1, 0, 0, 42),
		BackgroundColor3 = currentAccent.Button,
		BackgroundTransparency = 1,
		AutoButtonColor = false,
		Text = "",
		LayoutOrder = nextOrder(),
		Parent = sidebar,
	})
	corner(btn, 13)

	local icon = label({
		Position = UDim2.fromOffset(14, 0),
		Size = UDim2.new(0, 22, 1, 0),
		Text = iconGlyph,
		TextSize = 16,
		TextColor3 = PALETTE.TabText,
		TextXAlignment = Enum.TextXAlignment.Center,
		_Weight = "Bold",
		Parent = btn,
	})
	local txt = label({
		Position = UDim2.fromOffset(42, 0),
		Size = UDim2.new(1, -50, 1, 0),
		Text = title,
		TextSize = 14,
		TextColor3 = PALETTE.TabText,
		_Weight = "Bold",
		Parent = btn,
	})

	local page = create("ScrollingFrame", {
		Name = title,
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ScrollBarThickness = 3,
		ScrollBarImageColor3 = PALETTE.TrackOff,
		VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar,
		Visible = false,
		Parent = pagesHolder,
	})
	create("UIListLayout", {
		Padding = UDim.new(0, 12),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = page,
	})
	padding(page, 2, 8, 8, 2)

	local tab = { Name = title, Button = btn, Icon = icon, Label = txt, Page = page }
	table.insert(tabs, tab)

	btn.MouseButton1Click:Connect(function()
		playClick(1.05)
		selectTab(tab)
	end)

	return page, tab
end

local function createTwoCards(page, leftTitle, rightTitle)
	local row = create("Frame", {
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		LayoutOrder = nextOrder(),
		Parent = page,
	})

	local function buildCol(title, pos, anchor)
		local box = create("Frame", {
			AnchorPoint = anchor,
			Position = pos,
			Size = UDim2.new(0.5, -7, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundColor3 = PALETTE.Card,
			Parent = row,
		})
		corner(box, 18)
		padding(box, 14, 16, 14, 16)
		create("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = box })
		label({
			Size = UDim2.new(1, 0, 0, 22),
			Text = title,
			TextSize = 15,
			TextColor3 = PALETTE.Title,
			_Weight = "ExtraBold",
			LayoutOrder = nextOrder(),
			Parent = box,
		})
		return box
	end

	return buildCol(leftTitle, UDim2.fromScale(0, 0), Vector2.new(0, 0)),
		buildCol(rightTitle, UDim2.fromScale(1, 0), Vector2.new(1, 0))
end

local function createFullCard(page, title)
	local box = create("Frame", {
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = PALETTE.Card,
		LayoutOrder = nextOrder(),
		Parent = page,
	})
	corner(box, 18)
	padding(box, 14, 16, 14, 16)
	create("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = box })
	if title and title ~= "" then
		label({
			Size = UDim2.new(1, 0, 0, 22),
			Text = title,
			TextSize = 15,
			TextColor3 = PALETTE.Title,
			_Weight = "ExtraBold",
			LayoutOrder = nextOrder(),
			Parent = box,
		})
	end
	return box
end

local function addInfoText(cardBox, text, color)
	return label({
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Text = text,
		TextWrapped = true,
		TextSize = 13,
		TextColor3 = color or PALETTE.SubText,
		LayoutOrder = nextOrder(),
		Parent = cardBox,
	})
end

local function addToggle(cardBox, title, default, callback)
	local row = create("TextButton", {
		Size = UDim2.new(1, 0, 0, 34),
		BackgroundTransparency = 1,
		AutoButtonColor = false,
		Text = "",
		LayoutOrder = nextOrder(),
		Parent = cardBox,
	})
	label({
		Size = UDim2.new(1, -60, 1, 0),
		Text = title,
		TextSize = 13,
		TextColor3 = PALETTE.Text,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = row,
	})

	local track = create("Frame", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, 0, 0.5, 0),
		Size = UDim2.fromOffset(46, 26),
		BackgroundColor3 = default and PALETTE.ToggleOn or PALETTE.TrackOff,
		Parent = row,
	})
	round(track)

	local knob = create("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = default and UDim2.new(1, -23, 0.5, 0) or UDim2.new(0, 3, 0.5, 0),
		Size = UDim2.fromOffset(20, 20),
		BackgroundColor3 = PALETTE.White,
		Parent = track,
	})
	round(knob)

	local isOn = default == true
	local function render(dur)
		tween(track, dur, { BackgroundColor3 = isOn and PALETTE.ToggleOn or PALETTE.TrackOff })
		tween(knob, dur, { Position = isOn and UDim2.new(1, -23, 0.5, 0) or UDim2.new(0, 3, 0.5, 0) }, Enum.EasingStyle.Back)
	end

	local api = {}
	function api.Set(val)
		isOn = val == true
		render(0.22)
		if callback then task.spawn(callback, isOn) end
	end
	function api.Sync(val)
		val = val == true
		if val ~= isOn then
			isOn = val
			render(0.18)
		end
	end
	function api.Get() return isOn end

	row.MouseButton1Click:Connect(function()
		playClick(isOn and 0.92 or 1.18)
		api.Set(not isOn)
	end)
	return api
end

local function addSlider(cardBox, title, minV, maxV, default, suffix, callback, formatter)
	local row = create("Frame", {
		Size = UDim2.new(1, 0, 0, 32),
		BackgroundTransparency = 1,
		LayoutOrder = nextOrder(),
		Parent = cardBox,
	})

	label({
		Size = UDim2.new(0, 175, 1, 0),
		Text = title,
		TextSize = 13,
		TextColor3 = PALETTE.Text,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = row,
	})

	local valLbl = label({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(1, 0),
		Size = UDim2.new(0, 58, 1, 0),
		Text = "",
		TextSize = 13,
		TextColor3 = PALETTE.Gold,
		TextXAlignment = Enum.TextXAlignment.Right,
		_Weight = "ExtraBold",
		Parent = row,
	})

	local hitbox = create("TextButton", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 182, 0.5, 0),
		Size = UDim2.new(1, -246, 0, 24),
		BackgroundTransparency = 1,
		AutoButtonColor = false,
		Text = "",
		Parent = row,
	})

	local track = create("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromScale(0, 0.5),
		Size = UDim2.new(1, 0, 0, 6),
		BackgroundColor3 = PALETTE.TrackOff,
		Parent = hitbox,
	})
	round(track)

	local fill = create("Frame", {
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = currentAccent.Color,
		Parent = track,
	})
	round(fill)

	local knob = create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0, 0.5),
		Size = UDim2.fromOffset(16, 16),
		BackgroundColor3 = PALETTE.White,
		ZIndex = 2,
		Parent = track,
	})
	round(knob)
	local knobStroke = stroke(knob, currentAccent.Color, 2, 0)

	onAccent(function(instant)
		if instant then
			fill.BackgroundColor3 = currentAccent.Color
			knobStroke.Color = currentAccent.Color
		else
			tween(fill, 0.25, { BackgroundColor3 = currentAccent.Color })
			tween(knobStroke, 0.25, { Color = currentAccent.Color })
		end
	end)

	local value = math.clamp(default, minV, maxV)
	local function render(dur)
		local alpha = (value - minV) / math.max(maxV - minV, 1)
		tween(fill, dur, { Size = UDim2.fromScale(alpha, 1) })
		tween(knob, dur, { Position = UDim2.fromScale(alpha, 0.5) })
		valLbl.Text = formatter and formatter(value) or (value .. (suffix or ""))
	end
	render(0)

	local api = {}
	function api.Set(newV)
		newV = math.clamp(math.floor(newV + 0.5), minV, maxV)
		if newV == value then return end
		value = newV
		render(0.08)
		if callback then task.spawn(callback, value) end
	end
	function api.Sync(newV)
		newV = math.clamp(math.floor(newV + 0.5), minV, maxV)
		if newV ~= value then
			value = newV
			render(0.08)
		end
	end
	function api.Get() return value end

	local sliding = false
	local function slideTo(input)
		local a = math.clamp((input.Position.X - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
		api.Set(minV + (maxV - minV) * a)
	end
	hitbox.InputBegan:Connect(function(input)
		if isPress(input) then
			sliding = true
			slideTo(input)
		end
	end)
	trackConn(UserInputService.InputChanged:Connect(function(input)
		if sliding and isMove(input) then slideTo(input) end
	end))
	trackConn(UserInputService.InputEnded:Connect(function(input)
		if sliding and isPress(input) then sliding = false end
	end))
	return api
end

local function addChoice(cardBox, title, options, getter, setter)
	local row = create("TextButton", {
		Size = UDim2.new(1, 0, 0, 34),
		BackgroundTransparency = 1,
		AutoButtonColor = false,
		Text = "",
		LayoutOrder = nextOrder(),
		Parent = cardBox,
	})
	label({
		Size = UDim2.new(1, -118, 1, 0),
		Text = title,
		TextSize = 13,
		TextColor3 = PALETTE.Text,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = row,
	})
	local pill = create("TextLabel", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, 0, 0.5, 0),
		Size = UDim2.fromOffset(110, 26),
		BackgroundColor3 = PALETTE.Btn,
		Text = "",
		TextSize = 12,
		TextColor3 = PALETTE.Gold,
		_Weight = "ExtraBold",
		Parent = row,
	})
	corner(pill, 9)

	local function sync()
		local cur = getter()
		for _, opt in ipairs(options) do
			if opt[1] == cur then
				pill.Text = opt[2] .. " ▾"
				return
			end
		end
		pill.Text = tostring(cur) .. " ▾"
	end
	row.MouseButton1Click:Connect(function()
		playClick(1.08)
		local cur = getter()
		local idx = 1
		for i, opt in ipairs(options) do
			if opt[1] == cur then idx = i end
		end
		setter(options[(idx % #options) + 1][1])
		sync()
	end)
	sync()
	return { Sync = sync }
end

local function addButton(cardBox, title, callback)
	local btn = create("TextButton", {
		Size = UDim2.new(1, 0, 0, 34),
		BackgroundColor3 = PALETTE.Btn,
		AutoButtonColor = false,
		Text = title,
		TextSize = 13,
		TextColor3 = PALETTE.Title,
		_Weight = "Bold",
		LayoutOrder = nextOrder(),
		Parent = cardBox,
	})
	corner(btn, 10)
	local s = stroke(btn, PALETTE.Border, 1.2, 0.25)
	btn.MouseEnter:Connect(function()
		tween(btn, 0.15, { BackgroundColor3 = PALETTE.Border })
		tween(s, 0.15, { Color = currentAccent.Color })
	end)
	btn.MouseLeave:Connect(function()
		tween(btn, 0.15, { BackgroundColor3 = PALETTE.Btn })
		tween(s, 0.15, { Color = PALETTE.Border })
	end)
	btn.MouseButton1Click:Connect(function()
		playClick(1.12)
		if callback then task.spawn(callback) end
	end)
	return btn
end

local bindingKey = false
local function addKeybind(cardBox, title, configKey)
	local row = create("Frame", {
		Size = UDim2.new(1, 0, 0, 34),
		BackgroundTransparency = 1,
		LayoutOrder = nextOrder(),
		Parent = cardBox,
	})
	label({
		Size = UDim2.new(1, -110, 1, 0),
		Text = title,
		TextSize = 13,
		TextColor3 = PALETTE.Text,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = row,
	})
	local btn = create("TextButton", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, 0, 0.5, 0),
		Size = UDim2.fromOffset(96, 26),
		BackgroundColor3 = PALETTE.Btn,
		AutoButtonColor = false,
		Text = CONFIG[configKey].Name,
		TextSize = 12,
		TextColor3 = PALETTE.Gold,
		_Weight = "ExtraBold",
		Parent = row,
	})
	corner(btn, 9)
	local bStroke = stroke(btn, PALETTE.Border, 1.5, 0.3)

	local waiting = false
	btn.MouseButton1Click:Connect(function()
		if waiting then return end
		playClick(1.05)
		waiting = true
		bindingKey = true
		btn.Text = "Жми..."
		tween(bStroke, 0.2, { Color = currentAccent.Color, Transparency = 0 })

		local conn
		conn = UserInputService.InputBegan:Connect(function(input)
			if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
			conn:Disconnect()
			waiting = false
			local k = input.KeyCode
			if k ~= Enum.KeyCode.Escape and k ~= Enum.KeyCode.Unknown then
				CONFIG[configKey] = k
				notify("Бинд обновлён", title .. ": " .. k.Name, 2.5)
			end
			btn.Text = CONFIG[configKey].Name
			tween(bStroke, 0.2, { Color = PALETTE.Border, Transparency = 0.3 })
			task.delay(0.2, function() bindingKey = false end)
		end)
	end)
	return {
		Sync = function()
			btn.Text = CONFIG[configKey].Name
		end,
	}
end

-- [[ УПРАВЛЕНИЕ РАЗМЕРОМ, РАЗМЫТИЕМ И ОТКРЫТИЕМ ]]
local menuVisible = false
local minimized = false

local function updateBlur()
	local target = (CONFIG.Blur and menuVisible and not minimized and not state.allHidden) and CONFIG.BlurSize or 0
	tween(blur, 0.3, { Size = target })
end

local function fitToScreen()
	local vp = camera.ViewportSize
	local autoFit = math.min((vp.X - 36) / CONFIG.Width, (vp.Y - 36) / CONFIG.Height, 1)
	fitScale.Scale = math.clamp(autoFit * CONFIG.MenuScale, 0.45, 1.35)
end
fitToScreen()
trackConn(camera:GetPropertyChangedSignal("ViewportSize"):Connect(fitToScreen))

local openDock = create("Frame", {
	Name = "OpenButton",
	AnchorPoint = Vector2.new(0, 0.5),
	Position = UDim2.new(0, 16, 0.5, 0),
	Size = UDim2.fromOffset(48, 48),
	BackgroundTransparency = 1,
	ZIndex = 10,
	Parent = gui,
})
local openButton = create("TextButton", {
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = PALETTE.Window,
	BackgroundTransparency = 0.06,
	AutoButtonColor = false,
	Text = "❄",
	TextSize = 23,
	TextColor3 = PALETTE.Title,
	_Weight = "ExtraBold",
	Parent = openDock,
})
round(openButton)
local openStroke = stroke(openButton, currentAccent.Color, 2.2, 0)
onAccent(function(instant)
	if instant then openStroke.Color = currentAccent.Color
	else tween(openStroke, 0.25, { Color = currentAccent.Color }) end
end)

local function setMenuVisible(visible)
	if state.allHidden then visible = false end
	if menuVisible == visible then return end
	menuVisible = visible
	state.freeMouse.Visible = visible
	if visible then
		holder.Visible = true
		tween(popScale, 0.36, { Scale = 1 }, Enum.EasingStyle.Back)
	else
		local closing = tween(popScale, 0.22, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		closing.Completed:Connect(function(ps)
			if ps == Enum.PlaybackState.Completed and not menuVisible then
				holder.Visible = false
			end
		end)
	end
	updateBlur()
end

-- [[ 8 ВКЛАДОК ]]
local homePage = createTab("Главная", "⌂")
local aimPage = createTab("Аимбот", "◎")
local farmPage = createTab("Автофарм", "⚔")
local espPage = createTab("Визуал", "◉")
local cosPage = createTab("Косметика", "★")
local movePage = createTab("Движение", "⚡")
local setPage = createTab("Настройки", "⚙")
local profPage = createTab("Профиль", "●")

-- [[ 1. ВКЛАДКА ГЛАВНАЯ ]]
local homeSessionLbl
do
	local function newYearDays()
		local now = os.date("*t")
		local today = os.time({ year = now.year, month = now.month, day = now.day, hour = 0 })
		local target = os.time({ year = now.year + 1, month = 1, day = 1, hour = 0 })
		local d = math.max(0, math.floor((target - today) / 86400 + 0.5))
		return d == 0 and "Сегодня Новый год." or ("До Нового года: " .. d .. " дн.")
	end

	local cLeft, cRight = createTwoCards(homePage, "С Новым годом, " .. player.DisplayName, "Управление")
	addInfoText(cLeft, "Новогоднее издание Snow Hub " .. CONFIG.Version .. " для Rivals.", PALETTE.Text)
	addInfoText(cLeft, newYearDays(), PALETTE.Gold)
	homeSessionLbl = addInfoText(cLeft, "В игре: 00:00", PALETTE.SubText)

	addInfoText(cRight, "• G или кнопка ❄ — открыть / закрыть меню", PALETTE.Text)
	addInfoText(cRight, "• P (англ.) — стелс-режим (скрывает всё, аим на ПКМ)", PALETTE.Text)
	addInfoText(cRight, "• F — аим | V — автострел | X — мгновенный снап", PALETTE.SubText)
end

-- [[ ОБЩАЯ ТАБЛИЦА НАСТРОЕК ]]
local function detectMobile()
	if playerGui:FindFirstChild("TouchGui") ~= nil then return true end
	if UserInputService.KeyboardEnabled and UserInputService.MouseEnabled then return false end
	return UserInputService.TouchEnabled or UserInputService.AccelerometerEnabled or UserInputService.GyroscopeEnabled
end
local initialMobile = detectMobile()

local AIM = {
	AimMode = "Override",
	DeviceMode = "Auto",
	AimPart = "Head",
	TargetPriority = "FOV",
	FOV = 160,
	Smoothness = 0.85,
	InstantSnap = true,
	Prediction = 0,
	StickyTarget = true,
	LockGrace = 0.2,
	HoldToAim = true,
	AimThroughWalls = not initialMobile,
	WallCheck = initialMobile,
	HoldThroughWalls = false,
	AutoShoot = "All",
	AutoShootAngle = 10,
	AutoShootDelay = 0,
	AutoShootKey = Enum.KeyCode.V,
	KnifeAuto = true,
	KnifeAutoRange = 7,
	KnifeAutoCooldown = 1.25,
	NoCameraShake = true,
	ShowQuickBar = true,
	BunnyHop = false,
	CrouchSpam = false,
	SmartESPColors = true,
	TeamCheck = true,
	TeamMode = "Auto",
	ShowFOV = true,
	ShowTargetInfo = true,
	HeadOnly = true,
	AimHeight = 0.2,
	FreezeMouse = true,
	TurnBody = true,
	TurnBodyAllDevices = true,
	BodyTurnMode = "Instant",
	BodyMaxSpeed = 1440,
	BodyResponsiveness = 60,
	ESP = true,
	ESPHighlight = true,
	ESPNames = true,
	ESPShowWeapon = true,
	ESPDistance = true,
	ESPHealth = true,
	ESPTracers = false,
	ESPTeammates = true,
	ESPMaxDistance = 1500,
	Watermark = true,
	Hitmarker = true,
	HitColor = true,
	CameraFOV = 70,
	HandChams = false,
	HandChamsMode = "ForceField",
	WinterAmbience = false,
	Snow3D = false,
	Fullbright = false,
	PetEnabled = false,
	PetType = "Snowman",
	HatType = "None",
	IceWings = false,
	JumpCircles = false,
	BodyTrail = false,
	KillEffect = "IceBurst",
	EditionFaker = false,
	FakeDevice = "Gamepad",
	AutoFarm = false,
	AutoFarmMode = "Rage",
	AutoBestWeapon = true,
	AutoQueue1v1 = true,
	AutoRematch = true,
	FarmDistance = 14,
	FarmOrbitSpeed = 3,
	AntiAFK = true,
	AutoInject = true,
	ToggleKey = Enum.KeyCode.F,
	AimHoldButton = Enum.UserInputType.MouseButton2,
	SnapKey = Enum.KeyCode.X,
}
CTX.AIM = AIM
CTX.AIM_DEFAULTS = table.clone(AIM)

local hud = create("ScreenGui", {
	Name = "AimHud",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	DisplayOrder = 5,
	Parent = guiParent,
})
local espFolder = create("Folder", { Name = "AimESP", Parent = guiParent })
local cosmeticsFolder = Instance.new("Folder")
cosmeticsFolder.Name = "SnowHubCosmetics"
cosmeticsFolder.Parent = workspace
CTX.cosmeticsFolder = cosmeticsFolder

-- [[ ЯДРО AIM, ESP, EDITIONFAKER, QUICK BAR ]]
local function setupCombatAndESP()
	local setControlsRemote = nil
	local fakerHooked = false
	local lastSentDevice = nil

	local function getSetControlsRemote()
		if setControlsRemote and setControlsRemote.Parent then
			return setControlsRemote
		end
		for _, inst in ipairs(ReplicatedStorage:GetDescendants()) do
			if inst.ClassName == "RemoteEvent" and inst.Name == "SetControls" then
				setControlsRemote = inst
				return inst
			end
		end
		return nil
	end

	local function getRealDevice()
		if UserInputService.VREnabled then return "VR" end
		if detectMobile() then return "Touch" end
		if UserInputService.GamepadEnabled and not UserInputService.KeyboardEnabled then return "Gamepad" end
		return "MouseKeyboard"
	end

	local function pushDeviceToServer(deviceName, force)
		if not force and lastSentDevice == deviceName then return end
		local remote = getSetControlsRemote()
		if not remote then return end
		lastSentDevice = deviceName
		pcall(function() remote:FireServer(deviceName) end)
	end

	local function initFakerHook()
		if fakerHooked then return end
		if not (hookmetamethod and getnamecallmethod and checkcaller) then return end
		fakerHooked = true
		pcall(function()
			local wrap = newcclosure or function(f) return f end
			local oldNamecall
			oldNamecall = hookmetamethod(game, "__namecall", wrap(function(self, ...)
				if not checkcaller() and AIM.EditionFaker then
					local method = getnamecallmethod()
					if method == "FireServer" and typeof(self) == "Instance" and self.ClassName == "RemoteEvent" and self.Name == "SetControls" then
						return oldNamecall(self, AIM.FakeDevice)
					end
				end
				return oldNamecall(self, ...)
			end))
		end)
	end

	local function applyEditionFaker(force)
		if AIM.EditionFaker then
			initFakerHook()
			pushDeviceToServer(AIM.FakeDevice, force)
		elseif lastSentDevice ~= nil then
			pushDeviceToServer(getRealDevice(), true)
			lastSentDevice = nil
		end
	end

	local enabled = true
	local holding = false
	local lockedPart, lockedTarget, aimLook = nil, nil, nil
	local releaseBody = function() end
	local freezeMouse = function() end

	local function isMobileDevice()
		if AIM.DeviceMode == "Mobile" then return true end
		if AIM.DeviceMode == "PC" then return false end
		return detectMobile()
	end
	CTX.isMobileDevice = isMobileDevice

	local function isRmbDown()
		if holding then return true end
		local ok, pressed = pcall(UserInputService.IsMouseButtonPressed, UserInputService, Enum.UserInputType.MouseButton2)
		return ok and pressed or false
	end

	local circle = create("Frame", {
		Name = "FOVCircle",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		BackgroundTransparency = 1,
		Parent = hud,
	})
	round(circle)
	local circleStroke = stroke(circle, currentAccent.Color, 1.8, 0.25)
	onAccent(function() circleStroke.Color = currentAccent.Color end)

	local targetInfo = create("TextLabel", {
		Name = "TargetInfo",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 14),
		Size = UDim2.fromOffset(0, 28),
		BackgroundColor3 = PALETTE.Window,
		BackgroundTransparency = 0.1,
		TextSize = 13,
		TextColor3 = PALETTE.Gold,
		Visible = false,
		AutomaticSize = Enum.AutomaticSize.X,
		_Weight = "ExtraBold",
		Parent = hud,
	})
	padding(targetInfo, 0, 14, 0, 14)
	corner(targetInfo, 14)
	local tiStroke = stroke(targetInfo, currentAccent.Color, 1.5, 0.2)
	onAccent(function() tiStroke.Color = currentAccent.Color end)

	-- [[ QUICK BAR ]]
	local QB_FULL_H = 198
	local quickBar = create("Frame", {
		Name = "QuickBar",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -18, 0, 56),
		Size = UDim2.fromOffset(200, QB_FULL_H),
		BackgroundColor3 = PALETTE.Window,
		BackgroundTransparency = 0.06,
		Active = true,
		Parent = hud,
	})
	corner(quickBar, 16)
	local qbStroke = stroke(quickBar, PALETTE.Border, 1.8, 0)
	onAccent(function() qbStroke.Color = currentAccent.Color end)

	local qbHeader = create("Frame", { Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 1, Parent = quickBar })
	label({
		Position = UDim2.fromOffset(12, 0),
		Size = UDim2.new(1, -40, 1, 0),
		Text = "❄ QUICK BAR",
		TextSize = 12,
		TextColor3 = PALETTE.Title,
		_Weight = "ExtraBold",
		Parent = qbHeader,
	})

	local qbCollapsed = false
	local qbCollapseBtn = create("TextButton", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -8, 0.5, 0),
		Size = UDim2.fromOffset(20, 20),
		BackgroundColor3 = PALETTE.Btn,
		AutoButtonColor = false,
		Text = "−",
		TextSize = 13,
		TextColor3 = PALETTE.Text,
		_Weight = "ExtraBold",
		Parent = qbHeader,
	})
	round(qbCollapseBtn)

	local qbBody = create("Frame", {
		Position = UDim2.fromOffset(8, 30),
		Size = UDim2.new(1, -16, 1, -36),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		Parent = quickBar,
	})
	create("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder, Parent = qbBody })

	local function setQBCollapsed(collapsed)
		qbCollapsed = collapsed
		qbCollapseBtn.Text = qbCollapsed and "+" or "−"
		qbBody.Visible = not qbCollapsed
		tween(quickBar, 0.22, { Size = qbCollapsed and UDim2.fromOffset(200, 30) or UDim2.fromOffset(200, QB_FULL_H) })
	end

	qbCollapseBtn.MouseButton1Click:Connect(function()
		playClick(1.05)
		setQBCollapsed(not qbCollapsed)
	end)

	do
		local draggingQB, dragStartQB, startPosQB = false, nil, nil
		qbHeader.InputBegan:Connect(function(input)
			if isPress(input) then
				draggingQB = true
				dragStartQB = input.Position
				startPosQB = quickBar.Position
			end
		end)
		trackConn(UserInputService.InputChanged:Connect(function(input)
			if draggingQB and isMove(input) then
				local d = input.Position - dragStartQB
				quickBar.Position = UDim2.new(startPosQB.X.Scale, startPosQB.X.Offset + d.X, startPosQB.Y.Scale, startPosQB.Y.Offset + d.Y)
			end
		end))
		trackConn(UserInputService.InputEnded:Connect(function(input)
			if isPress(input) then draggingQB = false end
		end))
	end

	local espObjects = {}
	local function destroyESP(char)
		local o = espObjects[char]
		if not o then return end
		pcall(function() o.highlight:Destroy() end)
		pcall(function() o.billboard:Destroy() end)
		pcall(function() o.tracer:Destroy() end)
		espObjects[char] = nil
	end

	local function updateAutoRotate()
		local myChar = player.Character
		local hum = myChar and myChar:FindFirstChildOfClass("Humanoid")
		if not hum then return end
		if not AIM.TurnBody or not enabled then
			hum.AutoRotate = true
		end
	end

	local function refreshAll()
		for _, f in ipairs(CTX.refreshers) do f() end
		for _, f in ipairs(state.uiRefreshers) do f() end
	end

	local saveConfig = function() end
	local function updateUI()
		local showHud = not state.allHidden
		gui.Enabled = showHud
		hud.Enabled = showHud
		openDock.Visible = showHud
		circle.Visible = showHud and AIM.ShowFOV and enabled
		quickBar.Visible = showHud and AIM.ShowQuickBar
		if not showHud then targetInfo.Visible = false end
		statusLabel.Text = AIM.AutoFarm and "● Фарм" or (enabled and "● Активен" or "● Пауза")
		statusLabel.TextColor3 = AIM.AutoFarm and PALETTE.Gold or (enabled and PALETTE.Green or PALETTE.SubText)
		if CTX.syncVisuals then CTX.syncVisuals() end
		refreshAll()
		saveConfig(true)
	end
	state.updateUI = updateUI

	function state.setStealth(hide)
		state.allHidden = hide == true
		if state.allHidden then
			menuVisible = false
			holder.Visible = false
			popScale.Scale = 0
			state.freeMouse.Visible = false
			blur.Size = 0
			for char in pairs(espObjects) do destroyESP(char) end
		end
		updateUI()
		updateBlur()
	end

	local function applyConfig()
		circle.Size = UDim2.fromOffset(AIM.FOV * 2, AIM.FOV * 2)
		applyEditionFaker(false)
		if CTX.onConfigChanged then CTX.onConfigChanged() end
		updateUI()
	end
	CTX.applyConfig = applyConfig

	local function makeQuickRow(title, getter, toggler)
		local r = create("TextButton", {
			Size = UDim2.new(1, 0, 0, 27),
			BackgroundColor3 = PALETTE.Card,
			AutoButtonColor = false,
			Text = "",
			Parent = qbBody,
		})
		corner(r, 8)
		label({
			Position = UDim2.fromOffset(10, 0),
			Size = UDim2.new(1, -50, 1, 0),
			Text = title,
			TextSize = 12,
			TextColor3 = PALETTE.Text,
			Parent = r,
		})
		local pill = create("Frame", {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -6, 0.5, 0),
			Size = UDim2.fromOffset(32, 16),
			BackgroundColor3 = PALETTE.TrackOff,
			Parent = r,
		})
		round(pill)
		local dot = create("Frame", {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 2, 0.5, 0),
			Size = UDim2.fromOffset(12, 12),
			BackgroundColor3 = PALETTE.White,
			Parent = pill,
		})
		round(dot)

		table.insert(CTX.refreshers, function()
			local on = getter()
			pill.BackgroundColor3 = on and PALETTE.ToggleOn or PALETTE.TrackOff
			dot.Position = on and UDim2.new(1, -14, 0.5, 0) or UDim2.new(0, 2, 0.5, 0)
		end)
		r.MouseButton1Click:Connect(function()
			playClick(getter() and 0.92 or 1.18)
			toggler()
		end)
	end

	makeQuickRow("Аимбот", function() return enabled end, function()
		enabled = not enabled
		updateAutoRotate()
		updateUI()
	end)
	makeQuickRow("Сквозь стены", function() return AIM.AimThroughWalls end, function()
		AIM.AimThroughWalls = not AIM.AimThroughWalls
		AIM.WallCheck = not AIM.AimThroughWalls
		applyConfig()
	end)
	makeQuickRow("Автострел", function() return AIM.AutoShoot ~= "Off" end, function()
		AIM.AutoShoot = (AIM.AutoShoot == "Off") and "All" or "Off"
		applyConfig()
	end)
	makeQuickRow("ESP", function() return AIM.ESP end, function()
		AIM.ESP = not AIM.ESP
		applyConfig()
	end)
	makeQuickRow("Автофарм", function() return AIM.AutoFarm end, function()
		AIM.AutoFarm = not AIM.AutoFarm
		applyConfig()
	end)

	local function getVal(key)
		if key == "enabled" then return enabled end
		return AIM[key]
	end

	local function aimToggle(cardBox, title, key)
		local api = addToggle(cardBox, title, getVal(key), function(on)
			if key == "enabled" then
				enabled = on
				updateAutoRotate()
			elseif key == "AimThroughWalls" then
				AIM.AimThroughWalls = on
				AIM.WallCheck = not on
			elseif key == "WallCheck" then
				AIM.WallCheck = on
				AIM.AimThroughWalls = not on
			elseif key == "ShowQuickBar" then
				AIM.ShowQuickBar = on
				if on then setQBCollapsed(false) end
			else
				AIM[key] = on
			end
			applyConfig()
		end)
		table.insert(CTX.refreshers, function() api.Sync(getVal(key)) end)
		return api
	end

	local function aimSlider(cardBox, title, key, minV, maxV, scale, suffix, formatter)
		local api = addSlider(cardBox, title, minV, maxV, math.floor(AIM[key] * scale + 0.5), suffix, function(v)
			AIM[key] = v / scale
			applyConfig()
		end, formatter)
		table.insert(CTX.refreshers, function() api.Sync(math.floor(AIM[key] * scale + 0.5)) end)
		return api
	end

	local function aimChoice(cardBox, title, key, options)
		local api = addChoice(cardBox, title, options, function() return AIM[key] end, function(v)
			AIM[key] = v
			applyConfig()
		end)
		table.insert(CTX.refreshers, api.Sync)
		return api
	end

	CTX.aimToggle = aimToggle
	CTX.aimSlider = aimSlider
	CTX.aimChoice = aimChoice

	do
		local quickCard = createFullCard(homePage, "Быстрые переключатели")
		aimToggle(quickCard, "Аимбот (вкл/выкл)", "enabled")
		aimToggle(quickCard, "Автофарм 1v1 (с авто-инжектом)", "AutoFarm")
		aimToggle(quickCard, "Аим сквозь стены", "AimThroughWalls")
		aimToggle(quickCard, "Подсветка игроков (ESP)", "ESP")
	end

	-- [[ ВКЛАДКА АИМБОТ ]]
	do
		local cLeft, cRight = createTwoCards(aimPage, "Основное", "Автострел и поворот тела")
		aimToggle(cLeft, "Включить аимбот", "enabled")
		aimToggle(cLeft, "Аим сквозь стены", "AimThroughWalls")
		aimToggle(cLeft, "Только голова", "HeadOnly")
		aimToggle(cLeft, "ПК: по зажатию ПКМ", "HoldToAim")
		aimToggle(cLeft, "ПКМ сквозь стены", "HoldThroughWalls")
		aimToggle(cLeft, "Мгновенная наводка", "InstantSnap")
		aimChoice(cLeft, "Часть тела", "AimPart", {
			{ "Head", "Голова" },
			{ "UpperTorso", "Торс" },
			{ "HumanoidRootPart", "Центр" },
		})
		aimChoice(cLeft, "Приоритет цели", "TargetPriority", {
			{ "FOV", "По FOV" },
			{ "Distance", "Ближний" },
			{ "Health", "Мин. HP" },
		})
		aimChoice(cLeft, "Режим камеры", "AimMode", {
			{ "Override", "Rivals" },
			{ "Classic", "Обычный" },
		})

		aimChoice(cRight, "Автострел", "AutoShoot", {
			{ "All", "Везде" },
			{ "Phone", "Телефон" },
			{ "Off", "Выкл" },
		})
		aimToggle(cRight, "Поворот тела на цель", "TurnBody")
		aimToggle(cRight, "Поворот тела и на ПК", "TurnBodyAllDevices")
		aimChoice(cRight, "Режим поворота тела", "BodyTurnMode", {
			{ "Instant", "Мгновенно" },
			{ "Rigid", "Жёсткий" },
		})
		aimToggle(cRight, "KnifeAuto (Нож 150)", "KnifeAuto")
		aimToggle(cRight, "Не целиться в своих", "TeamCheck")
		aimToggle(cRight, "Проверка стен", "WallCheck")
		aimToggle(cRight, "Без тряски камеры", "NoCameraShake")
		aimToggle(cRight, "Показывать круг FOV", "ShowFOV")
		aimToggle(cRight, "Плашка цели сверху", "ShowTargetInfo")

		local slidersCard = createFullCard(aimPage, "Точная настройка аимбота")
		aimSlider(slidersCard, "Скорость наводки", "Smoothness", 5, 100, 100, "%")
		aimSlider(slidersCard, "Радиус круга FOV", "FOV", 30, 400, 1, " px")
		aimSlider(slidersCard, "Упреждение (Предикт)", "Prediction", 0, 300, 1000, " ms")
		aimSlider(slidersCard, "Высота точки головы", "AimHeight", -100, 100, 100, "", function(v) return string.format("%+.2f", v / 100) end)
		aimSlider(slidersCard, "Угол автострела", "AutoShootAngle", 1, 30, 1, "°")
		aimSlider(slidersCard, "Задержка выстрела", "AutoShootDelay", 0, 500, 1000, " ms")
		aimSlider(slidersCard, "Дальность ножа", "KnifeAutoRange", 3, 20, 1, " st")
	end

	-- [[ ВКЛАДКА ДВИЖЕНИЕ ]]
	do
		local mLeft, mRight = createTwoCards(movePage, "Движение в бою", "Панель и камера")
		aimToggle(mLeft, "BunnyHop (Авто-прыжки)", "BunnyHop")
		aimToggle(mLeft, "Crouch Spam (Присед)", "CrouchSpam")
		aimToggle(mLeft, "Удерживать цель", "StickyTarget")

		aimToggle(mRight, "Показывать Quick Bar", "ShowQuickBar")
		aimToggle(mRight, "Фиксировать мышь", "FreezeMouse")
		aimChoice(mRight, "Устройство", "DeviceMode", {
			{ "Auto", "Авто" },
			{ "PC", "ПК" },
			{ "Mobile", "Телефон" },
		})

		local fakerCard = createFullCard(movePage, "EditionFaker (Спуфер устройства)")
		aimToggle(fakerCard, "Включить EditionFaker", "EditionFaker")
		aimChoice(fakerCard, "Устройство для сервера", "FakeDevice", {
			{ "Gamepad", "Геймпад" },
			{ "Touch", "Телефон" },
			{ "MouseKeyboard", "ПК" },
			{ "VR", "VR" },
			{ "Unknown", "Скрыть" },
		})
	end

	-- [[ СОХРАНЕНИЕ И СБРОС КОНФИГА ]]
	local SAVE_KEYS = {}
	for k, v in pairs(CTX.AIM_DEFAULTS) do
		local t = typeof(v)
		if t == "boolean" or t == "number" or t == "string" then
			table.insert(SAVE_KEYS, k)
		end
	end
	table.sort(SAVE_KEYS)

	local CONFIG_FILE = "SnowHub_v10_NY.cfg"
	local function exportConfig()
		local parts = {
			"enabled=" .. (enabled and "1" or "0"),
			"ui_Accent=" .. CONFIG.Accent,
			"ui_Transparency=" .. string.format("%g", CONFIG.Transparency),
			"ui_MenuScale=" .. string.format("%g", CONFIG.MenuScale),
			"ui_Blur=" .. (CONFIG.Blur and "1" or "0"),
			"ui_BlurSize=" .. tostring(CONFIG.BlurSize),
			"ui_Snowfall=" .. (CONFIG.Snowfall and "1" or "0"),
			"ui_Garland=" .. (CONFIG.Garland and "1" or "0"),
			"ui_GarlandMode=" .. CONFIG.GarlandMode,
			"ui_Ornaments=" .. (CONFIG.Ornaments and "1" or "0"),
			"ui_ButtonSounds=" .. (CONFIG.ButtonSounds and "1" or "0"),
			"ui_SoundVolume=" .. string.format("%g", CONFIG.SoundVolume),
			"ui_CompactMode=" .. (CONFIG.CompactMode and "1" or "0"),
			"ui_Notifications=" .. (CONFIG.Notifications and "1" or "0"),
		}
		for _, k in ipairs(SAVE_KEYS) do
			local v = AIM[k]
			if type(v) == "boolean" then v = v and "1" or "0"
			elseif type(v) == "number" then v = string.format("%g", v)
			elseif type(v) == "string" then v = string.gsub(v, ";", "")
			end
			table.insert(parts, k .. "=" .. tostring(v))
		end
		return table.concat(parts, ";")
	end

	local function importConfig(raw)
		if type(raw) ~= "string" then return end
		local hasWallAim, hasWallCheck = false, false
		for pair in string.gmatch(raw, "[^;]+") do
			local k, v = string.match(pair, "^%s*([%w_]+)%s*=%s*(.-)%s*$")
			if k == "enabled" then
				enabled = (v == "1")
			elseif k == "ui_Accent" then
				setAccent(v)
			elseif k == "ui_Transparency" and tonumber(v) then
				CONFIG.Transparency = math.clamp(tonumber(v), 0, 0.8)
				main.BackgroundTransparency = CONFIG.Transparency
			elseif k == "ui_MenuScale" and tonumber(v) then
				CONFIG.MenuScale = math.clamp(tonumber(v), 0.6, 1.3)
				fitToScreen()
			elseif k == "ui_Blur" then
				CONFIG.Blur = (v == "1")
			elseif k == "ui_BlurSize" and tonumber(v) then
				CONFIG.BlurSize = math.clamp(tonumber(v), 0, 25)
			elseif k == "ui_Snowfall" then
				CONFIG.Snowfall = (v == "1")
				snowLayer.Visible = CONFIG.Snowfall
			elseif k == "ui_Garland" then
				CONFIG.Garland = (v == "1")
				garlandFrame.Visible = CONFIG.Garland
			elseif k == "ui_GarlandMode" then
				CONFIG.GarlandMode = v
			elseif k == "ui_Ornaments" then
				CONFIG.Ornaments = (v == "1")
				ornamentLayer.Visible = CONFIG.Ornaments
			elseif k == "ui_ButtonSounds" then
				CONFIG.ButtonSounds = (v == "1")
			elseif k == "ui_SoundVolume" and tonumber(v) then
				CONFIG.SoundVolume = math.clamp(tonumber(v), 0, 1)
			elseif k == "ui_CompactMode" then
				CONFIG.CompactMode = (v == "1")
			elseif k == "ui_Notifications" then
				CONFIG.Notifications = (v == "1")
			elseif k and CTX.AIM_DEFAULTS[k] ~= nil then
				local def = CTX.AIM_DEFAULTS[k]
				if type(def) == "boolean" then
					AIM[k] = (v == "1" or v == "true")
					if k == "AimThroughWalls" then hasWallAim = true end
					if k == "WallCheck" then hasWallCheck = true end
				elseif type(def) == "number" and tonumber(v) then
					AIM[k] = tonumber(v)
				elseif type(def) == "string" then
					AIM[k] = v
				end
			end
		end
		if hasWallAim then
			AIM.WallCheck = not AIM.AimThroughWalls
		elseif hasWallCheck then
			AIM.AimThroughWalls = not AIM.WallCheck
		end
	end

	saveConfig = function(silent)
		pcall(function()
			if writefile then writefile(CONFIG_FILE, exportConfig()) end
		end)
		if not silent then
			notify("Сохранено", "Настройки Snow Hub записаны.", 2.5)
		end
	end
	state.saveAll = saveConfig

	state.resetAll = function()
		for k, v in pairs(CTX.AIM_DEFAULTS) do AIM[k] = v end
		enabled = true
		for k, v in pairs(CONFIG_DEFAULTS) do CONFIG[k] = v end
		main.BackgroundTransparency = CONFIG.Transparency
		snowLayer.Visible = CONFIG.Snowfall
		garlandFrame.Visible = CONFIG.Garland
		ornamentLayer.Visible = CONFIG.Ornaments
		setAccent(CONFIG.Accent)
		setQBCollapsed(false)
		fitToScreen()
		updateBlur()
		applyConfig()
		notify("Сброс", "Настройки возвращены по умолчанию.", 2.5)
	end

	CTX.loadSavedConfig = function()
		pcall(function()
			if isfile and readfile and isfile(CONFIG_FILE) then
				importConfig(readfile(CONFIG_FILE))
			end
		end)
		applyConfig()
	end

	-- [[ ВВОД ]]
	trackConn(UserInputService.InputBegan:Connect(function(input, processed)
		if input.UserInputType == AIM.AimHoldButton and not menuVisible then
			holding = true
			return
		end
		if bindingKey or UserInputService:GetFocusedTextBox() then return end

		local key = input.KeyCode
		if key == CONFIG.HideAllKey then
			state.setStealth(not state.allHidden)
			return
		end
		if processed or state.allHidden then return end

		if key == AIM.ToggleKey then
			enabled = not enabled
			updateAutoRotate()
			updateUI()
		elseif key == AIM.AutoShootKey then
			AIM.AutoShoot = (AIM.AutoShoot == "Off") and "All" or "Off"
			notify("Автострел", AIM.AutoShoot == "Off" and "Выключен" or "Включён", 2)
			applyConfig()
		elseif key == AIM.SnapKey then
			AIM.InstantSnap = not AIM.InstantSnap
			applyConfig()
		end
	end))

	trackConn(UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == AIM.AimHoldButton then
			holding = false
			if not AIM.AutoFarm then
				lockedPart, lockedTarget, aimLook = nil, nil, nil
				releaseBody()
				freezeMouse(false)
			end
		end
	end))

	trackConn(UserInputService.WindowFocusReleased:Connect(function()
		holding = false
		if not AIM.AutoFarm then
			lockedPart, lockedTarget, aimLook = nil, nil, nil
			releaseBody()
			freezeMouse(false)
		end
	end))

	-- [[ КОМАНДЫ И ОРУЖИЕ ]]
	local TEAM_FIELDS = { "Team", "TeamName", "TeamId", "TeamID", "TeamColor", "Side", "Squad" }
	local function readTeam(inst)
		if not inst then return nil end
		for _, field in ipairs(TEAM_FIELDS) do
			local ok, attr = pcall(inst.GetAttribute, inst, field)
			if ok and attr ~= nil and attr ~= "" then return tostring(attr) end
			local v = inst:FindFirstChild(field)
			if v and v:IsA("ValueBase") and v.Value ~= nil and v.Value ~= "" then
				return typeof(v.Value) == "Instance" and v.Value.Name or tostring(v.Value)
			end
		end
		return nil
	end

	local function teamOf(plr)
		if not plr then return nil end
		local k = readTeam(plr) or readTeam(plr.Character) or readTeam(plr:FindFirstChild("leaderstats"))
		if k then return "a:" .. k end
		if plr.Team then return "t:" .. plr.Team.Name end
		if not plr.Neutral then return "c:" .. plr.TeamColor.Name end
		return nil
	end

	local teamCache = { at = -1, keys = {}, mine = nil, ffa = false }
	local function updateTeamCache()
		if os.clock() - teamCache.at < 0.25 then return end
		teamCache.at = os.clock()
		local keys = {}
		local mine = teamOf(player)
		local all, same = 0, 0
		for _, plr in ipairs(Players:GetPlayers()) do
			local k = teamOf(plr)
			keys[plr] = k or false
			all += 1
			if k ~= nil and k == mine then same += 1 end
		end
		teamCache.keys, teamCache.mine, teamCache.ffa = keys, mine, (all >= 2 and same == all)
	end

	local function isTeammate(plr)
		if not plr or plr == player or AIM.TeamMode == "Off" then return false end
		updateTeamCache()
		if teamCache.ffa or not teamCache.mine then return false end
		local theirs = teamCache.keys[plr]
		if theirs == nil then theirs = teamOf(plr) or false end
		return theirs ~= false and theirs == teamCache.mine
	end
	CTX.isTeammate = isTeammate

	local function aliveHumanoid(char)
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		return (hum and hum.Health > 0) and hum or nil
	end
	CTX.aliveHumanoid = aliveHumanoid

	local function getTargets()
		local list = {}
		for _, plr in ipairs(Players:GetPlayers()) do
			if plr ~= player and plr.Character then
				table.insert(list, { char = plr.Character, plr = plr, name = plr.DisplayName })
			end
		end
		return list
	end
	CTX.getTargets = getTargets

	local MELEE_KW = {
		knife = true, blade = true, katana = true, sword = true, dagger = true,
		scythe = true, axe = true, machete = true, karambit = true, butterfly = true,
		bat = true, crowbar = true, hammer = true, fists = true, melee = true, balisong = true,
	}
	local function isNameMelee(name)
		local lower = string.lower(tostring(name or ""))
		for kw in pairs(MELEE_KW) do
			if string.find(lower, kw, 1, true) then return true end
		end
		return false
	end

	local function getHeldItem(char)
		if not char then return nil end
		local tool = char:FindFirstChildOfClass("Tool")
		if tool then
			local melee = tool:GetAttribute("Melee") == true
				or tool:GetAttribute("IsMelee") == true
				or tool:GetAttribute("WeaponType") == "Melee"
				or isNameMelee(tool.Name)
			return { Tool = tool, Name = tool.Name, IsMelee = melee }
		end
		local attrName = char:GetAttribute("EquippedWeapon") or char:GetAttribute("CurrentWeapon") or char:GetAttribute("Weapon")
		if attrName then
			return { Tool = nil, Name = tostring(attrName), IsMelee = isNameMelee(attrName) }
		end
		return nil
	end
	CTX.getHeldItem = getHeldItem

	local lastKnifeHeavy = 0
	local function tryKnifeHeavy(myRoot, enemyRoot, tool)
		if not (myRoot and enemyRoot and tool) then return false end
		local toMe = myRoot.Position - enemyRoot.Position
		if toMe.Magnitude < 0.01 or toMe.Magnitude > (AIM.KnifeAutoRange or 7) then return false end
		if enemyRoot.CFrame.LookVector:Dot(toMe.Unit) >= -0.35 then return false end

		pcall(function() tool:Activate() end)
		task.spawn(function()
			pcall(function()
				if mouse2click then mouse2click()
				elseif mouse2press and mouse2release then
					mouse2press()
					task.wait(0.03)
					mouse2release()
				end
			end)
		end)
		local evt = tool:FindFirstChild("Heavy") or tool:FindFirstChild("Secondary") or tool:FindFirstChild("HeavyAttack")
		if evt and evt:IsA("RemoteEvent") then
			pcall(function() evt:FireServer("Heavy") end)
		end
		return true
	end

	-- [[ ОПТИМИЗИРОВАННЫЙ РЕЙКАСТ ]]
	local rayParams = RaycastParams.new()
	rayParams.FilterType = Enum.RaycastFilterType.Exclude
	rayParams.IgnoreWater = true

	local viewCache = { at = 0, list = {} }
	local function getViewmodelIgnore()
		local now = os.clock()
		if now - viewCache.at > 1.0 then
			viewCache.at = now
			local list = {}
			for _, child in ipairs(workspace:GetChildren()) do
				if child:IsA("Model") then
					local ln = string.lower(child.Name)
					if string.find(ln, "view", 1, true) or string.find(ln, "arm", 1, true) then
						table.insert(list, child)
					end
				end
			end
			viewCache.list = list
		end
		return viewCache.list
	end

	local PART_NAMES = {
		Head = { "Head" },
		UpperTorso = { "UpperTorso", "Torso" },
		HumanoidRootPart = { "HumanoidRootPart", "Torso" },
	}
	local function getAimPart(char)
		local pName = AIM.HeadOnly and "Head" or AIM.AimPart
		for _, n in ipairs(PART_NAMES[pName] or { pName }) do
			local p = char:FindFirstChild(n)
			if p and p:IsA("BasePart") then return p end
		end
		return char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart")
	end
	CTX.getAimPart = getAimPart

	local function isLineClear(cam, part, targetChar)
		if not (cam and part and targetChar) then return false end
		local origin = cam.CFrame.Position
		local dir = part.Position - origin
		local ignore = { cam, cosmeticsFolder }
		if player.Character then table.insert(ignore, player.Character) end
		for _, vm in ipairs(getViewmodelIgnore()) do
			table.insert(ignore, vm)
		end

		for _ = 1, 5 do
			rayParams.FilterDescendantsInstances = ignore
			local result = workspace:Raycast(origin, dir, rayParams)
			if not result then return true end
			local hit = result.Instance
			if hit:IsDescendantOf(targetChar) then return true end
			local model = hit:FindFirstAncestorOfClass("Model")
			if model and model:FindFirstChildOfClass("Humanoid") then
				table.insert(ignore, model)
			elseif hit.Transparency >= 0.7 or not hit.CanCollide then
				table.insert(ignore, hit)
			else
				return false
			end
		end
		return false
	end
	CTX.isLineClear = isLineClear

	local function isVisibleForAim(cam, part, targetChar)
		if AIM.AutoFarm and AIM.AutoFarmMode == "Rage" then return true end
		if AIM.AimThroughWalls or not AIM.WallCheck then return true end
		if (isRmbDown() or isMobileDevice()) and AIM.HoldThroughWalls then return true end
		return isLineClear(cam, part, targetChar)
	end

	-- [[ ESP + HIT COLOR ]]
	local lastEnemyHP = setmetatable({}, { __mode = "k" })

	local function createESP(char)
		local o = {}
		local hl = Instance.new("Highlight")
		hl.Name = "SnowHubHighlight"
		hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		hl.FillTransparency = 0.85
		hl.OutlineTransparency = 0.05
		hl.Adornee = char
		hl.Parent = char
		o.highlight = hl

		local bb = Instance.new("BillboardGui")
		bb.Name = "ESP_" .. char.Name
		bb.AlwaysOnTop = true
		bb.Size = UDim2.fromOffset(200, 46)
		bb.StudsOffset = Vector3.new(0, 2.6, 0)
		bb.LightInfluence = 0
		bb.Parent = espFolder
		o.billboard = bb

		local function mkLbl(y, h, sz)
			return create("TextLabel", {
				BackgroundTransparency = 1,
				Position = UDim2.fromOffset(0, y),
				Size = UDim2.new(1, 0, 0, h),
				TextSize = sz,
				TextStrokeTransparency = 0.25,
				TextColor3 = PALETTE.White,
				_Weight = "Bold",
				Parent = bb,
			})
		end
		o.name = mkLbl(0, 18, 14)
		o.info = mkLbl(17, 15, 12)

		local hpBack = create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 35),
			Size = UDim2.fromOffset(68, 5),
			BackgroundColor3 = Color3.fromRGB(20, 20, 25),
			Parent = bb,
		})
		corner(hpBack, 3)

		local hpFill = create("Frame", { Parent = hpBack })
		corner(hpFill, 3)
		o.hpBack, o.hpFill = hpBack, hpFill

		o.tracer = create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundTransparency = 0.2,
			Visible = false,
			Parent = hud,
		})

		espObjects[char] = o
		return o
	end

	local espLastUpdate = 0
	local espRayCache = setmetatable({}, { __mode = "k" })

	local function updateESP(cam, targets)
		local now = os.clock()
		for _, t in ipairs(targets) do
			local char = t.char
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if hum and not isTeammate(t.plr) then
				local prev = lastEnemyHP[hum]
				local cur = hum.Health
				if prev ~= nil and cur < prev - 0.1 then
					local isOurTarget = (lockedTarget and lockedTarget.char == char)
					local root = char:FindFirstChild("HumanoidRootPart")
					if isOurTarget or (root and (root.Position - cam.CFrame.Position).Magnitude < 180) then
						CTX.hitFlashUntil[char] = now + 0.25
						if CTX.onEnemyHit then CTX.onEnemyHit(char, prev - cur) end
					end
					if prev > 0 and cur <= 0 then
						local pos = root and root.Position or (char.PrimaryPart and char.PrimaryPart.Position)
						if pos and CTX.onEnemyKill then CTX.onEnemyKill(pos) end
					end
				end
				lastEnemyHP[hum] = cur
			end
		end

		if state.allHidden then
			for char in pairs(espObjects) do destroyESP(char) end
			return
		end
		if now - espLastUpdate < 0.033 then return end
		espLastUpdate = now
		local seen = {}

		if AIM.ESP then
			local myRoot = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			local origin = myRoot and myRoot.Position or cam.CFrame.Position
			local vs = cam.ViewportSize

			for _, t in ipairs(targets) do
				local char = t.char
				local hum = aliveHumanoid(char)
				local root = char:FindFirstChild("HumanoidRootPart") or char.PrimaryPart
				if hum and root then
					local mate = isTeammate(t.plr)
					local dist = (root.Position - origin).Magnitude
					if (AIM.ESPTeammates or not mate) and dist <= AIM.ESPMaxDistance then
						seen[char] = true
						local o = espObjects[char] or createESP(char)
						local visible
						local cached = espRayCache[char]
						if cached and now - cached.t < 0.12 then
							visible = cached.v
						else
							visible = isLineClear(cam, getAimPart(char) or root, char)
							espRayCache[char] = { v = visible, t = now }
						end

						local fillCol, outCol, fillTr
						local hitFlash = AIM.HitColor and (CTX.hitFlashUntil[char] or 0) > now
						if hitFlash then
							fillCol, outCol, fillTr = Color3.fromRGB(255, 255, 255), PALETTE.Gold, 0.35
						elseif mate then
							if AIM.SmartESPColors and not visible then
								fillCol, outCol, fillTr = Color3.fromRGB(170, 255, 195), Color3.fromRGB(235, 255, 240), 0.78
							else
								fillCol, outCol, fillTr = Color3.fromRGB(45, 255, 100), Color3.fromRGB(130, 255, 160), 0.85
							end
						else
							if AIM.SmartESPColors and not visible then
								fillCol, outCol, fillTr = Color3.fromRGB(255, 165, 165), Color3.fromRGB(255, 235, 235), 0.78
							else
								fillCol, outCol, fillTr = Color3.fromRGB(255, 45, 45), Color3.fromRGB(255, 120, 120), 0.85
							end
						end

						o.highlight.Enabled = AIM.ESPHighlight
						o.highlight.FillColor = fillCol
						o.highlight.OutlineColor = outCol
						o.highlight.FillTransparency = fillTr
						o.highlight.OutlineTransparency = 0.05

						o.billboard.Adornee = char:FindFirstChild("Head") or root
						o.billboard.Enabled = AIM.ESPNames or AIM.ESPDistance or AIM.ESPHealth

						o.name.Visible = AIM.ESPNames
						local held = AIM.ESPShowWeapon and getHeldItem(char)
						o.name.Text = t.name .. (held and (" [" .. held.Name .. "]") or "")
						o.name.TextColor3 = fillCol

						o.info.Visible = AIM.ESPDistance
						o.info.Text = math.floor(dist + 0.5) .. " m"

						o.hpBack.Visible = AIM.ESPHealth
						local hp = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
						o.hpFill.Size = UDim2.fromScale(hp, 1)
						o.hpFill.BackgroundColor3 = Color3.fromHSV(hp * 0.33, 0.9, 0.95)

						if AIM.ESPTracers then
							local sp = cam:WorldToViewportPoint(root.Position)
							if sp.Z > 0 then
								local a = Vector2.new(vs.X / 2, vs.Y)
								local b = Vector2.new(sp.X, sp.Y)
								local d = b - a
								o.tracer.BackgroundColor3 = fillCol
								o.tracer.Position = UDim2.fromOffset((a.X + b.X) / 2, (a.Y + b.Y) / 2)
								o.tracer.Size = UDim2.fromOffset(d.Magnitude, 1.5)
								o.tracer.Rotation = math.deg(math.atan2(d.Y, d.X))
								o.tracer.Visible = true
							else
								o.tracer.Visible = false
							end
						else
							o.tracer.Visible = false
						end
					end
				end
			end
		end

		for char in pairs(espObjects) do
			if not seen[char] then destroyESP(char) end
		end
	end

	-- [[ ЦЕЛЕУКАЗАНИЕ И МОМЕНТАЛЬНЫЙ ПОВОРОТ ТЕЛА ]]
	local VISIBLE_PARTS = { "Head", "UpperTorso", "Torso", "HumanoidRootPart" }
	local lockSeenAt = 0

	local function checkTarget(cam, t, center, maxFov, ignoreFov)
		local char = t.char
		if not char.Parent or not aliveHumanoid(char) then return nil end
		if AIM.TeamCheck and isTeammate(t.plr) then return nil end
		if char:FindFirstChildOfClass("ForceField") and AIM.AutoFarm then return nil end
		local part = getAimPart(char)
		if not part then return nil end

		local fovDist = 0
		if not ignoreFov then
			local sp, onScreen = cam:WorldToViewportPoint(part.Position)
			if not onScreen then return nil end
			fovDist = (Vector2.new(sp.X, sp.Y) - center).Magnitude
			if fovDist >= maxFov then return nil end
		end

		if not isVisibleForAim(cam, part, char) then
			if AIM.HeadOnly then return nil end
			local alt = nil
			for _, n in ipairs(VISIBLE_PARTS) do
				local p = char:FindFirstChild(n)
				if p and p ~= part and p:IsA("BasePart") and isVisibleForAim(cam, p, char) then
					alt = p
					break
				end
			end
			if not alt then return nil end
			part = alt
		end
		return part, fovDist
	end

	local function getClosestTarget(cam, targets, current, ignoreFov)
		local vs = cam.ViewportSize
		local center = Vector2.new(vs.X / 2, vs.Y / 2)
		local maxFov = AIM.FOV

		if current and AIM.StickyTarget and not ignoreFov then
			local part = checkTarget(cam, current, center, maxFov * 1.5, false)
			if part then
				lockSeenAt = os.clock()
				return part, current
			end
			if os.clock() - lockSeenAt < math.max(AIM.LockGrace, 0.2)
				and current.char.Parent and aliveHumanoid(current.char)
				and not (AIM.TeamCheck and isTeammate(current.plr)) then
				local p = getAimPart(current.char)
				if p and isVisibleForAim(cam, p, current.char) then return p, current end
			end
		end

		local myRoot = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		local myPos = myRoot and myRoot.Position or cam.CFrame.Position
		local bestPart, bestTarget, bestScore = nil, nil, math.huge

		for _, t in ipairs(targets) do
			local part, fovDist = checkTarget(cam, t, center, maxFov, ignoreFov)
			if part then
				local score = fovDist
				if ignoreFov or AIM.TargetPriority == "Distance" then
					score = (part.Position - myPos).Magnitude
				elseif AIM.TargetPriority == "Health" then
					local hum = aliveHumanoid(t.char)
					score = hum and hum.Health or 9999
				end
				if score < bestScore then
					bestPart, bestTarget, bestScore = part, t, score
				end
			end
		end
		if bestTarget then lockSeenAt = os.clock() end
		return bestPart, bestTarget
	end

	local function aimPosition(part)
		local pos = part.Position
		if part.Name == "Head" then pos += Vector3.new(0, AIM.AimHeight, 0) end
		if AIM.Prediction > 0 then
			local root = part.Parent and part.Parent:FindFirstChild("HumanoidRootPart")
			pos += (root or part).AssemblyLinearVelocity * AIM.Prediction
		end
		return pos
	end

	local function smoothAlpha(dt)
		if AIM.AutoFarm or AIM.InstantSnap or AIM.Smoothness >= 0.95 then return 1 end
		return 1 - (1 - math.clamp(AIM.Smoothness, 0.01, 1)) ^ (dt * 60)
	end

	local function lookCFrame(pos, look)
		if math.abs(look.Y) > 0.999 then
			look = Vector3.new(look.X + 0.001, math.sign(look.Y) * 0.999, look.Z).Unit
		end
		return CFrame.lookAt(pos, pos + look)
	end

	local mouseFrozen, savedSens = false, nil
	freezeMouse = function(frozen)
		if frozen == mouseFrozen then return end
		pcall(function()
			if frozen then
				if savedSens == nil then savedSens = UserInputService.MouseDeltaSensitivity end
				UserInputService.MouseDeltaSensitivity = 0
			elseif savedSens ~= nil then
				UserInputService.MouseDeltaSensitivity = savedSens
				savedSens = nil
			end
		end)
		mouseFrozen = frozen
	end

	local BodyTurn = { Align = nil, Active = false, Hum = nil, SavedAuto = nil }
	releaseBody = function()
		if not BodyTurn.Active then return end
		BodyTurn.Active = false
		if BodyTurn.Align and BodyTurn.Align.Parent then BodyTurn.Align.Enabled = false end
		if BodyTurn.Hum and BodyTurn.Hum.Parent and BodyTurn.SavedAuto ~= nil then
			BodyTurn.Hum.AutoRotate = BodyTurn.SavedAuto
		end
		BodyTurn.SavedAuto = nil
	end

	local function turnBodyTo(look)
		if not AIM.TurnBody then releaseBody(); return end
		if not AIM.TurnBodyAllDevices and not isMobileDevice() and not AIM.AutoFarm then
			releaseBody()
			return
		end
		local flat = Vector3.new(look.X, 0, look.Z)
		if flat.Magnitude < 0.02 then return end
		local char = player.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not hrp or not hum then return end

		if not BodyTurn.Active or BodyTurn.Hum ~= hum then
			BodyTurn.Active = true
			BodyTurn.Hum = hum
			BodyTurn.SavedAuto = hum.AutoRotate
		end
		hum.AutoRotate = false

		if AIM.BodyTurnMode == "Instant" then
			if BodyTurn.Align and BodyTurn.Align.Parent then
				BodyTurn.Align.Enabled = false
			end
			hrp.CFrame = CFrame.lookAt(hrp.Position, hrp.Position + flat.Unit)
			pcall(function() hrp.AssemblyAngularVelocity = Vector3.zero end)
		else
			if not (BodyTurn.Align and BodyTurn.Align.Parent == hrp) then
				local att = hrp:FindFirstChild("AimRootAttachment") or Instance.new("Attachment", hrp)
				att.Name = "AimRootAttachment"
				local align = hrp:FindFirstChild("AimAlign") or Instance.new("AlignOrientation", hrp)
				align.Name = "AimAlign"
				align.Mode = Enum.OrientationAlignmentMode.OneAttachment
				align.Attachment0 = att
				align.MaxTorque = math.huge
				align.MaxAngularVelocity = math.huge
				align.RigidityEnabled = true
				align.Enabled = false
				BodyTurn.Align = align
			end
			BodyTurn.Align.RigidityEnabled = true
			BodyTurn.Align.MaxTorque = math.huge
			BodyTurn.Align.CFrame = CFrame.lookAt(Vector3.zero, flat.Unit)
			BodyTurn.Align.Enabled = true
		end
	end

	RunService:BindToRenderStep("AimMain", Enum.RenderPriority.Camera.Value - 1, function(dt)
		local cam = workspace.CurrentCamera
		if not cam then return end

		if AIM.NoCameraShake then
			local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
			if hum and hum.CameraOffset.Magnitude > 0.8 then
				hum.CameraOffset = hum.CameraOffset.Unit * 0.8
			end
		end

		local targets = getTargets()
		updateESP(cam, targets)

		local farmActive = AIM.AutoFarm and aliveHumanoid(player.Character) ~= nil
		local wantAim
		if farmActive then
			wantAim = true
		elseif state.allHidden then
			wantAim = aliveHumanoid(player.Character) ~= nil and isRmbDown()
		elseif isMobileDevice() then
			wantAim = enabled and not menuVisible and aliveHumanoid(player.Character) ~= nil
		else
			local held = getHeldItem(player.Character)
			wantAim = enabled and not menuVisible and aliveHumanoid(player.Character) ~= nil and (not AIM.HoldToAim or isRmbDown() or (held and held.IsMelee))
		end

		local newPart, newTarget = nil, nil
		if wantAim then
			if farmActive and CTX.farmTarget and CTX.farmTarget.char and aliveHumanoid(CTX.farmTarget.char) then
				newTarget = CTX.farmTarget
				newPart = getAimPart(CTX.farmTarget.char)
			else
				newPart, newTarget = getClosestTarget(cam, targets, lockedTarget, farmActive)
			end
		end
		lockedPart, lockedTarget = newPart, newTarget
		CTX.lockedTarget = lockedTarget

		if not lockedPart then
			aimLook = nil
			freezeMouse(false)
			releaseBody()
			targetInfo.Visible = false
			return
		end

		local want = (aimPosition(lockedPart) - cam.CFrame.Position).Unit
		local nl = (aimLook or cam.CFrame.LookVector):Lerp(want, smoothAlpha(dt))
		aimLook = nl.Magnitude < 1e-3 and want or nl.Unit
		cam.CFrame = lookCFrame(cam.CFrame.Position, aimLook)

		if isVisibleForAim(cam, lockedPart, lockedTarget.char) or farmActive then
			turnBodyTo(aimLook)
		else
			releaseBody()
		end

		freezeMouse(AIM.FreezeMouse and not farmActive)

		if AIM.ShowTargetInfo and not state.allHidden then
			local myRoot = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			local d = myRoot and math.floor((lockedPart.Position - myRoot.Position).Magnitude + 0.5) or 0
			local ew = getHeldItem(lockedTarget.char)
			targetInfo.Text = string.format("🎯 %s%s  •  %d м", lockedTarget.name, ew and (" [" .. ew.Name .. "]") or "", d)
			targetInfo.Visible = true
		else
			targetInfo.Visible = false
		end
	end)

	RunService:BindToRenderStep("AimCameraOverride", Enum.RenderPriority.Last.Value, function()
		if not lockedPart or not aimLook then return end
		local cam = workspace.CurrentCamera
		if cam and (AIM.AimMode == "Override" or AIM.AutoFarm) then
			cam.CFrame = lookCFrame(cam.CFrame.Position, aimLook)
		end
		if AIM.TurnBody and AIM.BodyTurnMode == "Instant" and (AIM.TurnBodyAllDevices or isMobileDevice() or AIM.AutoFarm) then
			turnBodyTo(aimLook)
		end
	end)

	-- ГИБРИДНЫЙ АВТОСТРЕЛ (кнопка по центру экрана, не по углу)
	local firing, lastShot = false, 0
	local function setTrigger(down)
		local tool = player.Character and player.Character:FindFirstChildOfClass("Tool")
		if tool then
			pcall(function()
				if down then tool:Activate() else tool:Deactivate() end
			end)
		end
		if not menuVisible then
			pcall(function()
				if down then
					if mouse1press then
						mouse1press()
					else
						local vp = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(960, 540)
						VirtualInputManager:SendMouseButtonEvent(vp.X * 0.5, vp.Y * 0.5, 0, true, game, 1)
					end
				else
					if mouse1release then
						mouse1release()
					else
						local vp = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(960, 540)
						VirtualInputManager:SendMouseButtonEvent(vp.X * 0.5, vp.Y * 0.5, 0, false, game, 1)
					end
				end
			end)
		end
	end
	CTX.stopFiring = function()
		if firing then
			setTrigger(false)
			firing = false
		end
	end

	RunService:BindToRenderStep("AimAutoShoot", Enum.RenderPriority.Last.Value + 1, function()
		local cam = workspace.CurrentCamera
		local myChar = player.Character
		if not cam or not (myChar and aliveHumanoid(myChar)) or (menuVisible and not AIM.AutoFarm) then
			if firing then setTrigger(false); firing = false end
			return
		end

		local myRoot = myChar:FindFirstChild("HumanoidRootPart")
		local held = getHeldItem(myChar)
		local targets = getTargets()

		if AIM.KnifeAuto and held and held.IsMelee and myRoot then
			local now = os.clock()
			if now - lastKnifeHeavy >= AIM.KnifeAutoCooldown then
				for _, t in ipairs(targets) do
					local ec = t.char
					local er = ec and (ec:FindFirstChild("HumanoidRootPart") or ec.PrimaryPart)
					if er and aliveHumanoid(ec) and not ec:FindFirstChildOfClass("ForceField") and not (AIM.TeamCheck and isTeammate(t.plr)) then
						if tryKnifeHeavy(myRoot, er, held.Tool) then
							lastKnifeHeavy = now
							break
						end
					end
				end
			end
		end

		local allowed = AIM.AutoFarm or (AIM.AutoShoot == "All") or (AIM.AutoShoot == "Phone" and isMobileDevice())
		if not allowed then
			if firing then setTrigger(false); firing = false end
			return
		end

		local shouldFire = false
		local aimDir = cam.CFrame.LookVector
		local candidates = {}

		if lockedPart and lockedTarget and (isLineClear(cam, lockedPart, lockedTarget.char) or (AIM.AutoFarm and AIM.AutoFarmMode == "Rage")) then
			table.insert(candidates, lockedPart)
		elseif not lockedPart and not state.allHidden then
			for _, t in ipairs(targets) do
				local char = t.char
				if char and aliveHumanoid(char) and not char:FindFirstChildOfClass("ForceField") and not (AIM.TeamCheck and isTeammate(t.plr)) then
					local p = getAimPart(char)
					if p and isLineClear(cam, p, char) then table.insert(candidates, p) end
				end
			end
		end

		local maxAngle = AIM.AutoFarm and 25 or (AIM.AutoShootAngle or 10)
		for _, part in ipairs(candidates) do
			local dir = (aimPosition(part) - cam.CFrame.Position).Unit
			local dot = math.clamp(aimDir:Dot(dir), -1, 1)
			if math.deg(math.acos(dot)) <= maxAngle then
				shouldFire = true
				break
			end
		end

		if shouldFire then
			local now = os.clock()
			if (AIM.AutoShootDelay or 0) <= 0 or (now - lastShot >= AIM.AutoShootDelay) then
				if firing then setTrigger(false) end
				setTrigger(true)
				firing = true
				lastShot = now
			end
		elseif firing then
			setTrigger(false)
			firing = false
		end
	end)

	local lastCrouch, crouchDown = 0, false
	trackConn(RunService.Heartbeat:Connect(function()
		local hum = player.Character and aliveHumanoid(player.Character)
		if not hum or menuVisible then
			if crouchDown then
				crouchDown = false
				pcall(function() VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.C, false, game) end)
			end
			return
		end

		if AIM.BunnyHop and hum.MoveDirection.Magnitude > 0.05 and hum.FloorMaterial ~= Enum.Material.Air then
			hum.Jump = true
		end

		local shooting = firing or UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)
		if AIM.CrouchSpam and shooting then
			local now = os.clock()
			if now - lastCrouch >= 0.18 then
				lastCrouch = now
				crouchDown = not crouchDown
				pcall(function() VirtualInputManager:SendKeyEvent(crouchDown, Enum.KeyCode.C, false, game) end)
			end
		elseif crouchDown then
			crouchDown = false
			pcall(function() VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.C, false, game) end)
		end
	end))

	table.insert(state.onClose, function()
		AIM.EditionFaker = false
		pushDeviceToServer(getRealDevice(), true)
		if firing then setTrigger(false) end
		pcall(function() RunService:UnbindFromRenderStep("AimMain") end)
		pcall(function() RunService:UnbindFromRenderStep("AimCameraOverride") end)
		pcall(function() RunService:UnbindFromRenderStep("AimAutoShoot") end)
		releaseBody()
		freezeMouse(false)
		pcall(function() hud:Destroy() end)
		pcall(function() espFolder:Destroy() end)
	end)
end

-- [[ ВИЗУАЛЫ, ПИТОМЦЫ И КОСМЕТИКА ]]
local function setupVisualsAndCosmetics()
	local aimToggle, aimSlider, aimChoice = CTX.aimToggle, CTX.aimSlider, CTX.aimChoice

	do
		local eLeft, eRight = createTwoCards(espPage, "ESP и подсветка", "Информация и эффекты")
		aimToggle(eLeft, "Включить ESP", "ESP")
		aimToggle(eLeft, "Контур (скин видно)", "ESPHighlight")
		aimToggle(eLeft, "Умные цвета за стеной", "SmartESPColors")
		aimToggle(eLeft, "Показывать тиммейтов", "ESPTeammates")
		aimToggle(eLeft, "Watermark (FPS / Ping)", "Watermark")

		aimToggle(eRight, "Ники игроков", "ESPNames")
		aimToggle(eRight, "Оружие в руках", "ESPShowWeapon")
		aimToggle(eRight, "Дистанция в метрах", "ESPDistance")
		aimToggle(eRight, "Полоска здоровья (HP)", "ESPHealth")
		aimToggle(eRight, "Линии (Tracers)", "ESPTracers")
		aimToggle(eRight, "Hitmarker (крестик)", "Hitmarker")
		aimToggle(eRight, "Hit Color (вспышка врага)", "HitColor")

		local wLeft, wRight = createTwoCards(espPage, "Мир и погода", "Оружие и камера")
		aimToggle(wLeft, "Зимняя атмосфера (Ночь)", "WinterAmbience")
		aimToggle(wLeft, "3D-снегопад вокруг игрока", "Snow3D")
		aimToggle(wLeft, "Fullbright (Яркость)", "Fullbright")

		aimToggle(wRight, "Hand / Weapon Chams", "HandChams")
		aimChoice(wRight, "Материал Chams", "HandChamsMode", {
			{ "ForceField", "Сетка" },
			{ "Neon", "Неон" },
			{ "Glass", "Лёд" },
		})

		local distCard = createFullCard(espPage, "Дальность и угол обзора")
		aimSlider(distCard, "Макс. дальность ESP", "ESPMaxDistance", 50, 3000, 1, " m")
		aimSlider(distCard, "FOV камеры", "CameraFOV", 70, 120, 1, "°")
	end

	do
		local cLeft, cRight = createTwoCards(cosPage, "Питомец (Pets)", "Аксессуары и эффекты")
		aimToggle(cLeft, "Включить питомца", "PetEnabled")
		aimChoice(cLeft, "Вид питомца", "PetType", {
			{ "Snowman", "Снеговик" },
			{ "FrostOrb", "Ледяной дух" },
			{ "Star", "Звезда" },
		})
		addInfoText(cLeft, "Летает рядом с плечом и переливается снежными искрами.", PALETTE.SubText)

		aimChoice(cRight, "Головной убор", "HatType", {
			{ "None", "Выкл" },
			{ "Santa", "Шапка Санты" },
			{ "Halo", "Нимб" },
			{ "Crown", "Корона" },
		})
		aimToggle(cRight, "Ледяные крылья", "IceWings")
		aimToggle(cRight, "Jump Circles (Кольца)", "JumpCircles")
		aimToggle(cRight, "Неоновый шлейф (Trail)", "BodyTrail")
		aimChoice(cRight, "Эффект убийства", "KillEffect", {
			{ "IceBurst", "Лёд" },
			{ "Lightning", "Молния" },
			{ "Firework", "Салют" },
			{ "Off", "Выкл" },
		})
	end

	local wmFrame = create("Frame", {
		Name = "Watermark",
		Position = UDim2.fromOffset(16, 14),
		Size = UDim2.fromOffset(0, 28),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = PALETTE.Window,
		BackgroundTransparency = 0.08,
		Parent = hud,
	})
	corner(wmFrame, 10)
	padding(wmFrame, 0, 12, 0, 12)
	local wmStroke = stroke(wmFrame, currentAccent.Color, 1.5, 0.2)
	onAccent(function() wmStroke.Color = currentAccent.Color end)
	local wmText = label({
		Size = UDim2.fromScale(0, 1),
		AutomaticSize = Enum.AutomaticSize.X,
		Text = "❄ SNOW HUB " .. CONFIG.Version .. "  |  60 FPS  |  0 ms",
		TextSize = 12,
		TextColor3 = PALETTE.Title,
		_Weight = "ExtraBold",
		Parent = wmFrame,
	})

	local hmHolder = create("Frame", {
		Name = "Hitmarker",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(26, 26),
		BackgroundTransparency = 1,
		Visible = false,
		Parent = hud,
	})
	local hmLines = {}
	for _, rot in ipairs({ 45, -45 }) do
		local line = create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(18, 2),
			Rotation = rot,
			BackgroundColor3 = PALETTE.White,
			Parent = hmHolder,
		})
		round(line)
		table.insert(hmLines, line)
	end

	local hmHideAt = 0
	CTX.onEnemyHit = function()
		if not AIM.Hitmarker or state.allHidden then return end
		hmHolder.Visible = true
		hmHideAt = os.clock() + 0.16
		for _, l in ipairs(hmLines) do l.BackgroundColor3 = currentAccent.Color end
		pcall(function()
			local s = Instance.new("Sound")
			s.SoundId = "rbxassetid://160432334"
			s.Volume = CONFIG.SoundVolume * 0.45
			s.PlaybackSpeed = 1.25
			s.Parent = gui
			s:Play()
			Debris:AddItem(s, 0.4)
		end)
	end

	CTX.onEnemyKill = function(pos)
		if AIM.KillEffect == "Off" or state.allHidden then return end
		pcall(function()
			local anchor = Instance.new("Part")
			anchor.Anchored = true
			anchor.CanCollide = false
			anchor.Transparency = 1
			anchor.Size = Vector3.new(1, 1, 1)
			anchor.Position = pos
			anchor.Parent = cosmeticsFolder

			if AIM.KillEffect == "Lightning" then
				local bolt = Instance.new("Part")
				bolt.Anchored = true
				bolt.CanCollide = false
				bolt.Material = Enum.Material.Neon
				bolt.Color = PALETTE.Ice
				bolt.Size = Vector3.new(0.9, 60, 0.9)
				bolt.Position = pos + Vector3.new(0, 30, 0)
				bolt.Parent = cosmeticsFolder
				tween(bolt, 0.35, { Transparency = 1, Size = Vector3.new(0.1, 60, 0.1) })
				Debris:AddItem(bolt, 0.4)
			else
				local pe = Instance.new("ParticleEmitter")
				pe.Rate = 0
				pe.Lifetime = NumberRange.new(0.45, 0.9)
				pe.Speed = NumberRange.new(12, 26)
				pe.SpreadAngle = Vector2.new(360, 360)
				pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 0) })
				if AIM.KillEffect == "IceBurst" then
					pe.Color = ColorSequence.new(PALETTE.Ice, PALETTE.White)
				else
					pe.Color = ColorSequence.new({
						ColorSequenceKeypoint.new(0, PALETTE.Red),
						ColorSequenceKeypoint.new(0.5, PALETTE.Gold),
						ColorSequenceKeypoint.new(1, PALETTE.Blue),
					})
				end
				pe.LightEmission = 1
				pe.Parent = anchor
				pe:Emit(35)
			end
			Debris:AddItem(anchor, 1.4)
		end)
	end

	local origLight = {
		ClockTime = Lighting.ClockTime,
		Brightness = Lighting.Brightness,
		Ambient = Lighting.Ambient,
		OutdoorAmbient = Lighting.OutdoorAmbient,
		FogColor = Lighting.FogColor,
		FogEnd = Lighting.FogEnd,
		GlobalShadows = Lighting.GlobalShadows,
	}
	local origFOV = camera.FieldOfView

	local snowPart = nil
	local function syncSnow3D()
		if AIM.Snow3D and not state.allHidden then
			if not snowPart or not snowPart.Parent then
				snowPart = Instance.new("Part")
				snowPart.Name = "Snow3DEmitter"
				snowPart.Anchored = true
				snowPart.CanCollide = false
				snowPart.Transparency = 1
				snowPart.Size = Vector3.new(60, 1, 60)
				snowPart.Parent = cosmeticsFolder

				local pe = Instance.new("ParticleEmitter")
				pe.Color = ColorSequence.new(PALETTE.White)
				pe.Size = NumberSequence.new(0.28)
				pe.Lifetime = NumberRange.new(3, 5)
				pe.Rate = 85
				pe.Speed = NumberRange.new(4, 9)
				pe.EmissionDirection = Enum.NormalId.Bottom
				pe.LightEmission = 0.6
				pe.Parent = snowPart
			end
		elseif snowPart then
			pcall(function() snowPart:Destroy() end)
			snowPart = nil
		end
	end

	local origMat = setmetatable({}, { __mode = "k" })
	local function restoreChams()
		for part, saved in pairs(origMat) do
			if part and part.Parent then
				pcall(function()
					part.Material = saved.Mat
					part.Color = saved.Col
				end)
			end
			origMat[part] = nil
		end
	end

	local function applyChamsStep()
		if not AIM.HandChams then
			if next(origMat) ~= nil then restoreChams() end
			return
		end
		local mat = Enum.Material.ForceField
		if AIM.HandChamsMode == "Neon" then mat = Enum.Material.Neon
		elseif AIM.HandChamsMode == "Glass" then mat = Enum.Material.Glass end

		local containers = { camera }
		local myChar = player.Character
		if myChar then
			local tool = myChar:FindFirstChildOfClass("Tool")
			if tool then table.insert(containers, tool) end
		end
		for _, root in ipairs(containers) do
			for _, desc in ipairs(root:GetDescendants()) do
				if desc:IsA("BasePart") and desc.Transparency < 0.95 then
					if not origMat[desc] then
						origMat[desc] = { Mat = desc.Material, Col = desc.Color }
					end
					desc.Material = mat
					desc.Color = currentAccent.Color
				end
			end
		end
	end

	local petModel, petKey, petPos = nil, nil, nil
	local function destroyPet()
		if petModel then pcall(function() petModel:Destroy() end) end
		petModel, petKey = nil, nil
	end

	local function makePart(parent, size, col, mat, shape)
		local p = Instance.new("Part")
		p.Anchored = true
		p.CanCollide = false
		p.Massless = true
		p.CastShadow = false
		p.Size = size
		p.Color = col
		p.Material = mat or Enum.Material.SmoothPlastic
		if shape then p.Shape = shape end
		p.Parent = parent
		return p
	end

	local function ensurePet()
		if not AIM.PetEnabled or state.allHidden then
			destroyPet()
			return
		end
		if petModel and petModel.Parent and petKey == AIM.PetType then return end
		destroyPet()
		petKey = AIM.PetType

		local m = Instance.new("Model")
		m.Name = "SnowHubPet"
		m.Parent = cosmeticsFolder

		local root = makePart(m, Vector3.new(1.1, 1.1, 1.1), PALETTE.Ice, Enum.Material.Neon, Enum.PartType.Ball)
		m.PrimaryPart = root

		if AIM.PetType == "Snowman" then
			root.Color = PALETTE.White
			root.Material = Enum.Material.Snow
			root.Size = Vector3.new(1.15, 1.15, 1.15)
			local head = makePart(m, Vector3.new(0.8, 0.8, 0.8), PALETTE.White, Enum.Material.Snow, Enum.PartType.Ball)
			head:SetAttribute("Off", Vector3.new(0, 0.85, 0))
			local hat = makePart(m, Vector3.new(0.65, 0.45, 0.65), PALETTE.Red, Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
			hat:SetAttribute("Off", Vector3.new(0, 1.35, 0))
			hat:SetAttribute("RotZ", 90)
			local nose = makePart(m, Vector3.new(0.18, 0.18, 0.45), Color3.fromRGB(255, 130, 30), Enum.Material.Neon)
			nose:SetAttribute("Off", Vector3.new(0, 0.85, -0.45))
		elseif AIM.PetType == "Star" then
			root.Color = PALETTE.Gold
			root.Size = Vector3.new(0.9, 0.9, 0.9)
			local ring = makePart(m, Vector3.new(1.5, 0.16, 1.5), PALETTE.Ice, Enum.Material.Neon)
			ring:SetAttribute("Off", Vector3.zero)
			ring:SetAttribute("Spin", true)
		else
			root.Color = PALETTE.Ice
			root.Transparency = 0.2
			local core = makePart(m, Vector3.new(0.55, 0.55, 0.55), PALETTE.White, Enum.Material.Neon, Enum.PartType.Ball)
			core:SetAttribute("Off", Vector3.zero)
		end

		local pe = Instance.new("ParticleEmitter")
		pe.Color = ColorSequence.new(PALETTE.Ice, PALETTE.White)
		pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.22), NumberSequenceKeypoint.new(1, 0) })
		pe.Lifetime = NumberRange.new(0.5, 1)
		pe.Rate = 12
		pe.Speed = NumberRange.new(0.5, 1.5)
		pe.LightEmission = 1
		pe.Parent = root

		petModel = m
	end

	local charCos = { hat = nil, wings = nil, trail = nil, wingL = nil, wingR = nil, char = nil, hatType = nil }
	local function clearCharCosmetics()
		for _, k in ipairs({ "hat", "wings", "trail" }) do
			if charCos[k] then pcall(function() charCos[k]:Destroy() end); charCos[k] = nil end
		end
		charCos.wingL, charCos.wingR, charCos.hatType = nil, nil, nil
	end

	local function weldPart(parent, part0, c0, size, col, mat, shape)
		local p = Instance.new("Part")
		p.CanCollide = false
		p.Massless = true
		p.CastShadow = false
		p.Size = size
		p.Color = col
		p.Material = mat or Enum.Material.Neon
		if shape then p.Shape = shape end
		p.CFrame = part0.CFrame * c0
		p.Parent = parent
		local w = Instance.new("Weld")
		w.Part0 = part0
		w.Part1 = p
		w.C0 = c0
		w.Parent = p
		return p, w
	end

	local function syncCharCosmetics()
		local char = player.Character
		if not char or state.allHidden then
			clearCharCosmetics()
			return
		end
		if charCos.char ~= char then
			clearCharCosmetics()
			charCos.char = char
		end

		local head = char:FindFirstChild("Head")
		local torso = char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")
		local hrp = char:FindFirstChild("HumanoidRootPart")

		if AIM.HatType ~= "None" and head then
			if not charCos.hat or not charCos.hat.Parent or charCos.hatType ~= AIM.HatType then
				if charCos.hat then pcall(function() charCos.hat:Destroy() end) end
				local hm = Instance.new("Model")
				hm.Name = "SnowHubHat"
				hm.Parent = cosmeticsFolder
				if AIM.HatType == "Halo" then
					weldPart(hm, head, CFrame.new(0, 1.05, 0), Vector3.new(1.5, 0.12, 1.5), PALETTE.Gold, Enum.Material.Neon, Enum.PartType.Cylinder)
				elseif AIM.HatType == "Crown" then
					weldPart(hm, head, CFrame.new(0, 0.62, 0), Vector3.new(1.25, 0.35, 1.25), PALETTE.Gold, Enum.Material.Neon)
					for _, x in ipairs({ -0.45, 0, 0.45 }) do
						weldPart(hm, head, CFrame.new(x, 0.88, -0.5), Vector3.new(0.2, 0.25, 0.2), PALETTE.Ice, Enum.Material.Neon)
					end
				else
					weldPart(hm, head, CFrame.new(0, 0.55, 0), Vector3.new(1.35, 0.22, 1.35), PALETTE.White, Enum.Material.Snow)
					weldPart(hm, head, CFrame.new(0, 0.9, 0.1) * CFrame.Angles(math.rad(-15), 0, 0), Vector3.new(0.95, 0.7, 0.95), PALETTE.Red, Enum.Material.SmoothPlastic)
					weldPart(hm, head, CFrame.new(0, 1.3, 0.25), Vector3.new(0.32, 0.32, 0.32), PALETTE.White, Enum.Material.Neon, Enum.PartType.Ball)
				end
				charCos.hat = hm
				charCos.hatType = AIM.HatType
			end
		elseif charCos.hat then
			pcall(function() charCos.hat:Destroy() end)
			charCos.hat, charCos.hatType = nil, nil
		end

		if AIM.IceWings and torso then
			if not charCos.wings or not charCos.wings.Parent then
				local wm = Instance.new("Model")
				wm.Name = "SnowHubWings"
				wm.Parent = cosmeticsFolder
				local pL, wL = weldPart(wm, torso, CFrame.new(-1.25, 0.3, 0.7) * CFrame.Angles(0, math.rad(25), math.rad(12)), Vector3.new(2.2, 1.1, 0.12), PALETTE.Ice, Enum.Material.ForceField)
				local pR, wR = weldPart(wm, torso, CFrame.new(1.25, 0.3, 0.7) * CFrame.Angles(0, math.rad(-25), math.rad(-12)), Vector3.new(2.2, 1.1, 0.12), PALETTE.Ice, Enum.Material.ForceField)
				pL.Transparency, pR.Transparency = 0.2, 0.2
				charCos.wings, charCos.wingL, charCos.wingR = wm, wL, wR
			end
		elseif charCos.wings then
			pcall(function() charCos.wings:Destroy() end)
			charCos.wings, charCos.wingL, charCos.wingR = nil, nil, nil
		end

		if AIM.BodyTrail and hrp then
			if not charCos.trail or not charCos.trail.Parent then
				local a0 = Instance.new("Attachment", hrp)
				a0.Position = Vector3.new(0, 0.9, 0)
				local a1 = Instance.new("Attachment", hrp)
				a1.Position = Vector3.new(0, -0.9, 0)
				local tr = Instance.new("Trail")
				tr.Attachment0 = a0
				tr.Attachment1 = a1
				tr.Color = ColorSequence.new(currentAccent.Color, PALETTE.Ice)
				tr.Lifetime = 0.45
				tr.LightEmission = 1
				tr.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(1, 1) })
				tr.Parent = hrp
				charCos.trail = tr
			end
		elseif charCos.trail then
			pcall(function() charCos.trail:Destroy() end)
			charCos.trail = nil
		end
	end

	local function spawnJumpCircle(pos)
		local ring = Instance.new("Part")
		ring.Anchored = true
		ring.CanCollide = false
		ring.CastShadow = false
		ring.Shape = Enum.PartType.Cylinder
		ring.Material = Enum.Material.Neon
		ring.Color = currentAccent.Color
		ring.Size = Vector3.new(0.08, 1.2, 1.2)
		ring.CFrame = CFrame.new(pos - Vector3.new(0, 2.7, 0)) * CFrame.Angles(0, 0, math.rad(90))
		ring.Transparency = 0.15
		ring.Parent = cosmeticsFolder
		tween(ring, 0.48, { Size = Vector3.new(0.04, 7.5, 7.5), Transparency = 1 })
		Debris:AddItem(ring, 0.52)
	end

	local function hookJump(char)
		local hum = char:WaitForChild("Humanoid", 5)
		if not hum then return end
		trackConn(hum.StateChanged:Connect(function(_, newState)
			if newState == Enum.HumanoidStateType.Jumping and AIM.JumpCircles and not state.allHidden then
				local hrp = char:FindFirstChild("HumanoidRootPart")
				if hrp then spawnJumpCircle(hrp.Position) end
			end
		end))
	end
	if player.Character then task.spawn(hookJump, player.Character) end
	trackConn(player.CharacterAdded:Connect(function(c)
		task.spawn(hookJump, c)
		task.delay(0.4, syncCharCosmetics)
	end))

	local function syncWorldLighting()
		if AIM.Fullbright then
			Lighting.Brightness = 2.5
			Lighting.Ambient = Color3.fromRGB(190, 190, 190)
			Lighting.OutdoorAmbient = Color3.fromRGB(190, 190, 190)
			Lighting.GlobalShadows = false
		elseif AIM.WinterAmbience then
			Lighting.ClockTime = 0.5
			Lighting.Brightness = 1.4
			Lighting.Ambient = Color3.fromRGB(90, 125, 175)
			Lighting.OutdoorAmbient = Color3.fromRGB(100, 140, 195)
			Lighting.FogColor = Color3.fromRGB(28, 52, 86)
			Lighting.FogEnd = 420
			Lighting.GlobalShadows = origLight.GlobalShadows
		else
			for k, v in pairs(origLight) do Lighting[k] = v end
		end
	end

	CTX.syncVisuals = function()
		wmFrame.Visible = (not state.allHidden) and AIM.Watermark and not CONFIG.CompactMode
		syncWorldLighting()
		syncSnow3D()
		ensurePet()
		syncCharCosmetics()
		if not AIM.HandChams then restoreChams() end
	end

	local fpsAccum, fpsFrames, lastFps, wmTick, visClock = 0, 0, 60, 0, 0
	RunService:BindToRenderStep("SnowHubVisuals", Enum.RenderPriority.Last.Value + 2, function(dt)
		visClock += dt
		fpsAccum += dt
		fpsFrames += 1
		if fpsAccum >= 0.4 then
			lastFps = math.floor(fpsFrames / fpsAccum + 0.5)
			fpsAccum, fpsFrames = 0, 0
		end

		if hmHolder.Visible and os.clock() > hmHideAt then
			hmHolder.Visible = false
		end

		if AIM.CameraFOV ~= 70 and workspace.CurrentCamera then
			workspace.CurrentCamera.FieldOfView = AIM.CameraFOV
		end

		if wmFrame.Visible and os.clock() - wmTick >= 0.5 then
			wmTick = os.clock()
			local ping = 0
			pcall(function()
				ping = math.floor(Stats.Network.ServerStatsItem["Data Ping"]:GetValue() + 0.5)
			end)
			wmText.Text = string.format("❄ SNOW HUB %s  |  %d FPS  |  %d ms", CONFIG.Version, lastFps, ping)
		end

		if snowPart and snowPart.Parent and workspace.CurrentCamera then
			snowPart.Position = workspace.CurrentCamera.CFrame.Position + Vector3.new(0, 22, 0)
		end

		if AIM.HandChams then
			applyChamsStep()
		end

		if petModel and petModel.PrimaryPart then
			local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if hrp then
				local targetPos = (hrp.CFrame * CFrame.new(2.2, 1.5 + math.sin(visClock * 3) * 0.35, 1.1)).Position
				petPos = petPos and petPos:Lerp(targetPos, math.clamp(dt * 7, 0, 1)) or targetPos
				local baseCF = CFrame.lookAt(petPos, petPos + hrp.CFrame.LookVector)
				petModel.PrimaryPart.CFrame = baseCF
				for _, child in ipairs(petModel:GetChildren()) do
					if child:IsA("BasePart") and child ~= petModel.PrimaryPart then
						local off = child:GetAttribute("Off") or Vector3.zero
						local cf = baseCF * CFrame.new(off)
						if child:GetAttribute("RotZ") then
							cf = cf * CFrame.Angles(0, 0, math.rad(child:GetAttribute("RotZ")))
						end
						if child:GetAttribute("Spin") then
							cf = cf * CFrame.Angles(visClock * 2.5, visClock * 3, 0)
						end
						child.CFrame = cf
					end
				end
			end
		end

		if charCos.wingL and charCos.wingR then
			local flap = math.sin(visClock * 4.5) * 14
			charCos.wingL.C0 = CFrame.new(-1.25, 0.3, 0.7) * CFrame.Angles(0, math.rad(25 + flap), math.rad(12))
			charCos.wingR.C0 = CFrame.new(1.25, 0.3, 0.7) * CFrame.Angles(0, math.rad(-25 - flap), math.rad(-12))
		end
	end)

	table.insert(state.onClose, function()
		pcall(function() RunService:UnbindFromRenderStep("SnowHubVisuals") end)
		restoreChams()
		for k, v in pairs(origLight) do pcall(function() Lighting[k] = v end) end
		pcall(function() camera.FieldOfView = origFOV end)
		destroyPet()
		clearCharCosmetics()
		pcall(function() cosmeticsFolder:Destroy() end)
	end)
end

-- [[ АВТОФАРМ 1v1 + АВТОНОМНЫЙ АВТО-ИНЖЕКТ ДЛЯ DELTA / XENO ]]
local function setupAutoFarm()
	local aimToggle, aimSlider, aimChoice = CTX.aimToggle, CTX.aimSlider, CTX.aimChoice
	local farmStatusLbl, injStatusLbl

	local function getExecutorName()
		local ok, name = pcall(function()
			if identifyexecutor then return identifyexecutor() end
			if getexecutorname then return getexecutorname() end
			return nil
		end)
		return (ok and name and name ~= "") and tostring(name) or "Неизвестен"
	end

	local function getQueueFunc()
		return queue_on_teleport
			or queueonteleport
			or (syn and syn.queue_on_teleport)
			or (fluxus and fluxus.queue_on_teleport)
	end

	local function setAutoFlag(active)
		pcall(function()
			if writefile then
				writefile(FLAG_FILE, active and "1" or "0")
			end
		end)
	end

	local function buildBootstrapCode()
		local gid = tostring(game.GameId)
		-- Основной путь: читаем автосохранённый кэш (Delta / Xeno)
		if writefile and readfile and isfile then
			if type(__SELF_BODY) == "string" and #__SELF_BODY > 100 then
				pcall(writefile, CACHE_FILE, __SELF_BODY)
			end
			return table.concat({
				"if not game:IsLoaded() then game.Loaded:Wait() end",
				"local P = game:GetService('Players')",
				"while not P.LocalPlayer do task.wait(0.1) end",
				"local E = (getgenv and getgenv()) or _G",
				"if E.SNOWHUB_BOOT_JOB == game.JobId then return end",
				"local okR = (game.GameId == " .. gid .. " or game.GameId == 6035872082 or game.PlaceId == 17625359962)",
				"if not okR then",
				"  local s, inf = pcall(function() return game:GetService('MarketplaceService'):GetProductInfo(game.PlaceId) end)",
				"  okR = s and inf and type(inf.Name) == 'string' and string.find(string.upper(inf.Name), 'RIVALS', 1, true) ~= nil",
				"end",
				"if not okR then return end",
				"if isfile('" .. FLAG_FILE .. "') and readfile('" .. FLAG_FILE .. "') ~= '1' then return end",
				"E.SNOWHUB_BOOT_JOB = game.JobId",
				"E.SNOWHUB_GAMEID = " .. gid,
				"task.wait(1.5)",
				"if isfile('" .. CACHE_FILE .. "') then",
				"  local src = readfile('" .. CACHE_FILE .. "')",
				"  if type(src) == 'string' and #src > 100 then",
				"    local f = loadstring(src)",
				"    if f then f(src) end",
				"  end",
				"end",
			}, "\n")
		elseif type(__SELF_BODY) == "string" and #__SELF_BODY > 100 then
			-- Резерв без файловой системы: передаём тело напрямую в очередь
			local op = "[" .. "====" .. "["
			local cl = "]" .. "====" .. "]"
			return "if not game:IsLoaded() then game.Loaded:Wait() end\n"
				.. "local P = game:GetService('Players')\n"
				.. "while not P.LocalPlayer do task.wait(0.1) end\n"
				.. "if game.GameId ~= " .. gid .. " and game.GameId ~= 6035872082 then return end\n"
				.. "task.wait(1.5)\n"
				.. "local s = " .. op .. "\n" .. __SELF_BODY .. "\n" .. cl .. "\n"
				.. "local f = loadstring(s); if f then f(s) end"
		end
		return nil
	end

	local teleportQueued = false
	local function syncAutoInject(manual)
		local shouldAuto = AIM.AutoInject and AIM.AutoFarm
		setAutoFlag(shouldAuto)

		local qfn = getQueueFunc()
		if not qfn then
			if injStatusLbl then injStatusLbl.Text = "Инжектор: " .. getExecutorName() .. " (нет queue_on_teleport)" end
			if manual then notify("Авто-инжект", "Этот инжектор не поддерживает queue_on_teleport.", 3.5) end
			return
		end

		if shouldAuto or manual then
			if not teleportQueued or manual then
				local code = buildBootstrapCode()
				if code then
					local ok = pcall(qfn, code)
					if ok then
						teleportQueued = true
						if injStatusLbl then
							injStatusLbl.Text = "Инжектор: " .. getExecutorName() .. " • Авто-инжект ВЗВЕДЁН"
							injStatusLbl.TextColor3 = PALETTE.Green
						end
						if manual then
							notify("Авто-инжект", "Связь с " .. getExecutorName() .. " установлена. Перезапустится сам в Rivals.", 3)
						end
					end
				end
			else
				if injStatusLbl then
					injStatusLbl.Text = "Инжектор: " .. getExecutorName() .. " • Авто-инжект ВЗВЕДЁН"
					injStatusLbl.TextColor3 = PALETTE.Green
				end
			end
		else
			if injStatusLbl then
				injStatusLbl.Text = "Инжектор: " .. getExecutorName() .. " • Ждёт включения Автофарма"
				injStatusLbl.TextColor3 = PALETTE.SubText
			end
		end
	end

	CTX.onConfigChanged = function()
		syncAutoInject(false)
		if not AIM.AutoFarm and CTX.stopFiring then
			CTX.stopFiring()
		end
	end

	trackConn(player.OnTeleport:Connect(function(tpState)
		if tpState == Enum.TeleportState.Started or tpState == Enum.TeleportState.InProgress then
			if state.saveAll then state.saveAll(true) end
			syncAutoInject(false)
		end
	end))

	trackConn(player.Idled:Connect(function()
		if not AIM.AntiAFK or not okVU or not VirtualUser then return end
		pcall(function()
			VirtualUser:CaptureController()
			VirtualUser:ClickButton2(Vector2.new(0, 0))
		end)
	end))

	-- UI вкладки Автофарм
	do
		local fLeft, fRight = createTwoCards(farmPage, "Автофарм 1v1", "Связь с инжектором")
		aimToggle(fLeft, "Включить Автофарм", "AutoFarm")
		aimChoice(fLeft, "Режим боя", "AutoFarmMode", {
			{ "Rage", "Rage (Орбита)" },
			{ "Legit", "Legit (Бег)" },
		})
		aimToggle(fLeft, "Выбирать лучшее оружие", "AutoBestWeapon")
		aimToggle(fLeft, "Авто-поиск 1v1 в лобби", "AutoQueue1v1")
		aimToggle(fLeft, "Авто-рематч / выход", "AutoRematch")
		aimToggle(fLeft, "Anti-AFK (не кикает)", "AntiAFK")

		aimToggle(fRight, "Сам инжектится в Rivals", "AutoInject")
		injStatusLbl = addInfoText(fRight, "Инжектор: " .. getExecutorName(), PALETTE.SubText)
		addInfoText(fRight, "Кэш сохраняется сам — без ссылок и ручных файлов. Работает с Delta и Xeno при перебросе на арену и обратно.", PALETTE.SubText)
		addButton(fRight, "Проверить связь с инжектором", function()
			syncAutoInject(true)
		end)
		farmStatusLbl = addInfoText(fRight, "Статус: Ожидание", PALETTE.Gold)

		local fSliders = createFullCard(farmPage, "Параметры автофарма")
		aimSlider(fSliders, "Дистанция до врага", "FarmDistance", 4, 40, 1, " st")
		aimSlider(fSliders, "Скорость орбиты (Rage)", "FarmOrbitSpeed", 1, 10, 1, "")
	end

	-- Автовыбор лучшего оружия
	local WEAPON_SCORES = {
		{ "minigun", 100 }, { "rpg", 96 }, { "sniper", 94 }, { "paintball", 92 },
		{ "assault", 90 }, { "rifle", 88 }, { "burst", 86 }, { "energy", 85 },
		{ "shotgun", 82 }, { "revolver", 78 }, { "uzi", 76 }, { "smg", 75 },
		{ "crossbow", 74 }, { "bow", 72 }, { "pistol", 65 }, { "handgun", 65 },
		{ "katana", 45 }, { "scythe", 45 }, { "knife", 40 },
	}
	local function scoreWeapon(name, enemyDist)
		local ln = string.lower(tostring(name or ""))
		if enemyDist and enemyDist <= 8 then
			if string.find(ln, "knife", 1, true) or string.find(ln, "katana", 1, true) or string.find(ln, "scythe", 1, true) then
				return 110
			end
		end
		for _, pair in ipairs(WEAPON_SCORES) do
			if string.find(ln, pair[1], 1, true) then
				return pair[2]
			end
		end
		return 50
	end

	local lastEquipCheck = 0
	local function equipBestWeapon(enemyDist)
		if not AIM.AutoBestWeapon then return end
		local now = os.clock()
		if now - lastEquipCheck < 0.8 then return end
		lastEquipCheck = now

		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local bp = player:FindFirstChildOfClass("Backpack")
		if not (char and hum) then return end

		local bestTool, bestScore = nil, -1
		local currentTool = char:FindFirstChildOfClass("Tool")
		if currentTool then
			bestTool = currentTool
			bestScore = scoreWeapon(currentTool.Name, enemyDist)
		end
		if bp then
			for _, t in ipairs(bp:GetChildren()) do
				if t:IsA("Tool") then
					local sc = scoreWeapon(t.Name, enemyDist)
					if sc > bestScore then
						bestScore, bestTool = sc, t
					end
				end
			end
		end

		if bestTool and bestTool ~= currentTool then
			pcall(function() hum:EquipTool(bestTool) end)
		elseif not currentTool then
			pcall(function()
				VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.One, false, game)
				task.wait(0.03)
				VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.One, false, game)
			end)
		end
	end

	-- Клик по кнопкам Ready / Rematch / Lobby
	local lastUiClick = 0
	local AUTO_UI_WORDS = { "REMATCH", "PLAY AGAIN", "READY", "CONFIRM", "RETURN", "LOBBY", "CONTINUE" }
	local function tryClickMatchUI()
		if not AIM.AutoRematch or menuVisible then return end
		local now = os.clock()
		if now - lastUiClick < 2.2 then return end

		for _, inst in ipairs(playerGui:GetDescendants()) do
			if inst:IsA("TextButton") and inst.Visible and inst.AbsoluteSize.X > 20 then
				local txt = string.upper(inst.Text or "")
				for _, kw in ipairs(AUTO_UI_WORDS) do
					if string.find(txt, kw, 1, true) then
						lastUiClick = now
						pcall(function()
							if firesignal then
								firesignal(inst.MouseButton1Click)
							else
								local cx = inst.AbsolutePosition.X + inst.AbsoluteSize.X * 0.5
								local cy = inst.AbsolutePosition.Y + inst.AbsoluteSize.Y * 0.5 + 36
								VirtualInputManager:SendMouseButtonEvent(cx, cy, 0, true, game, 1)
								task.wait(0.04)
								VirtualInputManager:SendMouseButtonEvent(cx, cy, 0, false, game, 1)
							end
						end)
						return
					end
				end
			end
		end
	end

	-- Поиск площадки 1v1 в лобби
	local padCache = { at = 0, pads = {} }
	local function find1v1Pad()
		local now = os.clock()
		if now - padCache.at > 4 then
			padCache.at = now
			local found = {}
			for _, desc in ipairs(workspace:GetDescendants()) do
				if desc:IsA("BasePart") then
					local ln = string.lower(desc.Name)
					local pn = desc.Parent and string.lower(desc.Parent.Name) or ""
					if string.find(ln, "1v1", 1, true) or string.find(pn, "1v1", 1, true)
						or (string.find(pn, "duel", 1, true) and string.find(ln, "pad", 1, true))
						or string.find(ln, "queuepad", 1, true) then
						table.insert(found, desc)
					end
				end
			end
			padCache.pads = found
		end
		if #padCache.pads == 0 then return nil end
		return padCache.pads[math.random(1, #padCache.pads)]
	end

	-- Проверка стены для орбиты (чтобы не телепортило за стену)
	local orbitRay = RaycastParams.new()
	orbitRay.FilterType = Enum.RaycastFilterType.Exclude
	orbitRay.IgnoreWater = true

	local orbitAngle, lastPadTry, lastMoveTo = 0, 0, 0
	trackConn(RunService.Heartbeat:Connect(function(dt)
		if not AIM.AutoFarm then
			CTX.farmTarget = nil
			if farmStatusLbl then farmStatusLbl.Text = "Статус: Выключен" end
			return
		end

		local char = player.Character
		local hum = char and CTX.aliveHumanoid(char)
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if not (hum and hrp) then
			CTX.farmTarget = nil
			tryClickMatchUI()
			if farmStatusLbl then farmStatusLbl.Text = "Статус: Возрождение..." end
			return
		end

		local targets = CTX.getTargets()
		local bestT, bestDist = nil, 280
		for _, t in ipairs(targets) do
			local ec = t.char
			local er = ec and ec:FindFirstChild("HumanoidRootPart")
			if er and CTX.aliveHumanoid(ec) and not ec:FindFirstChildOfClass("ForceField") and not (AIM.TeamCheck and CTX.isTeammate(t.plr)) then
				local d = (er.Position - hrp.Position).Magnitude
				if d < bestDist then
					bestDist, bestT = d, t
				end
			end
		end

		if bestT then
			CTX.farmTarget = bestT
			local enemyRoot = bestT.char:FindFirstChild("HumanoidRootPart")
			if not enemyRoot then return end

			equipBestWeapon(bestDist)
			if farmStatusLbl then
				farmStatusLbl.Text = string.format("Статус: Бой (%s) • %d м", AIM.AutoFarmMode, math.floor(bestDist + 0.5))
			end

			if AIM.AutoFarmMode == "Rage" then
				orbitAngle += dt * (AIM.FarmOrbitSpeed or 3)
				local r = AIM.FarmDistance or 14
				local offset = Vector3.new(math.cos(orbitAngle) * r, 3.5, math.sin(orbitAngle) * r)
				local goalPos = enemyRoot.Position + offset

				-- Оттягиваем точку перед стеной, чтобы не терять видимость врага
				orbitRay.FilterDescendantsInstances = { char, bestT.char, cosmeticsFolder }
				local wallHit = workspace:Raycast(enemyRoot.Position, offset, orbitRay)
				if wallHit then
					goalPos = wallHit.Position - offset.Unit * 2.2
				end

				hrp.CFrame = CFrame.lookAt(goalPos, enemyRoot.Position)
				pcall(function() hrp.AssemblyLinearVelocity = Vector3.zero end)
			else
				local now = os.clock()
				if now - lastMoveTo >= 0.12 then
					lastMoveTo = now
					local desired = AIM.FarmDistance or 14
					local diff = enemyRoot.Position - hrp.Position
					local flat = Vector3.new(diff.X, 0, diff.Z)
					if flat.Magnitude > desired + 2 then
						hum:MoveTo(enemyRoot.Position)
					elseif flat.Magnitude < desired - 3 then
						hum:MoveTo(hrp.Position - flat.Unit * 6)
					else
						local strafe = Vector3.new(-flat.Z, 0, flat.X).Unit * (math.sin(os.clock() * 2.5) >= 0 and 6 or -6)
						hum:MoveTo(hrp.Position + strafe)
					end
					if hum.FloorMaterial ~= Enum.Material.Air and hrp.AssemblyLinearVelocity.Magnitude < 2 then
						hum.Jump = true
					end
				end
			end
		else
			CTX.farmTarget = nil
			tryClickMatchUI()
			if AIM.AutoQueue1v1 then
				local now = os.clock()
				if now - lastPadTry >= 3.5 then
					lastPadTry = now
					local pad = find1v1Pad()
					if pad then
						if farmStatusLbl then farmStatusLbl.Text = "Статус: Поиск 1v1..." end
						if AIM.AutoFarmMode == "Rage" then
							hrp.CFrame = pad.CFrame + Vector3.new(0, 3.5, 0)
						else
							hum:MoveTo(pad.Position)
						end
						if firetouchinterest then
							pcall(function()
								firetouchinterest(hrp, pad, 0)
								task.wait(0.05)
								firetouchinterest(hrp, pad, 1)
							end)
						end
						local pp = pad:FindFirstChildOfClass("ProximityPrompt") or (pad.Parent and pad.Parent:FindFirstChildOfClass("ProximityPrompt"))
						if pp and fireproximityprompt then
							pcall(fireproximityprompt, pp)
						end
					elseif farmStatusLbl then
						farmStatusLbl.Text = "Статус: Ожидание матча"
					end
				end
			elseif farmStatusLbl then
				farmStatusLbl.Text = "Статус: Нет целей рядом"
			end
		end
	end))
end

pcall(setupCombatAndESP)
pcall(setupVisualsAndCosmetics)
pcall(setupAutoFarm)

-- [[ ВКЛАДКА НАСТРОЙКИ ]]
do
	local sLeft, sRight = createTwoCards(setPage, "Новогоднее оформление", "Интерфейс")

	local tSnow = addToggle(sLeft, "Падающие снежинки", CONFIG.Snowfall, function(on)
		CONFIG.Snowfall = on
		snowLayer.Visible = on
	end)
	local tGarland = addToggle(sLeft, "Гирлянда на окне", CONFIG.Garland, function(on)
		CONFIG.Garland = on
		garlandFrame.Visible = on
	end)
	local cGarlandMode = addChoice(sLeft, "Режим гирлянды", {
		{ "Wave", "Волна" },
		{ "Blink", "Мерцание" },
		{ "Gold", "Золото" },
	}, function() return CONFIG.GarlandMode end, function(v)
		CONFIG.GarlandMode = v
	end)
	local tOrnaments = addToggle(sLeft, "Игрушки и сосульки", CONFIG.Ornaments, function(on)
		CONFIG.Ornaments = on
		ornamentLayer.Visible = on
	end)
	local tBlur = addToggle(sLeft, "Размытие фона", CONFIG.Blur, function(on)
		CONFIG.Blur = on
		updateBlur()
	end)

	local tCompact = addToggle(sRight, "Компактный режим", CONFIG.CompactMode, function(on)
		CONFIG.CompactMode = on
		if state.updateUI then state.updateUI() end
	end)
	local tSounds = addToggle(sRight, "Звуки кнопок", CONFIG.ButtonSounds, function(on)
		CONFIG.ButtonSounds = on
	end)
	local tNotif = addToggle(sRight, "Уведомления", CONFIG.Notifications, function(on)
		CONFIG.Notifications = on
	end)

	local winCard = createFullCard(setPage, "Настройка окна")
	local slTrans = addSlider(winCard, "Прозрачность", 0, 80, math.floor(CONFIG.Transparency * 100 + 0.5), "%", function(v)
		CONFIG.Transparency = v / 100
		main.BackgroundTransparency = CONFIG.Transparency
	end)
	local slScale = addSlider(winCard, "Масштаб меню", 60, 130, math.floor(CONFIG.MenuScale * 100 + 0.5), "%", function(v)
		CONFIG.MenuScale = v / 100
		fitToScreen()
	end)
	local slBlur = addSlider(winCard, "Сила размытия", 0, 25, CONFIG.BlurSize, "", function(v)
		CONFIG.BlurSize = v
		updateBlur()
	end)
	local slVol = addSlider(winCard, "Громкость звуков", 0, 100, math.floor(CONFIG.SoundVolume * 100 + 0.5), "%", function(v)
		CONFIG.SoundVolume = v / 100
	end)

	local keysCard = createFullCard(setPage, "Горячие клавиши")
	local kbMenu = addKeybind(keysCard, "Открыть / закрыть меню", "ToggleKey")
	local kbStealth = addKeybind(keysCard, "Скрыть ВСЁ (Стелс)", "HideAllKey")

	table.insert(state.uiRefreshers, function()
		tSnow.Sync(CONFIG.Snowfall)
		tGarland.Sync(CONFIG.Garland)
		cGarlandMode.Sync()
		tOrnaments.Sync(CONFIG.Ornaments)
		tBlur.Sync(CONFIG.Blur)
		tCompact.Sync(CONFIG.CompactMode)
		tSounds.Sync(CONFIG.ButtonSounds)
		tNotif.Sync(CONFIG.Notifications)
		slTrans.Sync(math.floor(CONFIG.Transparency * 100 + 0.5))
		slScale.Sync(math.floor(CONFIG.MenuScale * 100 + 0.5))
		slBlur.Sync(CONFIG.BlurSize)
		slVol.Sync(math.floor(CONFIG.SoundVolume * 100 + 0.5))
		kbMenu.Sync()
		kbStealth.Sync()
	end)
end

-- [[ ВКЛАДКА ПРОФИЛЬ ]]
local profSessionLbl
do
	local pCard = createFullCard(profPage, "Аккаунт Roblox")
	local row = create("Frame", {
		Size = UDim2.new(1, 0, 0, 74),
		BackgroundTransparency = 1,
		LayoutOrder = nextOrder(),
		Parent = pCard,
	})
	local av = create("ImageLabel", {
		Size = UDim2.fromOffset(68, 68),
		BackgroundColor3 = PALETTE.Btn,
		Image = ("rbxthumb://type=AvatarHeadShot&id=%d&w=150&h=150"):format(player.UserId),
		Parent = row,
	})
	round(av)
	stroke(av, PALETTE.Gold, 2, 0.1)

	label({
		Position = UDim2.fromOffset(84, 8),
		Size = UDim2.new(1, -90, 0, 24),
		Text = player.DisplayName,
		TextSize = 18,
		TextColor3 = PALETTE.Text,
		_Weight = "ExtraBold",
		Parent = row,
	})
	label({
		Position = UDim2.fromOffset(84, 34),
		Size = UDim2.new(1, -90, 0, 18),
		Text = "@" .. player.Name .. "  •  ID: " .. player.UserId,
		TextSize = 13,
		TextColor3 = PALETTE.SubText,
		Parent = row,
	})

	local sLeft, sRight = createTwoCards(profPage, "Статистика", "Сессия Snow Hub")
	addInfoText(sLeft, "Возраст аккаунта: " .. player.AccountAge .. " дн.", PALETTE.Text)
	addInfoText(sLeft, "Версия скрипта: " .. CONFIG.Version, PALETTE.Gold)
	profSessionLbl = addInfoText(sRight, "Время в сессии: 00:00", PALETTE.Text)
	addInfoText(sRight, "Режим: Rivals New Year Edition", PALETTE.SubText)
end

if CTX.loadSavedConfig then CTX.loadSavedConfig() end
selectTab(tabs[1])

-- [[ КНОПКИ ОКНА, ПЕРЕТАСКИВАНИЕ И АНИМАЦИИ ]]
minimizeButton.MouseButton1Click:Connect(function()
	playClick(1.0)
	minimized = not minimized
	body.Visible = not minimized
	tween(main, 0.28, { Size = minimized and UDim2.new(1, 0, 0, TOP_H + 6) or UDim2.fromScale(1, 1) })
	updateBlur()
end)

closeButton.MouseButton1Click:Connect(function()
	playClick(0.9)
	setMenuVisible(false)
end)

do
	local pressing, moved, pressStart, dockStart = false, false, nil, nil
	openButton.InputBegan:Connect(function(input)
		if isPress(input) then
			pressing, moved = true, false
			pressStart = Vector2.new(input.Position.X, input.Position.Y)
			local vp = camera.ViewportSize
			dockStart = Vector2.new(
				openDock.Position.X.Scale * vp.X + openDock.Position.X.Offset,
				openDock.Position.Y.Scale * vp.Y + openDock.Position.Y.Offset
			)
		end
	end)
	trackConn(UserInputService.InputChanged:Connect(function(input)
		if pressing and isMove(input) then
			local d = Vector2.new(input.Position.X, input.Position.Y) - pressStart
			if d.Magnitude >= 6 then moved = true end
			if moved then openDock.Position = UDim2.fromOffset(dockStart.X + d.X, dockStart.Y + d.Y) end
		end
	end))
	trackConn(UserInputService.InputEnded:Connect(function(input)
		if pressing and isPress(input) then pressing = false end
	end))
	openButton.MouseButton1Click:Connect(function()
		if moved then moved = false; return end
		playClick(1.1)
		setMenuVisible(not menuVisible)
	end)
end

local dragVelX = 0
do
	local dragging, dragStart, startPos, lastDragX = false, nil, nil, 0
	topBar.InputBegan:Connect(function(input)
		if isPress(input) and not hoveringTopBtn then
			dragging = true
			dragStart = input.Position
			lastDragX = input.Position.X
			startPos = holder.Position
		end
	end)
	trackConn(UserInputService.InputChanged:Connect(function(input)
		if dragging and isMove(input) then
			local d = input.Position - dragStart
			dragVelX = input.Position.X - lastDragX
			lastDragX = input.Position.X
			holder.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
		end
	end))
	trackConn(UserInputService.InputEnded:Connect(function(input)
		if isPress(input) then dragging = false end
	end))
end

trackConn(UserInputService.InputBegan:Connect(function(input, gp)
	if gp or bindingKey or state.allHidden then return end
	if input.KeyCode == CONFIG.ToggleKey then
		playClick(1.08)
		setMenuVisible(not menuVisible)
	end
end))

local clock = 0
trackConn(RunService.RenderStepped:Connect(function(dt)
	if not menuVisible or state.allHidden then return end
	clock += dt

	borderGrad.Rotation = (clock * 24) % 360

	if CONFIG.Garland then
		for _, b in ipairs(garlandBulbs) do
			local glow = 0.5
			if CONFIG.GarlandMode == "Blink" then
				glow = ((math.floor(clock * 2.5) + b.Index) % 2 == 0) and 1 or 0.12
				b.Bulb.BackgroundColor3 = b.BaseColor
				b.Halo.BackgroundColor3 = b.BaseColor
				b.Outer.BackgroundColor3 = b.BaseColor
			elseif CONFIG.GarlandMode == "Gold" then
				glow = 0.5 + 0.5 * math.sin(clock * 2.2 + b.Phase)
				b.Bulb.BackgroundColor3 = PALETTE.Gold
				b.Halo.BackgroundColor3 = PALETTE.Gold
				b.Outer.BackgroundColor3 = PALETTE.Gold
			else
				glow = 0.5 + 0.5 * math.sin(clock * 2.8 + b.Phase)
				b.Bulb.BackgroundColor3 = b.BaseColor
				b.Halo.BackgroundColor3 = b.BaseColor
				b.Outer.BackgroundColor3 = b.BaseColor
			end
			b.Halo.BackgroundTransparency = 0.35 + (1 - glow) * 0.5
			b.Outer.BackgroundTransparency = 0.62 + (1 - glow) * 0.32
		end
	end

	if CONFIG.Ornaments then
		for _, toy in ipairs(baubles) do
			local idle = math.sin(clock * 1.9 + toy.Phase) * 4.5
			local targetAng = math.clamp(idle - dragVelX * 1.35, -28, 28)
			toy.Angle += (targetAng - toy.Angle) * math.clamp(dt * 8, 0, 1)
			toy.Pivot.Rotation = toy.Angle
		end
	end
	dragVelX *= math.max(0, 1 - dt * 10)

	if CONFIG.Snowfall then
		for _, f in ipairs(snowflakes) do
			f.Y += f.SpeedY * dt
			if f.Y > 1.05 then
				f.Y = -0.05
				f.X = math.random()
			end
			local sway = math.sin(clock * 1.5 + f.Phase) * f.Drift
			f.Inst.Position = UDim2.fromScale(f.X + sway, f.Y)
			f.Inst.Rotation = (f.Inst.Rotation + f.RotSpeed * dt) % 360
		end
	end
end))

task.spawn(function()
	local sec = 0
	while gui.Parent do
		local t = string.format("%02d:%02d", math.floor(sec / 60), math.floor(sec % 60))
		if homeSessionLbl then homeSessionLbl.Text = "В игре: " .. t end
		if profSessionLbl then profSessionLbl.Text = "Время в сессии: " .. t end
		sec += task.wait(1)
	end
end)

setMenuVisible(false)
]====]

local fn, err = loadstring(__SNOWHUB_BODY)
if fn then
	fn(__SNOWHUB_BODY)
else
	warn("[SNOW HUB] Ошибка запуска:", err)
end
