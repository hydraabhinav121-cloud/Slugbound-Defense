local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local HttpService = game:GetService("HttpService")

local Root = ReplicatedStorage:WaitForChild("Slugbound")
local Shared = Root:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("GameConfig"))
local Units = require(Shared:WaitForChild("UnitConfig"))
local Data = require(script.Parent:WaitForChild("PlayerDataService"))

local Remotes = Root:FindFirstChild("Remotes") or Instance.new("Folder")
Remotes.Name = "Remotes"
Remotes.Parent = Root
local Request = Remotes:FindFirstChild("Request") or Instance.new("RemoteFunction")
Request.Name = "Request"; Request.Parent = Remotes
local StateUpdate = Remotes:FindFirstChild("StateUpdate") or Instance.new("RemoteEvent")
StateUpdate.Name = "StateUpdate"; StateUpdate.Parent = Remotes
local Notice = Remotes:FindFirstChild("Notice") or Instance.new("RemoteEvent")
Notice.Name = "Notice"; Notice.Parent = Remotes

local function notify(player,msg) Notice:FireClient(player,tostring(msg)) end
local function getData(player) return Data.Get(player) end
local function sync(player)
	local d=getData(player); if not d then return end
	StateUpdate:FireClient(player,{
		Coins=d.Coins,Gems=d.Gems,XP=d.XP,Level=d.Level,ElementalCrystals=d.ElementalCrystals,
		EvolutionCores=d.EvolutionCores,DivineFragments=d.DivineFragments,
		Units=d.Units,Equipped=d.Equipped,Pity=d.Pity,Mode=d.Mode,Wins=d.Wins,
		Wave=workspace:GetAttribute("CurrentWave") or 0,
		BaseHealth=workspace:GetAttribute("BaseHealth") or Config.BaseHealth,
	})
end

-- The server creates a simple playable arena if the map builder has not created one.
local map=workspace:FindFirstChild("SlugboundMap")
if not map then map=Instance.new("Folder"); map.Name="SlugboundMap"; map.Parent=workspace end
local function part(name,size,pos,color,parent)
	local p=parent:FindFirstChild(name)
	if not p then
		p=Instance.new("Part"); p.Name=name; p.Size=size; p.Position=pos
		p.Anchored=true; p.TopSurface=Enum.SurfaceType.Smooth; p.BottomSurface=Enum.SurfaceType.Smooth
		p.Color=color; p.Parent=parent
	end
	return p
end
part("Battlefield",Vector3.new(160,2,110),Vector3.new(0,-1,0),Color3.fromRGB(85,145,75),map)
local pathFolder=map:FindFirstChild("EnemyPath") or Instance.new("Folder")
pathFolder.Name="EnemyPath"; pathFolder.Parent=map
local waypoints={
	Vector3.new(-50,2.5,-35),Vector3.new(-35,2.5,-17.5),Vector3.new(-10,2.5,0),
	Vector3.new(15,2.5,17.5),Vector3.new(37.5,2.5,35),Vector3.new(65,2.5,35)
}
for i,pos in ipairs(waypoints) do
	part("Path"..i,Vector3.new(12,1,12),Vector3.new(pos.X,0.1,pos.Z),Color3.fromRGB(190,165,105),pathFolder)
end
part("Enemy Spawn",Vector3.new(5,5,5),Vector3.new(-68,2.5,-35),Color3.fromRGB(80,40,100),map)
part("Defense Base",Vector3.new(12,5,12),Vector3.new(65,2.5,35),Color3.fromRGB(50,120,220),map)
local padsFolder=map:FindFirstChild("UnitPads") or Instance.new("Folder")
padsFolder.Name="UnitPads"; padsFolder.Parent=map
local padPositions={{-48,-17},{-48,-53},{-15,-17},{5,-17},{30,0},{48,17}}
for i,v in ipairs(padPositions) do
	part("Pad"..i,Vector3.new(9,1,9),Vector3.new(v[1],0.1,v[2]),Color3.fromRGB(70,110,125),padsFolder)
end
local enemies=workspace:FindFirstChild("SlugboundEnemies") or Instance.new("Folder")
enemies.Name="SlugboundEnemies"; enemies.Parent=workspace
local towers=workspace:FindFirstChild("SlugboundTowers") or Instance.new("Folder")
towers.Name="SlugboundTowers"; towers.Parent=workspace
workspace:SetAttribute("BaseHealth",workspace:GetAttribute("BaseHealth") or Config.BaseHealth)
workspace:SetAttribute("CurrentWave",workspace:GetAttribute("CurrentWave") or 0)

local placedByPlayer={}
local pendingTrades={}
local roundRunning=false
local random=Random.new()

local function rarityIndex(r)
	for i,v in ipairs(Config.RarityOrder) do if v==r then return i end end
	return 1
end
local function rollRarity(data)
	local forced
	if data.Pity.Divine>=Config.Pity.Divine-1 then forced="Divine"
	elseif data.Pity.Secret>=Config.Pity.Secret-1 then forced="Secret"
	elseif data.Pity.Mythic>=Config.Pity.Mythic-1 then forced="Mythic"
	elseif data.Pity.Legendary>=Config.Pity.Legendary-1 then forced="Legendary" end
	local rarity=forced
	if not rarity then
		local roll=random:NextNumber(0,100); local total=0
		for _,entry in ipairs(Config.RarityChance) do
			total+=entry.chance
			if roll<=total then rarity=entry.rarity; break end
		end
	end
	local idx=rarityIndex(rarity)
	for _,tier in ipairs({"Legendary","Mythic","Secret","Divine"}) do
		if idx>=rarityIndex(tier) then data.Pity[tier]=0 else data.Pity[tier]+=1 end
	end
	local choices={}
	for name,info in pairs(Units) do if info.Rarity==rarity then table.insert(choices,name) end end
	if #choices==0 then for name in pairs(Units) do table.insert(choices,name) end end
	return choices[random:NextInteger(1,#choices)],rarity
end

local function addXP(player,amount)
	local d=getData(player); if not d then return end
	d.XP+=amount
	while d.XP>=d.Level*100 do d.XP-=d.Level*100; d.Level+=1; d.Coins+=250 end
end

local function getPlaced(player)
	placedByPlayer[player]=placedByPlayer[player] or {}
	return placedByPlayer[player]
end

local function placeTower(player,unitName,padIndex)
	local d=getData(player); local info=Units[unitName]
	if not d or not info or type(padIndex)~="number" or padIndex%1~=0 or padIndex<1 or padIndex>#padPositions then return false,"Invalid placement." end
	local equipped=false
	for _,name in ipairs(d.Equipped) do if name==unitName then equipped=true end end
	if not equipped then return false,"Equip that unit first." end
	local placed=getPlaced(player)
	if #placed>=Config.MaxPlaced then return false,"Placement limit reached." end
	local pad=padsFolder:FindFirstChild("Pad"..padIndex)
	if not pad then return false,"Placement pad missing." end
	for _,tower in ipairs(towers:GetChildren()) do
		if tower:GetAttribute("PadIndex")==padIndex then return false,"That pad is occupied." end
	end
	local model=Instance.new("Part")
	model.Name=unitName.."Tower"; model.Shape=Enum.PartType.Cylinder
	model.Size=Vector3.new(4,3,4); model.CFrame=CFrame.new(pad.Position+Vector3.new(0,2,0))*CFrame.Angles(0,0,math.rad(90))
	model.Anchored=true; model.Material=Enum.Material.Neon; model.Color=info.Color; model.Parent=towers
	model:SetAttribute("OwnerUserId",player.UserId); model:SetAttribute("UnitName",unitName)
	model:SetAttribute("PadIndex",padIndex); model:SetAttribute("Damage",info.Damage)
	model:SetAttribute("Range",info.Range); model:SetAttribute("Cooldown",info.Cooldown)
	model:SetAttribute("LastAttack",0); model:SetAttribute("Upgrade",0)
	table.insert(placed,model)
	return true,"Placed "..unitName.."."
end

local function upgradeTower(player,padIndex)
	local d=getData(player)
	for _,tower in ipairs(towers:GetChildren()) do
		if tower:GetAttribute("PadIndex")==padIndex and tower:GetAttribute("OwnerUserId")==player.UserId then
			local level=tower:GetAttribute("Upgrade") or 0
			local cost=500*(level+1)
			if d.Coins<cost then return false,"Not enough coins. Upgrade costs "..cost.."." end
			d.Coins-=cost; tower:SetAttribute("Upgrade",level+1)
			tower:SetAttribute("Damage",math.floor((tower:GetAttribute("Damage") or 10)*1.45))
			tower:SetAttribute("Range",(tower:GetAttribute("Range") or 20)+2)
			return true,"Tower upgraded to level "..(level+2).."."
		end
	end
	return false,"You do not own a tower on that pad."
end

local function mergeUnit(player,name)
	local d=getData(player); if not d or not Units[name] then return false,"Unknown unit." end
	local count=d.Units[name] or 0
	local currentStage=d["Merge_"..name] or 0
	if currentStage>=4 then return false,"Already fully merged." end
	local required=Config.MergeCost[currentStage]
	if count<required then return false,"Need "..required.." total copies for the next merge." end
	d.Units[name]=count-required+1
	d["Merge_"..name]=currentStage+1
	return true,name.." reached Merge "..(currentStage+1).."."
end

local function evolveUnit(player,name,target)
	local d=getData(player); if not d or not Units[name] then return false,"Unknown unit." end
	local requirement=Config.Evolution[target]
	if not requirement then return false,"Invalid evolution." end
	local key="Evolution_"..name
	local current=d[key] or "Basic"
	if (target=="Awakened" and current~="Basic") or (target=="Ascended" and current~="Awakened") then return false,"Evolution must be unlocked in order." end
	if d.Level<requirement.level then return false,"Player level "..requirement.level.." required." end
	if d.Coins<requirement.coins or d.ElementalCrystals<requirement.crystals then return false,"Not enough coins or Elemental Crystals." end
	d.Coins-=requirement.coins; d.ElementalCrystals-=requirement.crystals; d[key]=target
	return true,name.." evolved to "..target.."."
end

local function handleTrade(sender,targetUserId,unitName,amount)
	local target=Players:GetPlayerByUserId(tonumber(targetUserId) or -1)
	local a=getData(sender); local b=target and getData(target)
	amount=math.floor(tonumber(amount) or 0)
	if not target or target==sender or not a or not b or not Units[unitName] or amount<1 then return false,"Invalid trade request." end
	if rarityIndex(Units[unitName].Rarity)<rarityIndex("Epic") then return false,"Only Epic and higher units can be traded." end
	if (a.Units[unitName] or 0)<amount then return false,"You do not have enough copies." end
\tif table.find(a.Equipped,unitName) then return false,"Unequip this unit before trading it." end
	local key=target.UserId
	pendingTrades[key]={from=sender.UserId,unit=unitName,amount=amount,expires=os.clock()+45}
	notify(target,sender.Name.." offers "..amount.." "..unitName..". Use the trade accept button in the UI.")
	return true,"Trade request sent. The other player must accept within 45 seconds."
end

local function acceptTrade(player)
	local offer=pendingTrades[player.UserId]
	if not offer or os.clock()>offer.expires then pendingTrades[player.UserId]=nil; return false,"No active trade request." end
	local sender=Players:GetPlayerByUserId(offer.from)
	local a=sender and getData(sender); local b=getData(player)
	if not sender or not a or not b or (a.Units[offer.unit] or 0)<offer.amount then pendingTrades[player.UserId]=nil; return false,"Trade expired or sender no longer has those units." end
	a.Units[offer.unit]-=offer.amount; b.Units[offer.unit]=(b.Units[offer.unit] or 0)+offer.amount
	pendingTrades[player.UserId]=nil
	sync(sender); sync(player)
	notify(sender,"Trade completed with "..player.Name..".")
	return true,"Trade completed."
end

Request.OnServerInvoke=function(player,action,args)
	args=args or {}
	local d=getData(player); if not d then return {ok=false,message="Your data is still loading."} end
	local ok,msg=false,"Unknown action."
	if action=="GetState" then sync(player); return {ok=true}
	elseif action=="Summon" then
		local currency=args.currency=="Gems" and "Gems" or "Coins"
		local amount=args.amount==10 and 10 or 1
		local cost=Config.SummonCosts[currency]*(amount==10 and 10 or 1)
		if d[currency]<cost then return {ok=false,message="Not enough "..currency.."."} end
		d[currency]-=cost
		local results={}
		for i=1,amount do local name,rarity=rollRarity(d); d.Units[name]=(d.Units[name] or 0)+1; table.insert(results,name.." ("..rarity..")") end
		ok=true; msg="Summoned: "..table.concat(results,", ")
	elseif action=="Equip" then
		local name=args.unit
		if not Units[name] or (d.Units[name] or 0)<1 then msg="You do not own that unit."
		else
			local found=table.find(d.Equipped,name)
			if found then table.remove(d.Equipped,found); ok=true; msg=name.." unequipped."
			elseif #d.Equipped>=Config.MaxEquipped then msg="Equip limit is "..Config.MaxEquipped.."."
			else table.insert(d.Equipped,name); ok=true; msg=name.." equipped." end
		end
	elseif action=="Place" then ok,msg=placeTower(player,args.unit,args.pad)
\telseif action=="PlaceAuto" then
\t\tlocal chosen=nil
\t\tfor i=1,#padPositions do
\t\t\tlocal occupied=false
\t\t\tfor _,tower in ipairs(towers:GetChildren()) do if tower:GetAttribute("PadIndex")==i then occupied=true end end
\t\t\tif not occupied then chosen=i; break end
\t\tend
\t\tif chosen then ok,msg=placeTower(player,args.unit,chosen) else msg="All placement pads are occupied." end
	elseif action=="UpgradeTower" then ok,msg=upgradeTower(player,args.pad)
	elseif action=="Merge" then ok,msg=mergeUnit(player,args.unit)
	elseif action=="Evolve" then ok,msg=evolveUnit(player,args.unit,args.target)
	elseif action=="SetMode" then
		if args.mode=="Story" or args.mode=="Infinite" then d.Mode=args.mode; ok=true; msg="Mode set to "..d.Mode.."." end
	elseif action=="TradeOffer" then ok,msg=handleTrade(player,args.targetUserId,args.unit,args.amount)
	elseif action=="TradeAccept" then ok,msg=acceptTrade(player)
	end
	sync(player)
	return {ok=ok,message=msg}
end

local function createEnemy(wave,index)
	local enemy=Instance.new("Part")
	enemy.Name="Wave"..wave.."_Enemy"..index; enemy.Shape=Enum.PartType.Ball
	enemy.Size=Vector3.new(3,3,3); enemy.Position=waypoints[1]; enemy.Anchored=true
	enemy.Material=Enum.Material.Neon; enemy.Color=Color3.fromRGB(170,80,210); enemy.Parent=enemies
	local hp=100+wave*35
	enemy:SetAttribute("Health",hp); enemy:SetAttribute("MaxHealth",hp)
	enemy:SetAttribute("Reward",25+wave*4)
	local gui=Instance.new("BillboardGui"); gui.Size=UDim2.fromOffset(90,18); gui.StudsOffset=Vector3.new(0,2.5,0); gui.AlwaysOnTop=true; gui.Parent=enemy
	local label=Instance.new("TextLabel"); label.Size=UDim2.fromScale(1,1); label.BackgroundTransparency=1
	label.TextColor3=Color3.new(1,1,1); label.TextStrokeTransparency=0.2; label.TextScaled=true; label.Parent=gui
	local function update() label.Text=tostring(math.max(0,math.floor(enemy:GetAttribute("Health") or 0))).." HP" end
	update()
	enemy:GetAttributeChangedSignal("Health"):Connect(function()
		update()
		if (enemy:GetAttribute("Health") or 0)<=0 and enemy.Parent then
			local reward=enemy:GetAttribute("Reward") or 0
			for _,plr in ipairs(Players:GetPlayers()) do local d=getData(plr); if d then d.Coins+=reward; addXP(plr,10+wave) end end
			enemy:Destroy()
		end
	end)
	task.spawn(function()
		for i=2,#waypoints do
			if not enemy.Parent then return end
			local goal=waypoints[i]
			local distance=(enemy.Position-goal).Magnitude
			local duration=distance/(Config.EnemySpeed+wave*0.12)
			local tween=TweenService:Create(enemy,TweenInfo.new(duration,Enum.EasingStyle.Linear),{Position=goal})
			tween:Play(); tween.Completed:Wait()
		end
		if enemy.Parent then
			local damage=Config.BaseDamage+math.floor(wave/3)*5
			local health=workspace:GetAttribute("BaseHealth") or Config.BaseHealth
			workspace:SetAttribute("BaseHealth",math.max(0,health-damage))
			enemy:Destroy()
		end
	end)
	return enemy
end

task.spawn(function()
	while true do
		task.wait(0.2)
		for _,tower in ipairs(towers:GetChildren()) do
			if tower:IsA("BasePart") then
				local now=os.clock(); local cooldown=tower:GetAttribute("Cooldown") or 1.5
				if now-(tower:GetAttribute("LastAttack") or 0)>=cooldown then
					local target,best=nil,tower:GetAttribute("Range") or 20
					for _,enemy in ipairs(enemies:GetChildren()) do
						if enemy:IsA("BasePart") then
							local dist=(enemy.Position-tower.Position).Magnitude
							if dist<=best and (enemy:GetAttribute("Health") or 0)>0 then target=enemy; best=dist end
						end
					end
					if target then
						tower:SetAttribute("LastAttack",now)
						target:SetAttribute("Health",(target:GetAttribute("Health") or 0)-(tower:GetAttribute("Damage") or 10))
					end
				end
			end
		end
	end
end)

task.spawn(function()
	task.wait(12)
	while true do
		if #Players:GetPlayers()==0 then task.wait(3)
		elseif roundRunning then task.wait(2)
		else
			roundRunning=true
			local mode="Story"
			local first=Players:GetPlayers()[1]; local firstData=first and getData(first)
			if firstData then mode=firstData.Mode end
			local maxWaves=mode=="Infinite" and math.huge or Config.StoryMaxWaves
			local wave=1
			workspace:SetAttribute("BaseHealth",Config.BaseHealth)
			while wave<=maxWaves and (workspace:GetAttribute("BaseHealth") or 0)>0 and #Players:GetPlayers()>0 do
				workspace:SetAttribute("CurrentWave",wave)
				for _,plr in ipairs(Players:GetPlayers()) do sync(plr) end
				local count=Config.EnemiesPerWave+(wave-1)*Config.WaveGrowth
				for i=1,count do
					if (workspace:GetAttribute("BaseHealth") or 0)<=0 then break end
					createEnemy(wave,i); task.wait(Config.EnemySpawnDelay)
				end
				repeat task.wait(1) until #enemies:GetChildren()==0 or (workspace:GetAttribute("BaseHealth") or 0)<=0 or #Players:GetPlayers()==0
				if (workspace:GetAttribute("BaseHealth") or 0)<=0 then break end
				for _,plr in ipairs(Players:GetPlayers()) do
					local d=getData(plr)
					if d then d.Coins+=100+wave*10; d.ElementalCrystals+=1; if wave%5==0 then d.EvolutionCores+=1 end; sync(plr) end
				end
				if mode=="Story" and wave>=Config.StoryMaxWaves then
					for _,plr in ipairs(Players:GetPlayers()) do local d=getData(plr); if d then d.Wins+=1; d.Gems+=100; notify(plr,"Story cleared! +100 Gems.") end end
					break
				end
				wave+=1; task.wait(Config.Intermission)
			end
			for _,enemy in ipairs(enemies:GetChildren()) do enemy:Destroy() end
			workspace:SetAttribute("CurrentWave",0)
			for _,plr in ipairs(Players:GetPlayers()) do sync(plr) end
			roundRunning=false; task.wait(8)
		end
	end
end)

Players.PlayerAdded:Connect(function(player)
	task.spawn(function()
		repeat task.wait(0.25) until getData(player) or not player.Parent
		if player.Parent then sync(player); notify(player,"Welcome to Slugbound Defense! Select a unit, equip it, then place it on an empty pad.") end
	end)
end)
Players.PlayerRemoving:Connect(function(player)
	for _,tower in ipairs(towers:GetChildren()) do if tower:GetAttribute("OwnerUserId")==player.UserId then tower:Destroy() end end
	placedByPlayer[player]=nil
end)
