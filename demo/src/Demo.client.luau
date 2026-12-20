--!strict
-- Shows the live odds, the pity counter and each result.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("DemoConfig"))
local LootOdds = require(ReplicatedStorage:WaitForChild("LootOdds"))

local player = Players.LocalPlayer
local crateOpened = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("CrateOpened") :: RemoteEvent
local map = Workspace:WaitForChild("Map")
local crateModel = map:WaitForChild("Crate")
local body = crateModel:WaitForChild("Body") :: BasePart
local lid = crateModel:WaitForChild("Lid") :: BasePart
local orb = map:WaitForChild("LuckOrb"):WaitForChild("Orb") :: BasePart

-- The same table the server rolls on, so the odds shown are the real ones.
local crate = LootOdds.new(Config.ENTRIES, { pityAfter = Config.PITY_AFTER })

local PANEL_COLOR = Color3.fromRGB(24, 27, 38)
local TEXT_COLOR = Color3.fromRGB(240, 243, 250)
local MUTED_COLOR = Color3.fromRGB(170, 178, 196)
local FONT = Font.fromEnum(Enum.Font.GothamMedium)
local FONT_BOLD = Font.fromEnum(Enum.Font.GothamBold)
local POP = TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local QUICK = TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local RESULT_SECONDS = 1.6

local function addCorner(parent: GuiObject, radius: number)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = parent
end

local function addLabel(parent: Instance, text: string, size: number, color: Color3, font: Font): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.FontFace = font
	label.Text = text
	label.TextColor3 = color
	label.TextSize = size
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Size = UDim2.new(1, 0, 0, size + 8)
	label.Parent = parent
	return label
end

local gui = Instance.new("ScreenGui")
gui.Name = "LootOddsDemo"
gui.ResetOnSpawn = false

-- Odds panel ---------------------------------------------------------------
local panel = Instance.new("Frame")
panel.Name = "OddsPanel"
panel.AnchorPoint = Vector2.new(1, 0)
panel.Position = UDim2.new(1, -12, 0, 8)
panel.Size = UDim2.fromOffset(320, 0)
panel.AutomaticSize = Enum.AutomaticSize.Y
panel.BackgroundColor3 = PANEL_COLOR
panel.BackgroundTransparency = 0.1
panel.Parent = gui
addCorner(panel, 14)
local panelScale = Instance.new("UIScale")
panelScale.Parent = panel
local padding = Instance.new("UIPadding")
padding.PaddingTop = UDim.new(0, 12)
padding.PaddingBottom = UDim.new(0, 14)
padding.PaddingLeft = UDim.new(0, 16)
padding.PaddingRight = UDim.new(0, 16)
padding.Parent = panel
local list = Instance.new("UIListLayout")
list.Padding = UDim.new(0, 4)
list.SortOrder = Enum.SortOrder.LayoutOrder
list.Parent = panel

local function addRow(order: number, name: string, chance: string, count: string, size: number, color: Color3?)
	local row = Instance.new("Frame")
	row.Name = name
	row.BackgroundTransparency = 1
	row.LayoutOrder = order
	row.Size = UDim2.new(1, 0, 0, size + 8)
	row.Parent = panel
	if color then
		local dot = Instance.new("Frame")
		dot.AnchorPoint = Vector2.new(0, 0.5)
		dot.BackgroundColor3 = color
		dot.Position = UDim2.fromScale(0, 0.5)
		dot.Size = UDim2.fromOffset(12, 12)
		dot.Parent = row
		addCorner(dot, 6)
	end
	local textColor = if color then TEXT_COLOR else MUTED_COLOR
	local nameLabel = addLabel(row, name, size, textColor, FONT)
	nameLabel.Position = UDim2.fromOffset(if color then 20 else 0, 0)
	nameLabel.Size = UDim2.new(0.5, -20, 1, 0)
	local chanceLabel = addLabel(row, chance, size, textColor, if color then FONT_BOLD else FONT)
	chanceLabel.Position = UDim2.fromScale(0.45, 0)
	chanceLabel.Size = UDim2.fromScale(0.3, 1)
	chanceLabel.TextXAlignment = Enum.TextXAlignment.Right
	local countLabel = addLabel(row, count, size, MUTED_COLOR, FONT)
	countLabel.Position = UDim2.fromScale(0.75, 0)
	countLabel.Size = UDim2.fromScale(0.25, 1)
	countLabel.TextXAlignment = Enum.TextXAlignment.Right
	return chanceLabel, countLabel
end

addLabel(panel, "Odds on your next open", 20, TEXT_COLOR, FONT_BOLD).LayoutOrder = 1
addRow(2, "Item", "Chance", "You got", 14)

local chanceLabels: { [string]: TextLabel } = {}
local countLabels: { [string]: TextLabel } = {}
local counts: { [string]: number } = {}
for index, entry in Config.ENTRIES do
	chanceLabels[entry.id], countLabels[entry.id] =
		addRow(2 + index, entry.id, "", "0", 18, Config.COLORS[entry.id])
	counts[entry.id] = 0
end

local pityLabel = addLabel(panel, "", 15, TEXT_COLOR, FONT)
pityLabel.Name = "Pity"
pityLabel.LayoutOrder = 50
local bar = Instance.new("Frame")
bar.Name = "PityBar"
bar.BackgroundColor3 = Color3.fromRGB(52, 57, 76)
bar.LayoutOrder = 51
bar.Size = UDim2.new(1, 0, 0, 8)
bar.Parent = panel
addCorner(bar, 4)
local fill = Instance.new("Frame")
fill.BackgroundColor3 = Config.COLORS[Config.RARE_NAME]
fill.Size = UDim2.fromScale(0, 1)
fill.Parent = bar
addCorner(fill, 4)

-- Result message -----------------------------------------------------------
local resultHolder = Instance.new("Frame")
resultHolder.Name = "ResultHolder"
resultHolder.AnchorPoint = Vector2.new(0.5, 0.5)
resultHolder.BackgroundTransparency = 1
resultHolder.Position = UDim2.fromScale(0.5, 0.8)
resultHolder.Size = UDim2.fromOffset(280, 52)
resultHolder.Parent = gui
local resultHolderScale = Instance.new("UIScale")
resultHolderScale.Parent = resultHolder
local result = addLabel(resultHolder, "", 22, TEXT_COLOR, FONT_BOLD)
result.Name = "Result"
result.AnchorPoint = Vector2.new(0.5, 0.5)
result.BackgroundColor3 = PANEL_COLOR
result.BackgroundTransparency = 0.1
result.Position = UDim2.fromScale(0.5, 0.5)
result.Size = UDim2.fromScale(1, 1)
result.TextXAlignment = Enum.TextXAlignment.Center
result.Visible = false
addCorner(result, 14)
local resultStroke = Instance.new("UIStroke")
resultStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
resultStroke.Thickness = 2
resultStroke.Parent = result
local resultScale = Instance.new("UIScale")
resultScale.Parent = result

-- Luck sign above the orb --------------------------------------------------
local luckSign = Instance.new("BillboardGui")
luckSign.Name = "LuckSign"
luckSign.Adornee = orb
luckSign.MaxDistance = 80
luckSign.Size = UDim2.fromScale(6, 1.6)
luckSign.StudsOffset = Vector3.new(0, 2.6, 0)
luckSign.Parent = gui
local luckLabel = addLabel(luckSign, "", 24, TEXT_COLOR, FONT_BOLD)
luckLabel.Size = UDim2.fromScale(1, 1)
luckLabel.TextScaled = true
luckLabel.TextStrokeTransparency = 0.3
luckLabel.TextXAlignment = Enum.TextXAlignment.Center

-- Scale the interface with the screen --------------------------------------
local function updateScale()
	local camera = Workspace.CurrentCamera
	if camera then
		local viewport = camera.ViewportSize
		local scale = math.clamp(math.min(viewport.X / 900, viewport.Y / 560), 0.72, 1.5)
		panelScale.Scale = scale
		resultHolderScale.Scale = scale
	end
end
local viewportConnection: RBXScriptConnection?
local function watchCamera()
	if viewportConnection then
		viewportConnection:Disconnect()
	end
	local camera = Workspace.CurrentCamera
	viewportConnection = if camera
		then camera:GetPropertyChangedSignal("ViewportSize"):Connect(updateScale)
		else nil
	updateScale()
end
Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(watchCamera)
watchCamera()

-- State --------------------------------------------------------------------
local function refresh()
	local luck = (player:GetAttribute("Luck") or 1) :: number
	local misses = (player:GetAttribute("Misses") or 0) :: number
	for _, odds in crate:getOdds({ luck = luck, misses = misses }) do
		chanceLabels[odds.id].Text = odds.text
	end

	local opensLeft = Config.PITY_AFTER - misses + 1
	pityLabel.Text = if opensLeft <= 1
		then `Next open is a guaranteed {Config.RARE_NAME}!`
		else `{Config.RARE_NAME} guaranteed within {opensLeft} opens`
	TweenService:Create(fill, QUICK, { Size = UDim2.fromScale(math.min(misses / Config.PITY_AFTER, 1), 1) }):Play()
	luckLabel.Text = `Luck {luck}x`
end
player:GetAttributeChangedSignal("Luck"):Connect(refresh)
player:GetAttributeChangedSignal("Misses"):Connect(refresh)
refresh()

-- Opening animation --------------------------------------------------------
local lidClosed = lid.CFrame
local hinge = lidClosed * CFrame.new(0, -lid.Size.Y / 2, -lid.Size.Z / 2)
local lidOpen = hinge * CFrame.Angles(math.rad(-75), 0, 0) * hinge:ToObjectSpace(lidClosed)

local reward = Instance.new("Part")
reward.Name = "Reward"
reward.Anchored = true
reward.CanCollide = false
reward.CanQuery = false
reward.CanTouch = false
reward.CastShadow = false
reward.Material = Enum.Material.SmoothPlastic
reward.Shape = Enum.PartType.Ball
reward.Size = Vector3.one * 1.8
reward.Transparency = 1
reward.Parent = Workspace

local latestOpen = 0
crateOpened.OnClientEvent:Connect(function(id: string)
	latestOpen += 1
	local thisOpen = latestOpen

	counts[id] += 1
	countLabels[id].Text = tostring(counts[id])

	local color = Config.COLORS[id]
	result.Text = `You got: {id}`
	result.Visible = true
	resultStroke.Color = color
	resultScale.Scale = 0.6
	TweenService:Create(resultScale, POP, { Scale = 1 }):Play()

	reward.Color = color
	reward.Transparency = 0
	reward.Position = body.Position
	TweenService:Create(reward, POP, { Position = body.Position + Vector3.new(0, 5, 0) }):Play()
	TweenService:Create(lid, QUICK, { CFrame = lidOpen }):Play()

	task.delay(RESULT_SECONDS, function()
		if thisOpen == latestOpen then -- a newer open keeps the crate open
			result.Visible = false
			reward.Transparency = 1
			TweenService:Create(lid, QUICK, { CFrame = lidClosed }):Play()
		end
	end)
end)

gui.Parent = player:WaitForChild("PlayerGui")
StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false) -- the odds panel sits there
