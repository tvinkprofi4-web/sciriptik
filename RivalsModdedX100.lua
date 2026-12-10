local __SNOWHUB_BODY = [====[
local __SELF_BODY, __IS_AUTOBOOT = ...

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local PathfindingService = game:GetService("PathfindingService")
local Stats = game:GetService("Stats")
local Debris = game:GetService("Debris")

local okVU, VirtualUser = pcall(function() return game:GetService("VirtualUser") end)
local env = (getgenv and getgenv()) or _G

local CACHE_FILE = "KlyrixSnow_v13_Cache.lua"
local FLAG_FILE = "KlyrixSnow_v13_AutoFlag.txt"
local GAMEID_FILE = "KlyrixSnow_v13_GameId.txt"
local CONFIG_FILE = "KlyrixSnow_v13.cfg"

-- [[ ЗАЩИТА ОТ ДВОЙНОГО ИНЖЕКТА ]]
if env.SNOWHUB_ACTIVE then
	if __IS_AUTOBOOT and env.SNOWHUB_ACTIVE.JobId == game.JobId then
		return
	end
	pcall(function()
		if type(env.SNOWHUB_ACTIVE.Unload) == "function" then
			env.SNOWHUB_ACTIVE.Unload()
		end
	end)
	env.SNOWHUB_ACTIVE = nil
	task.wait(0.08)
end

-- [[ ПРОВЕРКА ПРОЕКТА ]]
local function isTargetGame()
	if RunService:IsStudio() then return true end
	if game.GameId == 6035872082 or game.PlaceId == 17625359962 then return true end
	if env.SNOWHUB_GAMEID and game.GameId == env.SNOWHUB_GAMEID then return true end
	local okG, savedId = pcall(function()
		if isfile and readfile and isfile(GAMEID_FILE) then
			return tonumber(readfile(GAMEID_FILE))
		end
		return nil
	end)
	if okG and savedId and savedId ~= 0 and game.GameId == savedId then return true end
	local remotes = ReplicatedStorage:FindFirstChild("Remotes")
	if remotes and (remotes:FindFirstChild("Matchmaking") or remotes:FindFirstChild("Duels")) then
		return true
	end
	local ok, info = pcall(function() return MarketplaceService:GetProductInfo(game.PlaceId) end)
	if ok and info and type(info.Name) == "string" and string.find(string.upper(info.Name), "RIVALS", 1, true) then
		return true
	end
	return false
end

if not isTargetGame() then
	warn("[KLYRIX SNOW] Целевой плейс не обнаружен.")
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

while not workspace.CurrentCamera do task.wait() end
local camera = workspace.CurrentCamera

local function shallowClone(t)
	if table.clone then return table.clone(t) end
	local r = {}
	for k, v in pairs(t) do r[k] = v end
	return r
end

local function clearTable(t)
	if table.clear then
		table.clear(t)
	else
		for k in pairs(t) do t[k] = nil end
	end
end

-- [[ ПАЛИТРА KLYRIX × NEW YEAR ]]
local PALETTE = {
	Window = Color3.fromRGB(11, 16, 27),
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
	Version = "v13.1",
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
	GarlandMode = "Wave",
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
			for _, hook in ipairs(accentHooks) do hook(false) end
			return true
		end
	end
	return false
end

local state = {
	unloaded = false,
	onClose = {},
	connections = {},
	featureConns = {},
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
	applyConfig = nil,
	quickBarRef = nil,
	gamePhase = "LOBBY",
	inMatch = false,
	queueActive = false,
	farmTarget = nil,
	hitFlashUntil = setmetatable({}, { __mode = "k" }),
}

local function trackConn(conn)
	if conn then table.insert(state.connections, conn) end
	return conn
end

local function setFeatureConn(slot, conn)
	if state.featureConns[slot] then
		pcall(function() state.featureConns[slot]:Disconnect() end)
		state.featureConns[slot] = nil
	end
	if conn then
		state.featureConns[slot] = conn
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

local function detectMobile()
	if playerGui:FindFirstChild("TouchGui") ~= nil then return true end
	local mainGui = playerGui:FindFirstChild("MainGui")
	local mobIn = mainGui and mainGui:FindFirstChild("MobileInputs")
	if mobIn and mobIn:IsA("GuiObject") and mobIn.Visible then return true end
	if UserInputService.TouchEnabled and (UserInputService.AccelerometerEnabled or UserInputService.GyroscopeEnabled) then
		return true
	end
	if UserInputService.TouchEnabled and not UserInputService.MouseEnabled then
		return true
	end
	return false
end
local initialMobile = detectMobile()

local function isGuiReallyVisible(inst)
	if not inst then return false end
	local cur = inst
	while cur and cur ~= playerGui do
		if cur:IsA("LayerCollector") then
			if not cur.Enabled then return false end
		elseif cur:IsA("GuiObject") then
			if not cur.Visible then return false end
		end
		cur = cur.Parent
	end
	if cur ~= playerGui then return false end
	if inst:IsA("GuiObject") then
		local sz = inst.AbsoluteSize
		if sz.X < 6 or sz.Y < 6 then return false end
	end
	return true
end

local function cleanLabelText(raw)
	if type(raw) ~= "string" or raw == "" then return "" end
	local noTags = string.gsub(raw, "<[^>]+>", "")
	local oneLine = string.gsub(noTags, "[%c]+", " ")
	local trimmed = string.gsub(oneLine, "^%s*(.-)%s*$", "%1")
	return string.upper(trimmed)
end

-- Проверка, что контейнер реально отображает контент (не пустая заглушка с Visible=true)
local function hasVisibleContent(container)
	if not container or not isGuiReallyVisible(container) then return false end
	if (container:IsA("TextLabel") or container:IsA("TextButton")) and cleanLabelText(container.Text) ~= "" then
		return true
	end
	for _, d in ipairs(container:GetDescendants()) do
		if d:IsA("TextLabel") or d:IsA("TextButton") then
			if d.TextTransparency < 0.95 and cleanLabelText(d.Text) ~= "" and isGuiReallyVisible(d) then
				return true
			end
		elseif d:IsA("ImageLabel") or d:IsA("ImageButton") then
			if d.Image ~= "" and d.ImageTransparency < 0.95 and isGuiReallyVisible(d) then
				local sz = d.AbsoluteSize
				if sz.X >= 12 and sz.Y >= 12 then return true end
			end
		end
	end
	return false
end

-- [[ ПРЯМОЙ ДОСТУП К REMOTES И UI-УЗЛАМ ПРОЕКТА (БЕЗ КООРДИНАТ И ЭМУЛЯЦИИ ВВОДА) ]]
local GameNet = {
	Matchmaking = {},
	Duels = {},
}

local function resolveRemotes()
	local ok, remotes = pcall(function()
		return ReplicatedStorage:FindFirstChild("Remotes") or ReplicatedStorage:WaitForChild("Remotes", 2)
	end)
	if not ok or not remotes then return end

	local mm = remotes:FindFirstChild("Matchmaking")
	if mm then
		GameNet.Matchmaking.JoinQueue = mm:FindFirstChild("JoinQueue")
		GameNet.Matchmaking.PlayAgain = mm:FindFirstChild("PlayAgain")
		GameNet.Matchmaking.BackToHub = mm:FindFirstChild("BackToHub")
		GameNet.Matchmaking.TryLeaveQueue = mm:FindFirstChild("TryLeaveQueue")
		GameNet.Matchmaking.UpdateQueueStatus = mm:FindFirstChild("UpdateQueueStatus")
	end

	local duels = remotes:FindFirstChild("Duels")
	if duels then
		GameNet.Duels.Vote = duels:FindFirstChild("Vote")
		GameNet.Duels.PickWeaponsAheadOfTime = duels:FindFirstChild("PickWeaponsAheadOfTime")
		GameNet.Duels.SwitchItems = duels:FindFirstChild("SwitchItems")
		GameNet.Duels.Rematch = duels:FindFirstChild("Rematch")
		GameNet.Duels.LeaveDuel = duels:FindFirstChild("LeaveDuel")
		GameNet.Duels.RespawnNow = duels:FindFirstChild("RespawnNow")
		GameNet.Duels.SwitchTeam = duels:FindFirstChild("SwitchTeam")
	end
end
resolveRemotes()

local function safeFireRemote(remote, ...)
	if not remote then
		resolveRemotes()
		return false
	end
	local args = { ... }
	if remote:IsA("RemoteEvent") then
		local ok = pcall(function()
			remote:FireServer(table.unpack(args))
		end)
		return ok
	elseif remote:IsA("RemoteFunction") then
		task.spawn(function()
			pcall(function()
				remote:InvokeServer(table.unpack(args))
			end)
		end)
		return true
	end
	return false
end

local function hasTagMatch(inst, keywords)
	local ok, tags = pcall(function()
		return CollectionService:GetTags(inst)
	end)
	if not ok or type(tags) ~= "table" then return false end
	for _, tag in ipairs(tags) do
		local lt = string.lower(tag)
		for _, kw in ipairs(keywords) do
			if string.find(lt, kw, 1, true) then
				return true
			end
		end
	end
	return false
end

local function isExcludedMobileInput(inst)
	if not inst then return true end
	local cur = inst
	while cur and cur ~= playerGui do
		local n = cur.Name
		if n == "JoystickArea" or n == "DoubleTapArea" or n == "Modal" then
			return true
		end
		cur = cur.Parent
	end
	return false
end

local function bestGuiButtonHost(desc)
	local cur = desc
	for _ = 1, 6 do
		if not cur or cur == playerGui then break end
		if cur:IsA("GuiButton") and not isExcludedMobileInput(cur) then
			return cur
		end
		cur = cur.Parent
	end
	if desc and desc.Parent then
		local sib = desc.Parent:FindFirstChildWhichIsA("GuiButton")
		if sib and not isExcludedMobileInput(sib) then
			return sib
		end
	end
	return nil
end

local function triggerGuiButtonEvent(btn)
	if not btn or not btn:IsA("GuiButton") or isExcludedMobileInput(btn) then
		return false
	end
	local fired = false
	if type(firesignal) == "function" then
		pcall(function()
			firesignal(btn.Activated)
			fired = true
		end)
		pcall(function()
			firesignal(btn.MouseButton1Click)
			fired = true
		end)
	end
	return fired
end

local function findMobileActionButtons()
	local result = { shoot = nil, aim = nil }
	local mainGui = playerGui:FindFirstChild("MainGui")
	local mobInputs = mainGui and mainGui:FindFirstChild("MobileInputs")
	local buttonsFolder = mobInputs and mobInputs:FindFirstChild("Buttons")
	if not buttonsFolder then return result end

	local shootKw = { "shoot", "fire", "attack", "primary", "trigger" }
	local aimKw = { "aim", "ads", "scope", "zoom", "secondary" }

	for _, child in ipairs(buttonsFolder:GetDescendants()) do
		if child:IsA("GuiButton") and not isExcludedMobileInput(child) then
			local ln = string.lower(child.Name)
			if not result.shoot then
				for _, kw in ipairs(shootKw) do
					if string.find(ln, kw, 1, true) or hasTagMatch(child, shootKw) then
						result.shoot = child
						break
					end
				end
			end
			if not result.aim then
				for _, kw in ipairs(aimKw) do
					if string.find(ln, kw, 1, true) or hasTagMatch(child, aimKw) then
						result.aim = child
						break
					end
				end
			end
		end
	end
	return result
end

local GUI_NAME = "KlyrixSnow_v13"

local function getSafeGuiParent()
	local okHui, hui = pcall(function() return gethui and gethui() end)
	if okHui and hui then return hui end
	local okCg, cg = pcall(function() return game:GetService("CoreGui") end)
	if okCg and cg then return cg end
	return playerGui
end
local guiParent = getSafeGuiParent()

for _, oldName in ipairs({ GUI_NAME, "KlyrixSnow_v12", "KlyrixSnow_v11", "SnowHub_NewYear_v10", "AimHud", "AimESP" }) do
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
	for _, conn in ipairs(state.connections) do pcall(function() conn:Disconnect() end) end
	clearTable(state.connections)
	for k, conn in pairs(state.featureConns) do
		pcall(function() conn:Disconnect() end)
		state.featureConns[k] = nil
	end
	for _, cleanup in ipairs(state.onClose) do pcall(cleanup) end
	clearTable(state.onClose)
	pcall(function() if gui and gui.Parent then gui:Destroy() end end)
	if env.SNOWHUB_ACTIVE and env.SNOWHUB_ACTIVE.Unload == fullUnload then
		env.SNOWHUB_ACTIVE = nil
	end
end

env.SNOWHUB_ACTIVE = { JobId = game.JobId, Unload = fullUnload }
trackConn(gui.Destroying:Connect(fullUnload))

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
		anim.Completed:Connect(function() if wrap.Parent then wrap:Destroy() end end)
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
create("UIGradient", {
	Rotation = 90,
	Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(20, 32, 56)),
		ColorSequenceKeypoint.new(0.25, PALETTE.Window),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(9, 13, 22)),
	}),
	Parent = main,
})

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

-- [[ СНЕГОПАД ]]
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

-- [[ НОВОГОДНИЙ ДЕКОР ]]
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

local baubles = {}
do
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
		create("UIGradient", { Rotation = 90, Color = ColorSequence.new(PALETTE.White, PALETTE.Ice), Parent = snowCap })
	end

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
		for _, bo in ipairs({ { 18, 16 }, { 26, 20 }, { 20, 25 } }) do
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
			Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 0.9) }),
			Parent = ic,
		})
	end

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
		create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.5, 0),
			Size = UDim2.fromOffset(1.5, td.Len),
			BackgroundColor3 = PALETTE.Gold,
			BackgroundTransparency = 0.2,
			Parent = pivot,
		})
		local cap = create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, td.Len - 2),
			Size = UDim2.fromOffset(9, 6),
			BackgroundColor3 = PALETTE.Gold,
			ZIndex = 8,
			Parent = pivot,
		})
		corner(cap, 2)
		local ball = create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, td.Len + 3),
			Size = UDim2.fromOffset(td.Size, td.Size),
			BackgroundColor3 = PALETTE.White,
			ZIndex = 8,
			Parent = pivot,
		})
		round(ball)
		create("UIGradient", { Rotation = 45, Color = ColorSequence.new(td.Top, td.Bot), Parent = ball })
		stroke(ball, PALETTE.White, 1.1, 0.55)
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
	Size = UDim2.new(0, 580, 1, 0),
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
	b.MouseEnter:Connect(function() hoveringTopBtn = true; tween(b, 0.16, { BackgroundColor3 = PALETTE.Border }) end)
	b.MouseLeave:Connect(function() hoveringTopBtn = false; tween(b, 0.16, { BackgroundColor3 = PALETTE.Btn }) end)
	return b
end

local closeButton = makeTopBtn("×", -22)
local minimizeButton = makeTopBtn("—", -64)

-- [[ ТЕЛО ОКНА KLYRIX ]]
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
create("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder, Parent = sidebar })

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
	Text = initialMobile and "Mobile • Duels" or "PC • Duels",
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

local accentRow = create("Frame", { Size = UDim2.new(0, 310, 1, 0), BackgroundTransparency = 1, Parent = footer })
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

saveBtn.MouseButton1Click:Connect(function() playClick(1.15); if state.saveAll then state.saveAll(false) end end)
resetBtn.MouseButton1Click:Connect(function() playClick(0.9); if state.resetAll then state.resetAll() end end)

-- [[ ВИДЖЕТЫ ]]
local tabs = {}
local selectedTab = nil
local orderCounter = 0
local function nextOrder() orderCounter += 1; return orderCounter end

local function refreshTabs(dur)
	for _, tab in ipairs(tabs) do
		local active = (tab == selectedTab)
		tween(tab.Button, dur, { BackgroundTransparency = active and 0.08 or 1, BackgroundColor3 = currentAccent.Button })
		tween(tab.Bar, dur, { BackgroundTransparency = active and 0 or 1, BackgroundColor3 = currentAccent.Color })
		tween(tab.Label, dur, { TextColor3 = active and PALETTE.White or PALETTE.TabText })
		tween(tab.Icon, dur, { TextColor3 = active and PALETTE.White or PALETTE.TabText })
	end
end
onAccent(function(instant) refreshTabs(instant and 0 or 0.22) end)

local function selectTab(tab)
	if selectedTab == tab then return end
	selectedTab = tab
	for _, other in ipairs(tabs) do other.Page.Visible = (other == tab) end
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
	create("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder, Parent = page })
	padding(page, 2, 8, 8, 2)

	local tab = { Name = title, Button = btn, Bar = bar, Icon = icon, Label = txt, Page = page }
	table.insert(tabs, tab)
	btn.MouseButton1Click:Connect(function() playClick(1.06); selectTab(tab) end)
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
		if val ~= isOn then isOn = val; render(0.16) end
	end
	function api.Get() return isOn end

	row.MouseButton1Click:Connect(function() playClick(isOn and 0.92 or 1.18); api.Set(not isOn) end)
	return api
end

local function addSlider(cardBox, title, minV, maxV, default, suffix, callback, formatter)
	local row = create("Frame", { Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 1, LayoutOrder = nextOrder(), Parent = cardBox })
	label({ Size = UDim2.new(0, 175, 1, 0), Text = title, TextSize = 13, TextColor3 = PALETTE.Text, TextTruncate = Enum.TextTruncate.AtEnd, Parent = row })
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
	local track = create("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.new(1, 0, 0, 5), BackgroundColor3 = PALETTE.TrackOff, Parent = hitbox })
	round(track)
	local fill = create("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = currentAccent.Color, Parent = track })
	round(fill)
	local knob = create("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.fromOffset(14, 14), BackgroundColor3 = PALETTE.White, ZIndex = 2, Parent = track })
	round(knob)
	local knobStroke = stroke(knob, currentAccent.Color, 2, 0)

	onAccent(function(instant)
		if instant then fill.BackgroundColor3 = currentAccent.Color; knobStroke.Color = currentAccent.Color
		else tween(fill, 0.25, { BackgroundColor3 = currentAccent.Color }); tween(knobStroke, 0.25, { Color = currentAccent.Color }) end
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
		if newV ~= value then value = newV; render(0.08) end
	end
	function api.Get() return value end

	local sliding = false
	local function slideTo(input)
		local a = math.clamp((input.Position.X - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
		api.Set(minV + (maxV - minV) * a)
	end
	hitbox.InputBegan:Connect(function(input) if isPress(input) then sliding = true; slideTo(input) end end)
	trackConn(UserInputService.InputChanged:Connect(function(input) if sliding and isMove(input) then slideTo(input) end end))
	trackConn(UserInputService.InputEnded:Connect(function(input) if sliding and isPress(input) then sliding = false end end))
	return api
end

local function addChoice(cardBox, title, options, getter, setter)
	local row = create("TextButton", { Size = UDim2.new(1, 0, 0, 32), BackgroundTransparency = 1, AutoButtonColor = false, Text = "", LayoutOrder = nextOrder(), Parent = cardBox })
	label({ Size = UDim2.new(1, -124, 1, 0), Text = title, TextSize = 13, TextColor3 = PALETTE.Text, TextTruncate = Enum.TextTruncate.AtEnd, Parent = row })
	local pill = create("TextLabel", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, 0, 0.5, 0),
		Size = UDim2.fromOffset(118, 24),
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
			if opt[1] == cur then pill.Text = opt[2] .. " ▾"; return end
		end
		pill.Text = tostring(cur) .. " ▾"
	end
	row.MouseButton1Click:Connect(function()
		playClick(1.08)
		local cur = getter()
		local idx = 1
		for i, opt in ipairs(options) do if opt[1] == cur then idx = i end end
		setter(options[(idx % #options) + 1][1])
		sync()
	end)
	sync()
	return { Sync = sync }
end

local function addTextBox(cardBox, title, placeholder, getter, setter)
	local row = create("Frame", { Size = UDim2.new(1, 0, 0, 32), BackgroundTransparency = 1, LayoutOrder = nextOrder(), Parent = cardBox })
	label({ Size = UDim2.new(1, -145, 1, 0), Text = title, TextSize = 13, TextColor3 = PALETTE.Text, TextTruncate = Enum.TextTruncate.AtEnd, Parent = row })
	local box = create("TextBox", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, 0, 0.5, 0),
		Size = UDim2.fromOffset(138, 24),
		BackgroundColor3 = PALETTE.Btn,
		PlaceholderText = placeholder,
		PlaceholderColor3 = PALETTE.SubText,
		Text = tostring(getter() or ""),
		TextSize = 11,
		TextColor3 = PALETTE.Gold,
		ClearTextOnFocus = false,
		_Weight = "Bold",
		Parent = row,
	})
	corner(box, 8)
	stroke(box, PALETTE.CardStroke, 1, 0.25)
	box.FocusLost:Connect(function()
		setter(box.Text)
	end)
	return {
		Sync = function()
			if not box:IsFocused() then
				box.Text = tostring(getter() or "")
			end
		end,
	}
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
	btn.MouseEnter:Connect(function() tween(btn, 0.14, { BackgroundColor3 = PALETTE.Border }); tween(s, 0.14, { Color = currentAccent.Color }) end)
	btn.MouseLeave:Connect(function() tween(btn, 0.14, { BackgroundColor3 = PALETTE.Btn }); tween(s, 0.14, { Color = PALETTE.CardStroke }) end)
	btn.MouseButton1Click:Connect(function() playClick(1.12); if callback then task.spawn(callback) end end)
	return btn
end

local bindingKey = false
local function addKeybind(cardBox, title, configKey)
	local row = create("Frame", { Size = UDim2.new(1, 0, 0, 32), BackgroundTransparency = 1, LayoutOrder = nextOrder(), Parent = cardBox })
	label({ Size = UDim2.new(1, -110, 1, 0), Text = title, TextSize = 13, TextColor3 = PALETTE.Text, TextTruncate = Enum.TextTruncate.AtEnd, Parent = row })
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
			if ps == Enum.PlaybackState.Completed and not menuVisible then holder.Visible = false end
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
	local cLeft, cRight = createTwoCards(homePage, "Klyrix × Snow Hub " .. CONFIG.Version, "Управление")
	addInfoText(cLeft, "Точный детектор фаз, автофарм 1v1 через Remotes + firesignal, ходьба/стрейф в RenderStep после ControlModule.", PALETTE.Text)
	addInfoText(cLeft, "Sticky Lock-On по полному телу с проверкой стен через workspace:Raycast без рывков камеры.", PALETTE.Gold)
	homeSessionLbl = addInfoText(cLeft, "В игре: 00:00", PALETTE.SubText)

	addInfoText(cRight, "• G или кнопка ❄ — открыть / закрыть меню", PALETTE.Text)
	addInfoText(cRight, "• P (англ.) — стелс-режим (скрывает всё)", PALETTE.Text)
	addInfoText(cRight, "• F — аим | V — автострел | X — снап", PALETTE.SubText)
end

-- [[ ОБЩИЕ НАСТРОЙКИ ]]
local AIM = {
	AimMode = "Override",
	DeviceMode = "Auto",
	AimPart = "FullBody",
	TargetPriority = "FOV",
	LobbyGuard = true,
	FOV = 160,
	Smoothness = 0.85,
	InstantSnap = true,
	Prediction = 0,
	StickyTarget = true,
	LockGrace = 0.22,
	HoldToAim = true,
	AimThroughWalls = false,
	WallCheck = true,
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
	HeadOnly = false,
	AimHeight = 0.2,
	FreezeMouse = false,
	TurnBody = true,
	TurnBodyAllDevices = true,
	BodyTurnMode = "Instant",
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
	PetType = "Crystal",
	HatType = "None",
	IceWings = false,
	JumpCircles = false,
	BodyTrail = false,
	KillEffect = "IceBurst",
	HideCosInFP = true,
	EditionFaker = false,
	FakeDevice = "Gamepad",
	AutoFarm = false,
	AutoFarmMode = "Legit",
	AutoBestWeapon = true,
	PreferredMap = "Arena",
	PrimaryWeapon = "Assault Rifle",
	SecondaryWeapon = "Handgun",
	MeleeWeapon = "Daggers",
	UtilityWeapon = "Grenade",
	CustomWeaponName = "",
	AutoQueue1v1 = true,
	AutoMapVote = true,
	AutoRematch = true,
	FarmDistance = 18,
	FarmStrafeSpeed = 4,
	AntiAFK = true,
	AutoInject = true,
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

-- [[ ТОЧНЫЙ ДЕТЕКТОР ФАЗ И СКАНЕР ДОСТУПНЫХ КАРТ / ОРУЖИЯ ]]
local MAP_SCORES = {
	ARENA = { Name = "Arena", Score = 100 },
	DELTA = { Name = "Delta", Score = 90 },
	GATE = { Name = "Gate", Score = 85 },
	WESTOWN = { Name = "Westown", Score = 82 },
	BACKROOMS = { Name = "Backrooms", Score = 80 },
	BRAWL = { Name = "Brawl", Score = 78 },
	BRIDGE = { Name = "Bridge", Score = 76 },
	CHESS = { Name = "Chess", Score = 74 },
	CLASH = { Name = "Clash", Score = 72 },
	SPLASH = { Name = "Splash", Score = 70 },
	VILLAGE = { Name = "Village", Score = 68 },
	STUDIO = { Name = "Studio", Score = 66 },
	STATION = { Name = "Station", Score = 64 },
	DOCKS = { Name = "Docks", Score = 62 },
	CROSSROADS = { Name = "Crossroads", Score = 60 },
	BATTLEGROUND = { Name = "Battleground", Score = 58 },
	CONSTRUCTION = { Name = "Construction", Score = 56 },
	RANDOM = { Name = "Random", Score = 10 },
}

local WEAPON_SCORES = {
	["ASSAULT RIFLE"] = { Name = "Assault Rifle", Score = 100 },
	["SNIPER"] = { Name = "Sniper", Score = 96 },
	["BURST RIFLE"] = { Name = "Burst Rifle", Score = 94 },
	["PAINTBALL GUN"] = { Name = "Paintball Gun", Score = 92 },
	["MINIGUN"] = { Name = "Minigun", Score = 91 },
	["ENERGY RIFLE"] = { Name = "Energy Rifle", Score = 90 },
	["RPG"] = { Name = "RPG", Score = 88 },
	["SHOTGUN"] = { Name = "Shotgun", Score = 85 },
	["FLAMETHROWER"] = { Name = "Flamethrower", Score = 84 },
	["CROSSBOW"] = { Name = "Crossbow", Score = 82 },
	["BOW"] = { Name = "Bow", Score = 80 },
	["GRENADE LAUNCHER"] = { Name = "Grenade Launcher", Score = 79 },
	["GUNBLADE"] = { Name = "Gunblade", Score = 79 },
	["UZI"] = { Name = "Uzi", Score = 78 },
	["REVOLVER"] = { Name = "Revolver", Score = 76 },
	["EXOGUN"] = { Name = "Exogun", Score = 75 },
	["SLINGSHOT"] = { Name = "Slingshot", Score = 74 },
	["HANDGUN"] = { Name = "Handgun", Score = 72 },
	["WILDCAT"] = { Name = "Wildcat", Score = 71 },
	["SHORTY"] = { Name = "Shorty", Score = 70 },
	["DAGGERS"] = { Name = "Daggers", Score = 68 },
	["SPRAY"] = { Name = "Spray", Score = 64 },
	["FLARE GUN"] = { Name = "Flare Gun", Score = 62 },
	["KATANA"] = { Name = "Katana", Score = 60 },
	["SCYTHE"] = { Name = "Scythe", Score = 58 },
	["CHAINSAW"] = { Name = "Chainsaw", Score = 56 },
	["KNIFE"] = { Name = "Knife", Score = 54 },
	["BATTLE AXE"] = { Name = "Battle Axe", Score = 52 },
	["RIOT SHIELD"] = { Name = "Riot Shield", Score = 50 },
	["FISTS"] = { Name = "Fists", Score = 48 },
	["TROWEL"] = { Name = "Trowel", Score = 47 },
	["MEDKIT"] = { Name = "Medkit", Score = 46 },
	["MOLOTOV"] = { Name = "Molotov", Score = 44 },
	["GRENADE"] = { Name = "Grenade", Score = 42 },
	["WAR HORN"] = { Name = "War Horn", Score = 40 },
	["FLASHBANG"] = { Name = "Flashbang", Score = 38 },
	["FREEZE RAY"] = { Name = "Freeze Ray", Score = 37 },
	["SATCHEL"] = { Name = "Satchel", Score = 36 },
	["SMOKE GRENADE"] = { Name = "Smoke Grenade", Score = 34 },
	["SUBSPACE TRIPMINE"] = { Name = "Subspace Tripmine", Score = 33 },
	["RANDOM"] = { Name = "Random", Score = 10 },
}

local uiScan = {
	at = 0,
	phase = "LOBBY",
	playBtn = nil,
	mode1v1Btn = nil,
	queueConfirmBtn = nil,
	availableMaps = {},
	availableWeapons = {},
	confirmBtn = nil,
	rematchBtn = nil,
	hubBtn = nil,
	mobileButtons = { shoot = nil, aim = nil },
}

local function isIgnoredForPhaseScan(desc, mainGui)
	if desc:IsDescendantOf(gui) or desc:IsDescendantOf(hud) then return true end
	if mainGui then
		local pl = mainGui:FindFirstChild("PlayerList")
		if pl and (desc == pl or desc:IsDescendantOf(pl)) then return true end
		local mi = mainGui:FindFirstChild("MobileInputs")
		if mi and (desc == mi or desc:IsDescendantOf(mi)) then return true end
		local wm = mainGui:FindFirstChild("WarningMessages")
		if wm and (desc == wm or desc:IsDescendantOf(wm)) then return true end
	end
	local tg = playerGui:FindFirstChild("TouchGui")
	if tg and (desc == tg or desc:IsDescendantOf(tg)) then return true end
	return false
end

local function scanProjectState()
	local now = os.clock()
	if now - uiScan.at < 0.18 then return uiScan end
	uiScan.at = now

	uiScan.mobileButtons = findMobileActionButtons()

	local mainGui = playerGui:FindFirstChild("MainGui")
	local panelsGui = playerGui:FindFirstChild("PanelsGui")
	local pages = panelsGui and panelsGui:FindFirstChild("Pages")
	local rangeGui = playerGui:FindFirstChild("ShootingRangeGui")
	local tpGui = playerGui:FindFirstChild("TeleportingGui")

	local teleporting = (tpGui and tpGui.Enabled and hasVisibleContent(tpGui))
		or (mainGui and hasVisibleContent(mainGui:FindFirstChild("Teleporting")))
	local inRange = (rangeGui and rangeGui.Enabled and hasVisibleContent(rangeGui)) or false
	local countdownActive = (mainGui and hasVisibleContent(mainGui:FindFirstChild("MatchmakingCountdown"))) or false

	local hasPlay, hasToDuels, hasLobbyMenu, hasTryOut = false, false, false, false
	local hasQueueText, hasMapHeader, hasSwitchWeapons, hasRoundEnd = false, false, false, false
	local playBtn, mode1v1Btn, queueConfirmBtn, confirmBtn, rematchBtn, hubBtn = nil, nil, nil, nil, nil, nil
	local availableMaps, availableWeapons = {}, {}
	local seenMaps, seenWeapons = {}, {}

	local roots = {}
	if mainGui then table.insert(roots, mainGui) end
	if pages then table.insert(roots, pages)
	elseif panelsGui then table.insert(roots, panelsGui) end
	if #roots == 0 then table.insert(roots, playerGui) end

	for _, root in ipairs(roots) do
		for _, desc in ipairs(root:GetDescendants()) do
			if isIgnoredForPhaseScan(desc, mainGui) then continue end
			if not (desc:IsA("TextLabel") or desc:IsA("TextButton")) then continue end
			if not isGuiReallyVisible(desc) then continue end

			local ut = cleanLabelText(desc.Text)
			if ut == "" then continue end

			if ut == "PLAY" then
				local btn = bestGuiButtonHost(desc)
				if btn then
					hasPlay = true
					playBtn = btn
				end
			elseif ut == "TO DUELS" then
				hasToDuels = true
			elseif string.find(ut, "TRY OUT ANY WEAPON", 1, true) then
				hasTryOut = true
			elseif ut == "BACKPACK" or ut == "SHOP" or ut == "PASS" or ut == "TASKS" or ut == "COSMETICS" then
				hasLobbyMenu = true
			elseif ut == "1V1" or ut == "1 V 1" or (string.find(ut, "1V1", 1, true) and #ut <= 14 and not string.find(ut, "WIN", 1, true) and not string.find(ut, "STREAK", 1, true)) then
				local btn = bestGuiButtonHost(desc)
				if btn then
					mode1v1Btn = btn
					hasLobbyMenu = true
				end
			elseif ut == "JOIN QUEUE" or ut == "FIND MATCH" or ut == "START QUEUE" then
				queueConfirmBtn = bestGuiButtonHost(desc)
				hasLobbyMenu = true
			elseif string.find(ut, "SEARCHING FOR", 1, true) or string.find(ut, "FINDING MATCH", 1, true) or string.find(ut, "MATCHMAKING", 1, true) or string.find(ut, "CANCEL QUEUE", 1, true) then
				hasQueueText = true
			elseif string.sub(ut, 1, 4) == "MAP:" or ut == "CHOOSE LOADOUT" or ut == "PICK WEAPONS" then
				hasMapHeader = true
			elseif ut == "SWITCH WEAPONS" then
				hasSwitchWeapons = true
			elseif ut == "ROUND WON" or ut == "ROUND LOST" or ut == "VICTORY" or ut == "DEFEAT" or ut == "MATCH OVER" then
				hasRoundEnd = true
			end

			if ut == "READY" or ut == "CONFIRM" or ut == "LOCK IN" then
				confirmBtn = bestGuiButtonHost(desc) or confirmBtn
			elseif ut == "REMATCH" or ut == "PLAY AGAIN" then
				hasRoundEnd = true
				rematchBtn = bestGuiButtonHost(desc) or rematchBtn
			elseif ut == "BACK TO HUB" or ut == "RETURN TO LOBBY" or ut == "RETURN TO HUB" or ut == "LOBBY" then
				hubBtn = bestGuiButtonHost(desc) or hubBtn
			end

			local cleanMap = string.gsub(ut, "%s*%[.*%]", "")
			local mapInfo = MAP_SCORES[cleanMap]
			if mapInfo and not seenMaps[cleanMap] then
				local btn = bestGuiButtonHost(desc)
				if btn then
					seenMaps[cleanMap] = true
					table.insert(availableMaps, { Key = cleanMap, Name = mapInfo.Name, Score = mapInfo.Score, Btn = btn })
				end
			end

			local wepInfo = WEAPON_SCORES[ut]
			if wepInfo and not seenWeapons[ut] then
				local btn = bestGuiButtonHost(desc)
				if btn then
					seenWeapons[ut] = true
					table.insert(availableWeapons, { Key = ut, Name = wepInfo.Name, Score = wepInfo.Score, Btn = btn })
				end
			end
		end
	end

	uiScan.playBtn = playBtn
	uiScan.mode1v1Btn = mode1v1Btn
	uiScan.queueConfirmBtn = queueConfirmBtn
	uiScan.confirmBtn = confirmBtn
	uiScan.rematchBtn = rematchBtn
	uiScan.hubBtn = hubBtn
	uiScan.availableMaps = availableMaps
	uiScan.availableWeapons = availableWeapons

	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local alive = hum ~= nil and hum.Health > 0
	local spectating = false
	if camera and camera.CameraSubject and char then
		if not camera.CameraSubject:IsDescendantOf(char) then
			spectating = true
		end
	end

	local hasEnemyAlive = false
	if CTX.getTargets and CTX.isTargetValidCombat then
		for _, t in ipairs(CTX.getTargets()) do
			if CTX.isTargetValidCombat(t) then
				hasEnemyAlive = true
				break
			end
		end
	end

	local phase = "COMBAT"
	if teleporting then
		phase = "TELEPORT"
	elseif CTX.queueActive or countdownActive or hasQueueText then
		phase = "QUEUE"
	elseif inRange or hasTryOut or (hasToDuels and not hasPlay and not hasLobbyMenu) then
		phase = "RANGE"
	elseif hasPlay or (hasToDuels and hasLobbyMenu) or (mode1v1Btn ~= nil and not hasMapHeader) then
		phase = "LOBBY"
	elseif hasMapHeader or #availableWeapons >= 3 then
		phase = "LOADOUT"
	elseif #availableMaps >= 2 then
		phase = "MAPVOTE"
	elseif hasRoundEnd then
		phase = "ROUND_END"
	elseif not alive or spectating then
		phase = "DEAD"
	elseif hasSwitchWeapons or (char and char:FindFirstChildOfClass("ForceField") ~= nil) then
		phase = "PREP"
	elseif hasEnemyAlive then
		phase = "COMBAT"
	else
		phase = "COMBAT"
	end

	uiScan.phase = phase
	CTX.gamePhase = phase
	CTX.inMatch = (not AIM.LobbyGuard) or (phase == "COMBAT")
	return uiScan
end
CTX.scanProjectState = scanProjectState

local PHASE_LABELS = {
	LOBBY = { "ЛОББИ", PALETTE.Ice },
	RANGE = { "ТИР", PALETTE.Ice },
	QUEUE = { "ПОИСК 1v1", PALETTE.Gold },
	TELEPORT = { "ПЕРЕХОД", PALETTE.Gold },
	MAPVOTE = { "КАРТА", PALETTE.Gold },
	LOADOUT = { "ОРУЖИЕ", PALETTE.Gold },
	PREP = { "СТАРТ", PALETTE.Gold },
	COMBAT = { "БОЙ", PALETTE.Green },
	ROUND_END = { "РАУНД", PALETTE.SubText },
	DEAD = { "СПЕКТР", PALETTE.SubText },
}

-- [[ ЯДРО AIM (FULL-BODY + STICKY БЕЗ ОТКАТА), WALLCHECK, ПОВОРОТ ТЕЛА, ESP ]]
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
	local lockedPart, lockedTarget, aimLook, lastStickyLook = nil, nil, nil, nil
	local desiredBodyLook = nil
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
	CTX.quickBarRef = quickBar
	corner(quickBar, 14)
	local qbStroke = stroke(quickBar, currentAccent.Color, 1.5, 0.15)
	onAccent(function() qbStroke.Color = currentAccent.Color end)

	local qbHeader = create("Frame", { Size = UDim2.new(1, 0, 0, 28), BackgroundTransparency = 1, Parent = quickBar })
	label({ Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -40, 1, 0), Text = "❄ QUICK BAR", TextSize = 11, TextColor3 = PALETTE.Title, _Weight = "ExtraBold", Parent = qbHeader })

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

	qbCollapseBtn.MouseButton1Click:Connect(function() playClick(1.05); setQBCollapsed(not qbCollapsed) end)

	do
		local draggingQB, dragStartQB, startPosQB = false, nil, nil
		qbHeader.InputBegan:Connect(function(input)
			if isPress(input) then draggingQB = true; dragStartQB = input.Position; startPosQB = quickBar.Position end
		end)
		trackConn(UserInputService.InputChanged:Connect(function(input)
			if draggingQB and isMove(input) then
				local d = input.Position - dragStartQB
				quickBar.Position = UDim2.new(startPosQB.X.Scale, startPosQB.X.Offset + d.X, startPosQB.Y.Scale, startPosQB.Y.Offset + d.Y)
			end
		end))
		trackConn(UserInputService.InputEnded:Connect(function(input) if isPress(input) then draggingQB = false end end))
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
		circle.Visible = showHud and AIM.ShowFOV and enabled and CTX.inMatch
		quickBar.Visible = showHud and AIM.ShowQuickBar
		if not showHud then targetInfo.Visible = false end
		statusLabel.Text = AIM.AutoFarm and "● Фарм" or (enabled and "● Активен" or "● Пауза")
		statusLabel.TextColor3 = AIM.AutoFarm and PALETTE.Gold or (enabled and PALETTE.Green or PALETTE.SubText)
		miniDevLbl.Text = (isMobileDevice() and "Mobile" or "PC") .. " • Duels"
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

	local function clearLockState()
		lockedPart = nil
		lockedTarget = nil
		aimLook = nil
		lastStickyLook = nil
		desiredBodyLook = nil
		CTX.lockedTarget = nil
		freezeMouse(false)
		releaseBody()
		targetInfo.Visible = false
	end

	local function applyConfig()
		circle.Size = UDim2.fromOffset(AIM.FOV * 2, AIM.FOV * 2)
		applyEditionFaker(false)
		if not AIM.TurnBody then releaseBody() end
		if not AIM.FreezeMouse then freezeMouse(false) end
		if not enabled and not AIM.AutoFarm then clearLockState() end
		if CTX.onConfigChanged then CTX.onConfigChanged() end
		updateUI()
	end
	CTX.applyConfig = applyConfig

	local function makeQuickRow(title, getter, toggler)
		local r = create("TextButton", { Size = UDim2.new(1, 0, 0, 26), BackgroundColor3 = PALETTE.Card, AutoButtonColor = false, Text = "", Parent = qbBody })
		corner(r, 8)
		label({ Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -48, 1, 0), Text = title, TextSize = 11, TextColor3 = PALETTE.Text, Parent = r })
		local pill = create("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -6, 0.5, 0), Size = UDim2.fromOffset(30, 15), BackgroundColor3 = PALETTE.TrackOff, Parent = r })
		round(pill)
		local dot = create("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 2, 0.5, 0), Size = UDim2.fromOffset(11, 11), BackgroundColor3 = PALETTE.White, Parent = pill })
		round(dot)

		table.insert(CTX.refreshers, function()
			local on = getter()
			pill.BackgroundColor3 = on and PALETTE.ToggleOn or PALETTE.TrackOff
			dot.Position = on and UDim2.new(1, -13, 0.5, 0) or UDim2.new(0, 2, 0.5, 0)
		end)
		r.MouseButton1Click:Connect(function() playClick(getter() and 0.92 or 1.18); toggler() end)
	end

	makeQuickRow("Аимбот", function() return enabled end, function()
		enabled = not enabled
		if not enabled and not AIM.AutoFarm then clearLockState() end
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

	local function getVal(key) if key == "enabled" then return enabled end return AIM[key] end

	local function aimToggle(cardBox, title, key)
		local api = addToggle(cardBox, title, getVal(key), function(on)
			if key == "enabled" then
				enabled = on
				if not on and not AIM.AutoFarm then clearLockState() end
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

	CTX.aimToggle, CTX.aimSlider, CTX.aimChoice = aimToggle, aimSlider, aimChoice

	do
		local quickCard = createFullCard(homePage, "Быстрые переключатели")
		aimToggle(quickCard, "Аимбот (вкл/выкл)", "enabled")
		aimToggle(quickCard, "Lobby Guard (только в фазе БОЙ)", "LobbyGuard")
		aimToggle(quickCard, "Автофарм 1v1 (Remotes + UI)", "AutoFarm")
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
		aimChoice(cLeft, "Зона наводки", "AimPart", {
			{ "FullBody", "Всё тело" },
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
			{ "Rigid", "Плавный" },
		})
		aimToggle(cRight, "KnifeAuto (Ближний бой)", "KnifeAuto")
		aimToggle(cRight, "Не целиться в своих", "TeamCheck")
		aimToggle(cRight, "Проверка стен (Raycast)", "WallCheck")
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
		aimToggle(mLeft, "Sticky Lock-On (без рывков)", "StickyTarget")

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
		if t == "boolean" or t == "number" or t == "string" then table.insert(SAVE_KEYS, k) end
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
			elseif type(v) == "string" then v = string.gsub(v, ";", "") end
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
			elseif k == "ui_Transparency" and tonumber(v) then CONFIG.Transparency = math.clamp(tonumber(v), 0, 0.8); main.BackgroundTransparency = CONFIG.Transparency
			elseif k == "ui_MenuScale" and tonumber(v) then CONFIG.MenuScale = math.clamp(tonumber(v), 0.6, 1.3); fitToScreen()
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
				elseif type(def) == "number" and tonumber(v) then AIM[k] = tonumber(v)
				elseif type(def) == "string" then AIM[k] = v end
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

	-- [[ ВВОД ПК ]]
	trackConn(UserInputService.InputBegan:Connect(function(input, processed)
		if input.UserInputType == AIM.AimHoldButton and not menuVisible then
			holding = true
			return
		end
		if bindingKey or UserInputService:GetFocusedTextBox() then return end

		local key = input.KeyCode
		if key == CONFIG.HideAllKey then state.setStealth(not state.allHidden); return end
		if processed or state.allHidden then return end

		if key == AIM.ToggleKey then
			enabled = not enabled
			if not enabled and not AIM.AutoFarm then clearLockState() end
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
				clearLockState()
			end
		end
	end))

	trackConn(UserInputService.WindowFocusReleased:Connect(function()
		holding = false
		if not AIM.AutoFarm then
			clearLockState()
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

	local function isTargetValidCombat(t)
		local char = t.char
		if not char or not char.Parent then return false end
		if not aliveHumanoid(char) then return false end
		if char:FindFirstChildOfClass("ForceField") then return false end
		if AIM.TeamCheck and isTeammate(t.plr) then return false end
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
		bat = true, crowbar = true, hammer = true, fists = true, melee = true, chainsaw = true,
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
		local evt = tool:FindFirstChild("Heavy") or tool:FindFirstChild("Secondary") or tool:FindFirstChild("HeavyAttack")
		if evt and evt:IsA("RemoteEvent") then pcall(function() evt:FireServer("Heavy") end) end
		return true
	end

	-- [[ ПРОВЕРКА ВИДИМОСТИ ЧЕРЕЗ WORKSPACE:RAYCAST ]]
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

	local FULL_BODY_PARTS = { "HumanoidRootPart", "UpperTorso", "Torso", "Head" }
	local PART_NAMES = {
		FullBody = FULL_BODY_PARTS,
		Head = { "Head" },
		UpperTorso = { "UpperTorso", "Torso" },
		HumanoidRootPart = { "HumanoidRootPart", "Torso" },
	}

	local function getAimPart(char)
		local pName = AIM.HeadOnly and "Head" or AIM.AimPart
		for _, n in ipairs(PART_NAMES[pName] or FULL_BODY_PARTS) do
			local p = char:FindFirstChild(n)
			if p and p:IsA("BasePart") then return p end
		end
		return char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("UpperTorso") or char:FindFirstChild("Head")
	end
	CTX.getAimPart = getAimPart

	local function isLineClear(cam, part, targetChar)
		if not (cam and part and targetChar) then return false end
		local origin = cam.CFrame.Position
		local dir = part.Position - origin
		local ignore = { cam, cosmeticsFolder }
		if player.Character then table.insert(ignore, player.Character) end
		for _, vm in ipairs(getViewmodelIgnore()) do table.insert(ignore, vm) end

		for _ = 1, 8 do
			rayParams.FilterDescendantsInstances = ignore
			local result = workspace:Raycast(origin, dir, rayParams)
			if not result then return true end
			local hit = result.Instance
			if hit:IsDescendantOf(targetChar) then return true end

			local model = hit:FindFirstAncestorOfClass("Model")
			if model and model:FindFirstChildOfClass("Humanoid") then
				table.insert(ignore, model)
			elseif hit:FindFirstAncestorOfClass("Accessory") then
				table.insert(ignore, hit:FindFirstAncestorOfClass("Accessory"))
			elseif hit.Transparency >= 0.95 and not hit.CanCollide then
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
	CTX.isVisibleForAim = isVisibleForAim

	local function findBestVisibleBodyPart(cam, char)
		if not char then return nil end
		local preferred = getAimPart(char)
		if preferred and isVisibleForAim(cam, preferred, char) then
			return preferred
		end
		if AIM.HeadOnly then return nil end
		for _, n in ipairs(FULL_BODY_PARTS) do
			local p = char:FindFirstChild(n)
			if p and p ~= preferred and p:IsA("BasePart") and isVisibleForAim(cam, p, char) then
				return p
			end
		end
		return nil
	end
	CTX.findBestVisibleBodyPart = findBestVisibleBodyPart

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
							visible = findBestVisibleBodyPart(cam, char) ~= nil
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

	-- [[ STICKY CAMERA LOCK-ON ПО ПОЛНОМУ ТЕЛУ БЕЗ ОТКАТА И РЫВКОВ ]]
	local lockSeenAt = 0

	local function checkTarget(cam, t, center, maxFov, ignoreFov)
		if not isTargetValidCombat(t) then return nil end
		local part = findBestVisibleBodyPart(cam, t.char)
		if not part then return nil end

		local fovDist = 0
		if not ignoreFov then
			local sp, onScreen = cam:WorldToViewportPoint(part.Position)
			if not onScreen then return nil end
			fovDist = (Vector2.new(sp.X, sp.Y) - center).Magnitude
			if fovDist >= maxFov then return nil end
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
				return part, current, true
			end
			if os.clock() - lockSeenAt < math.max(AIM.LockGrace, 0.15) and isTargetValidCombat(current) then
				return nil, current, false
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
				if score < bestScore then bestPart, bestTarget, bestScore = part, t, score end
			end
		end
		if bestTarget then lockSeenAt = os.clock() end
		return bestPart, bestTarget, bestPart ~= nil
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

	local BodyTurn = { Active = false, Hum = nil }
	releaseBody = function()
		desiredBodyLook = nil
		if not BodyTurn.Active then return end
		BodyTurn.Active = false
		if BodyTurn.Hum and BodyTurn.Hum.Parent then
			BodyTurn.Hum.AutoRotate = true
		end
		BodyTurn.Hum = nil
	end

	trackConn(RunService.Stepped:Connect(function(_, dt)
		if state.unloaded or not desiredBodyLook or not AIM.TurnBody or not CTX.inMatch then
			if BodyTurn.Active then releaseBody() end
			return
		end
		if not AIM.TurnBodyAllDevices and not isMobileDevice() and not AIM.AutoFarm then
			if BodyTurn.Active then releaseBody() end
			return
		end

		local char = player.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not (hrp and hum and hum.Health > 0) then return end

		local flat = Vector3.new(desiredBodyLook.X, 0, desiredBodyLook.Z)
		if flat.Magnitude < 0.02 then return end

		BodyTurn.Active = true
		BodyTurn.Hum = hum
		hum.AutoRotate = false

		local targetCF = CFrame.lookAt(hrp.Position, hrp.Position + flat.Unit)
		if AIM.BodyTurnMode == "Instant" or AIM.AutoFarm then
			hrp.CFrame = targetCF
		else
			hrp.CFrame = hrp.CFrame:Lerp(targetCF, math.clamp(dt * 24, 0, 1))
		end
	end))

	RunService:BindToRenderStep("KlyrixAimMain", Enum.RenderPriority.Camera.Value - 1, function(dt)
		if state.unloaded then return end
		local cam = workspace.CurrentCamera
		if not cam then return end

		local st = scanProjectState()
		local phaseMeta = PHASE_LABELS[st.phase] or PHASE_LABELS.LOBBY
		matchStateLbl.Text = phaseMeta[1]
		matchStateLbl.TextColor3 = phaseMeta[2]
		circle.Visible = (not state.allHidden) and AIM.ShowFOV and enabled and CTX.inMatch

		if AIM.NoCameraShake then
			local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
			if hum and hum.CameraOffset.Magnitude > 0.8 then
				hum.CameraOffset = hum.CameraOffset.Unit * 0.8
			end
		end

		local targets = getTargets()
		updateESP(cam, targets)

		if not CTX.inMatch then
			clearLockState()
			return
		end

		local farmCombat = AIM.AutoFarm and CTX.farmTarget ~= nil and isTargetValidCombat(CTX.farmTarget)
		local wantAim
		if farmCombat then
			wantAim = aliveHumanoid(player.Character) ~= nil
		elseif state.allHidden then
			wantAim = aliveHumanoid(player.Character) ~= nil and isRmbDown()
		elseif isMobileDevice() then
			wantAim = enabled and not menuVisible and aliveHumanoid(player.Character) ~= nil
		else
			local held = getHeldItem(player.Character)
			wantAim = enabled and not menuVisible and aliveHumanoid(player.Character) ~= nil and (not AIM.HoldToAim or isRmbDown() or (held and held.IsMelee))
		end

		if not wantAim then
			clearLockState()
			return
		end

		local newPart, newTarget, hasLOS = nil, nil, false
		if farmCombat then
			local fp = findBestVisibleBodyPart(cam, CTX.farmTarget.char)
			if fp then
				newTarget = CTX.farmTarget
				newPart = fp
				hasLOS = true
			else
				-- В автофарме поворачиваемся к цели, чтобы видеть путь и сразу наводиться при выходе из-за стены
				local fallbackPart = getAimPart(CTX.farmTarget.char)
				if fallbackPart then
					newTarget = CTX.farmTarget
					newPart = fallbackPart
					hasLOS = true
				end
			end
		end
		if not newPart then
			newPart, newTarget, hasLOS = getClosestTarget(cam, targets, lockedTarget, farmCombat)
		end

		lockedPart = newPart
		lockedTarget = newTarget
		CTX.lockedTarget = lockedTarget

		if lockedPart and hasLOS then
			local want = (aimPosition(lockedPart) - cam.CFrame.Position).Unit
			local baseLook = aimLook or lastStickyLook or cam.CFrame.LookVector
			local nl = baseLook:Lerp(want, smoothAlpha(dt))
			aimLook = nl.Magnitude < 1e-3 and want or nl.Unit
			lastStickyLook = aimLook
			cam.CFrame = lookCFrame(cam.CFrame.Position, aimLook)
			desiredBodyLook = aimLook
			freezeMouse(AIM.FreezeMouse and not farmCombat)
		elseif lockedTarget and AIM.StickyTarget and lastStickyLook then
			aimLook = lastStickyLook
			cam.CFrame = lookCFrame(cam.CFrame.Position, lastStickyLook)
			desiredBodyLook = lastStickyLook
			freezeMouse(AIM.FreezeMouse and not farmCombat)
		else
			clearLockState()
			return
		end

		if AIM.ShowTargetInfo and not state.allHidden and lockedTarget then
			local myRoot = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			local refPart = lockedPart or (lockedTarget.char and lockedTarget.char:FindFirstChild("HumanoidRootPart"))
			local d = (myRoot and refPart) and math.floor((refPart.Position - myRoot.Position).Magnitude + 0.5) or 0
			local ew = getHeldItem(lockedTarget.char)
			targetInfo.Text = string.format("🎯 %s%s  •  %d м", lockedTarget.name, ew and (" [" .. ew.Name .. "]") or "", d)
			targetInfo.Visible = true
		else
			targetInfo.Visible = false
		end
	end)

	RunService:BindToRenderStep("KlyrixCameraOverride", Enum.RenderPriority.Last.Value, function()
		if state.unloaded or not lockedTarget or not aimLook or not CTX.inMatch then return end
		local cam = workspace.CurrentCamera
		if cam and (AIM.AimMode == "Override" or AIM.AutoFarm) then
			cam.CFrame = lookCFrame(cam.CFrame.Position, aimLook)
		end
	end)

	-- [[ АВТОСТРЕЛ ЧЕРЕЗ TOOL:ACTIVATE И КНОПКУ В MainGui.MobileInputs.Buttons БЕЗ КООРДИНАТ ]]
	local firing, lastShot = false, 0
	local mobileFireHeld = false

	local function pulseMobileButton(btn, isDown)
		if not btn or not btn:IsA("GuiButton") or isExcludedMobileInput(btn) then return end
		if type(firesignal) ~= "function" then return end
		if isDown then
			pcall(function() firesignal(btn.MouseButton1Down) end)
			pcall(function() firesignal(btn.Activated) end)
			pcall(function() firesignal(btn.MouseButton1Click) end)
		else
			pcall(function() firesignal(btn.MouseButton1Up) end)
		end
	end

	local function setTrigger(down)
		local tool = player.Character and player.Character:FindFirstChildOfClass("Tool")
		if tool then
			pcall(function()
				if down then tool:Activate() else tool:Deactivate() end
			end)
		end

		if isMobileDevice() then
			local shootBtn = uiScan.mobileButtons and uiScan.mobileButtons.shoot
			if down and not mobileFireHeld then
				mobileFireHeld = true
				pulseMobileButton(shootBtn, true)
			elseif not down and mobileFireHeld then
				mobileFireHeld = false
				pulseMobileButton(shootBtn, false)
			end
		elseif not menuVisible or AIM.AutoFarm then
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
		if firing or mobileFireHeld then
			setTrigger(false)
			firing = false
		end
	end

	RunService:BindToRenderStep("KlyrixAutoShoot", Enum.RenderPriority.Last.Value + 1, function()
		if state.unloaded then return end
		local cam = workspace.CurrentCamera
		local myChar = player.Character
		if not CTX.inMatch or not cam or not (myChar and aliveHumanoid(myChar)) or (menuVisible and not AIM.AutoFarm) then
			if firing or mobileFireHeld then setTrigger(false); firing = false end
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
						if er and tryKnifeHeavy(myRoot, er, held.Tool) then lastKnifeHeavy = now; break end
					end
				end
			end
		end

		local allowed = (AIM.AutoFarm and CTX.farmTarget ~= nil) or (AIM.AutoShoot == "All") or (AIM.AutoShoot == "Phone" and isMobileDevice())
		if not allowed then
			if firing or mobileFireHeld then setTrigger(false); firing = false end
			return
		end

		local shouldFire = false
		local aimDir = cam.CFrame.LookVector
		local candidates = {}

		if lockedPart and lockedTarget and isLineClear(cam, lockedPart, lockedTarget.char) then
			table.insert(candidates, lockedPart)
		elseif not lockedTarget and not state.allHidden then
			for _, t in ipairs(targets) do
				if isTargetValidCombat(t) then
					local p = findBestVisibleBodyPart(cam, t.char)
					if p then table.insert(candidates, p) end
				end
			end
		end

		local maxAngle = AIM.AutoFarm and 18 or (AIM.AutoShootAngle or 10)
		for _, part in ipairs(candidates) do
			local dir = (aimPosition(part) - cam.CFrame.Position).Unit
			local dot = math.clamp(aimDir:Dot(dir), -1, 1)
			if math.deg(math.acos(dot)) <= maxAngle then shouldFire = true; break end
		end

		if shouldFire then
			local now = os.clock()
			if (AIM.AutoShootDelay or 0) <= 0 or (now - lastShot >= AIM.AutoShootDelay) then
				if firing then setTrigger(false) end
				setTrigger(true)
				firing = true
				lastShot = now
			end
		elseif firing or mobileFireHeld then
			setTrigger(false)
			firing = false
		end
	end)

	-- [[ BUNNYHOP & CROUCH SPAM БЕЗ ЭМУЛЯЦИИ КЛАВИШ ]]
	local lastCrouch, crouchedState = 0, false
	trackConn(RunService.Heartbeat:Connect(function()
		local char = player.Character
		local hum = char and aliveHumanoid(char)
		if not hum or (menuVisible and not AIM.AutoFarm) or not CTX.inMatch then
			if crouchedState and char then
				crouchedState = false
				pcall(function() char:SetAttribute("Crouching", false) end)
			end
			return
		end

		if AIM.BunnyHop and hum.MoveDirection.Magnitude > 0.05 and hum.FloorMaterial ~= Enum.Material.Air then
			hum.Jump = true
		end

		local shooting = firing or (not isMobileDevice() and UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1))
		if AIM.CrouchSpam and shooting then
			local now = os.clock()
			if now - lastCrouch >= 0.18 then
				lastCrouch = now
				crouchedState = not crouchedState
				pcall(function() char:SetAttribute("Crouching", crouchedState) end)
			end
		elseif crouchedState then
			crouchedState = false
			pcall(function() char:SetAttribute("Crouching", false) end)
		end
	end))

	table.insert(state.onClose, function()
		AIM.EditionFaker = false
		pushDeviceToServer(getRealDevice(), true)
		if firing or mobileFireHeld then setTrigger(false) end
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

-- [[ ВИЗУАЛЫ, ПИТОМЦЫ И МНОГОСЛОЙНЫЕ ЛЕДЯНЫЕ КРЫЛЬЯ ]]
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
		aimToggle(cLeft, "Скрывать в 1-м лице (прицел)", "HideCosInFP")
		addInfoText(cLeft, "Автоматически прячет питомца, крылья и шапку в бою от 1-го лица, чтобы не мешать обзору.", PALETTE.SubText)

		aimChoice(cRight, "Головной убор", "HatType", {
			{ "None", "Выкл" },
			{ "Santa", "Шапка Санты" },
			{ "Halo", "Золотой нимб" },
			{ "Crown", "Ледяная корона" },
		})
		aimToggle(cRight, "Ледяные крылья (Перья)", "IceWings")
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
		Position = UDim2.fromOffset(175, 10),
		Size = UDim2.fromOffset(0, 26),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = PALETTE.Window,
		BackgroundTransparency = 0.08,
		Parent = hud,
	})
	corner(wmFrame, 9)
	padding(wmFrame, 0, 11, 0, 11)
	local wmStroke = stroke(wmFrame, currentAccent.Color, 1.4, 0.2)
	onAccent(function() wmStroke.Color = currentAccent.Color end)
	local wmText = label({
		Size = UDim2.fromScale(0, 1),
		AutomaticSize = Enum.AutomaticSize.X,
		Text = "❄ KLYRIX " .. CONFIG.Version .. "  |  60 FPS  |  0 ms  |  ЛОББИ",
		TextSize = 11,
		TextColor3 = PALETTE.Title,
		_Weight = "ExtraBold",
		Parent = wmFrame,
	})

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
			anchor.Anchored = true; anchor.CanCollide = false; anchor.Transparency = 1
			anchor.Size = Vector3.new(1, 1, 1); anchor.Position = pos
			anchor.Parent = cosmeticsFolder

			if AIM.KillEffect == "Lightning" then
				local bolt = Instance.new("Part")
				bolt.Anchored = true; bolt.CanCollide = false; bolt.Material = Enum.Material.Neon
				bolt.Color = PALETTE.Ice; bolt.Size = Vector3.new(0.8, 60, 0.8)
				bolt.Position = pos + Vector3.new(0, 30, 0)
				bolt.Parent = cosmeticsFolder
				tween(bolt, 0.35, { Transparency = 1, Size = Vector3.new(0.1, 60, 0.1) })
				Debris:AddItem(bolt, 0.4)
			else
				local pe = Instance.new("ParticleEmitter")
				pe.Rate = 0; pe.Lifetime = NumberRange.new(0.45, 0.85); pe.Speed = NumberRange.new(12, 24)
				pe.SpreadAngle = Vector2.new(360, 360)
				pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0) })
				pe.Color = (AIM.KillEffect == "IceBurst")
					and ColorSequence.new(PALETTE.Ice, PALETTE.White)
					or ColorSequence.new({ ColorSequenceKeypoint.new(0, PALETTE.Red), ColorSequenceKeypoint.new(0.5, PALETTE.Gold), ColorSequenceKeypoint.new(1, PALETTE.Blue) })
				pe.LightEmission = 1; pe.Parent = anchor; pe:Emit(30)
			end
			Debris:AddItem(anchor, 1.3)
		end)
	end

	local origLight = {
		ClockTime = Lighting.ClockTime, Brightness = Lighting.Brightness, Ambient = Lighting.Ambient,
		OutdoorAmbient = Lighting.OutdoorAmbient, FogColor = Lighting.FogColor, FogEnd = Lighting.FogEnd,
		GlobalShadows = Lighting.GlobalShadows,
	}
	local origFOV = camera.FieldOfView

	local snowPart = nil
	local function syncSnow3D()
		if AIM.Snow3D and not state.allHidden then
			if not snowPart or not snowPart.Parent then
				snowPart = Instance.new("Part")
				snowPart.Name = "Snow3DEmitter"
				snowPart.Anchored = true; snowPart.CanCollide = false; snowPart.Transparency = 1
				snowPart.Size = Vector3.new(60, 1, 60); snowPart.Parent = cosmeticsFolder

				local pe = Instance.new("ParticleEmitter")
				pe.Color = ColorSequence.new(PALETTE.White); pe.Size = NumberSequence.new(0.2)
				pe.Lifetime = NumberRange.new(3, 5); pe.Rate = 65; pe.Speed = NumberRange.new(4, 8)
				pe.EmissionDirection = Enum.NormalId.Bottom; pe.LightEmission = 0.6; pe.Parent = snowPart
			end
		elseif snowPart then
			pcall(function() snowPart:Destroy() end); snowPart = nil
		end
	end

	local origMat = setmetatable({}, { __mode = "k" })
	local function restoreChams()
		for part, saved in pairs(origMat) do
			if part and part.Parent then pcall(function() part.Material = saved.Mat; part.Color = saved.Col end) end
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
					if not origMat[desc] then origMat[desc] = { Mat = desc.Material, Col = desc.Color } end
					desc.Material = mat; desc.Color = currentAccent.Color
				end
			end
		end
	end

	local petData = { model = nil, key = nil, pos = nil, core = nil, pe = nil, trail = nil, parts = {}, orbiters = {} }
	local function destroyPet()
		if petData.model then pcall(function() petData.model:Destroy() end) end
		petData.model, petData.key, petData.core, petData.pe, petData.trail = nil, nil, nil, nil, nil
		clearTable(petData.parts); clearTable(petData.orbiters)
	end

	local function mkSmoothPart(parent, size, col, mat, transp, meshType)
		local p = Instance.new("Part")
		p.Anchored = true; p.CanCollide = false; p.Massless = true; p.CastShadow = false
		p.Size = size; p.Color = col; p.Material = mat or Enum.Material.Neon; p.Transparency = transp or 0
		p:SetAttribute("BaseTr", transp or 0)
		if meshType then
			local sm = Instance.new("SpecialMesh")
			sm.MeshType = meshType
			sm.Parent = p
		end
		p.Parent = parent
		return p
	end

	local function ensurePet()
		if not AIM.PetEnabled or state.allHidden then destroyPet(); return end
		if petData.model and petData.model.Parent and petData.key == AIM.PetType then return end
		destroyPet()
		petData.key = AIM.PetType

		local m = Instance.new("Model")
		m.Name = "KlyrixPet"
		m.Parent = cosmeticsFolder

		local core = mkSmoothPart(m, Vector3.new(0.55, 0.55, 0.55), PALETTE.Ice, Enum.Material.Neon, 0.05, Enum.MeshType.Sphere)
		m.PrimaryPart = core
		petData.model = m
		petData.core = core

		local a0 = Instance.new("Attachment", core); a0.Position = Vector3.new(0, 0.18, 0)
		local a1 = Instance.new("Attachment", core); a1.Position = Vector3.new(0, -0.18, 0)
		local tr = Instance.new("Trail")
		tr.Attachment0 = a0; tr.Attachment1 = a1; tr.Lifetime = 0.45; tr.LightEmission = 0.9
		tr.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0) })
		tr.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) })
		tr.Color = ColorSequence.new(PALETTE.Ice, PALETTE.White)
		tr.Parent = core
		petData.trail = tr

		local pe = Instance.new("ParticleEmitter")
		pe.Color = ColorSequence.new(PALETTE.Ice, PALETTE.White)
		pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.08), NumberSequenceKeypoint.new(1, 0) })
		pe.Lifetime = NumberRange.new(0.35, 0.65); pe.Rate = 8; pe.Speed = NumberRange.new(0.3, 0.9)
		pe.SpreadAngle = Vector2.new(360, 360); pe.LightEmission = 0.8; pe.Parent = core
		petData.pe = pe

		if AIM.PetType == "Crystal" then
			core.Size = Vector3.new(0.35, 0.35, 0.35); core.Color = PALETTE.White
			local topCone = mkSmoothPart(m, Vector3.new(0.62, 1.15, 0.62), PALETTE.Ice, Enum.Material.Glass, 0.25, Enum.MeshType.Sphere)
			local aura = mkSmoothPart(m, Vector3.new(0.7, 1.22, 0.7), PALETTE.Blue, Enum.Material.ForceField, 0.2, Enum.MeshType.Sphere)
			table.insert(petData.parts, { Part = topCone, Off = CFrame.new(), SpinY = 1.4 })
			table.insert(petData.parts, { Part = aura, Off = CFrame.new(), SpinY = -1.0 })
			for i = 1, 3 do
				local orb = mkSmoothPart(m, Vector3.new(0.16, 0.3, 0.16), (i == 1) and PALETTE.Gold or PALETTE.Ice, Enum.Material.Neon, 0, Enum.MeshType.Sphere)
				table.insert(petData.orbiters, { Part = orb, Radius = 0.85, Speed = 2.4, Phase = (i - 1) * (math.pi * 2 / 3), Tilt = 0.35 })
			end
		elseif AIM.PetType == "Wisp" then
			core.Size = Vector3.new(0.48, 0.48, 0.48); core.Color = PALETTE.Gold
			tr.Color = ColorSequence.new(PALETTE.Gold, PALETTE.Ice)
			local shell = mkSmoothPart(m, Vector3.new(0.85, 0.85, 0.85), PALETTE.Ice, Enum.Material.ForceField, 0.25, Enum.MeshType.Sphere)
			table.insert(petData.parts, { Part = shell, Off = CFrame.new(), SpinY = 0.9 })
			for i = 1, 3 do
				local sp = mkSmoothPart(m, Vector3.new(0.14, 0.14, 0.14), PALETTE.White, Enum.Material.Neon, 0, Enum.MeshType.Sphere)
				table.insert(petData.orbiters, { Part = sp, Radius = 0.78, Speed = 3.0, Phase = (i - 1) * (math.pi * 2 / 3), Tilt = -0.4 })
			end
		else
			core.Size = Vector3.new(0.55, 0.55, 0.55); core.Color = PALETTE.White
			local aura = mkSmoothPart(m, Vector3.new(0.75, 0.75, 0.75), PALETTE.Ice, Enum.Material.ForceField, 0.25, Enum.MeshType.Sphere)
			table.insert(petData.parts, { Part = aura, Off = CFrame.new(), SpinY = 1.2 })
			for side = -1, 1, 2 do
				for f = 1, 3 do
					local feather = mkSmoothPart(m, Vector3.new(0.85 - f * 0.14, 0.16, 0.06), PALETTE.Ice, Enum.Material.Neon, 0.15, Enum.MeshType.Sphere)
					table.insert(petData.parts, {
						Part = feather,
						Off = CFrame.new(side * (0.55 + f * 0.08), 0.18 - f * 0.14, 0.12 + f * 0.04) * CFrame.Angles(0, 0, math.rad(side * (22 - f * 14))),
						Wing = side,
					})
				end
			end
		end
	end

	local charCos = { hat = nil, wings = nil, trail = nil, trailA0 = nil, trailA1 = nil, wingWelds = {}, char = nil, hatType = nil }
	local function clearCharCosmetics()
		for _, k in ipairs({ "hat", "wings", "trail", "trailA0", "trailA1" }) do
			if charCos[k] then pcall(function() charCos[k]:Destroy() end); charCos[k] = nil end
		end
		clearTable(charCos.wingWelds)
		charCos.hatType = nil
	end

	local function weldPart(parent, part0, c0, size, col, mat, transp, meshType)
		local p = Instance.new("Part")
		p.CanCollide = false; p.Massless = true; p.CastShadow = false
		p.Size = size; p.Color = col; p.Material = mat or Enum.Material.Neon; p.Transparency = transp or 0
		p:SetAttribute("BaseTr", transp or 0)
		if meshType then
			local sm = Instance.new("SpecialMesh")
			sm.MeshType = meshType
			sm.Parent = p
		end
		p.CFrame = part0.CFrame * c0
		p.Parent = parent
		local w = Instance.new("Weld")
		w.Part0 = part0; w.Part1 = p; w.C0 = c0; w.Parent = p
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
				local hm = Instance.new("Model"); hm.Name = "KlyrixHat"; hm.Parent = cosmeticsFolder
				if AIM.HatType == "Halo" then
					weldPart(hm, head, CFrame.new(0, 1.05, 0) * CFrame.Angles(0, 0, math.rad(90)), Vector3.new(0.1, 1.45, 1.45), PALETTE.Gold, Enum.Material.Neon, 0, Enum.MeshType.Cylinder)
				elseif AIM.HatType == "Crown" then
					weldPart(hm, head, CFrame.new(0, 0.62, 0), Vector3.new(1.2, 0.28, 1.2), PALETTE.Gold, Enum.Material.Neon, 0)
					for _, x in ipairs({ -0.42, 0, 0.42 }) do
						weldPart(hm, head, CFrame.new(x, 0.86, -0.45), Vector3.new(0.2, 0.28, 0.2), PALETTE.Ice, Enum.Material.Neon, 0, Enum.MeshType.Sphere)
					end
				else
					weldPart(hm, head, CFrame.new(0, 0.56, 0), Vector3.new(1.34, 0.22, 1.34), PALETTE.White, Enum.Material.SmoothPlastic, 0, Enum.MeshType.Sphere)
					weldPart(hm, head, CFrame.new(0, 0.9, 0.08) * CFrame.Angles(math.rad(-14), 0, 0), Vector3.new(0.95, 0.82, 0.95), PALETTE.Red, Enum.Material.SmoothPlastic, 0, Enum.MeshType.Sphere)
					weldPart(hm, head, CFrame.new(0, 1.3, 0.26), Vector3.new(0.3, 0.3, 0.3), PALETTE.White, Enum.Material.Neon, 0, Enum.MeshType.Sphere)
				end
				charCos.hat = hm; charCos.hatType = AIM.HatType
			end
		elseif charCos.hat then
			pcall(function() charCos.hat:Destroy() end); charCos.hat, charCos.hatType = nil, nil
		end

		if AIM.IceWings and torso then
			if not charCos.wings or not charCos.wings.Parent then
				local wm = Instance.new("Model"); wm.Name = "KlyrixWings"; wm.Parent = cosmeticsFolder
				clearTable(charCos.wingWelds)
				local featherSpecs = {
					{ Len = 2.6, H = 0.32, Y = 0.75, Z = 0.95, Yaw = 34, Roll = 28, Col = PALETTE.Ice, Mat = Enum.Material.Neon, Tr = 0.2 },
					{ Len = 2.35, H = 0.30, Y = 0.42, Z = 1.05, Yaw = 36, Roll = 14, Col = PALETTE.White, Mat = Enum.Material.ForceField, Tr = 0.15 },
					{ Len = 2.05, H = 0.28, Y = 0.08, Z = 1.12, Yaw = 38, Roll = 0, Col = PALETTE.Ice, Mat = Enum.Material.Neon, Tr = 0.22 },
					{ Len = 1.7, H = 0.26, Y = -0.26, Z = 1.15, Yaw = 40, Roll = -14, Col = PALETTE.Blue, Mat = Enum.Material.ForceField, Tr = 0.2 },
					{ Len = 1.35, H = 0.24, Y = -0.58, Z = 1.12, Yaw = 42, Roll = -28, Col = PALETTE.Ice, Mat = Enum.Material.Neon, Tr = 0.25 },
				}
				for side = -1, 1, 2 do
					for _, fs in ipairs(featherSpecs) do
						local baseC0 = CFrame.new(side * (0.45 + fs.Len * 0.42), fs.Y, fs.Z)
							* CFrame.Angles(0, math.rad(-side * fs.Yaw), math.rad(side * fs.Roll))
						local _, w = weldPart(wm, torso, baseC0, Vector3.new(fs.Len, fs.H, 0.08), fs.Col, fs.Mat, fs.Tr, Enum.MeshType.Sphere)
						table.insert(charCos.wingWelds, { Weld = w, BaseC0 = baseC0, Side = side })
					end
				end
				charCos.wings = wm
			end
		elseif charCos.wings then
			pcall(function() charCos.wings:Destroy() end)
			charCos.wings = nil
			clearTable(charCos.wingWelds)
		end

		if AIM.BodyTrail and hrp then
			if not charCos.trail or not charCos.trail.Parent then
				local a0 = Instance.new("Attachment", hrp); a0.Position = Vector3.new(0, 0.85, 0)
				local a1 = Instance.new("Attachment", hrp); a1.Position = Vector3.new(0, -0.85, 0)
				local tr = Instance.new("Trail")
				tr.Attachment0 = a0; tr.Attachment1 = a1
				tr.Color = ColorSequence.new(currentAccent.Color, PALETTE.Ice)
				tr.Lifetime = 0.45; tr.LightEmission = 1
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

	local lastHideFP = false
	local function setCosmeticsHiddenFP(hide)
		if hide == lastHideFP then return end
		lastHideFP = hide
		for _, mdl in ipairs({ charCos.hat, charCos.wings, petData.model }) do
			if mdl and mdl.Parent then
				for _, d in ipairs(mdl:GetDescendants()) do
					if d:IsA("BasePart") then
						d.Transparency = hide and 1 or (d:GetAttribute("BaseTr") or 0)
					elseif d:IsA("ParticleEmitter") or d:IsA("Trail") then
						d.Enabled = not hide
					end
				end
			end
		end
	end

	local function spawnJumpCircle(pos)
		local ring = Instance.new("Part")
		ring.Anchored = true; ring.CanCollide = false; ring.CastShadow = false
		ring.Shape = Enum.PartType.Cylinder; ring.Material = Enum.Material.Neon
		ring.Color = currentAccent.Color; ring.Size = Vector3.new(0.06, 1.1, 1.1)
		ring.CFrame = CFrame.new(pos - Vector3.new(0, 2.75, 0)) * CFrame.Angles(0, 0, math.rad(90))
		ring.Transparency = 0.15; ring.Parent = cosmeticsFolder
		tween(ring, 0.46, { Size = Vector3.new(0.03, 7.2, 7.2), Transparency = 1 })
		Debris:AddItem(ring, 0.5)
	end

	local function hookJump(char)
		local hum = char:WaitForChild("Humanoid", 5)
		if not hum then
			setFeatureConn("JumpHook", nil)
			return
		end
		setFeatureConn("JumpHook", hum.StateChanged:Connect(function(_, newState)
			if newState == Enum.HumanoidStateType.Jumping and AIM.JumpCircles and not state.allHidden then
				local hrp = char:FindFirstChild("HumanoidRootPart")
				if hrp then spawnJumpCircle(hrp.Position) end
			end
		end))
	end
	if player.Character then task.spawn(hookJump, player.Character) end
	trackConn(player.CharacterAdded:Connect(function(c)
		task.spawn(hookJump, c)
		task.delay(0.4, function()
			lastHideFP = false
			syncCharCosmetics()
		end)
	end))

	local function syncWorldLighting()
		if AIM.Fullbright then
			Lighting.Brightness = 2.5
			Lighting.Ambient = Color3.fromRGB(190, 190, 190)
			Lighting.OutdoorAmbient = Color3.fromRGB(190, 190, 190)
			Lighting.GlobalShadows = false
		elseif AIM.WinterAmbience then
			Lighting.ClockTime = 0.5; Lighting.Brightness = 1.4
			Lighting.Ambient = Color3.fromRGB(90, 125, 175); Lighting.OutdoorAmbient = Color3.fromRGB(100, 140, 195)
			Lighting.FogColor = Color3.fromRGB(28, 52, 86); Lighting.FogEnd = 420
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
		lastHideFP = not lastHideFP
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

		if hmHolder.Visible and os.clock() > hmHideAt then hmHolder.Visible = false end
		if AIM.CameraFOV ~= 70 and workspace.CurrentCamera then workspace.CurrentCamera.FieldOfView = AIM.CameraFOV end

		if wmFrame.Visible and os.clock() - wmTick >= 0.5 then
			wmTick = os.clock()
			local ping = 0
			pcall(function() ping = math.floor(Stats.Network.ServerStatsItem["Data Ping"]:GetValue() + 0.5) end)
			local pm = PHASE_LABELS[CTX.gamePhase] or PHASE_LABELS.LOBBY
			wmText.Text = string.format("❄ KLYRIX %s  |  %d FPS  |  %d ms  |  %s", CONFIG.Version, lastFps, ping, pm[1])
		end

		local cam = workspace.CurrentCamera
		local head = player.Character and player.Character:FindFirstChild("Head")
		local isFP = false
		if AIM.HideCosInFP and cam and head then
			isFP = (cam.CFrame.Position - head.Position).Magnitude < 2.2
		end
		setCosmeticsHiddenFP(isFP)

		if snowPart and snowPart.Parent and cam then
			snowPart.Position = cam.CFrame.Position + Vector3.new(0, 22, 0)
		end

		if AIM.HandChams then applyChamsStep() end

		if petData.model and petData.core and not isFP then
			local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if hrp then
				local targetPos = (hrp.CFrame * CFrame.new(2.2, 1.55 + math.sin(visClock * 2.8) * 0.25, 1.55)).Position
				petData.pos = petData.pos and petData.pos:Lerp(targetPos, math.clamp(dt * 6.5, 0, 1)) or targetPos
				local baseCF = CFrame.lookAt(petData.pos, petData.pos + hrp.CFrame.LookVector)
				petData.core.CFrame = baseCF

				for _, item in ipairs(petData.parts) do
					if item.Part and item.Part.Parent then
						local cf = baseCF * item.Off
						if item.SpinY then
							cf = cf * CFrame.Angles(0, visClock * item.SpinY, 0)
						elseif item.Wing then
							local flap = math.sin(visClock * 6) * 18 * item.Wing
							cf = cf * CFrame.Angles(0, math.rad(flap), 0)
						end
						item.Part.CFrame = cf
					end
				end

				for _, orb in ipairs(petData.orbiters) do
					if orb.Part and orb.Part.Parent then
						local a = visClock * orb.Speed + orb.Phase
						orb.Part.CFrame = baseCF * CFrame.new(math.cos(a) * orb.Radius, math.sin(a * 1.5) * orb.Tilt, math.sin(a) * orb.Radius) * CFrame.Angles(a, a * 0.7, 0)
					end
				end
			end
		end

		if #charCos.wingWelds > 0 and not isFP then
			local flap = math.sin(visClock * 4.2) * 12
			for _, wInfo in ipairs(charCos.wingWelds) do
				if wInfo.Weld and wInfo.Weld.Parent then
					wInfo.Weld.C0 = wInfo.BaseC0 * CFrame.Angles(0, math.rad(-wInfo.Side * flap), 0)
				end
			end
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

-- [[ АВТОФАРМ 1v1: ПРЯМЫЕ REMOTES + FIRESIGNAL + ХОДЬБА В RENDERSTEP ПОСЛЕ CONTROLMODULE ]]
local function setupAutoFarm()
	local aimToggle, aimSlider, aimChoice = CTX.aimToggle, CTX.aimSlider, CTX.aimChoice
	local farmStatusLbl, injStatusLbl

	resolveRemotes()

	if GameNet.Matchmaking.UpdateQueueStatus and GameNet.Matchmaking.UpdateQueueStatus:IsA("RemoteEvent") then
		trackConn(GameNet.Matchmaking.UpdateQueueStatus.OnClientEvent:Connect(function(statusData)
			if type(statusData) == "boolean" then
				CTX.queueActive = statusData
			elseif type(statusData) == "table" then
				CTX.queueActive = (statusData.InQueue == true) or (statusData.Searching == true) or (statusData.Active == true)
			elseif type(statusData) == "string" then
				local ls = string.lower(statusData)
				CTX.queueActive = string.find(ls, "search", 1, true) ~= nil or string.find(ls, "queue", 1, true) ~= nil
			end
		end))
	end

	local function getPreferredWeaponList()
		local custom = string.gsub(AIM.CustomWeaponName or "", "^%s*(.-)%s*$", "%1")
		if custom ~= "" then
			return { custom, AIM.SecondaryWeapon, AIM.MeleeWeapon, AIM.UtilityWeapon }
		end
		return { AIM.PrimaryWeapon, AIM.SecondaryWeapon, AIM.MeleeWeapon, AIM.UtilityWeapon }
	end

	local function requestJoin1v1(st)
		resolveRemotes()
		safeFireRemote(GameNet.Matchmaking.JoinQueue, "1v1")
		if st then
			if st.queueConfirmBtn then
				triggerGuiButtonEvent(st.queueConfirmBtn)
			elseif st.mode1v1Btn then
				triggerGuiButtonEvent(st.mode1v1Btn)
			elseif st.playBtn then
				triggerGuiButtonEvent(st.playBtn)
			end
		end
	end

	local function requestVoteMap(st)
		resolveRemotes()
		local wantedKey = string.upper(AIM.PreferredMap or "Arena")
		local chosenName = AIM.PreferredMap or "Arena"
		local chosenBtn = nil

		if st and #st.availableMaps > 0 then
			for _, m in ipairs(st.availableMaps) do
				if m.Key == wantedKey then
					chosenName = m.Name
					chosenBtn = m.Btn
					break
				end
			end
			if not chosenBtn then
				table.sort(st.availableMaps, function(a, b) return a.Score > b.Score end)
				chosenName = st.availableMaps[1].Name
				chosenBtn = st.availableMaps[1].Btn
			end
		end

		safeFireRemote(GameNet.Duels.Vote, chosenName)
		if chosenBtn then
			triggerGuiButtonEvent(chosenBtn)
		end
		return chosenName
	end

	local function requestPickLoadout(st)
		resolveRemotes()
		local loadout = getPreferredWeaponList()
		safeFireRemote(GameNet.Duels.PickWeaponsAheadOfTime, loadout)
		safeFireRemote(GameNet.Duels.SwitchItems, loadout[1])

		local pickedName = loadout[1]
		if st and #st.availableWeapons > 0 then
			local pickedBtn = nil
			for _, wanted in ipairs(loadout) do
				local wu = string.upper(wanted or "")
				for _, w in ipairs(st.availableWeapons) do
					if w.Key == wu then
						pickedBtn = w.Btn
						pickedName = w.Name
						break
					end
				end
				if pickedBtn then break end
			end
			if not pickedBtn then
				table.sort(st.availableWeapons, function(a, b) return a.Score > b.Score end)
				pickedBtn = st.availableWeapons[1].Btn
				pickedName = st.availableWeapons[1].Name
			end
			if pickedBtn then
				triggerGuiButtonEvent(pickedBtn)
			end
			if st.confirmBtn then
				triggerGuiButtonEvent(st.confirmBtn)
			end
		end
		return pickedName
	end

	local function requestRematchOrHub(st)
		resolveRemotes()
		if AIM.AutoRematch then
			safeFireRemote(GameNet.Duels.Rematch)
			safeFireRemote(GameNet.Matchmaking.PlayAgain)
			if st and st.rematchBtn then
				triggerGuiButtonEvent(st.rematchBtn)
			end
		else
			safeFireRemote(GameNet.Matchmaking.BackToHub)
			safeFireRemote(GameNet.Duels.LeaveDuel)
			if st and st.hubBtn then
				triggerGuiButtonEvent(st.hubBtn)
			end
		end
	end

	local function getExecutorName()
		local ok, name = pcall(function()
			if identifyexecutor then return identifyexecutor() end
			if getexecutorname then return getexecutorname() end
			return nil
		end)
		return (ok and name and name ~= "") and tostring(name) or (RunService:IsStudio() and "Studio" or "Executor")
	end

	local function getQueueFunc()
		return queue_on_teleport
			or queueonteleport
			or (syn and syn.queue_on_teleport)
			or (fluxus and fluxus.queue_on_teleport)
	end

	local function setAutoFlag(active)
		pcall(function() if writefile then writefile(FLAG_FILE, active and "1" or "0") end end)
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
				"if isfile('" .. FLAG_FILE .. "') and readfile('" .. FLAG_FILE .. "') ~= '1' then return end",
				"E.SNOWHUB_BOOT_LOCK = game.JobId",
				"E.SNOWHUB_GAMEID = " .. gid,
				"task.wait(1.5)",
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

	local function syncAutoInject(manual)
		local shouldAuto = AIM.AutoInject and AIM.AutoFarm
		setAutoFlag(shouldAuto)

		local qfn = getQueueFunc()
		if not qfn then
			if injStatusLbl then injStatusLbl.Text = "Среда: " .. getExecutorName() end
			return
		end

		if shouldAuto then
			if env.SNOWHUB_QUEUED_JOB ~= game.JobId then
				local code = buildBootstrapCode()
				if code and pcall(qfn, code) then
					env.SNOWHUB_QUEUED_JOB = game.JobId
				end
			end
			if injStatusLbl then
				injStatusLbl.Text = "Среда: " .. getExecutorName() .. " • Авто-инжект ВЗВЕДЁН"
				injStatusLbl.TextColor3 = PALETTE.Green
			end
			if manual then
				notify("Авто-инжект", "Взведён для " .. getExecutorName(), 3)
			end
		else
			if injStatusLbl then
				injStatusLbl.Text = "Среда: " .. getExecutorName() .. " • Ждёт Автофарм"
				injStatusLbl.TextColor3 = PALETTE.SubText
			end
		end
	end

	CTX.onConfigChanged = function()
		syncAutoInject(false)
		if not AIM.AutoFarm then
			CTX.farmTarget = nil
			if CTX.stopFiring then CTX.stopFiring() end
		end
	end

	trackConn(player.Idled:Connect(function()
		if not AIM.AntiAFK or not okVU or not VirtualUser then return end
		pcall(function()
			VirtualUser:CaptureController()
			VirtualUser:ClickButton2(Vector2.new(0, 0))
		end)
	end))

	do
		local fLeft, fRight = createTwoCards(farmPage, "Автофарм 1v1 (Remotes)", "Выбор карты и снаряжения")
		aimToggle(fLeft, "Включить Автофарм", "AutoFarm")
		aimChoice(fLeft, "Режим боя", "AutoFarmMode", {
			{ "Legit", "Legit (Обход)" },
			{ "Rage", "Rage (Прыжки)" },
		})
		aimToggle(fLeft, "Авто-выбор оружия", "AutoBestWeapon")
		aimToggle(fLeft, "Авто-очередь 1v1", "AutoQueue1v1")
		aimToggle(fLeft, "Авто-голос за карту", "AutoMapVote")
		aimToggle(fLeft, "Авто-рематч (иначе Хаб)", "AutoRematch")
		aimToggle(fLeft, "Anti-AFK", "AntiAFK")

		aimChoice(fRight, "Карта (Vote)", "PreferredMap", {
			{ "Arena", "Arena" }, { "Delta", "Delta" }, { "Gate", "Gate" },
			{ "Westown", "Westown" }, { "Backrooms", "Backrooms" }, { "Brawl", "Brawl" },
			{ "Bridge", "Bridge" }, { "Chess", "Chess" }, { "Clash", "Clash" },
			{ "Random", "Random" },
		})
		aimChoice(fRight, "Основное", "PrimaryWeapon", {
			{ "Assault Rifle", "Assault Rifle" }, { "Sniper", "Sniper" }, { "RPG", "RPG" },
			{ "Shotgun", "Shotgun" }, { "Burst Rifle", "Burst Rifle" }, { "Minigun", "Minigun" },
			{ "Energy Rifle", "Energy Rifle" }, { "Paintball Gun", "Paintball Gun" },
			{ "Flamethrower", "Flamethrower" }, { "Crossbow", "Crossbow" }, { "Bow", "Bow" },
		})
		aimChoice(fRight, "Доп. оружие", "SecondaryWeapon", {
			{ "Handgun", "Handgun" }, { "Flare Gun", "Flare Gun" }, { "Revolver", "Revolver" },
			{ "Uzi", "Uzi" }, { "Shorty", "Shorty" }, { "Exogun", "Exogun" },
			{ "Slingshot", "Slingshot" }, { "Spray", "Spray" },
		})
		aimChoice(fRight, "Ближний бой", "MeleeWeapon", {
			{ "Daggers", "Daggers" }, { "Fists", "Fists" }, { "Knife", "Knife" },
			{ "Katana", "Katana" }, { "Scythe", "Scythe" }, { "Chainsaw", "Chainsaw" },
			{ "Battle Axe", "Battle Axe" }, { "Riot Shield", "Riot Shield" },
		})
		aimChoice(fRight, "Снаряжение", "UtilityWeapon", {
			{ "Grenade", "Grenade" }, { "War Horn", "War Horn" }, { "Wildcat", "Wildcat" },
			{ "Medkit", "Medkit" }, { "Molotov", "Molotov" }, { "Flashbang", "Flashbang" },
			{ "Freeze Ray", "Freeze Ray" }, { "Satchel", "Satchel" }, { "Smoke Grenade", "Smoke" },
		})
		local tbCustom = addTextBox(fRight, "Своё название", "Например: Sniper", function() return AIM.CustomWeaponName end, function(txt)
			AIM.CustomWeaponName = txt
			if CTX.applyConfig then CTX.applyConfig() end
		end)
		table.insert(CTX.refreshers, tbCustom.Sync)

		local fActions = createFullCard(farmPage, "Прямые вызовы Remotes и параметры")
		injStatusLbl = addInfoText(fActions, "Среда: " .. getExecutorName(), PALETTE.SubText)
		farmStatusLbl = addInfoText(fActions, "Статус: Выключен", PALETTE.Gold)

		addButton(fActions, "Войти в очередь 1v1 (JoinQueue)", function()
			uiScan.at = 0
			requestJoin1v1(CTX.scanProjectState())
			notify("Matchmaking", "Отправлен JoinQueue (1v1)", 2)
		end)
		addButton(fActions, "Применить снаряжение сейчас (PickWeapons)", function()
			uiScan.at = 0
			requestPickLoadout(CTX.scanProjectState())
			notify("Duels", "Отправлен PickWeaponsAheadOfTime", 2)
		end)
		addButton(fActions, "Вернуться в хаб (BackToHub)", function()
			safeFireRemote(GameNet.Matchmaking.BackToHub)
			safeFireRemote(GameNet.Duels.LeaveDuel)
		end)

		aimToggle(fActions, "Авто-инжект при телепорте", "AutoInject")
		aimSlider(fActions, "Дистанция боя", "FarmDistance", 8, 40, 1, " st")
		aimSlider(fActions, "Скорость стрейфа", "FarmStrafeSpeed", 1, 10, 1, "")
	end

	local nav = { waypoints = {}, idx = 1, lastCalc = 0, computing = false, stuckCheckAt = 0, lastPos = nil }
	local function updatePathTo(startPos, goalPos, force)
		local now = os.clock()
		if nav.computing or (not force and now - nav.lastCalc < 0.55) then return end
		nav.computing = true
		nav.lastCalc = now
		task.spawn(function()
			local path = PathfindingService:CreatePath({
				AgentRadius = 2.0,
				AgentHeight = 5.0,
				AgentCanJump = true,
			})
			local ok = pcall(function() path:ComputeAsync(startPos, goalPos) end)
			if ok and path.Status == Enum.PathStatus.Success then
				local wps = path:GetWaypoints()
				if #wps >= 2 then
					nav.waypoints = wps
					nav.idx = 2
				else
					nav.waypoints = {}
				end
			else
				nav.waypoints = {}
			end
			nav.computing = false
		end)
	end

	local lastActionAt = 0
	-- Движение и логика фаз автофарма: приоритет Input + 5 (сразу после ControlModule, чтобы вектор Move не обнулялся)
	RunService:BindToRenderStep("KlyrixAutoFarmMove", Enum.RenderPriority.Input.Value + 5, function()
		if state.unloaded or not AIM.AutoFarm then
			CTX.farmTarget = nil
			if farmStatusLbl then farmStatusLbl.Text = "Статус: Выключен" end
			return
		end

		local st = CTX.scanProjectState()
		local phase = st.phase
		local now = os.clock()

		if phase == "RANGE" then
			CTX.farmTarget = nil
			if CTX.stopFiring then CTX.stopFiring() end
			if AIM.AutoQueue1v1 and now - lastActionAt >= 1.8 then
				lastActionAt = now
				safeFireRemote(GameNet.Matchmaking.BackToHub)
				requestJoin1v1(st)
			end
			if farmStatusLbl then farmStatusLbl.Text = "Статус: Тир → переход в 1v1" end
			return
		end

		if phase == "LOBBY" then
			CTX.farmTarget = nil
			if CTX.stopFiring then CTX.stopFiring() end
			if AIM.AutoQueue1v1 and now - lastActionAt >= 1.6 then
				lastActionAt = now
				if farmStatusLbl then farmStatusLbl.Text = "Статус: Вход в 1v1..." end
				requestJoin1v1(st)
			elseif farmStatusLbl then
				farmStatusLbl.Text = "Статус: В лобби"
			end
			return
		end

		if phase == "QUEUE" or phase == "TELEPORT" then
			CTX.farmTarget = nil
			if farmStatusLbl then farmStatusLbl.Text = "Статус: Поиск / Телепорт в дуэль..." end
			return
		end

		if phase == "MAPVOTE" then
			CTX.farmTarget = nil
			if AIM.AutoMapVote and now - lastActionAt >= 1.2 then
				lastActionAt = now
				local picked = requestVoteMap(st)
				if farmStatusLbl then farmStatusLbl.Text = "Статус: Карта → " .. tostring(picked) end
			end
			return
		end

		if phase == "LOADOUT" then
			CTX.farmTarget = nil
			if AIM.AutoBestWeapon and now - lastActionAt >= 0.85 then
				lastActionAt = now
				local picked = requestPickLoadout(st)
				if farmStatusLbl then farmStatusLbl.Text = "Статус: Оружие → " .. tostring(picked) end
			end
			return
		end

		if phase == "ROUND_END" or phase == "DEAD" or phase == "PREP" then
			CTX.farmTarget = nil
			if CTX.stopFiring then CTX.stopFiring() end
			if phase == "DEAD" and now - lastActionAt >= 1.2 then
				lastActionAt = now
				safeFireRemote(GameNet.Duels.RespawnNow)
			elseif phase == "ROUND_END" and now - lastActionAt >= 1.4 then
				lastActionAt = now
				requestRematchOrHub(st)
			end
			if farmStatusLbl then
				farmStatusLbl.Text = (phase == "PREP") and "Статус: Старт раунда..." or "Статус: Ожидание раунда..."
			end
			return
		end

		-- ФАЗА БОЙ: поиск цели до 1500 стадов, обход препятствий, стрейф и прыжки
		local char = player.Character
		local hum = char and CTX.aliveHumanoid(char)
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if not (hum and hrp) then CTX.farmTarget = nil; return end

		local targets = CTX.getTargets()
		local bestT, bestDist = nil, 1500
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
			if farmStatusLbl then farmStatusLbl.Text = "Статус: Нет живых врагов" end
			return
		end

		CTX.farmTarget = bestT
		local enemyRoot = bestT.char:FindFirstChild("HumanoidRootPart")
		if not enemyRoot then return end

		local cam = workspace.CurrentCamera
		local canSee = cam and CTX.findBestVisibleBodyPart(cam, bestT.char) ~= nil

		if farmStatusLbl then
			farmStatusLbl.Text = string.format("Статус: Бой (%s) • %d м", canSee and "Вижу" or "Обход", math.floor(bestDist + 0.5))
		end

		local desired = AIM.FarmDistance or 18
		local diff = enemyRoot.Position - hrp.Position
		local flat = Vector3.new(diff.X, 0, diff.Z)
		local flatDist = flat.Magnitude
		local dirToEnemy = flatDist > 0.05 and flat.Unit or hrp.CFrame.LookVector
		local right = Vector3.new(-dirToEnemy.Z, 0, dirToEnemy.X)

		if now - nav.stuckCheckAt >= 0.45 then
			if nav.lastPos and (hrp.Position - nav.lastPos).Magnitude < 1.2 then
				if hum.FloorMaterial ~= Enum.Material.Air then
					hum.Jump = true
				end
				if not canSee then
					updatePathTo(hrp.Position, enemyRoot.Position, true)
				end
			end
			nav.lastPos = hrp.Position
			nav.stuckCheckAt = now
		end

		if not canSee then
			updatePathTo(hrp.Position, enemyRoot.Position, false)
			local moveVec = dirToEnemy
			local wp = nav.waypoints[nav.idx]
			if wp then
				local wpFlat = Vector3.new(wp.Position.X - hrp.Position.X, 0, wp.Position.Z - hrp.Position.Z)
				if wpFlat.Magnitude < 3.5 then
					nav.idx += 1
					wp = nav.waypoints[nav.idx]
				end
				if wp then
					local d2 = Vector3.new(wp.Position.X - hrp.Position.X, 0, wp.Position.Z - hrp.Position.Z)
					if d2.Magnitude > 0.1 then moveVec = d2.Unit end
					if wp.Action == Enum.PathWaypointAction.Jump and hum.FloorMaterial ~= Enum.Material.Air then
						hum.Jump = true
					end
				end
			end
			hum:Move(moveVec, false)
		else
			nav.waypoints = {}
			local strafeFreq = (AIM.FarmStrafeSpeed or 4) * (AIM.AutoFarmMode == "Rage" and 0.9 or 0.5)
			local strafeSign = math.sin(now * strafeFreq) >= 0 and 1 or -1
			local moveVec
			if flatDist > desired + 3 then
				moveVec = (dirToEnemy + right * (strafeSign * 0.45)).Unit
			elseif flatDist < math.max(desired - 4, 6) then
				moveVec = (-dirToEnemy + right * (strafeSign * 0.65)).Unit
			else
				moveVec = right * strafeSign
			end
			hum:Move(moveVec, false)
			if AIM.AutoFarmMode == "Rage" and hum.FloorMaterial ~= Enum.Material.Air then
				hum.Jump = true
			end
		end
	end)

	table.insert(state.onClose, function()
		pcall(function() RunService:UnbindFromRenderStep("KlyrixAutoFarmMove") end)
		CTX.farmTarget = nil
	end)
end

local function safeRun(name, fn)
	local ok, err = pcall(fn)
	if not ok then
		warn("[KLYRIX SNOW] Ошибка модуля " .. name .. ":", err)
	end
end

safeRun("CombatAndESP", setupCombatAndESP)
safeRun("VisualsAndPets", setupVisualsAndPets)
safeRun("AutoFarm", setupAutoFarm)

-- [[ ВКЛАДКА НАСТРОЙКИ ]]
do
	local sLeft, sRight = createTwoCards(setPage, "Новогодний декор Klyrix", "Интерфейс")

	local tSnow = addToggle(sLeft, "Падающие снежинки", CONFIG.Snowfall, function(on) CONFIG.Snowfall = on; snowLayer.Visible = on end)
	local tGarland = addToggle(sLeft, "Гирлянда на окне", CONFIG.Garland, function(on) CONFIG.Garland = on; garlandFrame.Visible = on end)
	local cGarlandMode = addChoice(sLeft, "Режим гирлянды", {
		{ "Wave", "Волна" }, { "Rainbow", "Перелив" }, { "Blink", "Мерцание" }, { "Gold", "Золото" },
	}, function() return CONFIG.GarlandMode end, function(v) CONFIG.GarlandMode = v end)
	local tOrnaments = addToggle(sLeft, "Шары, хвоя и сугробы", CONFIG.Ornaments, function(on) CONFIG.Ornaments = on; ornamentLayer.Visible = on end)
	local tBlur = addToggle(sLeft, "Размытие фона", CONFIG.Blur, function(on) CONFIG.Blur = on; updateBlur() end)

	local tCompact = addToggle(sRight, "Компактный режим", CONFIG.CompactMode, function(on) CONFIG.CompactMode = on; if state.updateUI then state.updateUI() end end)
	local tSounds = addToggle(sRight, "Звуки кнопок", CONFIG.ButtonSounds, function(on) CONFIG.ButtonSounds = on end)
	local tNotif = addToggle(sRight, "Уведомления", CONFIG.Notifications, function(on) CONFIG.Notifications = on end)
	addButton(sRight, "Выгрузить скрипт полностью", function() fullUnload() end)

	local winCard = createFullCard(setPage, "Настройка окна")
	local slTrans = addSlider(winCard, "Прозрачность", 0, 70, math.floor(CONFIG.Transparency * 100 + 0.5), "%", function(v) CONFIG.Transparency = v / 100; main.BackgroundTransparency = CONFIG.Transparency end)
	local slScale = addSlider(winCard, "Масштаб меню", 60, 130, math.floor(CONFIG.MenuScale * 100 + 0.5), "%", function(v) CONFIG.MenuScale = v / 100; fitToScreen() end)
	local slBlur = addSlider(winCard, "Сила размытия", 0, 25, CONFIG.BlurSize, "", function(v) CONFIG.BlurSize = v; updateBlur() end)
	local slVol = addSlider(winCard, "Громкость звуков", 0, 100, math.floor(CONFIG.SoundVolume * 100 + 0.5), "%", function(v) CONFIG.SoundVolume = v / 100 end)

	local keysCard = createFullCard(setPage, "Горячие клавиши")
	local kbMenu = addKeybind(keysCard, "Открыть / закрыть меню", "ToggleKey")
	local kbStealth = addKeybind(keysCard, "Скрыть ВСЁ (Стелс)", "HideAllKey")

	table.insert(state.uiRefreshers, function()
		tSnow.Sync(CONFIG.Snowfall); tGarland.Sync(CONFIG.Garland); cGarlandMode.Sync()
		tOrnaments.Sync(CONFIG.Ornaments); tBlur.Sync(CONFIG.Blur); tCompact.Sync(CONFIG.CompactMode)
		tSounds.Sync(CONFIG.ButtonSounds); tNotif.Sync(CONFIG.Notifications)
		slTrans.Sync(math.floor(CONFIG.Transparency * 100 + 0.5)); slScale.Sync(math.floor(CONFIG.MenuScale * 100 + 0.5))
		slBlur.Sync(CONFIG.BlurSize); slVol.Sync(math.floor(CONFIG.SoundVolume * 100 + 0.5))
		kbMenu.Sync(); kbStealth.Sync()
	end)
end

if CTX.loadSavedConfig then CTX.loadSavedConfig() end
selectTab(tabs[1])

-- [[ КНОПКИ ОКНА, ПЕРЕТАСКИВАНИЕ И АНИМАЦИИ ]]
minimizeButton.MouseButton1Click:Connect(function()
	playClick(1.0); minimized = not minimized; body.Visible = not minimized
	tween(main, 0.25, { Size = minimized and UDim2.new(1, 0, 0, TOP_H + 6) or UDim2.fromScale(1, 1) })
	updateBlur()
end)

closeButton.MouseButton1Click:Connect(function() playClick(0.9); setMenuVisible(false) end)

do
	local pressing, moved, pressStart, dockStart = false, false, nil, nil
	openButton.InputBegan:Connect(function(input)
		if isPress(input) then
			pressing, moved = true, false
			pressStart = Vector2.new(input.Position.X, input.Position.Y)
			local vp = camera.ViewportSize
			dockStart = Vector2.new(openDock.Position.X.Scale * vp.X + openDock.Position.X.Offset, openDock.Position.Y.Scale * vp.Y + openDock.Position.Y.Offset)
		end
	end)
	trackConn(UserInputService.InputChanged:Connect(function(input)
		if pressing and isMove(input) then
			local d = Vector2.new(input.Position.X, input.Position.Y) - pressStart
			if d.Magnitude >= 6 then moved = true end
			if moved then openDock.Position = UDim2.fromOffset(dockStart.X + d.X, dockStart.Y + d.Y) end
		end
	end))
	trackConn(UserInputService.InputEnded:Connect(function(input) if pressing and isPress(input) then pressing = false end end))
	openButton.MouseButton1Click:Connect(function() if moved then moved = false; return end; playClick(1.1); setMenuVisible(not menuVisible) end)
end

local dragVelX = 0
do
	local dragging, dragStart, startPos, lastDragX = false, nil, nil, 0
	topBar.InputBegan:Connect(function(input)
		if isPress(input) and not hoveringTopBtn then
			dragging = true; dragStart = input.Position; lastDragX = input.Position.X; startPos = holder.Position
		end
	end)
	trackConn(UserInputService.InputChanged:Connect(function(input)
		if dragging and isMove(input) then
			local d = input.Position - dragStart
			dragVelX = input.Position.X - lastDragX; lastDragX = input.Position.X
			holder.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
		end
	end))
	trackConn(UserInputService.InputEnded:Connect(function(input) if isPress(input) then dragging = false end end))
end

trackConn(UserInputService.InputBegan:Connect(function(input, gp)
	if gp or bindingKey or state.allHidden then return end
	if input.KeyCode == CONFIG.ToggleKey then playClick(1.08); setMenuVisible(not menuVisible) end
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
				glow = 0.5 + 0.5 * math.sin(clock * 2.2 + b.Phase); col = PALETTE.Gold
			elseif CONFIG.GarlandMode == "Rainbow" then
				glow = 0.75 + 0.25 * math.sin(clock * 3 + b.Phase); col = Color3.fromHSV(((clock * 0.18 + b.Index * 0.12) % 1), 0.75, 1)
			else
				glow = 0.5 + 0.5 * math.sin(clock * 2.8 + b.Phase)
			end
			b.Bulb.BackgroundColor3 = col; b.Halo.BackgroundColor3 = col; b.Outer.BackgroundColor3 = col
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
			if f.Y > 1.05 then f.Y = -0.05; f.X = math.random() end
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
notify("Klyrix Snow " .. CONFIG.Version, "Скрипт обновлён. Жми ❄ или G.", 3)
]====]

local fn, err = loadstring(__SNOWHUB_BODY)
if fn then
	fn(__SNOWHUB_BODY, false)
else
	warn("[KLYRIX SNOW] Ошибка компиляции:", err)
	pcall(function()
		game:GetService("StarterGui"):SetCore("SendNotification", {
			Title = "KLYRIX SNOW Ошибка",
			Text = tostring(err),
			Duration = 8,
		})
	end)
end
