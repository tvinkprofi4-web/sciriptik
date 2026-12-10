local __SNOWHUB_BODY = [====[
local __SELF_BODY, __IS_AUTOBOOT = ...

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

local CACHE_FILE = "KlyrixSnow_v11_Cache.lua"
local FLAG_FILE = "KlyrixSnow_v11_AutoFlag.txt"
local GAMEID_FILE = "KlyrixSnow_v11_GameId.txt"
local CONFIG_FILE = "KlyrixSnow_v11.cfg"

-- [[ ЖЁСТКАЯ ЗАЩИТА ОТ ДВОЙНОГО ИНЖЕКТА ]]
if env.SNOWHUB_ACTIVE then
	if __IS_AUTOBOOT and env.SNOWHUB_ACTIVE.JobId == game.JobId then
		-- Уже запущен на этом сервере, отменяем повторный авто-инжект
		return
	end
	-- Ручной перезапуск: сначала полностью выгружаем прошлую копию
	pcall(function()
		if type(env.SNOWHUB_ACTIVE.Unload) == "function" then
			env.SNOWHUB_ACTIVE.Unload()
		end
	end)
	env.SNOWHUB_ACTIVE = nil
	task.wait(0.08)
end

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
	warn("[KLYRIX SNOW] Скрипт работает только в RIVALS.")
	pcall(function()
		game:GetService("StarterGui"):SetCore("SendNotification", {
			Title = "KLYRIX SNOW",
			Text = "Этот скрипт предназначен только для RIVALS.",
			Duration = 5,
		})
	end)
	return
end

env.SNOWHUB_GAMEID = game.GameId
pcall(function()
	if writefile then
		writefile(GAMEID_FILE, tostring(game.GameId))
		if type(__SELF_BODY) == "string" and #__SELF_BODY > 200 then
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

local function shallowClone(t)
	if table.clone then return table.clone(t) end
	local r = {}
	for k, v in pairs(t) do r[k] = v end
	return r
end

-- [[ ПАЛИТРА KLYRIX × NEW YEAR ]]
local PALETTE = {
	Window = Color3.fromRGB(11, 16, 27),       -- Глубокое тёмное стекло Klyrix
	Sidebar = Color3.fromRGB(15, 22, 36),
	Border = Color3.fromRGB(40, 62, 96),
	Card = Color3.fromRGB(18, 27, 45),
	CardStroke = Color3.fromRGB(34, 52, 82),
	Btn = Color3.fromRGB(24, 38, 62),
	TrackOff = Color3.fromRGB(52, 70, 98),
	ToggleOn = Color3.fromRGB(46, 178, 120),
	Title = Color3.fromRGB(232, 245, 255),
	Text = Color3.fromRGB(228, 238, 252),
	SubText = Color3.fromRGB(145, 166, 196),
	TabText = Color3.fromRGB(178, 198, 224),
	Gold = Color3.fromRGB(250, 208, 96),
	Ice = Color3.fromRGB(142, 222, 255),
	Pine = Color3.fromRGB(28, 118, 72),
	PineDark = Color3.fromRGB(18, 84, 50),
	White = Color3.new(1, 1, 1),
	Green = Color3.fromRGB(52, 198, 130),
	Red = Color3.fromRGB(235, 76, 86),
	Blue = Color3.fromRGB(88, 180, 255),
}

local ACCENTS = {
	{ Name = "Ice", Label = "Лёд", Color = Color3.fromRGB(94, 194, 255), Button = Color3.fromRGB(44, 136, 214) },
	{ Name = "Red", Label = "Красный", Color = Color3.fromRGB(235, 76, 86), Button = Color3.fromRGB(196, 48, 60) },
	{ Name = "Green", Label = "Ель", Color = Color3.fromRGB(50, 188, 122), Button = Color3.fromRGB(34, 140, 90) },
	{ Name = "Gold", Label = "Золото", Color = Color3.fromRGB(248, 204, 92), Button = Color3.fromRGB(194, 146, 38) },
}

local CONFIG = {
	Title = "KLYRIX SNOW",
	Subtitle = "New Year",
	Version = "v11.0",
	ToggleKey = Enum.KeyCode.G,
	HideAllKey = Enum.KeyCode.P,
	Accent = "Ice",
	Width = 910,
	Height = 585,
	Transparency = 0.06,
	MenuScale = 1.0,
	Blur = true,
	BlurSize = 10,
	Snowfall = true,
	Garland = true,
	GarlandMode = "Wave", -- "Wave", "Rainbow", "Blink", "Gold"
	Ornaments = true,
	ButtonSounds = true,
	SoundVolume = 0.55,
	CompactMode = false,
	Notifications = true,
}
local CONFIG_DEFAULTS = shallowClone(CONFIG)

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
	unloaded = false,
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
	inMatch = false,
	hitFlashUntil = setmetatable({}, { __mode = "k" }),
}

local function trackConn(conn)
	if conn then table.insert(state.connections, conn) end
	return conn
end

local function applyFont(inst, weight)
	local ok = pcall(function()
		local w = Enum.FontWeight.Medium
		if weight == "ExtraBold" then w = Enum.FontWeight.ExtraBold
		elseif weight == "Bold" then w = Enum.FontWeight.Bold
		elseif weight == "SemiBold" then w = Enum.FontWeight.SemiBold
		end
		inst.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", w, Enum.FontStyle.Normal)
	end)
	if not ok then
		inst.Font = (weight == "Bold" or weight == "ExtraBold") and Enum.Font.GothamBold or Enum.Font.GothamMedium
	end
end

local function create(className, props)
	local inst = Instance.new(className)
	if inst:IsA("GuiObject") then inst.BorderSizePixel = 0 end
	local parent = props.Parent
	local weight = props._Weight
	props.Parent = nil
	props._Weight = nil
	for k, v in pairs(props) do inst[k] = v end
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
		Thickness = thickness or 1.4,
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
	props.TextSize = props.TextSize or 13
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

-- [[ НАДЁЖНЫЙ ДЕТЕКТОР ТЕЛЕФОНА (НЕ ПУТАЕТ ANDROID С ПК) ]]
local function detectMobile()
	if playerGui:FindFirstChild("TouchGui") ~= nil then return true end
	if UserInputService.TouchEnabled and (UserInputService.AccelerometerEnabled or UserInputService.GyroscopeEnabled) then
		return true
	end
	if UserInputService.TouchEnabled and not UserInputService.MouseEnabled then
		return true
	end
	return false
end
local initialMobile = detectMobile()

local GUI_NAME = "KlyrixSnow_v11"

local function getSafeGuiParent()
	local okHui, hui = pcall(function() return gethui and gethui() end)
	if okHui and hui then return hui end
	local okCg, cg = pcall(function() return game:GetService("CoreGui") end)
	if okCg and cg then return cg end
	return playerGui
end
local guiParent = getSafeGuiParent()

for _, oldName in ipairs({ GUI_NAME, "SnowHub_NewYear_v10", "SnowHub_NewYear_v9", "SnowHub_Unique_v8", "AimHud", "AimESP" }) do
	local found = guiParent:FindFirstChild(oldName) or playerGui:FindFirstChild(oldName)
	if found then pcall(function() found:Destroy() end) end
	local oldBlur = Lighting:FindFirstChild(oldName .. "_Blur")
	if oldBlur then pcall(function() oldBlur:Destroy() end) end
end
local oldCos = workspace:FindFirstChild("KlyrixSnowCosmetics") or workspace:FindFirstChild("SnowHubCosmetics")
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

local function fullUnload()
	if state.unloaded then return end
	state.unloaded = true
	pcall(function() blur:Destroy() end)
	for _, conn in ipairs(state.connections) do
		pcall(function() conn:Disconnect() end)
	end
	table.clear(state.connections)
	for _, cleanup in ipairs(state.onClose) do
		pcall(cleanup)
	end
	table.clear(state.onClose)
	pcall(function()
		if gui and gui.Parent then gui:Destroy() end
	end)
	if env.SNOWHUB_ACTIVE and env.SNOWHUB_ACTIVE.Unload == fullUnload then
		env.SNOWHUB_ACTIVE = nil
	end
end

env.SNOWHUB_ACTIVE = {
	JobId = game.JobId,
	Unload = fullUnload,
}

gui.Destroying:Connect(fullUnload)

local function playClick(pitch)
	if not CONFIG.ButtonSounds or state.allHidden or CONFIG.SoundVolume <= 0 then return end
	pcall(function()
		local s = Instance.new("Sound")
		s.SoundId = "rbxassetid://6895079853"
		s.Volume = CONFIG.SoundVolume * 0.35
		s.PlaybackSpeed = pitch or 1.08
		s.Parent = gui
		s:Play()
		Debris:AddItem(s, 0.45)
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
		Size = UDim2.new(1, 0, 0, 60),
		BackgroundColor3 = PALETTE.Window,
		BackgroundTransparency = 0.04,
		AutoButtonColor = false,
		Text = "",
		Parent = wrap,
	})
	corner(toast, 14)
	stroke(toast, currentAccent.Color, 1.6, 0.15)

	label({
		Position = UDim2.fromOffset(14, 9),
		Size = UDim2.new(1, -28, 0, 18),
		Text = "❄ " .. title,
		TextSize = 13,
		TextColor3 = PALETTE.Title,
		_Weight = "ExtraBold",
		Parent = toast,
	})
	label({
		Position = UDim2.fromOffset(14, 29),
		Size = UDim2.new(1, -28, 0, 16),
		Text = text,
		TextSize = 11,
		TextColor3 = PALETTE.SubText,
		Parent = toast,
	})

	tween(wrap, 0.25, { Size = UDim2.new(1, 0, 0, 60) })
	tween(toast, 0.36, { Position = UDim2.fromOffset(0, 0) }, Enum.EasingStyle.Back)

	local closed = false
	local function close()
		if closed then return end
		closed = true
		local anim = tween(toast, 0.26, { Position = UDim2.fromOffset(320, 0) }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		anim.Completed:Connect(function()
			if wrap.Parent then wrap:Destroy() end
		end)
	end
	toast.MouseButton1Click:Connect(close)
	task.delay(duration, close)
end

-- [[ ГЛАВНОЕ ОКНО KLYRIX × NEW YEAR ]]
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

local TOP_H = 86
local SIDEBAR_W = 196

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
corner(main, 22)
local mainStroke = stroke(main, PALETTE.Ice, 2.2, 0.12)
local borderGrad = create("UIGradient", {
	Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, PALETTE.Ice),
		ColorSequenceKeypoint.new(0.3, PALETTE.Border),
		ColorSequenceKeypoint.new(0.65, PALETTE.White),
		ColorSequenceKeypoint.new(1, PALETTE.Ice),
	}),
	Parent = mainStroke,
})

-- Мягкий верхний градиент ночного неба внутри Klyrix-окна
create("UIGradient", {
	Rotation = 90,
	Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(20, 32, 56)),
		ColorSequenceKeypoint.new(0.25, PALETTE.Window),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(9, 13, 22)),
	}),
	Parent = main,
})

-- FreeMouse: Modal включается ТОЛЬКО на ПК, на телефоне всегда выключен
state.freeMouse = create("TextButton", {
	Name = "FreeMouse",
	Modal = false,
	Visible = false,
	Size = UDim2.fromOffset(1, 1),
	BackgroundTransparency = 1,
	Text = "",
	AutoButtonColor = false,
	Parent = main,
})

-- [[ СНЕГОПАД С ПАРАЛЛАКСОМ ]]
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
	local glyphs = { "❄", "❅", "❆", "✦" }
	for _ = 1, 28 do
		local depth = math.random(1, 3)
		local sz = 7 + depth * 4
		local flake = create("TextLabel", {
			Position = UDim2.fromScale(math.random(), math.random()),
			Size = UDim2.fromOffset(sz, sz),
			BackgroundTransparency = 1,
			Text = glyphs[math.random(1, #glyphs)],
			TextSize = sz,
			TextColor3 = PALETTE.Title,
			TextTransparency = 0.22 + (3 - depth) * 0.22,
			Parent = snowLayer,
		})
		table.insert(snowflakes, {
			Inst = flake,
			X = flake.Position.X.Scale,
			Y = flake.Position.Y.Scale,
			SpeedY = 0.028 + depth * 0.02,
			Drift = 0.008 + depth * 0.006,
			RotSpeed = math.random(-38, 38),
			Phase = math.random() * 6.28,
		})
	end
end

-- [[ НОВОГОДНИЙ ДЕКОР: СУГРОБЫ, ХВОЙНЫЕ ВЕТКИ, СОСУЛЬКИ, ГИРЛЯНДА, ШАРЫ ]]
local garlandFrame = create("Frame", {
	Name = "Garland",
	Position = UDim2.fromOffset(0, 0),
	Size = UDim2.new(1, 0, 0, 52),
	BackgroundTransparency = 1,
	ZIndex = 6,
	Visible = CONFIG.Garland,
	Parent = main,
})

local ornamentLayer = create("Frame", {
	Name = "Ornaments",
	Position = UDim2.fromOffset(0, 0),
	Size = UDim2.new(1, 0, 0, 150),
	BackgroundTransparency = 1,
	ZIndex = 7,
	Visible = CONFIG.Ornaments,
	Parent = main,
})

-- Сугробы по верху окна + сосульки + хвойные ветки с ягодами + объёмные ёлочные шары
local baubles = {}
do
	-- Мягкие снежные сугробы вдоль верхней кромки
	local drifts = {
		{ X = 0.04, W = 120, H = 18 }, { X = 0.16, W = 150, H = 14 },
		{ X = 0.30, W = 130, H = 17 }, { X = 0.45, W = 160, H = 15 },
		{ X = 0.62, W = 140, H = 18 }, { X = 0.78, W = 150, H = 14 },
		{ X = 0.93, W = 120, H = 18 },
	}
	for _, dr in ipairs(drifts) do
		local snowCap = create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(dr.X, 0, 0, 2),
			Size = UDim2.fromOffset(dr.W, dr.H),
			BackgroundColor3 = PALETTE.White,
			BackgroundTransparency = 0.12,
			ZIndex = 6,
			Parent = ornamentLayer,
		})
		round(snowCap)
		create("UIGradient", {
			Rotation = 90,
			Color = ColorSequence.new(PALETTE.White, PALETTE.Ice),
			Parent = snowCap,
		})
	end

	-- Хвойные ветки и красные ягоды в верхних углах
	local function addPineCorner(isRight)
		local sign = isRight and -1 or 1
		local baseX = isRight and 1 or 0
		for i = 1, 5 do
			local leaf = create("Frame", {
				AnchorPoint = Vector2.new(isRight and 1 or 0, 0.5),
				Position = UDim2.new(baseX, sign * (4 + i * 7), 0, 8 + i * 4),
				Size = UDim2.fromOffset(38 - i * 3, 9),
				Rotation = sign * (14 + i * 11),
				BackgroundColor3 = (i % 2 == 0) and PALETTE.Pine or PALETTE.PineDark,
				ZIndex = 7,
				Parent = ornamentLayer,
			})
			round(leaf)
		end
		-- Гроздь из 3 красных ягод с бликами
		local berryOffsets = { { 18, 16 }, { 26, 20 }, { 20, 25 } }
		for _, bo in ipairs(berryOffsets) do
			local berry = create("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(baseX, sign * bo[1], 0, bo[2]),
				Size = UDim2.fromOffset(8, 8),
				BackgroundColor3 = PALETTE.Red,
				ZIndex = 8,
				Parent = ornamentLayer,
			})
			round(berry)
			local dot = create("Frame", {
				Position = UDim2.fromScale(0.22, 0.2),
				Size = UDim2.fromOffset(2, 2),
				BackgroundColor3 = PALETTE.White,
				ZIndex = 9,
				Parent = berry,
			})
			round(dot)
		end
	end
	addPineCorner(false)
	addPineCorner(true)

	-- Ледяные сосульки
	local icicleXs = { 0.08, 0.14, 0.23, 0.34, 0.44, 0.53, 0.65, 0.74, 0.84, 0.91 }
	for i, xs in ipairs(icicleXs) do
		local h = 12 + ((i * 9) % 16)
		local ic = create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(xs, 0, 0, 6),
			Size = UDim2.fromOffset(5, h),
			BackgroundColor3 = PALETTE.Ice,
			BackgroundTransparency = 0.28,
			ZIndex = 7,
			Parent = ornamentLayer,
		})
		round(ic)
		create("UIGradient", {
			Rotation = 90,
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.1),
				NumberSequenceKeypoint.new(1, 0.9),
			}),
			Parent = ic,
		})
	end

	-- Объёмные ёлочные игрушки на золотых ниточках с узорами и физикой покачивания
	local toyDefs = {
		{ X = 0.045, Len = 36, Size = 24, Top = Color3.fromRGB(255, 118, 128), Bot = Color3.fromRGB(155, 22, 34), Glyph = "❄", Phase = 0.2 },
		{ X = 0.575, Len = 24, Size = 20, Top = Color3.fromRGB(255, 232, 136), Bot = Color3.fromRGB(178, 122, 18), Glyph = "★", Phase = 1.7 },
		{ X = 0.815, Len = 32, Size = 22, Top = Color3.fromRGB(130, 224, 255), Bot = Color3.fromRGB(28, 102, 186), Glyph = "✦", Phase = 3.1 },
		{ X = 0.955, Len = 38, Size = 22, Top = Color3.fromRGB(115, 240, 175), Bot = Color3.fromRGB(22, 118, 72), Glyph = "❅", Phase = 4.4 },
	}
	for _, td in ipairs(toyDefs) do
		local pivot = create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(td.X, 0, 0, 4),
			Size = UDim2.fromOffset(6, td.Len + td.Size + 10),
			BackgroundTransparency = 1,
			ZIndex = 7,
			Parent = ornamentLayer,
		})
		-- Ниточка
		create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.5, 0),
			Size = UDim2.fromOffset(1.5, td.Len),
			BackgroundColor3 = PALETTE.Gold,
			BackgroundTransparency = 0.2,
			Parent = pivot,
		})
		-- Золотой колпачок
		local cap = create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, td.Len - 2),
			Size = UDim2.fromOffset(9, 6),
			BackgroundColor3 = PALETTE.Gold,
			ZIndex = 8,
			Parent = pivot,
		})
		corner(cap, 2)
		-- Шар
		local ball = create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, td.Len + 3),
			Size = UDim2.fromOffset(td.Size, td.Size),
			BackgroundColor3 = PALETTE.White,
			ZIndex = 8,
			Parent = pivot,
		})
		round(ball)
		create("UIGradient", {
			Rotation = 45,
			Color = ColorSequence.new(td.Top, td.Bot),
			Parent = ball,
		})
		stroke(ball, PALETTE.White, 1.1, 0.55)
		-- Узор на шаре
		label({
			Size = UDim2.fromScale(1, 1),
			Text = td.Glyph,
			TextSize = math.floor(td.Size * 0.52),
			TextColor3 = PALETTE.White,
			TextTransparency = 0.28,
			TextXAlignment = Enum.TextXAlignment.Center,
			ZIndex = 9,
			Parent = ball,
		})
		-- Блик
		local shine = create("Frame", {
			Position = UDim2.fromScale(0.18, 0.16),
			Size = UDim2.fromScale(0.26, 0.26),
			BackgroundColor3 = PALETTE.White,
			BackgroundTransparency = 0.3,
			ZIndex = 10,
			Parent = ball,
		})
		round(shine)

		table.insert(baubles, { Pivot = pivot, Phase = td.Phase, Angle = 0 })
	end
end

-- Гирлянда
local garlandBulbs = {}
do
	local arches = 8
	local archW = CONFIG.Width / arches
	local bulbColors = { PALETTE.Red, PALETTE.Gold, PALETTE.Blue, PALETTE.Green }
	local segSteps = 7

	local function bezierY(t)
		return ((1 - t) ^ 2) * 8 + 2 * (1 - t) * t * 34 + (t ^ 2) * 8
	end

	for a = 0, arches - 1 do
		local xStart = a * archW
		for s = 0, segSteps - 1 do
			local t1, t2 = s / segSteps, (s + 1) / segSteps
			local p1 = Vector2.new(xStart + t1 * archW, bezierY(t1))
			local p2 = Vector2.new(xStart + t2 * archW, bezierY(t2))
			local mid = (p1 + p2) * 0.5
			local diff = p2 - p1

			local seg = create("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(mid.X / CONFIG.Width, 0, 0, mid.Y),
				Size = UDim2.fromOffset(diff.Magnitude + 1.5, 3),
				Rotation = math.deg(math.atan2(diff.Y, diff.X)),
				BackgroundColor3 = PALETTE.Pine,
				ZIndex = 6,
				Parent = garlandFrame,
			})
			round(seg)
		end

		local bx = (xStart + archW * 0.5) / CONFIG.Width
		local col = bulbColors[(a % #bulbColors) + 1]

		local outerHalo = create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(bx, 0, 0, 25),
			Size = UDim2.fromOffset(28, 28),
			BackgroundColor3 = col,
			BackgroundTransparency = 0.78,
			ZIndex = 6,
			Parent = garlandFrame,
		})
		round(outerHalo)

		local halo = create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(bx, 0, 0, 25),
			Size = UDim2.fromOffset(18, 18),
			BackgroundColor3 = col,
			BackgroundTransparency = 0.58,
			ZIndex = 6,
			Parent = garlandFrame,
		})
		round(halo)

		local bulb = create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(bx, 0, 0, 25),
			Size = UDim2.fromOffset(11, 11),
			BackgroundColor3 = col,
			ZIndex = 7,
			Parent = garlandFrame,
		})
		round(bulb)

		table.insert(garlandBulbs, { Halo = halo, Outer = outerHalo, Bulb = bulb, BaseColor = col, Phase = a * 0.85, Index = a })
	end
end

-- [[ ШАПКА ОКНА KLYRIX ]]
local topBar = create("Frame", {
	Name = "TopBar",
	Position = UDim2.fromOffset(0, 38),
	Size = UDim2.new(1, 0, 0, 48),
	BackgroundTransparency = 1,
	ZIndex = 5,
	Parent = main,
})

local titleRow = create("Frame", {
	Position = UDim2.fromOffset(58, 0),
	Size = UDim2.new(0, 560, 1, 0),
	BackgroundTransparency = 1,
	Parent = topBar,
})
create("UIListLayout", {
	FillDirection = Enum.FillDirection.Horizontal,
	VerticalAlignment = Enum.VerticalAlignment.Center,
	Padding = UDim.new(0, 9),
	SortOrder = Enum.SortOrder.LayoutOrder,
	Parent = titleRow,
})

local logoBadge = create("Frame", {
	Size = UDim2.fromOffset(32, 32),
	BackgroundColor3 = currentAccent.Button,
	LayoutOrder = 1,
	Parent = titleRow,
})
corner(logoBadge, 10)
onAccent(function(inst)
	if inst then logoBadge.BackgroundColor3 = currentAccent.Button
	else tween(logoBadge, 0.25, { BackgroundColor3 = currentAccent.Button }) end
end)
label({
	Size = UDim2.fromScale(1, 1),
	Text = "❄",
	TextSize = 20,
	TextColor3 = PALETTE.White,
	TextXAlignment = Enum.TextXAlignment.Center,
	_Weight = "ExtraBold",
	Parent = logoBadge,
})

label({
	Size = UDim2.fromOffset(0, 28),
	AutomaticSize = Enum.AutomaticSize.X,
	Text = CONFIG.Title,
	TextSize = 19,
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

local statePill = create("Frame", {
	Size = UDim2.fromOffset(0, 22),
	AutomaticSize = Enum.AutomaticSize.X,
	BackgroundColor3 = PALETTE.Btn,
	LayoutOrder = 5,
	Parent = titleRow,
})
round(statePill)
padding(statePill, 0, 10, 0, 10)
local matchStateLbl = label({
	Size = UDim2.fromScale(0, 1),
	AutomaticSize = Enum.AutomaticSize.X,
	Text = "ЛОББИ",
	TextSize = 11,
	TextColor3 = PALETTE.Ice,
	_Weight = "ExtraBold",
	Parent = statePill,
})

local hoveringTopBtn = false
local function makeTopBtn(text, offsetRight)
	local b = create("TextButton", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, offsetRight, 0.5, 0),
		Size = UDim2.fromOffset(34, 34),
		BackgroundColor3 = PALETTE.Btn,
		AutoButtonColor = false,
		Text = text,
		TextSize = 16,
		TextColor3 = PALETTE.Text,
		_Weight = "ExtraBold",
		Parent = topBar,
	})
	corner(b, 10)
	stroke(b, PALETTE.CardStroke, 1.1, 0.2)
	b.MouseEnter:Connect(function()
		hoveringTopBtn = true
		tween(b, 0.16, { BackgroundColor3 = PALETTE.Border })
	end)
	b.MouseLeave:Connect(function()
		hoveringTopBtn = false
		tween(b, 0.16, { BackgroundColor3 = PALETTE.Btn })
	end)
	return b
end

local closeButton = makeTopBtn("×", -22)
local minimizeButton = makeTopBtn("—", -64)

-- [[ ТЕЛО ОКНА KLYRIX (САЙДБАР + ПРОФИЛЬ ВНИЗУ + КОНТЕНТ) ]]
local body = create("Frame", {
	Name = "Body",
	Position = UDim2.fromOffset(0, TOP_H + 4),
	Size = UDim2.new(1, 0, 1, -(TOP_H + 4)),
	BackgroundTransparency = 1,
	ZIndex = 4,
	Parent = main,
})
padding(body, 0, 22, 16, 22)

local sidebarWrap = create("Frame", {
	Name = "SidebarWrap",
	Size = UDim2.new(0, SIDEBAR_W, 1, 0),
	BackgroundColor3 = PALETTE.Sidebar,
	BackgroundTransparency = 0.25,
	Parent = body,
})
corner(sidebarWrap, 16)
stroke(sidebarWrap, PALETTE.CardStroke, 1.2, 0.2)
padding(sidebarWrap, 10, 10, 10, 10)

local sidebar = create("Frame", {
	Name = "Sidebar",
	Size = UDim2.new(1, 0, 1, -56),
	BackgroundTransparency = 1,
	Parent = sidebarWrap,
})
create("UIListLayout", {
	Padding = UDim.new(0, 5),
	SortOrder = Enum.SortOrder.LayoutOrder,
	Parent = sidebar,
})

-- Мини-карточка профиля внизу сайдбара (как в Klyrix)
local miniProf = create("Frame", {
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.fromScale(0, 1),
	Size = UDim2.new(1, 0, 0, 48),
	BackgroundColor3 = PALETTE.Card,
	Parent = sidebarWrap,
})
corner(miniProf, 12)
stroke(miniProf, PALETTE.CardStroke, 1, 0.3)
local miniAv = create("ImageLabel", {
	AnchorPoint = Vector2.new(0, 0.5),
	Position = UDim2.new(0, 7, 0.5, 0),
	Size = UDim2.fromOffset(32, 32),
	BackgroundColor3 = PALETTE.Btn,
	Image = ("rbxthumb://type=AvatarHeadShot&id=%d&w=100&h=100"):format(player.UserId),
	Parent = miniProf,
})
round(miniAv)
stroke(miniAv, PALETTE.Gold, 1.4, 0.15)
label({
	Position = UDim2.fromOffset(46, 7),
	Size = UDim2.new(1, -52, 0, 16),
	Text = player.DisplayName,
	TextSize = 12,
	TextColor3 = PALETTE.Title,
	TextTruncate = Enum.TextTruncate.AtEnd,
	_Weight = "ExtraBold",
	Parent = miniProf,
})
local miniDevLbl = label({
	Position = UDim2.fromOffset(46, 24),
	Size = UDim2.new(1, -52, 0, 14),
	Text = initialMobile and "Mobile • Rivals" or "PC • Rivals",
	TextSize = 10,
	TextColor3 = PALETTE.SubText,
	Parent = miniProf,
})

local rightArea = create("Frame", {
	Name = "RightArea",
	Position = UDim2.fromOffset(SIDEBAR_W + 16, 0),
	Size = UDim2.new(1, -(SIDEBAR_W + 16), 1, 0),
	BackgroundTransparency = 1,
	Parent = body,
})

local FOOTER_H = 46
local pagesHolder = create("Frame", {
	Name = "Pages",
	Size = UDim2.new(1, 0, 1, -(FOOTER_H + 10)),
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
	Size = UDim2.new(0, 310, 1, 0),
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
	Text = "Акцент",
	TextSize = 12,
	TextColor3 = PALETTE.SubText,
	LayoutOrder = 1,
	Parent = accentRow,
})

local accentButtons = {}
for idx, acc in ipairs(ACCENTS) do
	local circleBtn = create("TextButton", {
		Size = UDim2.fromOffset(30, 30),
		BackgroundColor3 = acc.Color,
		AutoButtonColor = false,
		Text = "",
		LayoutOrder = idx + 1,
		Parent = accentRow,
	})
	round(circleBtn)
	local s = stroke(circleBtn, PALETTE.White, 2.2, acc.Name == CONFIG.Accent and 0 or 1)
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
		if instant then b.Stroke.Transparency = active and 0 or 1
		else tween(b.Stroke, 0.2, { Transparency = active and 0 or 1 }) end
	end
end)

local saveBtn = create("TextButton", {
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, 0, 0.5, 0),
	Size = UDim2.fromOffset(118, 38),
	BackgroundColor3 = currentAccent.Button,
	AutoButtonColor = false,
	Text = "Сохранить",
	TextSize = 13,
	TextColor3 = PALETTE.White,
	_Weight = "ExtraBold",
	Parent = footer,
})
corner(saveBtn, 12)
onAccent(function(instant)
	if instant then saveBtn.BackgroundColor3 = currentAccent.Button
	else tween(saveBtn, 0.25, { BackgroundColor3 = currentAccent.Button }) end
end)

local resetBtn = create("TextButton", {
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -126, 0.5, 0),
	Size = UDim2.fromOffset(106, 38),
	BackgroundColor3 = PALETTE.Btn,
	AutoButtonColor = false,
	Text = "Сбросить",
	TextSize = 13,
	TextColor3 = PALETTE.Text,
	_Weight = "Bold",
	Parent = footer,
})
corner(resetBtn, 12)
stroke(resetBtn, PALETTE.CardStroke, 1.5, 0.1)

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
			BackgroundTransparency = active and 0.08 or 1,
			BackgroundColor3 = currentAccent.Button,
		})
		tween(tab.Bar, dur, { BackgroundTransparency = active and 0 or 1, BackgroundColor3 = currentAccent.Color })
		tween(tab.Label, dur, { TextColor3 = active and PALETTE.White or PALETTE.TabText })
		tween(tab.Icon, dur, { TextColor3 = active and PALETTE.White or PALETTE.TabText })
	end
end
onAccent(function(instant) refreshTabs(instant and 0 or 0.22) end)

local function selectTab(tab)
	if selectedTab == tab then return end
	selectedTab = tab
	for _, other in ipairs(tabs) do
		other.Page.Visible = (other == tab)
	end
	refreshTabs(0.2)
	tab.Page.CanvasPosition = Vector2.new(0, 0)
end

local function createTab(title, iconGlyph)
	local btn = create("TextButton", {
		Name = title,
		Size = UDim2.new(1, 0, 0, 38),
		BackgroundColor3 = currentAccent.Button,
		BackgroundTransparency = 1,
		AutoButtonColor = false,
		Text = "",
		LayoutOrder = nextOrder(),
		Parent = sidebar,
	})
	corner(btn, 11)

	local bar = create("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 4, 0.5, 0),
		Size = UDim2.fromOffset(3, 18),
		BackgroundColor3 = currentAccent.Color,
		BackgroundTransparency = 1,
		Parent = btn,
	})
	round(bar)

	local icon = label({
		Position = UDim2.fromOffset(13, 0),
		Size = UDim2.new(0, 20, 1, 0),
		Text = iconGlyph,
		TextSize = 15,
		TextColor3 = PALETTE.TabText,
		TextXAlignment = Enum.TextXAlignment.Center,
		_Weight = "Bold",
		Parent = btn,
	})
	local txt = label({
		Position = UDim2.fromOffset(38, 0),
		Size = UDim2.new(1, -44, 1, 0),
		Text = title,
		TextSize = 13,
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
		Padding = UDim.new(0, 10),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = page,
	})
	padding(page, 2, 8, 8, 2)

	local tab = { Name = title, Button = btn, Bar = bar, Icon = icon, Label = txt, Page = page }
	table.insert(tabs, tab)

	btn.MouseButton1Click:Connect(function()
		playClick(1.06)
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
			Size = UDim2.new(0.5, -6, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundColor3 = PALETTE.Card,
			Parent = row,
		})
		corner(box, 16)
		stroke(box, PALETTE.CardStroke, 1.2, 0.22)
		padding(box, 12, 14, 12, 14)
		create("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = box })
		label({
			Size = UDim2.new(1, 0, 0, 20),
			Text = title,
			TextSize = 14,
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
	corner(box, 16)
	stroke(box, PALETTE.CardStroke, 1.2, 0.22)
	padding(box, 12, 14, 12, 14)
	create("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = box })
	if title and title ~= "" then
		label({
			Size = UDim2.new(1, 0, 0, 20),
			Text = title,
			TextSize = 14,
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
		TextSize = 12,
		TextColor3 = color or PALETTE.SubText,
		LayoutOrder = nextOrder(),
		Parent = cardBox,
	})
end

local function addToggle(cardBox, title, default, callback)
	local row = create("TextButton", {
		Size = UDim2.new(1, 0, 0, 32),
		BackgroundTransparency = 1,
		AutoButtonColor = false,
		Text = "",
		LayoutOrder = nextOrder(),
		Parent = cardBox,
	})
	label({
		Size = UDim2.new(1, -56, 1, 0),
		Text = title,
		TextSize = 13,
		TextColor3 = PALETTE.Text,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = row,
	})

	local track = create("Frame", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, 0, 0.5, 0),
		Size = UDim2.fromOffset(44, 24),
		BackgroundColor3 = default and PALETTE.ToggleOn or PALETTE.TrackOff,
		Parent = row,
	})
	round(track)

	local knob = create("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = default and UDim2.new(1, -21, 0.5, 0) or UDim2.new(0, 3, 0.5, 0),
		Size = UDim2.fromOffset(18, 18),
		BackgroundColor3 = PALETTE.White,
		Parent = track,
	})
	round(knob)

	local isOn = default == true
	local function render(dur)
		tween(track, dur, { BackgroundColor3 = isOn and PALETTE.ToggleOn or PALETTE.TrackOff })
		tween(knob, dur, { Position = isOn and UDim2.new(1, -21, 0.5, 0) or UDim2.new(0, 3, 0.5, 0) }, Enum.EasingStyle.Back)
	end

	local api = {}
	function api.Set(val)
		isOn = val == true
		render(0.2)
		if callback then task.spawn(callback, isOn) end
	end
	function api.Sync(val)
		val = val == true
		if val ~= isOn then
			isOn = val
			render(0.16)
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
		Size = UDim2.new(1, 0, 0, 30),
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
		Size = UDim2.new(1, -246, 0, 22),
		BackgroundTransparency = 1,
		AutoButtonColor = false,
		Text = "",
		Parent = row,
	})

	local track = create("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromScale(0, 0.5),
		Size = UDim2.new(1, 0, 0, 5),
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
		Size = UDim2.fromOffset(14, 14),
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
		Size = UDim2.new(1, 0, 0, 32),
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
		Size = UDim2.fromOffset(112, 24),
		BackgroundColor3 = PALETTE.Btn,
		Text = "",
		TextSize = 11,
		TextColor3 = PALETTE.Gold,
		_Weight = "ExtraBold",
		Parent = row,
	})
	corner(pill, 8)
	stroke(pill, PALETTE.CardStroke, 1, 0.25)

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
		Size = UDim2.new(1, 0, 0, 32),
		BackgroundColor3 = PALETTE.Btn,
		AutoButtonColor = false,
		Text = title,
		TextSize = 12,
		TextColor3 = PALETTE.Title,
		_Weight = "Bold",
		LayoutOrder = nextOrder(),
		Parent = cardBox,
	})
	corner(btn, 10)
	local s = stroke(btn, PALETTE.CardStroke, 1.2, 0.2)
	btn.MouseEnter:Connect(function()
		tween(btn, 0.14, { BackgroundColor3 = PALETTE.Border })
		tween(s, 0.14, { Color = currentAccent.Color })
	end)
	btn.MouseLeave:Connect(function()
		tween(btn, 0.14, { BackgroundColor3 = PALETTE.Btn })
		tween(s, 0.14, { Color = PALETTE.CardStroke })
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
		Size = UDim2.new(1, 0, 0, 32),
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
		Size = UDim2.fromOffset(96, 24),
		BackgroundColor3 = PALETTE.Btn,
		AutoButtonColor = false,
		Text = CONFIG[configKey].Name,
		TextSize = 11,
		TextColor3 = PALETTE.Gold,
		_Weight = "ExtraBold",
		Parent = row,
	})
	corner(btn, 8)
	local bStroke = stroke(btn, PALETTE.CardStroke, 1.3, 0.2)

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
			tween(bStroke, 0.2, { Color = PALETTE.CardStroke, Transparency = 0.2 })
			task.delay(0.2, function() bindingKey = false end)
		end)
	end)
	return { Sync = function() btn.Text = CONFIG[configKey].Name end }
end

-- [[ УПРАВЛЕНИЕ ОКНОМ ]]
local menuVisible = false
local minimized = false

local function updateBlur()
	local target = (CONFIG.Blur and menuVisible and not minimized and not state.allHidden) and CONFIG.BlurSize or 0
	tween(blur, 0.28, { Size = target })
end

local function fitToScreen()
	local vp = camera.ViewportSize
	local autoFit = math.min((vp.X - 30) / CONFIG.Width, (vp.Y - 30) / CONFIG.Height, 1)
	fitScale.Scale = math.clamp(autoFit * CONFIG.MenuScale, 0.45, 1.35)
end
fitToScreen()
trackConn(camera:GetPropertyChangedSignal("ViewportSize"):Connect(fitToScreen))

local openDock = create("Frame", {
	Name = "OpenButton",
	AnchorPoint = Vector2.new(0, 0.5),
	Position = UDim2.new(0, 14, 0.5, 0),
	Size = UDim2.fromOffset(48, 48),
	BackgroundTransparency = 1,
	ZIndex = 10,
	Parent = gui,
})
local openButton = create("TextButton", {
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = PALETTE.Window,
	BackgroundTransparency = 0.05,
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
	local mob = CTX.isMobileDevice and CTX.isMobileDevice() or initialMobile
	state.freeMouse.Modal = visible and not mob
	state.freeMouse.Visible = visible and not mob
	if visible then
		holder.Visible = true
		tween(popScale, 0.34, { Scale = 1 }, Enum.EasingStyle.Back)
	else
		local closing = tween(popScale, 0.2, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		closing.Completed:Connect(function(ps)
			if ps == Enum.PlaybackState.Completed and not menuVisible then
				holder.Visible = false
			end
		end)
	end
	updateBlur()
end

-- [[ 7 ВКЛАДОК ]]
local homePage = createTab("Главная", "⌂")
local aimPage = createTab("Аимбот", "◎")
local farmPage = createTab("Автофарм", "⚔")
local espPage = createTab("Визуал", "◉")
local cosPage = createTab("Косметика", "★")
local movePage = createTab("Движение", "⚡")
local setPage = createTab("Настройки", "⚙")

-- [[ ГЛАВНАЯ ]]
local homeSessionLbl
do
	local function newYearDays()
		local now = os.date("*t")
		local today = os.time({ year = now.year, month = now.month, day = now.day, hour = 0 })
		local target = os.time({ year = now.year + 1, month = 1, day = 1, hour = 0 })
		local d = math.max(0, math.floor((target - today) / 86400 + 0.5))
		return d == 0 and "Сегодня Новый год." or ("До Нового года: " .. d .. " дн.")
	end

	local cLeft, cRight = createTwoCards(homePage, "Klyrix × Snow Hub " .. CONFIG.Version, "Управление")
	addInfoText(cLeft, "Новогоднее издание для Rivals с защитой от 2-го инжекта и Lobby Guard.", PALETTE.Text)
	addInfoText(cLeft, newYearDays(), PALETTE.Gold)
	homeSessionLbl = addInfoText(cLeft, "В игре: 00:00", PALETTE.SubText)

	addInfoText(cRight, "• G или кнопка ❄ — открыть / закрыть меню", PALETTE.Text)
	addInfoText(cRight, "• P (англ.) — стелс-режим (скрывает всё)", PALETTE.Text)
	addInfoText(cRight, "• F — аим | V — автострел | X — снап", PALETTE.SubText)
end

-- [[ ОБЩИЕ НАСТРОЙКИ ]]
local AIM = {
	AimMode = "Override",
	DeviceMode = "Auto",
	AimPart = "Head",
	TargetPriority = "FOV",
	LobbyGuard = true,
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
	FreezeMouse = false, -- По умолчанию ВЫКЛ, чтобы не блокировать камеру
	TurnBody = true,
	TurnBodyAllDevices = true,
	BodyTurnMode = "Instant",
	-- Визуал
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
	-- Косметика и Питомцы
	PetEnabled = false,
	PetType = "Crystal", -- "Crystal", "Wisp", "WingedCore"
	HatType = "None",
	IceWings = false,
	JumpCircles = false,
	BodyTrail = false,
	KillEffect = "IceBurst",
	-- Спуфер
	EditionFaker = false,
	FakeDevice = "Gamepad",
	-- Автофарм
	AutoFarm = false,
	AutoFarmMode = "Legit", -- "Legit", "Rage"
	AutoBestWeapon = true,
	AutoQueue1v1 = true,
	AutoRematch = true,
	FarmDistance = 14,
	FarmStrafeSpeed = 4,
	AntiAFK = true,
	AutoInject = true,
	-- Бинды
	ToggleKey = Enum.KeyCode.F,
	AimHoldButton = Enum.UserInputType.MouseButton2,
	SnapKey = Enum.KeyCode.X,
}
CTX.AIM = AIM
CTX.AIM_DEFAULTS = shallowClone(AIM)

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
cosmeticsFolder.Name = "KlyrixSnowCosmetics"
cosmeticsFolder.Parent = workspace
CTX.cosmeticsFolder = cosmeticsFolder

-- [[ ОПРЕДЕЛЕНИЕ ЛОББИ / МАТЧ И ПОИСК ПЛОЩАДОК 1v1 ]]
local padScanCache = { at = 0, pads = {} }
local function scanDuelPads(force)
	local now = os.clock()
	if not force and now - padScanCache.at < 3.5 then
		return padScanCache.pads
	end
	padScanCache.at = now
	local found = {}
	local seenParts = {}

	local function registerPad(part, labelText)
		if not (part and part:IsA("BasePart")) or seenParts[part] then return end
		seenParts[part] = true
		local upper = string.upper(labelText or "")
		local priority = 1
		if string.find(upper, "1/2", 1, true) then
			priority = 3 -- Уже ждёт 1 игрок — быстрый матч
		elseif string.find(upper, "1V1", 1, true) or string.find(upper, "1 VS 1", 1, true) then
			priority = 2
		end
		table.insert(found, { Part = part, Priority = priority, Text = upper })
	end

	-- 1. Ищем по текстам на SurfaceGui / BillboardGui (так сделаны площадки в Rivals)
	for _, desc in ipairs(workspace:GetDescendants()) do
		if desc:IsA("TextLabel") and desc.Text and desc.Text ~= "" then
			local ut = string.upper(desc.Text)
			if string.find(ut, "1V1", 1, true) or string.find(ut, "1 VS 1", 1, true) or string.find(ut, "DUEL", 1, true) then
				local guiObj = desc:FindFirstAncestorWhichIsA("SurfaceGui") or desc:FindFirstAncestorWhichIsA("BillboardGui")
				local host = guiObj and (guiObj.Adornee or guiObj.Parent)
				local part = nil
				if host then
					if host:IsA("BasePart") then
						part = host
					elseif host:IsA("Model") then
						part = host.PrimaryPart or host:FindFirstChildWhichIsA("BasePart")
					end
				end
				if not part then
					local mdl = desc:FindFirstAncestorOfClass("Model")
					if mdl then
						local combinedText = ut
						for _, sub in ipairs(mdl:GetDescendants()) do
							if sub:IsA("TextLabel") then combinedText ..= " " .. tostring(sub.Text) end
						end
						for _, p in ipairs(mdl:GetDescendants()) do
							if p:IsA("BasePart") and p.Size.X >= 3 and p.Size.Z >= 3 then
								registerPad(p, combinedText)
								break
							end
						end
					end
				else
					local mdl = part:FindFirstAncestorOfClass("Model")
					local combinedText = ut
					if mdl then
						for _, sub in ipairs(mdl:GetDescendants()) do
							if sub:IsA("TextLabel") then combinedText ..= " " .. tostring(sub.Text) end
						end
					end
					registerPad(part, combinedText)
				end
			end
		elseif desc:IsA("BasePart") then
			local ln = string.lower(desc.Name)
			local pn = desc.Parent and string.lower(desc.Parent.Name) or ""
			if string.find(ln, "1v1", 1, true) or string.find(pn, "1v1", 1, true)
				or (string.find(pn, "duel", 1, true) and string.find(ln, "pad", 1, true))
				or string.find(ln, "queuepad", 1, true) then
				registerPad(desc, desc.Name .. " " .. pn)
			end
		end
	end

	table.sort(found, function(a, b) return a.Priority > b.Priority end)
	padScanCache.pads = found
	return found
end
CTX.scanDuelPads = scanDuelPads

local matchCheckCache = { at = 0, val = false }
local function isInActiveMatch()
	if not AIM.LobbyGuard then
		CTX.inMatch = true
		return true
	end
	local now = os.clock()
	if now - matchCheckCache.at < 0.25 then
		return matchCheckCache.val
	end
	matchCheckCache.at = now

	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not (char and hum and hum.Health > 0 and hrp) then
		matchCheckCache.val = false
		CTX.inMatch = false
		return false
	end

	-- Защита при спавне / обратном отсчёте / сейфзоне
	if char:FindFirstChildOfClass("ForceField") then
		matchCheckCache.val = false
		CTX.inMatch = false
		return false
	end

	-- Прямые атрибуты игры (Rivals и моды)
	for _, inst in ipairs({ player, char }) do
		if inst:GetAttribute("InLobby") == true or inst:GetAttribute("Lobby") == true or inst:GetAttribute("IsLobby") == true then
			matchCheckCache.val = false
			CTX.inMatch = false
			return false
		end
		if inst:GetAttribute("InDuel") == true or inst:GetAttribute("InMatch") == true or inst:GetAttribute("Fighting") == true then
			matchCheckCache.val = true
			CTX.inMatch = true
			return true
		end
		local did = inst:GetAttribute("DuelId") or inst:GetAttribute("DuelID") or inst:GetAttribute("MatchId")
		if did ~= nil and did ~= "" and did ~= 0 then
			matchCheckCache.val = true
			CTX.inMatch = true
			return true
		end
	end

	-- Проверяем, рядом ли игрок с площадками дуэлей в хабе
	local pads = scanDuelPads(false)
	if #pads > 0 then
		local nearLobbyPad = false
		for _, p in ipairs(pads) do
			if p.Part and p.Part.Parent and (p.Part.Position - hrp.Position).Magnitude < 170 then
				nearLobbyPad = true
				break
			end
		end
		if nearLobbyPad then
			matchCheckCache.val = false
			CTX.inMatch = false
			return false
		end
	end

	-- Проверяем, есть ли у игрока боевое оружие (в лобби Rivals оружия в руках/рюкзаке нет)
	local bp = player:FindFirstChildOfClass("Backpack")
	local hasTool = (char:FindFirstChildOfClass("Tool") ~= nil) or (bp and bp:FindFirstChildOfClass("Tool") ~= nil)
	local hasWeaponAttr = (char:GetAttribute("EquippedWeapon") ~= nil) or (char:GetAttribute("CurrentWeapon") ~= nil) or (player:GetAttribute("EquippedWeapon") ~= nil)

	-- Проверяем, открыт ли экран конца матча / выбора лодаута
	local hasEndScreen = false
	for _, g in ipairs(playerGui:GetChildren()) do
		if g:IsA("ScreenGui") and g.Enabled then
			local gn = string.upper(g.Name)
			if string.find(gn, "VICTORY", 1, true) or string.find(gn, "DEFEAT", 1, true) or string.find(gn, "POSTMATCH", 1, true) then
				hasEndScreen = true
				break
			end
		end
	end
	if hasEndScreen then
		matchCheckCache.val = false
		CTX.inMatch = false
		return false
	end

	local inMatch = hasTool or hasWeaponAttr
	matchCheckCache.val = inMatch
	CTX.inMatch = inMatch
	return inMatch
end
CTX.isInActiveMatch = isInActiveMatch

-- [[ ЯДРО AIM, ESP, EDITIONFAKER, QUICK BAR ]]
local function setupCombatAndESP()
	local setControlsRemote = nil
	local fakerHooked = false
	local lastSentDevice = nil

	local function getSetControlsRemote()
		if setControlsRemote and setControlsRemote.Parent then return setControlsRemote end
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
		BackgroundTransparency = 0.08,
		TextSize = 12,
		TextColor3 = PALETTE.Gold,
		Visible = false,
		AutomaticSize = Enum.AutomaticSize.X,
		_Weight = "ExtraBold",
		Parent = hud,
	})
	padding(targetInfo, 0, 14, 0, 14)
	corner(targetInfo, 12)
	local tiStroke = stroke(targetInfo, currentAccent.Color, 1.4, 0.2)
	onAccent(function() tiStroke.Color = currentAccent.Color end)

	-- [[ QUICK BAR ]]
	local QB_FULL_H = 194
	local quickBar = create("Frame", {
		Name = "QuickBar",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -18, 0, 56),
		Size = UDim2.fromOffset(196, QB_FULL_H),
		BackgroundColor3 = PALETTE.Window,
		BackgroundTransparency = 0.06,
		Active = true,
		Parent = hud,
	})
	corner(quickBar, 14)
	local qbStroke = stroke(quickBar, currentAccent.Color, 1.5, 0.15)
	onAccent(function() qbStroke.Color = currentAccent.Color end)

	local qbHeader = create("Frame", { Size = UDim2.new(1, 0, 0, 28), BackgroundTransparency = 1, Parent = quickBar })
	label({
		Position = UDim2.fromOffset(12, 0),
		Size = UDim2.new(1, -40, 1, 0),
		Text = "❄ QUICK BAR",
		TextSize = 11,
		TextColor3 = PALETTE.Title,
		_Weight = "ExtraBold",
		Parent = qbHeader,
	})

	local qbCollapsed = false
	local qbCollapseBtn = create("TextButton", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -8, 0.5, 0),
		Size = UDim2.fromOffset(18, 18),
		BackgroundColor3 = PALETTE.Btn,
		AutoButtonColor = false,
		Text = "−",
		TextSize = 12,
		TextColor3 = PALETTE.Text,
		_Weight = "ExtraBold",
		Parent = qbHeader,
	})
	round(qbCollapseBtn)

	local qbBody = create("Frame", {
		Position = UDim2.fromOffset(8, 28),
		Size = UDim2.new(1, -16, 1, -34),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		Parent = quickBar,
	})
	create("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder, Parent = qbBody })

	local function setQBCollapsed(collapsed)
		qbCollapsed = collapsed
		qbCollapseBtn.Text = qbCollapsed and "+" or "−"
		qbBody.Visible = not qbCollapsed
		tween(quickBar, 0.2, { Size = qbCollapsed and UDim2.fromOffset(196, 28) or UDim2.fromOffset(196, QB_FULL_H) })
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
		circle.Visible = showHud and AIM.ShowFOV and enabled and (CTX.inMatch or not AIM.LobbyGuard)
		quickBar.Visible = showHud and AIM.ShowQuickBar
		if not showHud then targetInfo.Visible = false end
		statusLabel.Text = AIM.AutoFarm and "● Фарм" or (enabled and "● Активен" or "● Пауза")
		statusLabel.TextColor3 = AIM.AutoFarm and PALETTE.Gold or (enabled and PALETTE.Green or PALETTE.SubText)
		miniDevLbl.Text = (isMobileDevice() and "Mobile" or "PC") .. " • Rivals"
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
			state.freeMouse.Modal = false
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
		if not AIM.TurnBody then releaseBody() end
		if not AIM.FreezeMouse then freezeMouse(false) end
		if CTX.onConfigChanged then CTX.onConfigChanged() end
		updateUI()
	end
	CTX.applyConfig = applyConfig

	local function makeQuickRow(title, getter, toggler)
		local r = create("TextButton", {
			Size = UDim2.new(1, 0, 0, 26),
			BackgroundColor3 = PALETTE.Card,
			AutoButtonColor = false,
			Text = "",
			Parent = qbBody,
		})
		corner(r, 8)
		label({
			Position = UDim2.fromOffset(10, 0),
			Size = UDim2.new(1, -48, 1, 0),
			Text = title,
			TextSize = 11,
			TextColor3 = PALETTE.Text,
			Parent = r,
		})
		local pill = create("Frame", {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -6, 0.5, 0),
			Size = UDim2.fromOffset(30, 15),
			BackgroundColor3 = PALETTE.TrackOff,
			Parent = r,
		})
		round(pill)
		local dot = create("Frame", {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 2, 0.5, 0),
			Size = UDim2.fromOffset(11, 11),
			BackgroundColor3 = PALETTE.White,
			Parent = pill,
		})
		round(dot)

		table.insert(CTX.refreshers, function()
			local on = getter()
			pill.BackgroundColor3 = on and PALETTE.ToggleOn or PALETTE.TrackOff
			dot.Position = on and UDim2.new(1, -13, 0.5, 0) or UDim2.new(0, 2, 0.5, 0)
		end)
		r.MouseButton1Click:Connect(function()
			playClick(getter() and 0.92 or 1.18)
			toggler()
		end)
	end

	makeQuickRow("Аимбот", function() return enabled end, function()
		enabled = not enabled
		if not enabled then releaseBody(); freezeMouse(false) end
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
				if not on then releaseBody(); freezeMouse(false) end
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
		aimToggle(quickCard, "Не аимить в лобби / после боя (Lobby Guard)", "LobbyGuard")
		aimToggle(quickCard, "Автофарм 1v1 (с защищённым авто-инжектом)", "AutoFarm")
		aimToggle(quickCard, "Подсветка игроков (ESP)", "ESP")
	end

	-- [[ ВКЛАДКА АИМБОТ ]]
	do
		local cLeft, cRight = createTwoCards(aimPage, "Основное", "Автострел и тело")
		aimToggle(cLeft, "Включить аимбот", "enabled")
		aimToggle(cLeft, "Lobby Guard (только в бою)", "LobbyGuard")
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
		local mLeft, mRight = createTwoCards(movePage, "Движение в бою", "Панель и устройство")
		aimToggle(mLeft, "BunnyHop (Авто-прыжки)", "BunnyHop")
		aimToggle(mLeft, "Crouch Spam (Присед)", "CrouchSpam")
		aimToggle(mLeft, "Удерживать цель", "StickyTarget")

		aimToggle(mRight, "Показывать Quick Bar", "ShowQuickBar")
		aimToggle(mRight, "Фиксировать мышь (ПК)", "FreezeMouse")
		aimChoice(mRight, "Устройство скрипта", "DeviceMode", {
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

	-- [[ КОНФИГ ]]
	local SAVE_KEYS = {}
	for k, v in pairs(CTX.AIM_DEFAULTS) do
		local t = typeof(v)
		if t == "boolean" or t == "number" or t == "string" then
			table.insert(SAVE_KEYS, k)
		end
	end
	table.sort(SAVE_KEYS)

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
			if k == "enabled" then enabled = (v == "1")
			elseif k == "ui_Accent" then setAccent(v)
			elseif k == "ui_Transparency" and tonumber(v) then
				CONFIG.Transparency = math.clamp(tonumber(v), 0, 0.8)
				main.BackgroundTransparency = CONFIG.Transparency
			elseif k == "ui_MenuScale" and tonumber(v) then
				CONFIG.MenuScale = math.clamp(tonumber(v), 0.6, 1.3)
				fitToScreen()
			elseif k == "ui_Blur" then CONFIG.Blur = (v == "1")
			elseif k == "ui_BlurSize" and tonumber(v) then CONFIG.BlurSize = math.clamp(tonumber(v), 0, 25)
			elseif k == "ui_Snowfall" then CONFIG.Snowfall = (v == "1"); snowLayer.Visible = CONFIG.Snowfall
			elseif k == "ui_Garland" then CONFIG.Garland = (v == "1"); garlandFrame.Visible = CONFIG.Garland
			elseif k == "ui_GarlandMode" then CONFIG.GarlandMode = v
			elseif k == "ui_Ornaments" then CONFIG.Ornaments = (v == "1"); ornamentLayer.Visible = CONFIG.Ornaments
			elseif k == "ui_ButtonSounds" then CONFIG.ButtonSounds = (v == "1")
			elseif k == "ui_SoundVolume" and tonumber(v) then CONFIG.SoundVolume = math.clamp(tonumber(v), 0, 1)
			elseif k == "ui_CompactMode" then CONFIG.CompactMode = (v == "1")
			elseif k == "ui_Notifications" then CONFIG.Notifications = (v == "1")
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
		if hasWallAim then AIM.WallCheck = not AIM.AimThroughWalls
		elseif hasWallCheck then AIM.AimThroughWalls = not AIM.WallCheck end
	end

	saveConfig = function(silent)
		pcall(function() if writefile then writefile(CONFIG_FILE, exportConfig()) end end)
		if not silent then notify("Сохранено", "Настройки Klyrix Snow записаны.", 2.5) end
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
			if not enabled then releaseBody(); freezeMouse(false) end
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

	-- Проверка, находится ли враг в том же матче (не в лобби и не в чужой дуэли)
	local function isTargetValidCombat(t)
		local char = t.char
		if not char or not char.Parent then return false end
		if not aliveHumanoid(char) then return false end
		if char:FindFirstChildOfClass("ForceField") then return false end
		if AIM.TeamCheck and isTeammate(t.plr) then return false end
		if AIM.LobbyGuard then
			if t.plr:GetAttribute("InLobby") == true or char:GetAttribute("InLobby") == true then
				return false
			end
			local myDuel = player:GetAttribute("DuelId") or player:GetAttribute("DuelID") or player:GetAttribute("MatchId")
			local theirDuel = t.plr:GetAttribute("DuelId") or t.plr:GetAttribute("DuelID") or t.plr:GetAttribute("MatchId")
			if myDuel ~= nil and theirDuel ~= nil and myDuel ~= theirDuel then
				return false
			end
		end
		return true
	end
	CTX.isTargetValidCombat = isTargetValidCombat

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
		if not isMobileDevice() then
			task.spawn(function()
				pcall(function()
					if mouse2click then mouse2click()
					elseif mouse2press and mouse2release then
						mouse2press(); task.wait(0.03); mouse2release()
					end
				end)
			end)
		end
		local evt = tool:FindFirstChild("Heavy") or tool:FindFirstChild("Secondary") or tool:FindFirstChild("HeavyAttack")
		if evt and evt:IsA("RemoteEvent") then
			pcall(function() evt:FireServer("Heavy") end)
		end
		return true
	end

	-- [[ РЕЙКАСТ ]]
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
		for _, vm in ipairs(getViewmodelIgnore()) do table.insert(ignore, vm) end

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
		if AIM.AimThroughWalls or not AIM.WallCheck then return true end
		if (isRmbDown() or isMobileDevice()) and AIM.HoldThroughWalls then return true end
		return isLineClear(cam, part, targetChar)
	end

	-- [[ ESP ]]
	local lastEnemyHP = setmetatable({}, { __mode = "k" })

	local function createESP(char)
		local o = {}
		local hl = Instance.new("Highlight")
		hl.Name = "KlyrixHighlight"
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
		o.name = mkLbl(0, 18, 13)
		o.info = mkLbl(17, 15, 11)

		local hpBack = create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 35),
			Size = UDim2.fromOffset(66, 5),
			BackgroundColor3 = Color3.fromRGB(16, 20, 30),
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
				if prev ~= nil and cur < prev - 0.1 and CTX.inMatch then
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
							fillCol, outCol, fillTr = PALETTE.White, PALETTE.Gold, 0.35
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

	-- [[ ЦЕЛЕУКАЗАНИЕ, КАМЕРА И БЕЗОПАСНЫЙ ПОВОРОТ ТЕЛА ]]
	local VISIBLE_PARTS = { "Head", "UpperTorso", "Torso", "HumanoidRootPart" }
	local lockSeenAt = 0

	local function checkTarget(cam, t, center, maxFov, ignoreFov)
		if not isTargetValidCombat(t) then return nil end
		local char = t.char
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
			local part = checkTarget(cam, current, center, maxFov * 1.45, false)
			if part then
				lockSeenAt = os.clock()
				return part, current
			end
			if os.clock() - lockSeenAt < math.max(AIM.LockGrace, 0.18) and isTargetValidCombat(current) then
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

	-- Безопасная фиксация мыши (никогда не застревает на 0)
	local mouseFrozen, savedSens = false, 1
	pcall(function()
		local cur = UserInputService.MouseDeltaSensitivity
		if cur and cur > 0.05 then savedSens = cur else UserInputService.MouseDeltaSensitivity = 1 end
	end)
	freezeMouse = function(frozen)
		if isMobileDevice() then frozen = false end
		if frozen == mouseFrozen then return end
		pcall(function()
			if frozen then
				local cur = UserInputService.MouseDeltaSensitivity
				if cur and cur > 0.05 then savedSens = cur end
				UserInputService.MouseDeltaSensitivity = 0
			else
				UserInputService.MouseDeltaSensitivity = (savedSens and savedSens > 0.05) and savedSens or 1
			end
		end)
		mouseFrozen = frozen
	end

	-- Безопасный моментальный поворот тела (не ломает ходьбу)
	local BodyTurn = { Align = nil, Active = false, Hum = nil }
	releaseBody = function()
		if not BodyTurn.Active then return end
		BodyTurn.Active = false
		if BodyTurn.Align and BodyTurn.Align.Parent then BodyTurn.Align.Enabled = false end
		if BodyTurn.Hum and BodyTurn.Hum.Parent then
			BodyTurn.Hum.AutoRotate = true
		end
		BodyTurn.Hum = nil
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

		BodyTurn.Active = true
		BodyTurn.Hum = hum
		hum.AutoRotate = false

		if AIM.BodyTurnMode == "Instant" then
			if BodyTurn.Align and BodyTurn.Align.Parent then BodyTurn.Align.Enabled = false end
			local yaw = math.atan2(-flat.X, -flat.Z)
			hrp.CFrame = CFrame.new(hrp.Position) * CFrame.Angles(0, yaw, 0)
		else
			if not (BodyTurn.Align and BodyTurn.Align.Parent == hrp) then
				local att = hrp:FindFirstChild("AimRootAttachment") or Instance.new("Attachment", hrp)
				att.Name = "AimRootAttachment"
				local align = hrp:FindFirstChild("AimAlign") or Instance.new("AlignOrientation", hrp)
				align.Name = "AimAlign"
				align.Mode = Enum.OrientationAlignmentMode.OneAttachment
				align.Attachment0 = att
				align.MaxTorque = 100000
				align.MaxAngularVelocity = math.huge
				align.RigidityEnabled = true
				align.Enabled = false
				BodyTurn.Align = align
			end
			BodyTurn.Align.CFrame = CFrame.lookAt(Vector3.zero, flat.Unit)
			BodyTurn.Align.Enabled = true
		end
	end

	RunService:BindToRenderStep("KlyrixAimMain", Enum.RenderPriority.Camera.Value - 1, function(dt)
		if state.unloaded then return end
		local cam = workspace.CurrentCamera
		if not cam then return end

		local inMatch = isInActiveMatch()
		matchStateLbl.Text = inMatch and "МАТЧ" or "ЛОББИ"
		matchStateLbl.TextColor3 = inMatch and PALETTE.Green or PALETTE.Ice
		circle.Visible = (not state.allHidden) and AIM.ShowFOV and enabled and (inMatch or not AIM.LobbyGuard)

		if AIM.NoCameraShake then
			local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
			if hum and hum.CameraOffset.Magnitude > 0.8 then
				hum.CameraOffset = hum.CameraOffset.Unit * 0.8
			end
		end

		local targets = getTargets()
		updateESP(cam, targets)

		-- В лобби и после боя аимбот полностью отключён
		if not inMatch then
			lockedPart, lockedTarget, aimLook = nil, nil, nil
			CTX.lockedTarget = nil
			freezeMouse(false)
			releaseBody()
			targetInfo.Visible = false
			return
		end

		local farmCombat = AIM.AutoFarm and CTX.farmTarget ~= nil
		local wantAim
		if farmCombat then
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
			if farmCombat and isTargetValidCombat(CTX.farmTarget) then
				newTarget = CTX.farmTarget
				newPart = getAimPart(CTX.farmTarget.char)
			else
				newPart, newTarget = getClosestTarget(cam, targets, lockedTarget, farmCombat)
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

		if isVisibleForAim(cam, lockedPart, lockedTarget.char) or farmCombat then
			turnBodyTo(aimLook)
		else
			releaseBody()
		end

		freezeMouse(AIM.FreezeMouse and not farmCombat)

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

	RunService:BindToRenderStep("KlyrixCameraOverride", Enum.RenderPriority.Last.Value, function()
		if state.unloaded or not lockedPart or not aimLook or not CTX.inMatch then return end
		local cam = workspace.CurrentCamera
		if cam and (AIM.AimMode == "Override" or AIM.AutoFarm) then
			cam.CFrame = lookCFrame(cam.CFrame.Position, aimLook)
		end
		if AIM.TurnBody and AIM.BodyTurnMode == "Instant" and (AIM.TurnBodyAllDevices or isMobileDevice() or AIM.AutoFarm) then
			turnBodyTo(aimLook)
		end
	end)

	-- [[ ЧИСТЫЙ АВТОСТРЕЛ (БЕЗ ВЫЗОВА МЫШИ НА ТЕЛЕФОНЕ) ]]
	local firing, lastShot = false, 0
	local mobileShootBtnCache = { at = 0, btn = nil }

	local function getMobileShootBtn()
		local now = os.clock()
		if now - mobileShootBtnCache.at < 2 then return mobileShootBtnCache.btn end
		mobileShootBtnCache.at = now
		local found = nil
		for _, inst in ipairs(playerGui:GetDescendants()) do
			if (inst:IsA("ImageButton") or inst:IsA("TextButton")) and inst.Visible then
				local n = string.lower(inst.Name)
				if string.find(n, "shoot", 1, true) or string.find(n, "fire", 1, true) or string.find(n, "attack", 1, true) then
					found = inst
					break
				end
			end
		end
		mobileShootBtnCache.btn = found
		return found
	end

	local function setTrigger(down)
		local tool = player.Character and player.Character:FindFirstChildOfClass("Tool")
		if tool then
			pcall(function()
				if down then tool:Activate() else tool:Deactivate() end
			end)
		end

		if isMobileDevice() then
			-- На телефоне НИКОГДА не дёргаем VirtualInputManager мышь
			if down and firesignal then
				local btn = getMobileShootBtn()
				if btn then
					pcall(firesignal, btn.MouseButton1Down)
				end
			elseif not down and firesignal then
				local btn = getMobileShootBtn()
				if btn then
					pcall(firesignal, btn.MouseButton1Up)
				end
			end
		elseif not menuVisible then
			-- Только на ПК
			pcall(function()
				if down then
					if mouse1press then mouse1press() end
				else
					if mouse1release then mouse1release() end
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

	RunService:BindToRenderStep("KlyrixAutoShoot", Enum.RenderPriority.Last.Value + 1, function()
		if state.unloaded then return end
		local cam = workspace.CurrentCamera
		local myChar = player.Character
		if not CTX.inMatch or not cam or not (myChar and aliveHumanoid(myChar)) or (menuVisible and not AIM.AutoFarm) then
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
					if isTargetValidCombat(t) then
						local er = t.char:FindFirstChild("HumanoidRootPart") or t.char.PrimaryPart
						if er and tryKnifeHeavy(myRoot, er, held.Tool) then
							lastKnifeHeavy = now
							break
						end
					end
				end
			end
		end

		local allowed = (AIM.AutoFarm and CTX.farmTarget ~= nil) or (AIM.AutoShoot == "All") or (AIM.AutoShoot == "Phone" and isMobileDevice())
		if not allowed then
			if firing then setTrigger(false); firing = false end
			return
		end

		local shouldFire = false
		local aimDir = cam.CFrame.LookVector
		local candidates = {}

		if lockedPart and lockedTarget and isLineClear(cam, lockedPart, lockedTarget.char) then
			table.insert(candidates, lockedPart)
		elseif not lockedPart and not state.allHidden then
			for _, t in ipairs(targets) do
				if isTargetValidCombat(t) then
					local p = getAimPart(t.char)
					if p and isLineClear(cam, p, t.char) then table.insert(candidates, p) end
				end
			end
		end

		local maxAngle = AIM.AutoFarm and 18 or (AIM.AutoShootAngle or 10)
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
		if not hum or menuVisible or not CTX.inMatch then
			if crouchDown and not isMobileDevice() then
				crouchDown = false
				pcall(function() VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.C, false, game) end)
			end
			return
		end

		if AIM.BunnyHop and hum.MoveDirection.Magnitude > 0.05 and hum.FloorMaterial ~= Enum.Material.Air then
			hum.Jump = true
		end

		if not isMobileDevice() then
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
		end
	end))

	table.insert(state.onClose, function()
		AIM.EditionFaker = false
		pushDeviceToServer(getRealDevice(), true)
		if firing then setTrigger(false) end
		pcall(function() RunService:UnbindFromRenderStep("KlyrixAimMain") end)
		pcall(function() RunService:UnbindFromRenderStep("KlyrixCameraOverride") end)
		pcall(function() RunService:UnbindFromRenderStep("KlyrixAutoShoot") end)
		releaseBody()
		freezeMouse(false)
		pcall(function() UserInputService.MouseDeltaSensitivity = 1 end)
		pcall(function() hud:Destroy() end)
		pcall(function() espFolder:Destroy() end)
	end)
end

-- [[ ВИЗУАЛЫ, ГЛАДКИЕ 3D ПИТОМЦЫ И КОСМЕТИКА ]]
local function setupVisualsAndPets()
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
		local cLeft, cRight = createTwoCards(cosPage, "Питомец (3D Компаньон)", "Аксессуары и эффекты")
		aimToggle(cLeft, "Включить питомца", "PetEnabled")
		aimChoice(cLeft, "Модель питомца", "PetType", {
			{ "Crystal", "Ледяной кристалл" },
			{ "Wisp", "Зимний дух" },
			{ "WingedCore", "Крылатая сфера" },
		})
		addInfoText(cLeft, "Гладкий неоновый 3D-спутник с орбитами, мягким свечением и ленточным шлейфом.", PALETTE.SubText)

		aimChoice(cRight, "Головной убор", "HatType", {
			{ "None", "Выкл" },
			{ "Santa", "Шапка Санты" },
			{ "Halo", "Золотой нимб" },
			{ "Crown", "Ледяная корона" },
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

	-- Watermark в стиле Klyrix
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
	local wmStroke = stroke(wmFrame, currentAccent.Color, 1.4, 0.2)
	onAccent(function() wmStroke.Color = currentAccent.Color end)
	local wmText = label({
		Size = UDim2.fromScale(0, 1),
		AutomaticSize = Enum.AutomaticSize.X,
		Text = "❄ KLYRIX SNOW " .. CONFIG.Version .. "  |  60 FPS  |  0 ms  |  ЛОББИ",
		TextSize = 11,
		TextColor3 = PALETTE.Title,
		_Weight = "ExtraBold",
		Parent = wmFrame,
	})

	-- Hitmarker
	local hmHolder = create("Frame", {
		Name = "Hitmarker",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(24, 24),
		BackgroundTransparency = 1,
		Visible = false,
		Parent = hud,
	})
	local hmLines = {}
	for _, rot in ipairs({ 45, -45 }) do
		local line = create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(16, 2),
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
				bolt.Size = Vector3.new(0.8, 60, 0.8)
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
				pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 0) })
				pe.Color = (AIM.KillEffect == "IceBurst")
					and ColorSequence.new(PALETTE.Ice, PALETTE.White)
					or ColorSequence.new({
						ColorSequenceKeypoint.new(0, PALETTE.Red),
						ColorSequenceKeypoint.new(0.5, PALETTE.Gold),
						ColorSequenceKeypoint.new(1, PALETTE.Blue),
					})
				pe.LightEmission = 1
				pe.Parent = anchor
				pe:Emit(32)
			end
			Debris:AddItem(anchor, 1.3)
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
				pe.Size = NumberSequence.new(0.24)
				pe.Lifetime = NumberRange.new(3, 5)
				pe.Rate = 80
				pe.Speed = NumberRange.new(4, 9)
				pe.EmissionDirection = Enum.NormalId.Bottom
				pe.LightEmission = 0.7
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

	-- [[ ГЛАДКИЕ НЕОНОВЫЕ 3D ПИТОМЦЫ (БЕЗ ПИКСЕЛЬНОГО МУСОРА) ]]
	local petData = { model = nil, key = nil, pos = nil, core = nil, parts = {}, orbiters = {} }
	local function destroyPet()
		if petData.model then pcall(function() petData.model:Destroy() end) end
		petData.model, petData.key, petData.core = nil, nil, nil
		table.clear(petData.parts)
		table.clear(petData.orbiters)
	end

	local function mkSmoothPart(parent, size, col, mat, transp, meshType)
		local p = Instance.new("Part")
		p.Anchored = true
		p.CanCollide = false
		p.Massless = true
		p.CastShadow = false
		p.Size = size
		p.Color = col
		p.Material = mat or Enum.Material.Neon
		p.Transparency = transp or 0
		if meshType then
			local sm = Instance.new("SpecialMesh")
			sm.MeshType = meshType
			sm.Parent = p
		end
		p.Parent = parent
		return p
	end

	local function ensurePet()
		if not AIM.PetEnabled or state.allHidden then
			destroyPet()
			return
		end
		if petData.model and petData.model.Parent and petData.key == AIM.PetType then return end
		destroyPet()
		petData.key = AIM.PetType

		local m = Instance.new("Model")
		m.Name = "KlyrixPet"
		m.Parent = cosmeticsFolder

		local core = mkSmoothPart(m, Vector3.new(0.72, 0.72, 0.72), PALETTE.Ice, Enum.Material.Neon, 0.05, Enum.MeshType.Sphere)
		m.PrimaryPart = core
		petData.model = m
		petData.core = core

		local light = Instance.new("PointLight")
		light.Color = PALETTE.Ice
		light.Brightness = 1.6
		light.Range = 9
		light.Parent = core

		-- Плавный двойной шлейф-лента
		local a0 = Instance.new("Attachment", core); a0.Position = Vector3.new(0, 0.25, 0)
		local a1 = Instance.new("Attachment", core); a1.Position = Vector3.new(0, -0.25, 0)
		local tr = Instance.new("Trail")
		tr.Attachment0 = a0
		tr.Attachment1 = a1
		tr.Lifetime = 0.55
		tr.LightEmission = 1
		tr.MinLength = 0.05
		tr.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0) })
		tr.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
		tr.Color = ColorSequence.new(PALETTE.Ice, PALETTE.White)
		tr.Parent = core

		local pe = Instance.new("ParticleEmitter")
		pe.Color = ColorSequence.new(PALETTE.White, PALETTE.Ice)
		pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.14), NumberSequenceKeypoint.new(1, 0) })
		pe.Lifetime = NumberRange.new(0.45, 0.9)
		pe.Rate = 16
		pe.Speed = NumberRange.new(0.4, 1.4)
		pe.SpreadAngle = Vector2.new(360, 360)
		pe.LightEmission = 1
		pe.Parent = core

		if AIM.PetType == "Crystal" then
			-- Гладкий ледяной кристалл-октаэдр с внутренним ядром и орбитальными осколками
			core.Size = Vector3.new(0.45, 0.45, 0.45)
			core.Color = PALETTE.White

			local shellTop = mkSmoothPart(m, Vector3.new(0.75, 1.35, 0.75), PALETTE.Ice, Enum.Material.Glass, 0.3, Enum.MeshType.Sphere)
			local shellGlow = mkSmoothPart(m, Vector3.new(0.82, 1.42, 0.82), PALETTE.Blue, Enum.Material.ForceField, 0.15, Enum.MeshType.Sphere)
			table.insert(petData.parts, { Part = shellTop, Off = CFrame.new(), SpinY = 1.6 })
			table.insert(petData.parts, { Part = shellGlow, Off = CFrame.new(), SpinY = -1.2 })

			-- 4 плавных кристаллических сателлита по орбите
			for i = 1, 4 do
				local orb = mkSmoothPart(m, Vector3.new(0.22, 0.42, 0.22), (i % 2 == 0) and PALETTE.Gold or PALETTE.Ice, Enum.Material.Neon, 0, Enum.MeshType.Sphere)
				table.insert(petData.orbiters, { Part = orb, Radius = 1.05, Speed = 2.6, Phase = (i - 1) * (math.pi / 2), Tilt = 0.45 })
			end
		elseif AIM.PetType == "Wisp" then
			-- Зимний дух: светящаяся сфера в стеклянной оболочке + золотой нимб + 3 огонька
			core.Size = Vector3.new(0.58, 0.58, 0.58)
			core.Color = PALETTE.Gold
			light.Color = PALETTE.Gold
			tr.Color = ColorSequence.new(PALETTE.Gold, PALETTE.Ice)

			local glass = mkSmoothPart(m, Vector3.new(1.05, 1.05, 1.05), PALETTE.Ice, Enum.Material.ForceField, 0.2, Enum.MeshType.Sphere)
			table.insert(petData.parts, { Part = glass, Off = CFrame.new(), SpinY = 1.0 })

			for i = 1, 3 do
				local spark = mkSmoothPart(m, Vector3.new(0.2, 0.2, 0.2), PALETTE.White, Enum.Material.Neon, 0, Enum.MeshType.Sphere)
				table.insert(petData.orbiters, { Part = spark, Radius = 0.95, Speed = 3.2, Phase = (i - 1) * (math.pi * 2 / 3), Tilt = -0.55 })
			end
		else
			-- WingedCore: жемчужное ядро с двумя плавными анимированными ледяными крыльями и короной
			core.Size = Vector3.new(0.7, 0.7, 0.7)
			core.Color = PALETTE.White
			local aura = mkSmoothPart(m, Vector3.new(0.92, 0.92, 0.92), PALETTE.Ice, Enum.Material.ForceField, 0.2, Enum.MeshType.Sphere)
			local wingL = mkSmoothPart(m, Vector3.new(1.1, 0.48, 0.1), PALETTE.Ice, Enum.Material.Neon, 0.18, Enum.MeshType.Sphere)
			local wingR = mkSmoothPart(m, Vector3.new(1.1, 0.48, 0.1), PALETTE.Ice, Enum.Material.Neon, 0.18, Enum.MeshType.Sphere)
			local halo = mkSmoothPart(m, Vector3.new(0.75, 0.08, 0.75), PALETTE.Gold, Enum.Material.Neon, 0, Enum.MeshType.Cylinder)

			table.insert(petData.parts, { Part = aura, Off = CFrame.new(), SpinY = 1.4 })
			table.insert(petData.parts, { Part = wingL, Off = CFrame.new(-0.78, 0.05, 0.15), Wing = -1 })
			table.insert(petData.parts, { Part = wingR, Off = CFrame.new(0.78, 0.05, 0.15), Wing = 1 })
			table.insert(petData.parts, { Part = halo, Off = CFrame.new(0, 0.62, 0) * CFrame.Angles(0, 0, math.rad(90)), SpinY = 2.0 })
		end
	end

	-- [[ АКСЕССУАРЫ НА ПЕРСОНАЖА ]]
	local charCos = { hat = nil, wings = nil, trail = nil, trailA0 = nil, trailA1 = nil, wingL = nil, wingR = nil, char = nil, hatType = nil }
	local function clearCharCosmetics()
		for _, k in ipairs({ "hat", "wings", "trail", "trailA0", "trailA1" }) do
			if charCos[k] then pcall(function() charCos[k]:Destroy() end); charCos[k] = nil end
		end
		charCos.wingL, charCos.wingR, charCos.hatType = nil, nil, nil
	end

	local function weldPart(parent, part0, c0, size, col, mat, meshType)
		local p = Instance.new("Part")
		p.CanCollide = false
		p.Massless = true
		p.CastShadow = false
		p.Size = size
		p.Color = col
		p.Material = mat or Enum.Material.Neon
		if meshType then
			local sm = Instance.new("SpecialMesh")
			sm.MeshType = meshType
			sm.Parent = p
		end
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
		if not char or state.allHidden then clearCharCosmetics(); return end
		if charCos.char ~= char then clearCharCosmetics(); charCos.char = char end

		local head = char:FindFirstChild("Head")
		local torso = char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")
		local hrp = char:FindFirstChild("HumanoidRootPart")

		if AIM.HatType ~= "None" and head then
			if not charCos.hat or not charCos.hat.Parent or charCos.hatType ~= AIM.HatType then
				if charCos.hat then pcall(function() charCos.hat:Destroy() end) end
				local hm = Instance.new("Model")
				hm.Name = "KlyrixHat"
				hm.Parent = cosmeticsFolder
				if AIM.HatType == "Halo" then
					weldPart(hm, head, CFrame.new(0, 1.05, 0) * CFrame.Angles(0, 0, math.rad(90)), Vector3.new(0.12, 1.5, 1.5), PALETTE.Gold, Enum.Material.Neon, Enum.MeshType.Cylinder)
				elseif AIM.HatType == "Crown" then
					weldPart(hm, head, CFrame.new(0, 0.62, 0), Vector3.new(1.25, 0.3, 1.25), PALETTE.Gold, Enum.Material.Neon)
					for _, x in ipairs({ -0.45, 0, 0.45 }) do
						weldPart(hm, head, CFrame.new(x, 0.88, -0.48), Vector3.new(0.22, 0.3, 0.22), PALETTE.Ice, Enum.Material.Neon, Enum.MeshType.Sphere)
					end
				else
					weldPart(hm, head, CFrame.new(0, 0.56, 0), Vector3.new(1.36, 0.24, 1.36), PALETTE.White, Enum.Material.SmoothPlastic, Enum.MeshType.Sphere)
					weldPart(hm, head, CFrame.new(0, 0.92, 0.08) * CFrame.Angles(math.rad(-14), 0, 0), Vector3.new(0.98, 0.85, 0.98), PALETTE.Red, Enum.Material.SmoothPlastic, Enum.MeshType.Sphere)
					weldPart(hm, head, CFrame.new(0, 1.34, 0.28), Vector3.new(0.32, 0.32, 0.32), PALETTE.White, Enum.Material.Neon, Enum.MeshType.Sphere)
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
				wm.Name = "KlyrixWings"
				wm.Parent = cosmeticsFolder
				local pL, wL = weldPart(wm, torso, CFrame.new(-1.3, 0.3, 0.72) * CFrame.Angles(0, math.rad(24), math.rad(12)), Vector3.new(2.3, 1.15, 0.12), PALETTE.Ice, Enum.Material.ForceField, Enum.MeshType.Sphere)
				local pR, wR = weldPart(wm, torso, CFrame.new(1.3, 0.3, 0.72) * CFrame.Angles(0, math.rad(-24), math.rad(-12)), Vector3.new(2.3, 1.15, 0.12), PALETTE.Ice, Enum.Material.ForceField, Enum.MeshType.Sphere)
				pL.Transparency, pR.Transparency = 0.18, 0.18
				charCos.wings, charCos.wingL, charCos.wingR = wm, wL, wR
			end
		elseif charCos.wings then
			pcall(function() charCos.wings:Destroy() end)
			charCos.wings, charCos.wingL, charCos.wingR = nil, nil, nil
		end

		if AIM.BodyTrail and hrp then
			if not charCos.trail or not charCos.trail.Parent then
				local a0 = Instance.new("Attachment", hrp); a0.Position = Vector3.new(0, 0.85, 0)
				local a1 = Instance.new("Attachment", hrp); a1.Position = Vector3.new(0, -0.85, 0)
				local tr = Instance.new("Trail")
				tr.Attachment0 = a0
				tr.Attachment1 = a1
				tr.Color = ColorSequence.new(currentAccent.Color, PALETTE.Ice)
				tr.Lifetime = 0.45
				tr.LightEmission = 1
				tr.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(1, 1) })
				tr.Parent = hrp
				charCos.trail, charCos.trailA0, charCos.trailA1 = tr, a0, a1
			end
		elseif charCos.trail then
			pcall(function() charCos.trail:Destroy() end)
			pcall(function() if charCos.trailA0 then charCos.trailA0:Destroy() end end)
			pcall(function() if charCos.trailA1 then charCos.trailA1:Destroy() end end)
			charCos.trail, charCos.trailA0, charCos.trailA1 = nil, nil, nil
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
		ring.Size = Vector3.new(0.06, 1.1, 1.1)
		ring.CFrame = CFrame.new(pos - Vector3.new(0, 2.75, 0)) * CFrame.Angles(0, 0, math.rad(90))
		ring.Transparency = 0.15
		ring.Parent = cosmeticsFolder
		tween(ring, 0.46, { Size = Vector3.new(0.03, 7.2, 7.2), Transparency = 1 })
		Debris:AddItem(ring, 0.5)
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
	RunService:BindToRenderStep("KlyrixVisuals", Enum.RenderPriority.Last.Value + 2, function(dt)
		if state.unloaded then return end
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
			pcall(function() ping = math.floor(Stats.Network.ServerStatsItem["Data Ping"]:GetValue() + 0.5) end)
			wmText.Text = string.format("❄ KLYRIX SNOW %s  |  %d FPS  |  %d ms  |  %s", CONFIG.Version, lastFps, ping, CTX.inMatch and "МАТЧ" or "ЛОББИ")
		end

		if snowPart and snowPart.Parent and workspace.CurrentCamera then
			snowPart.Position = workspace.CurrentCamera.CFrame.Position + Vector3.new(0, 22, 0)
		end

		if AIM.HandChams then applyChamsStep() end

		-- Анимация гладкого 3D питомца
		if petData.model and petData.core then
			local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if hrp then
				local targetPos = (hrp.CFrame * CFrame.new(2.35, 1.65 + math.sin(visClock * 2.8) * 0.3, 1.45)).Position
				petData.pos = petData.pos and petData.pos:Lerp(targetPos, math.clamp(dt * 6.5, 0, 1)) or targetPos
				local baseCF = CFrame.lookAt(petData.pos, petData.pos + hrp.CFrame.LookVector)
				petData.core.CFrame = baseCF

				for _, item in ipairs(petData.parts) do
					if item.Part and item.Part.Parent then
						local cf = baseCF * item.Off
						if item.SpinY then
							cf = cf * CFrame.Angles(0, visClock * item.SpinY, 0)
						elseif item.Wing then
							local flap = math.sin(visClock * 6) * 24 * item.Wing
							cf = cf * CFrame.Angles(0, math.rad(flap), math.rad(12 * item.Wing))
						end
						item.Part.CFrame = cf
					end
				end

				for _, orb in ipairs(petData.orbiters) do
					if orb.Part and orb.Part.Parent then
						local a = visClock * orb.Speed + orb.Phase
						local ox = math.cos(a) * orb.Radius
						local oz = math.sin(a) * orb.Radius
						local oy = math.sin(a * 1.5) * orb.Tilt
						orb.Part.CFrame = baseCF * CFrame.new(ox, oy, oz) * CFrame.Angles(a, a * 0.7, 0)
					end
				end
			end
		end

		if charCos.wingL and charCos.wingR then
			local flap = math.sin(visClock * 4.5) * 14
			charCos.wingL.C0 = CFrame.new(-1.3, 0.3, 0.72) * CFrame.Angles(0, math.rad(24 + flap), math.rad(12))
			charCos.wingR.C0 = CFrame.new(1.3, 0.3, 0.72) * CFrame.Angles(0, math.rad(-24 - flap), math.rad(-12))
		end
	end)

	table.insert(state.onClose, function()
		pcall(function() RunService:UnbindFromRenderStep("KlyrixVisuals") end)
		restoreChams()
		for k, v in pairs(origLight) do pcall(function() Lighting[k] = v end) end
		pcall(function() camera.FieldOfView = origFOV end)
		destroyPet()
		clearCharCosmetics()
		pcall(function() cosmeticsFolder:Destroy() end)
	end)
end

-- [[ АВТОФАРМ 1v1 (БЕЗ ДВОЙНОГО ИНЖЕКТА И БЕЗ РАССИНХРОНА) ]]
local function setupAutoFarm()
	local aimToggle, aimSlider, aimChoice = CTX.aimToggle, CTX.aimSlider, CTX.aimChoice
	local farmStatusLbl, injStatusLbl

	local function getExecutorName()
		local ok, name = pcall(function()
			if identifyexecutor then return identifyexecutor() end
			if getexecutorname then return getexecutorname() end
			return nil
		end)
		return (ok and name and name ~= "") and tostring(name) or "Executor"
	end

	local function getQueueFunc()
		return queue_on_teleport
			or queueonteleport
			or (syn and syn.queue_on_teleport)
			or (fluxus and fluxus.queue_on_teleport)
	end

	local function setAutoFlag(active)
		pcall(function()
			if writefile then writefile(FLAG_FILE, active and "1" or "0") end
		end)
	end

	local function buildBootstrapCode()
		local gid = tostring(game.GameId)
		if writefile and readfile and isfile then
			if type(__SELF_BODY) == "string" and #__SELF_BODY > 200 then
				pcall(writefile, CACHE_FILE, __SELF_BODY)
			end
			return table.concat({
				"if not game:IsLoaded() then game.Loaded:Wait() end",
				"local P = game:GetService('Players')",
				"while not P.LocalPlayer do task.wait(0.1) end",
				"local E = (getgenv and getgenv()) or _G",
				"if E.SNOWHUB_ACTIVE and E.SNOWHUB_ACTIVE.JobId == game.JobId then return end",
				"if E.SNOWHUB_BOOT_LOCK == game.JobId then return end",
				"local okR = (game.GameId == " .. gid .. " or game.GameId == 6035872082 or game.PlaceId == 17625359962)",
				"if not okR then",
				"  local s, inf = pcall(function() return game:GetService('MarketplaceService'):GetProductInfo(game.PlaceId) end)",
				"  okR = s and inf and type(inf.Name) == 'string' and string.find(string.upper(inf.Name), 'RIVALS', 1, true) ~= nil",
				"end",
				"if not okR then return end",
				"if isfile('" .. FLAG_FILE .. "') and readfile('" .. FLAG_FILE .. "') ~= '1' then return end",
				"E.SNOWHUB_BOOT_LOCK = game.JobId",
				"E.SNOWHUB_GAMEID = " .. gid,
				"task.wait(1.6)",
				"if E.SNOWHUB_ACTIVE and E.SNOWHUB_ACTIVE.JobId == game.JobId then return end",
				"if isfile('" .. CACHE_FILE .. "') then",
				"  local src = readfile('" .. CACHE_FILE .. "')",
				"  if type(src) == 'string' and #src > 200 then",
				"    local f = loadstring(src)",
				"    if f then f(src, true) end",
				"  end",
				"end",
			}, "\n")
		end
		return nil
	end

	local function syncAutoInject(fromTeleport, manual)
		local shouldAuto = AIM.AutoInject and AIM.AutoFarm
		setAutoFlag(shouldAuto)

		local qfn = getQueueFunc()
		if not qfn then
			if injStatusLbl then injStatusLbl.Text = "Инжектор: " .. getExecutorName() .. " (нет queue_on_teleport)" end
			return
		end

		if shouldAuto then
			-- Ставим в очередь строго 1 раз за сервер, чтобы исключить 2-й инжект
			if fromTeleport and env.SNOWHUB_QUEUED_JOB ~= game.JobId then
				local code = buildBootstrapCode()
				if code and pcall(qfn, code) then
					env.SNOWHUB_QUEUED_JOB = game.JobId
				end
			end
			if injStatusLbl then
				injStatusLbl.Text = "Инжектор: " .. getExecutorName() .. " • Авто-инжект готов"
				injStatusLbl.TextColor3 = PALETTE.Green
			end
			if manual then
				notify("Авто-инжект", "Защита от 2-го инжекта активна. Перезапустится при телепорте.", 3)
			end
		else
			if injStatusLbl then
				injStatusLbl.Text = "Инжектор: " .. getExecutorName() .. " • Ожидает Автофарм"
				injStatusLbl.TextColor3 = PALETTE.SubText
			end
		end
	end

	CTX.onConfigChanged = function()
		syncAutoInject(false, false)
		if not AIM.AutoFarm then
			CTX.farmTarget = nil
			if CTX.stopFiring then CTX.stopFiring() end
		end
	end

	-- Слушаем ТОЛЬКО Started, чтобы не дублировать постановку в очередь
	trackConn(player.OnTeleport:Connect(function(tpState)
		if tpState == Enum.TeleportState.Started then
			if state.saveAll then state.saveAll(true) end
			syncAutoInject(true, false)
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
		local fLeft, fRight = createTwoCards(farmPage, "Автофарм 1v1", "Инжектор и статус")
		aimToggle(fLeft, "Включить Автофарм", "AutoFarm")
		aimChoice(fLeft, "Режим боя", "AutoFarmMode", {
			{ "Legit", "Legit (Бег)" },
			{ "Rage", "Rage (Агрессивный)" },
		})
		aimToggle(fLeft, "Выбирать лучшее оружие", "AutoBestWeapon")
		aimToggle(fLeft, "Искать 1v1 в лобби", "AutoQueue1v1")
		aimToggle(fLeft, "Авто-рематч / выход", "AutoRematch")
		aimToggle(fLeft, "Anti-AFK (не кикает)", "AntiAFK")

		aimToggle(fRight, "Сам инжектится (Delta/Xeno)", "AutoInject")
		injStatusLbl = addInfoText(fRight, "Инжектор: " .. getExecutorName(), PALETTE.SubText)
		addInfoText(fRight, "В лобби НЕ аимит и НЕ летает вокруг игроков — ищет площадку 1v1 и ждёт старта.", PALETTE.SubText)
		addButton(fRight, "Пересканировать площадки 1v1", function()
			local pads = CTX.scanDuelPads(true)
			notify("Поиск 1v1", "Найдено площадок: " .. tostring(#pads), 2.5)
		end)
		farmStatusLbl = addInfoText(fRight, "Статус: Выключен", PALETTE.Gold)

		local fSliders = createFullCard(farmPage, "Параметры автофарма")
		aimSlider(fSliders, "Дистанция боя", "FarmDistance", 6, 38, 1, " st")
		aimSlider(fSliders, "Скорость стрейфа", "FarmStrafeSpeed", 1, 10, 1, "")
	end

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
			if string.find(ln, pair[1], 1, true) then return pair[2] end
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
					if sc > bestScore then bestScore, bestTool = sc, t end
				end
			end
		end

		if bestTool and bestTool ~= currentTool then
			pcall(function() hum:EquipTool(bestTool) end)
		elseif not currentTool and not CTX.isMobileDevice() then
			pcall(function()
				VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.One, false, game)
				task.wait(0.03)
				VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.One, false, game)
			end)
		end
	end

	-- Клик по кнопкам Ready / Rematch / Lobby / Play 1v1 (без вызова мыши на телефоне)
	local lastUiClick = 0
	local function tryClickButtons(keywords)
		if menuVisible then return false end
		local now = os.clock()
		if now - lastUiClick < 2.2 then return false end

		for _, inst in ipairs(playerGui:GetDescendants()) do
			if inst:IsA("TextButton") and inst.Visible and inst.AbsoluteSize.X > 20 then
				local txt = string.upper(inst.Text or "")
				for _, kw in ipairs(keywords) do
					if string.find(txt, kw, 1, true) then
						lastUiClick = now
						if firesignal then
							pcall(firesignal, inst.MouseButton1Click)
						elseif not CTX.isMobileDevice() then
							pcall(function()
								local cx = inst.AbsolutePosition.X + inst.AbsoluteSize.X * 0.5
								local cy = inst.AbsolutePosition.Y + inst.AbsoluteSize.Y * 0.5 + 36
								VirtualInputManager:SendMouseButtonEvent(cx, cy, 0, true, game, 1)
								task.wait(0.04)
								VirtualInputManager:SendMouseButtonEvent(cx, cy, 0, false, game, 1)
							end)
						end
						return true
					end
				end
			end
		end
		return false
	end

	-- Главный цикл автофарма: строго разделяет ЛОББИ (поиск 1v1) и МАТЧ (бой)
	local activePad, padWaitUntil, lastMoveTo = nil, 0, 0
	local END_BTNS = { "REMATCH", "PLAY AGAIN", "READY", "CONFIRM", "RETURN", "LOBBY", "CONTINUE" }
	local QUEUE_BTNS = { "1V1", "FIND MATCH", "PLAY", "QUEUE" }

	trackConn(RunService.Heartbeat:Connect(function()
		if state.unloaded or not AIM.AutoFarm then
			CTX.farmTarget = nil
			if farmStatusLbl then farmStatusLbl.Text = "Статус: Выключен" end
			return
		end

		local char = player.Character
		local hum = char and CTX.aliveHumanoid(char)
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if not (hum and hrp) then
			CTX.farmTarget = nil
			if AIM.AutoRematch then tryClickButtons(END_BTNS) end
			if farmStatusLbl then farmStatusLbl.Text = "Статус: Ожидание спавна..." end
			return
		end

		local now = os.clock()

		-- РЕЖИМ ЛОББИ: только поиск 1v1, никакого боя и полётов вокруг игроков
		if not CTX.inMatch then
			CTX.farmTarget = nil
			if CTX.stopFiring then CTX.stopFiring() end

			if AIM.AutoRematch then tryClickButtons(END_BTNS) end

			if AIM.AutoQueue1v1 then
				local pads = CTX.scanDuelPads(false)
				if #pads > 0 then
					if not activePad or not activePad.Parent or now > padWaitUntil then
						-- Берём площадку с наивысшим приоритетом (где 1/2 или 1v1)
						activePad = pads[1].Part
						padWaitUntil = now + 14
					end
					local distToPad = (activePad.Position - hrp.Position).Magnitude
					if distToPad > 5 then
						if farmStatusLbl then farmStatusLbl.Text = "Статус: Иду на 1v1 (" .. math.floor(distToPad) .. "м)" end
						if now - lastMoveTo >= 0.25 then
							lastMoveTo = now
							hum:MoveTo(activePad.Position)
							if hum.FloorMaterial ~= Enum.Material.Air and hrp.AssemblyLinearVelocity.Magnitude < 1.8 then
								hum.Jump = true
							end
						end
					else
						if farmStatusLbl then farmStatusLbl.Text = "Статус: Стою в очереди 1v1..." end
						local pp = activePad:FindFirstChildOfClass("ProximityPrompt") or (activePad.Parent and activePad.Parent:FindFirstChildOfClass("ProximityPrompt"))
						if pp and fireproximityprompt then pcall(fireproximityprompt, pp) end
					end
				else
					-- Если физических площадок нет — пробуем кнопку 1v1 в интерфейсе
					tryClickButtons(QUEUE_BTNS)
					if farmStatusLbl then farmStatusLbl.Text = "Статус: Поиск 1v1 в меню..." end
				end
			elseif farmStatusLbl then
				farmStatusLbl.Text = "Статус: В лобби (ожидание)"
			end
			return
		end

		-- РЕЖИМ МАТЧА: реальное движение без телепорт-рассинхрона
		activePad = nil
		local targets = CTX.getTargets()
		local bestT, bestDist = nil, 260
		for _, t in ipairs(targets) do
			if CTX.isTargetValidCombat(t) then
				local er = t.char:FindFirstChild("HumanoidRootPart")
				if er then
					local d = (er.Position - hrp.Position).Magnitude
					if d < bestDist then bestDist, bestT = d, t end
				end
			end
		end

		if not bestT then
			CTX.farmTarget = nil
			if AIM.AutoRematch then tryClickButtons(END_BTNS) end
			if farmStatusLbl then farmStatusLbl.Text = "Статус: Конец раунда / поиск цели" end
			return
		end

		CTX.farmTarget = bestT
		local enemyRoot = bestT.char:FindFirstChild("HumanoidRootPart")
		if not enemyRoot then return end

		equipBestWeapon(bestDist)
		if farmStatusLbl then
			farmStatusLbl.Text = string.format("Статус: Бой (%s) • %d м", AIM.AutoFarmMode, math.floor(bestDist + 0.5))
		end

		if now - lastMoveTo >= 0.1 then
			lastMoveTo = now
			local desired = AIM.FarmDistance or 14
			local diff = enemyRoot.Position - hrp.Position
			local flat = Vector3.new(diff.X, 0, diff.Z)
			local flatDist = flat.Magnitude
			local dir = flatDist > 0.01 and flat.Unit or hrp.CFrame.LookVector
			local right = Vector3.new(-dir.Z, 0, dir.X)

			local strafeFreq = (AIM.FarmStrafeSpeed or 4) * (AIM.AutoFarmMode == "Rage" and 0.9 or 0.45)
			local strafeSign = math.sin(now * strafeFreq) >= 0 and 1 or -1

			if AIM.AutoFarmMode == "Rage" then
				-- Агрессивный бег + плотный стрейф по земле (100% синхрон с сервером)
				local goal
				if flatDist > desired + 2 then
					goal = enemyRoot.Position + right * (strafeSign * 4)
				elseif flatDist < math.max(desired - 3, 5) then
					goal = hrp.Position - dir * 7 + right * (strafeSign * 6)
				else
					goal = enemyRoot.Position - dir * desired + right * (strafeSign * 8)
				end
				hum:MoveTo(goal)
				if hum.FloorMaterial ~= Enum.Material.Air then
					hum.Jump = true
				end
			else
				-- Legit: аккуратное сближение и удержание дистанции
				if flatDist > desired + 2 then
					hum:MoveTo(enemyRoot.Position)
				elseif flatDist < math.max(desired - 3, 5) then
					hum:MoveTo(hrp.Position - dir * 6)
				else
					hum:MoveTo(hrp.Position + right * (strafeSign * 5))
				end
				if hum.FloorMaterial ~= Enum.Material.Air and hrp.AssemblyLinearVelocity.Magnitude < 2 then
					hum.Jump = true
				end
			end
		end
	end))
end

pcall(setupCombatAndESP)
pcall(setupVisualsAndPets)
pcall(setupAutoFarm)

-- [[ ВКЛАДКА НАСТРОЙКИ ]]
do
	local sLeft, sRight = createTwoCards(setPage, "Новогодний декор Klyrix", "Интерфейс")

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
		{ "Rainbow", "Перелив" },
		{ "Blink", "Мерцание" },
		{ "Gold", "Золото" },
	}, function() return CONFIG.GarlandMode end, function(v)
		CONFIG.GarlandMode = v
	end)
	local tOrnaments = addToggle(sLeft, "Шары, хвоя и сугробы", CONFIG.Ornaments, function(on)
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
	addButton(sRight, "Выгрузить скрипт полностью", function()
		fullUnload()
	end)

	local winCard = createFullCard(setPage, "Настройка окна")
	local slTrans = addSlider(winCard, "Прозрачность", 0, 70, math.floor(CONFIG.Transparency * 100 + 0.5), "%", function(v)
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

if CTX.loadSavedConfig then CTX.loadSavedConfig() end
selectTab(tabs[1])

-- [[ КНОПКИ ОКНА, ПЕРЕТАСКИВАНИЕ И АНИМАЦИИ ]]
minimizeButton.MouseButton1Click:Connect(function()
	playClick(1.0)
	minimized = not minimized
	body.Visible = not minimized
	tween(main, 0.25, { Size = minimized and UDim2.new(1, 0, 0, TOP_H + 6) or UDim2.fromScale(1, 1) })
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
	if state.unloaded or not menuVisible or state.allHidden then return end
	clock += dt

	borderGrad.Rotation = (clock * 22) % 360

	if CONFIG.Garland then
		for _, b in ipairs(garlandBulbs) do
			local glow = 0.5
			local col = b.BaseColor
			if CONFIG.GarlandMode == "Blink" then
				glow = ((math.floor(clock * 2.5) + b.Index) % 2 == 0) and 1 or 0.1
			elseif CONFIG.GarlandMode == "Gold" then
				glow = 0.5 + 0.5 * math.sin(clock * 2.2 + b.Phase)
				col = PALETTE.Gold
			elseif CONFIG.GarlandMode == "Rainbow" then
				glow = 0.75 + 0.25 * math.sin(clock * 3 + b.Phase)
				col = Color3.fromHSV(((clock * 0.18 + b.Index * 0.12) % 1), 0.75, 1)
			else
				glow = 0.5 + 0.5 * math.sin(clock * 2.8 + b.Phase)
			end
			b.Bulb.BackgroundColor3 = col
			b.Halo.BackgroundColor3 = col
			b.Outer.BackgroundColor3 = col
			b.Halo.BackgroundTransparency = 0.34 + (1 - glow) * 0.5
			b.Outer.BackgroundTransparency = 0.6 + (1 - glow) * 0.34
		end
	end

	if CONFIG.Ornaments then
		for _, toy in ipairs(baubles) do
			local idle = math.sin(clock * 1.9 + toy.Phase) * 4.2
			local targetAng = math.clamp(idle - dragVelX * 1.3, -26, 26)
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
	while not state.unloaded and gui.Parent do
		local t = string.format("%02d:%02d", math.floor(sec / 60), math.floor(sec % 60))
		if homeSessionLbl then homeSessionLbl.Text = "В игре: " .. t end
		sec += task.wait(1)
	end
end)

setMenuVisible(false)
]====]

local fn, err = loadstring(__SNOWHUB_BODY)
if fn then
	fn(__SNOWHUB_BODY, false)
else
	warn("[KLYRIX SNOW] Ошибка запуска:", err)
end
