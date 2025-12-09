--[[

    example usage:

    local center = Vector3.new(0, 0, 0)
    local innerRadius = 3
    local outerRadius = 15
    local numberOfParts = 50

    createRandomPartsInRing(center, innerRadius, outerRadius, numberOfParts)

]]

local materials = {
    Enum.Material.Ground,
    Enum.Material.Grass,
}

local colors = {
    [tostring(Enum.Material.Ground)] = Color3.fromRGB(95, 78, 52),
    [tostring(Enum.Material.Grass)] = Color3.fromRGB(130, 194, 105),
}

return function(centerPos, innerRadius, outerRadius, numParts)
    local parts = {}
	for i = 1, numParts do
		local angle = math.random() * 2 * math.pi
		local distance = math.sqrt(math.random()) * (outerRadius^2 - innerRadius^2) + innerRadius^2
		distance = math.sqrt(distance)

		local x = centerPos.X + math.cos(angle) * distance
		local z = centerPos.Z + math.sin(angle) * distance
		local y = centerPos.Y

		local sizeX = math.random(1, 5)
		local sizeY = math.random(1, 5)
		local sizeZ = math.random(1, 5)

        local randomMaterial = materials[math.random(1, #materials)]
        local randomColor = colors[tostring(randomMaterial)]

		local part = Instance.new("Part")
		part.Size = Vector3.new(sizeX, sizeY, sizeZ)
		part.Position = Vector3.new(x, y, z)
		part.Anchored = true
        part.Material = randomMaterial
        part.Color = randomColor
		part.Orientation = Vector3.new(
			math.random(0, 360),
			math.random(0, 360),
			math.random(0, 360)
		)

		table.insert(parts, part)
	end
    return parts
end