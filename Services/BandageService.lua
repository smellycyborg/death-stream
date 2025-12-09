local MessagingService = game:GetService("MessagingService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Packages = ReplicatedStorage.Packages
local Config = ReplicatedStorage.Config

local Knit = require(Packages.knit)
local Items = require(Config.Items)

local BandageService = Knit.CreateService({
	Name = "BandageService",
    Client = {
        UpdateBandages = Knit.CreateSignal(),
    },

    BandagesPerPlayer = {},
})

function BandageService:KnitInit()
    local function playerAdded(player)
        
    end
    local function playerRemoving(player)
        
    end

    for _, player in Players:GetPlayers() do
        task.spawn(playerAdded, player)
    end
    Players.PlayerAdded:Connect(playerAdded)
    Players.PlayerRemoving:Connect(playerRemoving)
end

function BandageService:KnitStart()
    AudioService = Knit.GetService("AudioService")
end

function BandageService:AddBandages(player, amount)
    if not self.BandagesPerPlayer[player] then
        self.BandagesPerPlayer[player] = 0
    end

    self.BandagesPerPlayer[player] += amount

    self.Client.UpdateBandages:Fire(player, self.BandagesPerPlayer[player])
end

function BandageService:RemoveBandages(player, amount)
    if not self.BandagesPerPlayer[player] then
        return
    end

    self.BandagesPerPlayer[player] -= amount

    self.Client.UpdateBandages:Fire(player, self.BandagesPerPlayer[player])
end

function BandageService:HealPlayer(player)
    local character = player.Character
    if not character then
        return
    end

    local humanoid = character:FindFirstChild("Humanoid")
    if not humanoid then
        return
    end

    humanoid.Health += 27
    AudioService:PlaySoundEffectForPlayer(player, "Bandages")
end

function BandageService.Client:HealPlayer(player)
    return self.Server:HealPlayer(player)
end

return BandageService