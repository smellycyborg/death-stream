if true then
	return
end

local players = game:GetService("Players")
local runservice = game:GetService("RunService")
local ContextActionService = game:GetService("ContextActionService")
local UserInputService = game:GetService("UserInputService")

local MAX_LENGTH = 900000
local ENABLED_OFFSET = CFrame.new(1.7, 0, 0)
local DISABLED_OFFSET = CFrame.new(-1.7, 0, 0)

local camera = workspace.CurrentCamera
local player = players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local isMobile = UserInputService.TouchEnabled
local active = false

local states = {
	OFF = "rbxasset://textures/ui/mouseLock_off@2x.png",
	ON = "rbxasset://textures/ui/mouseLock_on@2x.png",
}

local colors = {
	OFF = Color3.fromRGB(255, 255, 255),
	ON = Color3.fromRGB(47, 172, 255),
}

if isMobile then
	local TouchGui = playerGui:WaitForChild("TouchGui")
	local TouchControlFrame = TouchGui:WaitForChild("TouchControlFrame")
	local JumpButton = TouchControlFrame:WaitForChild("JumpButton")

	local absSizeX, absSizeY = JumpButton.AbsoluteSize.X, JumpButton.AbsoluteSize.Y
	local absPositionX, absPositionY = JumpButton.AbsolutePosition.X, JumpButton.AbsolutePosition.Y

	local shiftLockGUi = Instance.new("ScreenGui", playerGui)
	shiftLockGUi.Name = "ShiftLockGui"
	shiftLockGUi.ResetOnSpawn = false
	
	lockBack = Instance.new("ImageLabel")
	lockBack.Name = "ShiftLockImage"
	lockBack.BackgroundTransparency = 1
	lockBack.AnchorPoint = Vector2.new(0.5, 1)
	lockBack.Image = states["OFF"]
	lockBack.ImageColor3 = colors["OFF"]
	lockBack.ImageTransparency = 0.35
	lockBack.ImageRectOffset = Vector2.new(1, 1)
	lockBack.ImageRectSize = Vector2.new(144, 144)
	lockBack.Size = UDim2.new(0, absSizeX * 0.8, 0, absSizeY * 0.8) -- make it slightly smaller
	lockBack.Position = UDim2.new(1, -60, 1, -225) -- position it above
	lockBack.Parent = shiftLockGUi
	
	local lockButton = Instance.new("ImageButton")
	lockButton.Name = "ShiftLockButton"
	lockButton.BackgroundTransparency = 1
	lockButton.Size = UDim2.fromScale(1, 1)
	lockButton.Parent = lockBack
	lockButton.Activated:Connect(function()
		if not active then
			active = runservice.RenderStepped:Connect(function()
				EnableShiftlock()
			end)
		else
			DisableShiftlock()
		end
	end)
else
	return
end

local function UpdateImage(state)
	lockBack.Image = states[state]
	lockBack.ImageColor3 = colors[state]
end

local function UpdateAutoRotate(bool)
    local character = player.Character or player.CharacterAdded:Wait()
    local humanoid = character:WaitForChild("Humanoid", 5)
    if not humanoid then
        return
    end

	humanoid.AutoRotate = bool
end

local function GetUpdatedCameraCFrame()
    local character = player.Character or player.CharacterAdded:Wait()
    local rootPart = character:WaitForChild("HumanoidRootPart", 5)
    if not rootPart then
        return
    end

	return CFrame.new(
		rootPart.Position,
		Vector3.new(camera.CFrame.LookVector.X * MAX_LENGTH,
		rootPart.Position.Y,
		camera.CFrame.LookVector.Z * MAX_LENGTH)
	)
end

local function ShiftLock()
	if not active then
		active = runservice.RenderStepped:Connect(function()
			EnableShiftlock()
		end)
	else
		DisableShiftlock()
	end
end

function EnableShiftlock()
    local character = player.Character or player.CharacterAdded:Wait()
    local rootPart = character:WaitForChild("HumanoidRootPart", 5)
    if not rootPart then
        return
    end

	UpdateAutoRotate(false)
	UpdateImage("ON")
	
	rootPart.CFrame = GetUpdatedCameraCFrame()
	camera.CFrame = camera.CFrame * ENABLED_OFFSET
end

function DisableShiftlock()
	UpdateAutoRotate(true)
	UpdateImage("OFF")
	
	camera.CFrame = camera.CFrame * DISABLED_OFFSET
	pcall(function()
		active:Disconnect()
		active = nil
	end)
end

UpdateImage("OFF")
active = false

-- bindings
ContextActionService:BindAction("ShiftLock", ShiftLock, false, "On")
ContextActionService:SetPosition("ShiftLock", UDim2.new(0.8, 0, 0.8, 0))