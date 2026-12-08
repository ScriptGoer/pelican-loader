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
-- Read-only FF3 teammate/stat GUI recorder. No remote invokes, UI activation,
-- blacklist decisions, server leaving or executor startup installation.
local options=... or {}
assert(type(options)=='table','Recorder options must be a table')
local Players,Run=game:GetService('Players'),game:GetService('RunService')
local me=Players.LocalPlayer
assert(me and game.PlaceId==82866880824588,'FF3 live place required')
local env=type(getgenv)=='function' and getgenv() or _G
local KEY='PELICAN_FF3_STATS_RECORDER'
if env[KEY] then assert(type(env[KEY].Stop)=='function' and env[KEY].Stop('REPLACED')==true,'Previous recorder cleanup unconfirmed') end
local pg=assert(me:FindFirstChild('PlayerGui'),'PlayerGui required')
local coreOK,core=pcall(function() return game:GetService('CoreGui') end)
if not coreOK then core=nil end
local duration=options.Duration or 90
assert(type(duration)=='number' and duration>=5 and duration<=300,'Duration must be 5 to 300 seconds')
local controller={Version='PELICAN_FF3_STATS_RECORDER_V1',IsStopped=false}
local dataConnections,uiConnections={},{}
local started,lastWork,nextSnapshot=os.clock(),-math.huge,0
local endedAt
local recording,clean,gui,caption,panel,box,pageLabel=true,false
local rows,totalChars,snapshots={},0,0
local queue,index,visited={},1,0
local texts=setmetatable({}, {__mode='k'})
local images=setmetatable({}, {__mode='k'})
local yunaRoots=setmetatable({}, {__mode='k'})
local candidateCount,capped,lastSignature=0,false,nil
local scanComplete,copyResult,fileResult,fatal=false,'NOT_REQUESTED','NOT_REQUESTED','NONE'
local reportPage=1
local function text(v,n) return tostring(v):gsub('[\r\n|]',' '):sub(1,n or 180) end
local function add(kind,value)
    local line=kind..'|'..text(value,1600)
    if totalChars+#line>180000 then capped=true;return end
    rows[#rows+1]=line;totalChars=totalChars+#line+1
end
local function path(o)
    local names={}
    for _=1,14 do if not o then break end;table.insert(names,1,text(o.Name,60));o=o.Parent end
    return table.concat(names,'.'):sub(-350)
end
local function visible(o)
    if not o.Parent or not(o:IsDescendantOf(pg) or core and o:IsDescendantOf(core)) then return false end
    for _=1,20 do
        if not o then return true end
        if o:IsA('GuiObject') and not o.Visible or o:IsA('LayerCollector') and not o.Enabled then return false end
        o=o.Parent
    end
    return false
end
local function screenRoot(o)
    for _=1,20 do if not o then return end;if o:IsA('ScreenGui') then return o end;o=o.Parent end
end
local function normalized(value) return value:gsub('<[^>]*>',''):gsub('^%s+',''):gsub('%s+$',''):gsub('^@',''):lower() end
local function scope(o)
    local at=o.Parent
    for _=1,12 do
        if not at or at==pg or at==core then break end
        local name=at.Name:lower()
        if name:find('chat',1,true) then return end
        if name:find('stat',1,true) or name:find('profile',1,true) or name:find('career',1,true) then return at end
        at=at.Parent
    end
end
function controller.GetReport()
    local head={controller.Version,'STATE|'..(recording and 'RECORDING' or controller.IsStopped and 'STOPPED' or 'FINISHED'),
        'PLACE|'..tostring(game.PlaceId),'JOB|'..text(game.JobId or 'UNAVAILABLE'),
        'CAPTURE_SECONDS|'..string.format('%.2f',(endedAt or os.clock())-started),'SNAPSHOTS|'..snapshots,
        'SCAN_VISITED|'..visited,'SCAN_COMPLETE|'..tostring(scanComplete),'CAPPED|'..tostring(capped),
        'COPY_RESULT|'..copyResult,'FILE_RESULT|'..fileResult,'FATAL_ERROR|'..fatal,
        'MATCH_POLICY|EXACT_CURRENT_TEAM_USERNAME_ONLY; DISPLAY_NAMES_NOT_IDENTITY',
        'STAT_SCHEMA|UNVERIFIED; RAW_LABELS_AND_VALUES_ONLY',
        'CONSISTENCY|REPEATED_SNAPSHOTS_ARE_NOT_SEPARATE_MATCHES',
        'ACTIONS|NO_BLACKLIST; NO_LEAVE; NO_BUTTON_ACTIVATION; NO_REMOTE_REQUEST',
        'CLEANUP_CONFIRMED|'..tostring(clean)}
    for _,r in ipairs(rows) do head[#head+1]=r end
    return table.concat(head,'\n')
end
local function save(copy)
    env.PELICAN_FF3_STATS_REPORT=controller.GetReport()
    if type(writefile)=='function' then
        local ok=pcall(writefile,'PELICAN_FF3_STATS_REPORT.txt',controller.GetReport())
        fileResult=ok and 'API_ACCEPTED' or 'WRITE_FAILED'
    else fileResult='UNAVAILABLE' end
    if copy then
        if type(setclipboard)=='function' then local ok=pcall(setclipboard,controller.GetReport());copyResult=ok and 'API_ACCEPTED_NO_READBACK' or 'FAILED'
        else copyResult='UNAVAILABLE' end
    end
    env.PELICAN_FF3_STATS_REPORT=controller.GetReport()
end
local function disconnect(list)
    local remaining={}
    for _,c in ipairs(list) do local ok=pcall(function() c:Disconnect() end);if not ok then remaining[#remaining+1]=c end end
    return remaining
end
local function finish(reason)
    if recording then recording=false;endedAt=os.clock();add('FINISH',reason) end
    dataConnections=disconnect(dataConnections)
    if caption then caption.Text='STATS COPY' end
    save(true)
end
function controller.Stop(reason)
    if clean then return true end
    finish(reason or 'USER_END')
    uiConnections=disconnect(uiConnections)
    if gui then local ok=pcall(function() gui:Destroy() end);if ok then gui=nil end end
    clean=#dataConnections==0 and #uiConnections==0 and gui==nil
    controller.IsStopped=true;save(true)
    if clean and env[KEY]==controller then env[KEY]=nil end
    return clean
end
local function scan()
    if index>#queue then
        queue={pg};if core then queue[#queue+1]=core end
        index=1;visited=0;scanComplete=false
    end
    local deadline=os.clock()+.001
    local work=0
    while index<=#queue and work<96 and os.clock()<deadline do
        local o=queue[index];queue[index]=false;index=index+1;work=work+1;visited=visited+1
        if visited>20000 then capped=true;index=#queue+1;break end
        if o and (o==pg or o==core or o.Parent) and not(gui and (o==gui or o:IsDescendantOf(gui))) then
            if o:IsA('TextLabel') or o:IsA('TextButton') then
                local label=normalized(o.Text)
                local root=screenRoot(o)
                if root and (label:find('yuna',1,true) or root.Name:lower():find('yuna',1,true)) then yunaRoots[root]=true end
                local relevant=scope(o) or label=='disconnect' or label=='qb aimbot' or label=='auto throw type'
                if relevant and not texts[o] then
                    if candidateCount>=512 then
                        for old in pairs(texts) do if not old.Parent then texts[old]=nil;candidateCount=candidateCount-1 end end
                    end
                    if candidateCount<512 then texts[o]=true;candidateCount=candidateCount+1 else capped=true end
                end
            elseif o:IsA('ImageButton') and yunaRoots[screenRoot(o)] then
                images[o]=true
            end
            local children=o:GetChildren()
            if #children>4096 or #queue+#children>20000 then capped=true else for _,child in ipairs(children) do queue[#queue+1]=child end end
        end
    end
    scanComplete=index>#queue
end
local function snapshot()
    local roster,byName,byDisplay={}, {},{}
    for _,p in ipairs(Players:GetPlayers()) do
        if #roster>=64 then capped=true;break end
        if p~=me and me.Team and not me.Neutral and not p.Neutral and p.Team==me.Team then
            roster[#roster+1]=p;byName[p.Name:lower()]=p
            local key=(p.DisplayName or p.Name):lower();byDisplay[key]=byDisplay[key] or {};table.insert(byDisplay[key],p)
        end
    end
    table.sort(roster,function(a,b) return a.Name<b.Name end)
    local data={}
    local function item(k,v) data[#data+1]=k..'|'..text(v,1500) end
    for _,p in ipairs(roster) do
        item('TEAMMATE',tostring(p.UserId)..' '..p.Name..' display='..(p.DisplayName or p.Name))
        local folder=p:FindFirstChild('leaderstats')
        if folder then
            for i,value in ipairs(folder:GetChildren()) do
                if i>64 then capped=true;break end
                if value:IsA('NumberValue') or value:IsA('IntValue') or value:IsA('StringValue') then
                    item('LEADERSTAT',tostring(p.UserId)..' '..p.Name..' '..path(value)..' class='..value.ClassName..' raw='..text(value.Value,100))
                end
            end
        end
    end
    for o in pairs(texts) do
        if visible(o) then
            local raw=text(o.Text,300);local key=normalized(raw);local owner=byName[key];local container=scope(o)
            if container then
                item('GUI_STAT_TEXT',path(container)..' node='..path(o)..' raw='..raw)
                if owner then item('USERNAME_MATCH','userId='..tostring(owner.UserId)..' username='..owner.Name..' scope='..path(container)..' node='..path(o))
                elseif byDisplay[key] then item('DISPLAY_ONLY_UNASSIGNED','text='..raw..' matches='..#byDisplay[key]..' scope='..path(container)) end
            end
            local lower=raw:lower()
            if lower=='disconnect' or lower=='qb aimbot' or lower=='auto throw type' then item('STARTUP_CONTROL_TEXT',path(o)..' raw='..raw..' class='..o.ClassName) end
        end
    end
    local imageCount=0
    for o in pairs(images) do
        if visible(o) and yunaRoots[screenRoot(o)] then
            imageCount=imageCount+1;if imageCount>96 then capped=true;break end
            local asset=type(o.Image)=='string' and o.Image:match('^rbxassetid://%d+$') or 'NON_ASSET_URL'
            item('YUNA_IMAGE_BUTTON',path(o)..' asset='..asset..' x='..text(o.AbsolutePosition.X,20)..' y='..text(o.AbsolutePosition.Y,20))
        end
    end
    table.sort(data)
    local signature=table.concat(data,'\n')
    if signature~=lastSignature then
        snapshots=snapshots+1;add('SNAPSHOT',snapshots..' t='..string.format('%.2f',os.clock()-started))
        for _,line in ipairs(data) do local kind,value=line:match('^([^|]+)|(.*)$');add(kind,value) end
        lastSignature=signature;save(false)
    end
end
local function connect(list,signal,fn) local c=signal:Connect(fn);list[#list+1]=c;return c end
local function render()
    if not box then return end
    local report=controller.GetReport();local pages=math.max(1,math.ceil(#report/5000));reportPage=math.max(1,math.min(pages,reportPage))
    box.Text=report:sub((reportPage-1)*5000+1,reportPage*5000);pageLabel.Text=reportPage..'/'..pages
end
local ok,problem=pcall(function()
    gui=Instance.new('ScreenGui');gui.Name='PELICAN_FF3_STATS_RECORDER_V1';gui.ResetOnSpawn=false;gui.DisplayOrder=1001;gui.Parent=pg
    local function button(label,x,width)
        local b=Instance.new('TextButton');b.Text=label;b.Size=UDim2.fromOffset(width,20);b.Position=UDim2.fromOffset(x,164)
        b.TextSize=10;b.Font=Enum.Font.GothamMedium;b.BackgroundColor3=Color3.fromRGB(27,37,34);b.TextColor3=Color3.new(1,1,1);b.Parent=gui;return b
    end
    caption=button('STATS REC',8,88);local view=button('VIEW',98,40);local stop=button('X',140,20)
    panel=Instance.new('Frame');panel.Size=UDim2.fromOffset(288,202);panel.Position=UDim2.fromOffset(8,188);panel.Parent=gui;panel.Visible=false
    box=Instance.new('TextBox');box.Size=UDim2.fromOffset(280,168);box.Position=UDim2.fromOffset(4,4);box.TextSize=10;box.MultiLine=true;box.TextEditable=false;box.ClearTextOnFocus=false;box.TextWrapped=true;box.Parent=panel
    pageLabel=Instance.new('TextLabel');pageLabel.Size=UDim2.fromOffset(80,20);pageLabel.Position=UDim2.fromOffset(100,176);pageLabel.Parent=panel
    local prev,nextPage=button('<',8,36),button('>',48,36);prev.Parent=panel;nextPage.Parent=panel;prev.Position=UDim2.fromOffset(8,176);nextPage.Position=UDim2.fromOffset(48,176)
    connect(uiConnections,prev.Activated,function() reportPage=reportPage-1;render() end)
    connect(uiConnections,nextPage.Activated,function() reportPage=reportPage+1;render() end)
    connect(uiConnections,view.Activated,function() panel.Visible=not panel.Visible;render() end)
    connect(uiConnections,caption.Activated,function() save(true);render() end)
    connect(uiConnections,stop.Activated,function() controller.Stop('USER_END') end)
    if me.OnTeleport then connect(dataConnections,me.OnTeleport,function() controller.Stop('TELEPORT') end) end
    connect(dataConnections,Run.Heartbeat,function()
        if not recording then return end
        local now=os.clock();if now-lastWork<.2 then return end;lastWork=now
        local worked,err=pcall(function()
            scan()
            if now>=nextSnapshot then nextSnapshot=now+5;snapshot() end
            if now-started>=duration or capped and totalChars>=179000 then finish('CAPTURE_COMPLETE');render() end
        end)
        if not worked then fatal=text(err);finish('RUNTIME_ERROR');panel.Visible=true;render() end
    end)
end)
if not ok then fatal=text(problem);controller.Stop('STARTUP_ERROR');error(problem) end
env[KEY]=controller
add('START','Open teammate Receiver/Corner stats; GUI stays untouched; save before leaving Roblox')
-- Shared native UI lifecycle; destroying the owning GUI disconnects all UI input.
controller.UI = PelicanUI.Attach(controller, gui, {Context = nil, Title = 'Stats Recorder', })
return controller
