LibTimsUtilities = {
    Name = "LibTimsUtilities",
    SettingsName = "LibTimsUtilities_SavedVariables",
    Version = "0.1.0",
}
local lib = LibTimsUtilities

local function IsValidReport(report)
    if type(report) ~= "string" then return false end
    if report:match("^%d+ | %d+%.%d+%.%d+ | IN PROGRESS$") then return true end
    local passed, total = report:match("^%d+ | %d+%.%d+%.%d+ | (%d+)/(%d+) tests passed$")
    return passed ~= nil and tonumber(total) > 0 and tonumber(passed) <= tonumber(total)
end

local function InitializeDiagnostics()
    local diagnostics = LibTimsUtilities_Diagnostics
    if type(diagnostics) ~= "table" then
        if diagnostics ~= nil then
            d("LibTimsUtilities diagnostics are malformed; replacing the diagnostics value.")
        end
        diagnostics = {}
        LibTimsUtilities_Diagnostics = diagnostics
    end
    if type(diagnostics.releaseSuite) ~= "table" then
        if diagnostics.releaseSuite ~= nil then
            d("LibTimsUtilities diagnostics releaseSuite is malformed; replacing that field.")
        end
        diagnostics.releaseSuite = {}
    end
    local report = diagnostics.releaseSuite.testReports
    if report ~= nil and not IsValidReport(report) then
        d("LibTimsUtilities diagnostics releaseSuite.testReports is malformed; removing that field.")
        diagnostics.releaseSuite.testReports = nil
    end
    lib.Diagnostics = diagnostics
end

local function OnAddonLoaded(eventCode, name)
    if name ~= lib.Name then return end
    EVENT_MANAGER:UnregisterForEvent(lib.Name, eventCode)
    InitializeDiagnostics()
    ZO_CreateStringId("SI_BINDING_NAME_LIBTIMSUTILITIES_DEBUG", "LibTimsUtilities Debug Key")
end

EVENT_MANAGER:RegisterForEvent(lib.Name, EVENT_ADD_ON_LOADED, OnAddonLoaded)
