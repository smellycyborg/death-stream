local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")

local Packages = ReplicatedStorage.Packages

local Knit = require(Packages.knit)

local SEASON_TIME = 5000000000

local WeatherService = Knit.CreateService({
	Name = "WeatherService",
	Client = {
		UpdateWeather = Knit.CreateSignal(),
		UpdateSeason = Knit.CreateSignal(),
		UpdateLightingTime = Knit.CreateSignal(),
		UpdateTimeOfDay = Knit.CreateSignal(),
	},

	timeToChangeSeason = 0,
	seasonNumber = 1,
	lightingNumber = 14,

	timeOfDay = "Day",

})

function WeatherService:KnitInit()

	local function playerAdded(player)
		self.Client.UpdateLightingTime:Fire(player, self.lightingNumber)
		self.Client.UpdateTimeOfDay:Fire(player, self.timeOfDay)
	end

	Players.PlayerAdded:Connect(playerAdded)

	RunService.Heartbeat:Connect(function(step)
		self.timeToChangeSeason+=step

		if self.timeToChangeSeason >= SEASON_TIME then
			self.timeToChangeSeason = 0

			self.seasonNumber+=1
			if self.seasonNumber >= 5 then
				self.seasonNumber = 1
			end
			self.Client.UpdateSeason:FireAll(self.seasonNumber)
		end

		self.lightingNumber += (step * 0.05)

		if self.lightingNumber >= 24 then
			self.lightingNumber = 0.1

			self.Client.UpdateLightingTime:FireAll(self.lightingNumber)
		end

		if self.lightingNumber < 6 or self.lightingNumber >= 18 then
			if self.timeOfDay == "Day" then
				self.timeOfDay = "Night"
				self.Client.UpdateTimeOfDay:FireAll(self.timeOfDay)
			end
		else
			if self.timeOfDay == "Night" then
				self.timeOfDay = "Day"
				self.Client.UpdateTimeOfDay:FireAll(self.timeOfDay)
			end
		end
	end)
end

function WeatherService:KnitStart()
	
end

function WeatherService:IsNightTime()
	if self.timeOfDay == "Night" then
		return true
	elseif self.timeOfDay == "Day" then
		return false
	end
end

function WeatherService:UpdateWeatherForAllPlayers(weatherType)
	self.Client.UpdateWeather:FireAllClients(weatherType)
end

function WeatherService:BuyWeather(player, weatherType)

end

return WeatherService