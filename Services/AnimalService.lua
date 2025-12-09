local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Packages = ReplicatedStorage.Packages
local Functions = ReplicatedStorage.Functions
local Classes = ReplicatedStorage.Classes
local Animals = ReplicatedStorage.Animals

local Knit = require(Packages.knit)
local Bezier = require(Classes.BritzBezier)
local GetFishPositions = require(Functions.GetFishPositions)
local IsPartWithinBounds = require(Functions.IsPartWithinBounds)
local _getClosestPlayerRootPart = require(Functions.GetClosestPlayerRootPart)
local _getMiddlePosition = require(Functions.GetMiddlePosition)
local _createRandomPartsInRing = require(Functions.CreateRandomPartsInRing)

local MONKEY_SPEED = 8
local TIME_FOR_MONKEY_ATTACK = 8
local JUST_WATER = true

local AnimalService = Knit.CreateService({
	Name = "AnimalService",
    Client = {
        UpdateCurves = Knit.CreateSignal(),
        UpdateMonkeyCurves = Knit.CreateSignal(),
        DealDamageOnClient = Knit.CreateSignal(),
        ImpulseCharacter = Knit.CreateSignal(),
    },

    playingIntenseMusic = false,

    timeElapsed = 0,
    timeForFish = 0,
    maxDistance = 60,

    AnimalStatsPerKey = {},
    TargetPerMonkeyKey = {},
    TimePerMonkeyKey = {},
    MonkeysInAction = {},
    fishCache = {},
    curves = {},
    curvePoints = {},
    monkeyCurves = {},
    monkeyCurvePoints = {},
})

local function _getRandomRootPart()
    local rootParts = {}
    for _, player in Players:GetPlayers() do
        local character = player.Character
        if not character then
            continue
        end
        local rootPart = character:FindFirstChild("HumanoidRootPart")
        if not rootPart then
            continue
        end

        local onBoat = IsPartWithinBounds(workspace.Boat, rootPart)
        if onBoat then
            table.insert(rootParts, rootPart)
        end
    end
    if next(rootParts) then
        return rootParts[math.random(1, #rootParts)]
    end
end

function AnimalService:KnitInit()
    FishParts = Instance.new("Folder", workspace)
    FishParts.Name = "FishParts"
    MonkeyParts = Instance.new("Folder", workspace)
    MonkeyParts.Name = "MonkeyParts"
    EarthquakeParts = Instance.new("Folder", workspace)
    EarthquakeParts.Name = "EarthquakeParts"

    local function _isThereATarget()
        local count = 0
        for key, target in self.TargetPerMonkeyKey do
            count+=1

            return count
        end

        return false
    end
    
    self._createFishPart = function(startPosition)
        local part = Instance.new("Part")
        part.Anchored = false
        part.Transparency = 1
        part.Color = Color3.new(0.474509, 0.941176, 0.431372)
        part.Position = startPosition
        part.CanCollide = false
        part.Massless = true

        return part
    end

    self._projectileFish = function()
        local target = _getRandomRootPart()
        if not target then
            return
        end

        local key = HttpService:GenerateGUID()

        local startPos, endPos = GetFishPositions(workspace.Boat.Handle.Position, target.Position)
        startPos = Vector3.new(startPos.X, -1, startPos.Z)
        endPos = Vector3.new(endPos.X, -1, endPos.Z)

        self.curvePoints[key] = {
            startPos = startPos,
            targetPos = Vector3.new(target.Position.X, target.Position.Y + 10, target.Position.Z),
            endPos = endPos,
        }
        self.Client.UpdateCurves:FireAll(self.curvePoints)

        self.curves[key] = {}
        self.curves[key].t = 0
        self.curves[key].bezier = Bezier.new(startPos, Vector3.new(target.Position.X, target.Position.Y + 15, target.Position.Z), endPos)

        local tweenTime = 1 / (1 * 0.5)

        local part = self._createFishPart(startPos)

        part:SetAttribute("Key", key)
        part:SetAttribute("TweenTime", tweenTime)

        part.Touched:Connect(function(otherPart)
            if otherPart.Parent and Players:GetPlayerFromCharacter(otherPart.Parent) and not table.find(self.fishCache, part:GetAttribute("Key")) then
                table.insert(self.fishCache, part:GetAttribute("Key"))

                local humanoid = otherPart.Parent and otherPart.Parent:FindFirstChild("Humanoid")
                if humanoid and humanoid.Health > 0 then
                    humanoid.Health -= 5
                end
            end
        end)

        part.Parent = FishParts

        AudioService:PlaySoundEffectForAll("ExclamationSound", part)
    end

    self._projectileMonkey = function(part)
        local key = part:GetAttribute("Key")

        local startPos = part.Position
        local finishPos = self.TargetPerMonkeyKey[key].Position
        finishPos = Vector3.new(finishPos.X, 8, finishPos.Z)

        local reverseDirection = -(finishPos - startPos).Unit
        finishPos += (reverseDirection * 10)

        local middlePos = _getMiddlePosition(startPos, finishPos, 25)

        self.monkeyCurvePoints[key] = {
            startPos = startPos,
            middlePos = middlePos,
            finishPos = finishPos,
        }
        self.Client.UpdateMonkeyCurves:FireAll(self.monkeyCurvePoints)

        self.monkeyCurves[key] = {}
        self.monkeyCurves[key].t = 0
        self.monkeyCurves[key].bezier = Bezier.new(startPos, middlePos, finishPos)

        local tweenTime = 1 / (1 * 0.5)

        part:SetAttribute("TweenTime", tweenTime)
    end

    self._createEarthquake = function(position)
        position = Vector3.new(position.X, 0, position.Z)

        local innerRadius = 3
        local outerRadius = 15
        local numberOfParts = 60

        local partsCache = {}
        local parts = _createRandomPartsInRing(position, innerRadius, outerRadius, numberOfParts)

        for _, part in parts do
            local key = HttpService:GenerateGUID()

            part:SetAttribute("Key", key)

            part.Touched:Connect(function(otherPart)
                if partsCache and table.find(partsCache, key) or not otherPart.Parent or not Players:GetPlayerFromCharacter(otherPart.Parent) then
                    return
                end

                table.insert(partsCache, key)

                local character = otherPart.Parent
                if not character then
                    return
                end

                local rootPart = character:FindFirstChild("HumanoidRootPart")

                local humanoid = character:FindFirstChild("Humanoid")
                if not humanoid then
                    return
                end

                humanoid.Health -= 5

                -- push the character with impulse via client
                if otherPart.Parent and Players:GetPlayerFromCharacter(otherPart.Parent) then
                    local duration = (rootPart.Position - position).Magnitude / 150
                    local direction = rootPart.Position - position

                    self.Client.ImpulseCharacter:Fire(Players:GetPlayerFromCharacter(otherPart.Parent), duration, direction)
                end
            end)

            part.Parent = EarthquakeParts
        end

        local part = Instance.new("Part")
        part.Transparency = 1
        part.Position = position
        part.Anchored = true
        part.CanCollide = false
        part.Massless = true
        part.Size = Vector3.new(1, 1, 1)
        part.Parent = workspace

        AudioService:PlaySoundEffectForAll("Earthquake", part)

        task.delay(2.5, function()
            for _, part in parts do
                part:Destroy()
            end

            partsCache = nil
            part:Destroy()
        end)
    end

    local function playerAdded(player)
       
    end
    local function playerRemoving(player)
        
    end

    local isTasking = false
    local function stepped(timeGoneBy, step)
        self.timeElapsed += step

        if isTasking then
            return
        end

        isTasking = true

        local targetAmount = _isThereATarget()
        if typeof(targetAmount) == "boolean"  then
            if self.playingIntenseMusic then
                self.playingIntenseMusic = false

                AudioService:StopMusic()
                AudioService:ResumeMusic()
            end
        elseif typeof(targetAmount) == "number" then
            if targetAmount > 0 and not self.playingIntenseMusic then
                self.playingIntenseMusic = true

                AudioService:StopMusic()
                AudioService:PlayMusicForAll("Intense")
            end
        end

        -- evil fish
        for _, part in FishParts:GetChildren() do
            local key = part:GetAttribute("Key")

            self.curves[key].t += (step * 0.5)

            local newPos = self.curves[key].bezier:CalculatePositionRelativeToLength(self.curves[key].t)
            local orientation = self.curves[key].bezier:CalculateDerivativeAt(self.curves[key].t)

            part:PivotTo(CFrame.new(newPos, orientation))

            if self.curves[key].t >= 1 then
                part:Destroy()
                table.remove(self.fishCache, table.find(self.fishCache, key))
                self.curves[key] = nil
            end
        end

        -- evil monkeys
        for _, part in MonkeyParts:GetChildren() do
            local key = part:GetAttribute("Key")

            local closestRootPart, distance, player = _getClosestPlayerRootPart(part, self.maxDistance)
            if closestRootPart and not self.TargetPerMonkeyKey[key] then
                local worldPart = WorldService:CheckBounds(closestRootPart)
                if worldPart.Name ~= "Land"  then
                    continue
                end

                self.TargetPerMonkeyKey[key] = closestRootPart
            elseif self.TargetPerMonkeyKey[key] and not closestRootPart then
                self.TargetPerMonkeyKey[key] = nil
            end

            if not self.TargetPerMonkeyKey[key] then
                continue
            end

            local targetPosition = Vector3.new(self.TargetPerMonkeyKey[key].Position.X, 8, self.TargetPerMonkeyKey[key].Position.Z)

            -- if WorldService:CheckBounds(part, JUST_WATER) then
            --     continue
            -- end

            local landPosition = part:GetAttribute("LandPosition")
            local landSize = part:GetAttribute("LandSize")

            local targetOnWater = WorldService:CheckBounds(self.TargetPerMonkeyKey[key], JUST_WATER)
            local targetInBuilding = WorldService:CheckBuildingsBound(part, self.TargetPerMonkeyKey[key].Parent)
            if targetOnWater or targetInBuilding then
                if part:GetAttribute("State") ~= "None" then
                    part:SetAttribute("State", "None")
                end

                continue
            end

            if not table.find(self.MonkeysInAction, key) then
                self.TimePerMonkeyKey[key] += step

                if self.TimePerMonkeyKey[key] >= TIME_FOR_MONKEY_ATTACK then
                    self.TimePerMonkeyKey[key] = 0

                    if part:GetAttribute("State") ~= "None" then
                        part:SetAttribute("State", "None")
                    end
                    
                    table.insert(self.MonkeysInAction, key)

                    self._projectileMonkey(part)

                    AudioService:PlaySoundEffectForAll("MonkeyJump", part)

                    part:SetAttribute("State", "Jump")
                end
            end

            if table.find(self.MonkeysInAction, key) and self.monkeyCurves[key] then
                -- follow bezier curve made for monkey

                self.monkeyCurves[key].t += (step * 0.5)

                local newPos = self.monkeyCurves[key].bezier:CalculatePositionRelativeToLength(self.monkeyCurves[key].t)
                local orientation = self.monkeyCurves[key].bezier:CalculateDerivativeAt(self.monkeyCurves[key].t)

                part:PivotTo(CFrame.new(newPos, Vector3.new(self.TargetPerMonkeyKey[key].Position.X, newPos.Y, self.TargetPerMonkeyKey[key].Position.Z)))

                if self.monkeyCurves[key].t >= 1 then
                    self.monkeyCurves[key] = nil
                    table.remove(self.MonkeysInAction, table.find(self.MonkeysInAction, key))
                    part:SetAttribute("TweenTime", 0)

                    -- Todo create earthquake..
                    self._createEarthquake(part.Position)
                end
            else
                local direction = (targetPosition - part.Position).Unit
                local newPosition = part.Position + (direction * step * MONKEY_SPEED)
                local distanceFromTarget = (targetPosition - part.Position).Magnitude
                if distanceFromTarget <= 10 then
                    if part:GetAttribute("State") ~= "Idle" then
                        part:SetAttribute("State", "Idle")
                    end

                    continue
                end

                -- go to closest target
                local buildingBound = workspace:Raycast(part.Position, direction * 1.5)
                if not buildingBound or buildingBound and buildingBound.Instance.Name ~= "BuildingHitbox" then
                    if part:GetAttribute("State") ~= "Run" then
                        part:SetAttribute("State", "Run")
                    end

                    part.CFrame = CFrame.new(newPosition, targetPosition)
                end
            end
        end

        if self.timeForFish <= 0 then
            self.timeForFish = math.random(18, 38)
        end

        if RunService:IsStudio() then
            -- self.timeForFish = 2
        end

        if self.timeElapsed >= self.timeForFish then
            self.timeElapsed = 0
            self.timeForFish = math.random(18, 38)

            local numberOfFish = RunService:IsStudio() and 1 or math.random(1, 3)
            for i = 1, numberOfFish, 1 do
                self._projectileFish()
            end

            local isNightTime = WeatherService:IsNightTime()
            if isNightTime then
                
            else
                
            end
        end

        isTasking = false
    end

    for _, player in Players:GetPlayers() do
        task.spawn(playerAdded, player)
    end
    Players.PlayerAdded:Connect(playerAdded)
    Players.PlayerRemoving:Connect(playerRemoving)
    RunService.Stepped:Connect(stepped)
end

function AnimalService:KnitStart()
    AudioService = Knit.GetService("AudioService")
    WeatherService = Knit.GetService("WeatherService")
    WorldService = Knit.GetService("WorldService")
end

function AnimalService:SpawnAnimal(name: StringValue, position: Vector3, landPosition: Vector3, landSize: Vector3)
    local part = Instance.new("Part")
    part.Anchored = true
    part.Size = Vector3.new(3, 4, 1.5)
    part.Transparency = 1
    part.CanCollide = false
    part.Massless = true

    local key = HttpService:GenerateGUID()

    part:SetAttribute("Key", key)
    part:SetAttribute("MonkeyKey", key)
    part:SetAttribute("TweenTime", 0)
    part:SetAttribute("State", "None")
    part:SetAttribute("Monkey", true)
    part:SetAttribute("LandPosition", landPosition)
    part:SetAttribute("LandSize", landSize)

    local data = {
        health = 100,
    }

    self.TimePerMonkeyKey[key] = 0
    self.AnimalStatsPerKey[key] = data
    
    if name == "EvilMonkey" then
        part.Parent = MonkeyParts
    end

    part.CFrame = CFrame.new(position)
end

function AnimalService:DealDamage(key, damage)
    if not self.AnimalStatsPerKey[key] then
        return -- warn("could not find stats for animal key.", key, self.AnimalStatsPerKey[key])
    else
        if self.AnimalStatsPerKey[key].health > 0 then
            self.AnimalStatsPerKey[key].health -= damage

            if self.AnimalStatsPerKey[key].health <= 0 then
                for _, part in MonkeyParts:GetChildren() do
                    if part:GetAttribute("Key") == key then
                        part:Destroy()

                        self.TargetPerMonkeyKey[key] = nil
                    end
                end
            end

            self.Client.DealDamageOnClient:FireAll(key, damage)
        end
    end

    return true
end

function AnimalService.Client:DealDamage(_player, key, damage)
    return self.Server:DealDamage(key, damage)
end

return AnimalService