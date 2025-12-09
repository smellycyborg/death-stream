local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")

local projectile = {}

function projectile.new(gravity, wind, despawnTime, maxBounces, decay, threshold, visualize)
	local instance = {}

	instance.gravity = gravity
	instance.wind = wind
	instance.despawnTime = despawnTime
	instance.maxBounces = maxBounces
	instance.decay = decay
	instance.threshold = threshold
	instance.visualize = visualize

	instance.connection = nil
	instance.parts = {}

	instance.params = RaycastParams.new()

	function instance:cast(start, destination, force)

		local gravityConverted = 196.2 / 9.8
		local velocity = (destination - start).Unit * force
		local acceleration = Vector3.new(self.wind.X, self.wind.Y - self.gravity * 9.8, self.wind.Z) * gravityConverted

		local t = 0
		local totalTime = 0
		local totalBounces = 0
		local currentVelocity = velocity
		local currentPosition = start
		local rayResult = nil
		local found = false

		local function stepped(serverStep, clientStep)
			local step = RunService:IsServer() and serverStep or clientStep

			if found then
				return
			end

			t += step
			totalTime += step

			currentVelocity = velocity + acceleration * t

			local projectilePosition = Vector3.new(
				start.X + velocity.X * t + 0.5 * acceleration.X * t * t,
				start.Y + velocity.Y * t + 0.5 * acceleration.Y * t * t,
				start.Z + velocity.Z * t + 0.5 * acceleration.Z * t * t
			)

			rayResult = workspace:Raycast(currentPosition, projectilePosition - currentPosition, self.params)

			currentPosition = projectilePosition

			if RunService:IsClient() then
				local part = Instance.new("Part")
				part.Size = Vector3.new(0.5, 0.5, 0.5)
				part.Position = projectilePosition
				part.Anchored = true
				part.Color = Color3.fromRGB(220, 93, 95)
				part.CanCollide = false
				part.Material = Enum.Material.Neon
				part.Transparency = 0.2
				part.Shape = "Ball"
				part.Parent = workspace

				local key = HttpService:GenerateGUID()
				self.parts[key] = part

				task.delay(0.5, function()
					part:Destroy()
					self.parts[key] = nil
				end)
			end

			if rayResult then
				if RunService:IsClient() then
					t = 0
					totalBounces += 1

					if totalBounces < self.maxBounces then
						velocity = self.decay * (currentVelocity - 2 * currentVelocity:Dot(rayResult.Normal) * rayResult.Normal)

						-- if velocity.Magnitude > self.threshold then
						-- 	found = true

						-- 	warn("Velocity magnitude was higher than threshold.")
						-- end

						start = rayResult.Position
						currentPosition = rayResult.Position
					else
						found = true

						warn("Bounces are max.")
					end
				end
			end

			if totalTime > self.despawnTime then
				-- found = true

				warn("TotalTime was higher than despawn time.")
			end
		end

		self.connection = RunService:IsServer() and RunService.Heartbeat:Connect(stepped) or RunService.Stepped:Connect(stepped)

		while not found do
			task.wait()
		end

		self.connection:Disconnect()
		
		if rayResult then
			if RunService:IsClient() then
				local part = Instance.new("Part")
				part.Size = Vector3.new(3, 3, 3)
				part.Position = rayResult.Position
				part.Anchored = true
				part.Color = Color3.fromRGB(220, 93, 95)
				part.CanCollide = false
				part.Material = Enum.Material.Neon
				part.Transparency = 0.2
				part.Shape = "Ball"
				part.Parent = workspace

				local key = HttpService:GenerateGUID()
				self.parts[key] = part

				task.delay(0.5, function()
					part:Destroy()
					self.parts[key] = nil
				end)
			end
		end
	end

	function instance:cancel()
		if self.connection then
			self.connection:Disconnect()
		end

		for _, part in self.parts do
			part:Destroy()
		end
		self.parts = {}
	end
	
	return instance
end

return projectile