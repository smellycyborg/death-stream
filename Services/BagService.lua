local BadgeService = game:GetService("BadgeService")
local HttpService = game:GetService("HttpService")
local MessagingService = game:GetService("MessagingService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Packages = ReplicatedStorage.Packages
local Config = ReplicatedStorage.Config
local WorldItems = ReplicatedStorage.WorldItems

local Knit = require(Packages.knit)

local BAG_ITEMS = 100

local badgeIds = {
    EvilMonkey = 4091692127677597,
    Indian = 1461023573175309,
    EvilGirl = 3130078072931829,
}

local BagService = Knit.CreateService({
	Name = "BagService",
    Client = {
        UpdateBags = Knit.CreateSignal(),
        SpawnWorldItem = Knit.CreateSignal(),
        DestroyItem = Knit.CreateSignal(),
    },

    NamesPerPlayer  = {},
    BagPerPlayer = {},
    pendingBag = {},
    pendingItem = {},
})

function BagService:KnitInit()
    ItemsFolder = Instance.new("Folder")
    ItemsFolder.Name = "WorldItems"
    ItemsFolder.Parent = workspace

    local function playerAdded(player)
        local userId = player.UserId
        self.BagPerPlayer[userId] = {}

        local bag = Instance.new("IntValue", player)
        bag.Name = "Bag"
        bag.Value = #self.BagPerPlayer[userId]
    end
    local function playerRemoving(player)
        local userId = player.UserId
        if self.BagPerPlayer[userId] then
            self.BagPerPlayer[userId] = nil
        end
    end

    for _, player in Players:GetPlayers() do
        task.spawn(playerAdded, player)
    end
    Players.PlayerAdded:Connect(playerAdded)
    Players.PlayerRemoving:Connect(playerRemoving)
end

function BagService:KnitStart()
    WorldService = Knit.GetService("WorldService")
end

function BagService:AddBagCapacity(player)
    local BagCapacity = player:FindFirstChild("BagCapacity")
    if not BagCapacity then
        BagCapacity = Instance.new("IntValue")
        BagCapacity.Name = "BagCapacity"
        BagCapacity.Value = 10
        BagCapacity.Parent = player
    end

    BagCapacity.Value += 5

    self.Client.UpdateBags:FireAll(self.BagPerPlayer)
end

function BagService:GetBag(player)
    local userId = player.UserId
    return self.BagPerPlayer[userId] or {}
end

function BagService:HoldItem(player, model, name, shouldHold, key)
    -- if table.find(self.pendingItem, key) then
    --     return
    -- end
    -- if table.find(self.pendingBag, player) then
    --     return
    -- end

    -- table.insert(self.pendingBag, player)

    if shouldHold then
        if model then
            model:Destroy()
        end
        
        self.Client.DestroyItem:FireAll(key)
    else
        local character = player.Character
        if not character then
            -- table.remove(self.pendingItem, table.find(self.pendingItem, key))
            return
        end

        local rootPart = character:FindFirstChild("HumanoidRootPart")
        if not rootPart then
            -- table.remove(self.pendingItem, table.find(self.pendingItem, key))
            return false
        end

        self.Client.SpawnWorldItem:FireAll(name, player.UserId, key)
    end

    -- table.remove(self.pendingBag, table.find(self.pendingBag, player))

    -- table.remove(self.pendingItem, table.find(self.pendingItem, key))

    return true
end

function BagService:AddItem(player, name, key)
    if table.find(self.pendingBag, player) or table.find(self.pendingItem, key) then
        return
    end

    table.insert(self.pendingBag, player)
    table.insert(self.pendingItem, key)

    if not self.NamesPerPlayer[player] then
        self.NamesPerPlayer[player] = {}
    end

    if not table.find(self.NamesPerPlayer[player], name) and badgeIds[name] then
        table.insert(self.NamesPerPlayer[player], name)
        BadgeService:AwardBadge(player.UserId, badgeIds[name])
    end

    local userId = player.UserId

    local BagCapacity = player:FindFirstChild("BagCapacity") and player:FindFirstChild("BagCapacity").Value or 10
    if #self.BagPerPlayer[userId] >= BagCapacity then
        table.remove(self.pendingBag, table.find(self.pendingBag, player))
        table.remove(self.pendingItem, table.find(self.pendingItem, key))
        return false, "Player has max bag capaicity."
    end

    table.insert(self.BagPerPlayer[userId], name)
    player:FindFirstChild("Bag").Value = #self.BagPerPlayer[userId]

    self.Client.DestroyItem:FireAll(key)
    self.Client.UpdateBags:FireAll(self.BagPerPlayer, key)

    table.remove(self.pendingBag, table.find(self.pendingBag, player))
    table.remove(self.pendingItem, table.find(self.pendingItem, key))

    return true
end

function BagService:RemoveItem(player)
    if table.find(self.pendingBag, player) then
        return
    end

    table.insert(self.pendingBag, player)

    local userId = player.UserId
    if not next(self.BagPerPlayer[userId]) then
        table.remove(self.pendingBag, table.find(self.pendingBag, player))
        return false, "Player does not have anything in their bag."
    end

    local character = player.Character
    if not character then
        table.remove(self.pendingBag, table.find(self.pendingBag, player))
        return
    end

    local rootPart = character:FindFirstChild("HumanoidRootPart")
    if not rootPart then
        table.remove(self.pendingBag, table.find(self.pendingBag, player))
        return
    end

    local uniqueKey = HttpService:GenerateGUID()

    local name = self.BagPerPlayer[userId][1]
    
    table.remove(self.BagPerPlayer[userId], 1)

    -- warn(#self.BagPerPlayer[userId])

    player:FindFirstChild("Bag").Value = #self.BagPerPlayer[userId]

    self.Client.UpdateBags:FireAll(self.BagPerPlayer)
    self.Client.SpawnWorldItem:FireAll(name, player.userId, uniqueKey)

    table.remove(self.pendingBag, table.find(self.pendingBag, player))

    return true, #self.BagPerPlayer[userId]
end

function BagService:UpdateBagsBro()
    self.Client.UpdateBags:FireAll(self.BagPerPlayer)
end

function BagService.Client:UpdateBagsBro()
    return self.Server:UpdateBagsBro()
end

function BagService.Client:HoldItem(player, model, name, shouldHold, key)
    return self.Server:HoldItem(player, model, name, shouldHold, key)
end

function BagService.Client:AddItem(player, itemInfo, name)
    return self.Server:AddItem(player, itemInfo, name)
end

function BagService.Client:RemoveItem(player)
    return self.Server:RemoveItem(player)
end

return BagService