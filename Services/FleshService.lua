local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")

local Packages = ReplicatedStorage.Packages

local Knit = require(Packages.knit)

local TIME_TO_DESTROY_CHUNKS = 0.5

local FleshService = Knit.CreateService({
	Name = "FleshService",
    Client = {
        UpdateChunks = Knit.CreateSignal(),
    },

    Chunks = {},
}) 

function FleshService:KnitInit()
    local function _getRandomDirection(startPos)
        -- Todo go through script from sumo ball for random diamonds
    end

    self._deployFleshChunks = function(userId)
        local keys = {}
        for i = 1, math.random(2, 4), 1 do
            local yValue = math.random(4, 10) / 10
            local xValue = math.random(-10, 10) / 10
            local zValue = math.random(-10, 10) / 10
            local randomDirection = Vector3.new(xValue, yValue, zValue).Unit

            local chunkData = {}
            chunkData.userId = userId
            chunkData.yOffset = randomDirection.Y
            chunkData.direction = randomDirection

            local uniqueKey = HttpService:GenerateGUID()
            table.insert(keys, uniqueKey)

            self.Chunks[uniqueKey] = chunkData
        end

        self.Client.UpdateChunks:FireAll(self.Chunks)

        task.delay(TIME_TO_DESTROY_CHUNKS, function()
            for _, key in keys do
                self.Chunks[key] = nil
            end

            self.Client.UpdateChunks:FireAll(self.Chunks)
        end)
    end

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

function FleshService:KnitStart()
    
end

function FleshService:DeployFlesh(userId)
    self._deployFleshChunks(userId)
end

return FleshService