local MessagingService = game:GetService("MessagingService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Packages = ReplicatedStorage.Packages
local Functions = ReplicatedStorage.Functions

local Knit = require(Packages.knit)
local IsPartWithinBounds = require(Functions.IsPartWithinBounds)

local TIME_TO_EMPTY_FUEL = 2.5

local BoatService = Knit.CreateService({
	Name = "BoatService",
    Client = {
        UpdatePlayerPilotControls = Knit.CreateSignal(),
        UpdateBoatPosition = Knit.CreateSignal(),
        UpdateFuel = Knit.CreateSignal(),
        DestroyFuel = Knit.CreateSignal(),
    },

    Pilot = nil,

    isTasking = false,
    isMoving = false,
    started = false,

    fuel = RunService:IsStudio() and 100 or 0,
    timeElapsed = 0,
    speed = 0,
    acceleration = 5,
    maxSpeed = 50,
    turnSpeed = 25,
    distanceTraveled = 0,

    TakingBreak = {},
    fuelCache = {},
})

function BoatService:KnitInit()
    local function studsToKilometers(studs)
        return math.ceil(studs * 0.28)
    end

    Knit.OnStart():andThen(function()
        raycastParams = RaycastParams.new()
        raycastParams.FilterType = Enum.RaycastFilterType.Blacklist
        raycastParams.FilterDescendantsInstances = {workspace.Boat:GetDescendants(), workspace:WaitForChild("WaterParts"):GetChildren()}

        StartingPart = workspace.Start
        StartingPart.Transparency = 1
        Boat = workspace.Boat
        PilotPart = Boat.PilotPart
        Boat:SetAttribute("Distance", self.distanceTraveled)

        for _, part in workspace.Boat:GetDescendants() do
            if part.Name == "Hitbox" then
                part.Transparency = 1
                part.Touched:Connect(function(otherPart)
                    if otherPart:FindFirstAncestorOfClass("Model") and otherPart:FindFirstAncestorOfClass("Model").Name == "WaterPlant" then
                        otherPart:FindFirstAncestorOfClass("Model"):Destroy()
                    elseif otherPart and otherPart.Parent and otherPart.Parent.Name == "NpcParts" and self.isMoving then
                        NpcService:DealDamage(otherPart:GetAttribute("Key"), 100)
                    end
                end)
            elseif part.Name == "NpcHitbox" or part.Name == "OuterHitbox" or part.Name == "InnerHitbox" or part.Name == "NotActive" then
                part.Transparency = 1
            end
        end
    end):catch(warn)

    self._isPositionInsidePartXZ = function(partPos, movingPartPos, sizeX, sizeZ)
        local size = Vector3.new(sizeX, 0, sizeZ) / 2
    
        return (math.abs(movingPartPos.X - partPos.X) <= size.X) and
               (math.abs(movingPartPos.Z - partPos.Z) <= size.Z)
    end

    local function playerAdded(player)
        local multiplier = Instance.new("NumberValue")
        multiplier.Name = "BoatMultiplier"
        multiplier.Value = 1
        multiplier.Parent = player

        player.CharacterAdded:Connect(function(char)
            local human = char:FindFirstChild("Humanoid")
            human.Died:Connect(function()
                if self.Pilot == player then
                    self.Pilot = nil
                end
            end)
        end)
       self.Client.UpdateFuel:Fire(player, self.fuel)
    end
    local function playerRemoving(player)
        
    end

    for _, player in Players:GetPlayers() do
        task.spawn(playerAdded, player)
    end
    Players.PlayerAdded:Connect(playerAdded)
    Players.PlayerRemoving:Connect(playerRemoving)
    RunService.Heartbeat:Connect(function(step)
        if self.isMoving then
            if not self.started then
                self.started = true
                AudioService:SetCurrentSong("StartedBoat")
            end
            
            if self.moveVector ~= Vector3.zero then
                self.speed = math.min(self.speed + (self.acceleration * step), self.maxSpeed * self.Pilot:FindFirstChild("BoatMultiplier").Value)
            else
                self.speed *= math.pow(0.8, step * 60 * 0.1)

                if self.speed < 0.5 then
                    self.speed = 0
                end
            end

            workspace.Boat:SetAttribute("Speed", self.speed)
            local newCFrame = workspace.Boat.Anchor.CFrame * CFrame.new(workspace.Boat.Anchor.CFrame:VectorToWorldSpace(self.moveVector * step * self.speed))

            workspace.Boat.Anchor.CFrame = newCFrame

            self.timeElapsed += step

            if self.timeElapsed >= TIME_TO_EMPTY_FUEL then
                self.timeElapsed = 0

                self.fuel -= 1
            
                self.Client.UpdateFuel:FireAll(self.fuel)
            end
        elseif self.Pilot == nil and self.speed > 0 then
            self.speed *= math.pow(0.8, step * 60 * 0.1)

            if self.speed < 0.5 then
                self.speed = 0
            end

            workspace.Boat:SetAttribute("Speed", self.speed)
            local newCFrame = workspace.Boat.Anchor.CFrame * CFrame.new(workspace.Boat.Anchor.CFrame:VectorToWorldSpace(self.moveVector * step * self.speed))

            workspace.Boat.Anchor.CFrame = newCFrame

            self.timeElapsed += step

            if self.timeElapsed >= TIME_TO_EMPTY_FUEL then
                self.timeElapsed = 0

                self.fuel -= 1
            
                self.Client.UpdateFuel:FireAll(self.fuel)
            end
        end

        local distanceFromStart = (StartingPart.Position - workspace.Boat.Handle.Position).Magnitude
        local distanceConverted = studsToKilometers(distanceFromStart)
        if self.distanceTraveled ~= distanceConverted then
            self.distanceTraveled = distanceConverted

            workspace.Boat:SetAttribute("Distance", self.distanceTraveled)
        end

        if self.Pilot then
            local rootPart = self.Pilot.Character and self.Pilot.Character:FindFirstChild("HumanoidRootPart")
            if rootPart then
                local distance = (PilotPart.Position - rootPart.Position).Magnitude
                if distance > 4 and distance ~= math.huge then
                    self:AssignPilot(self.Pilot, true)

                    print("Distance for pilot is greater than 4..")
                end
            end
        end
    end)

    for _, part in workspace.Boat:GetDescendants() do
        if part.Name == "CenterHitbox" then
            continue
        end
        if part:IsA("BasePart") or part:IsA("Part") or part:IsA("MeshPart") then
            part.CollisionGroup = "NpcGroup"
        end
    end
end

function BoatService:KnitStart()
    TutorialService = Knit.GetService("TutorialService")
    NpcService = Knit.GetService("NpcService")
    AudioService = Knit.GetService("AudioService")
end

function BoatService:AssignPilot(player, cancel)
    if self.isTasking then
        return -- warn(":AssignPilot() is alreadt tasking...")
    end

    self.isTasking = true

    if table.find(self.TakingBreak, player) then
        self.isTasking = false
        return false --, warn(":AssignPilot() player taking a break...")
    end

    if self.Pilot == player and not cancel then
        self.isTasking = false
        return false
    end

    if self.Pilot == nil and not cancel then
        self.Pilot = player

        for _, part in workspace:FindFirstChild("Boat"):GetDescendants() do
            if part:IsA("Part") or part:IsA("BasePart") or part:IsA("MeshPart") then
                if part.Anchored == false then
                    part:SetNetworkOwner(player)
                end
            end
        end
    elseif cancel and self.Pilot == player then
        self.Pilot = nil

        task.delay(2, function()
            table.remove(self.TakingBreak, table.find(self.TakingBreak, player))
        end)

        table.insert(self.TakingBreak, player)

        self.Client.UpdateBoatPosition:FireAll(Vector3.zero, {})
    end

    self.Client.UpdatePlayerPilotControls:Fire(player, cancel)

    self.isTasking = false

    return true
end

function BoatService:MoveBoat(player, moveVector, rotation, cFrame)
    if self.moveVector == moveVector and self.rotation == rotation then
        self.isMoving = false
        return false
    end

    self.moveVector = moveVector
    self.rotation = rotation

    if self.Pilot == player and self.fuel > 0 then
        if moveVector ~= Vector3.zero then
            self.isMoving = true
        else
            if self.fuelTask then
                task.cancel(self.fuelTask)
            end
        end
    
        self.Client.UpdateBoatPosition:FireAll(moveVector, rotation, cFrame)

        return true
    else
        self.isMoving = false
        self.Client.UpdateBoatPosition:FireAll(Vector3.zero, {})

        return false
    end
end

function BoatService:RegisterFuel(_player, part, fuel, key)
    if table.find(self.fuelCache, key) then
        return
    end

    table.insert(self.fuelCache, key)
    
    self.fuel += fuel

    AudioService:PlaySoundEffectForAll("Burn", workspace.Boat.HatchPromptPart)
    TutorialService:TaskCompleted("FUEL")

    self.Client.UpdateFuel:FireAll(self.fuel)
    self.Client.DestroyFuel:FireAll(part)
end

function BoatService:CheckBounds(movingPart)
    for _, part in workspace.Boat:GetDescendants() do
        if not part:IsA("Part") and not part:IsA("MeshPart") and not part:IsA("BasePart") then
            continue
        end

        if part.Name == "OuterHitbox" then
            if IsPartWithinBounds(part, movingPart) then
                return part
            end
        end
    end

    for _, part in workspace.Boat:GetDescendants() do
        if not part:IsA("Part") and not part:IsA("MeshPart") and not part:IsA("BasePart") then
            continue
        end

        if part.Name == "InnerHitbox" or part.Name == "InnerHitboxTri" then
            if IsPartWithinBounds(part, movingPart) then
                return part
            end
        end
    end

    return false
end

function BoatService:AddMultiplier(player)
    player:FindFirstChild("BoatMultiplier").Value = 1.25
end

function BoatService.Client:AssignPilot(player, cancel)
    return self.Server:AssignPilot(player, cancel)
end

function BoatService.Client:MoveBoat(player, moveVector, rotation, cFrame)
    self.moveVector = moveVector
    self.rotation = rotation

    return self.Server:MoveBoat(player, moveVector, rotation, cFrame)
end

function BoatService.Client:RegisterFuel(player, part, fuel)
    return self.Server:RegisterFuel(player, part, fuel)
end

return BoatService