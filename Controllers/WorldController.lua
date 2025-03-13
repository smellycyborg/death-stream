local HttpService = game:GetService("HttpService")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Packages = ReplicatedStorage:WaitForChild("Packages")
local WorldStructures = ReplicatedStorage:WaitForChild("WorldStructures")
local MainBuildings = ReplicatedStorage:WaitForChild("MainBuildings")

local Knit = require(Packages:WaitForChild("knit"))

local player = Players.LocalPlayer

local WorldController = Knit.CreateController({
    Name = "WorldController",

    land = {},
    water = {},
    waterRendered = {},
    landRendered = {},
    modelsRendered = {},
    rendered = {},
})

function WorldController:KnitInit()
    BagController = Knit.GetController("BagController")

    task.spawn(function()
        for _, part in workspace:GetDescendants() do
            if part.Name == "AnchorPoint" then
                part.Transparency = 1
            end
        end
    end)

    workspace.ChildAdded:Connect(function(child)
        for _, part in child:GetDescendants() do
            if part.Name == "AnchorPoint" then
                part.Transparency = 1
            end
        end
    end)
end

function WorldController:KnitStart()
    WorldService = Knit.GetService("WorldService")

    local function spawnMainBuilding(info)
        local modelName = info.name
        local position = info.pos

        local model = MainBuildings:FindFirstChild(modelName)
        local anchorPoint = model:FindFirstChild("AnchorPoint")
        anchorPoint.Transparency = 1

        local clone = model:Clone()
        for _, part in clone:GetDescendants() do
            if part:IsA("Folder") then
                for _, instance in part:GetChildren() do
                    instance.Parent = workspace:FindFirstChild(part.Name)
                end
            end

            if part:IsA("MeshPart") or part:IsA("Part") or part:IsA("BasePart") then
                local offset = position - anchorPoint.Position
                local newPosition = part.Position + offset

                part.CFrame = CFrame.new(newPosition) * (part.CFrame - part.Position)
            end

            if part.Name == "TradePart" then
                part.Parent = workspace:FindFirstChild("TradeParts")
            end
        end

        clone.Parent = workspace
    end

    if workspace:FindFirstChild("ModelParts") then
        for _, modelPart in workspace:FindFirstChild("ModelParts"):GetChildren() do
            local modelName = modelPart:GetAttribute("ModelName")
            local model = WorldStructures:FindFirstChild(modelName)
            
            local clone = model:Clone()
            clone.Parent = workspace
            clone:MoveTo(modelPart.Position)

            for _, part in clone:GetDescendants() do
                if part:GetAttribute("PickUp") then
                    part.Parent = workspace:WaitForChild("WorldItems")
                end
            end
        end
    end
    workspace:WaitForChild("ModelParts").ChildAdded:Connect(function(modelPart)
        local modelName = modelPart:GetAttribute("ModelName")
        local model = WorldStructures:FindFirstChild(modelName)
        
        local clone = model:Clone()
        clone.Parent = workspace
        clone:MoveTo(modelPart.Position)

        for _, part in clone:GetDescendants() do
            if part:GetAttribute("PickUp") then
                part.Parent = workspace:WaitForChild("WorldItems")
            end
        end
    end)
end

return WorldController