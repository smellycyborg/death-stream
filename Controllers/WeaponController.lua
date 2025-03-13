local ContextActionService = game:GetService("ContextActionService")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Packages = ReplicatedStorage:WaitForChild("Packages")

local Knit = require(Packages:WaitForChild("knit"))

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

local MAX_BULLET_DISTANCE = 100
local BULLET_SPEED = 200

local WeaponController = Knit.CreateController({
    Name = "WeaponController",

    equipped = false,
    buttonProcessing = false,

    bullets = {},
    buttons = {},
})

function WeaponController:KnitInit()
    local playerGui = player:WaitForChild("PlayerGui")
    local Backpack = player:WaitForChild("Backpack")

    local NpcParts = workspace:WaitForChild("NpcParts")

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
            if result.Instance.Parent:GetAttribute("Zombie") then
                return result.Instance.Parent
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

            if child.Name == "SawedOffShotgun" or child.Name == "HandRifle" then
                self.equipped = true

                ContextActionService:BindAction(
                    "SawedOff",
                    sawedOff,
                    true,
                    Enum.KeyCode.ButtonR2,
                    Enum.UserInputType.MouseButton1
                )
                self._createMobileButton("SawedOff", "Attack")
            elseif child.Name == "Samurai" then
                ContextActionService:BindAction(
                    "Samurai",
                    samurai,
                    true,
                    Enum.KeyCode.ButtonR2,
                    Enum.UserInputType.MouseButton1
                )
                self._createMobileButton("Samurai", "Attack")
            elseif child.Name == "MasticAxe" then
                ContextActionService:BindAction(
                    "Axe",
                    axe,
                    true,
                    Enum.KeyCode.ButtonR2,
                    Enum.UserInputType.MouseButton1
                )
                self._createMobileButton("Axe", "Attack")
            end
        end)
        character.ChildRemoved:Connect(function(child)
            if child.Name == "SawedOffShotgun" or child.Name == "HandRifle" then
                self.equipped = false

                ContextActionService:UnbindAction("SawedOff")
            elseif child.Name == "Samurai" then
                ContextActionService:UnbindAction("Samurai")
            elseif child.Name == "MasticAxe" then
                ContextActionService:UnbindAction("Axe")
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

    if player.Character then
        task.spawn(characterAdded, player.Character)
    end
    player.CharacterAdded:Connect(characterAdded)
    player.CharacterRemoving:Connect(characterRemoved)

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

                    local function _createHitPart(position, color, size)
                        if not workspace:FindFirstChild("TestParts") then
                            local folder = Instance.new("Folder", workspace)
                            folder.Name = "Testparts"
                        end
                    
                        local part = Instance.new("Part")
                        part.Name = "HitPart"
                        part.Position = position
                        part.Size = size
                        part.Shape = Enum.PartType.Ball
                        part.Color = color
                        part.CanCollide = false
                        part.Anchored = true
                        part.Parent = workspace.Testparts
                    end

                    createBullet(originPosition, direction)
    
                    -- _createHitPart(result.Position, Color3.new(0.949019, 0.219607, 1), Vector3.new(1, 1, 1))
    
                    if result.Instance.Parent and result.Instance.Parent:GetAttribute("Zombie") and not result.Instance.Parent:GetAttribute("PickUp") then
                        return result.Instance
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
            if bodyPart then
                local zombieKey = bodyPart.Parent and bodyPart.Parent:GetAttribute("ZombieKey")

                WeaponService:RegisterBulletForInvolved(uniqueKey, attackingUserId, bodyPart, zombieKey):andThen(function(hasRegistered)
                    if hasRegistered then
                        print("Successfuly registered bullet on server.")
                    end
                end)
            end
        end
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

    local function sendBullets(uniqueKey, attackingUserId, equipped, originPosition, ...)
        -- warn("Equipped:  ", equipped)
        -- warn("Origin Position:  ", originPosition)
        -- warn("Direction Vector:  ", directionVector)

        if equipped == "SawedOffShotgun" or equipped == "HandRifle" then
            self._performRaycastForBullets(uniqueKey, attackingUserId, originPosition, ...)
        end
    end

    local function hasAttacked()
        if self.samuraiTask then
            task.cancel(self.samuraiTask)
        end

        self.samuraiTask = task.spawn(function()
            local zombieHit
            while not zombieHit and task.wait() do
                if not player.Character:FindFirstChild("Samurai") and not player.Character:FindFirstChild("MasticAxe") then
                    break
                end

                local sword = player.Character:FindFirstChild("Samurai") or player.Character:FindFirstChild("MasticAxe")
                
                zombieHit = self._performRaycastOnSword(player, sword)
                if zombieHit then

                    local damage = player.Character:FindFirstChild("Samurai") and 100 or 23
                    NpcService:DealDamage(zombieHit:GetAttribute("ZombieKey"), damage):andThen(function()
                    
                    end)
                end
            end
        end)

        task.delay(1, function()
            if self.samuraiTask then
                task.cancel(self.samuraiTask)
                self.samuraiTask = nil
            end
        end)
    end

    WeaponService.SendBullets:Connect(sendBullets)
    WeaponService.HasAttacked:Connect(hasAttacked)
end

return WeaponController