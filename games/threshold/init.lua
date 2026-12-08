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
-- Threshold opt-in desktop and mobile menu. Gameplay implementations remain separate.
-- Only resume.lua queues the public loader; perk spending never resumes.
local context = ...
assert(type(context) == 'table', 'THRESHOLD_CONTEXT_REQUIRED')
local VERSION, KEY = 'PELICAN_THRESHOLD_V1', '__PELICAN_THRESHOLD_MENU_V1'
local LOBBY, CHASE = 78453398695059, 129085487311457
local env = type(getgenv) == 'function' and getgenv() or _G
local ctl = {Version = VERSION}
local stopped, clean, busy = false, false, false
local gui, status, resume, deferred, panel
local connections, slots, events, reports, cache = {}, {}, {}, {}, {}
local options = context.ThresholdOptions or {}
local copyResult, lastStatus = 'NOT_REQUESTED', 'Preparing menu'
local definitions = {
    farm = {Path = 'games/threshold/farm.lua', Version = 'PELICAN_THRESHOLD_FARM_V6_1_ADAPTER'},
    navigator = {Path = 'games/threshold/navigator.lua', Version = 'PELICAN_THRESHOLD_NAV_V3_ADAPTER'},
    ['perks-fast'] = {Path = 'games/threshold/roller_fast.lua', Version = 'PELICAN_THRESHOLD_FAST_V1_ADAPTER'},
    ['perks-ui'] = {Path = 'games/threshold/roller_ui.lua', Version = 'PELICAN_THRESHOLD_UI_V6_2_ADAPTER'},
}
local buttons = {}
local function note(kind, detail)
    events[#events + 1] = kind .. '|' .. tostring(detail or ''):sub(1, 500)
    if #events > 36 then table.remove(events, 1) end
end
local function cancelled() return stopped or context.IsCancelled() end
local function setStatus(text)
    lastStatus = text
    if status then pcall(function() status.Text = text end) end
end
local function remember(name, controller)
    if not controller or type(controller.GetReport) ~= 'function' then return end
    local ok, value = pcall(controller.GetReport)
    if ok and type(value) == 'string' then reports[name] = value else note('REPORT_ERROR', name) end
end
function ctl.GetReport()
    for name, slot in pairs(slots) do remember(name, slot.Controller) end
    local rows = {'PELICAN_THRESHOLD_REPORT', 'VERSION|' .. VERSION,
        'PLACE_ID|' .. tostring(game.PlaceId), 'GAME_ID_RUNTIME_UNVERIFIED|' .. tostring(game.GameId),
        'STOPPED|' .. tostring(stopped), 'CLEANUP_CONFIRMED|' .. tostring(clean),
        'STATUS|' .. lastStatus, 'COPY_RESULT|' .. copyResult,
        'RESUME_OWNER|LOADER_SESSION_HELPER', 'PERK_AUTO_RESUME|DISABLED'}
    for _, event in ipairs(events) do rows[#rows + 1] = event end
    if resume then rows[#rows + 1] = resume.GetReport() end
    for _, name in ipairs({'farm', 'navigator', 'perks-fast', 'perks-ui'}) do
        if reports[name] then rows[#rows + 1] = name .. '_REPORT_BEGIN\n' .. reports[name] .. '\n' .. name .. '_REPORT_END' end
    end
    return table.concat(rows, '\n')
end
function ctl.CopyReport()
    local copy = env.setclipboard or setclipboard or env.toclipboard or toclipboard
    if type(copy) ~= 'function' then copyResult = 'CLIPBOARD_UNAVAILABLE'; return false end
    local ok, problem = pcall(copy, ctl.GetReport())
    copyResult = ok and 'CALL_SUCCEEDED_NO_READBACK' or 'COPY_FAILED'
    if not ok then note('COPY_ERROR', problem) end
    setStatus(ok and 'COPIED (API accepted)' or 'Copy failed; report retained')
    return ok
end
local function stopSlot(name, reason)
    local slot = slots[name]
    if not slot then return true end
    slot.Cancelled = true
    remember(name, slot.Controller)
    local confirmed = not slot.Initializing
    if slot.Controller and type(slot.Controller.Stop) == 'function' then
        local ok, value = pcall(slot.Controller.Stop, reason)
        if not ok or value ~= true then confirmed = false; note('CLEANUP_PENDING', name .. ':' .. tostring(value)) end
        remember(name, slot.Controller)
    elseif not slot.Initializing and #slot.Rollbacks == 0 then
        confirmed = slot.NoEffects == true
    end
    local pending = {}
    for index = #slot.Rollbacks, 1, -1 do
        local callback = slot.Rollbacks[index]
        local ok, value = pcall(callback, reason)
        if not ok or value ~= true then pending[#pending + 1] = callback; confirmed = false end
    end
    slot.Rollbacks = {}
    for index = #pending, 1, -1 do slot.Rollbacks[#slot.Rollbacks + 1] = pending[index] end
    if confirmed then slots[name] = nil end
    return confirmed
end
local function removeUI()
    local pending = {}
    for _, connection in ipairs(connections) do
        local ok = pcall(function() connection:Disconnect() end)
        if not ok then pending[#pending + 1] = connection end
    end
    connections = pending
    if gui then
        local ok = pcall(function() gui:Destroy() end)
        if ok then gui, status = nil, nil end
    end
    return #connections == 0 and gui == nil
end
function ctl.Stop(reason)
    stopped = true -- Cancellation precedes every cleanup call or possible yield.
    if clean then return true end
    reason = reason or 'USER_END'
    local confirmed = true
    -- Invalidate queued resumption before waiting on a gameplay or paid request.
    if resume then
        local ok, value = pcall(resume.Stop, reason)
        if not ok or value ~= true then confirmed = false; note('RESUME_STOP_PENDING', value) end
    end
    for _, name in ipairs({'perks-fast', 'perks-ui', 'farm', 'navigator'}) do
        if not stopSlot(name, reason) then confirmed = false end
    end
    if deferred and not busy and deferred ~= coroutine.running() then
        local ok = pcall(task.cancel, deferred)
        if not ok then confirmed = false else deferred = nil end
    end
    if busy then confirmed = false end
    if not confirmed then
        setStatus('STOPPED / cleanup pending')
        if panel then panel.Visible = true end
        return false
    end
    clean = true
    setStatus('STOPPED / cleanup confirmed')
    if reason == 'USER_END' or reason == 'KILL' then ctl.CopyReport() end
    if not removeUI() then clean = false; return false end
    if env[KEY] == ctl then env[KEY] = nil end
    return true
end
function ctl.IsStopped() return stopped end
context.RegisterCleanup(ctl.Stop)
assert(game.PlaceId == LOBBY or game.PlaceId == CHASE, 'THRESHOLD_UNSUPPORTED_PLACE')
assert(type(options) == 'table', 'THRESHOLD_OPTIONS_REQUIRED')
local previous = env[KEY]
if previous and previous ~= ctl then
    assert(type(previous.Stop) == 'function', 'THRESHOLD_OLDER_INSTANCE_UNMANAGED')
    local ok, result = pcall(previous.Stop, 'REEXECUTE')
    assert(ok and result == true, 'THRESHOLD_OLDER_CLEANUP_UNCONFIRMED')
end
env[KEY] = ctl
local function fetch(path)
    if cache[path] then return cache[path] end
    local source
    if context.SourceMode == 'BUNDLED' then
        source = context.Sources and context.Sources[path]
    else
        source = game:HttpGet(context.BaseUrl .. '/' .. context.Ref .. '/' .. path)
    end
    assert(not cancelled(), 'THRESHOLD_CANCELLED_DURING_FETCH')
    assert(type(source) == 'string' and source ~= '', 'THRESHOLD_SOURCE_MISSING:' .. path)
    local chunk, problem = loadstring(source, '@' .. path)
    assert(type(chunk) == 'function', problem or ('THRESHOLD_COMPILE_FAILED:' .. path))
    cache[path] = chunk
    return chunk
end
local function updateButtons()
    local selected = resume and resume.GetSelection() or {}
    for name, button in pairs(buttons) do
        local slot = slots[name]
        local mounted = slot ~= nil and not slot.Cancelled
        local armed = selected[name] == true
        local label = name == 'farm' and 'FARM' or name == 'navigator' and 'NAV / ESP' or name == 'perks-fast' and 'FAST ROLLS' or 'UI ROLLS'
        button.Text = label .. (mounted and ' · ON' or armed and ' · ARMED' or ' · OFF')
    end
end
local function invokeFeature(name)
    local def = assert(definitions[name], 'THRESHOLD_UNKNOWN_FEATURE')
    local slot = {Rollbacks = {}, Cancelled = false, Initializing = true, NoEffects = true}
    slots[name] = slot
    local featureContext = {}
    for key, value in pairs(context) do featureContext[key] = value end
    featureContext.Resume = resume
    featureContext.CentralKill, featureContext.CentralKillSwitch = gui ~= nil, gui ~= nil
    featureContext.IsCancelled = function() return slot.Cancelled or cancelled() end
    featureContext.RegisterCleanup = function(callback)
        assert(type(callback) == 'function', 'THRESHOLD_INVALID_CLEANUP')
        slot.NoEffects = false
        slot.Rollbacks[#slot.Rollbacks + 1] = callback
        return not featureContext.IsCancelled()
    end
    featureContext.ReportRuntimeError = function(problem)
        note('FEATURE_RUNTIME_ERROR', name .. ':' .. tostring(problem))
        slot.Cancelled = true
        if resume and (name == 'farm' or name == 'navigator') then resume.SetSelection(name, false) end
        stopSlot(name, 'RUNTIME_ERROR')
        setStatus(name .. ' stopped; tap to retry cleanup')
        updateButtons()
    end
    featureContext.OnFeatureStopped = function(_, reason)
        if slots[name] ~= slot then return end
        note('FEATURE_STOP', name .. ':' .. tostring(reason))
        remember(name, slot.Controller)
        if resume and (name == 'farm' or name == 'navigator') then resume.SetSelection(name, false) end
        slot.Cancelled = true
        setStatus(name .. ' stopped')
        updateButtons()
    end
    local ok, result = pcall(function()
        local chunk = fetch(def.Path)
        slot.NoEffects = false -- Invoking unknown source requires a positive rollback acknowledgment.
        return chunk(featureContext)
    end)
    slot.Initializing = false
    if type(result) == 'table' then slot.Controller = result end
    if not ok or type(result) ~= 'table' or result.Version ~= def.Version
        or type(result.Stop) ~= 'function' or type(result.GetReport) ~= 'function' then
        note('FEATURE_INIT_ERROR', name .. ':' .. tostring(result))
        if resume and (name == 'farm' or name == 'navigator') then resume.SetSelection(name, false) end
        stopSlot(name, 'INIT_ERROR')
        return false, name .. ' initialization failed; copy report'
    end
    if featureContext.IsCancelled() then stopSlot(name, 'CANCELLED_INITIALIZATION'); return false, 'Feature cancelled' end
    local halted = type(result.IsStopped) == 'function' and result.IsStopped() or result.IsStopped == true
    if halted then stopSlot(name, 'INIT_STOPPED'); return false, name .. ' already stopped' end
    note('FEATURE_MOUNTED', name .. '|gameplay_unverified')
    return true
end
local function startFeature(name, restoring)
    if cancelled() then return false, 'Threshold stopped' end
    if not definitions[name] then return false, 'Unknown feature' end
    if busy then return false, 'Feature transition in progress' end
    busy = true
    local ok, accepted, message = pcall(function()
        if slots[name] then
            if not stopSlot(name, 'USER_FEATURE_OFF') then return false, 'Cleanup pending; no replacement started' end
            if resume and (name == 'farm' or name == 'navigator') then resume.SetSelection(name, false) end
            return true, name .. ' off'
        end
        for other, slot in pairs(slots) do
            if slot.Cancelled then
                if not stopSlot(other, 'RETRY_CLEANUP') then return false, other .. ' cleanup pending' end
            end
        end
        if name == 'perks-fast' or name == 'perks-ui' then
            if game.PlaceId ~= LOBBY then return false, 'Perk rolls are lobby-only' end
            if slots.farm or slots['perks-fast'] or slots['perks-ui'] then return false, 'Stop farm / other roller first' end
        elseif name == 'farm' then
            if slots['perks-fast'] or slots['perks-ui'] then return false, 'Stop perk roller first' end
            if not resume or not resume.Enabled() then return false, 'Farm needs working files + teleport queue' end
            if slots.navigator and options.AllowFarmNavigator ~= true then return false, 'Stop NAV first; combined mode unverified' end
            local saved = resume.SetSelection('farm', true)
            if not saved then return false, 'Farm selection could not be saved' end
        elseif name == 'navigator' then
            if slots.farm and options.AllowFarmNavigator ~= true then return false, 'Stop FARM first; combined mode unverified' end
            if game.PlaceId == LOBBY then
                local selected = resume.GetSelection().navigator
                local saved = resume.SetSelection('navigator', restoring or not selected)
                return saved, saved and 'NAV armed for Chase; no lobby ESP' or 'NAV resume unavailable; launch in Chase'
            end
            resume.SetSelection('navigator', true)
        end
        local initialized, problem = invokeFeature(name)
        if not initialized then return false, problem end
        if name == 'perks-fast' or name == 'perks-ui' then return true, 'Roller ready; START spends cash' end
        return true, name == 'navigator' and (resume.Enabled() and 'NAV / ESP on' or 'NAV on · manual-only session') or 'Farm selected'
    end)
    busy = false
    if not ok then note('MENU_ACTION_ERROR', accepted); setStatus('Action failed; copy report'); return false, tostring(accepted) end
    setStatus(message or (accepted and 'Feature ready' or 'Feature blocked'))
    updateButtons()
    if accepted and panel then panel.Visible = false end
    return accepted, message
end
ctl.SelectFeature = startFeature
local players = game:GetService('Players')
local player = players.LocalPlayer
assert(player, 'THRESHOLD_PLAYER_NOT_READY')
local started = os.clock()
local parent = player:FindFirstChildOfClass('PlayerGui')
while not parent and not cancelled() and os.clock() - started < 10 do
    task.wait(.1); parent = player:FindFirstChildOfClass('PlayerGui')
end
assert(not cancelled() and parent, 'THRESHOLD_PLAYER_GUI_NOT_READY')
gui = Instance.new('ScreenGui')
gui.Name, gui.ResetOnSpawn, gui.DisplayOrder = 'PelicanThresholdMenu', false, 100010
gui.Parent = parent
local function button(text, x, y, width, height, parentObject)
    local object = Instance.new('TextButton')
    object.Text, object.Size, object.Position = text, UDim2.fromOffset(width, height), UDim2.fromOffset(x, y)
    object.Font, object.TextSize, object.BorderSizePixel = Enum.Font.Gotham, 11, 0
    object.BackgroundColor3, object.TextColor3 = Color3.fromRGB(24, 28, 34), Color3.new(1, 1, 1)
    object.Parent = parentObject or gui
    return object
end
local title = button('THRESHOLD ▾', 5, 8, 138, 24)
panel = Instance.new('Frame')
panel.Name, panel.Size, panel.Position = 'Features', UDim2.fromOffset(182, 142), UDim2.fromOffset(5, 34)
panel.BorderSizePixel, panel.BackgroundColor3 = 0, Color3.fromRGB(24, 28, 34)
panel.Parent = gui
for index, name in ipairs({'farm', 'navigator', 'perks-fast', 'perks-ui'}) do
    local object = button(name, 3, 3 + (index - 1) * 25, 176, 23, panel)
    buttons[name] = object
    connections[#connections + 1] = object.Activated:Connect(function() startFeature(name) end)
end
local copy = button('COPY REPORT', 3, 104, 176, 23, panel)
status = Instance.new('TextLabel')
status.Text, status.Size, status.Position = 'Preparing session', UDim2.fromOffset(176, 28), UDim2.fromOffset(3, 130)
status.TextSize, status.TextWrapped, status.BackgroundTransparency = 10, true, 1
status.TextColor3, status.Parent = Color3.new(1, 1, 1), panel
panel.Size = UDim2.fromOffset(182, 161)
local kill = button('STOP ALL', 0, 0, 22, 22)
kill.Name, kill.AnchorPoint, kill.Position = 'Kill', Vector2.new(1, 0), UDim2.new(1, -6, 0, 7)
kill.BackgroundColor3 = Color3.fromRGB(228, 53, 62)
local corner = Instance.new('UICorner'); corner.CornerRadius, corner.Parent = UDim.new(1, 0), kill
connections[#connections + 1] = title.Activated:Connect(function() panel.Visible = not panel.Visible end)
connections[#connections + 1] = copy.Activated:Connect(ctl.CopyReport)
connections[#connections + 1] = kill.Activated:Connect(function()
    if type(context.RequestStop) == 'function' then context.RequestStop('USER_END') else ctl.Stop('USER_END') end
end)
-- Resume is a library initialized once. Initial menu construction spends nothing.
local resumeContext = {}
for key, value in pairs(context) do resumeContext[key] = value end
resumeContext.RegisterCleanup = function(callback)
    -- The menu owns the helper so individual feature teardown cannot stop it.
    context.RegisterCleanup(callback)
    return true
end
resume = fetch('games/threshold/resume.lua')(resumeContext, context.ThresholdResume)
assert(type(resume) == 'table' and type(resume.Stop) == 'function', 'THRESHOLD_RESUME_CONTROLLER_INVALID')
if cancelled() then ctl.Stop('CANCELLED_INITIALIZATION'); return ctl end
setStatus(resume.Enabled() and 'Choose a feature · session armed' or 'Manual menu · resume unavailable')
updateButtons()
local selected = resume.GetSelection()
if selected.farm or selected.navigator then
    deferred = task.defer(function()
        if not cancelled() and selected.farm then startFeature('farm', true) end
        if not cancelled() and selected.navigator and (not selected.farm or options.AllowFarmNavigator == true) then startFeature('navigator', true) end
        deferred = nil
    end)
end
note('MENU_READY', 'No newly selected feature automatically started; prior farm/nav selection only')
-- Shared native UI lifecycle; destroying the owning GUI disconnects all UI input.
ctl.UI = PelicanUI.Attach(ctl, gui, {Context = context, Title = 'Threshold', Keys = {F8 = ctl.CopyReport}, Hint = 'Right Shift: fold  |  F8: copy report', Grids = {[panel] = {buttons.farm, buttons.navigator, buttons["perks-fast"], buttons["perks-ui"], copy, status}},})
return ctl
