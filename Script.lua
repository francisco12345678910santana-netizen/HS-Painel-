-- [[ RP Universal - HUD Compatível (Hitbox Real Sem Travar + Bolinha + ESP + TP + Pulo Infinito) ]]
local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local CurrentCamera = workspace.CurrentCamera

local NoclipEnabled = false
local InfiniteJumpEnabled = false
local ESPEnabled = true
local RealHitboxEnabled = false

local HitboxSize = 6
local LastJumpTime = 0
local OriginalRootSizes = {}
local AppliedHitboxState = {}

local function SafeCreate(className, props)
	local ok, inst = pcall(Instance.new, className)
	if not ok or not inst then
		return nil
	end
	if props then
		for k, v in pairs(props) do
			pcall(function()
				inst[k] = v
			end)
		end
	end
	return inst
end

local function AddCorner(inst, radius)
	if not inst then return end
	SafeCreate("UICorner", {
		CornerRadius = UDim.new(0, radius),
		Parent = inst,
	})
end

local function AddStroke(inst, color, thickness)
	if not inst then return end
	SafeCreate("UIStroke", {
		Color = color,
		Thickness = thickness,
		Parent = inst,
	})
end

-- ==================== PARENT SEGURO DA UI ====================
local function GetSafeGuiParent()
	if type(gethui) == "function" then
		local ok, h = pcall(gethui)
		if ok and h then return h end
	end
	local coreGui = game:GetService("CoreGui")
	if coreGui then
		local ok = pcall(function()
			local test = Instance.new("Folder")
			test.Parent = coreGui
			test:Destroy()
		end)
		if ok then return coreGui end
	end
	return LocalPlayer:WaitForChild("PlayerGui")
end

local GuiParent = GetSafeGuiParent()
local oldGui = GuiParent:FindFirstChild("RP_Universal_HUD")
if oldGui then
	pcall(function() oldGui:Destroy() end)
end

local gui = SafeCreate("ScreenGui", {
	Name = "RP_Universal_HUD",
	ResetOnSpawn = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Parent = GuiParent,
})
if not gui then return end

-- ==================== DETECÇÃO SEGURA DE DRAWING + FALLBACK UI ====================
local function CanUseDrawing()
	if type(Drawing) ~= "table" or type(Drawing.new) ~= "function" then
		return false
	end
	local okLine, line = pcall(Drawing.new, "Line")
	local okText, text = pcall(Drawing.new, "Text")
	if okLine and line then pcall(function() line:Remove() end) end
	if okText and text then pcall(function() text:Remove() end) end
	return (okLine and line ~= nil) and (okText and text ~= nil)
end

local HasDrawing = CanUseDrawing()
local ESPEntries = {}

local OverlayGui = nil
if not HasDrawing then
	OverlayGui = SafeCreate("ScreenGui", {
		Name = "RP_ESP_Fallback",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Parent = GuiParent,
	})
end

local function RemoveESP(player)
	local entry = ESPEntries[player]
	if not entry then return end
	if entry.Line then pcall(function() entry.Line:Remove() end) end
	if entry.Text then pcall(function() entry.Text:Remove() end) end
	if entry.FrameLine then pcall(function() entry.FrameLine:Destroy() end) end
	if entry.FrameText then pcall(function() entry.FrameText:Destroy() end) end
	ESPEntries[player] = nil
end

-- ==================== HITBOX REAL (SEM MASSLESS / SEM MARTELAR RENDERSTEPPED) ====================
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
	AppliedHitboxState[player] = nil
end

local function SyncAllHitboxes()
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr == LocalPlayer then continue end
		local char = plr.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if not (char and hum and hum.Health > 0 and root) then
			RestoreRealHitbox(plr)
			continue
		end

		if RealHitboxEnabled then
			local key = tostring(char) .. "_" .. tostring(HitboxSize)
			if AppliedHitboxState[plr] ~= key then
				if not OriginalRootSizes[plr] then
					OriginalRootSizes[plr] = root.Size
				end
				pcall(function()
					root.Size = Vector3.new(HitboxSize, HitboxSize, HitboxSize)
					root.Transparency = 0.85
					root.CanCollide = false
				end)
				AppliedHitboxState[plr] = key
			end
		elseif AppliedHitboxState[plr] ~= nil then
			RestoreRealHitbox(plr)
		end
	end
end

local function HookPlayerHitboxCleanup(player)
	player.CharacterRemoving:Connect(function()
		RestoreRealHitbox(player)
		OriginalRootSizes[player] = nil
	end)
end

for _, plr in ipairs(Players:GetPlayers()) do
	if plr ~= LocalPlayer then
		HookPlayerHitboxCleanup(plr)
	end
end

Players.PlayerAdded:Connect(function(plr)
	if plr ~= LocalPlayer then
		HookPlayerHitboxCleanup(plr)
	end
end)

Players.PlayerRemoving:Connect(function(player)
	RemoveESP(player)
	RestoreRealHitbox(player)
	OriginalRootSizes[player] = nil
	AppliedHitboxState[player] = nil
end)

-- ==================== ARRASTO ESTÁVEL (PC + MOBILE) ====================
local function MakeDraggable(target, handle)
	local dragging = false
	local moved = false
	local dragInput, dragStart, startPos

	handle.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			moved = false
			dragStart = input.Position
			startPos = target.Position
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					dragging = false
				end
			end)
		end
	end)

	handle.InputChanged:Connect(function(input)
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
			target.Position = UDim2.new(
				startPos.X.Scale,
				startPos.X.Offset + delta.X,
				startPos.Y.Scale,
				startPos.Y.Offset + delta.Y
			)
		end
	end)

	return function()
		local wasMoved = moved
		moved = false
		return wasMoved
	end
end

-- ==================== BOLINHA + PAINEL ====================
local bubbleBtn = SafeCreate("TextButton", {
	Name = "MenuBubble",
	Size = UDim2.new(0, 52, 0, 52),
	Position = UDim2.new(0.03, 0, 0.14, 0),
	BackgroundColor3 = Color3.fromRGB(0, 145, 210),
	Text = "RP",
	TextColor3 = Color3.fromRGB(255, 255, 255),
	TextSize = 15,
	Font = Enum.Font.GothamBlack,
	Active = true,
	ZIndex = 20,
	Parent = gui,
})
AddCorner(bubbleBtn, 999)
AddStroke(bubbleBtn, Color3.fromRGB(220, 248, 255), 1.6)

local frame = SafeCreate("Frame", {
	Name = "MainPanel",
	Size = UDim2.new(0, 248, 0, 274),
	Position = UDim2.new(0.03, 0, 0.25, 0),
	BackgroundColor3 = Color3.fromRGB(20, 22, 28),
	Active = true,
	Visible = true,
	Parent = gui,
})
AddCorner(frame, 8)

local header = SafeCreate("TextLabel", {
	Size = UDim2.new(1, -16, 0, 26),
	Position = UDim2.new(0, 8, 0, 4),
	BackgroundTransparency = 1,
	Text = "RP Universal • Hitbox Real",
	TextColor3 = Color3.fromRGB(235, 242, 255),
	TextSize = 13,
	Font = Enum.Font.GothamBold,
	TextXAlignment = Enum.TextXAlignment.Left,
	Active = true,
	Parent = frame,
})

local consumeBubbleDrag = MakeDraggable(bubbleBtn, bubbleBtn)
MakeDraggable(frame, header)

bubbleBtn.MouseButton1Click:Connect(function()
	if consumeBubbleDrag() then return end
	frame.Visible = not frame.Visible
	bubbleBtn.BackgroundColor3 = frame.Visible and Color3.fromRGB(0, 145, 210) or Color3.fromRGB(44, 52, 68)
end)

local function makeToggle(label, yPos, initial, onChange)
	local state = initial
	local btn = SafeCreate("TextButton", {
		Size = UDim2.new(1, -16, 0, 30),
		Position = UDim2.new(0, 8, 0, yPos),
		BackgroundColor3 = state and Color3.fromRGB(0, 120, 175) or Color3.fromRGB(38, 42, 54),
		TextColor3 = Color3.fromRGB(240, 244, 250),
		TextSize = 12,
		Font = Enum.Font.GothamBold,
		Text = label .. (state and ": ON" or ": OFF"),
		Parent = frame,
	})
	AddCorner(btn, 6)

	btn.MouseButton1Click:Connect(function()
		state = not state
		btn.Text = label .. (state and ": ON" or ": OFF")
		btn.BackgroundColor3 = state and Color3.fromRGB(0, 120, 175) or Color3.fromRGB(38, 42, 54)
		onChange(state)
	end)
end

-- ==================== MENU DE TELEPORTE (CENTRO DA TELA) ====================
local tpModal = SafeCreate("Frame", {
	Name = "TeleportModal",
	Size = UDim2.new(0, 310, 0, 270),
	Position = UDim2.new(0.5, -155, 0.5, -135),
	BackgroundColor3 = Color3.fromRGB(17, 20, 27),
	Visible = false,
	Active = true,
	ZIndex = 10,
	Parent = gui,
})
AddCorner(tpModal, 10)
AddStroke(tpModal, Color3.fromRGB(0, 195, 255), 1.4)

local tpTitle = SafeCreate("TextLabel", {
	Size = UDim2.new(1, -76, 0, 34),
	Position = UDim2.new(0, 12, 0, 2),
	BackgroundTransparency = 1,
	Text = "Teleportar para Jogador",
	TextColor3 = Color3.fromRGB(240, 246, 255),
	TextSize = 14,
	Font = Enum.Font.GothamBold,
	TextXAlignment = Enum.TextXAlignment.Left,
	Active = true,
	ZIndex = 11,
	Parent = tpModal,
})
MakeDraggable(tpModal, tpTitle)

local tpRefreshBtn = SafeCreate("TextButton", {
	Size = UDim2.new(0, 30, 0, 26),
	Position = UDim2.new(1, -68, 0, 6),
	BackgroundColor3 = Color3.fromRGB(40, 48, 64),
	Text = "↻",
	TextColor3 = Color3.fromRGB(255, 255, 255),
	TextSize = 14,
	Font = Enum.Font.GothamBold,
	ZIndex = 11,
	Parent = tpModal,
})
AddCorner(tpRefreshBtn, 6)

local tpCloseBtn = SafeCreate("TextButton", {
	Size = UDim2.new(0, 30, 0, 26),
	Position = UDim2.new(1, -34, 0, 6),
	BackgroundColor3 = Color3.fromRGB(145, 42, 58),
	Text = "×",
	TextColor3 = Color3.fromRGB(255, 255, 255),
	TextSize = 16,
	Font = Enum.Font.GothamBold,
	ZIndex = 11,
	Parent = tpModal,
})
AddCorner(tpCloseBtn, 6)

local tpList = SafeCreate("ScrollingFrame", {
	Size = UDim2.new(1, -16, 1, -48),
	Position = UDim2.new(0, 8, 0, 40),
	BackgroundTransparency = 1,
	ScrollBarThickness = 4,
	CanvasSize = UDim2.new(0, 0, 0, 0),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	ZIndex = 11,
	Parent = tpModal,
})
SafeCreate("UIListLayout", { Padding = UDim.new(0, 6), Parent = tpList })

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

			local row = SafeCreate("Frame", {
				Size = UDim2.new(1, -4, 0, 38),
				BackgroundColor3 = Color3.fromRGB(29, 34, 46),
				ZIndex = 12,
				Parent = tpList,
			})
			AddCorner(row, 7)

			local nameLbl = SafeCreate("TextLabel", {
				Size = UDim2.new(1, -82, 1, 0),
				Position = UDim2.new(0, 10, 0, 0),
				BackgroundTransparency = 1,
				Text = string.format("%s  •  %s", plr.DisplayName, distText),
				TextColor3 = Color3.fromRGB(238, 244, 255),
				TextSize = 11,
				Font = Enum.Font.GothamSemibold,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextTruncate = Enum.TextTruncate.AtEnd,
				ZIndex = 13,
				Parent = row,
			})

			local goBtn = SafeCreate("TextButton", {
				Size = UDim2.new(0, 64, 0, 26),
				Position = UDim2.new(1, -72, 0.5, -13),
				BackgroundColor3 = Color3.fromRGB(0, 135, 195),
				Text = "Ir",
				TextColor3 = Color3.fromRGB(255, 255, 255),
				TextSize = 12,
				Font = Enum.Font.GothamBold,
				ZIndex = 13,
				Parent = row,
			})
			AddCorner(goBtn, 6)

			goBtn.MouseButton1Click:Connect(function()
				TeleportToPlayer(plr)
			end)
		end
	end

	if count == 0 then
		SafeCreate("TextLabel", {
			Size = UDim2.new(1, 0, 0, 40),
			BackgroundTransparency = 1,
			Text = "Nenhum outro jogador na sala.",
			TextColor3 = Color3.fromRGB(165, 178, 200),
			TextSize = 12,
			Font = Enum.Font.Gotham,
			ZIndex = 12,
			Parent = tpList,
		})
	end
end

tpRefreshBtn.MouseButton1Click:Connect(RefreshTeleportList)
tpCloseBtn.MouseButton1Click:Connect(function()
	tpModal.Visible = false
end)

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
makeToggle("Hitbox Real", 134, false, function(v)
	RealHitboxEnabled = v
	SyncAllHitboxes()
end)

local hbRow = SafeCreate("Frame", {
	Size = UDim2.new(1, -16, 0, 32),
	Position = UDim2.new(0, 8, 0, 172),
	BackgroundColor3 = Color3.fromRGB(28, 32, 42),
	Parent = frame,
})
AddCorner(hbRow, 6)

local hbLabel = SafeCreate("TextLabel", {
	Size = UDim2.new(1, -76, 1, 0),
	Position = UDim2.new(0, 8, 0, 0),
	BackgroundTransparency = 1,
	Text = "Tamanho Hitbox: " .. HitboxSize,
	TextColor3 = Color3.fromRGB(235, 242, 255),
	TextSize = 11,
	Font = Enum.Font.GothamBold,
	TextXAlignment = Enum.TextXAlignment.Left,
	Parent = hbRow,
})

local hbMinus = SafeCreate("TextButton", {
	Size = UDim2.new(0, 30, 0, 24),
	Position = UDim2.new(1, -68, 0.5, -12),
	BackgroundColor3 = Color3.fromRGB(48, 54, 68),
	Text = "-",
	TextColor3 = Color3.fromRGB(255, 255, 255),
	Font = Enum.Font.GothamBold,
	Parent = hbRow,
})
AddCorner(hbMinus, 5)

local hbPlus = SafeCreate("TextButton", {
	Size = UDim2.new(0, 30, 0, 24),
	Position = UDim2.new(1, -34, 0.5, -12),
	BackgroundColor3 = Color3.fromRGB(0, 135, 195),
	Text = "+",
	TextColor3 = Color3.fromRGB(255, 255, 255),
	Font = Enum.Font.GothamBold,
	Parent = hbRow,
})
AddCorner(hbPlus, 5)

hbMinus.MouseButton1Click:Connect(function()
	HitboxSize = math.max(3, HitboxSize - 1)
	hbLabel.Text = "Tamanho Hitbox: " .. HitboxSize
	SyncAllHitboxes()
end)

hbPlus.MouseButton1Click:Connect(function()
	HitboxSize = math.min(14, HitboxSize + 1)
	hbLabel.Text = "Tamanho Hitbox: " .. HitboxSize
	SyncAllHitboxes()
end)

local tpOpenBtn = SafeCreate("TextButton", {
	Size = UDim2.new(1, -16, 0, 34),
	Position = UDim2.new(0, 8, 0, 220),
	BackgroundColor3 = Color3.fromRGB(0, 135, 195),
	TextColor3 = Color3.fromRGB(255, 255, 255),
	TextSize = 12,
	Font = Enum.Font.GothamBold,
	Text = "Teleportar (Menu)",
	Parent = frame,
})
AddCorner(tpOpenBtn, 6)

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
		pcall(function()
			hum:ChangeState(Enum.HumanoidStateType.Jumping)
		end)
	end
end)

-- ==================== NOCLIP ====================
RunService.Stepped:Connect(function()
	if not NoclipEnabled then return end
	local char = LocalPlayer.Character
	if not char then return end
	for _, part in ipairs(char:GetDescendants()) do
		if part:IsA("BasePart") then
			pcall(function()
				part.CanCollide = false
			end)
		end
	end
end)

-- ==================== SINCRONIA PERIÓDICA DA HITBOX ====================
task.spawn(function()
	while gui.Parent do
		SyncAllHitboxes()
		task.wait(0.35)
	end
end)

-- ==================== LOOP ESP ====================
RunService.RenderStepped:Connect(function()
	local cam = workspace.CurrentCamera or CurrentCamera
	if not cam then return end
	local vp = cam.ViewportSize
	local bottomX = vp.X * 0.5
	local bottomY = vp.Y - 6
	local myRoot = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")

	for _, plr in ipairs(Players:GetPlayers()) do
		if plr == LocalPlayer then continue end

		pcall(function()
			local char = plr.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			local root = char and char:FindFirstChild("HumanoidRootPart")

			if char and hum and hum.Health > 0 and root and ESPEnabled then
				local pos, onScreen = cam:WorldToViewportPoint(root.Position)
				local dist = myRoot and math.floor((root.Position - myRoot.Position).Magnitude) or 0
				local labelText = string.format("%s [%dm]", plr.DisplayName, dist)

				if HasDrawing then
					local entry = ESPEntries[plr]
					if not entry then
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

						entry = { Line = line, Text = text }
						ESPEntries[plr] = entry
					end

					if onScreen and pos.Z > 0 then
						entry.Line.From = Vector2.new(bottomX, bottomY)
						entry.Line.To = Vector2.new(pos.X, pos.Y)
						entry.Line.Visible = true
						entry.Text.Text = labelText
						entry.Text.Position = Vector2.new(pos.X, pos.Y + 18)
						entry.Text.Visible = true
					else
						entry.Line.Visible = false
						entry.Text.Visible = false
					end
				elseif OverlayGui then
					local entry = ESPEntries[plr]
					if not entry then
						local fLine = SafeCreate("Frame", {
							BackgroundColor3 = Color3.fromRGB(0, 210, 255),
							BorderSizePixel = 0,
							AnchorPoint = Vector2.new(0.5, 0.5),
							Visible = false,
							Parent = OverlayGui,
						})
						local fText = SafeCreate("TextLabel", {
							BackgroundTransparency = 1,
							TextColor3 = Color3.fromRGB(255, 255, 255),
							TextStrokeTransparency = 0.2,
							TextSize = 12,
							Font = Enum.Font.GothamBold,
							AnchorPoint = Vector2.new(0.5, 0),
							Size = UDim2.new(0, 180, 0, 20),
							Visible = false,
							Parent = OverlayGui,
						})
						entry = { FrameLine = fLine, FrameText = fText }
						ESPEntries[plr] = entry
					end

					if onScreen and pos.Z > 0 then
						local dx = pos.X - bottomX
						local dy = pos.Y - bottomY
						local len = math.sqrt(dx * dx + dy * dy)
						local angle = math.deg(math.atan2(dy, dx))
						entry.FrameLine.Size = UDim2.new(0, len, 0, 2)
						entry.FrameLine.Position = UDim2.new(0, (bottomX + pos.X) * 0.5, 0, (bottomY + pos.Y) * 0.5)
						entry.FrameLine.Rotation = angle
						entry.FrameLine.Visible = true

						entry.FrameText.Text = labelText
						entry.FrameText.Position = UDim2.new(0, pos.X, 0, pos.Y + 16)
						entry.FrameText.Visible = true
					else
						entry.FrameLine.Visible = false
						entry.FrameText.Visible = false
					end
				end
			else
				RemoveESP(plr)
			end
		end)
	end
end)
