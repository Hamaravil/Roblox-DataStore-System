--!strict
-- Change StoreName when intentionally creating a new data version.
return {
    StoreName = "CommunityPlayerData_v1",
    AutoSaveInterval = 60,
    SessionLeaseSeconds = 180,
    RetryCount = 4,
    RetryDelaySeconds = 1,

    DefaultData = {
        Coins = 0,
        Level = 1,
        Inventory = {},
    },
}
