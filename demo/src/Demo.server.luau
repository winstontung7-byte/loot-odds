--!strict
-- Rolls the crate. Clients never choose a result; they only trigger the prompts.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.DemoConfig)
local LootOdds = require(ReplicatedStorage.LootOdds)

local crateOpened = ReplicatedStorage.Remotes.CrateOpened
local cratePrompt = Workspace.Map.Crate.Body.OpenPrompt
local luckPrompt = Workspace.Map.LuckOrb.Orb.LuckPrompt

local crate = LootOdds.new(Config.ENTRIES, { pityAfter = Config.PITY_AFTER })
local lastOpened: { [Player]: number } = {}

local function getNumber(player: Player, name: string, default: number): number
	local value = player:GetAttribute(name)
	return if type(value) == "number" then value else default
end

local function onPlayerAdded(player: Player)
	player:SetAttribute("Luck", Config.LUCK_STEPS[1])
	player:SetAttribute("Misses", 0) -- a real game would load this from its DataStore
end

cratePrompt.Triggered:Connect(function(player: Player)
	local now = os.clock()
	local last = lastOpened[player]
	if last and now - last < Config.OPEN_COOLDOWN then
		return
	end
	lastOpened[player] = now

	local id, misses = crate:roll({
		luck = getNumber(player, "Luck", 1),
		misses = getNumber(player, "Misses", 0),
	})
	player:SetAttribute("Misses", misses)
	crateOpened:FireClient(player, id)
end)

luckPrompt.Triggered:Connect(function(player: Player)
	local index = table.find(Config.LUCK_STEPS, getNumber(player, "Luck", 1)) or 0
	player:SetAttribute("Luck", Config.LUCK_STEPS[index % #Config.LUCK_STEPS + 1])
end)

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in Players:GetPlayers() do
	onPlayerAdded(player)
end
Players.PlayerRemoving:Connect(function(player: Player)
	lastOpened[player] = nil
end)
