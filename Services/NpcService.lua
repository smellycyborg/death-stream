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
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local PhysicsService = game:GetService("PhysicsService")

local Packages = ReplicatedStorage.Packages  
local Functions = ReplicatedStorage.Functions

local Knit = require(Packages.knit)
local Promise = require(Packages.promise)
local _getClosestPlayerRootPart = require(Functions.GetClosestPlayerRootPart)
local _weld = require(Functions.Weld)

local timeGoneBy = 0
local centerPosition = Vector3.new(0, 0.5, 0)
local maxStuds = 80_000

local ATTACK_TIME = 1
local DESTROY_DISTANCE = 1000
local TIME_BETWEEN_ATTACKS = 4
local ZOMBIE_SPEED = 11
local EVILGIRL_SPEED = 20
local MIN_FOLLOW_DISTANCE = 2.5
local MIN_ATTACK_DISTANCE = 2.5
local DEFAULT_MAX = 50

local NpcService = Knit.CreateService({
    Name = "NpcService",
    Client = {
        SpawnNpc = Knit.CreateSignal(),
        SpawnNpcs = Knit.CreateSignal(),
        DealDamageOnClient = Knit.CreateSignal(),
        UpdateNpcStatus = Knit.CreateSignal(),
        PlayAttackForNpc = Knit.CreateSignal(),
        PlayAnimation = Knit.CreateSignal(),
        StopAnimations = Knit.CreateSignal(),
        DamageIndian = Knit.CreateSignal(),
    },

    Npcs = {},
    Indians = {},
    AttacksRegistered = {},
    TargetPerNpcPart = {},
    RandomTargetPerNpc = {},
    RandomTargetTasks = {},
    AreaPerNpc = {},
    attackingTrue = {},
    canAttack = {},
    hasAttacked = {},
    usedBanjo = {},
    cache = {},
    isTasking = {},
    characters = {},
    tools = {},
    arrowCache = {},
    indiansAttacking = {},

    maxDistance = DEFAULT_MAX,
    timeSenseLast = {},
    TargetPlayer = nil,
})

function NpcService:KnitInit()
    local lastBoatPos = nil

    NpcParts = Instance.new("Folder")
    NpcParts.Name = "NpcParts"
    NpcParts.Parent = workspace

    IndianParts = Instance.new("Folder")
    IndianParts.Name = "IndianParts"
    IndianParts.Parent = workspace

    Arrows = Instance.new("Folder")
    Arrows.Name = "Arrows"
    Arrows.Parent = workspace

    local NpcGroup = "NpcGroup"
    PhysicsService:RegisterCollisionGroup(NpcGroup)
    PhysicsService:CollisionGroupSetCollidable(NpcGroup, NpcGroup, false)

    local function getDerivative(startPos, currentPos, endPos)
        local before = currentPos - startPos
        local after = endPos - currentPos

        if before.Magnitude == 0 then 
            before = after 
        end
        if after.Magnitude == 0 then 
            after = before 
        end

        local derivative = (before + after).Unit
        return currentPos + derivative
    end

    self._isPositionInsidePartXZ = function(partPos, movingPartPos, sizeX, sizeZ)
        local size = Vector3.new(sizeX, 0, sizeZ) / 2
    
        return (math.abs(movingPartPos.X - partPos.X) <= size.X) and
               (math.abs(movingPartPos.Z - partPos.Z) <= size.Z)
    end

    local function playerAdded(player)
        -- self.Client.SpawnNpcs:Fire(player, self.Npcs)
        player.CharacterAppearanceLoaded:Connect(function(character)
            table.insert(self.characters, character:GetDescendants())

            character.ChildAdded:Connect(function(child)
                if child:IsA("Tool") then
                    table.insert(self.tools, child)
                end
            end)
            character.ChildRemoved:Connect(function(child)
                if table.find(self.tools, child) then
                    table.remove(self.tools, table.find(self.tools, child))
                end
            end)
        end)
    end

    local function heartbeat(step)
        timeGoneBy += step

        for _, part in Arrows:GetChildren() do
            local startPos = part:GetAttribute("Start")
            local endPos = part:GetAttribute("End")
            local current = part.Position

            local orientation = getDerivative(startPos, current, endPos)
            part.CFrame = CFrame.new(part.Position, orientation)
        end

        for _, part in IndianParts:GetChildren() do
            if part:GetAttribute("Dead") == true then
                continue
            end

            local key = part:GetAttribute("Key")

            local closestRootPart, distance, player = _getClosestPlayerRootPart(part, 150)
            if closestRootPart then
                part.CFrame = CFrame.new(part.position, Vector3.new(closestRootPart.Position.X, part.Position.Y, closestRootPart.Position.Z))

                self.Indians[key].timeSenseAttack += step

                if self.Indians[key].timeSenseAttack >= 3 then
                    table.insert(self.indiansAttacking, key)

                    task.delay(0.8, function()
                        table.remove(self.indiansAttacking, table.find(self.indiansAttacking, key))
                    end)

                    self.Indians[key].timeSenseAttack = 0

                    local arrowKey = HttpService:GenerateGUID()

                    local arrowPart = Instance.new("Part")
                    arrowPart.Transparency = 1
                    arrowPart.Name = key
                    arrowPart.Size = Vector3.new(1, 1, 2)
                    arrowPart.Position = part.Position
                    arrowPart.CanCollide = false
                    arrowPart.Massless = true
                    arrowPart.Anchored = false
                    arrowPart:SetAttribute("Key", arrowKey)
                    arrowPart:SetAttribute("Start", part.Position)
                    arrowPart:SetAttribute("End", closestRootPart.Position)
                    -- arrowPart.CustomPhysicalProperties = PhysicalProperties.new(0, 0, 0)

                    arrowPart.Touched:Connect(function(otherPart)
                        if table.find(self.arrowCache, arrowKey) then
                            return
                        end

                        if otherPart.Parent and otherPart.Parent.Name == "Indian"
                        or otherPart.Name == "IndianPart" or otherPart.Parent == Arrows
                        or string.find(otherPart.Name,"Hitbox") then
                            return
                        end

                        table.insert(self.arrowCache, arrowKey)
                        arrowPart.Velocity = Vector3.zero

                        if otherPart.Parent and Players:GetPlayerFromCharacter(otherPart.Parent) then
                            local player = Players:GetPlayerFromCharacter(otherPart.Parent)
                            local char = otherPart.Parent
                            if not char then
                                return
                            end

                            arrowPart:SetNetworkOwner(player)

                            local human = char:FindFirstChild("Humanoid")
                            if human then
                                human.Health -= 7
                            end

                            if otherPart.Name == "HumanoidRootPart" then
                                otherPart = otherPart.Parent:FindFirstChild("Torso")
                            end
                        end

                        _weld(arrowPart, otherPart)

                        task.delay(30, function()
                            arrowPart:Destroy()
                        end)
                    end)

                    arrowPart.Parent = Arrows

                    local duration = (closestRootPart.Position - part.Position).Magnitude / 150
                    local direction = closestRootPart.Position - part.Position
                    local force = direction / duration + Vector3.new(0, game.Workspace.Gravity * duration * 0.5, 0)

                    arrowPart:ApplyImpulse(force * arrowPart.AssemblyMass)
                elseif not table.find(self.indiansAttacking, key) then
                    if part:GetAttribute("State") ~= "Idle" then
                        part:SetAttribute("State", "Idle")
                    end
                end
            end
        end
    
        for _, part in NpcParts:GetChildren() do
            local key = part:GetAttribute("Key")
            local speed = part:GetAttribute("Speed")

            local isClimb, isSwimming, topY

            local npc = self.Npcs[key]
            if npc and npc.health <= 0 then
                -- warn("Npc is dead when it shouldn't be.")

                continue
            end

            if not table.find(self.isTasking, key) then
                table.insert(self.isTasking, key)
                
                local name = part:GetAttribute("Name")

                local npcHeight = 3.5
                if name == "EvilGirl" then
                    npcHeight = 2.6
                end

                local hasDestroyed = self:CheckDestroyDistance(part)
                if hasDestroyed then
                    part:Destroy()
                    table.remove(self.isTasking, table.find(self.isTasking, key))
                    self.Npcs[key] = nil

                    -- warn("Destroying part because all players are too far away.")

                    continue
                end

                local closestRootPart, distance, player = _getClosestPlayerRootPart(part, self.maxDistance)
                if self.timeSenseLast[key] >= 1 then
                    if closestRootPart and self.TargetPerNpcPart[key] == nil then
                        self.timeSenseLast[key] = 0

                        self.RandomTargetPerNpc[key] = nil
                        if self.RandomTargetTasks[key] then
                            task.cancel(self.RandomTargetTasks[key])
                            self.RandomTargetTasks[key] = nil
                        end

                        self.TargetPerNpcPart[key] = closestRootPart
                        self.TargetPlayer = player

                        self.Client.UpdateNpcStatus:FireAll(key, "ACTIVE")
                    elseif closestRootPart and self.TargetPerNpcPart[key] ~= closestRootPart then
                        self.timeSenseLast[key] = 0

                        self.TargetPerNpcPart[key] = closestRootPart
                        self.TargetPlayer = player

                        self.Client.UpdateNpcStatus:FireAll(key, "ACTIVE")
                    end
                end

                if not closestRootPart and self.TargetPerNpcPart[key] then
                    self.timeSenseLast[key] = 5
                    
                    self.TargetPerNpcPart[key] = nil
                    self.TargetPlayer = nil

                    self.Client.UpdateNpcStatus:FireAll(key, "NOT_ACTIVE")

                    -- table.remove(self.isTasking, table.find(self.isTasking, key))

                    -- -- warn("There is no target.")
                    -- continue
                else
                    self.timeSenseLast[key] += step
                end

                if not closestRootPart and not self.TargetPerNpcPart[key] and not self.RandomTargetPerNpc[key] then
                    local function randomOffsetPosition(pos, dis)
                        local dirs = {
                            Vector3.new(1, 0, 0),
                            Vector3.new(-1, 0, 0),
                            Vector3.new(0, 0, 1),
                            Vector3.new(0, 0, -1),
                            Vector3.new(1, 0, 1),
                            Vector3.new(-1, 0, 1),
                            Vector3.new(1, 0, -1),
                            Vector3.new(-1, 0, -1)
                        }

                        local dir = dirs[math.random(1, #dirs)]
                        dir = dir.Unit
                        local offset = dir * dis

                        return pos + Vector3.new(offset.X, 0, offset.Z)
                    end

                    local randomTarget = randomOffsetPosition(part.Position, 50)
                    self.RandomTargetPerNpc[key] = randomTarget

                    self.Client.UpdateNpcStatus:FireAll(key, "ACTIVE")

                elseif self.RandomTargetPerNpc[key] and (self.RandomTargetPerNpc[key] - part.Position).Magnitude < 4 and not self.RandomTargetTasks[key] then
                    if part:GetAttribute("State") ~= "Idle" and part:GetAttribute("State") ~= "Swim" then
                        part:SetAttribute("State", "Idle")
                    end

                    self.Client.UpdateNpcStatus:FireAll(key, "NOT_ACTIVE")

                    self.RandomTargetTasks[key] = task.delay(1.5, function()
                        self.RandomTargetPerNpc[key] = nil
                        self.RandomTargetTasks[key] = nil
                    end)

                    table.remove(self.isTasking, table.find(self.isTasking, key))

                    continue
                end

                if self.RandomTargetTasks[key] then
                    table.remove(self.isTasking, table.find(self.isTasking, key))

                    continue
                end

                local target
                if self.TargetPerNpcPart[key] then
                    target = self.TargetPerNpcPart[key].Position
                elseif self.RandomTargetPerNpc[key] then
                    target = self.RandomTargetPerNpc[key]
                    speed = speed / 4
                end

                if not self.TargetPerNpcPart[key] and not self.RandomTargetPerNpc[key] then
                    table.remove(self.isTasking, table.find(self.isTasking, key))
                    continue
                end

                local targetPosition = Vector3.new(target.X, 0, target.Z)
                local direction = (targetPosition - part.Position).Unit
                local newPosition = part.Position + (direction * step * speed)

                --[[
                    // Causing frame drops and doesn't fully work.  want to explore and fix to make dynamic in the future

                    local buildingParts = {}
                    for i = 0.6, 2, 0.2 do
                        local buildingPos = part.Position + (direction * i * ZOMBIE_SPEED)
                        local buildingBound = WorldService:CheckBuildingsBound({Position = buildingPos, Size = part.Size})

                        if typeof(buildingBound) == "Instance" then
                            table.insert(buildingParts, buildingBound)
                        end
                    end
                ]]

                local partBound = WorldService:CheckBounds({Position = newPosition, Size = part.Size})
                local boatBound = BoatService:CheckBounds({Position = newPosition, Size = part.Size})

                if typeof(boatBound) == "Instance" then
                    topY = boatBound.Position.Y + boatBound.Size.Y / 2
                    if boatBound.Name == "OuterHitbox" or boatBound.Name == "InnerHitbox" then -- and typeof(targetBoatBound) == "Instance"
                        local targetY = topY + npcHeight
                        local yDiff = part.Position.Y - targetY
                        
                        if yDiff < -0.3 then
                            isClimb = true

                            if part:GetAttribute("State") ~= "Climb" then
                                part:SetAttribute("State", "Climb")
                            end

                            targetPosition = Vector3.new(part.Position.X, targetY, part.Position.Z)
                            direction = (targetPosition - part.Position).Unit
                            direction = (Vector3.new(0, direction.Y, 0)).Unit
                        elseif yDiff >= -0.3 then
                            if part:GetAttribute("State") ~= "Run" then
                                part:SetAttribute("State", "Run")
                            end

                            targetPosition += Vector3.new(0, targetY, 0)
                            direction = (targetPosition - part.Position).Unit
                        end
                    -- elseif boatBound.Name == "InnerHitbox" then
                        -- if part.Position.Y > topY - npcHeight then
                        --     isClimb = true

                        --     if part:GetAttribute("State") ~= "Climb" then
                        --         part:SetAttribute("State", "Climb")
                        --     end

                        --     targetPosition = Vector3.new(part.Position.X, topY + npcHeight, part.Position.Z)
                        --     direction = (targetPosition - part.Position).Unit
                        --     direction = (Vector3.new(0, direction.Y, 0)).Unit
                        -- else
                        --     if part:GetAttribute("State") ~= "Run" then
                        --         part:SetAttribute("State", "Run")
                        --     end

                        --     targetPosition += Vector3.new(0, topY + npcHeight, 0)
                        --     direction = (targetPosition - part.Position).Unit
                        -- end
                    end
                elseif typeof(boatBound) == "boolean" and boatBound == false then
                    if typeof(partBound) == "Instance" then
                        topY = partBound.Position.Y + partBound.Size.Y / 2
                        if partBound.Name == "Land" then
                            if part.Position.Y < topY + npcHeight - 0.2 then
                                isClimb = true
        
                                if part:GetAttribute("State") ~= "Climb" then
                                    part:SetAttribute("State", "Climb")
                                end
        
                                targetPosition = Vector3.new(part.Position.X, topY + npcHeight, part.Position.Z)
                                direction = (targetPosition - part.Position).Unit
                                direction = (Vector3.new(0, direction.Y, 0)).Unit
                            else
                                if part:GetAttribute("State") ~= "Run" then
                                    part:SetAttribute("State", "Run")
                                end
        
                                targetPosition += Vector3.new(0, topY + npcHeight, 0)
                                direction = (targetPosition - part.Position).Unit
                            end
                        elseif partBound.Name == "Water" and not boatBound then
                            if part.Position.Y > topY then
                                isClimb = true
        
                                if part:GetAttribute("State") ~= "Climb" then
                                    part:SetAttribute("State", "Climb")
                                end
        
                                targetPosition = Vector3.new(part.Position.X, topY, part.Position.Z)
                                direction = (targetPosition - part.Position).Unit
                                direction = (Vector3.new(0, direction.Y, 0)).Unit
                            else
                                isSwimming = true
                                if part:GetAttribute("State") ~= "Swim" then
                                    part:SetAttribute("State", "Swim")
                                end
        
                                direction = (targetPosition - part.Position).Unit
                            end
                        end
                    end
                end

                -- updating position after environment changes
                newPosition = part.Position + (direction * step * speed)

                -- updating position based on other zombie parts (so they are never full inside of each other)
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
                        newPosition = Vector3.new(newPosition.X, part.Position.Y, newPosition.Z)
                    end
                end

                if boatBound then
                    local currentBoatPos = workspace.Boat:GetBoundingBox().Position
                    if not lastBoatPos then
                        lastBoatPos = currentBoatPos
                    else
                        local deltaBoatPos = currentBoatPos - lastBoatPos
                        newPosition += Vector3.new(deltaBoatPos.X, 0, deltaBoatPos.Z)
                    end
                end

                local buildingBound = workspace:Raycast(part.Position, direction * 1.5)
                -- check if new position for npc part is a hitbox
                local distanceBetweenTarget = (target - part.Position).Magnitude
                if distanceBetweenTarget > MIN_FOLLOW_DISTANCE + 0.5 then -- not self:CheckTargetBound(newPosition, target)
                    if not buildingBound or buildingBound and buildingBound.Instance.Name ~= "BuildingHitbox" then
                        if isClimb then
                            part.CFrame = CFrame.lookAlong(part.CFrame.UpVector.Unit, Vector3.xAxis)
                            part.Position = newPosition
                        else
                            
                            part.CFrame = CFrame.new(newPosition, targetPosition)
                        end
                    end
                elseif distanceBetweenTarget <= MIN_FOLLOW_DISTANCE + 1 or buildingBound and buildingBound.Instance.Name == "BuildingHitbox" then
                    if not isSwimming and not isClimb then
                        if part:GetAttribute("State") ~= "Idle" and part:GetAttribute("State") ~= "Swim" then
                            part:SetAttribute("State", "Idle")
                        end
                    end
                end

                -- check if npc part is near the current target
                if self.TargetPerNpcPart[key] then
                    if (target - part.Position).Magnitude <= MIN_ATTACK_DISTANCE + 0.8 then
                        if not table.find(self.canAttack, key) then
                            table.insert(self.canAttack, key)
                        end
                    else
                        if table.find(self.canAttack, key) then
                            table.remove(self.canAttack, table.find(self.canAttack, key))
                        end
                    end

                    if table.find(self.canAttack, key) then
                        self:ConfirmAttack(key, self.TargetPerNpcPart[key].Parent)
                    end
                end

                lastBoatPos = workspace.Boat:GetBoundingBox().Position

                table.remove(self.isTasking, table.find(self.isTasking, key))
            end
        end
    end

    for _, player in Players:GetPlayers() do
        task.spawn(playerAdded, player)
    end
    Players.PlayerAdded:Connect(playerAdded)
    Knit.OnStart():andThen(function()
        WaterParts = workspace.WaterParts

        RunService.Heartbeat:Connect(heartbeat)
    end):catch(warn)
end

function NpcService:KnitStart()
    WorldService = Knit.GetService("WorldService")
    AudioService = Knit.GetService("AudioService")
    BoatService = Knit.GetService("BoatService")
    WeatherService = Knit.GetService("WeatherService")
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

function NpcService:SpawnIndian(position)
    position = Vector3.new(position.X, 3.5, position.Z)
    local targetPosition = Vector3.new(workspace.Boat.Handle.Position.X, position.Y, workspace.Boat.Handle.Position.Z)

    local key = HttpService:GenerateGUID()

    local npcPart = Instance.new("Part")
    npcPart.CFrame = CFrame.new(position, targetPosition)
    npcPart.Size = Vector3.new(3, 4, 1.5)
    npcPart.Color = Color3.new(0.462745, 0.980392, 0.462745)
    npcPart.Name = "IndianPart"
    npcPart.Transparency = 1
    npcPart.Massless = true
    npcPart.CanCollide = false
    npcPart.Anchored = true
    npcPart:SetAttribute("Key", key)

    npcPart.Parent = IndianParts

    local data = {
        timeSenseAttack = 0,
        health = 50,
    }

    self.Indians[key] = data
end

function NpcService:SpawnZombie(position, name)

end

function NpcService:SpawnMobsWithPositions(positions, name)
    if #NpcParts:GetChildren() >= 5 then
        return -- warn("max zombies..")
    end

    if not next(positions) then
        return -- warn("No positions for npc mobs.")
    end

    local isNightTime = WeatherService:IsNightTime()
    local speed = name == "Zombie" and ZOMBIE_SPEED or EVILGIRL_SPEED
    local damage = name == "Zombie" and 13 or 23

    for _, position in positions do
        local mobCount = name == "Zombie" and math.random(1, 2) or 1

        for i = 1, mobCount, 1 do
            local uniqueKey = HttpService:GenerateGUID()
            local npcType = "Zombie"
            local startCFrame = CFrame.new(Vector3.new(position.x + (i % math.sqrt(mobCount)) * 4, position.y, position.z + math.floor(i / math.sqrt(mobCount)) * 4))
            local health = 100

            local npcPart = Instance.new("Part")
            npcPart.CFrame = startCFrame
            npcPart.Size = Vector3.new(3, 4, 1.5)
            npcPart.Transparency = 1
            npcPart.Massless = true
            npcPart.CanCollide = false
            npcPart.Anchored = true

            npcPart:SetAttribute("Key", uniqueKey)
            npcPart:SetAttribute("Name", name)
            npcPart:SetAttribute("NpcType", npcType)
            npcPart:SetAttribute("State", "None")
            npcPart:SetAttribute("IsNightTime", isNightTime)
            npcPart:SetAttribute("Speed", speed)

            self.Npcs[uniqueKey] = {
                npcType = npcType,
                startCFrame = startCFrame,
                damage = damage,
                health = health,
            }
            self.timeSenseLast[uniqueKey] = 5

            npcPart.Parent = NpcParts
        end
    end
end

function NpcService:DealDamage(uniqueKey, damage)
    if not self.Npcs[uniqueKey] and not self.Indians[uniqueKey] then
        return
    end

    if self.Npcs[uniqueKey] then
        self.Npcs[uniqueKey].health -= damage

        if self.Npcs[uniqueKey].health <= 0 then
            for _, part in NpcParts:GetChildren() do
                if part:GetAttribute("Key") == uniqueKey then
                    part:Destroy()

                    self.Npcs[uniqueKey] = nil
                end
            end
        end

        self.Client.DealDamageOnClient:FireAll(uniqueKey, damage)
    elseif self.Indians[uniqueKey] then
        self.Indians[uniqueKey].health -= damage

        if self.Indians[uniqueKey].health <= 0 then
            for _, part in IndianParts:GetChildren() do
                if part:GetAttribute("Key") == uniqueKey then
                    part:Destroy()

                    self.Indians[uniqueKey] = nil
                end
            end
        end

        self.Client.DamageIndian:FireAll(uniqueKey, damage)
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
    end)

    task.delay(20, function()
        table.remove(self.usedBanjo, table.find(self.usedBanjo, player))
    end)

    return true
end

function NpcService:CheckDestroyDistance(part)
    local playersFar = {}
    local players = Players:GetPlayers()

    for _, player in players do
        local char = player.Character
        if not char then
            continue
        end

        local rootPart = char:FindFirstChild("HumanoidRootPart")
        if not rootPart then
            continue
        end

        local distance = (rootPart.Position - part.Position).Magnitude
        if distance >= DESTROY_DISTANCE and distance < math.huge then
            table.insert(playersFar, player)
        end
    end

    if #playersFar >= #players then
        return true
    end

    return false
end

function NpcService:CheckTargetBound(partPosition, target)
    if not target then
        return
    end

    local size = target.Name ~= "BuildingHitbox" and target.Parent:GetExtentsSize() or target.Size

    if self._isPositionInsidePartXZ(partPosition, target.Position, size.X, size.Z) then
        return true
    else
        return false
    end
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