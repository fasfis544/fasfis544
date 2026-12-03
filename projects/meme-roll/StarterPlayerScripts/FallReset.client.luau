--!strict
-- Aviso visual cuando el jugador cae al vacio y vuelve al lobby.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local network = ReplicatedStorage:WaitForChild("AnimeDraftDuel")
local fallRemote = network:WaitForChild("FallRespawn")

local gui = Instance.new("ScreenGui")
gui.Name = "FallReset"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.DisplayOrder = 30
gui.Parent = player:WaitForChild("PlayerGui")

local shade = Instance.new("Frame")
shade.Name = "Shade"
shade.Size = UDim2.fromScale(1, 1)
shade.BackgroundColor3 = Color3.fromRGB(4, 6, 12)
shade.BackgroundTransparency = 1
shade.BorderSizePixel = 0
shade.ZIndex = 50
shade.Parent = gui

fallRemote.OnClientEvent:Connect(function()
	shade.BackgroundTransparency = 0
	TweenService:Create(shade, TweenInfo.new(0.5), { BackgroundTransparency = 1 }):Play()
end)
