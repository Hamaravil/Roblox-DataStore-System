--!strict
-- Optional example. Keep all value changes on the server.
local Players = game:GetService("Players")
local ServerScriptService = game:GetService("ServerScriptService")
local DataService = require(ServerScriptService.PlayerData.PlayerDataService)

local function setup(player: Player)
    if not player:GetAttribute("DataLoaded") then
        player:GetAttributeChangedSignal("DataLoaded"):Wait()
    end
    local data = DataService.Get(player)
    if not data then
        return
    end

    local leaderstats = Instance.new("Folder")
    leaderstats.Name = "leaderstats"
    leaderstats.Parent = player

    local coins = Instance.new("IntValue")
    coins.Name = "Coins"
    coins.Value = data.Coins
    coins.Parent = leaderstats

    coins.Changed:Connect(function(value)
        data.Coins = math.max(0, value)
    end)
end

Players.PlayerAdded:Connect(setup)
for _, player in Players:GetPlayers() do
    task.spawn(setup, player)
end
