local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Packages = ReplicatedStorage.Packages
local Classes = ReplicatedStorage.Classes

local Knit = require(Packages.knit)

local DEFAULT_FORCE = 100
local DECAY = 0.4
local GRAVITY = 1
local GRAVITY_CONVERTED = 196.2 / 9.8
local MAX_BOUNCES = 3
local TNT_TIME = 2
local TNT_DAMAGE_RANGE = 15

local ProjectileService = Knit.CreateService({
	Name = "ProjectileService",
    Client = {
        EmitParticles = Knit.CreateSignal(),
    },

    ProjectilesPerKey = {},
    characters = {},

    wind = Vector3.zero,
})

function ProjectileService:KnitInit()
    Projectiles = Instance.new("Folder", workspace)
    Projectiles.Name = "Projectiles"

    Knit.OnStart():andThen(function()
        raycastParams = RaycastParams.new()
        raycastParams.FilterDescendantsInstances = {{workspace:WaitForChild("SpawnLocation")}}
        raycastParams.FilterType = Enum.RaycastFilterType.Blacklist
    end)

    self.playSoundEffect = function(soundName, position)
        local soundPart = Instance.new("Part")
        soundPart.Position = position
        soundPart.Transparency = 1
        soundPart.Anchored = true
        soundPart.Parent = workspace

        AudioService:PlaySoundEffectForAll(soundName, soundPart)

        task.delay(1.8, function()
            soundPart:Destroy()
        end)
    end

    local function characterAdded(character)
        table.insert(self.characters, character)

        raycastParams.FilterDescendantsInstances = {self.characters, {workspace:WaitForChild("SpawnLocation")}}
    end

    local function characterRemoving(character)
        if table.find(self.characters, character) then
            table.remove(self.characters, table.find(self.characters, character))
        end
    end

    local function playerAdded(player)
        if player.Character then
            task.spawn(characterAdded, player.Character)
        end
        player.CharacterAdded:Connect(characterAdded)
        player.CharacterRemoving:Connect(characterRemoving)
    end

    local function stepped(step)
        for _, part in Projectiles:GetChildren() do
            local key = part:GetAttribute("Key")

            self.ProjectilesPerKey[key].timeElapsed += step

            if self.ProjectilesPerKey[key].timeElapsed >= TNT_TIME then
                local function dealDamageToNear(npcs)
                    for _, npcPart in npcs do
                        task.spawn(function()
                            local distance = (part.Position - npcPart.Position).Magnitude
                            if distance <= TNT_DAMAGE_RANGE then
                                local npcKey = npcPart:GetAttribute("Key")
                                NpcService:DealDamage(npcKey, 100)
                            end
                        end)
                    end
                end

                self.Client.EmitParticles:FireAll("Explosion", part.Position)

                self.playSoundEffect("Explosion", part.Position)

                dealDamageToNear(workspace:FindFirstChild("NpcParts"):GetChildren())
                dealDamageToNear(workspace:FindFirstChild("IndianParts"):GetChildren())

                part:Destroy()
                self.ProjectilesPerKey[key] = nil
            end

            if self.ProjectilesPerKey[key] and self.ProjectilesPerKey[key].done ~= true then
                self.ProjectilesPerKey[key].t += step
                self.ProjectilesPerKey[key].currentVelocity = self.ProjectilesPerKey[key].velocity + self.ProjectilesPerKey[key].acceleration * self.ProjectilesPerKey[key].t

                local projectile = self.ProjectilesPerKey[key]

                local projectilePosition = Vector3.new(
                    projectile.start.X + projectile.velocity.X * projectile.t + 0.5 * projectile.acceleration.X * projectile.t * projectile.t,
                    projectile.start.Y + projectile.velocity.Y * projectile.t + 0.5 * projectile.acceleration.Y * projectile.t * projectile.t,
                    projectile.start.Z + projectile.velocity.Z * projectile.t + 0.5 * projectile.acceleration.Z * projectile.t * projectile.t
                )

                local raycastResult = workspace:Raycast(part.Position, projectilePosition - part.Position, raycastParams)

                part.Position = projectilePosition

                if raycastResult then 
                    self.ProjectilesPerKey[key].t = 0
                    self.ProjectilesPerKey[key].totalBounces += 1

                    self.playSoundEffect("HitDirt", raycastResult.Position)

                    if self.ProjectilesPerKey[key].totalBounces < MAX_BOUNCES then
                        self.ProjectilesPerKey[key].velocity = DECAY * (projectile.currentVelocity - 2 * projectile.currentVelocity:Dot(raycastResult.Normal) * raycastResult.Normal)

                        self.ProjectilesPerKey[key].start = raycastResult.Position
                    else
                        self.ProjectilesPerKey[key].done = true
                    end
                end
            end
        end
    end

    for _, player in Players:GetPlayers() do
        task.spawn(playerAdded, player)
    end
    Players.PlayerAdded:Connect(playerAdded)
    RunService.Heartbeat:Connect(stepped)
end

function ProjectileService:KnitStart()
    NpcService = Knit.GetService("NpcService")
    AudioService = Knit.GetService("AudioService")
end

function ProjectileService:CastProjectile(player, startPosition, hitPosition)
    local tnt = player:FindFirstChild("Tnt")
    if tnt then
        player:FindFirstChild("Tnt").Value -= 1
        if player:FindFirstChild("Tnt").Value < 0 then
            player:FindFirstChild("Tnt").Value = 0
        end
    end

    local part = Instance.new("Part")
    part.Anchored = true
    part.Position = startPosition
    part.CanCollide = false
    part.Color = Color3.fromRGB(184, 87, 87)
    part.Transparency = 1

	local velocity = (hitPosition - startPosition).Unit * DEFAULT_FORCE
	local acceleration = Vector3.new(self.wind.X, self.wind.Y - GRAVITY * 9.8, self.wind.Z) * GRAVITY_CONVERTED

    local key = HttpService:GenerateGUID()
    part:SetAttribute("Key", key)
    part:SetAttribute("Name", "Tnt")

    local data = {
        done = false,
        t = 0,
        timeElapsed = 0,
        totalBounces = 0,
        velocity = velocity,
        start = startPosition,
        acceleration = acceleration,
        currentVelocity = velocity,
        currentPosition = startPosition
    }

    self.ProjectilesPerKey[key] = data 

    part.Parent = Projectiles
end

function ProjectileService.Client:CastProjectile(player, startPosition, hitPosition)
    return self.Server:CastProjectile(player, startPosition, hitPosition)
end

return ProjectileService