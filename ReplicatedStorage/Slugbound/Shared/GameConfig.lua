local Config = {}

Config.DataStoreName = "SlugboundDefense_v1"
Config.StartCoins = 2500
Config.StartGems = 300
Config.MaxEquipped = 6
Config.MaxPlaced = 6
Config.Intermission = 8
Config.EnemiesPerWave = 5
Config.WaveGrowth = 2
Config.InfiniteMode = true
Config.StoryMaxWaves = 20
Config.BaseHealth = 1000
Config.EnemySpawnDelay = 1.4
Config.EnemySpeed = 8
Config.BaseDamage = 15
Config.SummonCosts = { Coins = 500, Gems = 100 }
Config.TenSummonCosts = { Coins = 5000, Gems = 1000 }
Config.Pity = { Legendary = 50, Mythic = 100, Secret = 200, Divine = 500 }
Config.RarityOrder = {"Common","Rare","Epic","Legendary","Mythic","Secret","Divine"}
Config.RarityChance = {
	{rarity="Common", chance=40},
	{rarity="Rare", chance=27},
	{rarity="Epic", chance=17},
	{rarity="Legendary", chance=9},
	{rarity="Mythic", chance=5},
	{rarity="Secret", chance=1.7},
	{rarity="Divine", chance=0.3},
}
Config.Evolution = {
	Awakened = {level=25, coins=5000, crystals=10},
	Ascended = {level=50, coins=15000, crystals=30},
}
-- Copies consumed at each merge stage: 3 + 3 + 4 + 5 = 15 total copies.\nConfig.MergeCost = {[0]=3,[1]=3,[2]=4,[3]=5}

return Config
