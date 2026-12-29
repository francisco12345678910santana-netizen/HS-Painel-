-- [[ RP Universal - HUD Completo (Bolinha + Hitbox Visual & Real + ESP Linha/Dist + TP + Pulo Infinito) ]]
local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local CurrentCamera = workspace.CurrentCamera

local NoclipEnabled = false
local InfiniteJumpEnabled = false
local ESPEnabled = true
local VisualHitboxEnabled = true
local RealHitboxEnabled = false

local HitboxSize = 6
local LastJumpTime = 0
local OriginalRootSizes = {}

-- ==================== DRAWING (ESP LINHA EMBAIXO + DISTÂNCIA) ====================
local HasDrawing = (type(Drawing) == "table" and type(Drawing.new) == "function")
local ESPEntries = {}

local function RemoveESP(player)
	local entry = ESPEntries[player]
	if entry then
		if entry.Line then pcall(function() entry.Line:Remove() end) end
		if entry.Text then pcall(function() entry.Text:Remove() end) end
		ESPEntries[player] = nil
	end
end

-- ==================== HITBOX VISUAL (BOXHANDLEADORNMENT) ====================
local VisualHitboxes = {}

local function RemoveVisualHitbox(player)
	local box = VisualHitboxes[player]
	if box then
		pcall(function() box:Destroy() end)
		VisualHitboxes[player] = nil
	end
end

local function EnsureVisualHitbox(player, adorneePart)
	local box = VisualHitboxes[player]
	if not box or not box.Parent then
		box = Instance.new("BoxHandleAdornment")
		box.Name = "RP_VisualHitbox"
		box.Color3 = Color3.fromRGB(0, 210, 255)
		box.Transparency = 0.72
		box.ZIndex = 2
		box.AlwaysOnTop = false
		box.Parent = CurrentCamera
		VisualHitboxes[player] = box
	end
	box.Adornee = adorneePart
	box.Size = Vector3.new(HitboxSize, HitboxSize, HitboxSize)
	box.Visible = true
end

-- ==================== HITBOX REAL (ALTERA SIZE DO HUMANOIDROOTPART) ====================
local function RestoreRealHitbox(player)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local orig = OriginalRootSizes[player]
	if root and orig then
		pcall(function()
			root.Size = orig
			root.Transparency = 1
			root.CanCollide = false
		end)
	end
end

Players.PlayerRemoving:Connect(function(player)
	RemoveESP(player)
	RemoveVisualHitbox(player)
	RestoreRealHitbox(player)
	OriginalRootSizes[player] = nil
end)

-- ==================== UI PRINCIPAL (PLAYERGUI - UNIVERSAL RP) ====================
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")
local oldGui = PlayerGui:FindFirstChild("RP_Universal_HUD")
if oldGui then oldGui:Destroy() end

local gui = Instance.new("ScreenGui")
gui.Name = "RP_Universal_HUD"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = PlayerGui

-- Bolinha flutuante para abrir/fechar o menu (arrastável no PC e Mobile)
local bubbleBtn = Instance.new("TextButton")
bubbleBtn.Name = "MenuBubble"
bubbleBtn.Size = UDim2.new(0, 52, 0, 52)
bubbleBtn.Position = UDim2.new(0.03, 0, 0.14, 0)
bubbleBtn.BackgroundColor3 = Color3.fromRGB(0, 145, 210)
bubbleBtn.Text = "RP"
bubbleBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
bubbleBtn.TextSize = 15
bubbleBtn.Font = Enum.Font.GothamBlack
bubbleBtn.Active = true
bubbleBtn.ZIndex = 20
bubbleBtn.Parent = gui
Instance.new("UICorner", bubbleBtn).CornerRadius = UDim.new(1, 0)

local bubbleStroke = Instance.new("UIStroke")
bubbleStroke.Color = Color3.fromRGB(220, 248, 255)
bubbleStroke.Thickness = 1.6
bubbleStroke.Parent = bubbleBtn

local frame = Instance.new("Frame")
frame.Name = "MainPanel"
frame.Size = UDim2.new(0, 248, 0, 308)
frame.Position = UDim2.new(0.03, 0, 0.25, 0)
frame.BackgroundColor3 = Color3.fromRGB(20, 22, 28)
frame.Active = true
frame.Draggable = true
frame.Visible = true
frame.Parent = gui
Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 8)

local header = Instance.new("TextLabel")
header.Size = UDim2.new(1, -16, 0, 24)
header.Position = UDim2.new(0, 8, 0, 4)
header.BackgroundTransparency = 1
header.Text = "RP Universal • Completo"
header.TextColor3 = Color3.fromRGB(235, 242, 255)
header.TextSize = 13
header.Font = Enum.Font.GothamBold
header.TextXAlignment = Enum.TextXAlignment.Left
header.Parent = frame

-- Arrastar a bolinha sem confundir com clique de abrir/fechar
do
	local dragging = false
	local moved = false
	local dragInput, dragStart, startPos

	bubbleBtn.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			moved = false
			dragStart = input.Position
			startPos = bubbleBtn.Position
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					dragging = false
				end
			end)
		end
	end)

	bubbleBtn.InputChanged:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
			dragInput = input
		end
	end)

	UserInputService.InputChanged:Connect(function(input)
		if dragging and input == dragInput then
			local delta = input.Position - dragStart
			if delta.Magnitude > 6 then
				moved = true
			end
			bubbleBtn.Position = UDim2.new(
				startPos.X.Scale,
				startPos.X.Offset + delta.X,
				startPos.Y.Scale,
				startPos.Y.Offset + delta.Y
			)
		end
	end)

	bubbleBtn.MouseButton1Click:Connect(function()
		if moved then
			moved = false
			return
		end
		frame.Visible = not frame.Visible
		bubbleBtn.BackgroundColor3 = frame.Visible and Color3.fromRGB(0, 145, 210) or Color3.fromRGB(44, 52, 68)
	end)
end

local function makeToggle(label, yPos, initial, onChange)
	local state = initial
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(1, -16, 0, 30)
	btn.Position = UDim2.new(0, 8, 0, yPos)
	btn.BackgroundColor3 = state and Color3.fromRGB(0, 120, 175) or Color3.fromRGB(38, 42, 54)
	btn.TextColor3 = Color3.fromRGB(240, 244, 250)
	btn.TextSize = 12
	btn.Font = Enum.Font.GothamBold
	btn.Text = label .. (state and ": ON" or ": OFF")
	btn.Parent = frame
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)

	btn.MouseButton1Click:Connect(function()
		state = not state
		btn.Text = label .. (state and ": ON" or ": OFF")
		btn.BackgroundColor3 = state and Color3.fromRGB(0, 120, 175) or Color3.fromRGB(38, 42, 54)
		onChange(state)
	end)
end

-- ==================== MENU DE TELEPORTE (CENTRO DA TELA) ====================
local tpModal = Instance.new("Frame")
tpModal.Name = "TeleportModal"
tpModal.Size = UDim2.new(0, 310, 0, 270)
tpModal.Position = UDim2.new(0.5, -155, 0.5, -135)
tpModal.BackgroundColor3 = Color3.fromRGB(17, 20, 27)
tpModal.Visible = false
tpModal.Active = true
tpModal.Draggable = true
tpModal.ZIndex = 10
tpModal.Parent = gui
Instance.new("UICorner", tpModal).CornerRadius = UDim.new(0, 10)

local tpStroke = Instance.new("UIStroke")
tpStroke.Color = Color3.fromRGB(0, 195, 255)
tpStroke.Thickness = 1.4
tpStroke.Parent = tpModal

local tpTitle = Instance.new("TextLabel")
tpTitle.Size = UDim2.new(1, -76, 0, 34)
tpTitle.Position = UDim2.new(0, 12, 0, 2)
tpTitle.BackgroundTransparency = 1
tpTitle.Text = "Teleportar para Jogador"
tpTitle.TextColor3 = Color3.fromRGB(240, 246, 255)
tpTitle.TextSize = 14
tpTitle.Font = Enum.Font.GothamBold
tpTitle.TextXAlignment = Enum.TextXAlignment.Left
tpTitle.ZIndex = 11
tpTitle.Parent = tpModal

local tpRefreshBtn = Instance.new("TextButton")
tpRefreshBtn.Size = UDim2.new(0, 30, 0, 26)
tpRefreshBtn.Position = UDim2.new(1, -68, 0, 6)
tpRefreshBtn.BackgroundColor3 = Color3.fromRGB(40, 48, 64)
tpRefreshBtn.Text = "↻"
tpRefreshBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
tpRefreshBtn.TextSize = 14
tpRefreshBtn.Font = Enum.Font.GothamBold
tpRefreshBtn.ZIndex = 11
tpRefreshBtn.Parent = tpModal
Instance.new("UICorner", tpRefreshBtn).CornerRadius = UDim.new(0, 6)

local tpCloseBtn = Instance.new("TextButton")
tpCloseBtn.Size = UDim2.new(0, 30, 0, 26)
tpCloseBtn.Position = UDim2.new(1, -34, 0, 6)
tpCloseBtn.BackgroundColor3 = Color3.fromRGB(145, 42, 58)
tpCloseBtn.Text = "×"
tpCloseBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
tpCloseBtn.TextSize = 16
tpCloseBtn.Font = Enum.Font.GothamBold
tpCloseBtn.ZIndex = 11
tpCloseBtn.Parent = tpModal
Instance.new("UICorner", tpCloseBtn).CornerRadius = UDim.new(0, 6)

local tpList = Instance.new("ScrollingFrame")
tpList.Size = UDim2.new(1, -16, 1, -48)
tpList.Position = UDim2.new(0, 8, 0, 40)
tpList.BackgroundTransparency = 1
tpList.ScrollBarThickness = 4
tpList.CanvasSize = UDim2.new(0, 0, 0, 0)
tpList.AutomaticCanvasSize = Enum.AutomaticSize.Y
tpList.ZIndex = 11
tpList.Parent = tpModal

local tpLayout = Instance.new("UIListLayout")
tpLayout.Padding = UDim.new(0, 6)
tpLayout.Parent = tpList

local function TeleportToPlayer(targetPlayer)
	local myChar = LocalPlayer.Character
	local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
	local targetChar = targetPlayer and targetPlayer.Character
	local targetRoot = targetChar and targetChar:FindFirstChild("HumanoidRootPart")
	if myRoot and targetRoot then
		pcall(function()
			myRoot.CFrame = targetRoot.CFrame * CFrame.new(0, 0, 3.5)
		end)
		tpModal.Visible = false
	end
end

local function RefreshTeleportList()
	for _, child in ipairs(tpList:GetChildren()) do
		if child:IsA("Frame") or child:IsA("TextLabel") then
			child:Destroy()
		end
	end

	local myRoot = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
	local count = 0

	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= LocalPlayer then
			count += 1
			local targetRoot = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
			local distText = "?"
			if myRoot and targetRoot then
				distText = string.format("%d studs", math.floor((targetRoot.Position - myRoot.Position).Magnitude))
			end

			local row = Instance.new("Frame")
			row.Size = UDim2.new(1, -4, 0, 38)
			row.BackgroundColor3 = Color3.fromRGB(29, 34, 46)
			row.ZIndex = 12
			row.Parent = tpList
			Instance.new("UICorner", row).CornerRadius = UDim.new(0, 7)

			local nameLbl = Instance.new("TextLabel")
			nameLbl.Size = UDim2.new(1, -82, 1, 0)
			nameLbl.Position = UDim2.new(0, 10, 0, 0)
			nameLbl.BackgroundTransparency = 1
			nameLbl.Text = string.format("%s  •  %s", plr.DisplayName, distText)
			nameLbl.TextColor3 = Color3.fromRGB(238, 244, 255)
			nameLbl.TextSize = 11
			nameLbl.Font = Enum.Font.GothamSemibold
			nameLbl.TextXAlignment = Enum.TextXAlignment.Left
			nameLbl.TextTruncate = Enum.TextTruncate.AtEnd
			nameLbl.ZIndex = 13
			nameLbl.Parent = row

			local goBtn = Instance.new("TextButton")
			goBtn.Size = UDim2.new(0, 64, 0, 26)
			goBtn.Position = UDim2.new(1, -72, 0.5, -13)
			goBtn.BackgroundColor3 = Color3.fromRGB(0, 135, 195)
			goBtn.Text = "Ir"
			goBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
			goBtn.TextSize = 12
			goBtn.Font = Enum.Font.GothamBold
			goBtn.ZIndex = 13
			goBtn.Parent = row
			Instance.new("UICorner", goBtn).CornerRadius = UDim.new(0, 6)

			goBtn.MouseButton1Click:Connect(function()
				TeleportToPlayer(plr)
			end)
		end
	end

	if count == 0 then
		local empty = Instance.new("TextLabel")
		empty.Size = UDim2.new(1, 0, 0, 40)
		empty.BackgroundTransparency = 1
		empty.Text = "Nenhum outro jogador na sala."
		empty.TextColor3 = Color3.fromRGB(165, 178, 200)
		empty.TextSize = 12
		empty.Font = Enum.Font.Gotham
		empty.ZIndex = 12
		empty.Parent = tpList
	end
end

tpRefreshBtn.MouseButton1Click:Connect(RefreshTeleportList)
tpCloseBtn.MouseButton1Click:Connect(function()
	tpModal.Visible = false
end)

-- Botões do painel principal
makeToggle("Noclip", 32, false, function(v) NoclipEnabled = v end)
makeToggle("Pulo Infinito", 66, false, function(v) InfiniteJumpEnabled = v end)
makeToggle("ESP Linha/Dist", 100, true, function(v)
	ESPEnabled = v
	if not v then
		for plr in pairs(ESPEntries) do
			RemoveESP(plr)
		end
	end
end)
makeToggle("Hitbox (Visual)", 134, true, function(v)
	VisualHitboxEnabled = v
	if not v then
		for plr in pairs(VisualHitboxes) do
			RemoveVisualHitbox(plr)
		end
	end
end)
makeToggle("Hitbox (Real)", 168, false, function(v)
	RealHitboxEnabled = v
	if not v then
		for plr in pairs(OriginalRootSizes) do
			RestoreRealHitbox(plr)
		end
	end
end)

-- Controle de tamanho da Hitbox
local hbRow = Instance.new("Frame")
hbRow.Size = UDim2.new(1, -16, 0, 32)
hbRow.Position = UDim2.new(0, 8, 0, 206)
hbRow.BackgroundColor3 = Color3.fromRGB(28, 32, 42)
hbRow.Parent = frame
Instance.new("UICorner", hbRow).CornerRadius = UDim.new(0, 6)

local hbLabel = Instance.new("TextLabel")
hbLabel.Size = UDim2.new(1, -76, 1, 0)
hbLabel.Position = UDim2.new(0, 8, 0, 0)
hbLabel.BackgroundTransparency = 1
hbLabel.Text = "Tamanho Box: " .. HitboxSize
hbLabel.TextColor3 = Color3.fromRGB(235, 242, 255)
hbLabel.TextSize = 11
hbLabel.Font = Enum.Font.GothamBold
hbLabel.TextXAlignment = Enum.TextXAlignment.Left
hbLabel.Parent = hbRow

local hbMinus = Instance.new("TextButton")
hbMinus.Size = UDim2.new(0, 30, 0, 24)
hbMinus.Position = UDim2.new(1, -68, 0.5, -12)
hbMinus.BackgroundColor3 = Color3.fromRGB(48, 54, 68)
hbMinus.Text = "-"
hbMinus.TextColor3 = Color3.fromRGB(255, 255, 255)
hbMinus.Font = Enum.Font.GothamBold
hbMinus.Parent = hbRow
Instance.new("UICorner", hbMinus).CornerRadius = UDim.new(0, 5)

local hbPlus = Instance.new("TextButton")
hbPlus.Size = UDim2.new(0, 30, 0, 24)
hbPlus.Position = UDim2.new(1, -34, 0.5, -12)
hbPlus.BackgroundColor3 = Color3.fromRGB(0, 135, 195)
hbPlus.Text = "+"
hbPlus.TextColor3 = Color3.fromRGB(255, 255, 255)
hbPlus.Font = Enum.Font.GothamBold
hbPlus.Parent = hbRow
Instance.new("UICorner", hbPlus).CornerRadius = UDim.new(0, 5)

hbMinus.MouseButton1Click:Connect(function()
	HitboxSize = math.max(3, HitboxSize - 1)
	hbLabel.Text = "Tamanho Box: " .. HitboxSize
end)

hbPlus.MouseButton1Click:Connect(function()
	HitboxSize = math.min(14, HitboxSize + 1)
	hbLabel.Text = "Tamanho Box: " .. HitboxSize
end)

local tpOpenBtn = Instance.new("TextButton")
tpOpenBtn.Size = UDim2.new(1, -16, 0, 34)
tpOpenBtn.Position = UDim2.new(0, 8, 0, 256)
tpOpenBtn.BackgroundColor3 = Color3.fromRGB(0, 135, 195)
tpOpenBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
tpOpenBtn.TextSize = 12
tpOpenBtn.Font = Enum.Font.GothamBold
tpOpenBtn.Text = "Teleportar (Menu)"
tpOpenBtn.Parent = frame
Instance.new("UICorner", tpOpenBtn).CornerRadius = UDim.new(0, 6)

tpOpenBtn.MouseButton1Click:Connect(function()
	tpModal.Visible = not tpModal.Visible
	if tpModal.Visible then
		RefreshTeleportList()
	end
end)

-- ==================== PULO INFINITO ====================
UserInputService.JumpRequest:Connect(function()
	if not InfiniteJumpEnabled then return end
	local now = os.clock()
	if now - LastJumpTime < 0.12 then return end
	local char = LocalPlayer.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum and hum.Health > 0 then
		LastJumpTime = now
		hum:ChangeState(Enum.HumanoidStateType.Jumping)
	end
end)

-- ==================== NOCLIP ====================
RunService.Stepped:Connect(function()
	if not NoclipEnabled then return end
	local char = LocalPlayer.Character
	if not char then return end
	for _, part in ipairs(char:GetDescendants()) do
		if part:IsA("BasePart") then
			part.CanCollide = false
		end
	end
end)

-- ==================== LOOP PRINCIPAL ====================
RunService.RenderStepped:Connect(function()
	local vp = CurrentCamera.ViewportSize
	local bottomOrigin = Vector2.new(vp.X * 0.5, vp.Y - 6)
	local myRoot = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")

	for _, plr in ipairs(Players:GetPlayers()) do
		if plr == LocalPlayer then continue end

		local char = plr.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local root = char and char:FindFirstChild("HumanoidRootPart")

		if char and hum and hum.Health > 0 and root then
			-- Hitbox Visual
			if VisualHitboxEnabled then
				EnsureVisualHitbox(plr, root)
			else
				RemoveVisualHitbox(plr)
			end

			-- Hitbox Real
			if RealHitboxEnabled then
				if not OriginalRootSizes[plr] then
					OriginalRootSizes[plr] = root.Size
				end
				pcall(function()
					root.Size = Vector3.new(HitboxSize, HitboxSize, HitboxSize)
					root.Transparency = 0.85
					root.CanCollide = false
					root.Massless = true
				end)
			elseif OriginalRootSizes[plr] then
				RestoreRealHitbox(plr)
			end

			-- ESP com linha embaixo + distância
			if HasDrawing and ESPEnabled then
				if not ESPEntries[plr] then
					local line = Drawing.new("Line")
					line.Thickness = 1.4
					line.Transparency = 0.85
					line.Color = Color3.fromRGB(0, 210, 255)
					line.Visible = false

					local text = Drawing.new("Text")
					text.Size = 14
					text.Center = true
					text.Outline = true
					text.Color = Color3.fromRGB(255, 255, 255)
					text.Visible = false

					ESPEntries[plr] = { Line = line, Text = text }
				end

				local entry = ESPEntries[plr]
				local pos, onScreen = CurrentCamera:WorldToViewportPoint(root.Position)
				if onScreen and pos.Z > 0 then
					entry.Line.From = bottomOrigin
					entry.Line.To = Vector2.new(pos.X, pos.Y)
					entry.Line.Visible = true

					local dist = myRoot and math.floor((root.Position - myRoot.Position).Magnitude) or 0
					entry.Text.Text = string.format("%s [%dm]", plr.DisplayName, dist)
					entry.Text.Position = Vector2.new(pos.X, pos.Y + 18)
					entry.Text.Visible = true
				else
					entry.Line.Visible = false
					entry.Text.Visible = false
				end
			else
				RemoveESP(plr)
			end
		else
			RemoveVisualHitbox(plr)
			RemoveESP(plr)
			RestoreRealHitbox(plr)
		end
	end
end)
