local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local ContextActionService = game:GetService("ContextActionService")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")

local Packages = ReplicatedStorage:WaitForChild("Packages")

local Knit = require(Packages:WaitForChild("knit"))

local player = Players.LocalPlayer

local MobileController = Knit.CreateController({
    Name = "MobileController",

    buttonProcessing = false,

    buttons = {},
})

function MobileController:KnitInit()
    local playerGui = player:WaitForChild("PlayerGui")

    if playerGui:FindFirstChild("TouchGui") then
        StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, true)
    end
    playerGui.ChildAdded:Connect(function(child)
        if child.Name == "TouchGui" then
            StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, true)
        end
    end)

    self._createMobileButton = function(action, title)
        local TouchGui = playerGui:FindFirstChild("TouchGui")
        if not TouchGui then
            return
        end

        if self.buttonProcessing then
            repeat
                task.wait()
            until not self.buttonProcessing
        end

        self.buttonProcessing = true

        local boundInfo = ContextActionService:GetBoundActionInfo(action)
        if boundInfo and boundInfo.inputTypes == nil then
            self.buttonProcessing = false

            return
        end

        if not table.find(self.buttons, action) then
            table.insert(self.buttons, action)
        end

        for index, act in self.buttons do
            local boundInfo = ContextActionService:GetBoundActionInfo(act)
            if not next(boundInfo) or next(boundInfo) and boundInfo.inputTypes == nil then
                table.remove(self.buttons, index)

                if act == action then
                    self.buttonProcessing = false
                    
                    return
                end
            end
        end

        ContextActionService:SetImage(action, "rbxassetid://5713982324")
        ContextActionService:SetTitle(action, title)

        local TouchControlFrame = TouchGui:WaitForChild("TouchControlFrame")
        local JumpButton = TouchControlFrame:WaitForChild("JumpButton")
        local absSizeX, absSizeY = JumpButton.AbsoluteSize.X, JumpButton.AbsoluteSize.Y
        local absPositionX, absPositionY = JumpButton.AbsolutePosition.X, JumpButton.AbsolutePosition.Y

        local button = ContextActionService:GetButton(action)
        if button then
            button.Size = UDim2.new(0, absSizeX * 0.6, 0, absSizeY * 0.6)
        end

        local spacing = absSizeY * 1.7  -- Adjust spacing as needed
        local startOffset = -200  -- Base position
        local totalHeight = (#self.buttons - 1) * spacing  -- Total height occupied by all buttons
        local baseY = startOffset - (totalHeight / 2)  -- Center the buttons
        for i = 1, #self.buttons, 1 do
            ContextActionService:SetPosition(self.buttons[i], UDim2.new(1, -75, 1, baseY + (totalHeight / i) * (i - 1)))
        end

        task.wait(0.1)
        
        self.buttonProcessing = false
    end

    RunService.Stepped:Connect(function(timeGoneBy, step)
        for index, action in self.buttons do
            local boundInfo = ContextActionService:GetBoundActionInfo(action)
            if boundInfo and boundInfo.inputTypes == nil then
                table.remove(self.buttons, index)
            end
        end
    end)
end

function MobileController:KnitStart()
   
end

function MobileController:AddMobileButton(action, title)
    self._createMobileButton(action, title)
end

return MobileController