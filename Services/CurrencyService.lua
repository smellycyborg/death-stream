local MessagingService = game:GetService("MessagingService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Packages = ReplicatedStorage.Packages

local Knit = require(Packages.knit)

local CurrencyService = Knit.CreateService({
	Name = "CurrencyService",
    Client = {
        UpdateCurrency = Knit.CreateSignal(),
    },
    CurrencyPerPlayer = {},
})

function CurrencyService:KnitInit()
    local function playerAdded(player)
        self.CurrencyPerPlayer[player] = 20

        local currency = Instance.new("IntValue", player)
        currency.Name = "Currency"
        currency.Value = self.CurrencyPerPlayer[player]
    end
    local function playerRemoving(player)
        if self.CurrencyPerPlayer[player] then
            self.CurrencyPerPlayer[player] = nil
        end
    end

    for _, player in Players:GetPlayers() do
        task.spawn(playerAdded, player)
    end
    Players.PlayerAdded:Connect(playerAdded)
    Players.PlayerRemoving:Connect(playerRemoving)
end

function CurrencyService:KnitStart()
    StoreService = Knit.GetService("StoreService")
end

function CurrencyService:GetCurrency(player)
    return self.CurrencyPerPlayer[player] or 20
end

function CurrencyService:AddCurrency(player, amount)
    self.CurrencyPerPlayer[player] += amount

    player:FindFirstChild("Currency").Value = self.CurrencyPerPlayer[player]

    self.Client.UpdateCurrency:Fire(player, self.CurrencyPerPlayer[player], amount)
    StoreService.Client.UpdateWallets:FireAll()
end

function CurrencyService:RemoveCurrency(player, amount)
    self.CurrencyPerPlayer[player] -= amount

    player:FindFirstChild("Currency").Value = self.CurrencyPerPlayer[player]

    self.Client.UpdateCurrency:Fire(player, self.CurrencyPerPlayer[player], amount)
    StoreService.Client.UpdateWallets:FireAll()
end

return CurrencyService