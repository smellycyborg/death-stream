--[[    
    -- example case of spawning npc

    for _, position in positions do
        local mobCount = math.random(1, 8)

        for i = 1, mobCount, 1 do
            local uniqueKey = HttpService:GenerateGUID()
            local npcType = "Zombie"
            local startCFrame = CFrame.new(Vector3.new(position.x, 2, position.z))
            local damage = 5

            self.Npcs[uniqueKey] = {
                npcType = npcType,
                startCFrame = startCFrame,
                damage = damage,
            }

            self.Client.SpawnNpc:Fire(player, uniqueKey, npcType, startCFrame)
        end
    end
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local PhysicsService = game:GetService("PhysicsService")

local Packages = ReplicatedStorage.Packages  
local Functions = ReplicatedStorage.Functions

local Knit = require(Packages.knit)
local _getClosestPlayerRootPart = require(Functions.GetClosestPlayerRootPart)

local timeGoneBy = 0
local centerPosition = Vector3.new(0, 0.5, 0)
local maxStuds = 80_000

local ATTACK_TIME = 1
local TIME_BETWEEN_ATTACKS = 4
local ZOMBIE_SPEED = 13
local MIN_FOLLOW_DISTANCE = 2.5
local MIN_ATTACK_DISTANCE = 2
local DEFAULT_MAX = 45

local NpcService = Knit.CreateService({
    Name = "NpcService",
    Client = {
        SpawnNpc = Knit.CreateSignal(),
        SpawnNpcs = Knit.CreateSignal(),
        DealDamageOnClient = Knit.CreateSignal(),
        UpdateNpcStatus = Knit.CreateSignal(),
        PlayAttackForNpc = Knit.CreateSignal(),
        PlayAnimation = Knit.CreateSignal(),
    },

    Npcs = {},
    AttacksRegistered = {},
    TargetPerNpcPart = {},
    AreaPerNpc = {},
    attackingTrue = {},
    StatePerNpc = {},
    canAttack = {},
    hasAttacked = {},
    usedBanjo = {},
    cache = {},

    maxDistance = DEFAULT_MAX,
    timeSenseLast = 0,
    TargetPlayer = nil,
})

function NpcService:KnitInit()
    local WaterParts = workspace.WaterParts

    NpcParts = Instance.new("Folder")
    NpcParts.Name = "NpcParts"
    NpcParts.Parent = workspace

    local raycastParams = RaycastParams.new()
    raycastParams.FilterType = Enum.RaycastFilterType.Blacklist
    raycastParams.FilterDescendantsInstances = {NpcParts:GetChildren(), WaterParts:GetChildren()}

    local NpcGroup = "NpcGroup"
    PhysicsService:RegisterCollisionGroup(NpcGroup)
    PhysicsService:CollisionGroupSetCollidable(NpcGroup, NpcGroup, false)

    self._isPositionInsidePartXZ = function(partPos, movingPartPos, sizeX, sizeZ)
        local size = Vector3.new(sizeX, 0, sizeZ) / 2
    
        return (math.abs(movingPartPos.X - partPos.X) <= size.X) and
               (math.abs(movingPartPos.Z - partPos.Z) <= size.Z)
    end

    local function playerAdded(player)
        -- self.Client.SpawnNpcs:Fire(player, self.Npcs)
    end

    local function heartbeat(step)
        timeGoneBy += step
    
        for _, part in NpcParts:GetChildren() do
            local key = part:GetAttribute("Key")
            local npc = self.Npcs[key]

            if npc and npc.health <= 0 then
                continue
            end
            
            local closestRootPart, distance, player = _getClosestPlayerRootPart(part, self.maxDistance)
            if closestRootPart and self.TargetPerNpcPart[key] == nil then
                self.timeSenseLast = 0

                 self.TargetPerNpcPart[key] = closestRootPart
                 self.TargetPlayer = player

                 self.Client.UpdateNpcStatus:FireAll(key, "ACTIVE")
            elseif closestRootPart and self.TargetPerNpcPart[key] ~= closestRootPart and self.timeSenseLast > 5 then
                self.timeSenseLast = 0

                 self.TargetPerNpcPart[key] = closestRootPart
                 self.TargetPlayer = player

                 self.Client.UpdateNpcStatus:FireAll(key, "ACTIVE")
            elseif not closestRootPart and self.TargetPerNpcPart[key] then
                self.timeSenseLast = 0

                self.TargetPerNpcPart[key] = nil
                self.TargetPlayer = nil

                self.Client.UpdateNpcStatus:FireAll(key, "NOT_ACTIVE")
            end

            if self.TargetPerNpcPart[key] then
                self.timeSenseLast += step

                local targetPosition = Vector3.new(self.TargetPerNpcPart[key].Position.X, 0.2, self.TargetPerNpcPart[key].Position.Z)
                local direction = (targetPosition - part.Position).Unit

                local foundCenter, foundBoat, foundLand
                local downwardCast = workspace:Raycast(part.Position, Vector3.new(0, -3.4, 0), raycastParams)
                if downwardCast and downwardCast.Instance.Parent.Name == "LandParts" then
                    foundLand = true
                end
                if foundLand then
                    targetPosition += Vector3.new(0, 2.7, 0)
                    direction = (targetPosition - part.Position).Unit

                    
                else
                    local boat = workspace:FindFirstChild("Boat")
                    local boatSize = boat:GetExtentsSize()

                    foundBoat = self._isPositionInsidePartXZ(targetPosition, boat.Handle.Position, boatSize.X, boatSize.Z)
                    if foundBoat then
                        local forwardCast = workspace:Raycast(part.Position, part.CFrame.LookVector * 2, raycastParams)
                        if forwardCast then
                            if forwardCast.Instance.Name == "CenterHitbox" then
                                foundCenter = true
                            end
                        end

                        foundBoat = true
                    end
                end

                if foundBoat then
                    targetPosition += Vector3.new(0, 3, 0)
                    direction = (targetPosition - part.Position).Unit
                end

                if foundCenter then
                    direction = Vector3.zero
                end

                local newPosition = part.Position + (direction * step * ZOMBIE_SPEED)

                for _, otherPart in NpcParts:GetChildren() do
                    if otherPart == part then
                        continue
                    end

                    local offset = part.Position - otherPart.Position
                    local otherDistance = offset.Magnitude
                    local requiredDistance = 2 * 1.4
                
                    if otherDistance < 1.5 and distance > 0 then
                        local otherDirection = (otherPart.Position - part.Position).Unit
                        newPosition = newPosition - otherDirection * (requiredDistance - otherDistance) * 0.2 -- Smooth push away
                    end
                end

                if distance > MIN_FOLLOW_DISTANCE then
                    part.CFrame = CFrame.new(newPosition, targetPosition)
                end

                for _, plr in Players:GetPlayers() do
                    local char = plr.Character
                    if not char then
                        continue
                    end

                    local rootPart = char:FindFirstChild("HumanoidRootPart")
                    if not rootPart then
                        continue
                    end

                    local distanceBetween = (rootPart.Position - part.Position).Magnitude
                    if distanceBetween < MIN_ATTACK_DISTANCE then
                        if not table.find(self.canAttack, key) then
                            table.insert(self.canAttack, key)
                        end
                    else
                        if table.find(self.canAttack, key) then
                            table.remove(self.canAttack, table.find(self.canAttack, key))
                        end
                    end

                    if table.find(self.canAttack, key) then
                        self:ConfirmAttack(key, char)
                    end
                end
            end
        end
    end

    for _, player in Players:GetPlayers() do
        task.spawn(playerAdded, player)
    end
    Players.PlayerAdded:Connect(playerAdded)
    Knit.OnStart():andThen(function()
        RunService.Heartbeat:Connect(heartbeat)
    end):catch(warn)
end

function NpcService:KnitStart()
    WorldService = Knit.GetService("WorldService")
    AudioService = Knit.GetService("AudioService")
end

function NpcService:ConfirmAttack(uniqueKey, characterAttacked)
    if not table.find(self.canAttack, uniqueKey) or table.find(self.hasAttacked, uniqueKey) then
        return
    end
    table.insert(self.hasAttacked, uniqueKey)

    local playerAttacked = Players:GetPlayerFromCharacter(characterAttacked)
    if playerAttacked:FindFirstChild("Invincible").Value == true then
        table.remove(self.hasAttacked, table.find(self.hasAttacked, uniqueKey))
        return
    end

    local huamnoidAttacked = characterAttacked:FindFirstChild("Humanoid")
    if not huamnoidAttacked then
        table.remove(self.hasAttacked, table.find(self.hasAttacked, uniqueKey))
        return false -- , warn("Could not find humanoid.")
    end

    if self.Npcs[uniqueKey] and self.Npcs[uniqueKey].health <= 0 then
        table.remove(self.hasAttacked, table.find(self.hasAttacked, uniqueKey))
        return false
    end

    self.Client.PlayAnimation:FireAll(uniqueKey, "Attack")

    task.delay(TIME_BETWEEN_ATTACKS, function()
        if table.find(self.hasAttacked, uniqueKey) then
            table.remove(self.hasAttacked, table.find(self.hasAttacked, uniqueKey))
        end
    end)

    local damage = self.Npcs[uniqueKey].damage

    huamnoidAttacked.Health -= damage

    AudioService:PlaySoundEffect(nil, "Hit", playerAttacked)

    -- warn("Attack confirmed!")

    return true
end

function NpcService:SpawnMobsWithPositions(positions)
    if #NpcParts:GetChildren() >= 5 then
        return warn("max zombies..")
    end

    if not next(positions) then
        return warn("No positions for npc mobs.")
    end

    for _, position in positions do
        local mobCount = math.random(1, 3)

        for i = 1, mobCount, 1 do
            local uniqueKey = HttpService:GenerateGUID()
            local npcType = "Zombie"
            local startCFrame = CFrame.new(Vector3.new(position.x + (i % math.sqrt(mobCount)) * 4, position.y, position.z + math.floor(i / math.sqrt(mobCount)) * 4))
            local damage = 13
            local health = 100

            local npcPart = Instance.new("Part")
            npcPart.CFrame = startCFrame
            npcPart.Size = Vector3.new(3, 4, 1.5)
            npcPart.Transparency = 1
            npcPart.Massless = true
            npcPart.CanCollide = false
            npcPart.Anchored = true

            npcPart:SetAttribute("Key", uniqueKey)
            npcPart:SetAttribute("NpcType", npcType)

            npcPart.Parent = NpcParts

            self.StatePerNpc[uniqueKey] = "RUNNING"

            self.Npcs[uniqueKey] = {
                npcType = npcType,
                startCFrame = startCFrame,
                damage = damage,
                health = health,
            }
        end
    end
end

function NpcService:DealDamage(uniqueKey, damage)
    if not self.Npcs[uniqueKey] then
        return
    end
    self.Npcs[uniqueKey].health -= damage

    self.Client.DealDamageOnClient:FireAll(uniqueKey, damage)

    if self.Npcs[uniqueKey].health <= 0 then
        for _, part in NpcParts:GetChildren() do
            if part:GetAttribute("Key") == uniqueKey then
                part:Destroy()

                self.Npcs[uniqueKey] = nil
            end
        end
    end
end

function NpcService:ModifyMaxDistance(player, length, amount)
    if table.find(self.usedBanjo, player) then
        return false
    end

    table.insert(self.usedBanjo, player)

    self.maxDistance = amount

    AudioService:PlaySoundEffect(player, "Banjo", player)

    task.delay(length, function()
        self.maxDistance = DEFAULT_MAX
        table.remove(self.usedBanjo, table.find(self.usedBanjo, player))
    end)

    return true
end

function NpcService.Client:Attack(player, uniqueKey, _closestRootPart)
    return self.Server:Attack(player, uniqueKey, _closestRootPart)
end

function NpcService.Client:ConfirmAttack(player, uniqueKey, characterAttacked)
    return self.Server:ConfirmAttack(player, uniqueKey, characterAttacked)
end

function NpcService.Client:ModifyMaxDistance(player, length, amount)
    return self.Server:ModifyMaxDistance(player, length, amount)
end

function NpcService.Client:DealDamage(_player, uniqueKey, damage)
    return self.Server:DealDamage(uniqueKey, damage)
end

return NpcService