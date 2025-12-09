local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local Packages = ReplicatedStorage:WaitForChild("Packages")
local Guis = ReplicatedStorage:WaitForChild("Guis")

local Knit = require(Packages:WaitForChild("knit"))
local Signal = require(Packages:WaitForChild("signal"))

local BLUR_TWEEN_TIME = 0.3
local NO_LIGHT_COLOR = Color3.fromRGB(69, 87, 112)
local LIGHT_COLOR = Color3.fromRGB(135, 126, 29)

local WeatherController = Knit.CreateController({
    Name = "WeatherController",
    Signals = {
        UpdateScreenName = Signal.new(),
        SetScreenName = Signal.new(),
    },

    lightingNumber = 0,
})

function WeatherController:KnitInit()
    for _, light in workspace:GetDescendants() do
        if light:IsA("PointLight") then
            light.Enabled = false
        elseif light.Name == "LightMesh" then
            light.Color = NO_LIGHT_COLOR
        end
    end

    RunService.Stepped:Connect(function(timeGoneBy, step)
        self.lightingNumber += (step * 0.05)
        
        Lighting.ClockTime = self.lightingNumber
    end)
end

function WeatherController:KnitStart()
    WeatherService = Knit.GetService("WeatherService")

    WeatherService.UpdateLightingTime:Connect(function(lightingNumber)
        self.lightingNumber = lightingNumber
    end)
    WeatherService.UpdateTimeOfDay:Connect(function(timeOfDay)
        for _, light in workspace:GetDescendants() do
            if light:IsA("PointLight") then
                light.Enabled = timeOfDay == "Night"
            elseif light.Name == "LightMesh" then
                light.Color = timeOfDay == "Night" and LIGHT_COLOR or NO_LIGHT_COLOR
            end
        end
    end)
end

return WeatherController