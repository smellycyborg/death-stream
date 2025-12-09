local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Packages = ReplicatedStorage.Packages
local Config = ReplicatedStorage.Config

local Knit = require(Packages.knit)
local Items = require(Config.Items)

local AmmoService = Knit.CreateService({
	Name = "AmmoService",
    Client = {
        UpdateAmmo = Knit.CreateSignal(),
    },

    AmmoPerPlayer = {},
}) 

function AmmoService:KnitInit()
    local function playerAdded(player)
        self.AmmoPerPlayer[player] = {}

        for index, tab in Items["Weapons"] do
            local key = tab.name
            self.AmmoPerPlayer[player][key] = 7

            self.Client.UpdateAmmo:Fire(player, self.AmmoPerPlayer[player])
        end
    end
    local function playerRemoving(player)
        if self.AmmoPerPlayer[player] then
            self.AmmoPerPlayer[player] = nil
        end
    end

    for _, player in Players:GetPlayers() do
        task.spawn(playerAdded, player)
    end
    Players.PlayerAdded:Connect(playerAdded)
    Players.PlayerRemoving:Connect(playerRemoving)
end

function AmmoService:KnitStart()
    AudioService = Knit.GetService("AudioService")
end

function AmmoService:GetAmmo(player, key)
    return self.AmmoPerPlayer[player][key] or 0
end

function AmmoService:AddAmmo(player, key, amount)
    self.AmmoPerPlayer[player][key] += amount

    AudioService:PlaySoundEffectForPlayer(player, "AmmoPurchased")
    self.Client.UpdateAmmo:Fire(player, self.AmmoPerPlayer[player])
end

function AmmoService:RemoveAmmo(player, key, amount)
    self.AmmoPerPlayer[player][key] -= amount

    self.Client.UpdateAmmo:Fire(player, self.AmmoPerPlayer[player])

    return self.AmmoPerPlayer[player][key]
end

function AmmoService.Client:GetAmmo(player, key)
    return self.Server:GetAmmo(player, key)
end

return AmmoService