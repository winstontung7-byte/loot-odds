--!strict
-- Put this in ServerScriptService, with LootOdds in ReplicatedStorage.
-- Say "/open" in chat to open a crate.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local LootOdds = require(ReplicatedStorage.LootOdds)

local crate = LootOdds.new({
	{ id = "Wooden Sword", weight = 80 },
	{ id = "Iron Sword", weight = 18 },
	{ id = "Dragon Blade", weight = 2, rare = true },
}, { pityAfter = 50 })

for _, item in crate:getOdds() do
	print(item.id, item.text)
end

local function onPlayerAdded(player: Player)
	local misses = 0 -- save this in your DataStore to keep pity between sessions
	player.Chatted:Connect(function(message)
		if message == "/open" then
			local id
			id, misses = crate:roll({ misses = misses })
			print(`{player.Name} won {id}`)
		end
	end)
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in Players:GetPlayers() do
	onPlayerAdded(player)
end
