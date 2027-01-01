--!strict
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")

local Config = require(script.Parent.DataConfig)
local Store = DataStoreService:GetDataStore(Config.StoreName)

local PlayerDataService = {}
local activeSessions: {[Player]: {Key: string, Data: {[string]: any}}} = {}
local serverId = game.JobId ~= "" and game.JobId or ("Studio-" .. HttpService:GenerateGUID(false))

local function deepCopy(value: any): any
    if type(value) ~= "table" then
        return value
    end
    local copy = {}
    for key, child in pairs(value) do
        copy[key] = deepCopy(child)
    end
    return copy
end

local function normalizeData(raw: any): {[string]: any}
    local data = deepCopy(Config.DefaultData)
    if type(raw) ~= "table" then
        return data
    end

    if type(raw.Coins) == "number" and raw.Coins == raw.Coins then
        data.Coins = math.max(0, math.floor(raw.Coins))
    end
    if type(raw.Level) == "number" and raw.Level == raw.Level then
        data.Level = math.max(1, math.floor(raw.Level))
    end
    if type(raw.Inventory) == "table" then
        data.Inventory = deepCopy(raw.Inventory)
    end
    return data
end

local function callWithRetries(callback: () -> any): (boolean, any)
    local lastError: any = nil
    for attempt = 1, Config.RetryCount do
        local ok, result = pcall(callback)
        if ok then
            return true, result
        end
        lastError = result
        if attempt < Config.RetryCount then
            task.wait(Config.RetryDelaySeconds * attempt)
        end
    end
    warn("[PlayerDataService] DataStore request failed:", lastError)
    return false, lastError
end

local function keyFor(player: Player): string
    return "Player_" .. tostring(player.UserId)
end

function PlayerDataService.Load(player: Player): boolean
    if activeSessions[player] then
        return true
    end

    local key = keyFor(player)
    for attempt = 1, Config.RetryCount do
        local ok, record = callWithRetries(function()
            return Store:UpdateAsync(key, function(oldRecord)
                local old = type(oldRecord) == "table" and oldRecord or {}
                local oldSession = old.Session
                local now = os.time()

                if type(oldSession) == "table"
                    and type(oldSession.ExpiresAt) == "number"
                    and oldSession.ExpiresAt > now
                    and oldSession.JobId ~= serverId then
                    return nil -- A different live server owns this player's session.
                end

                return {
                    Data = normalizeData(old.Data),
                    Session = {
                        JobId = serverId,
                        ExpiresAt = now + Config.SessionLeaseSeconds,
                    },
                }
            end)
        end)

        if ok and type(record) == "table" and type(record.Session) == "table"
            and record.Session.JobId == serverId then
            activeSessions[player] = {
                Key = key,
                Data = normalizeData(record.Data),
            }
            player:SetAttribute("DataLoaded", true)
            return true
        end

        if attempt < Config.RetryCount then
            task.wait(2)
        end
    end

    return false
end

function PlayerDataService.Get(player: Player): {[string]: any}?
    local session = activeSessions[player]
    return session and session.Data or nil
end

function PlayerDataService.Save(player: Player, releaseSession: boolean?): boolean
    local session = activeSessions[player]
    if not session then
        return true
    end

    local snapshot = deepCopy(session.Data)
    local shouldRelease = releaseSession == true
    local ok, updatedRecord = callWithRetries(function()
        return Store:UpdateAsync(session.Key, function(current)
            if type(current) ~= "table" or type(current.Session) ~= "table"
                or current.Session.JobId ~= serverId then
                return nil -- Do not overwrite data if this server no longer owns the lease.
            end

            local nextRecord = { Data = snapshot }
            if not shouldRelease then
                nextRecord.Session = {
                    JobId = serverId,
                    ExpiresAt = os.time() + Config.SessionLeaseSeconds,
                }
            end
            return nextRecord
        end)
    end)

    if ok and type(updatedRecord) == "table" then
        if shouldRelease then
            activeSessions[player] = nil
            player:SetAttribute("DataLoaded", false)
        end
        return true
    end

    warn(string.format("[PlayerDataService] Could not save data for %s (%d).", player.Name, player.UserId))
    return false
end

function PlayerDataService.ReleaseAll(): boolean
    local allSaved = true
    for player in pairs(activeSessions) do
        if not PlayerDataService.Save(player, true) then
            allSaved = false
        end
    end
    return allSaved
end

return PlayerDataService
