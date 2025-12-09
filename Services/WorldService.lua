--[[
    for spawning models from the none overlapping function

    -- Example usage:
    local partSize = Vector3.new(10, 10, 5)
    local modelSize = Vector3.new(2, 2, 2)
    local positions = getNonOverlappingPositions(
        workspace.Land.Position,
        workspace.Land.Size, 
        game.ReplicatedStorage:WaitForChild("Model").Size,
        4,
        5
    )
    for _, pos in ipairs(positions) do
        local clone = game.ReplicatedStorage:WaitForChild("Model"):Clone()
        clone.Position = pos
        clone.Parent = workspace
    end

]]

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Packages = ReplicatedStorage.Packages
local Functions = ReplicatedStorage.Functions
local Config = ReplicatedStorage.Config
local WorldStructures = ReplicatedStorage.WorldStructures
local MainBuildings = ReplicatedStorage.MainBuildings
local WorldItems = ReplicatedStorage.WorldItems
local Style = ReplicatedStorage.Style
local Animals = ReplicatedStorage.Animals

local Knit = require(Packages.knit)
local IsPartWithinBounds = require(Functions.IsPartWithinBounds)
local GetPositionForBuilding = require(Functions.GetPositionForBuilding)
local GetPositionForModel = require(Functions.GetPositionForModel)
local GetRandomColor = require(Functions.GetRandomColor)
local BuildingColors = require(Config.BuildingColors)
local _offsetX = require(Functions.OffsetX)

local shouldSpawnBuilding = false

local WorldService = Knit.CreateService({
	Name = "WorldService",
    Client = {
        SpawnParts = Knit.CreateSignal(),
        SpawnWorldItem = Knit.CreateSignal(),
        SpawnLand = Knit.CreateSignal(),
        SpawnMainBuildings = Knit.CreateSignal(),
        CleanUp = Knit.CreateSignal(),
    },

    timeElapsed = 0,
    models = {},

    RenderedPerPlayer = {},
    renderedAreas = {},
    mobPositions = {},
    mobPositionsPerWater = {},
    mainBuildings = {},
    mainBuildingsToRender = {},
    spawnCache = {},
})

local function isPositionInsidePartXZ(partPos, position, sizeX, sizeZ)
    local size = Vector3.new(sizeX, 0, sizeZ) / 2
    
    return (math.abs(position.X - partPos.X) <= size.X) and
    (math.abs(position.Z - partPos.Z) <= size.Z)
end

function isWithinBounds(fixedPart, movingPart)
    -- Get the position and size of the fixed part
    local fixedPosition = fixedPart.Position
    local fixedSize = fixedPart.Size
    
    -- Get the position and size of the moving part
    local movingPosition = movingPart.Position
    local movingSize = movingPart.Size
    
    -- Calculate the edges of the fixed part
    local fixedLeft = fixedPosition.X - fixedSize.X / 2
    local fixedRight = fixedPosition.X + fixedSize.X / 2
    local fixedTop = fixedPosition.Y - fixedSize.Y / 2
    local fixedBottom = fixedPosition.Y + fixedSize.Y / 2
    local fixedFront = fixedPosition.Z - fixedSize.Z / 2
    local fixedBack = fixedPosition.Z + fixedSize.Z / 2
    
    -- Calculate the edges of the moving part's next position
    local movingLeft = movingPosition.X - movingSize.X / 2
    local movingRight = movingPosition.X + movingSize.X / 2
    local movingTop = movingPosition.Y - movingSize.Y / 2
    local movingBottom = movingPosition.Y + movingSize.Y / 2
    local movingFront = movingPosition.Z - movingSize.Z / 2
    local movingBack = movingPosition.Z + movingSize.Z / 2
    
    -- Check if the moving part's next position is within the fixed part's bounds
    if movingLeft >= fixedLeft and movingRight <= fixedRight and
       movingTop >= fixedTop and movingBottom <= fixedBottom and
       movingFront >= fixedFront and movingBack <= fixedBack then
        return true
    else
        return false
    end
end

function getRandomPosition(position, sizeX, sizeZ, modelSize, isZombie)
    local minX = position.X - sizeX / 2 + modelSize.X / 2
    local maxX = position.X + sizeX / 2 - modelSize.X / 2
    local minZ = position.Z - sizeZ / 2 + modelSize.Z / 2
    local maxZ = position.Z + sizeZ / 2 - modelSize.Z / 2

    local randomX = math.random(minX, maxX)
    
    if not isZombie then
        repeat
            task.wait()

            randomX = math.random(minX, maxX)
        until math.abs(randomX) >= 75 and math.abs(randomX) <= 350
    end

    local randomZ = math.random(minZ, maxZ)

    return Vector3.new(randomX, 1 + modelSize.Y / 2, randomZ)
end

local function getRandomIndianPosition(landPosition, xOrigin, minDistance, maxDistance, landSize)
    local randomX = math.random(minDistance, maxDistance)
    local direction = math.random(2) == 1 and 1 or -1 -- Randomly decide left or right
    randomX = xOrigin + (randomX * direction)

    local distance = math.abs(xOrigin - randomX)
    if distance < minDistance or distance > maxDistance then
        return false -- If the distance doesn't meet the criteria, return false
    end

    local clampedX = math.clamp(randomX, landPosition.X - landSize.X / 2, landPosition.X + landSize.X / 2)
    local newZ = math.random(landPosition.Z - landSize.Z / 2, landPosition.Z + landSize.Z / 2)

    return Vector3.new(clampedX, landPosition.Y, newZ)
end

local function spawnModel(info)
    local worldStructures = {}
    for _, model in WorldStructures:GetChildren() do
        table.insert(worldStructures, model.Name)
    end

    local randomInfo = RngService:GetItemWithLuck(1, "WorldStructures")
    local modelName = randomInfo.name
    local model = WorldStructures:FindFirstChild(modelName)
    local modelSize = model:GetExtentsSize()
    local rotationY = -180

    local destroyFire = false
    if modelName == "SingleHome" then
        local randomNumber = math.random(1, 3)
        if randomNumber ~= 3 then
            destroyFire = true
        end
    end

    local position = info.position
    if not info.isTown then
        position = info.position

        position = getRandomPosition(position, info.sizeX, info.sizeZ, modelSize)

        if isPositionInsidePartXZ(Vector3.zero, position, 500, 500) then
            return
        else
            for _, mod in Models:GetChildren() do
                local modSize = mod:GetExtentsSize()
                if IsPartWithinBounds(
                    {Position = mod:GetAttribute("Position"), Size = modSize},
                    {Position = position, Size = model:GetExtentsSize()}
                ) then
                    return
                end
            end

            for _, mod in Styles:GetChildren() do
                local modSize = mod:GetExtentsSize()
                if IsPartWithinBounds(
                    {Position = mod:GetAttribute("Position"), Size = modSize},
                    {Position = position, Size = model:GetExtentsSize()}
                ) then
                    return
                end
            end
        end
    elseif info.isTown then
        local direction = (Vector3.new(info.landPos.X, 0, 0) - Vector3.new(info.landPos.X, 0, info.landPos.Z)).Unit

        local posX, posZ, rotY = GetPositionForModel(
            info.landPos.X,
            info.landPos.Z,
            modelSize.X,
            modelSize.Z,
            info.i,
            info.townSize,
            30,
            direction
            -- info.landSize.X,
            -- info.landSize.Z,
        )

        rotationY = rotY

        local posY = 1 + modelSize.Y / 2
        position = Vector3.new(posX, posY, posZ)
    end
    
    local clone = model:Clone()

    local colors = {}
    if BuildingColors[modelName] then
        for _, part in clone:GetDescendants() do
            if part:IsA("Part") or part:IsA("BasePart") or part:IsA("MeshPart") then
                part.Anchored = true

                if BuildingColors[modelName][tostring(part.Material.Name)] and not colors[tostring(part.Material.Name)] then
                    colors[tostring(part.Material.Name)] = GetRandomColor(BuildingColors[modelName][tostring(part.Material.Name)])
                end
            end
        end
    end

    clone.Parent = Models
    clone:SetAttribute("Position", position)
    clone:PivotTo(CFrame.new(position, Vector3.new(workspace.Boat.Handle.Position.X, position.Y, position.Z)) * CFrame.Angles(0, math.rad(180), 0))

    for _, part in clone:GetDescendants() do
        if part:IsA("Model") and part.Name == "Fire" and destroyFire == true then
            part:Destroy()
        end

        if part:IsA("Part") or part:IsA("BasePart") or part:IsA("MeshPart") then
            -- part.Anchored = false

            if colors[tostring(part.Material.Name)] then
                local rgbValues = colors[tostring(part.Material.Name)]
                part.Color = rgbValues
            end
        end

        if part:GetAttribute("PickUp") then
            part:Destroy()
        elseif part.Name == "BuildingHitbox" then
            part.Transparency = 1
        end
    end
end

local function spawnMainBuilding(info, name)
    local modelName = name or "GearStore"
    local position = info.position

    local model = MainBuildings:FindFirstChild(modelName)
    local anchorPoint = model:FindFirstChild("AnchorPoint")
    anchorPoint.Transparency = 1

    local ranmdomPosition = getRandomPosition(position, info.sizeX, info.sizeZ, model:GetExtentsSize())

    local clone = model:Clone()
    clone.Parent = workspace

    if modelName == "GearStore" then
        position = Vector3.new(150, position.Y, position.Z)
    else
        position = Vector3.new(106, position.Y, position.Z)
    end

    clone:MoveTo(position)

    for _, part in clone:GetDescendants() do
        if part.Name == "Coal" and info.isTutorial then
            local tutorialPart = Instance.new("Part")
            tutorialPart.Name = "Tutorial_2"
            tutorialPart.Size = Vector3.new(1, 1, 1)
            tutorialPart.Position = clone:FindFirstChild("Coal", true).PrimaryPart.Position
            tutorialPart.Transparency = 1
            tutorialPart.Anchored = true
            tutorialPart.CanCollide = false
            tutorialPart.Parent = workspace

            part:SetAttribute("TutorialName", "Tutorial_2")
        end

        if part.Name == "TradePart" then
            part.Parent = workspace:FindFirstChild("TradeParts")
        end
    end

    if clone:FindFirstChildOfClass("Folder") and clone:FindFirstChildOfClass("Folder").Name == "StoreItems" then
        for _, instance in clone:FindFirstChildOfClass("Folder"):GetChildren() do
            instance.Parent = workspace:FindFirstChild("StoreItems")
        end
    end
end

local function generateMobsPerBoatPosition(y, name)
    -- for i = 1, 1, 1 do
        local randomPos = getRandomPosition(workspace.Boat.Anchor.Position, 300, 300, Vector3.new(3, 4, 1.5), true)

        if isPositionInsidePartXZ(Vector3.zero, randomPos, 500, 500)
        or isPositionInsidePartXZ(workspace.Boat.Anchor.Position, randomPos, workspace.Boat:GetExtentsSize().X, workspace.Boat:GetExtentsSize().Z) then
            return
            -- continue


            -- repeat
            --     task.wait()

            --     randomPos = getRandomPosition(workspace.Boat.Anchor.Position, 100, 100, Vector3.new(3, 4, 1.5), true)
            -- until not isPositionInsidePartXZ(randomPos, Vector3.zero, 900, 900)
            -- and not isPositionInsidePartXZ(randomPos, workspace.Boat.Anchor.Position, workspace.Boat:GetExtentsSize().X, workspace.Boat:GetExtentsSize().Z)
        end

        NpcService:SpawnMobsWithPositions({{x = randomPos.X, z = randomPos.Z, y = y}}, name)
    -- end
end

local function createWaterAndLandParts()
    local startPosition = Vector3.zero
    local numParts = 80 -- Since each part is 1000 studs long, 80 parts make up 80k studs
    local partSize = Vector3.new(110, 20, 1000) -- Width: 35, Height: 1, Length: 1000
    
    for i = 0, numParts - 1 do
        local newPos = startPosition + Vector3.new(0, 0 - (partSize.Y / 2), i * 1000)
        local waterPart = Instance.new("Part")
        waterPart.Size = partSize
        waterPart.Position = newPos
        waterPart.Color = Color3.fromRGB(71, 97, 153)
        waterPart.Anchored = true
        waterPart.CanCollide = false
        waterPart.Transparency = 0
        waterPart.Material = Enum.Material.Water
        waterPart.Name = "Water"
        waterPart.Parent = WaterParts

        local groundSize = Vector3.new(110, 2, 1000) -- Same width and length as water, slightly thicker
        local groundPart = Instance.new("Part")
        groundPart.Size = groundSize
        groundPart.Position = waterPart.Position + Vector3.new(0, 0 - waterPart.Size.Y / 2, 0) -- Positioned below the water
        groundPart.Anchored = true
        groundPart.Material = Enum.Material.Sand
        groundPart.Name = "Ground"
        groundPart.Parent = GroundParts

        local landSize = Vector3.new(1000, 30, 1000) -- Width: 100, Height: 5, Length: 1000
        local leftPos = Vector3.new(-555, 1 - 5, 0)
        local rightPos = Vector3.new(555, 1 - 5, 0)
        local function createLandPart(pos)
            local landPos = waterPart.Position + pos
            local part = Instance.new("Part")
            part.Size = landSize
            part.Position = landPos  -- Offset to the left
            part.Anchored = true
            part.Color = Color3.fromRGB(67, 143, 84)
            part.Material = Enum.Material.Grass
            part.Name = "Land"

            part:SetAttribute("Key", HttpService:GenerateGUID())

            part.Parent = LandParts
        end
        createLandPart(leftPos)
        createLandPart(rightPos)
    end
end

local function generateRandomMap()
    local count = 0
    local indianCount = 0
    local townCount = 0
    local randomTownCount = math.random(1, 6)
    local randomIndianCount = math.random(6, 9)
    local mainBuildingCount = math.random(4, 7)

    local function getRandomPos(baseX, baseZ, sizeX, sizeZ)
        local offsetX = math.random(-sizeX / 2, sizeX / 2)
        local offsetZ = math.random(-sizeZ / 2, sizeZ / 2)
        
        local newX = baseX + offsetX
        local newZ = baseZ + offsetZ
        
        return Vector3.new(newX, 0, newZ) -- Assuming Y stays the same
    end

    local function generateIndians(landPosition, landSize)
        for i = 1, math.random(1, 5) do
            local randomPos = getRandomIndianPosition(landPosition, 0, 45, 150, landSize)

            NpcService:SpawnIndian(randomPos)
        end
    end

    local function generateTown(landPos, landSize)
        local townSize = math.random(3, 8)

        for i = 1, townSize, 1 do
            spawnModel({
                isTown = true,
                townSize = townSize,
                i = i,
                landPos = landPos,
                landSize = landSize,
            })
        end
    end

    local function spawnItem(info)
        local name = info.name
        local position = info.position

        local clone = WorldItems:FindFirstChild(name):Clone()
        clone:SetAttribute("Key", HttpService:GenerateGUID())
        if info.tutorialName then
            clone:SetAttribute("TutorialName", info.tutorialName)
        end
        clone.Parent = workspace.WorldItems

        if clone:IsA("Model") then
            clone:MoveTo(position)
        else
            clone.Position = position
        end
    end

    local function checkModelBounds(position, size)
        for _, model in Models:GetChildren() do
            local modelPos = model:GetBoundingBox().Position
            local modelSize = model:GetExtentsSize()

            if IsPartWithinBounds({Position = modelPos, Size = modelSize}, {Position = position, Size = size}) then
                return true
            end
        end

        return false
    end

    spawnMainBuilding({
        position = Vector3.new(150, 1, 0),
        sizeX = 50,
        sizeZ = 50,
        isTutorial = true,
    })
    spawnMainBuilding({
        position = Vector3.new(106, 9, 39),
        sizeX = 50,
        sizeZ = 50,
    }, "TradePost")

    spawnItem({
        position = Vector3.new(103, 5, 39),
        name = "GoldBar",
        tutorialName = "Tutorial_1"
    })

    local part = Instance.new("Part")
    part.Name = "Tutorial_1"
    part.Size = Vector3.new(1, 1, 1)
    part.Position = Vector3.new(103, 2, 39)
    part.Transparency = 1
    part.Anchored = true
    part.CanCollide = false
    part.Parent = workspace

    local tutorialPart = Instance.new("Part")
    tutorialPart.Name = "Tutorial_3"
    tutorialPart.Size = Vector3.new(1, 1, 1)
    tutorialPart.Position = workspace.Boat.Hatch:GetPivot().Position
    tutorialPart.Transparency = 1
    tutorialPart.Anchored = true
    tutorialPart.CanCollide = false
    tutorialPart.Parent = workspace

    for _, water in WaterParts:GetChildren() do
        local waterPos = water.Position
        local waterSize = water.Size

        for _ = 1, 4, 1 do
            local waterPlant = Style.WaterPlant
            local randomPos = getRandomPos(waterPos.X, waterPos.Z, waterSize.X, waterSize.Z)

            if isPositionInsidePartXZ(workspace.Boat.Handle.Position, randomPos, workspace.Boat:GetExtentsSize().X, workspace.Boat:GetExtentsSize().Z) then
                continue
            end

            local clone = waterPlant:Clone()
            clone:SetAttribute("Position", randomPos)
            clone.Parent = Styles

            clone:MoveTo(randomPos)
        end
    end

    for _, part in LandParts:GetChildren() do
        local key = part:GetAttribute("Key")

        count += 1
        indianCount += 1
        townCount += 1

        local info = {
            position = part.Position,
            sizeX = part.Size.X,
            sizeZ = part.Size.Z,
        }

        if indianCount >= randomIndianCount then
            indianCount = 0
            randomIndianCount = math.random(6, 9)
            
            generateIndians(part.Position, part.Size)
        end

        if count >= mainBuildingCount then
            count = 0
            mainBuildingCount = math.random(4, 7)

            local tab = {nil, "TradePost"}

            spawnMainBuilding(info, tab[math.random(1, #tab)])
        elseif townCount >= randomTownCount then
            townCount = 0
            randomTownCount = math.random(5, 10)

            table.insert(WorldService.spawnCache, key)

            local randomX = math.random(150, 250)
            if part.Position.X < 0 then
                randomX = -randomX
            end
            local townPos = Vector3.new(randomX, part.Position.Y, part.Position.Z)
            generateTown(townPos, part.Size)

            local animalPos = _offsetX(Vector3.new(part.Position.X, 8, part.Position.Z))
            if not WorldService:CheckBuildingsBound({Position = animalPos, Size = Animals:FindFirstChild("EvilMonkey"):GetExtentsSize()}) then
                AnimalService:SpawnAnimal("EvilMonkey", animalPos, part.Position, part.Size)
            end

            for i = 1, 6, 1 do
                local randomPos = getRandomPosition(part.Position, 425, 425, Vector3.new(3, 4, 1.5), true)
                if not WorldService:CheckBuildingsBound({Position = randomPos, Size = Vector3.new(2, 4, 2)}) then
                    NpcService:SpawnMobsWithPositions({{x = randomPos.X, z = randomPos.Z, y = 3}}, "Zombie")
                end
            end
        elseif not table.find(WorldService.spawnCache, key) then
            spawnModel(info)
        end
    end

    -- // Spawn World Items
     for _, model in Models:GetChildren() do
        local modelSize = model:GetExtentsSize() / 1.05
        local ranmdomPosition = model:GetAttribute("Position")
        local randomNumber = math.random(1, 4)
        
        for i = 1, randomNumber , 1 do
            local randomInfo = RngService:GetItemWithLuck(1, "WorldItems")
    
            local randomItemName = randomInfo.name
            local randomItem = WorldItems:FindFirstChild(randomItemName)
    
            local itemClone = randomItem:Clone()
            itemClone.Parent = workspace.WorldItems
    
            if itemClone:IsA("Model") then
                local itemSize = itemClone:GetExtentsSize()
                local randomPos = getRandomPosition(ranmdomPosition, modelSize.X, modelSize.Z, itemSize)
    
                itemClone:PivotTo(CFrame.new(Vector3.new(randomPos.X, 3, randomPos.Z)))
            else
                local itemSize = itemClone.Size
                local randomPos = getRandomPosition(ranmdomPosition, modelSize.X, modelSize.Z, itemSize)
    
                itemClone:PivotTo(CFrame.new(Vector3.new(randomPos.X, 3, randomPos.Z)))
            end
    
            itemClone:SetAttribute("Key", HttpService:GenerateGUID())
        end
    end

    for _, land in LandParts:GetChildren() do
        local landPos = land.Position
        local landSize = land.Size

        for _ = 1, 3, 1 do
            local tree = Style.SphereTree
            local treeSize = tree:GetExtentsSize()
            local randomPos = getRandomPos(landPos.X, landPos.Z, landSize.X, landSize.Z)

            if checkModelBounds(randomPos, treeSize) then
                continue
            end

            local clone = tree:Clone()
            clone:SetAttribute("Position", randomPos)
            clone.Parent = Styles

            clone:MoveTo(Vector3.new(randomPos.X, part.Position.Y + treeSize.Y / 2, randomPos.Z))
        end

        for _ = 1, 2, 1 do
            local tree = Style.BlueSphereTree
            local treeSize = tree:GetExtentsSize()
            local randomPos = getRandomPos(landPos.X, landPos.Z, landSize.X, landSize.Z)

            if checkModelBounds(randomPos, treeSize) then
                continue
            end

            local clone = tree:Clone()
            clone:SetAttribute("Position", randomPos)
            clone.Parent = Styles

            clone:MoveTo(Vector3.new(randomPos.X, part.Position.Y + treeSize.Y / 2, randomPos.Z))
        end

        for _ = 1, 2, 1 do
            local lightPost = Style.LightPost
            local size = lightPost:GetExtentsSize()
            local randomPos = getRandomPos(landPos.X, landPos.Z, landSize.X, landSize.Z)

            if checkModelBounds(randomPos, size) then
                continue
            end

            local clone = lightPost:Clone()
            clone:SetAttribute("Position", randomPos)
            clone.Parent = Styles

            clone:MoveTo(Vector3.new(randomPos.X, part.Position.Y + size.Y / 2, randomPos.Z))
        end
    end
end

function WorldService:KnitInit()
    WaterParts = Instance.new("Folder", workspace)
    WaterParts.Name = "WaterParts"
    GroundParts = Instance.new("Folder", workspace)
    GroundParts.Name = "GroundParts"
    LandParts = Instance.new("Folder", workspace)
    LandParts.Name = "LandParts"
    ModelParts = Instance.new("Folder", workspace)
    ModelParts.Name = "ModelParts"
    StoreItems = Instance.new("Folder", workspace)
    StoreItems.Name = "StoreItems"
    Styles = Instance.new("Folder", workspace)
    Styles.Name = "Styles"
    Models = Instance.new("Folder", workspace)
    Models.Name = "Models"

    self._isPositionInsidePartXZ = function(partPos, movingPartPos, sizeX, sizeZ)
        local size = Vector3.new(sizeX, 0, sizeZ) / 2
    
        return (math.abs(movingPartPos.X - partPos.X) <= size.X) and
               (math.abs(movingPartPos.Z - partPos.Z) <= size.Z)
    end

    local function playerAdded(player)
        self.RenderedPerPlayer[player] = {}

        -- WorldService.Client.SpawnWorldItem:FireAll(Vector3.new(100, 5, 35), "GoldBar")
    end
    local function playerRemoving(player)
        if self.RenderedPerPlayer[player] then
            self.RenderedPerPlayer[player] = nil
        end
    end
    
    Knit.OnStart():andThen(function()
        createWaterAndLandParts()
        task.defer(function()
            generateRandomMap()
        end)
    end):catch(warn)

    local randomMobCount = math.random(38, 51)
    local randomEvilCount = math.random(42, 54)
    local evilTimeElapsed = 0
    RunService.Heartbeat:Connect(function(step)
        self.timeElapsed += step
        evilTimeElapsed += step

        if self.timeElapsed >= randomMobCount then
            self.timeElapsed = 0
            randomMobCount = math.random(38, 51)

            generateMobsPerBoatPosition(3, "Zombie")
        end

        if evilTimeElapsed >= randomEvilCount then
            evilTimeElapsed = 0
            randomEvilCount = math.random(42, 54)

            generateMobsPerBoatPosition(3, "EvilGirl")
        end
    end)

    for _, player in Players:GetPlayers() do
        task.spawn(playerAdded, player)
    end
    Players.PlayerAdded:Connect(playerAdded)
    Players.PlayerRemoving:Connect(playerRemoving)
end

function WorldService:KnitStart()
    NpcService = Knit.GetService("NpcService")
    RngService = Knit.GetService("RngService")
    AnimalService = Knit.GetService("AnimalService")
end

function WorldService:CheckBounds(movingPart, justWater)
    if not justWater then
        for _, part in LandParts:GetChildren() do
            if IsPartWithinBounds(part, movingPart) then
                return part
            end
        end
    end

    for _, part in WaterParts:GetChildren() do
        if IsPartWithinBounds(part, movingPart) then
            return part
        end
    end

    return false
end

function WorldService:CheckBuildingsBound(movingPart)
    -- for _, model in Models:GetChildren() do
    --     if model:IsA("Model") then
    --         if IsPartWithinBounds(model, movingPart) then
    --             return true
    --         end
    --     end
    -- end
    for _, part in Models:GetDescendants() do
        if part.Name == "BuildingHitbox" then
            if IsPartWithinBounds(part, movingPart) then
                return true
            end
        end
    end
end

return WorldService