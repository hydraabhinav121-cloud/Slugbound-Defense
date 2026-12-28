local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Slugbound"):WaitForChild("Shared"):WaitForChild("GameConfig"))

local Store = DataStoreService:GetDataStore(Config.DataStoreName)
local DataService = {}
local Cache = {}

local function fresh()
	return {
		Coins=Config.StartCoins, Gems=Config.StartGems, XP=0, Level=1,
		ElementalCrystals=0, EvolutionCores=0, DivineFragments=0,
		Units={Aqua=1}, Equipped={"Aqua"}, Pity={Legendary=0,Mythic=0,Secret=0,Divine=0},
		Mode="Story", Wins=0,
	}
end

local function sanitize(data)
	if type(data) ~= "table" then data=fresh() end
	local base=fresh()
	for k,v in pairs(base) do if data[k] == nil then data[k]=v end end
	if type(data.Units)~="table" then data.Units={} end
	if type(data.Equipped)~="table" then data.Equipped={"Aqua"} end
	if type(data.Pity)~="table" then data.Pity=base.Pity end
	for k,v in pairs(base.Pity) do if type(data.Pity[k])~="number" then data.Pity[k]=v end end
	return data
end

function DataService.Get(player)
	return Cache[player]
end

function DataService.Load(player)
	local key="u_"..player.UserId
	local ok,result=pcall(function() return Store:GetAsync(key) end)
	local data=sanitize(ok and result or nil)
	Cache[player]=data
	return data
end

function DataService.Save(player)
	local data=Cache[player]
	if not data then return false end
	local snapshot
	local okEncode,encoded=pcall(function() return game:GetService("HttpService"):JSONDecode(game:GetService("HttpService"):JSONEncode(data)) end)
	if not okEncode then warn("Could not serialize data for "..player.Name); return false end
	snapshot=encoded
	local ok,err=pcall(function()
		Store:UpdateAsync("u_"..player.UserId,function() return snapshot end)
	end)
	if not ok then warn("Save failed for "..player.Name..": "..tostring(err)) end
	return ok
end

function DataService.Remove(player)
	DataService.Save(player)
	Cache[player]=nil
end

Players.PlayerAdded:Connect(function(player) DataService.Load(player) end)
Players.PlayerRemoving:Connect(DataService.Remove)
game:BindToClose(function()
	for _,player in ipairs(Players:GetPlayers()) do DataService.Save(player) end
end)

task.spawn(function()
\twhile true do
\t\ttask.wait(60)
\t\tfor _,player in ipairs(Players:GetPlayers()) do DataService.Save(player) end
\tend
end)

return DataService
