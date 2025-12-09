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
    canActivate = true,

    buttons = {},
})

function BanjoController:KnitInit()
    MobileController = Knit.GetController("MobileController")

    playerGui = player:WaitForChild("PlayerGui")

    local highlight
    
    local function banjo(actionName, inputState, inputObject)
        if inputState == Enum.UserInputState.Begin then
            NpcService:ModifyMaxDistance(10, 200):andThen(function(success)
                if success then
                    self.canActivate = false

                    task.delay(20, function()
                        self.canActivate = true

                        if player.Character and player.Character:FindFirstChild("Banjo") then
                            highlight = Instance.new("Highlight")
                            highlight.OutlineColor = Color3.fromRGB(255, 255, 255)
                            highlight.OutlineTransparency = 0.3
                            highlight.FillColor = Color3.fromRGB(255, 255, 255)
                            highlight.FillTransparency = 0.7
                            highlight.Parent = player.Character:FindFirstChild("Banjo")

                            player.Character:FindFirstChild("Banjo"):FindFirstChild("ParticleEmitter", true).Enabled = true
                        end
                    end)

                    if highlight then
                        highlight:Destroy()
                        player.Character:FindFirstChild("Banjo"):FindFirstChild("ParticleEmitter", true).Enabled = false
                    end
                end
            end)
        end
    end

    local function characterAdded(character)
        character.ChildAdded:Connect(function(child)
            if child.Name == "Banjo" then
                if self.canActivate then
                    highlight = Instance.new("Highlight")
                    highlight.OutlineColor = Color3.fromRGB(255, 255, 255)
                    highlight.OutlineTransparency = 0.3
                    highlight.FillColor = Color3.fromRGB(255, 255, 255)
                    highlight.FillTransparency = 0.7
                    highlight.Parent = child

                    player.Character:FindFirstChild("Banjo"):FindFirstChild("ParticleEmitter", true).Enabled = true
                end

                ContextActionService:BindAction(
                    "Banjo",
                    banjo,
                    true,
                    Enum.KeyCode.ButtonR2,
                    Enum.UserInputType.MouseButton1
                )
                MobileController:AddMobileButton("Banjo", "Play")
            elseif child.Name ~= "Banjo" and child:IsA("Tool") then
                ContextActionService:UnbindAction("Banjo")
            end
        end)
        character.ChildRemoved:Connect(function(child)
            if child.Name == "Banjo" then
                ContextActionService:UnbindAction("Banjo")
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