local RunService = game:GetService("RunService")

local testParts = {}

local function createPart(pos, color)
	local part = Instance.new("Part")
	part.Position = pos
	part.Anchored = true
	part.Size = Vector3.new(1, 1, 1)
	part.Color = color == "GREEN" and Color3.fromRGB(126, 255, 122) or Color3.fromRGB(185, 81, 81)
	part.Parent = workspace

	table.insert(testParts, part)
end

return function(modelPos, targetPos)
	local offsetX = math.random(15, 30) * (math.random(0, 1) == 0 and -1 or 1)
	local offsetZ = math.random(5, 15) * (math.random(0, 1) == 0 and -1 or 1)

	local startPos = Vector3.new(modelPos.X + offsetX, modelPos.Y, modelPos.Z + offsetZ)
	local direction = (targetPos - startPos).Unit
	local endPos = startPos + (direction * 50)

	if RunService:IsStudio() then
		for _, part in testParts do
			part:Destroy()
		end
		table.clear(testParts)

		createPart(Vector3.new(startPos.X, 10, startPos.Z), "GREEN")
		createPart(Vector3.new(endPos.X, 10, endPos.Z), "RED")
	end

	return startPos, endPos
end