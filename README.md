# LootOdds

Weighted loot tables for Roblox crates, eggs and drops. The odds you show
players come from the same calculation as the roll, so they always match,
even with luck boosts and pity.

## Install

Create a ModuleScript named `LootOdds` in ReplicatedStorage and paste in
[`src/init.luau`](src/init.luau). With Rojo, point a path at the `src` folder.

## Use

```lua
local LootOdds = require(game.ReplicatedStorage.LootOdds)

local crate = LootOdds.new({
	{ id = "Wooden Sword", weight = 80 },
	{ id = "Iron Sword", weight = 18 },
	{ id = "Dragon Blade", weight = 2, rare = true },
}, { pityAfter = 50 })

-- Show the odds
for _, item in crate:getOdds({ luck = 2, misses = 10 }) do
	print(item.id, item.text)
end

-- Roll on the server, then save newMisses for the player
local id, newMisses = crate:roll({ luck = 2, misses = 10 })
```

- **weight**: how likely an entry is compared with the others. Weights don't need to add up to 100.
- **rare**: luck boosts these entries, and pity guarantees one of them.
- **luck**: multiplies the weight of rare entries. `2` doubles the weight, which is slightly less than double the chance.
- **pityAfter**: after this many rolls in a row without a rare, the next roll is a rare.

Always roll on the server. Pass `getOdds` the same luck and misses as `roll`.
For paid random items, also follow Roblox's current policy, including hiding
them from players with `ArePaidRandomItemsRestricted`. This module doesn't do that for you.

## Demo

Open [`demo/LootOddsDemo.rbxlx`](demo/LootOddsDemo.rbxlx) in Studio and press Play. Open the free crate and
change your luck at the orb to watch the odds and pity counter update.
After editing the files in `demo/src` or `src`, rebuild it with `bash demo/build.sh`.

## Test

In Studio, add `src/init.luau` and `tests/LootOdds.spec.luau` to ReplicatedStorage
as ModuleScripts named `LootOdds` and `LootOddsSpec`, then run this in the command bar:

```lua
print(require(game.ReplicatedStorage.LootOddsSpec)(require(game.ReplicatedStorage.LootOdds)), "checks passed")
```

## License

MIT
