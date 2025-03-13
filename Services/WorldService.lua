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
local WorldStructures = ReplicatedStorage.WorldStructures
local MainBuildings = ReplicatedStorage.MainBuildings

local Knit = require(Packages.knit)

local WorldService = Knit.CreateService({
	Name = "WorldService",
    Client = {
        SpawnParts = Knit.CreateSignal(),
        SpawnModel = Knit.CreateSignal(),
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
})

local function spawnLand(info)
    local part = Instance.new("Part")
    part.Name = "Land"
    part.Size = Vector3.new(info.sizeX, 22, info.sizeZ)
    part.CFrame = CFrame.new(Vector3.new(info.position.x, 0 - part.Size.Y / 2, info.position.z))
    part.Anchored = true
    part.Color = info.landColor
    part.Material = Enum.Material.Sand
    part.Parent = LandParts
end

local function spawnWater(info, size)
    local pos = Vector3.new(info.positionX, -0.5 - 10, info.positionZ)
    local part = Instance.new("Part")
    part.Name = "Water"
    part.Size = size
    part.Position = pos
    part.Anchored = true
    part.CanCollide = false
    part.Massless = true
    part.Color = Color3.fromRGB(71, 97, 153)
    part.Material = Enum.Material.SmoothPlastic
    part.Parent = workspace:WaitForChild("WaterParts")

    local ground = Instance.new("Part")
    ground.Name = "Ground"
    ground.Size = Vector3.new(1000, 1, 1000)
    ground.Position = Vector3.new(info.positionX, -0.5 - part.Size.Y, info.positionZ)
    ground.Anchored = true
    ground.CanCollide = true
    ground.Color = Color3.fromRGB(68, 44, 37)
    ground.Material = Enum.Material.Ground
    ground.Parent = GroundParts
end

function getRandomPosition(position, sizeX, sizeZ, modelSize)
    local minX = position.X - sizeX / 2 + modelSize.X / 2
    local maxX = position.X + sizeX / 2 - modelSize.X / 2
    local minZ = position.Z - sizeZ / 2 + modelSize.Z / 2
    local maxZ = position.Z + sizeZ / 2 - modelSize.Z / 2

    local randomX = math.random(minX, maxX)
    local randomZ = math.random(minZ, maxZ)

    return Vector3.new(randomX, 0.5 + modelSize.Y / 2, randomZ)
end

local function spawnModel(info)
    local worldStructures = {}
    for _, model in WorldStructures:GetChildren() do
        table.insert(worldStructures, model.Name)
    end

    local randomIndex = math.random(1, #worldStructures)
    local modelName = worldStructures[randomIndex]
    local position = info.position

    local model = WorldStructures:FindFirstChild(modelName)
    local anchorPoint = model:FindFirstChild("AnchorPoint")

    local ranmdomPosition = getRandomPosition(position, info.sizeX, info.sizeZ, model:GetExtentsSize())

    local part = Instance.new("Part")
    part.Transparency = 1
    part.Anchored = true
    part.CanCollide = false
    part.Massless = true
    part.Size = model:GetExtentsSize()
    part.Position = ranmdomPosition

    part:SetAttribute("ModelName", modelName)

    part.Parent = ModelParts
end

local function spawnMainBuilding(info)
    local modelName = "GearStore"
    local position = info.position

    local model = MainBuildings:FindFirstChild(modelName)
    local anchorPoint = model:FindFirstChild("AnchorPoint")
    anchorPoint.Transparency = 1

    local ranmdomPosition = getRandomPosition(position, info.sizeX, info.sizeZ, model:GetExtentsSize())

    local clone = model:Clone()
    clone.Parent = workspace

    clone:MoveTo(ranmdomPosition)

    for _, part in clone:GetDescendants() do
        if part:IsA("Folder") then
            for _, instance in part:GetChildren() do
                instance.Parent = workspace:FindFirstChild(part.Name)
            end
        end

        if part.Name == "TradePart" then
            part.Parent = workspace:FindFirstChild("TradeParts")
        end
    end
end

local function isPositionInsidePartXZ(partPos, position, sizeX, sizeZ)
    local size = Vector3.new(sizeX, 0, sizeZ) / 2
    
    return (math.abs(position.X - partPos.X) <= size.X) and
    (math.abs(position.Z - partPos.Z) <= size.Z)
end

local function generateMobsPerBoatPosition(y)
    for i = 1, 1, 1 do
        local randomPos = getRandomPosition(workspace.Boat.Anchor.Position, 100, 100, Vector3.new(3, 4, 1.5))

        if isPositionInsidePartXZ(randomPos, Vector3.zero, 900, 900) then
            continue
        end

        NpcService:SpawnMobsWithPositions({{x = randomPos.X, z = randomPos.Z, y = y}})
    end
end

local function generateRandomMap()
    local count = 0
    for _, part in LandParts:GetChildren() do
        count+=1

        local info = {
            position = part.Position,
            sizeX = part.Size.X,
            sizeZ = part.Size.Z,
        }

        spawnModel(info)
        task.defer(function()
            spawnModel(info)
        end)
        -- generateMobsPerLand(part, 3)

        -- if count >= 20 then
        --     count = 0

        --     spawnMainBuilding(info)
        -- end
    end
end

local function createWaterAndLandParts()
    local startPosition = Vector3.zero
    local numParts = 80 -- Since each part is 1000 studs long, 80 parts make up 80k studs
    local partSize = Vector3.new(110, 20, 1000) -- Width: 35, Height: 1, Length: 1000
    
    for i = 0, numParts - 1 do
        local waterPart = Instance.new("Part")
        waterPart.Size = partSize
        waterPart.Position = startPosition + Vector3.new(0, 0 - (partSize.Y / 2), i * 1000)
        waterPart.Color = Color3.fromRGB(71, 97, 153)
        waterPart.Anchored = true
        waterPart.CanCollide = false
        waterPart.Material = Enum.Material.Water
        waterPart.Name = "Water"
        waterPart.Parent = WaterParts

        local groundSize = Vector3.new(110, 2, 1000) -- Same width and length as water, slightly thicker
        local groundPart = Instance.new("Part")
        groundPart.Size = groundSize
        groundPart.Position = waterPart.Position + Vector3.new(0, 0 - waterPart.Size.Y, 0) -- Positioned below the water
        groundPart.Anchored = true
        groundPart.Material = Enum.Material.Sand
        groundPart.Name = "Ground"
        groundPart.Parent = GroundParts

        local landSize = Vector3.new(1000, 30, 1000) -- Width: 100, Height: 5, Length: 1000
        local leftPos = Vector3.new(-555, 1 - 5, 0)
        local rightPos = Vector3.new(555, 1 - 5, 0)
        local function createLandPart(pos)
            local part = Instance.new("Part")
            part.Size = landSize
            part.Position = waterPart.Position + pos -- Offset to the left
            part.Anchored = true
            part.Color = Color3.fromRGB(179, 142, 81)
            part.Material = Enum.Material.Sand
            part.Name = "Land"
            part.Parent = LandParts
        end
        createLandPart(leftPos)
        createLandPart(rightPos)
    end
end

function WorldService:KnitInit()
    local startPosition = Vector3.new(0, 0.5, 0)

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

    local function playerAdded(player)
        self.RenderedPerPlayer[player] = {}

        self.Client.SpawnParts:Fire(player, self.grid, self.land, self.models, self.mainBuildingsToRender)
    end
    local function playerRemoving(player)
        if self.RenderedPerPlayer[player] then
            self.RenderedPerPlayer[player] = nil
        end
    end
    
    Knit.OnStart():andThen(function()
        createWaterAndLandParts()
        generateRandomMap()
    end):catch(warn)

    RunService.Heartbeat:Connect(function(step)
        self.timeElapsed += step

        if self.timeElapsed >= 60 then
            self.timeElapsed = 0

            generateMobsPerBoatPosition(3)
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
end

function WorldService:CheckBounds(partPos)
    for _, info in self.land do
        if self._isPositionInsidePartXZ(partPos, info.position, info.sizeX, info.sizeZ) then
            local models
            if info.occupied then
                models = self.mainBuildingsToRender[info.key]
            else
                models = self.models[info.key]
            end
            return true, models
        end
    end

    return false
end

return WorldService