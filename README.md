# Roblox DataStore System

A small server-side player-data template for Roblox experiences. It includes a session lease, retry handling, autosaving, shutdown saving, default-data normalization, and a simple API for other server scripts.

## Features

- Server-only data access through a ModuleScript.
- `UpdateAsync` session lease to reduce two-server write conflicts.
- Automatic saving and saving when a player leaves or the server closes.
- Retry handling with a short backoff.
- Versioned DataStore name and safe default-value normalization.
- Example leaderstats integration.

## Install in Roblox Studio

1. In `ServerScriptService`, create a folder named `PlayerData`.
2. Put `DataConfig.lua` and `PlayerDataService.lua` inside that folder as **ModuleScripts**.
3. Put `PlayerDataBootstrap.server.lua` directly inside `ServerScriptService` as a **Script**.
4. Copy `ExampleLeaderstats.server.lua` into `ServerScriptService` only if you want the example leaderstats.
5. Publish the experience. In **Game Settings → Security**, enable **Studio Access to API Services** only for a test experience when testing in Studio.

The `src` directory is already arranged for Rojo. You can also copy the files manually using the steps above.

## Use the API from another server script

```lua
local ServerScriptService = game:GetService("ServerScriptService")
local PlayerDataService = require(ServerScriptService.PlayerData.PlayerDataService)

local data = PlayerDataService.Get(player)
if data then
    data.Coins += 10 -- The service saves this table during its next save cycle.
end
```

Wait until the player's `DataLoaded` attribute is true before using their data:

```lua
if not player:GetAttribute("DataLoaded") then
    player:GetAttributeChangedSignal("DataLoaded"):Wait()
end
```

## Configuration

Edit `DataConfig.lua` to change the DataStore name, autosave interval, session lease duration, retry count, and default data. When changing the data shape, keep `NormalizeData` updated and consider incrementing the DataStore name (for example, `PlayerData_v2`) after planning a migration.

## Important notes

- This is a starter template, not a replacement for a mature profile-management library. Test it with multiple servers and realistic failure cases before using it in a live economy.
- Never let a LocalScript write player data. All currency and item changes must be validated on the server.
- Do not rename the DataStore casually. A new name starts a separate data namespace.
- DataStore calls can fail or be throttled. The bootstrap script kicks a player if their data cannot be loaded safely rather than starting them with unsaved defaults.
- The lease reduces overlapping sessions, but production games should monitor load/save failures and consider a battle-tested profile library for complex progression.
