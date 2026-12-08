-- BEGIN GENERATED PLATFORM
local PelicanUI = (function()
-- Canonical UI runtime. tools/build.py embeds this in standalone release chunks.
-- Only interface preferences are persisted; gameplay/spending state is never saved here.
local UI = {Version = 'PELICAN_UI_V1'}
local function finite(n) return type(n) == 'number' and n == n and math.abs(n) < math.huge end
local function clamp(n, low, high) return math.max(low, math.min(high, n)) end
local function name(value) return value == nil and 'Unknown' or tostring(value):match('([^%.]+)$') end
function UI.Validate(options)
    if options == nil then return {} end
    assert(type(options) == 'table', 'UI options must be a table')
    assert(options.Platform == nil or options.Platform == 'Auto' or options.Platform == 'Desktop' or options.Platform == 'Mobile', 'UI.Platform must be Auto, Desktop or Mobile')
    assert(options.Scale == nil or finite(options.Scale) and options.Scale >= .75 and options.Scale <= 1.5, 'UI.Scale must be 0.75 to 1.5')
    assert(options.Persist == nil or type(options.Persist) == 'boolean', 'UI.Persist must be boolean')
    return options
end
function UI.Detect(input, override)
    local device, preferred = 'Unknown', 'Unknown'
    pcall(function() device = name(input:GetPlatform()) end)
    pcall(function() preferred = name(input.PreferredInput) end)
    local desktop = device == 'Windows' or device == 'OSX' or device == 'Linux'
    if not desktop and device ~= 'IOS' and device ~= 'Android' then
        desktop = preferred == 'KeyboardAndMouse' or preferred ~= 'Touch' and (input.KeyboardEnabled or input.MouseEnabled) == true
    end
    local mode = desktop and 'Desktop' or 'Mobile'
    if override and override ~= 'Auto' then mode = override end
    return {Mode = mode, Device = device, Input = preferred, Touch = input.TouchEnabled == true}
end
-- Pure geometry used by the runtime and controlled tests. Never exceed safe bounds.
function UI.Geometry(view, mode, preference, scale)
    preference, scale = preference or {}, scale or 1
    local width, height = math.max(1, view.X), math.max(1, view.Y)
    local margin = math.min(12, width / 20, height / 20)
    scale = math.min(scale, math.max(.1, (width - margin * 2) / 260), math.max(.1, (height - margin * 2) / 100))
    local w = clamp(preference.Width or (mode == 'Desktop' and 420 or 320), 260, 720)
    local h = clamp(preference.Height or (mode == 'Desktop' and 500 or 380), 100, 800)
    w = math.min(w, (width - margin * 2) / scale)
    h = math.min(h, (height - margin * 2) / scale)
    local x = clamp(preference.X or (mode == 'Desktop' and width - w * scale - margin or margin), margin, math.max(margin, width - w * scale - margin))
    local y = clamp(preference.Y or margin, margin, math.max(margin, height - h * scale - margin))
    return {Width = w, Height = h, X = x, Y = y, Scale = scale, Margin = margin, Columns = mode == 'Desktop' and w >= 360 and 2 or 1, Row = mode == 'Desktop' and 36 or 44}
end
function UI.Mount(gui, spec)
    spec = spec or {}
    local options = UI.Validate(spec.Context and spec.Context.UI or spec.Options)
    local input = game:GetService('UserInputService')
    local codec = game:GetService('HttpService')
    local environment = _G
    if type(getgenv) == 'function' then local ok, value = pcall(getgenv); if ok and type(value) == 'table' then environment = value end end
    local stateKey, path = '__PELICAN_UI_PREFERENCES_V1', 'pelican_ui_v1.json'
    local store = environment[stateKey]
    if type(store) ~= 'table' then store = {Schema = 1, Windows = {}}; environment[stateKey] = store end
    if type(store.Windows) ~= 'table' then store.Windows = {} end
    local storage = options.Persist == false and 'DISABLED' or 'MEMORY_ONLY'
    local read, write = environment.readfile or readfile, environment.writefile or writefile
    if options.Persist ~= false and not store.Loaded then
        store.Loaded = true
        if type(read) == 'function' then
            local ok, data = pcall(read, path)
            if ok and type(data) == 'string' and #data <= 65536 then
                local decoded, value = pcall(function() return codec:JSONDecode(data) end)
                if decoded and type(value) == 'table' and value.Schema == 1 and type(value.Windows) == 'table' then store.Windows = value.Windows
                else storage = 'INVALID_CONFIG_IGNORED' end
            end
        end
    end
    local id = spec.Id or gui.Name
    local windowsKey = '__PELICAN_UI_WINDOWS_V1'
    if type(environment[windowsKey]) ~= 'table' then environment[windowsKey] = {} end
    local windows = environment[windowsKey]
    local windowIndex = 0
    for _ in pairs(windows) do windowIndex = windowIndex + 1 end
    local connections, widgets, known = {}, {}, {}
    local stopped, refreshing, dragging, resizing = false, false, nil, nil
    local c = {Platform = UI.Detect(input, options.Platform)}
    local function focus()
        local order = gui.DisplayOrder
        for _, other in pairs(windows) do order = math.max(order, other.DisplayOrder) end
        gui.DisplayOrder = math.min(2000000000, order + 1)
    end
    local preference, geometry
    local function connect(signal, fn)
        local connection = signal:Connect(function(...) if not stopped then fn(...) end end)
        connections[#connections + 1] = connection
        return connection
    end
    local function make(class, parent, properties)
        local object = Instance.new(class)
        for key, value in pairs(properties or {}) do object[key] = value end
        object.Parent = parent
        return object
    end
    local window = make('Frame', gui, {Name = 'PelicanWindow', BorderSizePixel = 0, BackgroundColor3 = Color3.fromRGB(20, 25, 33)})
    local scaleObject = make('UIScale', window)
    local header = make('TextButton', window, {Name = 'WindowTitle', Position = UDim2.fromOffset(8, 4), Size = UDim2.new(1, -16, 0, 32), BackgroundTransparency = 1, TextColor3 = Color3.fromRGB(236, 241, 247), Font = Enum.Font.GothamMedium, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left, Text = spec.Title or id, AutoButtonColor = false})
    local body = make('ScrollingFrame', window, {Name = 'Content', Position = UDim2.fromOffset(8, 42), Size = UDim2.new(1, -16, 1, -66), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 6, ScrollingDirection = Enum.ScrollingDirection.Y, CanvasSize = UDim2.fromOffset(0, 0)})
    local hint = make('TextLabel', window, {Name = 'InputHint', Position = UDim2.new(0, 8, 1, -22), Size = UDim2.new(1, -32, 0, 18), BackgroundTransparency = 1, TextColor3 = Color3.fromRGB(159, 174, 195), Font = Enum.Font.Gotham, TextSize = 11})
    local grip = make('TextButton', window, {Name = 'Resize', Text = '+', Position = UDim2.new(1, -24, 1, -24), Size = UDim2.fromOffset(24, 24), BackgroundTransparency = 1, TextColor3 = Color3.fromRGB(159, 174, 195), TextSize = 16})
    local function loadPreference()
        local key = id .. '/' .. c.Platform.Mode
        local saved = options.Persist ~= false and store.Windows[key]
        preference = {}
        if type(saved) == 'table' then
            for _, field in ipairs({'X', 'Y', 'Width', 'Height'}) do if finite(saved[field]) then preference[field] = saved[field] end end
            preference.Collapsed = saved.Collapsed == true
        end
        if preference.Y == nil then preference.Y = 12 + windowIndex % 6 * (c.Platform.Mode == 'Desktop' and 32 or 16) end
    end
    loadPreference()
    local function persist()
        if options.Persist == false then return end
        store.Windows[id .. '/' .. c.Platform.Mode] = preference
        if type(write) == 'function' and type(read) == 'function' then
            local ok = pcall(function()
                local encoded = codec:JSONEncode({Schema = 1, Windows = store.Windows})
                assert(#encoded <= 65536, 'UI config too large')
                write(path, encoded)
                assert(read(path) == encoded, 'UI config readback failed')
            end)
            storage = ok and 'SAVED' or 'WRITE_FAILED_MEMORY_RETAINED'
        end
    end
    local function collect(object)
        if known[object] or object == window or not object:IsA('GuiObject') then return end
        if spec.Filter and not spec.Filter(object) then return end
        if object.Name == 'RunGuide' or object.Name == 'PickedControl' or object.Name:match('^MonsterIndicator') then return end
        known[object] = true
        local slot = make('Frame', body, {Name = 'Widget' .. (#widgets + 1), BackgroundTransparency = 1, BorderSizePixel = 0})
        local item = {Object = object, Slot = slot, Size = object.Size, Grid = spec.Grids and spec.Grids[object]}
        widgets[#widgets + 1] = item
        object.Parent = slot
        object.AnchorPoint = Vector2.new(0, 0)
        object.Position = UDim2.fromOffset(0, 0)
        if not object:IsA('TextButton') and not object:IsA('TextLabel') and not object:IsA('TextBox') and not item.Grid then item.Scale = make('UIScale', object) end
        if object:IsA('GuiButton') then
            object.AutoButtonColor, object.Selectable = true, true
            connect(object.MouseEnter, function() if c.Platform.Mode == 'Desktop' then object.BackgroundTransparency = .05 end end)
            local transparency = object.BackgroundTransparency
            connect(object.MouseLeave, function() object.BackgroundTransparency = transparency end)
            connect(object.InputBegan, focus)
        end
        connect(object:GetPropertyChangedSignal('Visible'), function() c.Refresh() end)
    end
    function c.Refresh()
        if stopped or refreshing then return end
        refreshing = true
        local ok, problem = pcall(function()
            local view = gui.AbsoluteSize
            local inset = Vector2.new(0, 0)
            if gui.IgnoreGuiInset then
                pcall(function()
                    local top, bottom = game:GetService('GuiService'):GetGuiInset()
                    inset = top; view = Vector2.new(view.X - top.X - bottom.X, view.Y - top.Y - bottom.Y)
                end)
            end
            if view.X <= 0 or view.Y <= 0 then local camera = workspace.CurrentCamera; view = camera and camera.ViewportSize or Vector2.new(800, 600) end
            geometry = UI.Geometry(view, c.Platform.Mode, preference, options.Scale or 1)
            scaleObject.Scale = geometry.Scale
            window.Size = UDim2.fromOffset(geometry.Width, preference.Collapsed and 42 or geometry.Height)
            window.Position = UDim2.fromOffset(geometry.X + inset.X, geometry.Y + inset.Y)
            body.Visible, hint.Visible = not preference.Collapsed, not preference.Collapsed
            grip.Visible = c.Platform.Mode == 'Desktop' and not preference.Collapsed
            header.Text = (preference.Collapsed and '+ ' or '- ') .. (spec.Title or id) .. '  |  ' .. c.Platform.Mode
            hint.Text = c.Platform.Mode == 'Desktop' and (spec.Hint or 'Insert: hide/show  |  Drag title  |  Resize +') or 'Tap title to fold  |  Drag title to move'
            local width, gap, y, column, rowHeight = geometry.Width - 24, 8, 0, 0, 0
            for _, item in ipairs(widgets) do
                local object, slot = item.Object, item.Slot
                slot.Visible = object.Visible
                if object.Visible then
                    local leaf = object:IsA('TextButton') or object:IsA('TextBox')
                    local columns = leaf and geometry.Columns or 1
                    if columns == 1 and column > 0 then y = y + rowHeight + gap; column, rowHeight = 0, 0 end
                    local w = (width - (columns - 1) * gap) / columns
                    local h = geometry.Row
                    object.Position = UDim2.fromOffset(0, 0)
                    object.AnchorPoint = Vector2.new(0, 0)
                    if item.Grid then
                        local children, cy, cx, rh = item.Grid, 4, 0, 0
                        for _, child in ipairs(children) do
                            if child.Visible then
                                local full = child:IsA('TextLabel') or child:IsA('TextBox') and child.MultiLine or child:IsA('Frame') or child:IsA('ScrollingFrame')
                                if full and cx > 0 then cy = cy + rh + gap; cx, rh = 0, 0 end
                                local cw = full and w - 8 or (w - 16) / 2
                                local ch = full and math.max(geometry.Row, child.Size.Y.Offset) or geometry.Row
                                child.Position, child.AnchorPoint = UDim2.fromOffset(4 + cx * (cw + gap), cy), Vector2.new(0, 0)
                                child.Size = UDim2.fromOffset(cw, ch)
                                if child:IsA('TextLabel') or child:IsA('TextButton') or child:IsA('TextBox') then child.TextSize = math.max(13, child.TextSize) end
                                rh = math.max(rh, ch); cx = cx + 1
                                if full or cx >= 2 then cy = cy + rh + gap; cx, rh = 0, 0 end
                            end
                        end
                        h = cy + (cx > 0 and rh + gap or 0)
                        object.Size = UDim2.fromOffset(w, h)
                    elseif item.Scale then
                        local baseW, baseH = math.max(1, item.Size.X.Offset), math.max(1, item.Size.Y.Offset)
                        local factor = math.min(w / baseW, c.Platform.Mode == 'Desktop' and 1.4 or 1.2)
                        item.Scale.Scale = factor; object.Size = UDim2.fromOffset(baseW, baseH); h = baseH * factor
                    else
                        h = math.max(h, math.min(220, item.Size.Y.Offset))
                        object.Size = UDim2.fromOffset(w, h)
                        object.TextSize = c.Platform.Mode == 'Desktop' and 14 or 13
                        object.TextWrapped = true
                    end
                    slot.Position, slot.Size = UDim2.fromOffset(column * (w + gap), y), UDim2.fromOffset(w, h)
                    rowHeight = math.max(rowHeight, h); column = column + 1
                    if column >= columns then y = y + rowHeight + gap; column, rowHeight = 0, 0 end
                end
            end
            if column > 0 then y = y + rowHeight + gap end
            body.CanvasSize = UDim2.fromOffset(0, y)
            if preference.Height == nil then geometry.Height = math.min(geometry.Height, math.max(100, y + 70)) end
            local displayHeight = preference.Collapsed and 42 or geometry.Height
            geometry.Y = clamp(preference.Y or geometry.Y, geometry.Margin, math.max(geometry.Margin, view.Y - displayHeight * geometry.Scale - geometry.Margin))
            window.Size = UDim2.fromOffset(geometry.Width, preference.Collapsed and 42 or geometry.Height)
            window.Position = UDim2.fromOffset(geometry.X + inset.X, geometry.Y + inset.Y)
        end)
        refreshing = false
        if not ok then c.Error = tostring(problem); if spec.Context and spec.Context.ReportRuntimeError then spec.Context.ReportRuntimeError(c.Error) else error(problem, 0) end end
    end
    function c.Stop()
        stopped = true; dragging, resizing = nil, nil
        windows[c] = nil
        local pending = {}
        for _, connection in ipairs(connections) do local ok = pcall(function() connection:Disconnect() end); if not ok then pending[#pending + 1] = connection end end
        connections = pending
        return #connections == 0
    end
    function c.Report() return UI.Version .. '|MODE=' .. c.Platform.Mode .. '|DEVICE=' .. c.Platform.Device .. '|INPUT=' .. c.Platform.Input .. '|STORAGE=' .. storage .. '|ERROR=' .. tostring(c.Error or 'NONE') end
    c.Window, c.Body = window, body
    -- Scoped UI roots only: projected world overlays retain their original coordinates.
    if spec.Widgets then for _, object in ipairs(spec.Widgets) do collect(object) end
    else for _, object in ipairs(gui:GetChildren()) do collect(object) end end
    if spec.Dynamic ~= false then connect(gui.ChildAdded, function(object) collect(object); c.Refresh() end) end
    connect(gui:GetPropertyChangedSignal('AbsoluteSize'), c.Refresh)
    connect(gui.Destroying, c.Stop)
    local function detect()
        local previous = c.Platform.Mode
        c.Platform = UI.Detect(input, options.Platform)
        if previous ~= c.Platform.Mode then dragging, resizing = nil, nil; loadPreference() end
        c.Refresh()
    end
    pcall(function() connect(input:GetPropertyChangedSignal('PreferredInput'), detect) end)
    for _, property in ipairs({'TouchEnabled', 'KeyboardEnabled', 'MouseEnabled'}) do pcall(function() connect(input:GetPropertyChangedSignal(property), detect) end) end
    local function point(event) return Vector2.new(event.Position.X, event.Position.Y) end
    local suppressClick = false
    connect(header.InputBegan, function(event)
        if event.UserInputType == Enum.UserInputType.MouseButton1 or event.UserInputType == Enum.UserInputType.Touch then
            if dragging or resizing then return end
            focus()
            suppressClick = false
            dragging = {Input = event, Start = point(event), X = geometry.X, Y = geometry.Y, Moved = false}
        end
    end)
    connect(grip.InputBegan, function(event)
        if event.UserInputType == Enum.UserInputType.MouseButton1 then focus(); resizing = {Start = point(event), Width = geometry.Width, Height = geometry.Height} end
    end)
    connect(input.InputChanged, function(event)
        if dragging and (event == dragging.Input or dragging.Input.UserInputType == Enum.UserInputType.MouseButton1 and event.UserInputType == Enum.UserInputType.MouseMovement) then
            local delta = point(event) - dragging.Start
            if delta.Magnitude >= 4 then dragging.Moved = true end
            preference.X, preference.Y = dragging.X + delta.X, dragging.Y + delta.Y; c.Refresh()
        elseif resizing and event.UserInputType == Enum.UserInputType.MouseMovement then
            local delta = point(event) - resizing.Start
            preference.Width, preference.Height = resizing.Width + delta.X / geometry.Scale, resizing.Height + delta.Y / geometry.Scale; c.Refresh()
        end
    end)
    connect(input.InputEnded, function(event)
        if dragging and (event == dragging.Input or dragging.Input.UserInputType == Enum.UserInputType.MouseButton1 and event.UserInputType == Enum.UserInputType.MouseButton1) or resizing and event.UserInputType == Enum.UserInputType.MouseButton1 then
            suppressClick = dragging and dragging.Moved or false
            if dragging or resizing then persist() end
            dragging, resizing = nil, nil
        end
    end)
    connect(input.WindowFocusReleased, function() dragging, resizing = nil, nil end)
    connect(header.Activated, function()
        if suppressClick or dragging and dragging.Moved then suppressClick = false; return end
        preference.Collapsed = not preference.Collapsed; persist(); c.Refresh()
    end)
    local hiddenByKey = false
    connect(input.InputBegan, function(event, processed)
        if input:GetFocusedTextBox() then return end
        if event.KeyCode == Enum.KeyCode.Insert then
            if not gui.Enabled and not hiddenByKey then return end
            hiddenByKey = not hiddenByKey
            dragging, resizing = nil, nil
            gui.Enabled = not hiddenByKey
            return
        end
        if not gui.Enabled or processed then return end
        if event.KeyCode == Enum.KeyCode.RightShift then
            preference.Collapsed = not preference.Collapsed; persist(); c.Refresh()
        elseif spec.Keys then
            local action = spec.Keys[name(event.KeyCode)]
            if type(action) == 'function' then
                local ok, problem = pcall(action)
                if not ok then
                    c.Error = tostring(problem)
                    if spec.Context and spec.Context.ReportRuntimeError then spec.Context.ReportRuntimeError(c.Error) end
                end
            end
        end
    end)
    windows[c] = gui
    c.Refresh()
    return c
end
function UI.Attach(controller, gui, spec)
    local view = UI.Mount(gui, spec)
    local report, stop = controller.GetReport, controller.Stop
    controller.UI = view
    controller.GetReport = function(...) return report(...) .. '\n' .. view.Report() end
    local function stopWithUI(...)
        local confirmed = stop(...)
        if confirmed == true then return view.Stop() end
        return confirmed
    end
    controller.Stop = stopWithUI
    if controller.Shutdown == stop then controller.Shutdown = stopWithUI end
    if controller.shutdown == stop then controller.shutdown = stopWithUI end
    return view
end
return UI
end)()
-- END GENERATED PLATFORM
-- Maintained adapter; immutable originals and provenance remain in archive/threshold-context.
local context = ... or {}
assert(type(context) == "table", "Threshold roller requires a lifecycle context")
local MODE = "fast"
local VERSION = "PELICAN_THRESHOLD_FAST_V1_ADAPTER"
local KEY = "__PELICAN_FAST_GODSPEED"
local ENV = (getgenv and getgenv()) or _G
local Players = game:GetService("Players")
local LP = Players.LocalPlayer
assert(game.PlaceId == 78453398695059, "Threshold rollers are lobby-only (observed PlaceId)")
assert(LP, "LocalPlayer is not ready")
local PG = LP:FindFirstChild("PlayerGui")
assert(PG, "PlayerGui is not ready")
local old = ENV[KEY]
if old then
    local stop = old.Stop or old.shutdown
    assert(type(stop) == "function", "Older roller has no safe shutdown; restart Roblox before rolling")
    local ok, confirmed = pcall(stop, "replaced")
    assert(ok and confirmed == true, "Older roller has not confirmed shutdown")
end
for _, otherKey in ipairs({ "__PELICAN_GODSPEED_AUTOROLL", "__PELICAN_THRESHOLD_FARM_V6_1",
    "__PELICAN_THRESHOLD_FARM_V6", "__PELICAN_THRESHOLD_FARM_V5_7", "__PELICAN_THRESHOLD_FARM_V5_6",
    "__PELICAN_THRESHOLD_FARM_V5_5", "__PELICAN_THRESHOLD_FARM_V5_4", "__PELICAN_THRESHOLD_FARM_V5_3",
    "__PELICAN_THRESHOLD_FARM_V5_2", "__PELICAN_THRESHOLD_FARM_V5_1", "__PELICAN_THRESHOLD_FARM_V5",
    "__PELICAN_THRESHOLD_RUN_V3_1", "__PELICAN_THRESHOLD_SCROW_RUN_V1", "__PELICAN_THRESHOLD_RUN_V3", "__PELICAN_THRESHOLD_RUN_V2" }) do
    local other = ENV[otherKey]
    if other then
        local ok, stopped = false, false
        if type(other.IsStopped) == "function" then ok, stopped = pcall(other.IsStopped) end
        assert(ok and stopped == true, "Another farm/roller exists; stop it or restart Roblox before rolling")
    end
end
-- Shared by both maintained adapters. Uncertain transactions must never be retried automatically.
local guard = ENV.__PELICAN_THRESHOLD_ROLL_GUARD
if type(guard) ~= "table" then
    guard = { Locked = ENV.__PELICAN_GODSPEED_LOCK == true, InFlight = false, Uncertain = false }
    ENV.__PELICAN_THRESHOLD_ROLL_GUARD = guard
end
guard.Locked = guard.Locked == true or ENV.__PELICAN_GODSPEED_LOCK == true
assert(not guard.Owner and not guard.InFlight, "A different roller is still mounted or its request is in flight")
local S = { active = false, locked = guard.Locked == true, inFlight = false,
    stopped = false, generation = 0, state = "IDLE", rolls = 0, attempts = 0,
    spent = 0, budget = 10, lastResult = "-", reason = "Tap START to authorize rolling",
    connections = {}, gui = nil, notified = false, workers = 0 }
local C = { Version = VERSION }
local Start, Info, Budget
local finishStop, refresh
local function cancelled()
    return type(context.IsCancelled) == "function" and context.IsCancelled() == true
end
local function norm(v)
    return string.lower(tostring(v or "")):gsub("[%s_%-%p]", "")
end
local function godspeed(v) return type(v) == "string" and norm(v) == "godspeed" end
local function finiteNumber(v)
    return type(v) == "number" and v == v and v ~= math.huge and v ~= -math.huge and v >= 0 and v % 1 == 0
end
local function snapshot()
    return { cash = LP:GetAttribute("Cash"), rolls = LP:GetAttribute("PerkRolls"), perk = LP:GetAttribute("TitlePerk") }
end
local function report()
    return table.concat({ VERSION, "mode=" .. MODE, "state=" .. S.state,
        "reason=" .. tostring(S.reason), "slot=3 observed_cost=400",
        "budget_rolls=" .. S.budget .. " maximum_nominal_spend=" .. S.budget * 400,
        "attempts=" .. S.attempts .. " confirmed_rolls=" .. S.rolls .. " confirmed_spend=" .. S.spent,
        "in_flight=" .. tostring(S.inFlight) .. " uncertain=" .. tostring(guard.Uncertain),
        "target_locked=" .. tostring(guard.Locked) .. " last_result=" .. tostring(S.lastResult),
        "TitlePerk=" .. tostring(LP:GetAttribute("TitlePerk")),
        "Live Roblox integration remains unverified; STOP cannot unsend a paid request." }, "\n")
end
local function notifyStopped()
    if S.notified or not S.stopped or S.inFlight or S.workers > 0 or #S.connections > 0 or S.gui then return end
    S.notified = true
    if type(context.OnFeatureStopped) == "function" then pcall(context.OnFeatureStopped, "perks-fast", S.reason) end
end
local function disconnect()
    local retained = {}
    for _, connection in ipairs(S.connections) do
        local ok = pcall(function() connection:Disconnect() end)
        if not ok then retained[#retained + 1] = connection end
    end
    S.connections = retained
end
function C.Stop(reason)
    S.stopped = true
    S.active = false
    S.generation = S.generation + 1
    S.reason = tostring(reason or "Stopped by user")
    if not S.locked then S.state = S.inFlight and "STOP_PENDING_REQUEST" or "STOPPED" end
    disconnect()
    if S.gui then
        local ok = pcall(function() S.gui:Destroy() end)
        if ok then S.gui = nil end
    end
    if not S.inFlight and S.workers == 0 and #S.connections == 0 and not S.gui then
        if guard.Owner == C then guard.Owner = nil end
        if ENV[KEY] == C then ENV[KEY] = nil end
        notifyStopped()
        return true
    end
    return false
end
function C.IsStopped() return S.stopped and not S.inFlight and S.workers == 0 and #S.connections == 0 and S.gui == nil end
function C.GetReport() return report() end
-- Registration precedes globals, GUI, listeners and task side effects.
if type(context.RegisterCleanup) == "function" then context.RegisterCleanup(C.Stop) end
if cancelled() then C.Stop("Cancelled before startup"); return C end
ENV[KEY] = C
-- Compatibility aliases are explicit controllers, never a GUI-only singleton.
C.shutdown = C.Stop
C.active = false
C.__ThresholdAdapter = true
C._Guard = guard
-- _Guard is shared lifecycle state, not a remote API or spending override.
guard.Owner = C
refresh = function()
    if S.stopped or not S.gui or not Info or not Info.Parent then return end
    local snap = snapshot()
    Info.Text = S.state .. " • " .. tostring(snap.perk or "unknown") ..
        "\n$400 observed/roll • cash $" .. tostring(snap.cash) ..
        "\nRolls " .. S.rolls .. "/" .. S.budget .. " • spent $" .. S.spent ..
        "\n" .. tostring(S.reason)
    Start.Text = S.locked and "LOCKED" or (guard.Uncertain and "UNCERTAIN" or (S.active and "STOP" or "START"))
    Start.Active = not S.locked and not guard.Uncertain
    pcall(function() Start.Interactable = Start.Active end)
end
local function lockTarget(reason)
    S.active = false
    S.locked = true
    S.state = "LOCKED_GODSPEED"
    S.reason = tostring(reason)
    guard.Locked = true
    ENV.__PELICAN_GODSPEED_LOCK = true
    -- Do not clear InFlight: this observation cannot unsend the request.
    refresh()
end
local function checkTarget(reason)
    if S.locked or guard.Locked or ENV.__PELICAN_GODSPEED_LOCK == true then lockTarget(reason or "Previously verified Godspeed"); return true end
    if godspeed(LP:GetAttribute("TitlePerk")) then lockTarget(reason or "Authoritative TitlePerk"); return true end
    return false
end
local function fail(reason, uncertain)
    S.active = false
    S.reason = tostring(reason)
    if uncertain then guard.Uncertain = true end
    if not S.locked then S.state = uncertain and "UNCERTAIN_NO_RETRY" or "PAUSED" end
    refresh()
end
finishStop = function()
    S.inFlight = false
    guard.InFlight = false
    if S.stopped then C.Stop(S.reason) else refresh() end
end
local function connect(signal, callback)
    local connection = signal:Connect(function(...)
        if S.stopped or guard.Owner ~= C or cancelled() then return end
        callback(...)
    end)
    S.connections[#S.connections + 1] = connection
    return connection
end
local function live(generation)
    return not S.stopped and S.active and not S.locked and not guard.Locked and not guard.Uncertain
        and S.generation == generation and guard.Owner == C and not cancelled()
end
local function preflight()
    if checkTarget("Before request: TitlePerk/terminal lock") then return nil end
    if guard.Uncertain or S.inFlight or guard.InFlight then fail("Previous request is pending or uncertain", false); return nil end
    if game.PlaceId ~= 78453398695059 then fail("Left observed Threshold lobby", false); return nil end
    local snap = snapshot()
    if not finiteNumber(snap.cash) or not finiteNumber(snap.rolls) or type(snap.perk) ~= "string" or snap.perk == "" then
        fail("Cash, PerkRolls or TitlePerk is unavailable", false); return nil
    end
    if guard.Last and (snap.cash ~= guard.Last.cash or snap.rolls ~= guard.Last.rolls or norm(snap.perk) ~= norm(guard.Last.perk)) then
        fail("Attributes have not reconciled with last acknowledged roll", false); return nil
    end
    if snap.cash < 400 then fail("Not enough cash for observed $400 cost", false); return nil end
    if S.rolls >= S.budget then fail("Authorized budget complete; tap START for a new budget", false); return nil end
    return snap
end
local function buildUI()
    local parent = PG
    if type(gethui) == "function" then local ok, value = pcall(gethui); if ok and value then parent = value end end
    local gui = Instance.new("ScreenGui")
    S.gui = gui
    gui.Name = MODE == "fast" and "PelicanGodspeedFastRoller" or "PelicanGodspeedRoller"
    gui.ResetOnSpawn = false
    local frame = Instance.new("Frame")
    frame.Size = UDim2.fromOffset(224, 140)
    frame.AnchorPoint = Vector2.new(0.5, 0)
    frame.Position = UDim2.new(0.5, 0, 0, 64)
    frame.BackgroundColor3 = Color3.fromRGB(17, 17, 20)
    frame.BorderSizePixel = 0
    frame.Parent = gui
    local title = Instance.new("TextLabel")
    title.Size = UDim2.fromOffset(198, 18)
    title.Position = UDim2.fromOffset(6, 4)
    title.BackgroundTransparency = 1
    title.Font = Enum.Font.GothamBold
    title.TextSize = 12
    title.TextColor3 = Color3.new(1, 1, 1)
    title.Text = MODE == "fast" and "GODSPEED • DIRECT" or "GODSPEED • GAME UI"
    title.Parent = frame
    Info = Instance.new("TextLabel")
    Info.Size = UDim2.fromOffset(212, 70)
    Info.Position = UDim2.fromOffset(6, 24)
    Info.BackgroundTransparency = 1
    Info.TextColor3 = Color3.fromRGB(225, 225, 225)
    Info.Font = Enum.Font.Gotham
    Info.TextSize = 10
    Info.TextWrapped = true
    Info.TextXAlignment = Enum.TextXAlignment.Left
    Info.TextYAlignment = Enum.TextYAlignment.Top
    Info.Parent = frame
    local label = Instance.new("TextLabel")
    label.Size = UDim2.fromOffset(85, 18)
    label.Position = UDim2.fromOffset(6, 96)
    label.BackgroundTransparency = 1
    label.Text = "Max rolls ($400 each)"
    label.TextSize = 9
    label.TextColor3 = Color3.new(1, 1, 1)
    label.Parent = frame
    Budget = Instance.new("TextBox")
    Budget.Name = "RollBudget"
    Budget.Size = UDim2.fromOffset(40, 25)
    Budget.Position = UDim2.fromOffset(88, 98)
    Budget.Text = "10"
    Budget.ClearTextOnFocus = false
    Budget.TextSize = 12
    Budget.Parent = frame
    Start = Instance.new("TextButton")
    Start.Name = "StartRoller"
    Start.Size = UDim2.fromOffset(80, 25)
    Start.Position = UDim2.fromOffset(134, 98)
    Start.BackgroundColor3 = Color3.fromRGB(46, 125, 171)
    Start.TextColor3 = Color3.new(1, 1, 1)
    Start.TextSize = 12
    Start.Text = "START"
    Start.Parent = frame
    local close = Instance.new("TextButton")
    close.Name = "CloseRoller"
    close.AnchorPoint = Vector2.new(1, 0)
    close.Position = UDim2.new(1, -4, 0, 2)
    close.Size = UDim2.fromOffset(18, 18)
    close.BackgroundColor3 = Color3.fromRGB(205, 45, 45)
    close.Text = "×"
    close.TextColor3 = Color3.new(1, 1, 1)
    close.Parent = frame
    local copy = Instance.new("TextButton")
    copy.Name = "CopyRollerReport"
    copy.Position = UDim2.fromOffset(6, 120)
    copy.Size = UDim2.fromOffset(120, 17)
    copy.Text = "COPY REPORT"
    copy.TextSize = 9
    copy.Parent = frame
    connect(close.Activated, function() C.Stop("Closed by user") end)
    connect(copy.Activated, function()
        local clipboard = setclipboard or toclipboard
        if type(clipboard) ~= "function" then copy.Text = "Clipboard unavailable"; return end
        local ok = pcall(clipboard, report())
        copy.Text = ok and "COPIED ✓" or "Copy failed"
    end)
    gui.Parent = parent
    C.UI = PelicanUI.Attach(C, gui, {Context = context, Title = MODE == 'fast' and 'Threshold Fast Rolls' or 'Threshold UI Rolls', Grids = {[frame] = {title, Info, label, Budget, Start, copy, close}}})
end
buildUI()
for _, attribute in ipairs({ "TitlePerk", "PerkRolls", "Cash" }) do
    connect(LP:GetAttributeChangedSignal(attribute), function()
        if not checkTarget("Authoritative attribute update") then refresh() end
    end)
end
-- The protocol is the captured slot-3 direct request from the chat transcription.
-- No hooks, odds text, parallel calls, timeout retry, or UI signal are used here.
local remote = game:GetService("ReplicatedStorage"):FindFirstChild("PerkRequest")
if not remote or not remote:IsA("RemoteFunction") then C.Stop("PerkRequest RemoteFunction is unavailable"); error("PerkRequest unavailable") end
local function responseTarget(response)
    if type(response) ~= "table" then return checkTarget("Post-response TitlePerk, including request errors") end
    if godspeed(response.result) then lockTarget("Server returned Godspeed"); return true end
    if type(response.state) == "table" and type(response.state.equipped) == "table" and godspeed(response.state.equipped[3]) then
        lockTarget("Server equipped slot 3 is Godspeed"); return true
    end
    return checkTarget("Post-response TitlePerk")
end
local function validResponse(response, before)
    if type(response) ~= "table" or response.ok ~= true or response.slot ~= 3 or type(response.result) ~= "string" or response.result == "" then
        return nil, "Response lacks explicit ok=true, slot=3 or result"
    end
    local state = response.state
    if type(state) ~= "table" or type(state.equipped) ~= "table" or type(state.equipped[3]) ~= "string"
        or norm(state.equipped[3]) ~= norm(response.result) then
        return nil, "Returned slot-3 state does not match result"
    end
    if not finiteNumber(state.rolls) or not finiteNumber(state.cash) or state.rolls ~= before.rolls + 1 or state.cash ~= before.cash - 400 then
        return nil, "Returned count/cash does not confirm exactly +1 roll and observed $400 cost"
    end
    return { rolls = state.rolls, cash = state.cash, perk = state.equipped[3] }
end
local function rollOnce(generation)
    local before = preflight()
    if not before or not live(generation) then return false end
    S.inFlight = true
    guard.InFlight = true
    S.attempts = S.attempts + 1
    S.state = "ONE_REQUEST_PENDING"
    S.reason = "STOP prevents follow-ups; sent request cannot be recalled"
    refresh()
    local ok, response = pcall(function() return remote:InvokeServer("roll", 3) end)
    -- Parse late authoritative target even after STOP. Never access destroyed UI.
    local target = responseTarget(ok and response or nil)
    local accepted, detail
    if ok then accepted, detail = validResponse(response, before) else detail = "Request error; spending outcome unknown: " .. tostring(response) end
    if accepted then
        guard.Last = accepted
        S.rolls = S.rolls + 1
        S.spent = S.spent + 400
        S.lastResult = response.result
    elseif not target then
        fail(detail or "Ambiguous response; no retry", true)
    end
    if target then finishStop(); return false end
    if not accepted then finishStop(); return false end
    -- Attributes can replicate after the RPC. Keep the guard until reconciliation.
    local deadline = os.clock() + 2
    while not S.stopped and S.generation == generation and not cancelled() and os.clock() < deadline do
        if checkTarget("Replicated result settle") then break end
        local current = snapshot()
        if current.rolls == accepted.rolls and current.cash == accepted.cash and norm(current.perk) == norm(accepted.perk) then break end
        task.wait(0.04)
    end
    if live(generation) then
        local current = snapshot()
        if current.rolls ~= accepted.rolls or current.cash ~= accepted.cash or norm(current.perk) ~= norm(accepted.perk) then
            fail("Server result and replicated attributes disagree; no next request", true)
        end
    end
    finishStop()
    return live(generation)
end
local function run(generation)
    while live(generation) do
        if not rollOnce(generation) then break end
        -- InvokeServer already yields; retain transcript's small responsive yield.
        task.wait(0.03)
    end
    if not S.stopped and S.generation == generation then S.active = false; refresh() end
end
local function start()
    if S.stopped or cancelled() or guard.Owner ~= C then return end
    if S.active then
        S.active = false
        S.generation = S.generation + 1
        S.reason = S.inFlight and "Paused; sent request still pending" or "Paused by user"
        S.state = S.locked and "LOCKED_GODSPEED" or "PAUSED"
        refresh()
        return
    end
    if checkTarget("START preflight") or guard.Uncertain or S.inFlight or guard.InFlight then refresh(); return end
    local budget = tonumber(Budget.Text)
    if not finiteNumber(budget) or budget < 1 or budget > 250 then fail("Max rolls must be a whole number from 1 to 250", false); return end
    -- Each deliberate START authorizes at most this many additional $400 rolls.
    S.budget = S.rolls + budget
    if not preflight() then return end
    S.generation = S.generation + 1
    local generation = S.generation
    S.active = true
    S.state = "ARMED"
    S.reason = "Authorized " .. budget .. " rolls; nominal maximum $" .. budget * 400
    refresh()
    S.workers = S.workers + 1
    task.spawn(function()
        local ok, err = pcall(run, generation)
        if not ok then
            fail("Worker error: " .. tostring(err), S.inFlight)
            finishStop()
            if type(context.ReportRuntimeError) == "function" then pcall(context.ReportRuntimeError, tostring(err)) end
        end
        S.workers = S.workers - 1
        if S.stopped or cancelled() then C.Stop(S.stopped and S.reason or "Lifecycle cancelled") end
    end)
end
connect(Start.Activated, start)
if not checkTarget("Startup: authoritative TitlePerk or preserved lock") then
    if guard.Uncertain then S.state = "UNCERTAIN_NO_RETRY"; S.reason = "Previous spending outcome is unresolved; rolling disabled"
    else S.reason = "Tap START: default limit 10 rolls / nominal $4,000" end
    refresh()
end
return C
