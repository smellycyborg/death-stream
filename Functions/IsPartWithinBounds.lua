-- return function(fixedPart, movingPart)
-- 	local fixedPosition = fixedPart.Position
-- 	local fixedSize = fixedPart.Size
-- 	local movingPosition = movingPart.Position
-- 	local movingSize = movingPart.Size

-- 	local fixedLeft = fixedPosition.X - fixedSize.X / 2
-- 	local fixedRight = fixedPosition.X + fixedSize.X / 2
-- 	local fixedTop = fixedPosition.Y - fixedSize.Y / 2
-- 	local fixedBottom = fixedPosition.Y + fixedSize.Y / 2
-- 	local fixedFront = fixedPosition.Z - fixedSize.Z / 2
-- 	local fixedBack = fixedPosition.Z + fixedSize.Z / 2

-- 	local movingLeft = movingPosition.X - movingSize.X / 2
-- 	local movingRight = movingPosition.X + movingSize.X / 2
-- 	local movingTop = movingPosition.Y - movingSize.Y / 2
-- 	local movingBottom = movingPosition.Y + movingSize.Y / 2
-- 	local movingFront = movingPosition.Z - movingSize.Z / 2
-- 	local movingBack = movingPosition.Z + movingSize.Z / 2

-- 	if movingLeft < fixedRight and movingRight > fixedLeft and
-- 		movingTop < fixedBottom and movingBottom > fixedTop and
-- 		movingFront < fixedBack and movingBack > fixedFront then
-- 		return true
-- 	else
-- 		return false
-- 	end
-- end

return function(fixedPart, movingPart)
	local cframe, _size
	local isModel = false
	if type(fixedPart) ~= "table" and fixedPart:IsA("Model") then
		isModel = true
		cframe, _size = fixedPart:GetBoundingBox()
	end

	local fixedPosition = isModel and cframe.Position or fixedPart.Position
	local fixedSize = isModel and fixedPart:GetExtentsSize() or fixedPart.Size
	local movingPosition = movingPart.Position
	local movingSize = movingPart.Size

	-- Calculate the X and Z bounds of the fixed part
	local fixedLeft = fixedPosition.X - fixedSize.X / 2
	local fixedRight = fixedPosition.X + fixedSize.X / 2
	local fixedFront = fixedPosition.Z - fixedSize.Z / 2
	local fixedBack = fixedPosition.Z + fixedSize.Z / 2

	-- Calculate the X and Z bounds of the moving part
	local movingLeft = movingPosition.X - movingSize.X / 2
	local movingRight = movingPosition.X + movingSize.X / 2
	local movingFront = movingPosition.Z - movingSize.Z / 2
	local movingBack = movingPosition.Z + movingSize.Z / 2

	-- Check if the moving part is aligned with the fixed part on X and Z axes
	if movingLeft < fixedRight and movingRight > fixedLeft and
	   movingFront < fixedBack and movingBack > fixedFront then
		return true
	else
		return false
	end
end