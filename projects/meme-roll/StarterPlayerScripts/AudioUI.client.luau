--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local mixer = require(ReplicatedStorage.AudioMixer)
local gui = Players.LocalPlayer:WaitForChild("PlayerGui")
local menus: {[string]: boolean} = {WikiModal=true,HelpModal=true,CoinShopModal=true,BoostShopModal=true,PaidRoulette=true,AudioPanel=true}
local hooks: {[Instance]: {RBXScriptConnection}} = {}
local function watch(obj: Instance)
	if hooks[obj] then return end
	local list: {RBXScriptConnection} = {}
	if obj:IsA("GuiButton") and not menus[obj.Name] then
		table.insert(list,obj.MouseEnter:Connect(function() mixer.play("Hover") end))
		table.insert(list,obj.Activated:Connect(function() mixer.play("Click") end))
	end
	if obj:IsA("GuiObject") and menus[obj.Name] then
		table.insert(list,obj:GetPropertyChangedSignal("Visible"):Connect(function()
			mixer.play(if obj.Visible then "Open" else "Close")
		end))
	end
	if #list > 0 then hooks[obj] = list end
end
local function forget(obj: Instance)
	local list = hooks[obj]
	if list then for _, c in list do c:Disconnect() end; hooks[obj] = nil end
end
local added, removed = gui.DescendantAdded:Connect(watch), gui.DescendantRemoving:Connect(forget)
for _, obj in gui:GetDescendants() do watch(obj) end
local network = ReplicatedStorage:WaitForChild("AnimeDraftDuel")
local feedback: {RBXScriptConnection} = {}
local function listen(obj: Instance)
	if not obj:IsA("RemoteEvent") then return end
	if obj.Name == "CoinShopFeedback" or obj.Name == "BoostFeedback" then
		table.insert(feedback,obj.OnClientEvent:Connect(function(_, success: boolean?)
			mixer.play(if success == true then "Purchase" else "Error")
		end))
	elseif obj.Name == "ChairShopUpdate" then
		table.insert(feedback,obj.OnClientEvent:Connect(function(_, _, cue: string?)
			if cue == "Purchase" or cue == "Error" then mixer.play(cue) end
		end))
	end
end
local remoteAdded = network.ChildAdded:Connect(listen)
for _, obj in network:GetChildren() do listen(obj) end
script.Destroying:Once(function()
	added:Disconnect(); removed:Disconnect(); remoteAdded:Disconnect()
	for obj in hooks do forget(obj) end
	for _, c in feedback do c:Disconnect() end
end)
