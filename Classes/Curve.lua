--[[
	pass in the t value (mustbe between between 0 and 1)
	pass in your points
]]

local curve = {}
curve.__index = curve

local function lerp(a, b, t)
	return a + (b - a) * t
end

local function quad(p0, p1, p2, t)
	local l1 = lerp(p0, p1, t)
	local l2 = lerp(p1, p2, t)

	return lerp(l1, l2, t)
end

function curve.new(t, ...)
	
	local instance = {}
	
	instance.t = t
	instance.points = {...}
	
	return setmetatable(instance, curve)
	
end

function curve:cubic()
	if #self.points < 4 then
		error("You need to add more points to set a cubic curve.")
    end

	local q1 = quad(self.points[1], self.points[2], self.points[3], self.t)
	local q2 = quad(self.points[2], self.points[3], self.points[4], self.t)
	
	return lerp(q1, q2, self.t)
end

function curve:quad()
	return quad(self.points[1], self.points[2], self.points[3], self.t)
end

function curve:linear()
	return lerp(self.points[1], self.points[2], self.t)
end

return curve