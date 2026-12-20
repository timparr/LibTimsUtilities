local lib = LibTimsUtilities
local first, second, duplicateDebugFirst, duplicateQuietFirst, duplicateDebug, duplicateQuiet, registrations
local debugFirst, debugSecond
local running = false
local generation = 0
local completionCallback

local tests = {
    {
        id = "messaging",
        name = "Messaging",
        watchTag = "[LTU-MSG]",
        instructions = "Check chat and HUD are readable and do not overlap.",
        expectedChat = {
            "|cFFFFFFLTU Test A: |r1 - Normal chat [LTU-MSG]",
            "|cFFEB3BLTU Test A: |r3 - Warning chat [LTU-MSG]",
            "|cFF5252LTU Test A: |r6 - Error chat [LTU-MSG]",
            "|c4FC3F7LTU Test A (DEBUG):|r 8 - Debug chat [LTU-MSG]",
            "|cFFFFFF11 - Normal chat: |rDuplicate [LTU-MSG]",
            "|cFF980013 - Orange duplicate: |r[DUPLICATE BLOCKED] Duplicate [LTU-MSG]",
            "|cFFFFFF16 - Normal chat: |rDuplicate [LTU-MSG]",
            "|c888888[18 - Grey duplicate Dupe Suppressed]:|r Duplicate [LTU-MSG]",
        },
        expectedHud = {
            { text = "|cFFFFFF2 - Small white [LTU-MSG]|r", category = CSA_CATEGORY_SMALL_TEXT },
            { text = "|cFFEB3B4 - Small yellow [LTU-MSG]|r", category = CSA_CATEGORY_SMALL_TEXT },
            { text = "|cFFFFFF5 - Small white [LTU-MSG]|r", category = CSA_CATEGORY_SMALL_TEXT },
            { text = "|cFF52527 - Small red [LTU-MSG]|r", category = CSA_CATEGORY_SMALL_TEXT },
            { text = "|cff0000(DEBUG)|cFFFFFF9 - Small white, red DEBUG [LTU-MSG]|r", category = CSA_CATEGORY_SMALL_TEXT },
            { text = "|cFFFFFF10 - Medium white [LTU-MSG]|r", category = CSA_CATEGORY_MAJOR_TEXT },
            { text = "|cFFFFFF12 - Small white [LTU-MSG]|r", category = CSA_CATEGORY_SMALL_TEXT },
            { text = "|cFF9800[DUP] 14 - Small orange [LTU-MSG]|r", category = CSA_CATEGORY_SMALL_TEXT },
            { text = "|cFFFFFF15 - Large white [LTU-MSG]|r", category = CSA_CATEGORY_LARGE_TEXT },
            { text = "|cFFFFFF17 - Small white [LTU-MSG]|r", category = CSA_CATEGORY_SMALL_TEXT },
        },
        stopOnFailure = false,
        steps = {
            { 0, function()
                lib.UserMessage(first, "1 - Normal chat [LTU-MSG]", "2 - Small white [LTU-MSG]")
                lib.UserWarning(first, "3 - Warning chat [LTU-MSG]", "4 - Small yellow [LTU-MSG]")
            end },
            { 1500, function() lib.ShowAlertSmall("|cFFFFFF5 - Small white [LTU-MSG]|r") end },
            { 3000, function() lib.ShowAlertSmall("|cFFFFFFWait...|r") end },
            { 4501, function()
                lib.UserError(first, "6 - Error chat [LTU-MSG]", "7 - Small red [LTU-MSG]")
                lib.DebugMessage(first, "8 - Debug chat [LTU-MSG]", "9 - Small white, red DEBUG [LTU-MSG]")
                lib.DebugMessage(second, "19 - SHOULD NOT APPEAR: other debug chat [LTU-MSG]",
                    "20 - SHOULD NOT APPEAR: other debug HUD [LTU-MSG]")
                debugFirst = false
                lib.DebugMessage(first, "21 - SHOULD NOT APPEAR: disabled debug chat [LTU-MSG]",
                    "22 - SHOULD NOT APPEAR: disabled debug HUD [LTU-MSG]")
            end },
            { 6001, function() lib.ShowAlertMedium("|cFFFFFF10 - Medium white [LTU-MSG]|r") end },
            { 7501, function() lib.ShowAlertSmall("|cFFFFFFWait...|r") end },
            { 9002, function()
                lib.UserMessage(duplicateDebugFirst, "Duplicate [LTU-MSG]", "12 - Small white [LTU-MSG]")
                lib.UserMessage(duplicateDebug, "Duplicate [LTU-MSG]", "14 - Small orange [LTU-MSG]")
            end },
            { 10502, function() lib.ShowAlertLarge("|cFFFFFF15 - Large white [LTU-MSG]|r") end },
            { 12002, function() lib.ShowAlertSmall("|cFFFFFFWait...|r") end },
            { 13503, function()
                lib.UserMessage(duplicateQuietFirst, "Duplicate [LTU-MSG]", "17 - Small white [LTU-MSG]")
                lib.UserMessage(duplicateQuiet, "Duplicate [LTU-MSG]", "23 - SHOULD NOT APPEAR: duplicate HUD [LTU-MSG]")
            end },
        },
        markerAt = 15003,
    },
}

function lib.GetObservedTestDefinitions()
    local definitions = {}
    for index, test in ipairs(tests) do
        local expectedChat, expectedHud = {}, {}
        for position, text in ipairs(test.expectedChat) do expectedChat[position] = text end
        for position, alert in ipairs(test.expectedHud) do
            expectedHud[position] = { text = alert.text, category = alert.category }
        end
        expectedHud[#expectedHud + 1] = {
            text = "|c00FF00TEST OVER|r", category = CSA_CATEGORY_SMALL_TEXT,
        }
        definitions[index] = {
            id = test.id,
            name = test.name,
            instructions = test.instructions,
            stopOnFailure = test.stopOnFailure,
            watchTag = test.watchTag,
            expectedChat = expectedChat,
            expectedHud = expectedHud,
        }
    end
    definitions[#definitions + 1] = {
        id = "picker",
        name = "Picker",
        instructions = "Are you happy with the picker? Note issues on a fail.",
        stopOnFailure = false,
        manual = true,
    }
    return definitions
end

function lib.RunObservedTest(id, onComplete)
    assert(type(onComplete) == "function", "Observed test requires a completion callback")
    assert(not running, "An observed test is already running")
    local selected
    for _, test in ipairs(tests) do
        if test.id == id then selected = test; break end
    end
    assert(selected ~= nil, "Unknown observed test: " .. tostring(id))
    if not first then
        first = lib.RegisterAddon("LTU Test A", function() return debugFirst end)
        second = lib.RegisterAddon("LTU Test B", function() return debugSecond end)
        duplicateDebugFirst = lib.RegisterAddon("11 - Normal chat", function() return false end)
        duplicateDebug = lib.RegisterAddon("13 - Orange duplicate", function() return true end)
        duplicateQuietFirst = lib.RegisterAddon("16 - Normal chat", function() return false end)
        duplicateQuiet = lib.RegisterAddon("18 - Grey duplicate", function() return false end)
        registrations = { first, second, duplicateDebugFirst, duplicateDebug, duplicateQuietFirst, duplicateQuiet }
    end
    local function RateLimitHits()
        local total = 0
        for _, token in ipairs(registrations) do total = total + lib.GetRateLimitHitCount(token) end
        return total
    end
    local rateLimitHits = RateLimitHits()
    debugFirst, debugSecond = true, false
    generation = generation + 1
    local current = generation
    running = true
    completionCallback = onComplete
    local function Schedule(delay, operation, complete)
        zo_callLater(function()
            if not running or generation ~= current then return end
            local ok, failure = pcall(operation)
            if not ok then
                running = false
                completionCallback = nil
                generation = generation + 1
                onComplete(false, tostring(failure))
            elseif complete then
                running = false
                completionCallback = nil
                local currentHits = RateLimitHits()
                onComplete(true, nil, { rateLimitHit = currentHits > rateLimitHits })
            end
        end, delay)
    end
    local function Start()
        local function ScheduleStep(position, previousTime)
            local step = selected.steps[position]
            if not step then
                Schedule(selected.markerAt - previousTime,
                    function() lib.ShowAlertSmall("|c00FF00TEST OVER|r") end, true)
                return
            end
            Schedule(step[1] - previousTime, function()
                step[2]()
                ScheduleStep(position + 1, step[1])
            end, false)
        end
        ScheduleStep(1, 0)
    end
    local ok, failure = pcall(Start)
    if not ok then
        running = false
        completionCallback = nil
        generation = generation + 1
        error(failure, 0)
    end
end

function lib.CancelObservedTest()
    local callback = completionCallback
    generation = generation + 1
    running = false
    completionCallback = nil
    if callback then callback(false, "Observed test cancelled") end
end
