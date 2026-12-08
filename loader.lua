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
local function runLoader(...)
-- PELICAN: one exact-place entry point. No universe/name fallback, credentials,
-- retries, old-version fallback, or Yuna launch. See docs/loader.md.
local options = ...
if options == nil then options = {} end

-- BEGIN INLINE MANIFEST (tests compare with manifest.lua)
local manifest = {
    Schema = 3,
    LoaderVersion = "PELICAN_LOADER_V3",
    PlatformUI = "PELICAN_UI_V1",
    DefaultRef = "ec883b50fb30a2bc507b17355b40c2a5f40abe02",
    BaseUrl = "https://raw.githubusercontent.com/ScriptGoer/pelican-loader",
    ObservedFF3Universe = 9908641400,
    Places = {
        [82866880824588] = {
            Name = "FF3 live", Game = "FF3", Ref = "ec883b50fb30a2bc507b17355b40c2a5f40abe02",
            Path = "games/ff3/auto_qb.lua", Version = "PELICAN_FF3_V28",
            Experimental = true, Policy = "LIVE_HUMAN_TEAMMATES",
        },
        [81310542478972] = {
            Name = "FF3 practice", Game = "FF3", Ref = "ec883b50fb30a2bc507b17355b40c2a5f40abe02",
            Path = "games/ff3/practice.lua", Version = "PELICAN_FF3_PRACTICE_V28",
            Experimental = true, Policy = "PRACTICE_OPT_IN_AUTO_TEAMLESS",
        },
        [78453398695059] = {
            Name = "Threshold lobby", Game = "Threshold", Ref = "ec883b50fb30a2bc507b17355b40c2a5f40abe02",
            Path = "games/threshold/init.lua", Version = "PELICAN_THRESHOLD_V1",
            Experimental = true, Policy = "THRESHOLD_OPT_IN_LOBBY",
        },
        [129085487311457] = {
            Name = "Threshold Chase", Game = "Threshold", Ref = "ec883b50fb30a2bc507b17355b40c2a5f40abe02",
            Path = "games/threshold/init.lua", Version = "PELICAN_THRESHOLD_V1",
            Experimental = true, Policy = "THRESHOLD_PHASE_AWARE_CHASE",
        },
    },
}
-- END INLINE MANIFEST

local KEY = "PELICAN_LOADER_SESSION"
local environment = _G
if type(getgenv) == "function" then
    local ok, value = pcall(getgenv)
    if ok and type(value) == "table" then environment = value end
end
local session = {
    Version = manifest.LoaderVersion,
    State = "STARTING",
    IsStopped = false,
    IsClean = false,
    Context = {},
}
local events, uiConnections, cleanupHooks = {}, {}, {}
local players
local controller, gui, status, panel, details, copyButton, loaderUI
local initActive, initializationStarted, cleanupRegistered = false, false, false
local cleanupComplete, stopRequested = false, false
local handlingRuntimeError = false
local lastReport, lastError, moduleVersion = "", "", ""
local placeId, gameId, ref, baseUrl, route, moduleUrl, sources
local sourceMode = "HTTP"
local copyResult = "NOT_REQUESTED"
local reloadBusy, reloadCancelled = false, false

local function bounded(value, limit)
    local ok, result = pcall(tostring, value)
    result = ok and result or "UNPRINTABLE_ERROR"
    return result:sub(1, limit or 1800)
end
local function record(kind, message)
    if #events >= 24 then table.remove(events, 1) end
    events[#events + 1] = kind .. "|" .. bounded(message or "")
end
local function setStatus(message)
    if status then pcall(function() status.Text = message end) end
end
local function removeUI()
    local pending = {}
    for _, connection in ipairs(uiConnections) do
        local ok = pcall(function() connection:Disconnect() end)
        if not ok then pending[#pending + 1] = connection end
    end
    uiConnections = pending
    local uiClean = true
    if loaderUI then uiClean = loaderUI.Stop(); if uiClean then loaderUI = nil end end
    if gui then
        local ok = pcall(function() gui:Destroy() end)
        if ok then gui, status, panel, details, copyButton = nil, nil, nil, nil, nil end
    end
    return uiClean and #uiConnections == 0 and gui == nil
end

function session.GetReport()
    local rows = {
        "PELICAN_LOADER_REPORT", "LOADER_VERSION|" .. session.Version,
        "STATE|" .. session.State, "STOPPED|" .. tostring(session.IsStopped),
        "CLEANUP_CONFIRMED|" .. tostring(session.IsClean),
        "PLACE_ID|" .. tostring(placeId), "GAME_ID|" .. tostring(gameId),
        "OBSERVED_FF3_UNIVERSE|" .. tostring(manifest.ObservedFF3Universe),
        "ROUTE|" .. (route and route.Name or "NONE"),
        "POLICY|" .. (route and route.Policy or "NONE"),
        "REF|" .. tostring(ref), "MODULE_VERSION|" .. moduleVersion,
        "SOURCE_MODE|" .. sourceMode,
        "PLATFORM|" .. tostring(session.Context.Platform and session.Context.Platform.Mode or "Unknown"),
        "UI|" .. (loaderUI and loaderUI.Report() or "NOT_MOUNTED"),
        "MODULE_URL|" .. tostring(moduleUrl), "COPY_RESULT|" .. copyResult,
    }
    if lastError ~= "" then rows[#rows + 1] = "ERROR|" .. lastError end
    for _, row in ipairs(events) do rows[#rows + 1] = row end
    if controller and type(controller.GetReport) == "function" then
        local ok, report = pcall(controller.GetReport)
        if ok and type(report) == "string" then
            lastReport = report
        elseif not ok then
            rows[#rows + 1] = "REPORT_FAILURE|" .. bounded(report)
        end
    end
    if lastReport ~= "" then
        rows[#rows + 1] = "MODULE_REPORT_BEGIN\n" .. lastReport .. "\nMODULE_REPORT_END"
    end
    return table.concat(rows, "\n")
end

local function copyReport()
    local copier = environment.setclipboard or setclipboard
    if type(copier) ~= "function" then
        copyResult = "CLIPBOARD_UNAVAILABLE"
    else
        local ok, problem = pcall(copier, session.GetReport())
        copyResult = ok and "CALL_SUCCEEDED_NO_READBACK" or "COPY_FAILED"
        if not ok then record("COPY_FAILURE", problem) end
    end
    if copyButton then
        pcall(function()
            copyButton.Text = copyResult == "CALL_SUCCEEDED_NO_READBACK" and "Copy call OK" or "Copy unavailable"
        end)
    end
    if details then pcall(function() details.Text = session.GetReport():sub(1, 3600) end) end
    return copyResult == "CALL_SUCCEEDED_NO_READBACK"
end

local function buildUI(player)
    if gui or not player or not Instance then return end
    local ok, problem = pcall(function()
        local parent = player:FindFirstChildOfClass("PlayerGui")
        if not parent then return end
        gui = Instance.new("ScreenGui")
        gui.Name, gui.ResetOnSpawn, gui.DisplayOrder = "PELICAN_LOADER_UI", false, 200
        gui.Parent = parent
        local function label(class, name, size, position, text)
            local object = Instance.new(class)
            object.Name, object.Size, object.Position = name, size, position
            object.BackgroundColor3 = Color3.fromRGB(25, 28, 33)
            object.TextColor3 = Color3.fromRGB(240, 240, 240)
            object.BorderSizePixel, object.TextSize = 0, 11
            object.Font, object.Text = Enum.Font.Gotham, text
            object.Parent = gui
            return object
        end
        status = label("TextButton", "Status", UDim2.fromOffset(140, 24), UDim2.new(0, 8, 0.18, 0), "PELICAN loading")
        local stopButton = label("TextButton", "End", UDim2.fromOffset(26, 24), UDim2.new(0, 152, 0.18, 0), "END")
        stopButton.BackgroundColor3 = Color3.fromRGB(140, 35, 40)
        panel = Instance.new("Frame")
        panel.Name, panel.Size, panel.Position = "Details", UDim2.fromOffset(280, 198), UDim2.new(0, 8, 0.18, 28)
        panel.BackgroundColor3, panel.BorderSizePixel, panel.Visible = Color3.fromRGB(25, 28, 33), 0, false
        panel.Parent = gui
        details = label("TextBox", "Report", UDim2.fromOffset(272, 164), UDim2.fromOffset(4, 4), "")
        details.Parent, details.TextEditable, details.ClearTextOnFocus = panel, false, false
        details.MultiLine, details.TextWrapped = true, true
        details.TextXAlignment, details.TextYAlignment = Enum.TextXAlignment.Left, Enum.TextYAlignment.Top
        copyButton = label("TextButton", "Copy", UDim2.fromOffset(272, 24), UDim2.fromOffset(4, 170), "Copy details before leaving")
        copyButton.Parent = panel
        uiConnections[#uiConnections + 1] = status.Activated:Connect(function()
            panel.Visible = not panel.Visible
            details.Text = session.GetReport():sub(1, 3600)
        end)
        uiConnections[#uiConnections + 1] = copyButton.Activated:Connect(copyReport)
        uiConnections[#uiConnections + 1] = stopButton.Activated:Connect(function()
            session.Stop("USER_END")
            copyReport()
        end)
        loaderUI = PelicanUI.Mount(gui, {Context = session.Context, Title = 'Pelican Loader', Keys = {F8 = copyReport}, Hint = 'Insert: hide/show  |  F8: copy report', Grids = {[panel] = {details, copyButton}}})
    end)
    if not ok then record("UI_FAILURE", problem); removeUI() end
end

local function stopInternal(reason, keepUI)
    stopRequested, session.IsStopped = true, true
    if cleanupComplete then
        if not keepUI and not removeUI() then
            session.IsClean, cleanupComplete = false, false
            record('UI_CLEANUP_PENDING', 'Interface cleanup not confirmed')
            return false
        end
        return true
    end
    record("STOP", reason or "STOP")
    if initActive then
        session.IsClean = false
        record("CLEANUP_PENDING", "MODULE_INITIALIZATION_IN_PROGRESS")
        return false
    end
    local cleaned = true
    if controller and type(controller.Stop) == "function" then
            local ok, result = pcall(controller.Stop, reason or "STOP")
            cleaned = ok and result == true
            if not cleaned then record("CLEANUP_FAILURE", ok and "STOP_DID_NOT_CONFIRM_TRUE" or result) end
    elseif initializationStarted and not cleanupRegistered then
        cleaned = false
        record("CLEANUP_FAILURE", "INITIALIZATION_HAS_NO_CONTROLLER_OR_REGISTERED_ROLLBACK")
    end
    for index = #cleanupHooks, 1, -1 do
        local ok, result = pcall(cleanupHooks[index], reason or "STOP")
        if ok and result == true then
            table.remove(cleanupHooks, index)
        else
            cleaned = false
            record("CLEANUP_FAILURE", ok and "REGISTERED_CLEANUP_DID_NOT_CONFIRM_TRUE" or result)
        end
    end
    if cleaned and not keepUI and not removeUI() then cleaned = false; record('UI_CLEANUP_PENDING', 'Interface cleanup not confirmed') end
    session.IsClean, cleanupComplete = cleaned, cleaned
    if cleaned and session.State ~= "ERROR" and session.State ~= "UNSUPPORTED" then session.State = "STOPPED" end
    -- Snapshot the module's final report before another run can replace it.
    session.GetReport()
    return cleaned
end

function session.Stop(reason)
    reloadCancelled = true
    local userEnd = reason == "USER_END"
    local cleaned = stopInternal(reason or "STOP", userEnd)
    if userEnd then
        setStatus(cleaned and "PELICAN stopped" or "PELICAN cleanup pending")
        if gui then pcall(function() gui.Enabled = true end) end
        if panel then pcall(function() panel.Visible = true end) end
    end
    return cleaned
end

local function fail(kind, message)
    lastError = kind .. ": " .. bounded(message)
    session.State = "ERROR"
    record(kind, message)
    stopInternal(kind, true)
    setStatus("PELICAN " .. kind)
    if gui then pcall(function() gui.Enabled = true end) end
    if panel then pcall(function() panel.Visible = true end) end
    if details then pcall(function() details.Text = session.GetReport():sub(1, 3600) end) end
    return session
end

session.Context.RequestStop = function(reason)
    reason = reason or "USER_END"
    local cleaned = session.Stop(reason)
    if reason == "USER_END" then copyReport() end
    return cleaned
end
-- Deferred restart cannot stack controllers or erase the previous final report.
function session.Reload()
    if reloadBusy or stopRequested or session.State ~= "RUNNING" or environment[KEY] ~= session then return false end
    local schedule = task and (task.defer or task.spawn)
    if type(schedule) ~= "function" then fail("RELOAD", "Executor task scheduling unavailable"); return false end
    reloadBusy = true
    record("RELOAD", "REQUESTED")
    local cleaned = stopInternal("RELOAD", true)
    environment.PELICAN_PREVIOUS_LOADER_REPORT = session.GetReport()
    if not cleaned then fail("RELOAD_CLEANUP", "Cleanup not confirmed; replacement blocked"); return false end
    session.State = "RELOADING"
    setStatus("PELICAN reloading")
    if gui then pcall(function() gui.Enabled = true end) end
    local scheduled, schedulingError = pcall(schedule, function()
        if reloadCancelled or environment[KEY] ~= session then return end
        local nextLoader = runLoader
        if sources == nil then
            local fetched, text = pcall(function() return game:HttpGet(baseUrl .. "/" .. session.Context.LoaderRef .. "/loader.lua", true) end)
            if reloadCancelled or environment[KEY] ~= session then return end
            if not fetched or type(text) ~= "string" or text == "" then fail("RELOAD_FETCH", fetched and "Empty loader source" or text); return end
            local compiled, chunk, problem = pcall(loadstring, text, "@reload/loader.lua")
            if not compiled or type(chunk) ~= "function" then fail("RELOAD_COMPILE", compiled and problem or chunk); return end
            nextLoader = chunk
        end
        if reloadCancelled or environment[KEY] ~= session then return end
        local restarted, replacement = pcall(nextLoader, options)
        if not restarted or type(replacement) ~= "table" or environment[KEY] ~= replacement then
            buildUI(players and players.LocalPlayer)
            fail("RELOAD_INIT", restarted and "Loader did not return the owned replacement session" or replacement)
            return
        end
        session.Replacement = replacement
    end)
    if not scheduled then fail("RELOAD_SCHEDULE", schedulingError); return false end
    return true
end
session.Context.RequestReload = session.Reload

session.Context.IsCancelled = function() return stopRequested end
session.Context.ReportRuntimeError = function(message)
    -- Async module tasks must call this explicitly; the loader's init pcall
    -- cannot catch errors from separate threads or event callbacks.
    if cleanupComplete then return false end
    if handlingRuntimeError then
        -- A controller's cleanup can itself report an error. Keep that receipt
        -- without recursively entering Stop and its rollback stack.
        record("RUNTIME_DURING_CLEANUP", message)
        return false
    end
    handlingRuntimeError = true
    local ok, problem = pcall(fail, "RUNTIME", message)
    handlingRuntimeError = false
    if not ok then error(problem, 0) end
    return true
end
session.Context.RegisterCleanup = function(callback)
    if type(callback) ~= "function" then error("cleanup must be a function", 2) end
    cleanupRegistered = true
    if stopRequested then
        local ok, result = pcall(callback, "CANCELLED_INITIALIZATION")
        if not ok or result ~= true then cleanupHooks[#cleanupHooks + 1] = callback end
        return ok and result == true
    end
    cleanupHooks[#cleanupHooks + 1] = callback
    return true
end

local serviceOK, serviceResult = pcall(function() return game:GetService("Players") end)
if serviceOK then players = serviceResult end

-- Cleanup must be positively acknowledged before replacing session ownership.
local previous = environment[KEY]
if previous ~= nil then
    if type(previous) ~= "table" or type(previous.Stop) ~= "function" then
        return fail("RESTART", "Existing namespaced session has no Stop controller; refusing to stack")
    end
    local ok, clean = pcall(previous.Stop, "REEXECUTE")
    if not ok or clean ~= true then
        return fail("RESTART", ok and "Previous cleanup not confirmed; reload blocked" or clean)
    end
end
environment[KEY] = session

if type(options) ~= "table" then return fail("CONFIG", "Loader options must be a table") end
local uiOK, uiOptions = pcall(PelicanUI.Validate, options.UI)
if not uiOK then return fail('CONFIG', uiOptions) end
session.Context.UI = uiOptions
local inputOK, input = pcall(function() return game:GetService('UserInputService') end)
session.Context.Platform = inputOK and PelicanUI.Detect(input, uiOptions.Platform) or {Mode = 'Unknown'}
sources = options.Sources
if sources ~= nil and type(sources) ~= "table" then return fail("CONFIG", "Sources must be a path-to-source table") end
if sources ~= nil then sourceMode = "BUNDLED" end
ref, baseUrl = options.Ref or manifest.DefaultRef, options.BaseUrl or manifest.BaseUrl
if type(ref) ~= "string" or ref == "" or ref:find("[?#\\%s]") or ref:sub(1, 1) == "/" or ref:sub(-1) == "/" then
    return fail("CONFIG", "Ref must be a nonempty Git ref or commit")
end
for segment in ref:gmatch("[^/]+") do
    if segment == "." or segment == ".." then return fail("CONFIG", "Ref contains a traversal segment") end
end
if type(baseUrl) ~= "string" or not baseUrl:match("^https://[^/%s]+/.+") or baseUrl:find("[?#\\%s]") then
    return fail("CONFIG", "BaseUrl must be an HTTPS repository root without query, fragment, or credentials")
end
if baseUrl:match("^https://[^/]*@") then return fail("CONFIG", "Credentials cannot be embedded in BaseUrl") end
baseUrl = baseUrl:gsub("/+$", "")
local timeout = options.ReadyTimeout or 20
if type(timeout) ~= "number" or timeout ~= timeout or timeout < 0 or timeout > 60 then
    return fail("CONFIG", "ReadyTimeout must be 0 to 60 seconds")
end
session.Context.Ref, session.Context.BaseUrl = ref, baseUrl
session.Context.LoaderVersion = manifest.LoaderVersion
session.Context.SourceMode = sourceMode
session.Context.Sources = sources
session.Context.LoaderBaseUrl = baseUrl
local loaderRef = options.LoaderRef or 'main'
if type(loaderRef) ~= 'string' or not loaderRef:match('^[%w_%.%-]+$') or loaderRef == '.' or loaderRef == '..' then return fail('CONFIG', 'Invalid LoaderRef') end
session.Context.LoaderRef = loaderRef
if options.Threshold ~= nil and type(options.Threshold) ~= "table" then return fail("CONFIG", "Threshold options must be a table") end
if options.ThresholdResume ~= nil and type(options.ThresholdResume) ~= "table" then return fail("CONFIG", "ThresholdResume must be a table") end
if options.FF3 ~= nil and type(options.FF3) ~= "table" then return fail("CONFIG", "FF3 options must be a table") end
session.Context.FF3Options = options.FF3 or {}
session.Context.ThresholdOptions = options.Threshold or {}
session.Context.ThresholdResume = options.ThresholdResume

local started = os.clock()
while not stopRequested do
    local loadedOK, loaded = pcall(function() return game:IsLoaded() end)
    if not loadedOK then return fail("READY", loaded) end
    if loaded and players and players.LocalPlayer then break end
    if os.clock() - started >= timeout then return fail("READY", "Roblox or LocalPlayer not ready within bounded wait") end
    if not task or type(task.wait) ~= "function" then return fail("READY", "task.wait unavailable") end
    task.wait(0.1)
    if players then buildUI(players.LocalPlayer) end
end
if stopRequested then return session end
buildUI(players.LocalPlayer)
local idsOK, idsError = pcall(function()
    placeId, gameId = tonumber(game.PlaceId), tonumber(game.GameId)
end)
if not idsOK then return fail("ROUTE", idsError) end
if not placeId or not gameId then return fail("ROUTE", "Runtime game/place identifiers are not numeric") end
route = manifest.Places[placeId]
if not route then
    session.State = "UNSUPPORTED"
    record("UNSUPPORTED", "Explicit place route not supplied; no module fetched")
    stopInternal("UNSUPPORTED", true)
    setStatus("PELICAN unsupported")
    return session
end
if route.Game == "FF3" and gameId ~= manifest.ObservedFF3Universe then
    -- Historical universe is logged, never a substitute for exact-place routing.
    record("UNIVERSE_DIFFERENCE", "Observed FF3 universe differs from supplied report")
end
ref = options.Ref or route.Ref or manifest.DefaultRef
session.Context.Ref = ref
moduleVersion = route.Version
moduleUrl = sources ~= nil and ("bundled:" .. route.Path) or (baseUrl .. "/" .. ref .. "/" .. route.Path)
session.Context.PlaceId, session.Context.GameId = placeId, gameId
session.Context.RouteName, session.Context.ModulePath = route.Name, route.Path
session.Context.ModuleVersion, session.Context.Policy = route.Version, route.Policy
record("ROUTE", route.Name .. "|" .. route.Path .. "|" .. route.Version)

session.State = "FETCH"
setStatus("PELICAN fetch")
local fetchOK, source = pcall(function()
    if sources ~= nil then return sources[route.Path] end
    return game:HttpGet(moduleUrl)
end)
if stopRequested then return session end
if not fetchOK then return fail("FETCH", source) end
if type(source) ~= "string" or source == "" then return fail("FETCH", "Selected module source missing, empty, or nontext") end
if type(loadstring) ~= "function" then return fail("COMPILE", "Executor loadstring unavailable") end
session.State = "COMPILE"
local compileOK, chunk, compileError = pcall(loadstring, source, "@" .. route.Path)
if not compileOK then return fail("COMPILE", chunk) end
if type(chunk) ~= "function" then return fail("COMPILE", compileError or "No compiled function returned") end
if stopRequested then return session end

session.State, initActive, initializationStarted = "INIT", true, true
local initOK, result = pcall(chunk, session.Context)
initActive = false
if type(result) == "table" then controller = result end
if not initOK then return fail("INIT", result) end
if stopRequested then
    -- Cancellation or async failure during initialization must clean the returned
    -- controller rather than leaving a late-created module running.
    stopInternal("CANCELLED_INITIALIZATION", session.State == "ERROR")
    return session
end
if not controller or type(controller.Stop) ~= "function" or type(controller.GetReport) ~= "function" then
    return fail("CONTROLLER", "Module must return Stop(reason) and GetReport() functions")
end
if controller.Version ~= route.Version then
    return fail("CONTROLLER", "Module version mismatch: expected " .. route.Version .. ", received " .. bounded(controller.Version))
end
local stopped = controller.IsStopped
if type(stopped) == "function" then
    local stoppedOK, stoppedResult = pcall(stopped)
    if not stoppedOK then return fail("CONTROLLER", "IsStopped check failed: " .. bounded(stoppedResult)) end
    stopped = stoppedResult
end
if stopped == true then return fail("CONTROLLER", "Module returned an already stopped controller") end
session.State = "RUNNING"
record("INIT_OK", "Controller returned; this does not verify gameplay behavior")
if gui then pcall(function() gui.Enabled = false end) end
return session

end
return runLoader(...)
