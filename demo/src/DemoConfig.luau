--!strict
-- Shared by the server (which rolls) and the client (which shows the odds).
return {
	ENTRIES = {
		{ id = "Pebble", weight = 60 },
		{ id = "Seashell", weight = 28 },
		{ id = "Amethyst", weight = 10 },
		{ id = "Dragon Egg", weight = 2, rare = true },
	},
	COLORS = {
		["Pebble"] = Color3.fromRGB(176, 184, 196),
		["Seashell"] = Color3.fromRGB(255, 173, 148),
		["Amethyst"] = Color3.fromRGB(180, 120, 255),
		["Dragon Egg"] = Color3.fromRGB(255, 200, 60),
	} :: { [string]: Color3 },
	RARE_NAME = "Dragon Egg",
	PITY_AFTER = 19, -- 19 misses in a row, so the 20th open is guaranteed
	LUCK_STEPS = { 1, 2, 5 },
	OPEN_COOLDOWN = 0.5,
}
