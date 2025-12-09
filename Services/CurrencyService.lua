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

        local multiplier = Instance.new("IntValue", player)
        multiplier.Name = "MoneyMultiplier"
        multiplier.Value = 1

        local leaderstats = Instance.new("Folder", player)
        leaderstats.Name = "leaderstats"
        
        local money = Instance.new("IntValue", leaderstats)
        money.Name = "Money"
        money.Value = currency.Value

        if player.Name == "crockpoti" then
            self:AddCurrency(player, 1000)
        end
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
    self.CurrencyPerPlayer[player] += amount * player:FindFirstChild("MoneyMultiplier").Value

    player:FindFirstChild("Currency").Value = self.CurrencyPerPlayer[player]
    player:FindFirstChild("leaderstats"):FindFirstChild("Money").Value = self.CurrencyPerPlayer[player]

    self.Client.UpdateCurrency:Fire(player, self.CurrencyPerPlayer[player], amount)
    StoreService.Client.UpdateWallets:FireAll()
end

function CurrencyService:RemoveCurrency(player, amount)
    self.CurrencyPerPlayer[player] -= amount

    player:FindFirstChild("Currency").Value = self.CurrencyPerPlayer[player]
    player:FindFirstChild("leaderstats"):FindFirstChild("Money").Value = self.CurrencyPerPlayer[player]

    self.Client.UpdateCurrency:Fire(player, self.CurrencyPerPlayer[player], amount)
    StoreService.Client.UpdateWallets:FireAll()
end

function CurrencyService:AddMultiplier(player, amount)
    amount = if amount == 2 then 1 else amount
    player:FindFirstChild("MoneyMultiplier").Value += amount
end

return CurrencyService