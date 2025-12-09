local BadgeService = game:GetService("BadgeService")
local HttpService = game:GetService("HttpService")
local MessagingService = game:GetService("MessagingService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local StarterPack = game:GetService("StarterPack")

local Packages = ReplicatedStorage.Packages
local Config = ReplicatedStorage.Config
local Tools = ReplicatedStorage.Tools

local Knit = require(Packages.knit)
local Items = require(Config.Items)

local StoreService = Knit.CreateService({
	Name = "StoreService",
    Client = {
        SpawnItem = Knit.CreateSignal(),
        AddTool = Knit.CreateSignal(),
        UpdateWallets = Knit.CreateSignal(),
    },

    ItemsPerPlayer = {},
    IsPurchasing = {},
})

function StoreService:KnitInit()
    self._getItemTypeByName = function(name)
        for key, tab in Items do
            for _index, info in tab do
                if info.name == name then
                    return key
                end
            end
        end
    end

    local function playerAdded(player)
        self.ItemsPerPlayer[player] = {}
    end
    local function playerRemoving(player)
        if self.ItemsPerPlayer[player] then
            self.ItemsPerPlayer[player] = nil
        end
    end

    for _, player in Players:GetPlayers() do
        task.spawn(playerAdded, player)
    end
    Players.PlayerAdded:Connect(playerAdded)
    Players.PlayerRemoving:Connect(playerRemoving)
end

function StoreService:KnitStart()
    CurrencyService = Knit.GetService("CurrencyService")
    AmmoService = Knit.GetService("AmmoService")
    AudioService = Knit.GetService("AudioService")
    BagService = Knit.GetService("BagService")
    BandageService = Knit.GetService("BandageService")
    TutorialService = Knit.GetService("TutorialService")
end

function StoreService:BuyItem(player, itemName)
    if table.find(self.IsPurchasing, player) then
        return
    end

    local character = player.Character
    if not character then
        return
    end

    table.insert(self.IsPurchasing, player)

    local function _getItemInfo(name)
        for _key, tab in Items do
            for _index, info in tab do
                if info.name == name then
                    return info
                end
            end
        end
    end

    local itemInfo = _getItemInfo(itemName)

    local price = itemInfo.price
    local currency = CurrencyService:GetCurrency(player)
    if currency < price then
        AudioService:PlaySoundEffectForPlayer(player, "Fail")
        table.remove(self.IsPurchasing, table.find(self.IsPurchasing, player))
        
        return false
    end

    local name = itemInfo.name

    local itemType = self._getItemTypeByName(name)

    if itemType == "Fuel" then
        TutorialService:TaskCompleted("COAL")
        
        BagService.Client.SpawnWorldItem:FireAll(name, player.UserId, HttpService:GenerateGUID())
    elseif itemType == "Ammo" then
        local ammoKey
        local amount = itemInfo.amount

        if name == "ShotgunAmmo" then
            ammoKey = "SawedOffShotgun"
        elseif name == "RifleAmmo" then
            ammoKey = "HandRifle"
        elseif name == "GatAmmo" then
            ammoKey = "Gat"
        end

        AmmoService:AddAmmo(player, ammoKey, amount)
    elseif itemType == "Health" then
        local foundTool = character:FindFirstChild(itemName) or player.Backpack:FindFirstChild(itemName)
        if not foundTool then
            local tool = Tools:FindFirstChild(name):Clone()
            tool.Parent = player.Backpack
        end

        BandageService:AddBandages(player, 1)
    elseif itemType == "Weapons" then
        local foundTool = character:FindFirstChild(itemName) or player.Backpack:FindFirstChild(itemName)
        if itemName == "Tnt" then
            local tnt = player:FindFirstChild("Tnt")
            if not tnt then
                tnt = Instance.new("IntValue")
                tnt.Name = "Tnt"
                tnt.Value = 1
                tnt.Parent = player
            else
                player:FindFirstChild("Tnt").Value += 1
            end

            CurrencyService:RemoveCurrency(player, price)
            AudioService:PlaySoundEffectForPlayer(player, "TntPurchased")
        end
        
        if foundTool then
            table.remove(self.IsPurchasing, table.find(self.IsPurchasing, player))

            return
        end
        -- self.Client.AddTool:Fire(player, itemInfo)
        if name == "HandRifle" or name == "SawedOffShotgun" then
            AudioService:PlaySoundEffectForPlayer(player, "WeaponAdded")
        elseif name == "Samurai" then
            AudioService:PlaySoundEffectForPlayer(player, "SwordPurchased")
        elseif name == "Gat" then
            AudioService:PlaySoundEffectForPlayer(player, "PistolPurchased")
        elseif name == "Tnt" then
            AudioService:PlaySoundEffectForPlayer(player, "TntPurchased")
        end

        local tool = Tools:FindFirstChild(name):Clone()
        tool.Parent = player:WaitForChild("Backpack")
    elseif itemType == "Tools" then
        local foundTool = character:FindFirstChild(itemName) or player.Backpack:FindFirstChild(itemName)
        if not foundTool then
            local tool = Tools:FindFirstChild(name):Clone()
            tool.Parent = player:WaitForChild("Backpack")
        elseif foundTool then
            return
        end
    end

    -- warn("Succesfully purchased item.  Should be in player's backpack.")

    CurrencyService:RemoveCurrency(player, price)

    table.remove(self.IsPurchasing, table.find(self.IsPurchasing, player))
    
    return true
end

function StoreService:UpdateWalletsBro()
    self.Client.UpdateWallets:FireAll()
end

function StoreService.Client:UpdateWalletsBro()
    return self.Server:UpdateWalletsBro()
end

function StoreService.Client:BuyItem(player, itemInfo)
    return self.Server:BuyItem(player, itemInfo)
end

return StoreService