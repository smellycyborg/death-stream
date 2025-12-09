return function(startPos, currentPos, endPos)
    local before = currentPos - startPos
    local after = endPos - currentPos

    if before.Magnitude == 0 then 
        before = after 
    end
    if after.Magnitude == 0 then 
        after = before 
    end

    local derivative = (before + after).Unit
    
    return currentPos + derivative
end