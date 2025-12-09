local function getRotationFromDirection(dir)
	return math.atan2(-dir.X, -dir.Z)
end

return function(landX, landZ, buildingSizeX, buildingSizeZ, i, numBuildings, buffer, direction)
	local forward = direction
	local right = forward:Cross(Vector3.new(0, 1, 0)).Unit

	local spacingForward = (buildingSizeZ + buffer)
	local spacingSide = (buildingSizeX + buffer)

	local mainPos = Vector3.new(landX, 0, landZ)

	if i == 1 then
		return landX, landZ, getRotationFromDirection(forward)
	end

	local buildingsPerSide = math.ceil((numBuildings - 1) / 2)
	local indexOnSide = (i - 2) % buildingsPerSide
	local sideIndex = ((i - 2) < buildingsPerSide) and "left" or "right"

	local sideOffset = right * ((sideIndex == "left") and -1 or 1) * spacingSide
	local forwardOffset = forward * (indexOnSide + 1) * spacingForward

	local finalPos = mainPos + sideOffset + forwardOffset

	local facingDirection = forward -- this is the fix
	local rotationY = getRotationFromDirection(facingDirection)

	return finalPos.X, finalPos.Z, rotationY
end
