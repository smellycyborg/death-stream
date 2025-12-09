--[[
	PlatformChecker is a local script used to get the players platform
	and sending it to playerData in the Sdk.init module
]]
    
local RunService = game:GetService('RunService')
local GuiService = game:GetService('GuiService')
local UIS = game:GetService('UserInputService')

local function findPlatform()
	local platform
	
	if RunService:IsStudio() then
		platform = 'studio'
	else
		local player = game.Players.LocalPlayer
		local character = player.Character or player.CharacterAdded:Wait()

		local isConsole = (GuiService:IsTenFootInterface())
		if isConsole then
			platform = 'console'
		else
			local isMobile = UIS.TouchEnabled
			if isMobile then
				platform = 'mobile'
			else
				platform = 'computer'
			end
		end
	end

	return platform
end

local function findScreenSize()
	local data = {}

	local DeviceSize = workspace.CurrentCamera.ViewportSize
	
	data.width = DeviceSize.X
	data.height = DeviceSize.Y

	return data
end

local function getAllPlatformData()
	local data = {}

	local screenSizeData = findScreenSize()

	data.platform = findPlatform()
	
	data.screenSize = {}
	data.screenSize.width = screenSizeData.width
	data.screenSize.height = screenSizeData.height

	data.isTenFootInterface = GuiService:IsTenFootInterface()
	data.touchEnabled = UIS.TouchEnabled
	data.keyboardEnabled = UIS.KeyboardEnabled
	data.accelerometerEnabled = UIS.AccelerometerEnabled
	data.gyroscopeEnabled = UIS.GyroscopeEnabled
	data.gamepadEnabled = UIS.GamepadEnabled

	-- print("PlatformData:  sent.")

    return data
end

return getAllPlatformData()