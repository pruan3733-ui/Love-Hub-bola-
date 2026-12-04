-- LOVE HUB • PC + Celular • Bola Assist (age só no mergulho)
-- PC: SHIFT DIREITO abre/fecha, J liga o assist. Celular: botões flutuantes LOVE (abre/fecha) e BOLA (liga/desliga).

if not game:IsLoaded() then game.Loaded:Wait() end

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Player = Players.LocalPlayer
if not Player then return end

-- Acesso: somente o dono e contas que sejam amigas dele.
-- A consulta usa o UserId permanente resolvido pelo username do dono.
local OWNER_USERNAME = "Pablox0172"
local OWNER_USER_ID = nil
pcall(function()
    OWNER_USER_ID = Players:GetUserIdFromNameAsync(OWNER_USERNAME)
end)
local Authorized = (Player.Name:lower() == OWNER_USERNAME:lower())
if not Authorized and OWNER_USER_ID then
    local Ok, IsFriend = pcall(function()
        return Player:IsFriendsWith(OWNER_USER_ID)
    end)
    Authorized = Ok and IsFriend == true
end
if not Authorized then return end

local PlayerGui = Player:WaitForChild("PlayerGui", 10)
if not PlayerGui then return end

local Env = (typeof(getgenv) == "function" and getgenv()) or _G
if typeof(Env.LOVE_HUB_CLEANUP) == "function" then
	pcall(Env.LOVE_HUB_CLEANUP)
end

-- ===== Cores (AMOLED + grafite) =====
local BLACK = Color3.fromRGB(0, 0, 0)
local CARD = Color3.fromRGB(10, 10, 11)
local ROW = Color3.fromRGB(18, 18, 20)
local GRAPHITE = Color3.fromRGB(42, 42, 46)
local GRAPHITE_L = Color3.fromRGB(190, 190, 198)
local TEXT = Color3.fromRGB(235, 235, 240)
local MUTED = Color3.fromRGB(150, 150, 160)
local GREEN = Color3.fromRGB(34, 214, 100)
local YELLOW = Color3.fromRGB(240, 200, 90)

-- Plataforma: celular = sem teclado, só toque
local IsMobile = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
local ROWH = IsMobile and 38 or 30 -- altura dos botões/linhas
local TOGH = IsMobile and 42 or 32 -- altura dos interruptores

local Alive = true
local Connections = {}
local function Track(c) table.insert(Connections, c) return c end

local State = {Ball = false}

local function New(Class, Props)
	local O = Instance.new(Class)
	for K, V in pairs(Props) do
		if K ~= "Parent" then O[K] = V end
	end
	if Props.Parent then O.Parent = Props.Parent end
	return O
end

local function Round(P, R) return New("UICorner", {Parent = P, CornerRadius = UDim.new(0, R)}) end

-- ===== GUI =====
local Gui = New("ScreenGui", {
	Name = "LOVE_HUB", ResetOnSpawn = false, IgnoreGuiInset = true,
	DisplayOrder = 100, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
})
do
	local Ok = false
	if typeof(gethui) == "function" then
		Ok = pcall(function() Gui.Parent = gethui() end)
	end
	if not Ok or not Gui.Parent then Gui.Parent = PlayerGui end
end

local function Cleanup()
	Alive = false
	State.Ball = false
	pcall(function() RunService:UnbindFromRenderStep("LOVE_HUB_CAM") end)
	Env.LOVE_HUB_DIVE_CB = nil
	for _, C in ipairs(Connections) do pcall(function() C:Disconnect() end) end
	table.clear(Connections)
	pcall(function() Gui:Destroy() end)
	if Env.LOVE_HUB_CLEANUP == Cleanup then Env.LOVE_HUB_CLEANUP = nil end
end
Env.LOVE_HUB_CLEANUP = Cleanup

local Main = New("Frame", {
	Name = "Main", Parent = Gui, AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(495, 385),
	BackgroundColor3 = BLACK, BorderSizePixel = 0, ClipsDescendants = true, Visible = true,
})
Round(Main, 18)
do
	local function Fit()
		local Cam = workspace.CurrentCamera
		local V = Cam and Cam.ViewportSize or Vector2.new(800, 600)
		if IsMobile then
			Main.Size = UDim2.fromOffset(math.max(240, math.min(440, V.X - 90)), math.max(200, math.min(330, V.Y - 30)))
		else
			Main.Size = UDim2.fromOffset(math.max(260, math.min(495, V.X - 24)), math.max(260, math.min(385, V.Y - 48)))
		end
	end
	Fit()
	if workspace.CurrentCamera then
		Track(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(Fit))
	end
end

-- Cabeçalho
local Header = New("Frame", {
	Parent = Main, Size = UDim2.new(1, 0, 0, 58), BackgroundTransparency = 1, Active = true,
})
do
	New("TextLabel", {
		Parent = Header, Position = UDim2.fromOffset(16, 8), Size = UDim2.new(1, -32, 0, 26),
		BackgroundTransparency = 1, Text = "LOVE HUB", Font = Enum.Font.GothamBlack, TextSize = 20,
		TextColor3 = Color3.new(1, 1, 1), TextXAlignment = Enum.TextXAlignment.Left,
	})
	New("TextLabel", {
		Parent = Header, Position = UDim2.fromOffset(16, 34), Size = UDim2.new(1, -32, 0, 16),
		BackgroundTransparency = 1, Text = IsMobile and "Bola Assist (mergulho)   |   botão LOVE abre/fecha" or "Bola Assist (mergulho)   |   SHIFT DIREITO abre/fecha",
		Font = Enum.Font.Gotham, TextSize = 10, TextColor3 = MUTED,
		TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
	})
end

-- Arrastar pelo cabeçalho
do
	local Dragging, Start, Origin = false, nil, nil
	Track(Header.InputBegan:Connect(function(I)
		if I.UserInputType == Enum.UserInputType.MouseButton1 or I.UserInputType == Enum.UserInputType.Touch then
			Dragging, Start, Origin = true, I.Position, Main.Position
		end
	end))
	Track(UserInputService.InputChanged:Connect(function(I)
		if Dragging and (I.UserInputType == Enum.UserInputType.MouseMovement or I.UserInputType == Enum.UserInputType.Touch) then
			local D = I.Position - Start
			Main.Position = UDim2.new(Origin.X.Scale, Origin.X.Offset + D.X, Origin.Y.Scale, Origin.Y.Offset + D.Y)
		end
	end))
	Track(UserInputService.InputEnded:Connect(function(I)
		if I.UserInputType == Enum.UserInputType.MouseButton1 or I.UserInputType == Enum.UserInputType.Touch then Dragging = false end
	end))
end

local Content = New("Frame", {
	Parent = Main, Position = UDim2.new(0, 10, 0, 62), Size = UDim2.new(1, -20, 1, -72),
	BackgroundTransparency = 1, ClipsDescendants = true,
})
local Sidebar = New("Frame", {
	Parent = Content, Size = UDim2.new(0, 120, 1, 0), BackgroundColor3 = CARD, BorderSizePixel = 0,
})
Round(Sidebar, 9)
New("UIPadding", {Parent = Sidebar, PaddingTop = UDim.new(0, 8), PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6)})
New("UIListLayout", {Parent = Sidebar, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder})
local PagesHolder = New("Frame", {
	Parent = Content, Position = UDim2.new(0, 128, 0, 0), Size = UDim2.new(1, -128, 1, 0),
	BackgroundTransparency = 1, ClipsDescendants = true,
})

if IsMobile then
	Sidebar.Visible = false
	PagesHolder.Position = UDim2.new(0, 0, 0, 0)
	PagesHolder.Size = UDim2.new(1, 0, 1, 0)
end

local Pages, Tabs = {}, {}
local function CreatePage(Name)
	local P = New("ScrollingFrame", {
		Name = Name, Parent = PagesHolder, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
		BorderSizePixel = 0, ScrollBarThickness = 6, ScrollBarImageColor3 = GRAPHITE_L,
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Visible = false,
		ScrollingDirection = Enum.ScrollingDirection.Y,
	})
	New("UIPadding", {Parent = P, PaddingTop = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 8), PaddingBottom = UDim.new(0, 12)})
	New("UIListLayout", {Parent = P, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder})
	Pages[Name] = P
	return P
end

local function SelectPage(Name)
	for N, P in pairs(Pages) do P.Visible = (N == Name) end
	for N, T in pairs(Tabs) do
		T.BackgroundColor3 = (N == Name) and GRAPHITE or ROW
		T.TextColor3 = (N == Name) and Color3.new(1, 1, 1) or GRAPHITE_L
	end
end

local function CreateTab(Name, Text, Order)
	local T = New("TextButton", {
		Parent = Sidebar, LayoutOrder = Order, Size = UDim2.new(1, 0, 0, 40), BackgroundColor3 = ROW,
		BorderSizePixel = 0, AutoButtonColor = false, Text = Text, Font = Enum.Font.GothamMedium,
		TextSize = 10, TextWrapped = true, TextColor3 = GRAPHITE_L,
	})
	Round(T, 12)
	T.Activated:Connect(function() SelectPage(Name) end)
	Tabs[Name] = T
end

-- ===== Componentes =====
local function Card(Page, TitleText, Desc, Order)
	local F = New("Frame", {
		Parent = Page, LayoutOrder = Order or 1, Size = UDim2.new(1, -4, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = CARD, BorderSizePixel = 0,
	})
	Round(F, 10)
	New("UIStroke", {Parent = F, Color = Color3.fromRGB(34, 35, 38)})
	New("UIPadding", {Parent = F, PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8), PaddingLeft = UDim.new(0, 9), PaddingRight = UDim.new(0, 9)})
	New("UIListLayout", {Parent = F, Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder})
	New("TextLabel", {
		Parent = F, LayoutOrder = 1, Size = UDim2.new(1, 0, 0, 18), BackgroundTransparency = 1,
		Text = TitleText, Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = TEXT,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	local D
	if Desc and Desc ~= "" then
		D = New("TextLabel", {
			Parent = F, LayoutOrder = 2, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1, Text = Desc, Font = Enum.Font.Gotham, TextSize = 11, TextWrapped = true,
			TextColor3 = MUTED, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
		})
	end
	return F, D
end

local function Toggle(Parent, Text, Order, Callback)
	local B = New("TextButton", {
		Parent = Parent, LayoutOrder = Order, Size = UDim2.new(1, 0, 0, TOGH), BackgroundColor3 = ROW,
		BorderSizePixel = 0, AutoButtonColor = false, Text = "",
	})
	Round(B, 8)
	New("TextLabel", {
		Parent = B, Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -62, 1, 0), BackgroundTransparency = 1,
		Text = Text, Font = Enum.Font.GothamBold, TextSize = 11, TextColor3 = TEXT,
		TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true,
	})
	local Rail = New("Frame", {
		Parent = B, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0),
		Size = UDim2.fromOffset(36, 18), BackgroundColor3 = Color3.fromRGB(62, 62, 70), BorderSizePixel = 0,
	})
	Round(Rail, 9)
	local Dot = New("Frame", {
		Parent = Rail, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 2, 0.5, 0),
		Size = UDim2.fromOffset(14, 14), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0,
	})
	Round(Dot, 7)
	local On = false
	local Obj = {}
	function Obj.Set(V, Silent)
		On = V and true or false
		TweenService:Create(Rail, TweenInfo.new(0.15), {BackgroundColor3 = On and GREEN or Color3.fromRGB(62, 62, 70)}):Play()
		TweenService:Create(Dot, TweenInfo.new(0.15), {Position = On and UDim2.new(1, -16, 0.5, 0) or UDim2.new(0, 2, 0.5, 0)}):Play()
		if not Silent then Callback(On) end
	end
	function Obj.Get() return On end
	B.Activated:Connect(function() Obj.Set(not On) end)
	return Obj
end

local function Btn(Parent, Text, Order)
	local B = New("TextButton", {
		Parent = Parent, LayoutOrder = Order, Size = UDim2.new(1, 0, 0, ROWH), BackgroundColor3 = ROW,
		BorderSizePixel = 0, AutoButtonColor = false, Text = Text, Font = Enum.Font.GothamBold,
		TextSize = 11, TextColor3 = TEXT, TextWrapped = true,
	})
	Round(B, 8)
	return B
end

local function Caption(Parent, Text, Order)
	return New("TextLabel", {
		Parent = Parent, LayoutOrder = Order, Size = UDim2.new(1, 0, 0, 16), BackgroundTransparency = 1,
		Text = Text, Font = Enum.Font.GothamBold, TextSize = 10, TextColor3 = MUTED,
		TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true,
	})
end

-- ===== Páginas =====
CreatePage("Ball")
CreateTab("Ball", "BOLA ASSIST", 1)
CreatePage("Diagnostic")
CreateTab("Diagnostic", "DIAGNÓSTICO AIM", 2)

-- ============ BOLA ASSIST (só no mergulho) ============
do
	local Page = Pages.Ball
	local BallName = "gachaball" -- workspace.Effects.gachaball
	local MaxDist = 400
	local Predict = true
	local SMOOTH = {{"RÁPIDA", 20}, {"MÉDIA", 12}, {"SUAVE", 6}} -- giro da câmera
	local SmoothIndex = 2
	local FORCE = {{"FRACA", 6}, {"MÉDIA", 14}, {"FORTE", 30}} -- rad/s: quão rápido o personagem curva para a bola
	local ForceIndex = 2
	local AssistKey = Enum.KeyCode.J
	local DiveKey = Enum.KeyCode.E
	local ChoosingKey = nil -- "assist" | "dive" | nil
	local KEY_WINDOW = 1.0 -- tempo (s) entre apertar o mergulho e o jogo criar o impulso (considera o ping)

	local UpdateFloat
	local Top, TopDesc = Card(Page, "ATIVAR",
		"Só age quando você MERGULHA (tecla E): a câmera e o personagem passam a seguir para onde a bola vai estar. Fora do mergulho não mexe em nada. Também liga/desliga pela tecla escolhida.", 1)
	local BallTog = Toggle(Top, "BOLA ASSIST", 3, function(On)
		State.Ball = On
		if UpdateFloat then UpdateFloat() end
	end)
	if IsMobile then
		TopDesc.Text = "Só age quando você MERGULHA: a câmera e o personagem passam a seguir para onde a bola vai estar. Fora do mergulho não mexe em nada. Use o botão BOLA na tela para ligar/desligar rápido."
	end

	local InfoC, Info = Card(Page, "ESTADO", "● Desligado", 2)
	Info.Font = Enum.Font.GothamBold
	local Diag = New("TextLabel", {
		Parent = InfoC, LayoutOrder = 3, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1, Text = "Último impulso visto: nenhum impulso visto ainda", Font = Enum.Font.Gotham,
		TextSize = 10, TextWrapped = true, TextColor3 = MUTED, TextXAlignment = Enum.TextXAlignment.Left,
	})

	local OptC = Card(Page, "AJUSTES",
		"FORÇA DO MERGULHO = rapidez com que o personagem curva para a bola. SUAVIDADE = giro da câmera. PREVER = mira onde a bola vai estar, não onde ela está.", 3)

	local PredTog = Toggle(OptC, "PREVER MOVIMENTO DA BOLA", 3, function(On) Predict = On end)
	PredTog.Set(true, true)

	Caption(OptC, "FORÇA DO MERGULHO", 4)
	local FRow = New("Frame", {Parent = OptC, LayoutOrder = 5, Size = UDim2.new(1, 0, 0, ROWH), BackgroundTransparency = 1})
	New("UIListLayout", {Parent = FRow, FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder})
	local FBtns = {}
	for I, Item in ipairs(FORCE) do
		local B = Btn(FRow, Item[1], I)
		B.Size = UDim2.new(1 / 3, -5, 1, 0)
		B.BackgroundColor3 = (I == ForceIndex) and GRAPHITE or ROW
		FBtns[I] = B
		B.Activated:Connect(function()
			ForceIndex = I
			for N, O in pairs(FBtns) do O.BackgroundColor3 = (N == ForceIndex) and GRAPHITE or ROW end
		end)
	end

	Caption(OptC, "SUAVIDADE DA CÂMERA", 6)
	local SmRow = New("Frame", {Parent = OptC, LayoutOrder = 7, Size = UDim2.new(1, 0, 0, ROWH), BackgroundTransparency = 1})
	New("UIListLayout", {Parent = SmRow, FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder})
	local SmBtns = {}
	for I, Item in ipairs(SMOOTH) do
		local B = Btn(SmRow, Item[1], I)
		B.Size = UDim2.new(1 / 3, -5, 1, 0)
		B.BackgroundColor3 = (I == SmoothIndex) and GRAPHITE or ROW
		SmBtns[I] = B
		B.Activated:Connect(function()
			SmoothIndex = I
			for N, O in pairs(SmBtns) do O.BackgroundColor3 = (N == SmoothIndex) and GRAPHITE or ROW end
		end)
	end

	Caption(OptC, "ALCANCE", 8)
	local RangeRow = New("Frame", {Parent = OptC, LayoutOrder = 9, Size = UDim2.new(1, 0, 0, ROWH), BackgroundTransparency = 1})
	New("UIListLayout", {Parent = RangeRow, FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder})
	local RangeBtns = {}
	for I, R in ipairs({100, 200, 400, 800}) do
		local B = Btn(RangeRow, tostring(R), I)
		B.Size = UDim2.new(0.25, -5, 1, 0)
		B.BackgroundColor3 = (R == MaxDist) and GRAPHITE or ROW
		RangeBtns[R] = B
		B.Activated:Connect(function()
			MaxDist = R
			for V, Item in pairs(RangeBtns) do Item.BackgroundColor3 = (V == MaxDist) and GRAPHITE or ROW end
		end)
	end

	Caption(OptC, "MARCADOR DE QUEDA (opcional: caminho)", 12)
	local MarkBox = New("TextBox", {
		Parent = OptC, LayoutOrder = 13, Size = UDim2.new(1, 0, 0, ROWH), BackgroundColor3 = ROW, BorderSizePixel = 0,
		PlaceholderText = "workspace.Effects.nome  (vazio = automático)", PlaceholderColor3 = Color3.fromRGB(120, 120, 130),
		Text = "", TextColor3 = TEXT, Font = Enum.Font.Gotham, TextSize = 11, ClearTextOnFocus = false,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	Round(MarkBox, 8)
	New("UIPadding", {Parent = MarkBox, PaddingLeft = UDim.new(0, 10)})
	local ScanBtn = Btn(OptC, "LISTAR O QUE TEM EM workspace.Effects", 14)
	local AssistKeyBtn = Btn(OptC, "TECLA ASSIST • " .. AssistKey.Name .. " (CLIQUE PARA ALTERAR)", 10)
	local DiveKeyBtn = Btn(OptC, "TECLA MERGULHO • " .. DiveKey.Name .. " (CLIQUE PARA ALTERAR)", 11)
	if IsMobile then
		AssistKeyBtn.Visible = false
		DiveKeyBtn.Visible = false
	end
	AssistKeyBtn.Activated:Connect(function()
		ChoosingKey = "assist"
		AssistKeyBtn.Text = "PRESSIONE UMA TECLA..."
	end)
	DiveKeyBtn.Activated:Connect(function()
		ChoosingKey = "dive"
		DiveKeyBtn.Text = "PRESSIONE UMA TECLA..."
	end)

	local LastDiveKey = -math.huge
	-- no celular não há tecla: a janela fica sempre aberta (o hook do divemovement é o método principal)
	local function InWindow(Now) return IsMobile or (Now - LastDiveKey <= KEY_WINDOW) end
	local ScanAt = 0
	-- Abrir/fechar com RightShift + tecla do Assist; registra o aperto da tecla de mergulho
	Track(UserInputService.InputBegan:Connect(function(Input, Processed)
		if Input.UserInputType ~= Enum.UserInputType.Keyboard then return end
		if ChoosingKey then
			local Which = ChoosingKey
			ChoosingKey = nil
			if Input.KeyCode ~= Enum.KeyCode.Unknown and Input.KeyCode ~= Enum.KeyCode.Escape and Input.KeyCode ~= Enum.KeyCode.RightShift then
				if Which == "assist" then AssistKey = Input.KeyCode else DiveKey = Input.KeyCode end
			end
			AssistKeyBtn.Text = "TECLA ASSIST • " .. AssistKey.Name .. " (CLIQUE PARA ALTERAR)"
			DiveKeyBtn.Text = "TECLA MERGULHO • " .. DiveKey.Name .. " (CLIQUE PARA ALTERAR)"
			return
		end
		if UserInputService:GetFocusedTextBox() then return end
		if Input.KeyCode == Enum.KeyCode.RightShift then
			Main.Visible = not Main.Visible
			return
		end
		if Input.KeyCode == DiveKey then LastDiveKey = os.clock() end
		if not Processed and Input.KeyCode == AssistKey then
			BallTog.Set(not BallTog.Get())
		end
	end))

	-- ---- Bola (workspace.Effects.gachaball; a do headsup/viewportframe é só cópia do HUD) ----
	local function GetBallPart()
		local Fx = workspace:FindFirstChild("Effects")
		if not Fx then return nil end
		local B = Fx:FindFirstChild(BallName)
		if not B then
			for _, C in ipairs(Fx:GetChildren()) do
				if C.Name:lower() == BallName:lower() then B = C break end
			end
		end
		if not B then return nil end
		if B:IsA("BasePart") then return B, B.Position end
		if B:IsA("Model") then
			local Ok, CF = pcall(function() return (B:GetBoundingBox()) end)
			return B.PrimaryPart or B:FindFirstChildWhichIsA("BasePart", true), (Ok and CF and CF.Position) or B:GetPivot().Position
		end
		local P = B:FindFirstChildWhichIsA("BasePart", true)
		return P, P and P.Position or nil
	end

	-- velocidade estimada da bola (usa a da física; se for ~0, calcula pela posição entre frames)
	local LastBallPos, BallVel = nil, Vector3.zero
	local function SampleBall(Dt)
		local Part, Pos = GetBallPart()
		if not Pos then LastBallPos, BallVel = nil, Vector3.zero return nil end
		local V = Part and Part.AssemblyLinearVelocity or Vector3.zero
		if V.Magnitude < 1 and LastBallPos and Dt > 0 then
			V = (Pos - LastBallPos) / Dt
		end
		if V.Magnitude > 400 then V = Vector3.zero end -- teleporte
		BallVel = BallVel:Lerp(V, 0.5)
		LastBallPos = Pos
		return Pos
	end

	local function Intercept(MyPos, BallPos, Speed)
		if not Predict then return BallPos end
		local P = BallPos
		for _ = 1, 3 do
			local D = Vector3.new(P.X - MyPos.X, 0, P.Z - MyPos.Z).Magnitude
			local T = math.clamp(D / math.max(Speed, 20), 0, 1)
			P = BallPos + BallVel * T
		end
		return P
	end

	local SeenText = "nenhum impulso visto ainda"
	local ModeText = "-"

	-- ---- Marcador de queda do jogo (o "ESP" que mostra onde a bola vai cair) ----
	local MarkerPath = "" -- opcional: caminho do marcador, ex.: workspace.Effects.landing
	local MarkerName = "nenhum (usando a bola)"
	local MarkerCache, MarkerAt = nil, 0
	local MarkerNames, SceneText = {}, "GachaScene: não lida"
	pcall(function()
		local Sc = game:GetService("ReplicatedStorage").shared.GachaScene:GetChildren()[2]
		local Parts = {}
		for _, N in ipairs({12, 5}) do
			local I = Sc and Sc:GetChildren()[N]
			if I then
				MarkerNames[I.Name:lower()] = true
				table.insert(Parts, "[" .. N .. "]=" .. I.Name .. " (" .. I.ClassName .. ")")
			end
		end
		SceneText = "GachaScene: " .. (#Parts > 0 and table.concat(Parts, ", ") or "itens 12 e 5 não existem")
	end)
	local MARK_WORDS = {"land", "mark", "target", "indicator", "predict", "spot", "drop", "impact", "shadow", "esp", "aim", "ring"}

	local function ResolvePath(Path)
		Path = Path:gsub("^%s+", ""):gsub("%s+$", "")
		if Path == "" then return nil end
		local Parts = string.split(Path, ".")
		local Cur
		local First = Parts[1]:lower()
		local I = 1
		if First == "workspace" then Cur = workspace I = 2
		elseif First == "game" then Cur = game I = 2
		else Cur = workspace end
		for N = I, #Parts do
			if not Cur then return nil end
			Cur = Cur:FindFirstChild(Parts[N])
		end
		return Cur
	end

	local function InstPos(I)
		if not I then return nil end
		if I:IsA("BasePart") then return I.Position end
		if I:IsA("Attachment") then return I.WorldPosition end
		if I:IsA("Model") then
			local Ok, CF = pcall(function() return (I:GetBoundingBox()) end)
			if Ok and CF then return CF.Position end
		end
		if I:IsA("BillboardGui") or I:IsA("Highlight") then
			local A = I.Adornee or I.Parent
			if A and A ~= I then return InstPos(A) end
		end
		local P = I:FindFirstChildWhichIsA("BasePart", true)
		return P and P.Position or nil
	end

	local function FindMarker()
		local Now = os.clock()
		if MarkerCache and MarkerCache.Parent and Now - MarkerAt < 0.5 then
			return MarkerCache
		end
		MarkerAt = Now
		MarkerCache = nil
		local Found = ResolvePath(MarkerPath)
		if not Found and MarkerPath == "" then
			local Fx = workspace:FindFirstChild("Effects")
			if Fx then
				-- 1º: clones dos itens da GachaScene (pelo nome)
				for _, D in ipairs(Fx:GetDescendants()) do
					if D.Name:lower() ~= BallName:lower() and MarkerNames[D.Name:lower()]
						and (D:IsA("BasePart") or D:IsA("Attachment") or D:IsA("Model")) then
						Found = D break
					end
				end
			end
			if not Found and Fx then
				for _, D in ipairs(Fx:GetDescendants()) do
					if D.Name:lower() ~= BallName:lower() and (D:IsA("BasePart") or D:IsA("Attachment") or D:IsA("Model")) then
						local N = D.Name:lower()
						for _, W in ipairs(MARK_WORDS) do
							if string.find(N, W, 1, true) then Found = D break end
						end
						if Found then break end
					end
				end
			end
		end
		MarkerCache = Found
		MarkerName = Found and (Found.Name .. " (" .. Found.ClassName .. ")") or "nenhum (usando a bola)"
		return Found
	end

	-- alvo do mergulho: marcador de queda do jogo, se existir; senão a bola (com previsão)
	local function GetTarget(MyPos, BallPos, Speed)
		local M = FindMarker()
		local P = M and InstPos(M)
		if P then return P end
		return Intercept(MyPos, BallPos, Speed)
	end

	Track(MarkBox:GetPropertyChangedSignal("Text"):Connect(function()
		MarkerPath = MarkBox.Text
		MarkerCache, MarkerAt = nil, 0
	end))
	Track(ScanBtn.Activated:Connect(function()
		local Fx = workspace:FindFirstChild("Effects")
		if not Fx then SeenText = "workspace.Effects não existe" return end
		local Names = {}
		for _, C in ipairs(Fx:GetChildren()) do
			table.insert(Names, C.Name .. " (" .. C.ClassName .. ")")
			if #Names >= 14 then break end
		end
		SeenText = "Effects: " .. (#Names > 0 and table.concat(Names, ", ") or "vazio")
	end))

	-- ---- Mergulho ----
	-- O jogo usa um "rig" próprio: o corpo que mergulha pode não ser o Player.Character.
	-- Por isso o hub acha o corpo pela câmera e aceita o impulso criado em qualquer lugar do workspace
	-- logo depois de apertar a tecla, desde que seja do SEU corpo.
	local Dive = nil -- {Mover = Instance|nil, Root = BasePart, Speed = number, Until = number|nil}
	local NoDiveUntil = 0

	local function GetBodyRoot()
		local Cam = workspace.CurrentCamera
		local Sub = Cam and Cam.CameraSubject
		local M
		if Sub then
			if Sub:IsA("Humanoid") then M = Sub.Parent
			elseif Sub:IsA("BasePart") then return Sub end
		end
		M = M or Player.Character
		if not M then return nil end
		return M:FindFirstChild("HumanoidRootPart") or M.PrimaryPart
	end

	local function IsMine(P)
		if not P or not P:IsA("BasePart") then return false end
		local Ch = Player.Character
		if Ch and P:IsDescendantOf(Ch) then return true end
		local Root = GetBodyRoot()
		if not Root then return false end
		if P == Root or (Root.Parent and Root.Parent ~= workspace and P:IsDescendantOf(Root.Parent)) then return true end
		return (P.Position - Root.Position).Magnitude < 12
	end

	local function MoverInfo(I)
		-- devolve a velocidade-base do mover (xz) ou nil se não for um mover de mergulho
		if I:IsA("BodyVelocity") then
			local F = I.MaxForce
			if F.Y == 0 and F.X >= 10000 and F.Z >= 10000 then return I.Velocity end
		elseif I:IsA("LinearVelocity") then
			if I.RelativeTo == Enum.ActuatorRelativeTo.World then return I.VectorVelocity end
		end
		return nil
	end

	local function OnAdded(I)
		if not Alive or not State.Ball then return end
		if not InWindow(os.clock()) then return end
		if not (I:IsA("BodyVelocity") or I:IsA("LinearVelocity") or I:IsA("VectorForce")
			or I:IsA("AlignPosition") or I:IsA("BodyPosition") or I:IsA("BodyForce")) then return end
		local Mine = IsMine(I.Parent)
		local Full = I.ClassName .. " em " .. (I.Parent and I.Parent.Name or "?") .. (Mine and "" or " (não é seu)")
		SeenText = Full
		if not Mine or not (I:IsA("BodyVelocity") or I:IsA("LinearVelocity")) then return end
		if MoverInfo(I) == nil and not I:IsA("BodyVelocity") then return end
		Dive = {Mover = I, Root = I.Parent, Speed = 60}
		ModeText = "impulso do jogo (" .. I.ClassName .. ")"
		I.Destroying:Connect(function()
			if Dive and Dive.Mover == I then Dive = nil end
		end)
	end
	Track(workspace.DescendantAdded:Connect(OnAdded))

	-- ---- Hook no divemovement do jogo: pega o impulso exato do mergulho, sem depender da tecla ----
	local HookText = "hook: não tentado"
	Env.LOVE_HUB_DIVE_CB = function(P)
		if not Alive or not State.Ball then return end
		local Rig = type(P) == "table" and P.rig
		local Root = Rig and Rig.PrimaryPart
		if not Root or not IsMine(Root) then return end
		local Found
		for _, I in ipairs(Root:GetChildren()) do
			if I:IsA("BodyVelocity") and MoverInfo(I) ~= nil then Found = I end
		end
		if not Found then return end
		local Mover = Found
		Dive = {Mover = Mover, Root = Root, Speed = (type(P.speed) == "number" and P.speed) or 60}
		ModeText = "hook divemovement (BodyVelocity)"
		Mover.Destroying:Connect(function()
			if Dive and Dive.Mover == Mover then Dive = nil end
		end)
	end
	do
		local Ok, Err = pcall(function()
			local Fn = require(game:GetService("ReplicatedStorage").shared.cast.divemovement)
			if typeof(Fn) ~= "function" then error("divemovement não retorna função") end
			if typeof(hookfunction) ~= "function" then error("executor sem hookfunction") end
			if not Env.LOVE_HUB_DIVE_HOOKED then
				Env.LOVE_HUB_DIVE_HOOKED = true
				local Old
				Old = hookfunction(Fn, function(P, ...)
					local R = table.pack(Old(P, ...))
					local CB = Env.LOVE_HUB_DIVE_CB
					if CB then pcall(CB, P) end
					return table.unpack(R, 1, R.n)
				end)
			end
		end)
		HookText = Ok and "hook: ativo" or ("hook: falhou (" .. tostring(Err) .. ")")
	end

	local MaxY = math.sin(math.rad(55))
	local CosP = math.sqrt(1 - MaxY * MaxY)
	local Status = "idle"
	local MAX_ANGLE = math.rad(70)

	local function Turn(Vec, Delta)
		local H = Vector3.new(Vec.X, 0, Vec.Z)
		local M = H.Magnitude
		if M < 0.5 then return Vec end
		local A = math.atan2(H.X, H.Z) + Delta
		return Vector3.new(math.sin(A) * M, Vec.Y, math.cos(A) * M)
	end

	local function DiveAlive()
		if not Dive then return false end
		if Dive.Until and os.clock() > Dive.Until then return false end
		if Dive.Mover and not Dive.Mover.Parent then return false end
		return Dive.Root ~= nil and Dive.Root.Parent ~= nil
	end

	-- Stepped: roda antes da física, depois de qualquer script do jogo que atualize o impulso
	Track(RunService.Stepped:Connect(function(_, Dt)
		if not Alive then return end
		local BallPos = SampleBall(Dt)
		if not State.Ball then Dive = nil Status = "off" return end
		local Now = os.clock()

		-- varredura: procura o impulso de mergulho já existente no corpo (o jogo pode criá-lo antes do hub ver a tecla)
		if not Dive and InWindow(Now) and Now - ScanAt > 0.15 and (not IsMobile or HookText ~= "hook: ativo") then
			ScanAt = Now
			local R = GetBodyRoot()
			if R then
				local Holder = (R.Parent and R.Parent ~= workspace) and R.Parent or R
				for _, I in ipairs(Holder:GetDescendants()) do
					if (I:IsA("BodyVelocity") or I:IsA("LinearVelocity")) and MoverInfo(I) ~= nil then
						local Mover = I
						Dive = {Mover = Mover, Root = (Mover.Parent and Mover.Parent:IsA("BasePart")) and Mover.Parent or R, Speed = 60}
						ModeText = "impulso do jogo (" .. Mover.ClassName .. " em " .. (Mover.Parent and Mover.Parent.Name or "?") .. ")"
						Mover.Destroying:Connect(function()
							if Dive and Dive.Mover == Mover then Dive = nil end
						end)
						break
					end
				end
			end
		end

		-- plano B: sem impulso detectado, mas a velocidade subiu logo depois da tecla = mergulho
		if not Dive and InWindow(Now) and (not IsMobile or HookText ~= "hook: ativo") then
			local R = GetBodyRoot()
			if R and Vector3.new(R.AssemblyLinearVelocity.X, 0, R.AssemblyLinearVelocity.Z).Magnitude >= 40 then
				Dive = {Root = R, Speed = 60, Until = Now + 0.6}
				ModeText = "plano B (sem impulso, usei a velocidade do corpo)"
			end
		end

		if not DiveAlive() then
			Dive = nil
			Status = (not IsMobile and Now - LastDiveKey > KEY_WINDOW and Now - LastDiveKey < KEY_WINDOW + 1.5) and "nodive" or "idle"
			return
		end
		if not BallPos then Status = "noball" return end

		local Root = Dive.Root
		local M = Dive.Mover
		local V
		if M then
			V = M:IsA("BodyVelocity") and M.Velocity or M.VectorVelocity
		else
			V = Root.AssemblyLinearVelocity
		end
		local Mag = Vector3.new(V.X, 0, V.Z).Magnitude
		if Mag > 1 then
			Dive.Speed = Mag
			if not Dive.Dir0 then Dive.Dir0 = math.atan2(V.X, V.Z) end
		end
		local Target = GetTarget(Root.Position, BallPos, Dive.Speed)
		local Off = Vector3.new(Target.X - Root.Position.X, 0, Target.Z - Root.Position.Z)
		if Off.Magnitude < 2 or Off.Magnitude > MaxDist then Status = "far" return end
		Status = "diving"
		-- curva a velocidade do mergulho para o alvo
		local Wanted = math.atan2(Off.X, Off.Z)
		if Dive.Dir0 then -- nunca desvia mais que MAX_ANGLE da direção original do mergulho
			local D0 = math.clamp((Wanted - Dive.Dir0 + math.pi) % (2 * math.pi) - math.pi, -MAX_ANGLE, MAX_ANGLE)
			Wanted = Dive.Dir0 + D0
		end
		local Cur = Mag > 1 and math.atan2(V.X, V.Z) or Wanted
		local Diff = (Wanted - Cur + math.pi) % (2 * math.pi) - math.pi
		local MaxTurn = FORCE[ForceIndex][2] * math.min(Dt, 0.05)
		local Tn = math.clamp(Diff, -MaxTurn, MaxTurn)
		local Base = Mag > 1 and V or (Off.Unit * Dive.Speed)
		local NewV = Turn(Base, Tn)
		if M then
			if M:IsA("BodyVelocity") then M.Velocity = NewV else M.VectorVelocity = NewV end
		end
		Root.AssemblyLinearVelocity = Vector3.new(NewV.X, Root.AssemblyLinearVelocity.Y, NewV.Z)
	end))

	-- Câmera: só durante o mergulho; roda logo depois do script de câmera padrão
	RunService:BindToRenderStep("LOVE_HUB_CAM", Enum.RenderPriority.Camera.Value + 1, function(Dt)
		if not Alive or not State.Ball or not DiveAlive() then return end
		pcall(function()
			local Cam = workspace.CurrentCamera
			if not Cam or not LastBallPos then return end
			local Target = GetTarget(Dive.Root.Position, LastBallPos, Dive.Speed)
			local CP = Cam.CFrame.Position
			local Off = Target - CP
			if Off.Magnitude < 3 then return end
			local Dir = Off.Unit
			if math.abs(Dir.Y) > MaxY then
				local H = Vector3.new(Dir.X, 0, Dir.Z)
				if H.Magnitude < 0.01 then return end
				H = H.Unit
				Dir = Vector3.new(H.X * CosP, (Dir.Y > 0 and 1 or -1) * MaxY, H.Z * CosP)
			end
			local Alpha = 1 - math.exp(-SMOOTH[SmoothIndex][2] * math.min(Dt, 0.1))
			Cam.CFrame = Cam.CFrame:Lerp(CFrame.lookAt(CP, CP + Dir), Alpha)
		end)
	end)

	-- ---- Botões flutuantes (só celular): abrir/fechar o hub e ligar/desligar o assist ----
	if IsMobile then
		local function Floating(Text, Pos, OnTap)
			local B = New("TextButton", {
				Parent = Gui, Size = UDim2.fromOffset(54, 54), Position = Pos, BackgroundColor3 = CARD,
				BorderSizePixel = 0, AutoButtonColor = false, Text = Text, Font = Enum.Font.GothamBold,
				TextSize = 11, TextWrapped = true, TextColor3 = TEXT, ZIndex = 60,
			})
			Round(B, 27)
			local Stroke = New("UIStroke", {Parent = B, Color = GRAPHITE_L, Thickness = 1.5})
			local Down, Start, Orig, Moved = false, nil, nil, false
			Track(B.InputBegan:Connect(function(I)
				if I.UserInputType == Enum.UserInputType.Touch or I.UserInputType == Enum.UserInputType.MouseButton1 then
					Down, Moved, Start, Orig = true, false, I.Position, B.Position
				end
			end))
			Track(UserInputService.InputChanged:Connect(function(I)
				if Down and (I.UserInputType == Enum.UserInputType.Touch or I.UserInputType == Enum.UserInputType.MouseMovement) then
					local D = I.Position - Start
					if D.Magnitude > 8 then Moved = true end
					if Moved then
						B.Position = UDim2.new(Orig.X.Scale, Orig.X.Offset + D.X, Orig.Y.Scale, Orig.Y.Offset + D.Y)
					end
				end
			end))
			Track(UserInputService.InputEnded:Connect(function(I)
				if Down and (I.UserInputType == Enum.UserInputType.Touch or I.UserInputType == Enum.UserInputType.MouseButton1) then
					Down = false
					if not Moved then OnTap() end
				end
			end))
			return B, Stroke
		end

		Floating("LOVE", UDim2.new(0, 10, 0.3, 0), function() Main.Visible = not Main.Visible end)
		local AssistB, AssistStroke = Floating("BOLA\nOFF", UDim2.new(0, 10, 0.3, 64), function()
			BallTog.Set(not BallTog.Get())
		end)
		UpdateFloat = function()
			AssistB.Text = State.Ball and "BOLA\nON" or "BOLA\nOFF"
			AssistStroke.Color = State.Ball and GREEN or GRAPHITE_L
		end
		UpdateFloat()
	end

	-- status
	local Acc = 0
	Track(RunService.Heartbeat:Connect(function(Dt)
		Acc += Dt
		if Acc < 0.2 then return end
		Acc = 0
		if not State.Ball then
			Info.Text = "● Desligado"
			Info.TextColor3 = MUTED
		elseif Status == "diving" then
			Info.Text = "● Mergulhando • seguindo a bola"
			Info.TextColor3 = GREEN
		elseif Status == "noball" then
			Info.Text = "● Ligado • bola não encontrada"
			Info.TextColor3 = YELLOW
		elseif Status == "far" then
			Info.Text = "● Ligado • bola fora do alcance"
			Info.TextColor3 = YELLOW
		elseif Status == "nodive" then
			Info.Text = "● Ligado • " .. DiveKey.Name .. " apertado mas nenhum mergulho detectado"
			Info.TextColor3 = YELLOW
		else
			Info.Text = "● Ligado • aguardando mergulho" .. (IsMobile and "" or (" (" .. DiveKey.Name .. ")"))
			Info.TextColor3 = GREEN
		end
		Diag.Text = "Último impulso visto: " .. SeenText .. "\n" .. HookText .. "\n" .. SceneText .. "\nModo: " .. ModeText .. "\nAlvo: " .. MarkerName
	end))

    -- ===== DIAGNÓSTICO DO AIM ASSIST =====
    do
        local DPage = Pages.Diagnostic
        local DCard = Card(DPage, "DIAGNÓSTICO DO AIM ASSIST",
            "Gera um relatório local para investigar a bola, a previsão de queda e o mergulho. O relatório só é copiado quando você toca no botão.", 1)
        local CopyDiag = Btn(DCard, "GERAR E COPIAR DIAGNÓSTICO", 3)
        local ReportBox = New("TextBox", {
            Parent = DCard, LayoutOrder = 4, Size = UDim2.new(1, 0, 0, IsMobile and 150 or 190),
            BackgroundColor3 = ROW, BorderSizePixel = 0, Text = "Nenhum relatório gerado.",
            TextColor3 = TEXT, PlaceholderColor3 = MUTED, Font = Enum.Font.Code,
            TextSize = IsMobile and 9 or 10, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left,
            TextYAlignment = Enum.TextYAlignment.Top, ClearTextOnFocus = false, MultiLine = true,
        })
        Round(ReportBox, 8)
        New("UIPadding", {Parent = ReportBox, PaddingTop = UDim.new(0, 7), PaddingBottom = UDim.new(0, 7), PaddingLeft = UDim.new(0, 7), PaddingRight = UDim.new(0, 7)})
        local CopyStatus = Caption(DCard, "Pronto para gerar.", 5)

        local function V3(V)
            if typeof(V) ~= "Vector3" then return "indisponível" end
            return string.format("%.2f, %.2f, %.2f", V.X, V.Y, V.Z)
        end
        local function MakeReport()
            local BallPart, BallPosition = GetBallPart()
            local Root = Dive and Dive.Root or GetBodyRoot()
            local RootPosition = Root and Root.Position or nil
            local TargetPosition = nil
            if RootPosition and BallPosition then
                local Ok, Result = pcall(function()
                    return GetTarget(RootPosition, BallPosition, (Dive and Dive.Speed) or 60)
                end)
                if Ok then TargetPosition = Result end
            end
            local Marker = FindMarker()
            local MarkerPosition = Marker and InstPos(Marker) or nil
            local Mover = Dive and Dive.Mover or nil
            local MoverVelocity = nil
            if Mover then
                pcall(function()
                    MoverVelocity = Mover:IsA("BodyVelocity") and Mover.Velocity or Mover.VectorVelocity
                end)
            elseif Root then
                MoverVelocity = Root.AssemblyLinearVelocity
            end
            local Camera = workspace.CurrentCamera
            local Lines = {
                "LOVE HUB - AIM DIAGNOSTIC",
                "Hora local do relatório: " .. os.date("%Y-%m-%d %H:%M:%S"),
                "Jogador: " .. Player.Name .. " | UserId: " .. tostring(Player.UserId),
                "Jogo PlaceId: " .. tostring(game.PlaceId),
                "--- CONFIGURAÇÃO ---",
                "Aim Assist ligado: " .. tostring(State.Ball),
                "Previsão ligada: " .. tostring(Predict),
                "Força: " .. tostring(FORCE[ForceIndex][1]) .. " (" .. tostring(FORCE[ForceIndex][2]) .. ")",
                "Suavidade câmera: " .. tostring(SMOOTH[SmoothIndex][1]) .. " (" .. tostring(SMOOTH[SmoothIndex][2]) .. ")",
                "Alcance máximo: " .. tostring(MaxDist),
                "Tecla mergulho configurada: " .. tostring(DiveKey.Name),
                "--- BOLA ---",
                "Nome esperado: " .. tostring(BallName),
                "Objeto encontrado: " .. (BallPart and (BallPart:GetFullName() .. " [" .. BallPart.ClassName .. "]") or "não encontrado"),
                "Posição bola: " .. V3(BallPosition),
                "Velocidade estimada bola: " .. V3(BallVel),
                "Última posição amostrada: " .. V3(LastBallPos),
                "--- MARCADOR / ALVO ---",
                "Caminho manual: " .. (MarkerPath ~= "" and MarkerPath or "automático"),
                "Marcador selecionado: " .. tostring(MarkerName),
                "Marcador caminho: " .. (Marker and Marker:GetFullName() or "nenhum"),
                "Posição marcador: " .. V3(MarkerPosition),
                "Alvo calculado: " .. V3(TargetPosition),
                "--- MERGULHO ---",
                "Estado: " .. tostring(Status),
                "Modo de detecção: " .. tostring(ModeText),
                "Último impulso: " .. tostring(SeenText),
                "Hook divemovement: " .. tostring(HookText),
                "Mover: " .. (Mover and (Mover.ClassName .. " em " .. Mover:GetFullName()) or "nenhum"),
                "Velocidade do mover/corpo: " .. V3(MoverVelocity),
                "Raiz do corpo: " .. (Root and (Root:GetFullName() .. " [" .. Root.ClassName .. "]") or "não encontrada"),
                "Posição da raiz: " .. V3(RootPosition),
                "Velocidade da raiz: " .. V3(Root and Root.AssemblyLinearVelocity or nil),
                "--- AMBIENTE ---",
                "Câmera: " .. (Camera and Camera.CameraType.Name or "indisponível"),
                "CameraSubject: " .. (Camera and Camera.CameraSubject and Camera.CameraSubject:GetFullName() or "indisponível"),
                "GachaScene: " .. tostring(SceneText),
                "Ping disponível: " .. tostring((function() local ok, v = pcall(function() return Player:GetNetworkPing() end); return ok and v or "não disponível" end)()),
                "Observação: relatório de leitura; não altera o movimento do personagem."
            }
            return table.concat(Lines, "\n")
        end

        Track(CopyDiag.Activated:Connect(function()
            local Report = MakeReport()
            ReportBox.Text = Report
            local Copied = false
            if typeof(setclipboard) == "function" then
                Copied = pcall(setclipboard, Report)
            elseif typeof(toclipboard) == "function" then
                Copied = pcall(toclipboard, Report)
            end
            CopyStatus.Text = Copied and "Relatório gerado e copiado. Cole aqui na conversa." or "Relatório gerado. Cópia automática indisponível: toque no texto, selecione e copie."
            CopyStatus.TextColor3 = Copied and GREEN or YELLOW
        end))
    end
end

SelectPage("Ball")
