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
-- PELICAN Yuna GUI interaction recorder. Observes only; no input simulation,
-- callback invocation, remote requests, hooks, keylogging or TextBox values.
local options=... or {}
assert(type(options)=='table','Recorder options must be a table')
local Players,Run,Input=game:GetService('Players'),game:GetService('RunService'),game:GetService('UserInputService')
local me=assert(Players.LocalPlayer,'LocalPlayer required')
assert(game.PlaceId==82866880824588,'Observed FF3 live place required')
local pg=assert(me:FindFirstChildOfClass('PlayerGui'),'PlayerGui required')
local env=type(getgenv)=='function' and getgenv() or _G
local KEY='PELICAN_YUNA_GUI_RECORDER'
if env[KEY] then assert(type(env[KEY].Stop)=='function' and env[KEY].Stop('REPLACED')==true,'Previous recorder cleanup unconfirmed') end
local duration,waitTimeout=options.Duration or 180,options.WaitTimeout or 180
assert(type(duration)=='number' and duration>=5 and duration<=600,'Duration must be 5 to 600 seconds')
assert(type(waitTimeout)=='number' and waitTimeout>=5 and waitTimeout<=600,'WaitTimeout must be 5 to 600 seconds')
local controller={Version='PELICAN_YUNA_GUI_RECORDER_V2',IsStopped=false}
local started,endedAt,captureStart=os.clock()
local recording,clean,picking=true,false,false
local selected,generation,quietSince=nil,0,started
local dataConnections,uiConnections,rootConnections={}, {},{}
local buttonGroups,nodeIds={},setmetatable({}, {__mode='k'})
local lastProperties={}
local boundCount,events,nodes,roots=0,{}, {},{}
local pending,gestures,recentGestures={},{},{}
local queue,index,scanSeen={},1,{}
local containers,capabilities={},{}
local core,hidden,candidate,outline,pickButton
local hitCapabilities={}
local inset='UNAVAILABLE'
pcall(function() local point=game:GetService('GuiService'):GetGuiInset();inset=point.X..','..point.Y end)
local discoveryCapped=false
local gui,status,panel,box,pageLabel
local page,sequence,lastScan,lastSave,lastPrune=1,0,-math.huge,-math.huge,-math.huge
local dirty,readyHint,fatal,finishReason=true,false,'NONE','NONE'
local pickMisses=0
local copyResult,fileResult,jsonResult='NOT_REQUESTED','NOT_REQUESTED','NOT_REQUESTED'
local finish,save,snapshot,selectRoot,render
local function safe(v,n) return tostring(v):gsub('[\r\n|]',' '):sub(1,n or 140) end
local function is(o,k) return typeof(o)=='Instance' and o:IsA(k) end
local function sensitive(o)
    for _=1,6 do
        if not o then break end
        local name=o.Name:lower()
        for _,word in ipairs({'password','token','secret','license','authentication','keyinput','keybox'}) do
            if name:find(word,1,true) then return true end
        end
        o=o.Parent
    end
    return false
end
local function label(o)
    if is(o,'TextBox') or sensitive(o) then return '[REDACTED]' end
    if is(o,'TextLabel') or is(o,'TextButton') then
        local value=o.Text:gsub('<[^>]*>','')
        local lower=value:lower()
        if lower:find('license key',1,true) or lower:find('password',1,true) or lower:find('access token',1,true) then return '[REDACTED]' end
        return safe(value,100)
    end
end
local function own(o) return gui and (o==gui or o:IsDescendantOf(gui)) end
local function rootOf(o)
    for _=1,32 do if not o then return end;if is(o,'ScreenGui') then return o end;o=o.Parent end
end
local function gameMenu(root)
    if not root or not root:IsDescendantOf(pg) or root.Name~='LoadingScreen' then return false end
    local frame=root:FindFirstChild('Frame')
    return frame and frame:FindFirstChild('Play') and frame:FindFirstChild('Practice') and frame:FindFirstChild('Pro')
end
local function visible(o)
    if not o or not o.Parent then return false end
    for _=1,32 do
        if not o then return true end
        if is(o,'GuiObject') and not o.Visible or is(o,'LayerCollector') and not o.Enabled then return false end
        o=o.Parent
    end
    return false
end
local function belongs(o) return selected and o and (o==selected or o:IsDescendantOf(selected)) end
local function disconnect(list)
    local remaining={}
    for _,c in ipairs(list) do if not pcall(function() c:Disconnect() end) then remaining[#remaining+1]=c end end
    return remaining
end
local function node(o)
    if not o or not belongs(o) then return end
    if nodeIds[o] then return nodeIds[o] end
    if #nodes>=1500 then error('CONTROL_ID_LIMIT') end
    local path,at={},o
    for _=1,24 do
        if at==selected then break end
        local parent=at.Parent;if not parent then return end
        local ordinal,total=0,0
        for _,sibling in ipairs(parent:GetChildren()) do
            if sibling.Name==at.Name and sibling.ClassName==at.ClassName then
                total=total+1;if sibling==at then ordinal=total end
            end
        end
        table.insert(path,1,{name=at.Name:sub(1,256),nameTruncated=#at.Name>256,class=at.ClassName,index=ordinal,count=total})
        at=parent
    end
    if at~=selected then error('CONTROL_PATH_DEPTH_LIMIT') end
    local id=#nodes+1
    local item={id=id,generation=generation,class=o.ClassName,name=safe(o.Name,80),path=path,label=label(o)}
    if is(o,'ImageButton') or is(o,'ImageLabel') then item.image=type(o.Image)=='string' and o.Image:match('^rbxassetid://%d+$') or 'NON_ASSET_URL' end
    nodes[id]=item;nodeIds[o]=id;dirty=true;return id
end
local function event(kind,value)
    if not recording then return end
    if #events>=500 then error('EVENT_LIMIT') end
    sequence=sequence+1
    value=value or {};value.seq=sequence;value.kind=kind;value.t=math.floor((os.clock()-started)*1000+.5)/1000;value.generation=generation
    events[#events+1]=value;dirty=true;return value
end
local function color(c) return c and string.format('%.3f,%.3f,%.3f',c.R,c.G,c.B) end
local function dimensions(v)
    return {xs=v.X.Scale,xo=v.X.Offset,ys=v.Y.Scale,yo=v.Y.Offset}
end
local function properties(o)
    local p={}
    if is(o,'GuiObject') then
        p.visible=o.Visible;p.background=color(o.BackgroundColor3);p.backgroundTransparency=o.BackgroundTransparency
        p.position=dimensions(o.Position);p.size=dimensions(o.Size);p.rotation=o.Rotation
    end
    if is(o,'TextLabel') or is(o,'TextButton') then p.text=label(o);p.textColor=color(o.TextColor3) end
    if is(o,'ImageLabel') or is(o,'ImageButton') then
        p.image=type(o.Image)=='string' and o.Image:match('^rbxassetid://%d+$') or 'NON_ASSET_URL';p.imageColor=color(o.ImageColor3)
    end
    if is(o,'UIStroke') then p.color=color(o.Color);p.enabled=o.Enabled end
    return p
end
local function propertySignature(p)
    local values={}
    for _,key in ipairs({'visible','text','background','backgroundTransparency','textColor','image','imageColor','color','enabled','rotation'}) do
        values[#values+1]=key..'='..tostring(p[key])
    end
    for _,key in ipairs({'position','size'}) do
        local v=p[key];if v then values[#values+1]=key..'='..v.xs..','..v.xo..','..v.ys..','..v.yo end
    end
    return table.concat(values,';')
end
snapshot=function(target,phase,action)
    if not recording or not belongs(target) then return end
    -- Local control neighbourhood only; never dump a whole Yuna page or any
    -- TextBox value. Layout/style observations are evidence, not toggle truth.
    local scope=target
    for _=1,3 do
        if not scope.Parent or scope.Parent==selected then break end
        scope=scope.Parent
        local hasLabel=false
        for _,sibling in ipairs(scope:GetChildren()) do if is(sibling,'TextLabel') or is(sibling,'TextButton') then hasLabel=true;break end end
        if hasLabel then break end
    end
    local work={scope};local at,states=1,{}
    while at<=#work and at<=24 do
        local o=work[at];at=at+1
        if belongs(o) and not is(o,'TextBox') then
            if is(o,'GuiObject') or is(o,'UIStroke') then
                local id,p=node(o),properties(o);local signature=propertySignature(p)
                if lastProperties[id]~=signature then lastProperties[id]=signature;states[#states+1]={id=id,props=p} end
            end
            local children=o:GetChildren()
            for _,child in ipairs(children) do if #work<24 then work[#work+1]=child end end
        end
    end
    event('STATE',{action=action,phase=phase,target=node(target),nodes=states,truncated=#work>=24})
end
local function later(target,action)
    for _,p in ipairs(pending) do if p.action==action then p.target=target;p.at=os.clock();p.step=1;return end end
    if #pending>=12 then table.remove(pending,1) end
    pending[#pending+1]={target=target,action=action,at=os.clock(),step=1}
end
local function connect(list,signal,fn)
    local c=signal:Connect(function(...)
        if not recording and list~=uiConnections then return end
        local ok,err=pcall(fn,...)
        if not ok then fatal=safe(err,350);if finish then finish('RUNTIME_ERROR') end end
    end)
    list[#list+1]=c;return c
end
local function observeButton(button)
    if buttonGroups[button] or not belongs(button) then return end
    if boundCount>=512 then error('BUTTON_LISTENER_LIMIT') end
    local group={};buttonGroups[button]=group;boundCount=boundCount+1
    node(button)
    local function clicked(kind)
        if not recording or not belongs(button) or not visible(button) then return end
        local action
        for _,g in pairs(gestures) do if g.target==button or g.target:IsDescendantOf(button) then action=g.action end end
        if not action then for i=#recentGestures,1,-1 do
            local g=recentGestures[i]
            if os.clock()-g.last<=.5 and (g.target==button or g.target:IsDescendantOf(button)) then action=g.action;break end
        end end
        local e=event(kind,{target=node(button),action=action})
        if not action then snapshot(button,'SIGNAL_OBSERVED',e.seq) end
        later(button,action or e.seq)
    end
    connect(group,button.Activated,function() clicked('GUI_ACTIVATED') end)
    connect(group,button.MouseButton1Click,function() clicked('MOUSE1_CLICK') end)
end
local function enqueue(o)
    if scanSeen[o] then return end
    if #queue>=8000 then
        if selected then error('SCAN_QUEUE_LIMIT') end
        discoveryCapped=true;return
    end
    scanSeen[o]=true;queue[#queue+1]=o
end
local function clearBindings()
    rootConnections=disconnect(rootConnections)
    for o,group in pairs(buttonGroups) do
        local remaining=disconnect(group)
        if #remaining==0 then buttonGroups[o]=nil;boundCount=boundCount-1 else buttonGroups[o]=remaining end
    end
    return #rootConnections==0 and boundCount==0
end
selectRoot=function(root,source)
    assert(is(root,'ScreenGui') and root.Parent and not own(root),'Select a live Yuna ScreenGui')
    assert(not gameMenu(root),'FF3 LoadingScreen is game UI, not Yuna')
    candidate=nil;if outline then outline.Visible=false end;if pickButton then pickButton.Text='PICK' end
    if selected==root then picking=false;return true end
    assert(clearBindings(),'Old Yuna observer cleanup unconfirmed')
    selected=root;generation=generation+1;quietSince=os.clock();readyHint=false;picking=false
    captureStart=captureStart or os.clock()
    roots[#roots+1]={generation=generation,name=safe(root.Name,100),class=root.ClassName,source=source,parentClass=root.Parent.ClassName,
        ignoreGuiInset=root.IgnoreGuiInset,displayOrder=root.DisplayOrder}
    nodeIds=setmetatable({}, {__mode='k'});pending={};gestures={};recentGestures={};queue={};index=1;scanSeen={}
    event('ROOT_SELECTED',{source=source,name=safe(root.Name,100)})
    enqueue(root)
    connect(rootConnections,root.DescendantAdded,function(o) quietSince=os.clock();readyHint=false;enqueue(o) end)
    return true
end
local function addContainer(o,name)
    if not is(o,'Instance') then capabilities[#capabilities+1]=name..'=UNAVAILABLE';return end
    for _,existing in ipairs(containers) do if existing==o then return end end
    containers[#containers+1]=o;capabilities[#capabilities+1]=name..'='..o.ClassName
end
addContainer(pg,'PlayerGui')
local coreOK,coreValue=pcall(function() return game:GetService('CoreGui') end);if coreOK then core=coreValue;addContainer(core,'CoreGui') end
if type(gethui)=='function' then local ok,value=pcall(gethui);if ok and is(value,'Instance') then hidden=value;addContainer(value,'gethui') else capabilities[#capabilities+1]='gethui=FAILED' end
else capabilities[#capabilities+1]='gethui=UNAVAILABLE' end
local function layer(root)
    if hidden and (root==hidden or root:IsDescendantOf(hidden)) then return 3,'EXECUTOR_UI' end
    if core and root:IsDescendantOf(core) then return 2,'CORE_GUI' end
    if root:IsDescendantOf(pg) then return 1,'PLAYER_GUI' end
    return 0,'OTHER'
end
local function hit(input)
    local candidates,seen={},{}
    local point=input.Position
    local supported=0
    for i,container in ipairs(containers) do
        local ok,result=false,'DISCOVERY_ONLY_CONTAINER'
        if not is(container,'Folder') then ok,result=pcall(function() return container:GetGuiObjectsAtPosition(point.X,point.Y) end) end
        if ok and type(result)=='table' then
            hitCapabilities[i]=container.ClassName..'=OK; hits='..#result
            supported=supported+1
            for rank,o in ipairs(result) do
                if not seen[o] and is(o,'GuiObject') and visible(o) then
                    seen[o]=true;local root=rootOf(o)
                    if root then
                        local tier,scope=layer(root)
                        candidates[#candidates+1]={object=o,tier=tier,scope=scope,rank=rank,api=i}
                    end
                end
            end
        elseif result=='DISCOVERY_ONLY_CONTAINER' then hitCapabilities[i]=container.ClassName..'=DISCOVERY_ONLY; use ancestor hit API'
        else hitCapabilities[i]=container.ClassName..'=FAILED; '..safe(result,180) end
    end
    if supported==0 then error('GUI_HIT_TEST_UNAVAILABLE; cannot identify touches reliably') end
    -- CoreGui and PlayerGui display-order values are not comparable. Preserve
    -- each API's own hit order; prefer the executor's actual container, then
    -- CoreGui, before considering PlayerGui behind them.
    table.sort(candidates,function(a,b)
        if a.tier~=b.tier then return a.tier>b.tier end
        if a.api~=b.api then return a.api<b.api end
        return a.rank<b.rank
    end)
    if picking then
        local listed={}
        for _,entry in ipairs(candidates) do
            local root=rootOf(entry.object)
            if root and not own(entry.object) and not listed[root] then
                listed[root]=true
                event('PICK_HIT',{reason=entry.scope..' root='..safe(root.Name,100)..' displayOrder='..tostring(root.DisplayOrder)
                    ..' target='..entry.object.ClassName..':'..safe(entry.object.Name,80)..' label='..(label(entry.object) or '')})
            end
        end
    end
    for _,entry in ipairs(candidates) do
        if own(entry.object) then return nil,'OWN_HUD' end
        if picking and gameMenu(rootOf(entry.object)) then
            event('PICK_REJECTED',{reason='FF3_LOADING_SCREEN; not Yuna'})
            return nil,'GAME_MENU'
        end
        if picking or belongs(entry.object) then return entry.object end
        -- Another GUI is in front: do not attribute its input to Yuna below it.
        return nil,'OTHER_GUI'
    end
    return nil,'NO_HIT'
end
local function inputType(input)
    local name=tostring(input.UserInputType)
    return name:match('([^%.]+)$')
end
local function coordinates(input,target)
    local p,s=target.AbsolutePosition,target.AbsoluteSize
    return {x=math.floor(input.Position.X+.5),y=math.floor(input.Position.Y+.5),
        u=s.X>0 and (input.Position.X-p.X)/s.X or 0,v=s.Y>0 and (input.Position.Y-p.Y)/s.Y or 0}
end
local function beginInput(input)
    if not selected and not picking then return end
    local kind=inputType(input)
    if kind~='Touch' and kind~='MouseButton1' then return end
    local target,why=hit(input)
    if not target then
        if picking and why=='GAME_MENU' then
            candidate=nil;if outline then outline.Visible=false end;if pickButton then pickButton.Text='PICK' end
            status.Text='GAME UI'
        end
        if picking and why=='NO_HIT' then
            pickMisses=pickMisses+1;event('PICK_MISS',{reason='No GUI object returned at tap',point={x=math.floor(input.Position.X),y=math.floor(input.Position.Y),u=0,v=0}})
            if pickMisses>=3 then error('GUI_PICK_NO_HIT_AFTER_THREE_TAPS') end
        end
        return
    end
    if picking then
        candidate={root=rootOf(target),target=target}
        if outline then
            outline.Position=UDim2.fromOffset(target.AbsolutePosition.X,target.AbsolutePosition.Y)
            outline.Size=UDim2.fromOffset(math.max(8,target.AbsoluteSize.X),math.max(8,target.AbsoluteSize.Y));outline.Visible=true
        end
        if pickButton then pickButton.Text='USE' end
        status.Text='CHECK BOX'
        event('PICK_CANDIDATE',{reason='Confirm outlined Yuna control; root='..safe(candidate.root.Name,100)})
        return
    end
    if not belongs(target) then return end
    local count=0;for _ in pairs(gestures) do count=count+1 end;if count>=4 then return end
    local e=event('POINTER_BEGIN',{target=node(target),input=kind,point=coordinates(input,target)})
    local key=kind=='Touch' and input or 'MOUSE'
    gestures[key]={target=target,id=e.target,action=e.seq,last=os.clock(),moves=0}
    snapshot(target,'INPUT_OBSERVED',e.seq);later(target,e.seq)
end
local function moveInput(input)
    local kind=inputType(input);local key=kind=='Touch' and input or kind=='MouseMovement' and 'MOUSE'
    local g=key and gestures[key]
    if not g or not belongs(g.target) or g.moves>=20 or os.clock()-g.last<.1 then return end
    g.moves=g.moves+1;g.last=os.clock()
    event('POINTER_MOVE',{action=g.action,target=node(g.target),point=coordinates(input,g.target)})
end
local function endInput(input)
    local kind=inputType(input);local key=kind=='Touch' and input or kind=='MouseButton1' and 'MOUSE'
    local g=key and gestures[key];if not g then return end;gestures[key]=nil
    if not belongs(g.target) then event('POINTER_END',{action=g.action,target=g.id,detached=true});return end
    g.last=os.clock();recentGestures[#recentGestures+1]=g;if #recentGestures>4 then table.remove(recentGestures,1) end
    event('POINTER_END',{action=g.action,target=node(g.target),point=coordinates(input,g.target)})
    snapshot(g.target,'INPUT_ENDED',g.action);later(g.target,g.action)
end
local function pathText(item)
    local out={}
    for _,part in ipairs(item.path) do out[#out+1]=part.class..':'..safe(part.name,256)..'['..part.index..'/'..part.count..']'..(part.nameTruncated and '{TRUNCATED_NAME}' or '') end
    return table.concat(out,'/')
end
local function recordingData()
    return {schema=1,version=controller.Version,placeId=game.PlaceId,roots=roots,nodes=nodes,events=events,
        replay='NOT_IMPLEMENTED; OBSERVATION_ONLY',readiness='STRUCTURAL_QUIET_HINT_ONLY',textBoxValues='NEVER_RECORDED',states='INITIAL_THEN_CHANGED_NODES',
        hitAPIs=hitCapabilities,guiInset=inset}
end
function controller.GetRecording() return recordingData() end
function controller.GetReport()
    local rows={controller.Version,'STATE|'..(recording and 'RECORDING' or controller.IsStopped and 'STOPPED' or 'FINISHED'),
        'PLACE|'..game.PlaceId,'SECONDS|'..string.format('%.2f',(endedAt or os.clock())-started),
        'ROOT_GENERATIONS|'..generation,'EVENTS|'..#events,'CONTROLS|'..#nodes,'BOUND_BUTTONS|'..boundCount,'DISCOVERY_CAPPED|'..tostring(discoveryCapped),
        'READY_HINT|'..tostring(readyHint)..'; STRUCTURE_QUIET_ONLY; NOT_YUNA_INITIALIZATION_PROOF',
        'CAPABILITIES|'..table.concat(capabilities,';'),'COPY_RESULT|'..copyResult,'FILE_RESULT|'..fileResult,'JSON_RESULT|'..jsonResult,
        'HIT_APIS|'..table.concat(hitCapabilities,';'),'GUI_INSET|'..inset,
        'FATAL_ERROR|'..fatal,'FINISH|'..finishReason,'CLEANUP_CONFIRMED|'..tostring(clean),
        'INPUT_SCOPE|SELECTED_YUNA_SCREEN_GUI_ONLY; NO_KEY_CODES; NO_TEXTBOX_CONTENT',
        'ORDERING|INPUT_AND_GUI_SIGNALS_PRESERVED; SIGNALS_ARE_NOT_EXTRA_CLICKS',
        'HIT_TEST|EXECUTOR_THEN_COREGUI_THEN_PLAYERGUI; NATIVE_API_ORDER_WITHIN_LAYER',
        'SELECTION_CONFIRMED|'..tostring(selected~=nil),'PICK_CONFIRMATION_PENDING|'..tostring(candidate~=nil),
        'REPLAY|NOT_IMPLEMENTED; NO_CALLBACK_INVOCATION_OR_SYNTHETIC_INPUT'}
    for _,root in ipairs(roots) do rows[#rows+1]='ROOT|'..root.generation..' source='..root.source..' name='..root.name..' parentClass='..root.parentClass
        ..' ignoreGuiInset='..tostring(root.ignoreGuiInset)..' displayOrder='..tostring(root.displayOrder) end
    for _,item in ipairs(nodes) do rows[#rows+1]='CONTROL|'..item.id..' root='..item.generation..' path='..pathText(item)..' label='..(item.label or '')..' image='..(item.image or '') end
    for _,e in ipairs(events) do
        local line='EVENT|'..e.seq..' t='..e.t..' root='..e.generation..' kind='..e.kind..' target='..(e.target or 'NONE')..' action='..(e.action or 'NONE')
        if e.point then line=line..string.format(' x=%d y=%d u=%.4f v=%.4f',e.point.x,e.point.y,e.point.u,e.point.v) end
        if e.phase then line=line..' phase='..e.phase end
        if e.input then line=line..' input='..e.input end
        if e.detached then line=line..' detached=true' end
        if e.truncated then line=line..' localStateTruncated=true' end
        if e.source then line=line..' source='..e.source end
        if e.reason then line=line..' reason='..safe(e.reason) end
        rows[#rows+1]=line
        if e.nodes then for _,state in ipairs(e.nodes) do
            local p=state.props;local values={}
            for _,key in ipairs({'visible','text','background','backgroundTransparency','textColor','image','imageColor','color','enabled','rotation'}) do
                if p[key]~=nil then values[#values+1]=key..'='..safe(p[key]) end
            end
            for _,key in ipairs({'position','size'}) do local v=p[key];if v then values[#values+1]=key..'='..v.xs..','..v.xo..','..v.ys..','..v.yo end end
            rows[#rows+1]='UI_STATE|'..e.seq..' control='..state.id..' '..table.concat(values,';')
        end end
    end
    return table.concat(rows,'\n')
end
save=function(copy)
    env.PELICAN_YUNA_GUI_RECORDING=recordingData()
    local report=controller.GetReport()
    if #report>350000 then fatal='REPORT_SIZE_LIMIT';if recording then finish('REPORT_SIZE_LIMIT');return end end
    if type(writefile)=='function' then
        local ok=pcall(writefile,'PELICAN_YUNA_GUI_REPORT.txt',report);fileResult=ok and 'API_ACCEPTED' or 'FAILED'
        local encoded,json=pcall(function() return game:GetService('HttpService'):JSONEncode(recordingData()) end)
        if encoded then local wrote=pcall(writefile,'PELICAN_YUNA_GUI_RECORDING.json',json);jsonResult=wrote and 'API_ACCEPTED' or 'WRITE_FAILED'
        else jsonResult='ENCODE_UNAVAILABLE' end
    else fileResult='UNAVAILABLE';jsonResult='NO_FILE_API' end
    if copy then
        if type(setclipboard)=='function' then local ok=pcall(setclipboard,controller.GetReport());copyResult=ok and 'API_ACCEPTED_NO_READBACK' or 'FAILED'
        else copyResult='UNAVAILABLE' end
    end
    env.PELICAN_YUNA_GUI_REPORT=controller.GetReport();dirty=false;lastSave=os.clock()
end
finish=function(reason)
    if not recording then return end
    -- Finish pending local observations before removing all data listeners.
    local ok,err=pcall(function()
        local seen={}
        for _,p in ipairs(pending) do if not seen[p.target] then seen[p.target]=true;snapshot(p.target,'FINAL',p.action) end end
        event('FINISH',{reason=reason})
    end)
    if not ok and fatal=='NONE' then fatal=safe(err,350) end
    recording=false;endedAt=os.clock();finishReason=reason or 'USER_DONE';pending={};gestures={}
    candidate=nil;if outline then outline.Visible=false end;if pickButton then pickButton.Text='PICK' end
    dataConnections=disconnect(dataConnections);clearBindings()
    if status then status.Text=fatal=='NONE' and 'YUNA COPY' or 'YUNA ERROR' end
    save(true)
    if fatal~='NONE' and panel then panel.Visible=true;if render then render() end end
end
function controller.Finish()
    if recording and not selected then fatal='NO_CONFIRMED_YUNA_WINDOW';finish('NO_CONFIRMED_YUNA_WINDOW') else finish('USER_DONE') end
    if render then render() end;return not recording
end
function controller.Stop(reason)
    if clean then return true end
    finish(reason or 'USER_END')
    dataConnections=disconnect(dataConnections);local bindingsClean=clearBindings();uiConnections=disconnect(uiConnections)
    if gui then local ok=pcall(function() gui:Destroy() end);if ok then gui=nil end end
    clean=#dataConnections==0 and #uiConnections==0 and bindingsClean and gui==nil
    controller.IsStopped=true;save(true)
    if clean and env[KEY]==controller then env[KEY]=nil end
    return clean
end
function controller.SelectRoot(root)
    if not recording then return false end
    local ok,err=pcall(selectRoot,root,'EXPLICIT_INSTANCE')
    if not ok then fatal=safe(err,350);finish('ROOT_SELECTION_ERROR') end
    return ok
end
local function scan()
    if not selected and discoveryCapped then return end
    if index>#queue then
        queue={};index=1;scanSeen={}
        if selected then enqueue(selected) else for _,container in ipairs(containers) do enqueue(container) end end
    end
    local deadline=os.clock()+.001
    for _=1,64 do
        if index>#queue or os.clock()>deadline then break end
        local o=queue[index];queue[index]=false;index=index+1
        local containerRoot=false;for _,container in ipairs(containers) do if container==o then containerRoot=true;break end end
        if o and (o.Parent or containerRoot) and not own(o) then
            if not selected then
                local root=rootOf(o)
                local name=root and root.Name:lower()
                local title=label(o)
                if root and not candidate and not gameMenu(root) and root.Enabled and (name:find('yuna',1,true) or title and visible(o) and title:lower():match('^%s*yuna[%s%p%d]*$')) then
                    selectRoot(root,'YUNA_NAME_OR_TITLE');return
                end
            elseif belongs(o) and is(o,'GuiButton') then observeButton(o) end
            local children=o:GetChildren()
            if #children>4096 then
                if selected then error('GUI_CHILD_COUNT_LIMIT') end
                discoveryCapped=true;return
            end
            for _,child in ipairs(children) do enqueue(child) end
        end
    end
end
local function heartbeat()
    local now=os.clock()
    if selected and not selected.Parent then
        event('ROOT_LOST');assert(clearBindings(),'Detached Yuna cleanup unconfirmed');selected=nil;pending={};gestures={};queue={};index=1;scanSeen={};readyHint=false
    end
    if now-lastScan>=.1 then lastScan=now;scan() end
    if selected and not readyHint and now-quietSince>=.75 and index>#queue then readyHint=true;event('STRUCTURE_QUIET_HINT') end
    if candidate then status.Text='CHECK BOX'
    elseif selected then status.Text=picking and 'PICK YUNA' or readyHint and 'YUNA REC' or 'YUNA LOAD'
    else status.Text=(picking or discoveryCapped) and 'PICK YUNA' or 'WAIT YUNA' end
    for i=#pending,1,-1 do
        local p=pending[i];local delay=p.step==1 and .15 or .6
        if now-p.at>=delay then snapshot(p.target,p.step==1 and 'AFTER_150MS' or 'AFTER_600MS',p.action);p.step=p.step+1;if p.step>2 then table.remove(pending,i) end end
    end
    if now-lastPrune>=1 then
        lastPrune=now
        for o,group in pairs(buttonGroups) do if not belongs(o) then
            local remaining=disconnect(group)
            if #remaining==0 then buttonGroups[o]=nil;boundCount=boundCount-1 else buttonGroups[o]=remaining end
        end end
    end
    if captureStart and now-captureStart>=duration then finish('CAPTURE_COMPLETE')
    elseif not captureStart and now-started>=waitTimeout then finish('YUNA_WAIT_TIMEOUT')
    elseif dirty and now-lastSave>=.5 then save(false) end
end
render=function()
    if not box then return end
    local report=controller.GetReport();local pages=math.max(1,math.ceil(#report/5000));page=math.max(1,math.min(pages,page))
    box.Text=report:sub((page-1)*5000+1,page*5000);pageLabel.Text=page..'/'..pages
end
local built,problem=pcall(function()
    gui=Instance.new('ScreenGui');gui.Name=controller.Version;gui.ResetOnSpawn=false;gui.DisplayOrder=10020;gui.IgnoreGuiInset=true
    local hosted=false
    if hidden then hosted=pcall(function() gui.Parent=hidden end) end
    if not hosted then gui.Parent=pg end
    local function button(name,text,x,width)
        local b=Instance.new('TextButton');b.Name=name;b.Text=text;b.Size=UDim2.fromOffset(width,22);b.Position=UDim2.fromOffset(x,192)
        b.TextSize=10;b.Font=Enum.Font.GothamMedium;b.BackgroundColor3=Color3.fromRGB(27,37,34);b.TextColor3=Color3.new(1,1,1);b.Parent=gui;return b
    end
    status=button('Status','WAIT YUNA',8,82);local pick=button('Pick','PICK',92,36);pickButton=pick;local done=button('DoneCopy','DONE',130,40)
    local view=button('View','VIEW',172,36);local stop=button('Stop','X',210,22);stop.BackgroundColor3=Color3.fromRGB(195,40,40)
    panel=Instance.new('Frame');panel.Size=UDim2.fromOffset(300,210);panel.Position=UDim2.fromOffset(8,218);panel.Visible=false;panel.Parent=gui
    box=Instance.new('TextBox');box.Size=UDim2.fromOffset(292,175);box.Position=UDim2.fromOffset(4,4);box.TextSize=10;box.MultiLine=true;box.TextEditable=false;box.ClearTextOnFocus=false;box.TextWrapped=true;box.Parent=panel
    local prev,nextPage=button('Previous','<',0,32),button('Next','>',0,32);prev.Parent=panel;nextPage.Parent=panel;prev.Position=UDim2.fromOffset(4,184);nextPage.Position=UDim2.fromOffset(40,184)
    pageLabel=Instance.new('TextLabel');pageLabel.Size=UDim2.fromOffset(100,22);pageLabel.Position=UDim2.fromOffset(90,184);pageLabel.Parent=panel
    outline=Instance.new('Frame');outline.Name='PickedControl';outline.BackgroundTransparency=1;outline.BorderSizePixel=3
    outline.BorderColor3=Color3.new(0,1,0);outline.Active=false;outline.Visible=false;outline.Parent=gui
    connect(uiConnections,pick.Activated,function()
        if not recording then return end
        if candidate then
            local root=candidate.root
            assert(root.Parent and visible(root),'Selected window disappeared; PICK again')
            selectRoot(root,'USER_CONFIRMED_PICK')
        else picking=not picking;pickMisses=0;status.Text=picking and 'PICK YUNA' or selected and 'YUNA REC' or 'WAIT YUNA' end
    end)
    connect(uiConnections,done.Activated,function() controller.Finish();save(true) end)
    connect(uiConnections,status.Activated,function() save(true);render() end)
    connect(uiConnections,view.Activated,function() panel.Visible=not panel.Visible;render() end)
    connect(uiConnections,prev.Activated,function() page=page-1;render() end)
    connect(uiConnections,nextPage.Activated,function() page=page+1;render() end)
    connect(uiConnections,stop.Activated,function() controller.Stop('USER_END') end)
    connect(dataConnections,Input.InputBegan,beginInput);connect(dataConnections,Input.InputChanged,moveInput);connect(dataConnections,Input.InputEnded,endInput)
    connect(dataConnections,Run.Heartbeat,heartbeat)
    if me.OnTeleport then connect(dataConnections,me.OnTeleport,function() controller.Stop('TELEPORT') end) end
    if options.Root then selectRoot(options.Root,'EXPLICIT_OPTION') end
    save(false)
end)
if not built then fatal=safe(problem,350);controller.Stop('STARTUP_ERROR');error(problem) end
env[KEY]=controller
-- Shared native UI lifecycle; destroying the owning GUI disconnects all UI input.
controller.UI = PelicanUI.Attach(controller, gui, {Context = {UI = options.UI}, Title = 'GUI Recorder', })
return controller
