local MessagingService = game:GetService("MessagingService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Packages = ReplicatedStorage.Packages

local Knit = require(Packages.knit)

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

    fuel = RunService:IsStudio() and 100 or 0,
    timeElapsed = 0,
    speed = 45,
    turnSpeed = 25,

    TakingBreak = {},
    fuelCache = {},
})

function BoatService:KnitInit()

    Knit.OnStart():andThen(function()
        raycastParams = RaycastParams.new()
        raycastParams.FilterType = Enum.RaycastFilterType.Blacklist
        raycastParams.FilterDescendantsInstances = {workspace.Boat:GetDescendants(), workspace:WaitForChild("WaterParts"):GetChildren()}
    end):catch(warn)

    local function playerAdded(player)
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
            if self.moveVector ~= Vector3.zero then
                local newCFrame = workspace.Boat.Anchor.CFrame * CFrame.new(workspace.Boat.Anchor.CFrame:VectorToWorldSpace(self.moveVector * step * self.speed))

                workspace.Boat.Anchor.CFrame = newCFrame
            end

            self.timeElapsed += step

            if self.timeElapsed >= TIME_TO_EMPTY_FUEL then
                self.timeElapsed = 0

                self.fuel -= 1
            
                self.Client.UpdateFuel:FireAll(self.fuel)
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
end

function BoatService:AssignPilot(player, cancel)
    if self.isTasking then
        return
    end

    self.isTasking = true

    if table.find(self.TakingBreak, player) then
        self.isTasking = false
        return false
    end

    if self.Pilot ~= nil and player ~= self.Pilot then
        self.isTasking = false
        return false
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
    elseif cancel then
        self.Pilot = nil

        self.Client.UpdateBoatPosition:FireAll(Vector3.zero, {})

        table.insert(self.TakingBreak, player)

        task.delay(2, function()
            table.remove(self.TakingBreak, table.find(self.TakingBreak, player))
        end)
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

function BoatService:RegisterFuel(_player, part, fuel)
    if table.find(self.fuelCache, part) then
        return
    end

    table.insert(self.fuelCache, part)
    
    self.fuel += fuel

    TutorialService:TaskCompleted("FUEL")

    self.Client.UpdateFuel:FireAll(self.fuel)
    self.Client.DestroyFuel:FireAll(part)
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