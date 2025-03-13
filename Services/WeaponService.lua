local HttpService = game:GetService("HttpService")
local MessagingService = game:GetService("MessagingService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Packages = ReplicatedStorage.Packages
local Config = ReplicatedStorage.Config

local Knit = require(Packages.knit)
local Items = require(Config.Items)

local TIME_UNTIL_RELOAD = 0.7
local TIME_UNTIL_NEXT_ATTACK = 1.2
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

    local function _getEquipped()
        for _, child in character:GetChildren() do
            if child:IsA("Tool") then
                return child
            end
        end
    end

    local equipped = _getEquipped()
    local playerAmmo = AmmoService:GetAmmo(player, equipped.Name)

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
    elseif equipped.Name == "SawedOffShotgun" or equipped.Name == "HandRifle" then
        if playerAmmo > 0 and table.find(self.hasReloaded, player) then
            table.remove(self.hasReloaded, table.find(self.hasReloaded, player))

            self.BulletRegistrations[player] = {}

            AmmoService:RemoveAmmo(player, equipped.Name, 1)

            if equipped.Name == "HandRifle" then
                local uniqueKey = HttpService:GenerateGUID()
                self.BulletRegistrations[player][uniqueKey] = {}

                for _, plr in Players:GetPlayers() do
                    AudioService:PlaySoundEffect(plr, "Rifle", player)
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

                    self.Client.SendBullets:FireAll(uniqueKey, player.UserId, equipped.Name, originPosition, direction)
                end
            end

            return true, equipped.Name
        elseif playerAmmo > 0 and not table.find(self.hasReloaded, player) then
            self:Reload(player)
        elseif playerAmmo <= 0 then
            return false
        end
    end
end

function WeaponService:Reload(player)
    if table.find(self.hasReloaded, player) or table.find(self.reloading, player) then
        return false
    end

    table.insert(self.reloading, player)

    for _, plr in Players:GetPlayers() do
        AudioService:PlaySoundEffect(plr, "Reload", player)
    end

    task.delay(RELOAD_TIME, function()
        table.insert(self.hasReloaded, player)
        table.remove(self.reloading, table.find(self.reloading, player))
    end)

    return true
end

function WeaponService:RegisterBulletForInvolved(player, uniqueKey, attackingUserId, bodyPart, zombieKey)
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
        NpcService:DealDamage(zombieKey, damage)

        -- print("Dealing damage to zombie!")
    -- end
end

function WeaponService.Client:Attack(player, originPosition, directionVector)
    return self.Server:Attack(player, originPosition, directionVector)
end

function WeaponService.Client:RegisterBulletForInvolved(player, uniqueKey, attackingUserId, bodyPart, zombieKey)
    return self.Server:RegisterBulletForInvolved(player, uniqueKey, attackingUserId, bodyPart, zombieKey)
end

function WeaponService.Client:Reload(player)
    return self.Server:Reload(player)
end

return WeaponService