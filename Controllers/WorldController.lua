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

            if part.Name == "TradePart" then
                part.Parent = workspace:FindFirstChild("TradeParts")
            end
        end

        clone.Parent = workspace
    end

    WorldService.SpawnWorldItem:Connect(function(position, name)
        local clone = ReplicatedStorage:WaitForChild("WorldItems"):FindFirstChild(name):Clone()
        clone:SetAttribute("Key", HttpService:GenerateGUID())



        if clone:IsA("Model") then
            for _, part in clone:GetDescendants() do
                if part:IsA("BasePart") then
                    part.Anchored = true
                end
            end

            clone.Parent = workspace:WaitForChild("WorldItems")

            clone:MoveTo(position)

            for _, part in clone:GetDescendants() do
                if part:IsA("BasePart") then
                    part.Anchored = false
                end
            end
        else
            clone.Anchored = true
            clone.Parent = workspace:WaitForChild("WorldItems")
            clone.Position = position
            clone.Anchored = false
        end
    end)
end

return WorldController