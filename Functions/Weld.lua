return function(p1, p2)
    local weld = Instance.new("WeldConstraint")
    weld.Part0 = p2
    weld.Part1 = p1
    weld.Parent = p1

    p1.Parent = p2
end