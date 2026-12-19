local lib = LibTimsUtilities

local function TestMessaging()
    local clock = 10000
    local first = lib.RegisterAddon("LibTimsUtilities test one", function() return false end)
    local second = lib.RegisterAddon("LibTimsUtilities test two", function() return true end)
    lib.BeginMessageCapture(function() return clock end)
    local ok, failure = pcall(function()
        lib.UserMessage(first, "synthetic", "synthetic")
        clock = clock + 1
        lib.UserMessage(second, "synthetic", "synthetic")
    end)
    local messages = lib.EndMessageCapture()
    if not ok then error(failure, 0) end
    return #messages == 2 and messages[1].chat == "synthetic"
        and messages[2].suppressed == true
end

local function TestFormatting()
    return lib.FormatTime(61) == "1m 1s" and lib.FormatBigNumber(1000000) == "1.00m"
        and lib.Clamp(12, 5, 10) == 5
end

local function TestPerformance()
    local started = GetGameTimeMilliseconds()
    for index = 1, 1000 do
        if type(lib.FormatTime(index)) ~= "string" then return false end
    end
    return GetGameTimeMilliseconds() - started <= 100
end

local tests = {
    { name = "shared messaging", run = TestMessaging },
    { name = "formatting and geometry", run = TestFormatting },
    { name = "formatting performance", run = TestPerformance },
}

function lib.RunReleaseUnitTests()
    local releaseSuite = lib.Diagnostics.releaseSuite
    releaseSuite.testReports = GetTimeStamp() .. " | " .. lib.Version .. " | IN PROGRESS"
    local passed = 0
    for _, test in ipairs(tests) do
        local ok, result = pcall(test.run)
        if ok and result == true then
            passed = passed + 1
        else
            d("LibTimsUtilities release test failed: " .. test.name .. " (" .. tostring(result) .. ")")
        end
    end
    releaseSuite.testReports = GetTimeStamp() .. " | " .. lib.Version .. " | "
        .. passed .. "/" .. #tests .. " tests passed"
    d("LibTimsUtilities release suite: " .. passed .. "/" .. #tests .. " tests passed")
end
