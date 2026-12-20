--!strict
-- LootOdds: weighted loot tables whose displayed odds always match the real roll.

local LootOdds = {}
LootOdds.__index = LootOdds

export type Entry = {
	id: string,
	weight: number,
	rare: boolean?, -- affected by luck, and guaranteed by pity
}

export type Options = {
	pityAfter: number?, -- after this many misses in a row, the next roll is rare
	random: (() -> number)?, -- returns a number in [0, 1); defaults to math.random
}

export type State = {
	luck: number?, -- multiplies the weight of rare entries; defaults to 1
	misses: number?, -- rolls since the last rare; defaults to 0
}

export type Odds = {
	id: string,
	chance: number, -- 0 to 1
	text: string, -- for example "2.5%"
}

type Fields = {
	entries: { Entry },
	pityAfter: number?,
	random: () -> number,
}

export type LootTable = typeof(setmetatable({} :: Fields, LootOdds))

local function isPositive(value: unknown): boolean
	return type(value) == "number" and value > 0 and value < math.huge
end

-- Adds decimals until rounding is off by at most 1%, so a tiny chance never
-- shows as "0%" and a near-certain one never shows as "100%".
local function formatChance(chance: number): string
	local percent = chance * 100
	local tolerance = math.min(percent, 100 - percent) * 0.01
	local text = ""
	for decimals = 2, 10 do
		text = string.format("%." .. decimals .. "f", percent)
		if math.abs((tonumber(text) :: number) - percent) <= tolerance then
			break
		end
	end
	return (text:gsub("0+$", ""):gsub("%.$", "")) .. "%"
end

-- The single source of truth for both roll() and getOdds().
local function getWeights(self: LootTable, state: State?): ({ number }, number)
	local luck = if state and state.luck ~= nil then state.luck else 1
	local misses = if state and state.misses ~= nil then state.misses else 0
	assert(isPositive(luck), "luck must be a positive number")
	assert(
		type(misses) == "number" and misses >= 0 and misses < math.huge and misses % 1 == 0,
		"misses must be a whole number, 0 or more"
	)

	local pityActive = self.pityAfter ~= nil and misses >= self.pityAfter
	local weights: { number } = table.create(#self.entries)
	local total = 0
	for index, entry in self.entries do
		local weight = entry.weight
		if entry.rare then
			weight *= luck
		elseif pityActive then
			weight = 0
		end
		weights[index] = weight
		total += weight
	end
	assert(isPositive(total), "weights are too large or too small")
	return weights, total
end

function LootOdds.new(entries: { Entry }, options: Options?): LootTable
	assert(#entries > 0, "a loot table needs at least one entry")

	local copy: { Entry } = table.create(#entries)
	local seen: { [string]: boolean } = {}
	local hasRare = false
	for index, entry in entries do
		assert(type(entry.id) == "string" and entry.id ~= "", "every entry needs an id")
		assert(not seen[entry.id], `duplicate entry id "{entry.id}"`)
		assert(isPositive(entry.weight), `weight of "{entry.id}" must be a positive number`)
		seen[entry.id] = true
		hasRare = hasRare or entry.rare == true
		copy[index] = { id = entry.id, weight = entry.weight, rare = entry.rare == true }
	end

	local pityAfter = if options then options.pityAfter else nil
	if pityAfter ~= nil then
		assert(isPositive(pityAfter) and pityAfter % 1 == 0, "pityAfter must be a whole number, 1 or more")
		assert(hasRare, "pityAfter needs at least one rare entry")
	end

	local random: () -> number = if options and options.random then options.random else function()
		return math.random()
	end
	local fields: Fields = { entries = copy, pityAfter = pityAfter, random = random }
	return setmetatable(fields, LootOdds)
end

-- Returns the winning id and the new miss count to save for the player.
function LootOdds.roll(self: LootTable, state: State?): (string, number)
	local weights, total = getWeights(self, state)
	local pick = self.random() * total
	local winner = 0
	for index, weight in weights do
		if weight > 0 then
			winner = index -- floating-point leftovers fall to the last possible entry
			if pick < weight then
				break
			end
			pick -= weight
		end
	end

	local entry = self.entries[winner]
	local misses = if state and state.misses then state.misses else 0
	return entry.id, if entry.rare then 0 else misses + 1
end

-- Returns every entry's chance on the next roll, in the order you listed them.
function LootOdds.getOdds(self: LootTable, state: State?): { Odds }
	local weights, total = getWeights(self, state)
	local odds: { Odds } = table.create(#weights)
	for index, weight in weights do
		local chance = weight / total
		odds[index] = { id = self.entries[index].id, chance = chance, text = formatChance(chance) }
	end
	return odds
end

return LootOdds
