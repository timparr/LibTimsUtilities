local lib = LibTimsUtilities

-- Compares two values, and tables by their contents. Tables that contain themselves aren't supported.
-- The game's ZO_DeepAcyclicTableCompare raises an error when the same inner table appears twice, and needs a limit.
function lib.ValuesEqual(left, right)
    if type(left) ~= type(right) then return false end
    if type(left) ~= "table" then return left == right end
    for key, value in pairs(left) do
        if not lib.ValuesEqual(value, right[key]) then return false end
    end
    for key in pairs(right) do
        if left[key] == nil then return false end
    end
    return true
end
