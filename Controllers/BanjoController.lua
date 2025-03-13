local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local ContextActionService = game:GetService("ContextActionService")
local RunService = game:GetService("RunService")

local Packages = ReplicatedStorage:WaitForChild("Packages")
local Config = ReplicatedStorage:WaitForChild("Config")
local Billboards = ReplicatedStorage:WaitForChild("Billboards")

local Knit = require(Packages:WaitForChild("knit"))
local Roact = require(Packages:WaitForChild("roact"))
local RoactHooks = require(Packages:WaitForChild("roact-hooks"))
local RoactTemplate = require(Packages:WaitForChild("roact-template"))
local Items = require(Config:WaitForChild("Items"))

-- local BanjoGui = RoactTemplate.fromInstance(Roact, Billboards:WaitForChild("BanjoGui"))

local player = Players.LocalPlayer

local BanjoController = Knit.CreateController({
    Name = "BanjoController",

    buttonProcessing = false,

    buttons = {},
})

function BanjoController:KnitInit()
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

    local function banjo(actionName, inputState, inputObject)
        if inputState == Enum.UserInputState.Begin then
            NpcService:ModifyMaxDistance(20, 200):andThen(function(success)
            
            end)
        end
    end

    local function characterAdded(character)
        character.ChildAdded:Connect(function(child)
            if child.Name == "Banjo" then
                ContextActionService:BindAction(
                    "Banjo",
                    banjo,
                    true,
                    Enum.KeyCode.ButtonR2,
                    Enum.UserInputType.MouseButton1
                )
                self._createMobileButton("Banjo", "Play")
            end
        end)
        character.ChildRemoved:Connect(function(child)
            if child.Name == "Banjo" then
                
            end
        end)
    end

    if player.Character then
        task.spawn(characterAdded, player.Character)
    end
    player.CharacterAdded:Connect(characterAdded)

    local function banjoGui(props, hooks)
        
    end

    -- local Banjo = RoactHooks.new(Roact)(banjoGui)

    -- local handle = Roact.mount(Roact.createElement(Banjo, {
        
    -- }), playerGui, "Banjo")

    -- self.updateHandle = function()
    --     Roact.update(handle, Roact.createElement(Banjo, {
            
    --     }), playerGui, "Banjo")
    -- end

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

function BanjoController:KnitStart()
    NpcService = Knit.GetService("NpcService")
end

return BanjoController