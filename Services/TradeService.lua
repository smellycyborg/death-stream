local MessagingService = game:GetService("MessagingService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Packages = ReplicatedStorage.Packages
local Config = ReplicatedStorage.Config

local Knit = require(Packages.knit)
local Items = require(Config.Items)

local TradeService = Knit.CreateService({
	Name = "TradeService",
    Client = {
        SpawnModel = Knit.CreateSignal(),
        DestroyTradeItem = Knit.CreateSignal(),
    },

    hasTouched = {},
    pending = {},
    cache = {},
})

function TradeService:KnitInit()
    local TradeParts = Instance.new("Folder")
    TradeParts.Name = "TradeParts"
    TradeParts.Parent = workspace

    for _, model in workspace:GetChildren() do
        if model.Name == "TradePost" then
            for _, part in model:GetChildren() do
                if part.Name == "TradePart" then
                    local clone = part:Clone()
                    clone.Parent = TradeParts

                    clone.Touched:Connect(function(otherPart)
                        if not otherPart.Parent then
                            return
                        end

                        local instance = otherPart.Parent:IsA("Model") and otherPart.Parent or otherPart
                        if not instance or not instance:GetAttribute("LastPlayer") then
                            return
                        end

                        local player = Players:GetPlayerByUserId(instance:GetAttribute("LastPlayer"))
                        if not player then
                            return
                        elseif table.find(self.hasTouched, player) then
                            return
                        else
                            table.insert(self.hasTouched, player)
                        end

                        local tradeValue = instance:GetAttribute("TradeValue")
                        if not tradeValue then
                            table.remove(self.hasTouched, table.find(self.hasTouched, player))
                            return
                        end

                        instance:Destroy()

                        CurrencyService:AddCurrency(player, tradeValue)

                        table.remove(self.hasTouched, table.find(self.hasTouched, player))
                    end)
                end
            end
        end
    end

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

function TradeService:KnitStart()
    CurrencyService = Knit.GetService("CurrencyService")
    AudioService = Knit.GetService("AudioService")
    TutorialService = Knit.GetService("TutorialService")
end

function TradeService:StartTrade(player, lastPlayerId, uniqueKey, tradeValue)
    if table.find(self.cache, uniqueKey) then
        return
    end

    if not self.pending[uniqueKey] then
        self.pending[uniqueKey] = {}
    elseif table.find(self.pending[uniqueKey], player) then
        return
    end
    
    table.insert(self.pending[uniqueKey], player)

    if #self.pending[uniqueKey] >= 0.5 * #Players:GetChildren() then
        table.insert(self.cache, uniqueKey)

        TutorialService:TaskCompleted("GOLD")

        local playerTrading = Players:GetPlayerByUserId(lastPlayerId)
        CurrencyService:AddCurrency(playerTrading, tradeValue)
        AudioService:PlaySoundEffectForPlayer(playerTrading, "TradeSuccess")

        self.Client.DestroyTradeItem:FireAll(uniqueKey)

        self.pending[uniqueKey] = nil

        return true
    end
end

function TradeService.Client:StartTrade(player, lastPlayerId, uniqueKey, tradeValue)
    return self.Server:StartTrade(player, lastPlayerId, uniqueKey, tradeValue)
end

return TradeService