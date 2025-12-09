local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Packages = ReplicatedStorage.Packages

local Knit = require(Packages.knit)

local TutorialService = Knit.CreateService({
	Name = "TutorialService",
    Client = {
        UpdateTutorialUi = Knit.CreateSignal(),
    },

    tutorialCount = 1,

    tasksCompleted = {},
})

function TutorialService:KnitInit()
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

function TutorialService:KnitStart()
    AudioService = Knit.GetService("AudioService")
end

function TutorialService:TaskCompleted(task)
    if table.find(self.tasksCompleted, task) then
        return
    end

    table.insert(self.tasksCompleted, task)

    self.tutorialCount += 1

    if self.tutorialCount > 3 then
        for _, player in Players:GetPlayers() do
            AudioService:PlaySoundEffectForPlayer(player, "TutorialCompleted")
        end
    end

    self.Client.UpdateTutorialUi:FireAll(self.tutorialCount, self.tasksCompleted)
end

return TutorialService