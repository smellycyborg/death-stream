local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Packages = ReplicatedStorage:WaitForChild("Packages")
local Elements = ReplicatedStorage:WaitForChild("Elements")

local Knit = require(Packages:WaitForChild("knit"))
local Roact = require(Packages:WaitForChild("roact"))
local RoactHooks = require(Packages:WaitForChild("roact-hooks"))
local RoactTemplate = require(Packages:WaitForChild("roact-template"))

local TutorialGui = RoactTemplate.fromInstance(Roact, Elements:WaitForChild("Tutorial"))

local player = Players.LocalPlayer

local TutorialController = Knit.CreateController({
    Name = "TutorialController",

    tutorialCount = 1,
    tasksCompleted = {},
})

function TutorialController:KnitInit()
    local playerGui = player:WaitForChild("PlayerGui")

    local taskStrings = {
        "Sell the [Gold Bar] at the Trading Post",
        "Buy a chunk of [Coal] from the Weapon Store",
        "Fuel the [Boat] with your Coal",
    }

    local function tutorialGui(props, hooks)
        local tasksCompleted = props.tasksCompleted
        local tutorialCount = props.tutorialCount

        local text
        if tutorialCount > 1 and not next(taskStrings, tutorialCount - 1) then
            text = ""
        else
            text = taskStrings[tutorialCount]
        end

        local enabled = true
        if tutorialCount > #taskStrings then
            enabled = false
        end

        return Roact.createElement("ScreenGui", {
            Enabled = enabled,
            ResetOnSpawn = false,
        }, {
            Tutorial = Roact.createElement(TutorialGui, {
                TutorialLabel = {
                    Text = text .. ": 0/1",
                }
            })
        })
    end

    local Tutorial = RoactHooks.new(Roact)(tutorialGui)

    local handle = Roact.mount(Roact.createElement(Tutorial, {
        tutorialCount = 1,
        tasksCompleted = {},
    }), playerGui, "Tutorial")

    self.updateHandle = function(tutorialCount, tasksCompleted)
        Roact.update(handle, Roact.createElement(Tutorial, {
            tutorialCount = tutorialCount,
            tasksCompleted = tasksCompleted
        }), playerGui, "Tutorial")
    end
end

function TutorialController:KnitStart()
    TutorialService = Knit.GetService("TutorialService")

    TutorialService.UpdateTutorialUi:Connect(function(tutorialCount, tasksCompleted)
        self.tutorialCount = tutorialCount
        self.tasksCompleted = tasksCompleted

        self.updateHandle(self.tutorialCount, self.tasksCompleted)
    end)
end

return TutorialController