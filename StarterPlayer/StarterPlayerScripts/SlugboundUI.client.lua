local Players=game:GetService("Players")
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local player=Players.LocalPlayer
local root=ReplicatedStorage:WaitForChild("Slugbound")
local remotes=root:WaitForChild("Remotes")
local request=remotes:WaitForChild("Request")
local stateEvent=remotes:WaitForChild("StateUpdate")
local notice=remotes:WaitForChild("Notice")
local units=require(root:WaitForChild("Shared"):WaitForChild("UnitConfig"))
local state={Units={},Equipped={},Mode="Story"}
local selectedUnit="Aqua"

local gui=Instance.new("ScreenGui")
gui.Name="SlugboundMobileUI"; gui.ResetOnSpawn=false; gui.Parent=player:WaitForChild("PlayerGui")
local panel=Instance.new("Frame"); panel.Name="Panel"; panel.Size=UDim2.new(0.92,0,0.82,0)
panel.Position=UDim2.new(0.04,0,0.09,0); panel.BackgroundColor3=Color3.fromRGB(20,24,34)
panel.BackgroundTransparency=0.08; panel.Parent=gui
local corner=Instance.new("UICorner"); corner.CornerRadius=UDim.new(0,14); corner.Parent=panel
local title=Instance.new("TextLabel"); title.Size=UDim2.new(1,-16,0,34); title.Position=UDim2.fromOffset(8,5)
title.BackgroundTransparency=1; title.Text="SLUGBOUND DEFENSE"; title.TextColor3=Color3.new(1,1,1)
title.Font=Enum.Font.GothamBold; title.TextScaled=true; title.Parent=panel
local stats=Instance.new("TextLabel"); stats.Size=UDim2.new(1,-16,0,28); stats.Position=UDim2.fromOffset(8,40)
stats.BackgroundTransparency=1; stats.TextColor3=Color3.fromRGB(220,230,245)
stats.Font=Enum.Font.Gotham; stats.TextScaled=true; stats.Parent=panel
local tradeTarget=Instance.new("TextBox"); tradeTarget.Size=UDim2.new(1,-16,0,24); tradeTarget.Position=UDim2.fromOffset(8,70)
tradeTarget.PlaceholderText="Trade: enter another player UserId, then press Enter"; tradeTarget.Text=""; tradeTarget.ClearTextOnFocus=false
tradeTarget.BackgroundColor3=Color3.fromRGB(42,50,66); tradeTarget.TextColor3=Color3.new(1,1,1); tradeTarget.Font=Enum.Font.Gotham; tradeTarget.TextScaled=true; tradeTarget.Parent=panel
local message=Instance.new("TextLabel"); message.Size=UDim2.new(1,-16,0,24); message.Position=UDim2.fromOffset(8,97)
message.BackgroundTransparency=1; message.TextColor3=Color3.fromRGB(255,220,120)
message.Font=Enum.Font.Gotham; message.TextScaled=true; message.Text="Choose a unit below."; message.Parent=panel
local scroll=Instance.new("ScrollingFrame"); scroll.Size=UDim2.new(1,-16,1,-245); scroll.Position=UDim2.fromOffset(8,128)
scroll.BackgroundColor3=Color3.fromRGB(29,35,48); scroll.BorderSizePixel=0; scroll.ScrollBarThickness=5
scroll.CanvasSize=UDim2.new(0,0,0,0); scroll.AutomaticCanvasSize=Enum.AutomaticSize.Y; scroll.Parent=panel
local list=Instance.new("UIListLayout"); list.Padding=UDim.new(0,5); list.SortOrder=Enum.SortOrder.LayoutOrder; list.Parent=scroll
local padding=Instance.new("UIPadding"); padding.PaddingTop=UDim.new(0,6); padding.PaddingBottom=UDim.new(0,6); padding.PaddingLeft=UDim.new(0,6); padding.PaddingRight=UDim.new(0,6); padding.Parent=scroll
local controls=Instance.new("Frame"); controls.Size=UDim2.new(1,-16,0,104); controls.Position=UDim2.new(0,8,1,-108)
controls.BackgroundTransparency=1; controls.Parent=panel
local grid=Instance.new("UIGridLayout"); grid.CellSize=UDim2.new(0.32,0,0,31); grid.CellPadding=UDim2.new(0.02,0,0,4); grid.Parent=controls

local function call(action,args)
	local ok,result=pcall(function() return request:InvokeServer(action,args or {}) end)
	if not ok then message.Text="Connection error. Try again."; return nil end
	if result and result.message then message.Text=result.message end
	return result
end
local function button(parent,text,callback)
	local b=Instance.new("TextButton"); b.Size=UDim2.new(1,0,0,38); b.BackgroundColor3=Color3.fromRGB(55,85,125)
	b.TextColor3=Color3.new(1,1,1); b.Text=text; b.Font=Enum.Font.GothamSemibold; b.TextScaled=true
	b.AutoButtonColor=true; b.Parent=parent
	local c=Instance.new("UICorner"); c.CornerRadius=UDim.new(0,7); c.Parent=b
	b.Activated:Connect(callback); return b
end
local function refreshUnits()
	for _,child in ipairs(scroll:GetChildren()) do if child:IsA("Frame") then child:Destroy() end end
	local names={}
	for name,count in pairs(state.Units or {}) do if count>0 then table.insert(names,name) end end
	table.sort(names,function(a,b)
		local order={Common=1,Rare=2,Epic=3,Legendary=4,Mythic=5,Secret=6,Divine=7}
		return (order[units[a].Rarity] or 0)>(order[units[b].Rarity] or 0)
	end)
	for _,name in ipairs(names) do
		local row=Instance.new("Frame"); row.Size=UDim2.new(1,-4,0,42); row.BackgroundColor3=Color3.fromRGB(40,48,64); row.Parent=scroll
		local c=Instance.new("UICorner"); c.CornerRadius=UDim.new(0,7); c.Parent=row
		local label=Instance.new("TextLabel"); label.Size=UDim2.new(0.47,0,1,0); label.Position=UDim2.fromOffset(7,0)
		label.BackgroundTransparency=1; label.TextXAlignment=Enum.TextXAlignment.Left; label.TextColor3=Color3.new(1,1,1)
		label.Font=Enum.Font.Gotham; label.TextScaled=true
		label.Text=name.." x"..state.Units[name].."  ["..units[name].Rarity.."]"; label.Parent=row
		local equip=Instance.new("TextButton"); equip.Size=UDim2.new(0.24,0,0.78,0); equip.Position=UDim2.new(0.49,0,0.11,0)
		equip.Text=table.find(state.Equipped or {},name) and "Unequip" or "Equip"
		equip.BackgroundColor3=Color3.fromRGB(55,115,90); equip.TextColor3=Color3.new(1,1,1); equip.Font=Enum.Font.GothamBold; equip.TextScaled=true; equip.Parent=row
		equip.Activated:Connect(function() selectedUnit=name; call("Equip",{unit=name}) end)
		local select=Instance.new("TextButton"); select.Size=UDim2.new(0.22,0,0.78,0); select.Position=UDim2.new(0.75,0,0.11,0)
		select.Text=selectedUnit==name and "Selected" or "Select"; select.BackgroundColor3=Color3.fromRGB(80,85,145)
		select.TextColor3=Color3.new(1,1,1); select.Font=Enum.Font.GothamBold; select.TextScaled=true; select.Parent=row
		select.Activated:Connect(function() selectedUnit=name; message.Text="Selected "..name..". Choose a pad below."; refreshUnits() end)
	end
end
local function refreshControls()
	for _,child in ipairs(controls:GetChildren()) do if child:IsA("TextButton") then child:Destroy() end end
	button(controls,"Summon 500C",function() call("Summon",{currency="Coins",amount=1}) end)
	button(controls,"10x Summon",function() call("Summon",{currency="Coins",amount=10}) end)
	button(controls,"Summon 100G",function() call("Summon",{currency="Gems",amount=1}) end)
	button(controls,"Mode: "..state.Mode,function() local mode=state.Mode=="Story" and "Infinite" or "Story"; call("SetMode",{mode=mode}) end)
	button(controls,"Merge Selected",function() call("Merge",{unit=selectedUnit}) end)
	button(controls,"Awaken",function() call("Evolve",{unit=selectedUnit,target="Awakened"}) end)
	button(controls,"Ascend",function() call("Evolve",{unit=selectedUnit,target="Ascended"}) end)
	button(controls,"Accept Trade",function() call("TradeAccept",{}) end)
	for i=1,6 do button(controls,"Place Pad "..i,function() call("Place",{unit=selectedUnit,pad=i}) end) end
end
stateEvent.OnClientEvent:Connect(function(newState)
	state=newState
	stats.Text="Coins "..tostring(state.Coins).." | Gems "..tostring(state.Gems).." | Lv "..tostring(state.Level).." | Wave "..tostring(state.Wave).." | Base "..tostring(state.BaseHealth)
	refreshUnits(); refreshControls()
end)
notice.OnClientEvent:Connect(function(msg) message.Text=tostring(msg) end)
tradeTarget.FocusLost:Connect(function(enterPressed)
\tif enterPressed and tradeTarget.Text~="" then
\t\tcall("TradeOffer",{targetUserId=tradeTarget.Text,unit=selectedUnit,amount=1})
\t\ttradeTarget.Text=""
\tend
end)
call("GetState",{})
