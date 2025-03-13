local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local ContextActionService = game:GetService("ContextActionService")
local RunService = game:GetService("RunService")

local Packages = ReplicatedStorage:WaitForChild("Packages")
local Billboards = ReplicatedStorage:WaitForChild("Billboards")

local Knit = require(Packages:WaitForChild("knit"))
local Roact = require(Packages:WaitForChild("roact"))
local RoactHooks = require(Packages:WaitForChild("roact-hooks"))
local RoactTemplate = require(Packages:WaitForChild("roact-template"))

local AmmoAmount = RoactTemplate.fromInstance(Roact, Billboards:WaitForChild("Ammo"))

local player = Players.LocalPlayer

local BandageController = Knit.CreateController({
    Name = "BandageController",
    
    bandages = 0,

    buttonProcessing = false,

    buttons = {},
})

function BandageController:KnitInit()
    local playerGui = player:WaitForChild("PlayerGui")

    self._createMobileButton = function(action, title)
        if self.buttonProcessing then
            repeat
                task.wait()
            until not self.buttonProcessing
        end

        self.buttonProcessing = true

        if not table.find(self.buttons, action) then
            table.insert(self.buttons, action)
        end

        local TouchGui = playerGui:FindFirstChild("TouchGui")
        if not TouchGui then
            table.clear(self.buttons)
            self.buttonProcessing = false
            return
        end
        local TouchControlFrame = TouchGui:WaitForChild("TouchControlFrame")
        local JumpButton = TouchControlFrame:WaitForChild("JumpButton")

        local absSizeX, absSizeY = JumpButton.AbsoluteSize.X, JumpButton.AbsoluteSize.Y
        local absPositionX, absPositionY = JumpButton.AbsolutePosition.X, JumpButton.AbsolutePosition.Y

        if #self.buttons > 0 then
            local spacing = absSizeY * 1.7  -- Adjust spacing as needed
            local startOffset = -200  -- Base position
            local totalHeight = (#self.buttons - 1) * spacing  -- Total height occupied by all buttons
            local baseY = startOffset - (totalHeight / 2)  -- Center the buttons

            ContextActionService:SetImage(action, "rbxassetid://5713982324")
            ContextActionService:SetTitle(action, title)
            ContextActionService:SetPosition(action, UDim2.new(1, -75, 1, baseY + (totalHeight / #self.buttons) * (#self.buttons - 1)))
        end

        local button = ContextActionService:GetButton(action)
        if button then
            button.Size = UDim2.new(0, absSizeX * 0.6, 0, absSizeY * 0.6)
        end

        task.wait(0.25)
        
        self.buttonProcessing = false
    end
    
    local function activateBandages(actionName, inputState, inputObject)
        if inputState == Enum.UserInputState.Begin then
            BandageService:HealPlayer():andThen(function(success)
            
            end)
        end
    end

    local function characterAdded(character)
        character.ChildAdded:Connect(function(child)
            if child.Name == "Bandages" then
                self.equipped = true
                self.updateHandle(self.bandages, self.equipped)

                ContextActionService:BindAction(
                    "ActivateBandages",
                    activateBandages,
                    true,
                    Enum.KeyCode.ButtonR2,
                    Enum.UserInputType.MouseButton1
                )
                self._createMobileButton("ActivateBandages", "Heal")
            end
        end)
        character.ChildRemoved:Connect(function(child)
            if child.Name == "Bandages" then
                self.equipped = false
                self.updateHandle(self.bandages, self.equipped)

                ContextActionService:UnbindAction("ActivateBandages")
            end
        end)
    end

    if player.Character then
        task.spawn(characterAdded, player.Character)
    end
    player.CharacterAdded:Connect(characterAdded)

    local function bandagesGui(props, hooks)
        local bandages = props.bandages
        local equipped = props.equipped
        if not equipped then
            return
        end

        local character = player.Character
        if not character then
            return
        end
        
        local weapon = character:FindFirstChild("Bandages")

        return Roact.createElement("ScreenGui", {
            ResetOnSpawn = false,
        }, {
            AmmoPerEquiopped = Roact.createElement(AmmoAmount, {
                [RoactTemplate.Root] = {
                    Enabled = equipped ~= nil,
                    Adornee = weapon,
                },
                AmmoLabel = {
                    Text = bandages
                }
            })
        })
    end

    local Bandages = RoactHooks.new(Roact)(bandagesGui)

    local handle = Roact.mount(Roact.createElement(Bandages, {
        bandages = 0,
        equipped = nil,
    }), playerGui, "Bandages")

    self.updateHandle = function(bandages, equipped)
        Roact.update(handle, Roact.createElement(Bandages, {
            bandages = bandages,
            equipped  = equipped,
        }), playerGui, "Bandages")
    end

    RunService.Stepped:Connect(function(timeGoneBy, step)
        task.spawn(function()
            for index, action in self.buttons do
                local boundInfo = ContextActionService:GetBoundActionInfo(action)
                if boundInfo and boundInfo.inputTypes == nil then
                    table.remove(self.buttons, index)
                end
            end
        end)
    end)
end

function BandageController:KnitStart()
    BandageService = Knit.GetService("BandageService")

    BandageService.UpdateBandages:Connect(function(amount)
        self.bandages = amount
        self.updateHandle(self.bandages, self.equipped)
    end)
end

return BandageController