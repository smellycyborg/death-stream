local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")

local Packages = ReplicatedStorage:WaitForChild("Packages")
local Guis = ReplicatedStorage:WaitForChild("Guis")
local Elements = ReplicatedStorage:WaitForChild("Elements")
local Billboards = ReplicatedStorage:WaitForChild("Billboards")

local Knit = require(Packages:WaitForChild("knit"))
local Roact = require(Packages:WaitForChild("roact"))
local RoactHooks = require(Packages:WaitForChild("roact-hooks"))
local RoactTemplate = require(Packages:WaitForChild("roact-template"))

local Revive = RoactTemplate.fromInstance(Roact, Elements:WaitForChild("Revive"))
local DeathGui = RoactTemplate.fromInstance(Roact, Billboards:WaitForChild("DeathGui"))

local player = Players.LocalPlayer

local REVIVE_ID = 3228639466

local DeathController = Knit.CreateController({
    Name = "DeathController",
    isDead = false,
    secondsLeft = 1,
})

function DeathController:KnitInit()
    local playerGui = player:WaitForChild("PlayerGui")

    DeathParts = workspace:WaitForChild("DeathParts")
    DeathParts.ChildAdded:Connect(function(child)
        self.updateHandle(self.secondsLeft, self.isDead)
    end)
    DeathParts.ChildRemoved:Connect(function(child)
        self.updateHandle(self.secondsLeft, self.isDead)
    end)

    local function deathGui(props, hooks)
        local secondsLeft = props.secondsLeft or 1
        local isDead = props.isDead or false

        local deathGuis = {}
        for _, part in DeathParts:GetChildren() do
            local userId = part:GetAttribute("Id")
            local plr = Players:GetPlayerByUserId(userId)
            if not plr or plr == player then
                continue
            end

            local displayName = plr.DisplayName

            deathGuis[#deathGuis+1] = Roact.createElement(DeathGui, {
                [RoactTemplate.Root] = {
                    Enabled = true,
                    Adornee = part,
                },
                TextLabel = {
                    Text = displayName,
                },
            })
        end

        return Roact.createElement("ScreenGui", {
            ResetOnSpawn = false,
        }, {
            DeathGuis = Roact.createFragment(deathGuis),
            Revive = Roact.createElement(Revive, {
                [RoactTemplate.Root] = {
                    Visible = isDead,
                },
                SecondsLeftLabel = {
                    Text = "Offer expires in 00:0" .. secondsLeft
                },
                YesButton = {
                    [Roact.Event.Activated] = function()
                        MarketplaceService:PromptProductPurchase(player, REVIVE_ID)
                    end,
                },
                BackToLobbyButton = {
                    [Roact.Event.Activated] = function()
                        DeathService:TeleportBack():andThen(function(success)
                        
                        end)
                    end,
                    Visible = secondsLeft <= 0,
                }
            })
        })
    end

    local Death = RoactHooks.new(Roact)(deathGui)

    local handle = Roact.mount(Roact.createElement(Death, {
        secondsLeft = 1,
        isDead = false,
    }), playerGui, "Death")

    self.updateHandle = function(secondsLeft, isDead)
        Roact.update(handle, Roact.createElement(Death, {
            secondsLeft = secondsLeft,
            isDead = isDead
        }), playerGui, "Death")
    end
end

function DeathController:KnitStart()
    DeathService = Knit.GetService("DeathService")

    DeathService.UpdateSecondsLeft:Connect(function(secondsleft)
        self.secondsLeft = secondsleft
        self.updateHandle(self.secondsLeft, self.isDead)
    end)

    DeathService.ActivateIsDead:Connect(function(isDead)
        if isDead then
            StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)

            self.isDead = true
            self.updateHandle(self.seconedsLeft, self.isDead)
        else
            self.isDead = false
            self.updateHandle(self.seconedsLeft, self.isDead)
    
            StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, true)
        end
    end)
end

return DeathController