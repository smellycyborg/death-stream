local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ContextActionService = game:GetService("ContextActionService")
local UserInputService = game:GetService("UserInputService")

local Packages = ReplicatedStorage:WaitForChild("Packages")
local Classes = ReplicatedStorage:WaitForChild("Classes")
local Particles = ReplicatedStorage:WaitForChild("Particles")

local Knit = require(Packages:WaitForChild("knit"))
local Signal = require(Packages:WaitForChild("signal"))
local Projectile = require(Classes:WaitForChild("Projectile"))

local player = Players.LocalPlayer

local ProjectileController = Knit.CreateController({
    Name = "ProjectileController",
    Signals = {

    },

    equipped = nil,

    isHolding = false,

    timeElapsed = 0,
})

function ProjectileController:KnitInit()
    local projectile = Projectile.new(1, Vector3.zero, 3, 3, 0.4, 10, true)
    local maxDistance = 500

    ClientProjectiles = Instance.new("Folder", workspace)
    ClientProjectiles.Name = "ClientProjectiles"

    Knit.OnStart():andThen(function()
        camera = workspace.CurrentCamera

        raycastParams = RaycastParams.new()
        raycastParams.FilterDescendantsInstances = {player.Character, {workspace:WaitForChild("SpawnLocation")}}
        raycastParams.FilterType = Enum.RaycastFilterType.Blacklist

        workspace:WaitForChild("Projectiles").ChildAdded:Connect(function(child)
            local name = child:GetAttribute("Name")
            local clone = ReplicatedStorage:FindFirstChild("Projectiles"):FindFirstChild(name):Clone()
            clone.PrimaryPart.Anchored = true

            clone:SetAttribute("Key", child:GetAttribute("Key"))

            clone.Parent = ClientProjectiles
        end)
        workspace:WaitForChild("Projectiles").ChildRemoved:Connect(function(child)
            local key = child:GetAttribute("Key")
            for _, model in ClientProjectiles:GetChildren() do
                if model:GetAttribute("Key") == key then
                    model:Destroy()
                end
            end
        end)
    end)

    local function castProjectile(actionName, inputState, inputObject)
        if inputState == Enum.UserInputState.Begin then
            self.isHolding = true
            self.inputPosition = inputObject.Position

            local unitRay = camera:ScreenPointToRay(self.inputPosition.X, self.inputPosition.Y)
            local raycastResult = workspace:Raycast(unitRay.Origin, unitRay.Direction * maxDistance, raycastParams)

            local projectilePosition
            if raycastResult then
                projectilePosition = raycastResult.Position
            else
                projectilePosition = player.Character.Head.Position + camera.CFrame.LookVector * maxDistance
            end

            local rootPart = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
            local startPosition = rootPart.Position + (projectilePosition - rootPart.Position).Unit * 5
            projectile:cast(startPosition, projectilePosition, 100)
        elseif inputState == Enum.UserInputState.End then
            self.isHolding = false

            projectile:cancel()

            local unitRay = camera:ScreenPointToRay(self.inputPosition.X, self.inputPosition.Y)
            local raycastResult = workspace:Raycast(unitRay.Origin, unitRay.Direction * maxDistance, raycastParams)

            local projectilePosition
            if raycastResult then
                projectilePosition = raycastResult.Position
            else
                projectilePosition = player.Character.Head.Position + camera.CFrame.LookVector * maxDistance
            end

            local rootPart = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
            local startPosition = rootPart.Position + (projectilePosition - rootPart.Position).Unit * 5

            ProjectileService:CastProjectile(startPosition, projectilePosition):andThen(function()
            
            end)

            self.inputPosition = nil
        end
    end

    local function onInputChanged(input, gameProcessed)
        if input.UserInputState ~= Enum.UserInputState.End and self.isHolding then
            self.inputPosition = input.Position
        end
    end

    local function characterAdded(character)
        character.ChildAdded:Connect(function(child)
            if child.Name == "Tnt" then
                self.equipped = child.Name

                ContextActionService:BindAction(
                    "CastProjectile",
                    castProjectile,
                    true,
                    Enum.KeyCode.ButtonR2,
                    Enum.UserInputType.MouseButton1
                )
            elseif child.Name ~= "Tnt" then
                self.isHolding = false
                projectile:cancel() 
            end
        end)
        character.ChildRemoved:Connect(function(child)
            if child:IsA("Tool") then
                self.isHolding = false
                projectile:cancel()
            end

            if child.Name == "Tnt" then
                self.equipped = nil

                ContextActionService:UnbindAction("CastProjectile")
            end
        end)
    end

    local function stepped(_timeGoneBy, step)
        -- if player.Character and player.Character:FindFirstChild("Head") then
        --     if player.Character:FindFirstChild("Head").CanCollide == true then
        --         player.Character:FindFirstChild("Head").CanCollide = false
        --     end
        --     player.Character.Head.CFrame = CFrame.lookAt(player.Character.Head.Position, player.Character.Head.Position + workspace.CurrentCamera.CFrame.LookVector)
        -- end

        task.spawn(function()
            for _, model in ClientProjectiles:GetChildren() do
                local key = model:GetAttribute("Key")
    
                for _, part in workspace:FindFirstChild("Projectiles"):GetChildren() do
                    if part:GetAttribute("Key") == key then
                        model.PrimaryPart.CFrame = part.CFrame
                    end
                end
            end
        end)

        if self.isHolding then
            self.timeElapsed += step
            
            if self.timeElapsed >= 1 then
                self.timeElapsed = 0

                local unitRay = camera:ScreenPointToRay(self.inputPosition.X, self.inputPosition.Y)
                local raycastResult = workspace:Raycast(unitRay.Origin, unitRay.Direction * maxDistance, raycastParams)

                local projectilePosition
                if raycastResult then
                    projectilePosition = raycastResult.Position
                else
                    projectilePosition = player.Character.Head.Position + camera.CFrame.LookVector * maxDistance
                end
    
                local rootPart = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
                local startPosition = rootPart.Position + (projectilePosition - rootPart.Position).Unit * 5
                projectile:cast(startPosition, projectilePosition, 100)
            end
        elseif not self.isHolding and self.timeElapsed > 0 then
            self.timeElapsed = 0
        end
    end

    if player.Character then
        characterAdded(player.Character)
    end
    player.CharacterAdded:Connect(characterAdded)
    UserInputService.InputChanged:Connect(onInputChanged)
    RunService.Stepped:Connect(stepped)
end

function ProjectileController:KnitStart()
    ProjectileService = Knit.GetService("ProjectileService")

    ProjectileService.EmitParticles:Connect(function(particlesName, position)
        local clone = Particles:FindFirstChild(particlesName):Clone()
        clone.Position = position
        clone.Parent = workspace

        clone:FindFirstChildOfClass("ParticleEmitter"):Emit(clone:GetAttribute("EmitCount"))

        task.delay(1, function()
            clone:Destroy()
        end)
    end)
end

return ProjectileController