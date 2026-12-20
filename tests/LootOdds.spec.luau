--!strict
-- Returns a function that takes the LootOdds module and errors on the first failure.

return function(LootOdds: any): number
	local passed = 0
	local function check(name: string, ok: boolean)
		assert(ok, "FAILED: " .. name)
		passed += 1
	end
	local function rejects(name: string, fn: () -> ())
		check(name, not pcall(fn))
	end

	local entries = {
		{ id = "Common", weight = 90 },
		{ id = "Legendary", weight = 10, rare = true },
	}
	local value = 0
	local crate = LootOdds.new(entries, {
		pityAfter = 3,
		random = function()
			return value
		end,
	})

	local odds = crate:getOdds()
	check("odds keep entry order", odds[1].id == "Common" and odds[2].id == "Legendary")
	check("odds text", odds[1].text == "90%" and odds[2].text == "10%")
	check("luck doubles rare weight", math.abs(crate:getOdds({ luck = 2 })[2].chance - 20 / 110) < 1e-9)

	local id, misses = crate:roll({ misses = 1 })
	check("low roll is common and adds a miss", id == "Common" and misses == 2)
	value = 0.9
	id, misses = crate:roll({ misses = 2 })
	check("boundary roll is legendary and resets misses", id == "Legendary" and misses == 0)

	value = 0
	check("no pity one roll early", crate:roll({ misses = 2 }) == "Common")
	check("pity guarantees a rare", crate:roll({ misses = 3 }) == "Legendary")
	local pityOdds = crate:getOdds({ misses = 3 })
	check("pity shows in odds", pityOdds[1].text == "0%" and pityOdds[2].text == "100%")

	local tiny = LootOdds.new({ { id = "A", weight = 999999 }, { id = "B", weight = 1 } }):getOdds()
	check("tiny chance is not 0%", tiny[2].text == "0.0001%")
	check("near-certain chance is not 100%", tiny[1].text == "99.9999%")

	entries[1].weight = 1
	check("table is safe from outside edits", crate:getOdds()[1].text == "90%")

	rejects("empty table", function() LootOdds.new({}) end)
	rejects("duplicate id", function() LootOdds.new({ { id = "A", weight = 1 }, { id = "A", weight = 1 } }) end)
	rejects("zero weight", function() LootOdds.new({ { id = "A", weight = 0 } }) end)
	rejects("NaN weight", function() LootOdds.new({ { id = "A", weight = 0 / 0 } }) end)
	rejects("pity without a rare", function() LootOdds.new({ { id = "A", weight = 1 } }, { pityAfter = 5 }) end)
	rejects("negative luck", function() crate:roll({ luck = -1 }) end)
	rejects("fractional misses", function() crate:roll({ misses = 1.5 }) end)

	-- 100,000 seeded rolls should land close to the displayed odds.
	local generator = Random.new(12345)
	local real = LootOdds.new({
		{ id = "Common", weight = 70 },
		{ id = "Rare", weight = 25 },
		{ id = "Legendary", weight = 5, rare = true },
	}, {
		random = function()
			return generator:NextNumber()
		end,
	})
	local counts: { [string]: number } = {}
	for _ = 1, 100000 do
		local won = real:roll({ luck = 2 })
		counts[won] = (counts[won] or 0) + 1
	end
	for _, item in real:getOdds({ luck = 2 }) do
		check("rolls match odds for " .. item.id, math.abs(counts[item.id] / 100000 - item.chance) < 0.01)
	end

	return passed
end
