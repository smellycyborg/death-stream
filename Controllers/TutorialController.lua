local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Packages = ReplicatedStorage:WaitForChild("Packages")
local Classes = ReplicatedStorage:WaitForChild("Classes")
local Elements = ReplicatedStorage:WaitForChild("Elements")

local Knit = require(Packages:WaitForChild("knit"))
local Roact = require(Packages:WaitForChild("roact"))
local RoactHooks = require(Packages:WaitForChild("roact-hooks"))
local RoactTemplate = require(Packages:WaitForChild("roact-template"))
local Arrow = require(Classes:WaitForChild("Arrow"))

local TutorialGui = RoactTemplate.fromInstance(Roact, Elements:WaitForChild("Tutorial"))

local player = Players.LocalPlayer

local TutorialController = Knit.CreateController({
    Name = "TutorialController",

    tutorialCount = 1,
    tasksCompleted = {},
})

function TutorialController:KnitInit()
    local playerGui = player:WaitForChild("PlayerGui")

    local part, tutorialCompleted, clone

    local taskStrings = {
        "Sell the [Gold Bar] at the Trading Post",
        "Buy a chunk of [Coal] from the Weapon Store",
        "Fuel the [Boat] with your Coal",
    }

    local highlight = Instance.new("Highlight")
    highlight.FillTransparency = 0.4
    highlight.FillColor = Color3.fromRGB(108, 196, 255)
    highlight.Parent = player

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

    task.spawn(function()
        local t = 0

        while not tutorialCompleted and task.wait() do
            if self.tutorialCount > 3 then
                if part then
                    part:Destroy()
                end

                if currentArrow then
                    currentArrow:destroy()
                end

                tutorialCompleted = true

                if clone then
                    clone:Destroy()
                end

                if highlight then
                    highlight:Destroy()
                end

                return
            end

            local char = player.Character
            if not char then
                continue
            end

            local rootPart = char:FindFirstChild("HumanoidRootPart")
            if not rootPart then
                continue
            end

            local tutorialName = "Tutorial_" .. tostring(self.tutorialCount)
            local target = workspace:FindFirstChild(tutorialName, true)
            if not target then
                continue
            end

            if clone and clone:GetAttribute("TutorialName") ~= tutorialName or tutorialCompleted  then
                clone:Destroy()
                clone = nil
            end

            if not currentArrow then
                currentArrow = Arrow.new(player, rootPart, target)
            elseif currentArrow then
                currentArrow:updateParts({
                    Zero = rootPart,
                    One = target,
                })
            end

            -- for _, mod in workspace:GetDescendants() do
            --     if mod:GetAttribute("TutorialName") and mod:GetAttribute("TutorialName") == tutorialName then
            --         if not clone or clone.Name ~= mod.Name then
            --             clone = ReplicatedStorage:WaitForChild("TutorialItems"):FindFirstChild(mod.Name):Clone()
            --             clone.Parent = workspace

            --             highlight.Adornee = clone

            --             clone:SetAttribute("PickUp", false)

            --             if clone:IsA("Model") then
            --                 clone.PrimaryPart.Anchored = true
            
            --                 for _, child in clone:GetDescendants() do
            --                     if child:IsA("Part") or child:IsA("BasePart") or child:IsA("MeshPart") then
            --                         child.CanCollide = false
            --                         child.Massless = false
            --                     end
            --                 end
            --             else
            --                 clone.Anchored = true
            --                 clone.CanCollide = false
            --             end
            --         end
            --     end
            -- end

            -- local newPos = rootPart.Position:Lerp(target.Position, t)
            -- local distance = (target.Position - rootPart.Position).Magnitude
            -- if clone then
            --     if clone:IsA("Model") then
            --         clone:MoveTo(newPos)

            --         for _, part in clone:GetDescendants() do
            --             if part:IsA("BasePart") or part:IsA("MeshPart") or part:IsA("Part") then
            --                 if distance < 6.5 and part.Transparency ~= 1 then
            --                     part.Transparency = 1
            --                 elseif distance > 6.5 and part.Transparency ~= 0 then
            --                     part.Transparency = 0
            --                 end
            --             end
            --         end
            --     else
            --         clone.Position = newPos

            --         if distance < 6.5 and clone.Transparency ~= 1 then
            --             clone.Transparency = 1
            --         elseif distance > 6.5 and clone.Transparency ~= 0 then
            --             clone.Transparency = 0
            --         end 
            --     end
            -- end

            -- t += (1/60) * 1.05

            -- if t >= 1 then
            --     t = 0
            -- end
        end
    end)
end

function TutorialController:KnitStart()
    TutorialService = Knit.GetService("TutorialService")
    BadgesService = Knit.GetService("BadgesService")

    TutorialService.UpdateTutorialUi:Connect(function(tutorialCount, tasksCompleted)
        self.tutorialCount = tutorialCount
        self.tasksCompleted = tasksCompleted

        self.updateHandle(self.tutorialCount, self.tasksCompleted)
    end)

    BadgesService.UpdateVisitors:Connect(function(userIds)
        if table.find(userIds, player.UserId) then
            self.tutorialCount = 4
            self.tasksCompleted = 3

            self.updateHandle(self.tutorialCount, self.tasksCompleted)
        end
    end)
end

return TutorialController