local lib = LibTimsUtilities

-- Markers at places in the world. What a marker means is up to the addon that asks for it.
-- Positions are in cm, as GetUnitRawWorldPosition gives them. All distances are in metres.
local WorldMarkers = {
    Looks = {
        Place = "place", -- a diamond that can have text
        Dot = "dot", -- without text, and cheap enough for hundreds of them
    },
}
lib.WorldMarkers = WorldMarkers

local UPDATE_NAME = "LibTimsUtilities_WorldMarkers"
local DISTANCE_CHECK_MS = 200
local FULL_SIZE_METRES = 12 -- further from the camera than this, a marker may grow
-- Which marker is on top: those with priority, then place markers before dots, then the nearer place marker.
local PRIORITY_LEVEL, PLACE_LEVEL = 20000, 10000

local sets = {}
local root, camera, fragment
local isActive = false
local isCheckDue = false
local isAnyVisible = false -- as of the last check of the distances
local lastCheck = 0
local checkedZoneId, checkedX, checkedY, checkedZ -- where the player was at the last check
local originX, originY, originZ
local interfaceScale
local view = { turn = 0 } -- where the camera is and looks, in the game's drawing units, which are metres. turn counts its changes of direction.

-- For the pins and the tests, not for addons
local internal = { sets = sets }
WorldMarkers.Internal = internal

-- 0% growth: like a real object. 100%: the same size on the screen from any distance.
function internal.GrowthAt(metres, percent)
    return 1 + math.max(0, metres / FULL_SIZE_METRES - 1) * percent / 100
end

function internal.AlphaAt(metres, startFadingAt, visibleUpTo)
    if startFadingAt >= visibleUpTo or metres <= startFadingAt then return 1 end
    return math.max(0, 1 - (metres - startFadingAt) / (visibleUpTo - startFadingAt))
end

-- All parts are 3D render spaces in one draw layer, as only then the draw level decides which one is on top.
local function CreatePart(parent, kind)
    local control = WINDOW_MANAGER:CreateControl(nil, parent, kind)
    control:Create3DRenderSpace()
    control:Set3DRenderSpaceUsesDepthBuffer(false) -- so that it shows through walls
    control:SetDrawLayer(DL_BACKGROUND)
    return control
end

-- Turns a part to the camera. All three directions, as the right and the up span the picture, and the forward alone wouldn't turn it.
local function TurnToCamera(control)
    control:Set3DRenderSpaceForward(view.forwardX, view.forwardY, view.forwardZ)
    control:Set3DRenderSpaceRight(view.rightX, view.rightY, view.rightZ)
    control:Set3DRenderSpaceUp(view.upX, view.upY, view.upZ)
end

-- How each look is drawn, and whether it can have text. Face() is called on every frame for each marker that is visible.
local drawings = {}

do
    local UNITS_PER_METRE = 100
    local DIAMOND_METRES = 0.28
    local FONT = "$(GAMEPAD_BOLD_FONT)|$(GP_42)|thick-outline"
    local TEXT_SCALE, DETAIL_SCALE = 0.765, 0.6 -- at a size of 100%
    local TEXT_BOTTOM = 0.28 -- metres above the middle of the diamond
    local HALF_TURN = math.sqrt(0.5)

    local place = { canHaveText = true }
    drawings[WorldMarkers.Looks.Place] = place

    local function CreateLabel(parent)
        local label = CreatePart(parent, CT_LABEL)
        label:SetFont(FONT)
        return label
    end

    function place.Create()
        local control = WINDOW_MANAGER:CreateControl(nil, root, CT_CONTROL)
        control:SetHidden(true)
        return { control = control, diamond = CreatePart(control, CT_TEXTURE), detail = CreateLabel(control), text = CreateLabel(control) }
    end

    -- A label hangs from its origin by its top left corner, and the interface scale makes it smaller or bigger.
    local function PlaceLine(marker, line, scale, bottom)
        TurnToCamera(line.label)
        line.label:SetScale(scale / UNITS_PER_METRE / interfaceScale)
        local left, top = -line.width * scale / 2, bottom + line.height * scale
        line.label:Set3DRenderSpaceOrigin(marker.drawX + view.rightX * left + view.upX * top, marker.drawY + view.rightY * left + view.upY * top,
            marker.drawZ + view.rightZ * left + view.upZ * top)
        return top
    end

    local function PlaceText(marker)
        local bottom = TEXT_BOTTOM * marker.growth
        if marker.detail then bottom = PlaceLine(marker, marker.detailLine, marker.detailScale * marker.growth, bottom) end
        if marker.text then PlaceLine(marker, marker.textLine, marker.textScale * marker.growth, bottom) end
    end

    -- The one place that shows or hides a part. A place marker shows only while it is in front of the camera, as its text has no right size, place and
    -- direction before Face() has seen it there. Each change calls this at once: a text is never shown out of date, and doesn't blink either.
    local function Refresh(marker)
        local controls = marker.controls
        local isTextShown = marker.isInFront and marker.isTextShown
        if isTextShown then PlaceText(marker) end
        controls.diamond:SetHidden(not marker.isInFront)
        controls.text:SetHidden(not (isTextShown and marker.text))
        controls.detail:SetHidden(not (isTextShown and marker.detail))
    end

    function place.SetPosition(marker)
        marker.controls.diamond:Set3DRenderSpaceOrigin(marker.drawX, marker.drawY, marker.drawZ)
        Refresh(marker)
    end

    function place.SetColor(marker)
        marker.controls.diamond:SetColor(marker.color[1], marker.color[2], marker.color[3], 1)
    end

    local function Measure(label, text)
        label:SetScale(1)
        label:SetText(text or "")
        return { label = label, width = label:GetTextWidth() / UNITS_PER_METRE, height = label:GetTextHeight() / UNITS_PER_METRE }
    end

    -- The lines from the bottom up, in metres at a scale of 1
    function place.SetText(marker)
        marker.detailLine, marker.textLine = Measure(marker.controls.detail, marker.detail), Measure(marker.controls.text, marker.text)
        Refresh(marker)
    end

    function place.SetTextSizes(marker, options)
        marker.textScale, marker.detailScale = TEXT_SCALE * options.textSize / 100, DETAIL_SCALE * options.detailSize / 100
        Refresh(marker)
    end

    -- The level also depends on the distance from the camera, so Face() sets it.
    function place.SetPriority(marker)
        marker.level = nil
    end

    function place.ShowText(marker, isNear)
        if isNear == marker.isTextShown then return end
        marker.isTextShown = isNear
        Refresh(marker)
    end

    -- A square, turned an eighth further
    local function TurnDiamond(control)
        control:Set3DRenderSpaceForward(view.forwardX, view.forwardY, view.forwardZ)
        control:Set3DRenderSpaceRight((view.rightX + view.upX) * HALF_TURN, (view.rightY + view.upY) * HALF_TURN, (view.rightZ + view.upZ) * HALF_TURN)
        control:Set3DRenderSpaceUp((view.upX - view.rightX) * HALF_TURN, (view.upY - view.rightY) * HALF_TURN, (view.upZ - view.rightZ) * HALF_TURN)
    end

    local function SetLevel(marker, metres)
        local level = (marker.hasPriority and PRIORITY_LEVEL or 0) + PLACE_LEVEL - math.min(PLACE_LEVEL - 1, zo_round(metres * 10))
        if marker.level == level then return end
        marker.level = level
        for _, part in ipairs({ marker.controls.diamond, marker.controls.detail, marker.controls.text }) do part:SetDrawLevel(level) end
    end

    -- Only what has changed, and for a marker behind the camera nothing but that it goes
    function place.Face(marker, options)
        local x, y, z = marker.drawX - view.x, marker.drawY - view.y, marker.drawZ - view.z
        local isInFront = x * view.forwardX + y * view.forwardY + z * view.forwardZ > 0
        local isDue = isInFront ~= marker.isInFront
        marker.isInFront = isInFront
        if isInFront then
            local metres = zo_sqrt(x * x + y * y + z * z)
            SetLevel(marker, metres)
            if marker.turn ~= view.turn then
                marker.turn, isDue = view.turn, true
                TurnDiamond(marker.controls.diamond)
            end
            local growth = internal.GrowthAt(metres, options.growth)
            if marker.growth ~= growth then
                marker.growth, isDue = growth, true
                marker.controls.diamond:Set3DLocalDimensions(DIAMOND_METRES * growth, DIAMOND_METRES * growth)
            end
        end
        if isDue then Refresh(marker) end
    end
end

do
    local DOT_METRES = 0.2
    local DOT_TEXTURE = "EsoUI/Art/Miscellaneous/Gamepad/pip_active.dds"

    local dot = { canHaveText = false }
    drawings[WorldMarkers.Looks.Dot] = dot

    function dot.Create()
        local control = CreatePart(root, CT_TEXTURE)
        control:SetHidden(true)
        control:SetTexture(DOT_TEXTURE)
        control:Set3DLocalDimensions(DOT_METRES, DOT_METRES)
        return { control = control }
    end

    function dot.SetPosition(marker)
        marker.controls.control:Set3DRenderSpaceOrigin(marker.drawX, marker.drawY, marker.drawZ)
    end

    function dot.SetColor(marker)
        marker.controls.control:SetColor(marker.color[1], marker.color[2], marker.color[3], 1)
    end

    function dot.SetPriority(marker)
        marker.controls.control:SetDrawLevel(marker.hasPriority and PRIORITY_LEVEL or 0)
    end

    function dot.SetText() end
    function dot.SetTextSizes() end
    function dot.ShowText() end

    function dot.Face(marker)
        if marker.turn == view.turn then return end
        marker.turn = view.turn
        TurnToCamera(marker.controls.control)
    end
end

-- The game can't destroy controls, so they are kept for the next marker with the same look.
local freeControls = {}
for look in pairs(drawings) do freeControls[look] = {} end

local function SetPosition(marker)
    marker.drawX, marker.drawY, marker.drawZ =
        WorldPositionToGuiRender3DPosition(zo_round(marker.x), zo_round(marker.y), zo_round(marker.z))
    marker.drawing.SetPosition(marker)
end

local function SetVisible(marker, isVisible)
    if marker.isVisible == isVisible then return end
    marker.isVisible = isVisible
    marker.controls.control:SetHidden(not isVisible)
end

-- The game can move the origin of its drawing units, for example in another zone.
local function FollowOrigin()
    local x, y, z = WorldPositionToGuiRender3DPosition(0, 0, 0)
    if x == originX and y == originY and z == originZ then return end
    originX, originY, originZ = x, y, z
    for set in pairs(sets) do
        for marker in pairs(set.markers) do SetPosition(marker) end
    end
end

-- Text in the world changes its size with the interface scale, which the player can change at any time.
local function FollowInterfaceScale()
    local scale = GetUIGlobalScale()
    if scale == interfaceScale then return end
    interfaceScale = scale
    for set in pairs(sets) do
        for marker in pairs(set.markers) do marker.drawing.SetText(marker) end
    end
end

-- Follows the origin first, so that all markers always stand in units from the same origin
local function PlaceMarker(marker)
    FollowOrigin()
    SetPosition(marker)
end

-- hasChanged: whether a marker or a set has changed since the last check. If not, a player who stands still needs no new one.
local function CheckDistances(hasChanged)
    FollowOrigin()
    FollowInterfaceScale()
    local zoneId, playerX, playerY, playerZ = GetUnitRawWorldPosition("player")
    if not hasChanged and zoneId == checkedZoneId and playerX == checkedX and playerY == checkedY and playerZ == checkedZ then return end
    checkedZoneId, checkedX, checkedY, checkedZ = zoneId, playerX, playerY, playerZ
    isAnyVisible = false
    for set in pairs(sets) do
        if set.isShown then
            local options = set.options
            for marker in pairs(set.markers) do
                local metres = zo_distance3D(playerX, playerY, playerZ, marker.x, marker.y, marker.z) / 100
                local isVisible = marker.zoneId == zoneId and metres <= options.visibleUpTo
                SetVisible(marker, isVisible)
                if isVisible then
                    isAnyVisible = true
                    marker.controls.control:SetAlpha(internal.AlphaAt(metres, options.startFadingAt, options.visibleUpTo))
                    marker.drawing.ShowText(marker, metres <= options.showTextWithin)
                end
            end
        end
    end
end

local function ReadCamera()
    Set3DRenderSpaceToCurrentCamera(camera:GetName())
    view.x, view.y, view.z = camera:Get3DRenderSpaceOrigin()
    view.forwardX, view.forwardY, view.forwardZ = camera:Get3DRenderSpaceForward()
    local rightX, rightY, rightZ = camera:Get3DRenderSpaceRight()
    local upX, upY, upZ = camera:Get3DRenderSpaceUp()
    if rightX ~= view.rightX or rightY ~= view.rightY or rightZ ~= view.rightZ or upX ~= view.upX or upY ~= view.upY or upZ ~= view.upZ then
        view.rightX, view.rightY, view.rightZ, view.upX, view.upY, view.upZ = rightX, rightY, rightZ, upX, upY, upZ
        view.turn = view.turn + 1
    end
end

local function HasMarkersToShow()
    for set in pairs(sets) do
        if set.isShown and next(set.markers) then return true end
    end
    return false
end

-- Markers show while the player plays, also in the housing editor, and not in menus, conversations or at a bank.
local function Scenes()
    return { HUD_SCENE, HUD_UI_SCENE, HOUSING_EDITOR_HUD_SCENE, HOUSING_EDITOR_HUD_UI_SCENE }
end

local function SwitchOff()
    isActive = false
    EVENT_MANAGER:UnregisterForUpdate(UPDATE_NAME)
    for _, scene in ipairs(Scenes()) do scene:RemoveFragment(fragment) end
end

function internal.Draw()
    local now = GetGameTimeMilliseconds()
    if isCheckDue or now - lastCheck >= DISTANCE_CHECK_MS then
        local hasChanged = isCheckDue
        isCheckDue, lastCheck = false, now
        CheckDistances(hasChanged)
    end
    if not isAnyVisible then return end
    ReadCamera()
    for set in pairs(sets) do
        if set.isShown then
            for marker in pairs(set.markers) do
                if marker.isVisible then marker.drawing.Face(marker, set.options) end
            end
        end
    end
end

function internal.OnFrame()
    -- Only here, so that an addon can replace its last markers without a blink
    if not HasMarkersToShow() then return SwitchOff() end
    if not root:IsHidden() then internal.Draw() end
end

local function CreateWindows()
    root = WINDOW_MANAGER:CreateTopLevelWindow("LibTimsUtilities_WorldMarkersRoot")
    root:SetHidden(true)
    root:SetDrawLayer(DL_BACKGROUND)
    camera = WINDOW_MANAGER:CreateTopLevelWindow("LibTimsUtilities_WorldMarkersCamera")
    camera:SetHidden(true)
    camera:Create3DRenderSpace()
    fragment = ZO_HUDFadeSceneFragment:New(root, DEFAULT_SCENE_TRANSITION_TIME, 0)
end

local function SwitchOnIfNeeded()
    isCheckDue = true
    if isActive or not HasMarkersToShow() then return end
    isActive = true
    for _, scene in ipairs(Scenes()) do scene:AddFragment(fragment) end
    EVENT_MANAGER:RegisterForUpdate(UPDATE_NAME, 0, internal.OnFrame)
end

function internal.IsActive() return isActive end

-- Stops with an error at the line in the addon that called the function.
local function Refuse(problem)
    if problem then error(problem, 3) end
end

local function IsNumberFrom(value, lowest, highest)
    return type(value) == "number" and value >= lowest and value <= (highest or math.huge)
end

local OPTIONS = {
    visibleUpTo = function(value) return IsNumberFrom(value, 0) end,
    startFadingAt = function(value) return IsNumberFrom(value, 0) end,
    showTextWithin = function(value) return IsNumberFrom(value, 0) end,
    growth = function(value) return IsNumberFrom(value, 0, 100) end,
    textSize = function(value) return IsNumberFrom(value, 1) end,
    detailSize = function(value) return IsNumberFrom(value, 1) end,
    showPins = function(value) return type(value) == "boolean" end,
    minMapShare = function(value) return IsNumberFrom(value, 0) end,
}

local function ProblemWithOptions(options)
    if type(options) ~= "table" then return "Expected a table with the options of a set of markers" end
    for name, value in pairs(options) do
        if not OPTIONS[name] then return "A set of markers has no option " .. tostring(name) end
        if not OPTIONS[name](value) then return "Wrong value for " .. name .. ": " .. tostring(value) end
    end
end

local function ProblemWithMissingOptions(options)
    for name in pairs(OPTIONS) do
        if options[name] == nil then return "A set of markers needs the option " .. name end
    end
end

local function ProblemWithPosition(x, y, z)
    for _, value in ipairs({ x or false, y or false, z or false }) do
        -- 0/0 isn't equal to itself, and isn't a place either.
        if type(value) ~= "number" or value ~= value or math.abs(value) == math.huge then return "A marker needs a position: x, y and z" end
    end
end

local function ProblemWithColor(color)
    if type(color) ~= "table" or not (IsNumberFrom(color[1], 0, 1) and IsNumberFrom(color[2], 0, 1) and IsNumberFrom(color[3], 0, 1)) then
        return "A marker needs a colour: red, green and blue, each from 0 to 1"
    end
end

local function ProblemWithText(drawing, text, detail)
    if not drawing.canHaveText and (text ~= nil or detail ~= nil) then return "A marker with this look can't have text" end
    for _, line in pairs({ text = text, detail = detail }) do
        if type(line) ~= "string" or line == "" then return "A line of text has to be a text that isn't empty, or nil" end
    end
end

local function ProblemWithPriority(hasPriority)
    if type(hasPriority) ~= "boolean" then return "Whether a marker has priority has to be true or false" end
end

-- While the game is still loading, it gives zone 0. A marker made then would never show.
local function ProblemWithZone()
    if GetUnitRawWorldPosition("player") == 0 then return "A marker can only be made once the player has arrived (EVENT_PLAYER_ACTIVATED)" end
end

local SPEC_FIELDS = { look = true, x = true, y = true, z = true, color = true, text = true, detail = true, hasPriority = true }

local function ProblemWithMarker(spec)
    if type(spec) ~= "table" then return "Expected a table that describes the marker" end
    for name in pairs(spec) do
        if not SPEC_FIELDS[name] then return "A marker has no field " .. tostring(name) end
    end
    if not drawings[spec.look] then return "A marker needs one of WorldMarkers.Looks" end
    return ProblemWithPosition(spec.x, spec.y, spec.z) or ProblemWithColor(spec.color) or ProblemWithText(drawings[spec.look], spec.text, spec.detail)
        or ProblemWithPriority(spec.hasPriority)
end

local function CreateMarker(set, spec)
    local marker = {
        set = set, look = spec.look, drawing = drawings[spec.look], x = spec.x, y = spec.y, z = spec.z, zoneId = (GetUnitRawWorldPosition("player")),
        color = { spec.color[1], spec.color[2], spec.color[3] }, text = spec.text, detail = spec.detail,
        hasPriority = spec.hasPriority, isVisible = false,
    }
    local free = freeControls[spec.look]
    marker.freeControls = free
    marker.controls = table.remove(free) or marker.drawing.Create()
    PlaceMarker(marker)
    marker.drawing.SetColor(marker)
    marker.drawing.SetText(marker)
    marker.drawing.SetTextSizes(marker, set.options)
    marker.drawing.SetPriority(marker)
    set.markers[marker] = true
    return marker
end

local function RemoveMarker(marker)
    SetVisible(marker, false)
    isCheckDue = true
    marker.set.markers[marker] = nil
    marker.isRemoved = true
    table.insert(marker.freeControls, marker.controls)
end

local function ProblemWithRemoved(thing, name)
    if thing.isRemoved then return "This " .. name .. " has been removed" end
end

-- What an addon gets for a marker
local function CreateMarkerHandle(marker)
    local pins = internal.Pins
    local handle = {}

    function handle.Move(x, y, z)
        Refuse(ProblemWithRemoved(marker, "marker") or ProblemWithPosition(x, y, z))
        marker.x, marker.y, marker.z = x, y, z
        PlaceMarker(marker)
        isCheckDue = true
        pins.Update(marker)
    end

    function handle.SetColor(color)
        Refuse(ProblemWithRemoved(marker, "marker") or ProblemWithColor(color))
        marker.color = { color[1], color[2], color[3] }
        marker.drawing.SetColor(marker)
        pins.Update(marker)
    end

    -- Either line may be nil.
    function handle.SetText(text, detail)
        Refuse(ProblemWithRemoved(marker, "marker") or ProblemWithText(marker.drawing, text, detail))
        marker.text, marker.detail = text, detail
        marker.drawing.SetText(marker)
        isCheckDue = true
    end

    -- A marker with priority is drawn in front of those without it, whichever set they are in and whatever their look.
    function handle.SetPriority(hasPriority)
        Refuse(ProblemWithRemoved(marker, "marker") or ProblemWithPriority(hasPriority))
        marker.hasPriority = hasPriority
        marker.drawing.SetPriority(marker)
    end

    function handle.Remove()
        Refuse(ProblemWithRemoved(marker, "marker"))
        RemoveMarker(marker)
        pins.Update(marker)
    end

    return handle
end

-- Creates a set of markers, which is shown from the start. All options are needed:
--   visibleUpTo           further from the player than this, a marker isn't drawn
--   startFadingAt         from here a marker gets fainter, until it is gone at visibleUpTo; nothing fades if this isn't the smaller one
--   showTextWithin        text shows when the player is this close
--   growth                0 to 100: how much a marker grows with its distance from the camera, from 12 m on; dots don't grow
--   textSize, detailSize  the sizes of the first and the second line, in percent
--   showPins              whether the markers are also pins on the map, for which LibMapPins is needed
--   minMapShare           pins show only on maps where 10 m takes up at least this share of the map; 0 for all maps
function WorldMarkers.CreateSet(options)
    Refuse(ProblemWithOptions(options) or ProblemWithMissingOptions(options))
    local pins = internal.Pins
    local set = { options = ZO_ShallowTableCopy(options), markers = {}, isShown = true }
    sets[set] = true
    local handle = {}

    -- spec: look (one of WorldMarkers.Looks), x, y, z, color ({ red, green, blue }, each 0 to 1), hasPriority, and maybe text
    -- and a smaller line of detail under it, but not for a dot. The marker belongs to the zone that the player is in now, so the player has to be in one.
    function handle.AddMarker(spec)
        Refuse(ProblemWithRemoved(set, "set of markers") or ProblemWithMarker(spec) or ProblemWithZone())
        if not root then CreateWindows() end
        local marker = CreateMarker(set, spec)
        SwitchOnIfNeeded()
        pins.Update(marker)
        return CreateMarkerHandle(marker)
    end

    -- Only the options that change
    function handle.ChangeOptions(changes)
        Refuse(ProblemWithRemoved(set, "set of markers") or ProblemWithOptions(changes))
        local hadPins, oldShare = set.options.showPins, set.options.minMapShare
        for name, value in pairs(changes) do set.options[name] = value end
        for marker in pairs(set.markers) do marker.drawing.SetTextSizes(marker, set.options) end
        isCheckDue = true
        local hasPins = set.options.showPins
        if hasPins ~= hadPins or hasPins and set.options.minMapShare ~= oldShare then pins.RefreshAll() end
    end

    function handle.Show()
        Refuse(ProblemWithRemoved(set, "set of markers"))
        set.isShown = true
        SwitchOnIfNeeded()
        if set.options.showPins then pins.RefreshAll() end
    end

    -- Keeps the markers, so that Show brings them back
    function handle.Hide()
        Refuse(ProblemWithRemoved(set, "set of markers"))
        set.isShown = false
        for marker in pairs(set.markers) do SetVisible(marker, false) end
        isCheckDue = true
        if set.options.showPins then pins.RefreshAll() end
    end

    function handle.Remove()
        Refuse(ProblemWithRemoved(set, "set of markers"))
        for marker in pairs(set.markers) do RemoveMarker(marker) end
        set.isRemoved = true
        sets[set] = nil
        if set.options.showPins then pins.RefreshAll() end
    end

    return handle
end
