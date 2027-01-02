local lib = LibTimsUtilities
local WorldMarkers = lib.WorldMarkers
local sets = WorldMarkers.Internal.sets

-- The markers of WorldMarkers.lua as pins on the map. Without LibMapPins there are none.
local pins = {}
WorldMarkers.Internal.Pins = pins

local PIN_TYPE = "LibTimsUtilities_WorldMarkerPin"
local PIN_LEVEL, PIN_SIZE, PIN_TEXTURE = 60, 24, "EsoUI/Art/Miscellaneous/Gamepad/pip_active.dds"
local isEnabled = false

function WorldMarkers.ArePinsPossible()
    return LibMapPins ~= nil
end

local function IsWanted()
    for set in pairs(sets) do
        if set.isShown and set.options.showPins and next(set.markers) then return true end
    end
    return false
end

local function AddPin(marker, zoneId)
    if marker.zoneId ~= zoneId then return end
    local x, y, z = zo_round(marker.x), zo_round(marker.y), zo_round(marker.z)
    local mapX, mapY = GetNormalizedWorldPosition(zoneId, x, y, z)
    if mapX < 0 or mapX > 1 or mapY < 0 or mapY > 1 then return end
    -- How much of the map 10 m takes up. It is 0 when the game can't place the marker on this map.
    local otherX, otherY = GetNormalizedWorldPosition(zoneId, x + 1000, y, z)
    local share = zo_sqrt((otherX - mapX) ^ 2 + (otherY - mapY) ^ 2)
    if share == 0 or share < marker.set.options.minMapShare then return end
    LibMapPins:CreatePin(PIN_TYPE, marker, mapX, mapY)
end

-- The map calls this each time it changes.
local function AddAllPins()
    local zoneId = GetUnitRawWorldPosition("player")
    for set in pairs(sets) do
        if set.isShown and set.options.showPins then
            for marker in pairs(set.markers) do AddPin(marker, zoneId) end
        end
    end
end

local function MarkerOf(pin)
    local _, marker = pin:GetPinTypeAndTag()
    return marker
end

local function ShowPinText(pin)
    local marker = MarkerOf(pin)
    for _, line in ipairs({ marker.text or marker.detail, marker.text and marker.detail }) do
        if IsInGamepadPreferredMode() then
            local base = ZO_MapLocationTooltip_Gamepad.tooltip
            ZO_MapLocationTooltip_Gamepad:LayoutIconStringLine(base, nil, line, base:GetStyle("mapLocationTooltipContentName"))
        else
            SetTooltipText(InformationTooltip, line)
        end
    end
end

-- LibMapPins adds all pins at once when it learns a new type.
local function CreatePinType()
    LibMapPins:AddPinType(PIN_TYPE, AddAllPins, nil, {
        level = PIN_LEVEL, size = PIN_SIZE, texture = PIN_TEXTURE,
        tint = function(pin)
            local color = MarkerOf(pin).color
            return ZO_ColorDef:New(color[1], color[2], color[3], 1)
        end,
    }, {
        tooltip = ZO_MAP_TOOLTIP_MODE.INFORMATION,
        hasTooltip = function(pin)
            local marker = MarkerOf(pin)
            return marker.text ~= nil or marker.detail ~= nil
        end,
        creator = ShowPinText,
    })
end

function pins.RefreshAll()
    if not LibMapPins then return end
    local wasEnabled = isEnabled
    isEnabled = IsWanted()
    if not wasEnabled and not isEnabled then return end
    local pinTypeId = _G[PIN_TYPE]
    if not pinTypeId then return CreatePinType() end
    -- The game's own function, as LibMapPins doesn't switch a type on or off while the map of Tamriel is open
    ZO_WorldMap_GetPinManager():SetCustomPinEnabled(pinTypeId, isEnabled)
    LibMapPins:RefreshPins(PIN_TYPE)
end

-- After a change to one marker, or after it was added or removed
function pins.Update(marker)
    if not LibMapPins or not marker.set.options.showPins then return end
    if isEnabled ~= IsWanted() then return pins.RefreshAll() end
    if not isEnabled then return end
    -- First remove it: the map remembers only one pin for each marker, and a second one would stay until a reload.
    LibMapPins:RemoveCustomPin(PIN_TYPE, marker)
    if marker.set.isShown and not marker.isRemoved then AddPin(marker, (GetUnitRawWorldPosition("player"))) end
end
