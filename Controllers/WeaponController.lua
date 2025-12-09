local ContextActionService = game:GetService("ContextActionService")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Packages = ReplicatedStorage:WaitForChild("Packages")
local Classes = ReplicatedStorage:WaitForChild("Classes")
local Elements = ReplicatedStorage:WaitForChild("Elements")
local Functions = ReplicatedStorage:WaitForChild("Functions")
local Config = ReplicatedStorage:WaitForChild("Config")
local Billboards = ReplicatedStorage:WaitForChild("Billboards")

local Knit = require(Packages:WaitForChild("knit"))
local Roact = require(Packages:WaitForChild("roact"))
local RoactHooks = require(Packages:WaitForChild("roact-hooks"))
local RoactTemplate = require(Packages:WaitForChild("roact-template"))
local PlatformChecker = require(Functions:WaitForChild("PlatformChecker"))
local Items = require(Config:WaitForChild("Items"))
local BulletTracer = require(Classes:WaitForChild("BulletTracer"))

local WeaponInfo = RoactTemplate.fromInstance(Roact, Elements:WaitForChild("WeaponInfo"))
local HitMarker = RoactTemplate.fromInstance(Roact, Elements:WaitForChild("HitMarker"))
local TickMark = Billboards:WaitForChild("TickMark")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

local MAX_BULLET_DISTANCE = 100
local BULLET_SPEED = 200

local WeaponController = Knit.CreateController({
    Name = "WeaponController",

    equipped = false,
    buttonProcessing = false,
    gunEquipped = false,
    weaponEquipped = false,
    tntEquipped = false,

    equippedName = "",

    currentAmmo = 0,
    totalAmmo = 0,
    maxAmmo = 0,

    ammoPerKey = {},
    bullets = {},
    buttons = {},
})

function WeaponController:KnitInit()
    AudioController = Knit.GetController("AudioController")

    playerGui = player:WaitForChild("PlayerGui")
    local Backpack = player:WaitForChild("Backpack")

    local NpcParts = workspace:WaitForChild("NpcParts")

    player.ChildAdded:Connect(function(child)
        if child.Name == "Tnt" then
            child:GetPropertyChangedSignal("Value"):Connect(function()
                self.updateHandle(self.gunEquipped, self.weaponEquipped, self.equippedName, self.ammoPerKey, self.tntEquipped)
            end)
        end
    end)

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

        task.wait(0.1)
        
        self.buttonProcessing = false
    end

    self._performRaycastOnSword = function(plr, sword)
        local start = sword.Handle.Position -- base of the sword
        local tip = sword:FindFirstChild("Tip", true).Position -- tip of the sword
    
        local raycastParams = RaycastParams.new()
        raycastParams.FilterType = Enum.RaycastFilterType.Blacklist
        raycastParams.FilterDescendantsInstances = {plr.Character, sword}
    
        local result = workspace:Blockcast(sword.Handle.CFrame, Vector3.new(1, 1, 1), (tip - start).Unit * 5, raycastParams)
    
        if result then
            local bodyPart = result.Instance

            local npcKey, npcType
            if bodyPart:GetAttribute("ZombieKey") or bodyPart.Parent:GetAttribute("ZombieKey") then
                npcKey = bodyPart:GetAttribute("ZombieKey") or bodyPart.Parent:GetAttribute("ZombieKey")
                npcType = "Npc"
            elseif bodyPart:GetAttribute("MonkeyKey") or bodyPart.Parent:GetAttribute("MonkeyKey") then
                npcKey = bodyPart:GetAttribute("MonkeyKey") or bodyPart.Parent:GetAttribute("MonkeyKey")
                npcType = "Animal"
            elseif bodyPart:GetAttribute("IndianKey") or bodyPart.Parent:GetAttribute("IndianKey") then
                npcKey = bodyPart:GetAttribute("IndianKey") or bodyPart.Parent:GetAttribute("IndianKey")
                npcType = "Npc"
            end

            if npcKey then
                return bodyPart.Parent
            else
                return false
            end
        else
            return false
        end
    end

    local function sawedOff(actionName, inputState, inputObject)
        if inputState == Enum.UserInputState.Begin and self.equipped then
            local direction = camera.CFrame.LookVector
            local screenToWorldRay = Ray.new(camera.CFrame.Position, direction)

            WeaponService:Attack(screenToWorldRay.Origin, screenToWorldRay.Direction):andThen(function(success)
                -- print(success)
            end)
        end
    end

    local function samurai(actionName, inputState, inputObject)
        if inputState == Enum.UserInputState.Begin then
            WeaponService:Attack():andThen(function(success)
                if success then
                    
                end
            end)
        end
    end
    
    local function axe(actionName, inputState, inputObject)
        if inputState == Enum.UserInputState.Begin then
            WeaponService:Attack():andThen(function(success)
                if success then
                    
                end
            end)
        end
    end

    local function characterAdded(character)
        character:WaitForChild("Humanoid").Died:Connect(function()
            self.equipped = false

            ContextActionService:UnbindAction("SawedOff")
        end)
        character.ChildAdded:Connect(function(child)

            if child.Name == "SawedOffShotgun" or child.Name == "HandRifle" or child.Name == "Gat" then
                self.equippedName = child.Name

                self.equipped = true
                self.gunEquipped = true
                self.weaponEquipped = true

                AmmoService:GetAmmo(self.equippedName):andThen(function(ammo)
                    self.ammoPerKey[self.equippedName] = ammo
                    self.updateHandle(self.gunEquipped, self.weaponEquipped, self.equippedName, self.ammoPerKey, self.tntEquipped)
                end)

                self.weaponConnection = child:GetAttributeChangedSignal("CurrentAmmo"):Connect(function()
                    self.updateHandle(self.gunEquipped, self.weaponEquipped, self.equippedName, self.ammoPerKey, self.tntEquipped)
                end)

                ContextActionService:BindAction(
                    "SawedOff",
                    sawedOff,
                    true,
                    Enum.KeyCode.ButtonR2,
                    Enum.UserInputType.MouseButton1
                )
                self._createMobileButton("SawedOff", "Attack")

                self.updateHandle(self.gunEquipped, self.weaponEquipped, self.equippedName, self.ammoPerKey, self.tntEquipped)
            elseif child.Name == "Samurai" then
                self.weaponEquipped = true

                ContextActionService:BindAction(
                    "Samurai",
                    samurai,
                    true,
                    Enum.KeyCode.ButtonR2,
                    Enum.UserInputType.MouseButton1
                )
                self._createMobileButton("Samurai", "Attack")

                self.updateHandle(self.gunEquipped, self.weaponEquipped, self.equippedName, self.ammoPerKey, self.tntEquipped)
            elseif child.Name == "MasticAxe" then
                self.weaponEquipped = true

                ContextActionService:BindAction(
                    "Axe",
                    axe,
                    true,
                    Enum.KeyCode.ButtonR2,
                    Enum.UserInputType.MouseButton1
                )
                self._createMobileButton("Axe", "Attack")

                self.updateHandle(self.gunEquipped, self.weaponEquipped, self.equippedName, self.ammoPerKey, self.tntEquipped)
            elseif child.Name == "Tnt" then
                self.weaponEquipped = true
                self.tntEquipped = true

                self.updateHandle(self.gunEquipped, self.weaponEquipped, self.equippedName, self.ammoPerKey, self.tntEquipped)
            end 
        end)
        character.ChildRemoved:Connect(function(child)
            if child.Name == "SawedOffShotgun" or child.Name == "HandRifle" or child.Name == "Gat" then
                self.equipped = false
                self.gunEquipped = false
                self.weaponEquipped = false

                if self.weaponConnection then
                    self.weaponConnection:Disconnect()
                    self.weaponConnection = nil
                end

                ContextActionService:UnbindAction("SawedOff")

                self.updateHandle(self.gunEquipped, self.weaponEquipped, self.equippedName, self.ammoPerKey, self.tntEquipped)
            elseif child.Name == "Samurai" then
                self.weaponEquipped = false

                ContextActionService:UnbindAction("Samurai")

                self.updateHandle(self.gunEquipped, self.weaponEquipped, self.equippedName, self.ammoPerKey, self.tntEquipped)
            elseif child.Name == "MasticAxe" then
                self.weaponEquipped = false

                ContextActionService:UnbindAction("Axe")

                self.updateHandle(self.gunEquipped, self.weaponEquipped, self.equippedName, self.ammoPerKey, self.tntEquipped)
            elseif child.Name == "Tnt" then
                self.weaponEquipped = false
                self.tntEquipped = false

                self.updateHandle(self.gunEquipped, self.weaponEquipped, self.equippedName, self.ammoPerKey, self.tntEquipped)
            end
        end)
    end

    local function createBullet(originPosition, direction)
        local part = Instance.new("Part")
        part.CFrame = CFrame.new(originPosition)
        part.Anchored = true
        part.CanCollide = false
        part.Massless = false
        part.Size = Vector3.new(0.1, 0.1, 0.1)
        part.Color = Color3.fromRGB(192, 159, 97)
        part.Shape = Enum.PartType.Ball
        part.Parent = workspace
        
        local info = {
            part = part,
            originPosition = originPosition,
            direction = direction,
        }

        self.bullets[#self.bullets+1] = info
    end

    local function characterRemoved(char)

    end

    self._performRaycastForBullets = function(uniqueKey, attackingUserId, originPosition, ...)
        local attackingPlayer = Players:GetPlayerByUserId(attackingUserId)
        if not attackingPlayer then
            return false
        end
        local attackingCharacter = attackingPlayer.Character
        if not attackingCharacter then
            return false
        end
    
        local function _getRayResult(direction)
            local raycastParams = RaycastParams.new()
            raycastParams.FilterType = Enum.RaycastFilterType.Blacklist
            raycastParams.FilterDescendantsInstances = {attackingCharacter, NpcParts:GetChildren()}
    
            for i = 1, MAX_BULLET_DISTANCE do
                local result = workspace:Raycast(originPosition, direction * i, raycastParams)
                if result then
                    -- warn("Result Instance:  ", result.Instance)
                    -- warn("Instance Parent:  ", result.Instance.Parent)
                    -- warn("Direction:  ", direction)

                    local startPosition = player.Character and player.Character:FindFirstChildOfClass("Tool") and player.Character:FindFirstChildOfClass("Tool"):FindFirstChild("Handle", true).Position
                    if not startPosition then
                        return
                    end
                    local targetPosition = originPosition + (direction.Unit * 15)
                    BulletTracer(startPosition, targetPosition)
    
                    -- _createHitPart(result.Position, Color3.new(0.949019, 0.219607, 1), Vector3.new(1, 1, 1))
                    local bodyPart = result.Instance

                    local npcKey, npcType
                    if bodyPart:GetAttribute("ZombieKey") or bodyPart.Parent:GetAttribute("ZombieKey") then
                        npcKey = bodyPart:GetAttribute("ZombieKey") or bodyPart.Parent:GetAttribute("ZombieKey")
                        npcType = "Npc"
                    elseif bodyPart:GetAttribute("MonkeyKey") or bodyPart.Parent:GetAttribute("MonkeyKey") then
                        npcKey = bodyPart:GetAttribute("MonkeyKey") or bodyPart.Parent:GetAttribute("MonkeyKey")
                        npcType = "Animal"
                    elseif bodyPart:GetAttribute("IndianKey") or bodyPart.Parent:GetAttribute("IndianKey") then
                        npcKey = bodyPart:GetAttribute("IndianKey") or bodyPart.Parent:GetAttribute("IndianKey")
                        npcType = "Npc"
                    end
    
                    if npcKey then
                        -- if not result.Instance.Parent:GetAttribute("PickUp") then
                            return bodyPart
                        -- end
                    else
                        return false
                    end
    
                else
                    continue
                end
            end
            return false
        end
    
        for _, direction in {...} do
            local bodyPart = _getRayResult(direction)
            if bodyPart and bodyPart.Parent then

                local npcKey, npcType
                if bodyPart:GetAttribute("ZombieKey") or bodyPart.Parent:GetAttribute("ZombieKey") then
                    npcKey = bodyPart:GetAttribute("ZombieKey") or bodyPart.Parent:GetAttribute("ZombieKey")
                    npcType = "Npc"
                elseif bodyPart:GetAttribute("MonkeyKey") or bodyPart.Parent:GetAttribute("MonkeyKey") then
                    npcKey = bodyPart:GetAttribute("MonkeyKey") or bodyPart.Parent:GetAttribute("MonkeyKey")
                    npcType = "Animal"
                elseif bodyPart:GetAttribute("IndianKey") or bodyPart.Parent:GetAttribute("IndianKey") then
                    npcKey = bodyPart:GetAttribute("IndianKey") or bodyPart.Parent:GetAttribute("IndianKey")
                    npcType = "Npc"
                end

                task.spawn(function()
                    local highlight = Instance.new("Highlight")
                    highlight.OutlineTransparency = 1
                    highlight.FillTransparency = 0.6
                    highlight.Parent = bodyPart.Parent

                    local tickMark = TickMark:Clone()

                    task.delay(0.35, function()
                        highlight:Destroy()
                        tickMark:Destroy()
                    end)

                    tickMark.Parent = playerGui

                    tickMark.Adornee = bodyPart:IsA("Model") and bodyPart:FindFirstChild("Torso") or bodyPart.Parent:FindFirstChild("Torso")
                end)

                WeaponService:RegisterBulletForInvolved(uniqueKey, attackingUserId, bodyPart, npcKey, npcType):andThen(function(hasRegistered)
                    if hasRegistered then
                        if attackingCharacter and player.Character and attackingCharacter == player.Character then
                            if player.Character:FindFirstChildOfClass("Tool")
                            and player.Character:FindFirstChildOfClass("Tool").Name == "Gat" then
                                AudioController.Signals.PlaySoundFromClient:Fire("GatDamage")
                            end
                        end
                        -- print("Successfuly registered bullet on server.")
                    end
                end)
            end
        end
    end

    local function weaponGui(props, hooks)
        local gunEquipped = props.gunEquipped or false
        local weaponEquipped = props.weaponEquipped or false
        local tntEquipped = props.tntEquipped or false
        local ammoPerKey = props.ammoPerKey or {}
        local equippedName = props.equippedName or ""

        local totalAmmo = ammoPerKey[equippedName] or 0
        local maxAmmo = player.Character and player.Character:FindFirstChildOfClass("Tool")
        and player.Character:FindFirstChildOfClass("Tool"):GetAttribute("MaxAmmo") or 0
        local currentAmmo = player.Character and player.Character:FindFirstChildOfClass("Tool")
        and player.Character:FindFirstChildOfClass("Tool"):GetAttribute("CurrentAmmo") or 0

        local keybindText = ""
        local platform = PlatformChecker.platform or "NONE"
        if platform == "console" then
            keybindText = "R2"
        else
            keybindText = "M1"
        end

        local totalTnt = player:FindFirstChild("Tnt") and player:FindFirstChild("Tnt").Value or 0

        return Roact.createElement("ScreenGui", {
            ResetOnSpawn = false,
        }, {
            Hitmarker = Roact.createElement(HitMarker, {
                [RoactTemplate.Root] = {
                    Visible = gunEquipped,
                }
            }),
            Weapon = Roact.createElement(WeaponInfo, {
                KeybindHolder = {
                    Visible = weaponEquipped,
                },
                KeybindLabel = {
                    Text = keybindText,
                },
                TntHolder = {
                    Visible = tntEquipped,
                },
                Filler = {
                    Visible = gunEquipped ~= true and tntEquipped ~= true,
                },
                AmmoHolder = {
                    Visible = gunEquipped,
                },
                CurrentAmmo = {
                    Text = currentAmmo .. "/" .. maxAmmo,
                },
                TotalTnt = {
                    Text = totalTnt,
                },
                TotalAmmo = {
                    Text = totalAmmo,
                },
            })
        })
    end

    local Weapon = RoactHooks.new(Roact)(weaponGui)

    local handle = Roact.mount(Roact.createElement(Weapon, {
        weaponEquipped = false,
        gunEquipped = false,
        tntEquipped = false,
        equippedName = "",
        ammoPerKey = {},
    }), playerGui, "Weapon")

    self.updateHandle = function(gunEquipped, weaponEquipped, equippedName, ammoPerKey, tntEquipped)
        Roact.update(handle, Roact.createElement(Weapon, {
            gunEquipped  = gunEquipped,
            weaponEquipped = weaponEquipped,
            equippedName = equippedName,
            ammoPerKey = ammoPerKey,
            tntEquipped = tntEquipped,
        }), playerGui, "Weapon")
    end

    if player.Character then
        task.spawn(characterAdded, player.Character)
    end
    player.CharacterAdded:Connect(characterAdded)
    player.CharacterRemoving:Connect(characterRemoved)
    
    RunService.Stepped:Connect(function(timeGoneBy, step)
        task.spawn(function()
            for index, action in self.buttons do
                local boundInfo = ContextActionService:GetBoundActionInfo(action)
                if boundInfo and boundInfo.inputTypes == nil then
                    table.remove(self.buttons, index)
                end
            end
        end)

        for index, info in self.bullets do
            task.spawn(function()
                info.part.CFrame = CFrame.new(info.part.Position + (info.direction * step * BULLET_SPEED))

                local distance = (info.part.Position - info.originPosition).Magnitude
                if distance >= MAX_BULLET_DISTANCE then
                    info.part:Destroy()
                    table.remove(self.bullets, index)
                end
            end)
        end
    end)
end

function WeaponController:KnitStart()
    WeaponService = Knit.GetService("WeaponService")
    NpcService = Knit.GetService("NpcService")
    AmmoService = Knit.GetService("AmmoService")
    AnimalService = Knit.GetService("AnimalService")

    local function sendBullets(uniqueKey, attackingUserId, equipped, originPosition, ...)
        -- warn("Equipped:  ", equipped)
        -- warn("Origin Position:  ", originPosition)
        -- warn("Direction Vector:  ", directionVector)

        if equipped == "SawedOffShotgun" or equipped == "HandRifle" or equipped == "Gat" then
            self._performRaycastForBullets(uniqueKey, attackingUserId, originPosition, ...)
        end
    end

    local function hasAttacked()
        if self.samuraiTask then
            task.cancel(self.samuraiTask)
        end

        self.samuraiTask = task.spawn(function()
            local bodyPart
            while not bodyPart and task.wait() do
                if not player.Character:FindFirstChild("Samurai") and not player.Character:FindFirstChild("MasticAxe") then
                    break
                end

                local sword = player.Character:FindFirstChild("Samurai") or player.Character:FindFirstChild("MasticAxe")
                
                bodyPart = self._performRaycastOnSword(player, sword)
                if bodyPart then

                    task.spawn(function()
                        local highlight = Instance.new("Highlight")
                        highlight.OutlineTransparency = 1
                        highlight.FillTransparency = 0.6
                        highlight.Parent = bodyPart
                        
                        local tickMark = TickMark:Clone()
                        
                        task.delay(0.35, function()
                            highlight:Destroy()
                            tickMark:Destroy()
                        end)

                        tickMark.Parent = playerGui

                        tickMark.Adornee = bodyPart:IsA("Model") and bodyPart:FindFirstChild("Torso") or bodyPart.Parent:FindFirstChild("Torso")
                    end)

                    local damage = player.Character:FindFirstChild("Samurai") and 100 or 50
                    local npcKey, npcType
                    if bodyPart:GetAttribute("ZombieKey") or bodyPart.Parent:GetAttribute("ZombieKey") then
                        npcKey = bodyPart:GetAttribute("ZombieKey") or bodyPart.Parent:GetAttribute("ZombieKey")
                        npcType = "Npc"
                    elseif bodyPart:GetAttribute("MonkeyKey") or bodyPart.Parent:GetAttribute("MonkeyKey") then
                        npcKey = bodyPart:GetAttribute("MonkeyKey") or bodyPart.Parent:GetAttribute("MonkeyKey")
                        npcType = "Animal"
                    elseif bodyPart:GetAttribute("IndianKey") or bodyPart.Parent:GetAttribute("IndianKey") then
                        npcKey = bodyPart:GetAttribute("IndianKey") or bodyPart.Parent:GetAttribute("IndianKey")
                        npcType = "Npc"
                    end

                    if damage < 100 and npcType == "Animal" then
                        damage = 24
                    elseif bodyPart.Name == "EvilGirl" or bodyPart.Parent.Name == "EvilGirl" then
                        damage = 38
                    end
                    
                    if npcType == "Npc" then
                        NpcService:DealDamage(npcKey, damage):andThen(function()
                            AudioController.Signals.PlaySoundFromClient:Fire("ZombieHit", bodyPart)
                        end)
                    elseif npcType == "Animal" then
                        AnimalService:DealDamage(npcKey, damage):andThen(function()
                            AudioController.Signals.PlaySoundFromClient:Fire("ZombieHit", bodyPart)
                        end)
                    end
                end
            end
        end)

        task.delay(0.8, function()
            if self.samuraiTask then
                task.cancel(self.samuraiTask)
                self.samuraiTask = nil
            end
        end)
    end

    WeaponService.SendBullets:Connect(sendBullets)
    WeaponService.HasAttacked:Connect(hasAttacked)

    AmmoService.UpdateAmmo:Connect(function(ammo)
        self.ammoPerKey = ammo
        self.updateHandle(self.gunEquipped, self.weaponEquipped, self.equippedName, self.ammoPerKey, self.tntEquipped)
    end)
end

return WeaponController