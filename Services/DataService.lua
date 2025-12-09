local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local Packages = ReplicatedStorage.Packages

local Knit = require(Packages.knit)
local Signal = require(Packages.signal)
local ProfileService = require(Packages.profileservice)

local TEST_KEY = "214"
local LIVE_KEY = "4"

local DataService = Knit.CreateService({
    Name = "DataService",
    Client = {
        
    },
    Signals = {

    },
    Profiles = {},
    tasks = {},
})

function DataService:KnitInit()
    local DataTemplate = {
        
    }

    -- profile service profile store
   gameProfileStore = ProfileService.GetProfileStore(RunService:IsStudio() and TEST_KEY or LIVE_KEY, DataTemplate)
end

function DataService:KnitStart()
    -- local BadgeService = Knit.GetService("BadgesService")
    -- local LeaderstatService = Knit.GetService("LeaderstatsService")
    
    local function playerAdded(player)
        local playerProfile = gameProfileStore:LoadProfileAsync("Player_" .. player.UserId)

        local BagCapacity = Instance.new("IntValue")
        BagCapacity.Name = "BagCapacity"
        BagCapacity.Value = 10
        BagCapacity.Parent = player

        if playerProfile then
            playerProfile:AddUserId(player.UserId)
            playerProfile:Reconcile()
    
            playerProfile:ListenToRelease(function()
                self.Profiles[player] = nil
                player:Kick("Profile released")
            end)
    
            if player:IsDescendantOf(Players) then
                self.tasks[player] = task.spawn(function()
                    self.Profiles[player] = playerProfile

                    local playerData = self.Profiles[player].Data

                    -- update player values
                    BagCapacity.Value = playerData.bagCapacity or 10

                    -- updatePlayerInfo:Fire(player) // change

                    local function updateValue(valueObject, key)
                        valueObject:GetPropertyChangedSignal("Value"):Connect(function()
                            if not self.Profiles[player] then
                                return
                            end

                            self.Profiles[player].Data[key] = valueObject.Value
                        end)
                    end
                    updateValue(player:WaitForChild("BagCapacity"), "bagCapacity")
        
                    -- print("Profile loaded.")
                    print("Player Data:  ", self.Profiles[player].Data)
                    self.tasks[player] = nil
                end)
            else
                playerProfile:Release()
            end
        else
            player:Kick("Profile failed to load. Please rejoin")
        end
    end

    local function playerRemoving(player)
        local playerProfile = self.Profiles[player]
        if playerProfile then
            playerProfile:Release()
        end

        if self.tasks[player] then
            task.cancel(self.tasks[player])
            self.tasks[player] = nil
        end
    end

    for _, player in Players:GetChildren() do
        task.spawn(playerAdded, player)
    end
    Players.PlayerAdded:Connect(playerAdded)
    Players.PlayerRemoving:Connect(playerRemoving)
end

function DataService:updateData(player, key, value)
    local playerProfile = self.Profiles[player]
    playerProfile.Data[key] = value
end

return DataService