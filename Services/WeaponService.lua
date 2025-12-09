local HttpService = game:GetService("HttpService")
local MessagingService = game:GetService("MessagingService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Packages = ReplicatedStorage.Packages
local Config = ReplicatedStorage.Config

local Knit = require(Packages.knit)
local Items = require(Config.Items)

local TIME_UNTIL_RELOAD = 0.7
local TIME_UNTIL_NEXT_ATTACK = 0.8
local RELOAD_TIME = 0.5

local WeaponService = Knit.CreateService({
	Name = "WeaponService",
    Client = {
        SendBullets = Knit.CreateSignal(),
        UpdateAttacking = Knit.CreateSignal(),
        HasAttacked = Knit.CreateSignal(),
    },

    PlayersAttacking = {},
    AttackTaskPerPlayer = {},
    BulletRegistrations = {},
    Registered = {},
    hasReloaded = {},
    reloading = {},
    bulletCache = {},
})

function WeaponService:KnitInit()
    local function playerAdded(player)
        player.ChildAdded:Connect(function(child)
            if child.Name == "Tnt" then
                child:GetPropertyChangedSignal("Value"):Connect(function()
                    if player:FindFirstChild("Tnt").Value <= 0 then
                        local foundTnt = player.Backpack:FindFirstChild("Tnt") or player.Character and player.Character:FindFirstChild("Tnt")
                        if foundTnt then
                            foundTnt:Destroy()
                        end
                    end
                end)
            end
        end)
    end
    local function playerRemoving(player)
        
    end

    for _, player in Players:GetPlayers() do
        task.spawn(playerAdded, player)
    end
    Players.PlayerAdded:Connect(playerAdded)
    Players.PlayerRemoving:Connect(playerRemoving)
end

function WeaponService:KnitStart()
    AmmoService = Knit.GetService("AmmoService")
    AnimalService = Knit.GetService("AnimalService")
    AnimationService = Knit.GetService("AnimationService")
    AudioService = Knit.GetService("AudioService")
    NpcService = Knit.GetService("NpcService")
end

function WeaponService:Attack(player, originPosition, directionVector)
    local character = player.Character
    if not character then
        return false
    end

    local rootPart = character:FindFirstChild("HumanoidRootPart")
    if not rootPart then
        return false
    end

    local humanoid = character:FindFirstChild("Humanoid")
    if not humanoid or humanoid.Health <= 0 then
        return false
    end

    local guns = {
        "SawedOffShotgun", "HandRifle", "Gat"
    }

    local function _getEquipped()
        for _, child in character:GetChildren() do
            if child:IsA("Tool") then
                return child
            end
        end
    end

    local equipped = _getEquipped()
    if not equipped then
        return
    end
    local totalAmmo = AmmoService:GetAmmo(player, equipped.Name)
    local playerAmmo = equipped:GetAttribute("CurrentAmmo")
    local maxAmmo = equipped:GetAttribute("MaxAmmo")

    if equipped.Name == "Samurai" or equipped.Name == "MasticAxe" then
        if table.find(self.PlayersAttacking, player) then
            return false
        end

        table.insert(self.PlayersAttacking, player)

        self.AttackTaskPerPlayer[player] = task.delay(TIME_UNTIL_NEXT_ATTACK, function()
            if table.find(self.PlayersAttacking, player) then
                table.remove(self.PlayersAttacking, table.find(self.PlayersAttacking, player))
            end
        end)

        AnimationService:PlayAnimation(player, "SamuraiAttack")
        self.Client.HasAttacked:Fire(player)

        -- Todo:  handle raycasts for sword slash

        return true, equipped
    elseif table.find(guns, equipped.Name) then
        if playerAmmo > 0 then -- table.find(self.hasReloaded, player)
            equipped:SetAttribute("CurrentAmmo", equipped:GetAttribute("CurrentAmmo") - 1)
            if playerAmmo <= 0 then
                -- table.remove(self.hasReloaded, table.find(self.hasReloaded, player))
            end

            self.BulletRegistrations[player] = {}

            AmmoService:RemoveAmmo(player, equipped.Name, 1)

            if equipped.Name == "HandRifle" or equipped.Name == "Gat" then
                local uniqueKey = HttpService:GenerateGUID()
                self.BulletRegistrations[player][uniqueKey] = {}

                for _, plr in Players:GetPlayers() do
                    AudioService:PlaySoundEffect(plr, equipped.Name, player)
                end

                self.Client.SendBullets:FireAll(uniqueKey, player.UserId, equipped.Name, originPosition, directionVector)
            elseif equipped.Name == "SawedOffShotgun" then
                local function _getRandomBullets(direction)
                    local directions = {}
                
                    for i = 1, 4 do
                        local offsetX = math.random(-6, 6) / 10
                        local offsetY = math.random(-6, 6) / 10
                        local offsetZ = math.random(-6, 6) / 10
                        local offsetVector = Vector3.new(offsetX, offsetY, offsetZ)
                
                        directions[#directions+1] = direction + (offsetVector * 0.1)
                    end
                
                    return directions
                end

                local directions = _getRandomBullets(directionVector)

                for _, plr in Players:GetPlayers() do
                    AudioService:PlaySoundEffect(plr, "SawedOffShotgun", player)
                end

                for _, direction in directions do
                    local uniqueKey = HttpService:GenerateGUID()
                    self.BulletRegistrations[player][uniqueKey] = {}

                    local toolPosition = player.Character and player.Character:FindFirstChildOfClass("Tool") and 
                    player.Character:FindFirstChildOfClass("Tool"):FindFirstChild("Handle") and player.Character:FindFirstChildOfClass("Tool"):FindFirstChild("Handle", true).Position
                    self.Client.SendBullets:FireAll(uniqueKey, player.UserId, equipped.Name, toolPosition, direction)
                end
            end

            return true, equipped.Name
        elseif totalAmmo > 0 and playerAmmo <= 0 then -- and not table.find(self.hasReloaded, player)
            self:Reload(player, equipped, totalAmmo, maxAmmo)
        elseif totalAmmo <= 0 then
            return false
        end
    end
end

function WeaponService:Reload(player, equipped, totalAmmo, maxAmmo)
    if table.find(self.reloading, player) then
        return false
    end

    table.insert(self.reloading, player)

    for _, plr in Players:GetPlayers() do
        AudioService:PlaySoundEffect(plr, "Reload", player)
    end

    local ammo = totalAmmo < maxAmmo and totalAmmo or maxAmmo

    task.delay(RELOAD_TIME, function()
        equipped:SetAttribute("CurrentAmmo", ammo)
        -- table.insert(self.hasReloaded, player)
        table.remove(self.reloading, table.find(self.reloading, player))
    end)

    return true
end

function WeaponService:RegisterBulletForInvolved(player, uniqueKey, attackingUserId, bodyPart, npcKey, npcType)
    local playerAttacking = Players:GetPlayerByUserId(attackingUserId)
    if player ~= playerAttacking then
        return
    end

    if table.find(self.bulletCache, uniqueKey) then
        return
    end

    table.insert(self.bulletCache, uniqueKey)

    -- if not self.BulletRegistrations[playerAttacking] then
    --     return
    -- elseif not self.BulletRegistrations[playerAttacking][uniqueKey] then
    --     return
    -- end

    -- if not table.find(self.BulletRegistrations[playerAttacking][uniqueKey], player) then
    --     table.insert(self.BulletRegistrations[playerAttacking][uniqueKey], player)
    -- end

    local function _getLengthOfRegistrations(tab)
        local count = 0
        for _, _ in tab do
            count+=1
        end
        return count
    end

    local damage = playerAttacking.Character:FindFirstChildOfClass("Tool"):GetAttribute("Damage")

    -- local registrationsLength = _getLengthOfRegistrations(self.BulletRegistrations[playerAttacking][uniqueKey])
    -- if registrationsLength >= 0.5 * #Players:GetPlayers() then
    if npcType == "Npc" then
        NpcService:DealDamage(npcKey, damage)
    elseif npcType == "Animal" then
        AnimalService:DealDamage(npcKey, math.ceil(damage / 3))
    end

    return true

        -- print("Dealing damage to zombie!")
    -- end
end

function WeaponService.Client:Attack(player, originPosition, directionVector)
    return self.Server:Attack(player, originPosition, directionVector)
end

function WeaponService.Client:RegisterBulletForInvolved(player, uniqueKey, attackingUserId, bodyPart, npcKey, npcType)
    return self.Server:RegisterBulletForInvolved(player, uniqueKey, attackingUserId, bodyPart, npcKey, npcType)
end

function WeaponService.Client:Reload(player)
    return self.Server:Reload(player)
end

return WeaponService