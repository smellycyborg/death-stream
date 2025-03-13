local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Packages = ReplicatedStorage:WaitForChild("Packages")
local Surfaces = ReplicatedStorage:WaitForChild("Surfaces")

local Knit = require(Packages:WaitForChild("knit"))
local Roact = require(Packages:WaitForChild("roact"))
local RoactHooks = require(Packages:WaitForChild("roact-hooks"))
local RoactTemplate = require(Packages:WaitForChild("roact-template"))

local BoatControlSurface = RoactTemplate.fromInstance(Roact, Surfaces:WaitForChild("BoatControl"))

local player = Players.LocalPlayer

local CANCEL = true

local BoatController = Knit.CreateController({
    Name = "BoatController",

    direction = "",

    timeElapsed = 0,
    speed = 0,
    fuel = 1,

    isPilot = false,
    isTasking = false,
    hasFuel = false,

    moveVector = Vector3.zero,
    charVector = Vector3.zero,

    rotation = {},
    fuelToAdd = {},
})

function BoatController:KnitInit()
    local AudioController = Knit.GetController("AudioController")

    local playerGui = player:WaitForChild("PlayerGui")

    local thumbstickDirection = Vector3.zero
    local touchStartPosition = nil
    local soundPlaying = false
    local canPlaySound = false

    task.delay(10, function()
        canPlaySound = true
    end)

    local movementKeys = {
        [Enum.KeyCode.W] = Vector3.new(0, 0, -1),
    }
    local movementKeyStrings = {
        [Enum.KeyCode.W] = "Forward",
    }

    local Boat = workspace:WaitForChild("Boat")
    local HatchPromptPart = Boat:WaitForChild("HatchPromptPart")
    HatchPromptPart.Transparency = 1
    local BoatControlPart = Boat:WaitForChild("BoatControlPart")
    local PilotPart = Boat:WaitForChild("PilotPart")
    PilotPart.Transparency = 1
    AnchorPart = Boat:WaitForChild("Anchor")
    AnchorPart.Transparency = 1
    FuelPart = Boat:WaitForChild("FuelPart")
    FuelPart.Transparency = 1
    local ForwardPart = Boat:WaitForChild("ForwardPart")
    ForwardPart.Transparency = 1
    local BoatHandle = Boat:WaitForChild("Handle")
    BoatHandle.Transparency = 1

    for _, part in Boat:GetDescendants() do
        if part.Name == "Hitbox" or part.Name == "CenterHitbox" then
            part.Transparency = 1
        end
    end

    Boat.Parent = workspace

    local boatPart = Instance.new("Part")
    boatPart.CanCollide = false
    boatPart.Anchored = true
    boatPart.Massless = true
    boatPart.Transparency = 1
    boatPart.Parent = workspace

    local function _getThumbstickDirection()
        -- Get the ControlModule from PlayerScripts
        local playerModule = player:FindFirstChild("PlayerScripts"):FindFirstChild("PlayerModule")
        if not playerModule then 
            return "Idle" 
        end
    
        local controlModule = require(playerModule):GetControls()
        local thumbstick = controlModule:GetMoveVector() -- Gets the thumbstick movement as a Vector3
    
        -- Determine direction
        if thumbstick.Magnitude > 0 then
            if math.abs(thumbstick.X) > math.abs(thumbstick.Z) then
                return (thumbstick.X > 0) and "Right" or "Left"
            else
                return (thumbstick.Z > 0) and "Backward" or "Forward"
            end
        end
    
        return "Idle"
    end

    FuelPart.Touched:Connect(function(otherPart)
        if table.find(self.fuelToAdd, otherPart) or table.find(self.fuelToAdd, otherPart.Parent) then
            return
        end
        if not otherPart:GetAttribute("FuelReady") and not otherPart.Parent:GetAttribute("FuelReady") then
            return
        end

        local part
        if otherPart:GetAttribute("Fuel") then
            part = otherPart
        elseif otherPart.Parent:GetAttribute("Fuel") then
            part = otherPart.Parent
        end
        table.insert(self.fuelToAdd, part)

        local fuel = part:GetAttribute("Fuel")

        BoatService:RegisterFuel(part, fuel):andThen(function(success)
            part:Destroy()
        end)
    end)

    local function updateMovement(role)
        if role == "BOAT" then
            local moveVector = Vector3.zero
            local rotation = {}

            if not UserInputService.TouchEnabled then
                for key, direction in pairs(movementKeyStrings) do
                    if UserInputService:IsKeyDown(key) then
                        local rootPart = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
                        local humanoid = player.Character and player.Character:FindFirstChild("Humanoid")

                        if not rootPart or not humanoid then
                            return
                        end

                        local inverseCFrame = AnchorPart.CFrame:Inverse()
                        local lookDirection = inverseCFrame.RightVector

                        if direction == "Forward" then
                            self.direction = "Forward"
                            moveVector = lookDirection
                        end
                    end
                end
            else
                local direction = _getThumbstickDirection()

                local inverseCFrame = AnchorPart.CFrame:Inverse()
                local lookDirection = inverseCFrame.RightVector

                if direction == "Forward" then
                    self.direction = "Forward"
                    moveVector = lookDirection
                end
            end

            moveVector = moveVector + thumbstickDirection

            if moveVector.Magnitude > 0 then
                moveVector = moveVector.Unit
            end

            BoatService:MoveBoat(moveVector, rotation, AnchorPart.CFrame):andThen(function(success)
                -- print("MoveBoat:  ", success)
            end)
        elseif role == "CHARACTER" then
            self.charVector = Vector3.zero

            for key, direction in pairs(movementKeys) do
                if UserInputService:IsKeyDown(key) then
                    self.charVector = self.charVector + direction
                end
            end

            self.charVector = self.charVector + thumbstickDirection

            if self.charVector.Magnitude > 0 then
                self.charVector = self.charVector.Unit
            end
        end
    end

    local function characterAdded(character)
        local alignPos, alignOri, boatPos = Instance.new("AlignPosition"), Instance.new("AlignOrientation"), Instance.new("AlignPosition")
        local attOne, attTwo, boatAtt = Instance.new("Attachment"), Instance.new("Attachment"), Instance.new("Attachment")

        attOne.Parent = player.Character:WaitForChild("HumanoidRootPart")
        attTwo.Parent = PilotPart
        boatAtt.Parent = boatPart

        boatAtt.Name = "BoatAttachment"

        alignPos.Enabled = false
        alignOri.Mode = "TwoAttachment"
        alignPos.Attachment0 = attOne
        alignPos.Attachment1 = attTwo
        alignPos.MaxForce = 10000000000000000
        alignPos.MaxVelocity = 10000000000000000
        alignPos.Responsiveness = 200

        alignOri.Enabled = false
        alignOri.Mode = "TwoAttachment"
        alignOri.Attachment0 = attOne
        alignOri.Attachment1 = attTwo
        alignOri.MaxTorque = 10000000000000000
        alignOri.MaxAngularVelocity = 10000000000000000
        alignOri.Responsiveness = 50

        boatPos.Enabled = false
        boatPos.Name = "BoatPosition"
        boatPos.Mode = "TwoAttachment"
        boatPos.Attachment0 = attOne
        boatPos.Attachment1 = boatAtt
        boatPos.MaxForce = 10000000000000000
        boatPos.MaxVelocity = 10000000000000000
        boatPos.Responsiveness = 200

        alignPos.Parent = character:WaitForChild("HumanoidRootPart")
        alignOri.Parent = character:WaitForChild("HumanoidRootPart")
        boatPos.Parent = character:WaitForChild("HumanoidRootPart")
    end

    if player.Character then
        task.spawn(characterAdded, player.Character)
    end
    player.CharacterAdded:Connect(characterAdded)

    local function boatControl(props, hooks)
        local hasFuel = props.hasFuel
        local fuel = props.fuel or 0
        local speed = props.speed or 0

        return Roact.createElement("ScreenGui", {
            ResetOnSpawn = false,
        }, {
            BoatControl = Roact.createElement(BoatControlSurface, {
                [RoactTemplate.Root] = {
                    Enabled = true,
                    Adornee = BoatControlPart,
                },

                NoFuelLabel = {
                    Visible = hasFuel == false,
                },
                InfoHolder = {
                    Visible = hasFuel == true,
                },
                FuelLabel = {
                    Text = "Fuel:" .. fuel,
                },
                SpeedLabel = {
                    Text = "Speed:" .. speed,
                }
            })
        })
    end

    local BoatControl = RoactHooks.new(Roact)(boatControl)

    local handle = Roact.mount(Roact.createElement(BoatControl, {
            hasFuuel = false,
            fuel = 0,
            speed = 0,
    }), playerGui, "BoatControl")

    self.updateHandle = function(hasFuel, fuel, speed)
        Roact.update(handle, Roact.createElement(BoatControl, {
            hasFuel = hasFuel,
            fuel = fuel,
            speed = speed,
        }), playerGui, "BoatControl")
    end

    RunService.Stepped:Connect(function(timeGoneBy, step)
        if self.isPilot then
            local character = player.Character
            if not character then
                return
            end
    
            local rootPart = character:FindFirstChild("HumanoidRootPart")
            local humanoid = character:FindFirstChild("Humanoid")
    
            if not rootPart or not humanoid then
                return
            end

            if rootPart:FindFirstChild("BoatPosition").Enabled == true then
                rootPart:FindFirstChild("BoatPosition").Enabled = false
            end
            if rootPart:FindFirstChild("AlignPosition").Enabled == false then
                rootPart:FindFirstChild("AlignPosition").Enabled = true
            end

            updateMovement("BOAT")
        end

        self.timeElapsed += step

        if self.timeElapsed >= 0.5 then
            self.timeElapsed = 0

            local parts = workspace:GetPartsInPart(PilotPart)

            for _, part in parts do
                if part.Parent == player.Character then
                    BoatService:AssignPilot():andThen(function(success)
                        -- print(success)
                    end)
                end
            end
        end

        if not self.boatPosition then
            self.boatPosition = Boat:FindFirstChild("Handle").Position
        elseif self.boatPosition ~= Boat:FindFirstChild("Handle").Position then
            local distance = (Boat:FindFirstChild("Handle").Position - self.boatPosition).Magnitude
            local currentSpeed = distance / step

            if math.abs(currentSpeed - self.speed) > 1.5 then
                self.speed = math.ceil(currentSpeed)
                if self.speed > 50 then
                    self.speed = 50
                end

                if not soundPlaying and canPlaySound then
                    soundPlaying = true
                    AudioController.Signals.PlaySoundFromClient:Fire("Boat", workspace.Boat)
                end
                self.speed = math.ceil(self.speed)
                self.updateHandle(self.hasFuel, self.fuel, self.speed)
            end

            self.boatPosition = Boat:FindFirstChild("Handle").Position
        elseif self.boatPosition == Boat:FindFirstChild("Handle").Position then
            self.speed = 0
            self.updateHandle(self.hasFuel, self.fuel, self.speed)
            
            if soundPlaying then
                soundPlaying = false
                AudioController.Signals.DestroySoundFromClient:Fire("Boat")
            end
        end
    end)

    UserInputService.JumpRequest:Connect(function()
        if self.isPilot then
            self.rotation = {}

            BoatService:MoveBoat(Vector3.zero, {}, AnchorPart.CFrame):andThen(function(success)
                -- print("MoveBoat:  ", success)
            end)
            BoatService:AssignPilot(CANCEL):andThen(function(success)
                -- print(success)
            end)
        else
            if not player.Character and not player.Character:FindFirstChild("HumanoidRootPart") then
                return
            end
            player.Character:FindFirstChild("HumanoidRootPart"):FindFirstChild("BoatPosition").Enabled = false
        end
    end)
    
    UserInputService.InputBegan:Connect(function(input, gameProcessed)
        if gameProcessed then
            return
        end

        if movementKeys[input.KeyCode] then
            if self.isPilot then
                updateMovement("BOAT")
            else
                updateMovement("CHARACTER")
            end
        elseif input.UserInputType == Enum.UserInputType.Touch then
            touchStartPosition = input.Position

            if self.isPilot then
                updateMovement("BOAT")
            else
                updateMovement("CHARACTER")
            end
        end
    end)

    UserInputService.InputEnded:Connect(function(input, gameProcessed)
        if gameProcessed then 
            return
        end

        if movementKeys[input.KeyCode] then
            if self.isPilot then
                updateMovement("BOAT")
            else
                updateMovement("CHARACTER")
            end
        elseif input.UserInputType == Enum.UserInputType.Touch then
            touchStartPosition = input.Position

            if self.isPilot then
                updateMovement("BOAT")
            else
                updateMovement("CHARACTER")
            end
        end
    end)

    UserInputService.InputChanged:Connect(function(input, gameProcessed)
        if not gameProcessed then
            return
        -- elseif not touchStartPosition then
        --     return
        end
        
        if input.UserInputType == Enum.UserInputType.Touch then

            local touchCurrentPosition = input.Position
            local delta = (touchCurrentPosition - input.Position) -- Difference between start and current touch
    
            local direction = Vector3.new(delta.X, 0, delta.Y).Unit

            if self.isPilot then
                self.moveVector = direction
            else
                self.charVector = direction
            end
    
            -- print("Moving in direction:", moveVector)
        elseif input.UserInputType == Enum.UserInputType.Gamepad1 then
            if input.KeyCode == Enum.KeyCode.Thumbstick1 then
                if self.isPilot then
                    thumbstickDirection = Vector3.new(input.Position.X, 0, -input.Position.Y) -- Convert to world direction
                    updateMovement("BOAT")
                else
                    thumbstickDirection = Vector3.new(input.Position.X, 0, -input.Position.Y) -- Convert to world direction
                    updateMovement("CHARACTER")
                end
            end
        end
    end)
end

function BoatController:KnitStart()
    BoatService = Knit.GetService("BoatService")

    BoatService.UpdatePlayerPilotControls:Connect(function(cancel)
        local character = player.Character
        if not character then
            return
        end

        local humanoid = character:FindFirstChild("Humanoid")
        if not humanoid then
            return
        end
        if cancel then
            self.isPilot = false
            -- self.moveVector = Vector3.zero

            character:FindFirstChild("HumanoidRootPart"):FindFirstChild("AlignPosition").Enabled = false
            character:FindFirstChild("HumanoidRootPart"):FindFirstChild("AlignOrientation").Enabled = false

            humanoid.PlatformStand = false
            humanoid:SetStateEnabled(Enum.HumanoidStateType.PlatformStanding, false)
        elseif not cancel then
            humanoid.PlatformStand = true
            humanoid:SetStateEnabled(Enum.HumanoidStateType.PlatformStanding, true)
            character:FindFirstChild("HumanoidRootPart").AssemblyLinearVelocity = Vector3.zero


            -- character:FindFirstChild("HumanoidRootPart"):FindFirstChild("AlignPosition").Enabled = true
            character:FindFirstChild("HumanoidRootPart"):FindFirstChild("AlignOrientation").Enabled = true
            character:FindFirstChild("HumanoidRootPart"):FindFirstChild("BoatPosition").Enabled = false

            self.isPilot = true
        end
    end)

    BoatService.UpdateBoatPosition:Connect(function(moveVector, rotation, cFrame)
        self.moveVector = moveVector
        self.rotation = rotation
    end)
    BoatService.UpdateFuel:Connect(function(fuel)
        self.fuel = fuel
        self.hasFuel = self.fuel > 0

        self.updateHandle(self.hasFuel, self.fuel, self.speed)

        -- print(self.hasFuel, self.fuel)
    end)
    BoatService.DestroyFuel:Connect(function(part)
        if table.find(self.fuelToAdd, part) then
            table.remove(self.fuelToAdd, table.find(self.fuelToAdd, part))
        end
        -- part:Destroy()
    end)
end

return BoatController