local MarketplaceService = game:GetService("MarketplaceService")
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Packages = ReplicatedStorage.Packages
local Config = ReplicatedStorage.Config

local Knit = require(Packages.knit)
local Items = require(Config.Items)

local REVIVE_ID = 3240454557
local MORE_BAG_ID = 3240453943
local MORE_MONEY_ID = 3240459243

local X2_MONEY = 1106952110
local X25_BOAT_SPEED = 1106922080
local BEGINNER_WEAPONS = 1105677623

local ProductService = Knit.CreateService({
	Name = "ProductService",
    Client = {
        
    },

    productFunctions = {},
})

function ProductService:KnitInit()
    local purchaseHistoryStore = DataStoreService:GetDataStore("PurchaseHistory")

    self.productFunctions[REVIVE_ID] = function(_receipt, player)
        DeathService:AddRevive(player)
    end

    self.productFunctions[MORE_BAG_ID] = function(_receipt, player)
        BagService:AddBagCapacity(player)
    end

    self.productFunctions[X2_MONEY] = function(_receipt, player)
        CurrencyService:AddMultiplier(player, 2)
    end

    self.productFunctions[X25_BOAT_SPEED] = function(_receipt, player)
        BoatService:AddMultiplier(player)
    end

    local function processReceipt(receiptInfo)
        local playerProductKey = receiptInfo.PurchaseId
        local purchased = false
        local success, result, errorMessage
    
        success, errorMessage = pcall(function()
            purchased = purchaseHistoryStore:GetAsync(playerProductKey)
        end)
    
        if success and purchased then
            return Enum.ProductPurchaseDecision.PurchaseGranted
        elseif not success then
            error("Data store error:" .. errorMessage)
        end
    
        local purchaseSuccess, isPurchaseRecorded = pcall(function()
            return purchaseHistoryStore:UpdateAsync(playerProductKey, function(alreadyPurchased)
                if alreadyPurchased then
                    return true
                end
    
                local player = Players:GetPlayerByUserId(receiptInfo.PlayerId)
                if not player then
                    return nil
                end
    
                local handler = self.productFunctions[receiptInfo.ProductId]
                local isSuccess, isResult = pcall(handler, receiptInfo, player)
          
                if not isSuccess or not isResult then
                    error("Failed to process a product purchase for ProductId: " .. tostring(receiptInfo.ProductId) .. " Player: " .. tostring(player) .. " Error: " .. tostring(isResult))
                    return nil
                end
    
                return true
            end)
        end)
    
        if not purchaseSuccess then
            error("Failed to process receipt due to data store error.")
            return Enum.ProductPurchaseDecision.NotProcessedYet
        elseif isPurchaseRecorded == nil then
            return Enum.ProductPurchaseDecision.NotProcessedYet
        else
            return Enum.ProductPurchaseDecision.PurchaseGranted
        end
    end

    local function playerAdded(player)
        local success, result = pcall(function()
            return MarketplaceService:UserOwnsGamePassAsync(player.UserId, X2_MONEY)
        end)
        
        if success and result then
            CurrencyService:AddMultiplier(player, 2)
        else
            print("Player does not own game pass")
        end

        local success, result = pcall(function()
            return MarketplaceService:UserOwnsGamePassAsync(player.UserId, X25_BOAT_SPEED)
        end)
        
        if success and result then
            BoatService:AddMultiplier(player)
        else
            print("Player does not own game pass")
        end        
    end
    local function playerRemoving(player)

    end

    for _, player in Players:GetPlayers() do
        task.spawn(playerAdded, player)
    end
    Players.PlayerAdded:Connect(playerAdded)
    Players.PlayerRemoving:Connect(playerRemoving)
    MarketplaceService.ProcessReceipt = processReceipt

    if RunService:IsStudio() then
        MarketplaceService.PromptProductPurchaseFinished:Connect(function(userId, productId, isPurchased)
            if not isPurchased then
                return
            end
    
            local player = Players:GetPlayerByUserId(userId)
    
            if productId == MORE_BAG_ID then
                -- self.productFunctions[MORE_BAG_ID]({}, player)
            end
        end)
    end
end

function ProductService:KnitStart()
    DeathService = Knit.GetService("DeathService")
    BagService = Knit.GetService("BagService")
    CurrencyService = Knit.GetService("CurrencyService")
    BoatService = Knit.GetService("BoatService")
end

return ProductService