--!strict
local Players = game:GetService("Players")
local ServerScriptService = game:GetService("ServerScriptService")

local PlayerDataFolder = ServerScriptService:WaitForChild("PlayerData")
local PlayerDataService = require(PlayerDataFolder:WaitForChild("PlayerDataService"))
local Config = require(PlayerDataFolder:WaitForChild("DataConfig"))

local function onPlayerAdded(player: Player)
    local loaded = PlayerDataService.Load(player)
    if not loaded then
        player:Kick("Your data could not be loaded safely. Please rejoin in a moment.")
    end
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in Players:GetPlayers() do
    task.spawn(onPlayerAdded, player)
end

Players.PlayerRemoving:Connect(function(player)
    PlayerDataService.Save(player, true)
end)

task.spawn(function()
    while true do
        task.wait(Config.AutoSaveInterval)
        for _, player in Players:GetPlayers() do
            task.spawn(PlayerDataService.Save, player, false)
        end
    end
end)

game:BindToClose(function()
    local pending = 0
    for _, player in Players:GetPlayers() do
        pending += 1
        task.spawn(function()
            PlayerDataService.Save(player, true)
            pending -= 1
        end)
    end

    local deadline = os.clock() + 25
    while pending > 0 and os.clock() < deadline do
        task.wait(0.1)
    end
end)
