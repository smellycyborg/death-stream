local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Packages = ReplicatedStorage:WaitForChild("Packages")
local Projectiles = ReplicatedStorage:WaitForChild("Projectiles")

local Knit = require(Packages:WaitForChild("knit"))
local Signal = require(Packages:WaitForChild("signal"))

local FleshChunk = Projectiles:WaitForChild("FleshChunk")

local player = Players.LocalPlayer

local START_SPEED = 23

local FleshController = Knit.CreateController({
    Name = "FleshController",
    Signals = {
        DeployFleshFromClient = Signal.new(),
    },

    chunks = {},
})

function FleshController:KnitInit()
    local taskingChunks = false

    FleshChunkClientModels = Instance.new("Folder", workspace)
    FleshChunkClientModels.Name = "FleshChunkClientModels"

    local function stepped(timeGoneBy, step)
        if not taskingChunks then
            taskingChunks = true

            for _, model in FleshChunkClientModels:GetChildren() do
                local key = model:GetAttribute("Key")
                if not self.chunks[key] then
                    model:Destroy()
                end
            end

            for key, data in self.chunks do
                local userId = data.userId
                local direction = data.direction
                local yOffset = data.yOffset

                local otherPlayer = Players:GetPlayerByUserId(userId)
                local otherRoot = otherPlayer.Character and otherPlayer.Character:FindFirstChild("HumanoidRootPart")
                if not otherRoot then
                    continue
                end

                local startPos = otherRoot.Position

                local model = data.model
                if not model and not data.destroyed then
                    model = FleshChunk:Clone()

                    model:SetAttribute("Key", key)

                    model.Parent = FleshChunkClientModels
                    model:PivotTo(CFrame.new(startPos))

                    self.chunks[key].model = model
                    
                    -- print("created model for ", key)
                end

                local newPosition
                if model and model.PrimaryPart then
                    newPosition = model.PrimaryPart.Position + (direction * START_SPEED * step)
                end

                if not newPosition then
                    continue
                end

                model:PivotTo(CFrame.new(newPosition))

                local result = workspace:Raycast(model.PrimaryPart.Position, Vector3.new(0, -1, 0))
                if result and result.Instance.Parent.Name == "LandParts" then
                    self.chunks[key].destroyed = true
                    -- self.chunks[key] = nil

                    continue
                end

                yOffset -= 0.125
                if yOffset < -0.9 then
                    yOffset = -0.9
                end

                direction = Vector3.new(direction.X, yOffset, direction.Z).Unit

                self.chunks[key].yOffset = yOffset
                self.chunks[key].direction = direction
            end

            taskingChunks = false
        end
    end
    
    RunService.Stepped:Connect(stepped)
end

function FleshController:KnitStart()
    FleshService = Knit.GetService("FleshService")

    local function updateChunks(chunks)
        for key, data in self.chunks do
            if not chunks[key] then
                if data.model then
                    data.model:Destroy()
                end
            end
        end

        self.chunks = chunks
    end

    FleshService.UpdateChunks:Connect(updateChunks)
end

return FleshController