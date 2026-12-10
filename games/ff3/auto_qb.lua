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
            hint.Text = c.Platform.Mode == 'Desktop' and (spec.Hint or 'PgUp: hide/show  |  Drag title  |  Resize +') or 'Tap title to fold  |  Drag title to move'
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
        if event.KeyCode == Enum.KeyCode.PageUp then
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
-- BEGIN GENERATED FF3 ENGINE
local PelicanBallistics = (function()
-- Pelican-owned projectile interception. No game services, source inspection or I/O.
local B = {Version = 'PELICAN_BALLISTICS_V1'}
local function finite(n) return type(n)=='number' and n==n and math.abs(n)<math.huge end
local function valid(v) return (typeof(v)=='Vector3' or type(v)=='table') and finite(v.X) and finite(v.Y) and finite(v.Z) end
local function norm(x,y,z)
    local m=math.sqrt(x*x+y*y+z*z)
    if m<1e-8 then return nil end
    return x/m,y/m,z/m
end
local function root(fn,lo,hi,flo)
    for _=1,40 do
        local mid=(lo+hi)*.5;local f=fn(mid)
        if f==nil then return nil end
        if (f>=0)==(flo>=0) then lo=mid;flo=f else hi=mid end
    end
    return (lo+hi)*.5
end
function B.Solve(r)
    if type(r)~='table' or not valid(r.Head) or not valid(r.Target) or not valid(r.Velocity) then return nil,'INVALID_POSE' end
    local g,ping=r.Gravity or 28,r.Ping or 0
    local power,angle=r.Power or 95,r.Angle or 45
    local lx,ly=r.LeadX or 0,r.LeadY or 0
    local horizon=r.MaxFlight or 8
    local launchModel=r.LaunchModel or 'Legacy'
    if launchModel~='Legacy' and launchModel~='Native' then return nil,'INVALID_LAUNCH_MODEL' end
    if r.ManualType~=nil and r.ManualType~='Power' and r.ManualType~='Angle' then return nil,'INVALID_SETTINGS' end
    if not finite(g) or g<=0 or g>1000 or not finite(ping) or ping<0 or ping>1
        or not finite(power) or power<1 or power>95 or not finite(angle) or angle<=0 or angle>=89.9
        or not finite(lx) or math.abs(lx)>30 or not finite(ly) or math.abs(ly)>30
        or not finite(horizon) or horizon<.1 or horizon>12 then return nil,'INVALID_SETTINGS' end
    local hx,hy,hz=r.Head.X,r.Head.Y,r.Head.Z
    local tx,ty,tz=r.Target.X,r.Target.Y,r.Target.Z
    local vx,vz=r.Velocity.X,r.Velocity.Z
    if math.sqrt(vx*vx+vz*vz)>80 then return nil,'TARGET_SPEED_OUT_OF_RANGE' end
    local nx,ny,nz=norm(tx-hx,ty-hy,tz-hz)
    if not nx then return nil,'COINCIDENT_TARGET' end
    -- Historical FF3 launch convention: 3 toward the current target, then 5
    -- toward the predicted target and 2*sin(pitch) vertically. Solve that
    -- convention consistently instead of borrowing another script's output.
    local bx,by,bz=hx+nx*3,hy+ny*3,hz+nz*3
    local speed=math.sqrt(vx*vx+vz*vz)
    local leadX,leadZ=speed>1e-8 and vx/speed*lx or 0,speed>1e-8 and vz/speed*lx or 0
    local targetY=ty+ly
    local evaluations=0
    local function sample(t,full)
        evaluations=evaluations+1
        local x,z=tx+vx*(t+ping)+leadX,tz+vz*(t+ping)+leadZ
        if launchModel=='Native' then
            local qx,qy,qz=x-hx,targetY-hy+g*t*t*.5,z-hz
            local length=math.sqrt(qx*qx+qy*qy+qz*qz)
            if length<=5 then return nil end
            local ux,uy,uz=qx/length,qy/length,qz/length
            local magnitude=(length-5)/t
            local pitch=math.atan2(qy,math.sqrt(qx*qx+qz*qz))
            if not full then return magnitude,pitch end
            local origin=Vector3.new(hx+ux*5,hy+uy*5,hz+uz*5)
            local velocity=Vector3.new(ux*magnitude,uy*magnitude,uz*magnitude)
            local arrival=origin+velocity*t-Vector3.new(0,.5*g*t*t,0)
            local residual=(arrival-Vector3.new(x,targetY,z)).Magnitude
            if residual>.001 then return nil end
            return {Origin=origin,Velocity=velocity,Arrival=arrival,Time=t,Power=magnitude,
                Aimpoint=Vector3.new(x,ty,z),Pitch=pitch,Residual=residual,Gravity=g,
                Evaluations=evaluations,Version=B.Version,LaunchModel='Native'}
        end
        local ux,uy,uz=norm(x-bx,targetY-by,z-bz)
        if not ux then return nil end
        local ox,oy,oz=bx+ux*5,by+uy*5,bz+uz*5
        local dx,dz=x-ox,z-oz
        local horizontal2=(dx*dx+dz*dz)/(t*t)
        if horizontal2<1e-8 then return nil end
        local c=(targetY-oy)/t+g*t*.5
        local vertical=c
        -- Monotone Newton solve accounts for the pitch-dependent launch height.
        for _=1,7 do
            local magnitude=math.sqrt(horizontal2+vertical*vertical)
            local f=vertical+2/t*vertical/magnitude-c
            local derivative=1+2/t*horizontal2/(magnitude^3)
            vertical=vertical-f/derivative
        end
        local magnitude=math.sqrt(horizontal2+vertical*vertical)
        local pitch=math.atan2(vertical,math.sqrt(horizontal2))
        if not full then return magnitude,pitch end
        oy=oy+2*vertical/magnitude
        local origin=Vector3.new(ox,oy,oz)
        local velocity=Vector3.new(dx/t,vertical,dz/t)
        local arrival=origin+velocity*t-Vector3.new(0,.5*g*t*t,0)
        local wanted=Vector3.new(x,targetY,z)
        if not valid(arrival) or (arrival-wanted).Magnitude>.001 then return nil end
        return {Origin=origin,Velocity=velocity,Arrival=arrival,Time=t,Power=magnitude,
            Aimpoint=Vector3.new(x,ty,z),Pitch=pitch,Residual=(arrival-wanted).Magnitude,
            Gravity=g,Evaluations=evaluations,Version=B.Version}
    end
    local function powered(limit)
        local function f(t) local s=sample(t);return s and s-limit end
        local lo,fl=.05,f(.05)
        if not fl then return nil,'DEGENERATE_LAUNCH' end
        if fl<0 then return nil,'FLIGHT_BELOW_MINIMUM' end
        local minimum,minimumAt=fl,lo
        local step=(horizon-lo)/48
        for i=1,48 do
            local hi=.05+step*i;local fh=f(hi)
            if not fh then return nil,'DEGENERATE_LAUNCH' end
            if fh<minimum then minimum,minimumAt=fh,hi end
            if fh<=0 then return root(f,lo,hi,fl) end
            lo,fl=hi,fh
        end
        -- Near maximum range, two roots may lie between coarse samples.
        local a,b=math.max(.05,minimumAt-step),math.min(horizon,minimumAt+step)
        for _=1,28 do
            local p,q=a+(b-a)*.38196601125,a+(b-a)*.61803398875
            if f(p)<f(q) then b=q else a=p end
        end
        local m=(a+b)*.5
        if f(m)>1e-7 then return nil,'UNREACHABLE_AT_POWER' end
        return root(f,.05,m,f(.05))
    end
    local t,reason
    if r.ManualType=='Angle' then
        local requested=math.rad(angle)
        local function f(time) local _,pitch=sample(time);return pitch and pitch-requested end
        local lo,fl=.05,f(.05)
        if fl==nil then return nil,'DEGENERATE_LAUNCH' end
        for i=1,64 do
            local hi=.05+(horizon-.05)*i/64;local fh=f(hi)
            if fh and fl*fh<=0 then
                local at=root(f,lo,hi,fl);local needed=at and sample(at)
                if needed and needed<=95+1e-7 then
                    power=math.min(95,math.ceil(needed-1e-7));t,reason=powered(power);break
                end
            end
            lo,fl=hi,fh or fl
        end
        reason=reason or 'ANGLE_UNREACHABLE'
    else t,reason=powered(power) end
    if not t then return nil,reason end
    local shot=sample(t,true)
    if not shot or not finite(shot.Power) or math.abs(shot.Power-power)>.001 then return nil,'BALLISTIC_RESIDUAL' end
    shot.Power=power;shot.Evaluations=evaluations
    return shot
end
-- Reimplementation of the historical native calculation used by pre-V27 Pelican.
-- Pure arithmetic only. No attachment source, hooks, reflection or UI dependency.
-- Keep its 15 prediction iterations and conditional vertical leads deliberately.
function B.LegacySolve(r)
    if type(r)~='table' or not valid(r.Head) or not valid(r.Target) or not valid(r.Velocity) then return nil,'INVALID_POSE' end
    if r.Root~=nil and not valid(r.Root) or r.TargetRoot~=nil and not valid(r.TargetRoot) then return nil,'INVALID_POSE' end
    local g,ping,power,angle=r.Gravity or 28,r.Ping or 0,r.Power or 95,r.Angle or 45
    local lx,ly,mode=r.LeadX or 0,r.LeadY or 0,r.Mode or 'Dime'
    if not finite(g) or g<=0 or g>1000 or not finite(ping) or ping<0 or ping>1
        or not finite(power) or power<1 or power>95 or not finite(angle) or angle<=0 or angle>=89.9
        or not finite(lx) or math.abs(lx)>30 or not finite(ly) or math.abs(ly)>30
        or not ({Bullet=true,Fit=true,Dime=true,Jump=true,Dive=true})[mode]
        or r.ManualType~=nil and r.ManualType~='Power' and r.ManualType~='Angle' then return nil,'INVALID_SETTINGS' end
    local velocity=Vector3.new(r.Velocity.X,0,r.Velocity.Z)
    if velocity.Magnitude>80 then return nil,'TARGET_SPEED_OUT_OF_RANGE' end
    local delta=r.Target-r.Head
    if delta.Magnitude<1e-8 then return nil,'COINCIDENT_TARGET' end
    local base=r.Head+delta.Unit*3
    local direction=(r.TargetRoot or r.Target)-(r.Root or r.Head)
    local away=r.Velocity.Magnitude>1e-8 and direction.Magnitude>1e-8 and r.Velocity.Unit:Dot(direction.Unit)>.7
    local elevated=away or mode=='Jump' or r.MouseAim==true
    local input=r.Input or (r.ManualType=='Angle' and angle or power)
    if not finite(input) or input<=0 or input>95 or not finite(r.MaxFlight or 8) or (r.MaxFlight or 8)<.1 or (r.MaxFlight or 8)>12 then return nil,'INVALID_SETTINGS' end
    local initial=math.deg(input)>90 and math.rad(input) or input
    local evaluations=0
    local function low(range,height,speed)
        local d=speed^4-g*(g*range^2+2*height*speed^2)
        if d<0 then return math.pi/4,nil end
        return math.atan((speed^2-math.sqrt(d))/(g*range)),math.atan((speed^2+math.sqrt(d))/(g*range))
    end
    local function calculate(point,pitch)
        evaluations=evaluations+1
        local target=point+Vector3.new(0,elevated and ly or 0,0)
        local function geometry(p)
            local offset=target-base;if offset.Magnitude<1e-8 then return end
            local origin=base+offset.Unit*5+Vector3.new(0,math.sin(p)*2,0)
            local diff=target-origin;local horizontal=Vector3.new(diff.X,0,diff.Z)
            if horizontal.Magnitude<1e-8 then return end
            return origin,diff,horizontal.Magnitude,horizontal.Unit
        end
        local origin,diff,range,unit=geometry(pitch);if not origin then return end
        local p=power
        if r.ManualType=='Angle' then
            if mode=='Bullet' or mode=='Fit' then p=95
            else
                local denominator=2*math.cos(pitch)^2*(range*math.tan(pitch)-diff.Y)
                if denominator<=0 then return end
                local exact=math.sqrt(g*range^2/denominator)
                p=math.clamp(math.ceil(exact),1,95)
                if r.AutoCorrect then
                    local a,b=low(range,diff.Y,exact),low(range,diff.Y,p)
                    local corrected=pitch-(a-b)
                    if not finite(corrected) or math.deg(corrected)>90 then corrected=math.pi/4 end
                    pitch=math.clamp(corrected,pitch-math.rad(3.5),math.pi/2)
                    origin,diff,range,unit=geometry(pitch);if not origin then return end
                end
            end
        else
            if mode=='Bullet' or mode=='Fit' then p=95 end
            local high;pitch,high=low(range,diff.Y,p)
            if not high or (p^2*math.sin(2*pitch)/g-range<7 and away) then
                for candidate=p,95 do
                    pitch,high=low(range,diff.Y,candidate);p=candidate
                    if high then origin,diff,range,unit=geometry(pitch);break end
                end
            end
            if not origin then return end
            if r.PreferHighArc and mode~='Bullet' and mode~='Fit' then
                pitch=pitch+math.rad(8.5)
                local d=2*math.cos(pitch)^2*(range*math.tan(pitch)-diff.Y)
                if d<=0 then return end
                p=math.clamp(math.ceil(math.sqrt(g*range^2/d)),1,95)
            end
            if mode=='Bullet' or mode=='Fit' then p=95;pitch=low(range,diff.Y,p) end
        end
        origin,diff,range,unit=geometry(pitch);if not origin then return end
        if (mode=='Bullet' or mode=='Fit') and r.ManualType=='Angle' then p=95;pitch=low(range,diff.Y,p) end
        local vertical=math.sin(pitch)*p
        local discriminant=vertical^2-2*g*diff.Y
        if discriminant<0 then return end
        local time=(vertical+math.sqrt(discriminant))/g
        local launch=unit*(math.cos(pitch)*p)+Vector3.new(0,vertical,0)
        if not finite(time) or time<.05 or time>(r.MaxFlight or 8) or not valid(launch) then return end
        return {Origin=origin,Velocity=launch,Time=time,Power=p,Pitch=pitch,Target=target}
    end
    local first=calculate(r.Target,initial);if not first then return nil,'LEGACY_UNREACHABLE' end
    local current=calculate(r.Target,first.Pitch);if not current then return nil,'LEGACY_UNREACHABLE' end
    for _=1,15 do
        current=calculate(r.Target+velocity*(current.Time+ping),first.Pitch)
        if not current then return nil,'LEGACY_UNREACHABLE' end
    end
    local aim=r.Target
    if velocity.Magnitude>0 then aim=aim+velocity*(current.Time+ping)+velocity.Unit*lx end
    local shot=calculate(aim,first.Pitch);if not shot then return nil,'LEGACY_UNREACHABLE' end
    shot.Arrival=shot.Origin+shot.Velocity*shot.Time-Vector3.new(0,.5*g*shot.Time^2,0)
    shot.Aimpoint=aim;shot.Residual=(shot.Arrival-shot.Target).Magnitude
    shot.Gravity=g;shot.Evaluations=evaluations;shot.Version='PELICAN_LEGACY_FORMULA_V1'
    -- Preserve the historical numerical output, including its residual. The
    -- main planner retains its own strict arrival/coverage rejection gates.
    if not valid(shot.Arrival) then return nil,'LEGACY_NONFINITE_RESULT' end
    return shot
end
-- Preserve legacy mode/lead rules, but solve the final moving-target/launch
-- coupling consistently. The raw reference above remains available for audits.
function B.LegacyValidated(r)
    local raw,why=B.LegacySolve(r)
    if not raw and why~='LEGACY_UNREACHABLE' then return nil,why end
    local request={};for k,v in pairs(r) do request[k]=v end
    local delta=(r.TargetRoot or r.Target)-(r.Root or r.Head)
    local away=r.Velocity.Magnitude>1e-8 and delta.Magnitude>1e-8 and r.Velocity.Unit:Dot(delta.Unit)>.7
    if not away and r.Mode~='Jump' and r.MouseAim~=true then request.LeadY=0 end
    if r.Mode=='Bullet' or r.Mode=='Fit' then request.ManualType='Power';request.Power=95
    elseif r.ManualType~='Angle' and raw then request.Power=raw.Power end
    if r.PreferHighArc then return nil,'LEGACY_HIGH_ARC_CORRECTION_UNSUPPORTED' end
    local shot,reason=B.Solve(request)
    if not shot then return nil,reason end
    shot.Formula='LegacyValidated';shot.LegacyRawResidual=raw and raw.Residual or nil
    shot.LegacyRawReason=why or 'NONE'
    shot.LegacyCorrection=not raw or (shot.Arrival-raw.Arrival).Magnitude>.001 or math.abs(shot.Time-raw.Time)>.00001
    return shot
end
return B
end)()
local PelicanFF3 = (function()
-- Pelican's own settings and observed FF3 state/transport. Never inspects Yuna.
local A={Version='PELICAN_FF3_ENGINE_V1'}
local function finite(n) return type(n)=='number' and n==n and math.abs(n)<math.huge end
local function is(object,class) return typeof(object)=='Instance' and object:IsA(class) end
local defaults={Bullet={X=3,Y=0},Fit={X=6,Y=8},Dime={X=3,Y=7.1},Dive={X=6,Y=7.1},Jump={X=0,Y=9}}
function A.New(context,player,physics)
    context=context or {};assert(type(context)=='table','FF3 context must be a table')
    local options=context.FF3Options or {};assert(type(options)=='table','FF3 options must be a table')
    assert(player and type(physics)=='table' and type(physics.Solve)=='function','Player and solver required')
    local engine=options.Engine or {}
    assert(type(engine)=='table','FF3.Engine must be a table')
    assert(engine.ManualType==nil or engine.ManualType=='Power' or engine.ManualType=='Angle','Invalid Engine.ManualType')
    assert(engine.Power==nil or finite(engine.Power) and engine.Power>=1 and engine.Power<=95,'Engine.Power must be 1..95')
    assert(engine.Angle==nil or finite(engine.Angle) and engine.Angle>0 and engine.Angle<89,'Engine.Angle must be between 0 and 89')
    assert(engine.Persist==nil or type(engine.Persist)=='boolean','Engine.Persist must be boolean')
    assert(engine.Formula==nil or engine.Formula=='Legacy' or engine.Formula=='Coupled','Engine.Formula must be Legacy or Coupled')
    assert(options.Leads==nil or type(options.Leads)=='table','FF3.Leads must be a table')
    local stopped=false
    local replicated=game:GetService('ReplicatedStorage')
    local statePath=engine.StatePath
    if statePath~=nil then
        assert(type(statePath)=='table' and #statePath>=1 and #statePath<=12,'Engine.StatePath must be a bounded path array')
        assert(statePath[1]=='ReplicatedStorage' or statePath[1]=='Workspace','StatePath must begin with ReplicatedStorage or Workspace')
        for _,segment in ipairs(statePath) do assert(type(segment)=='string' and #segment>0 and #segment<=128,'Invalid state path segment') end
    end
    local own={Version=A.Version,Provider='PELICAN_INDEPENDENT',LastError='NONE',StateStatus='NOT_SCANNED',StateVisited=0,Corrections=0,LastRawResidual=0}
    local q={Enabled=true,MouseAimbot={Enabled=false},AutoThrowType={Enabled=true},SelectedType='Bullet',ManualType='Power',
        Power=95,Angle=45,Formula='Legacy',PracticeMode='Auto',PracticeArc='Low Arc',PreferHighArc=false,AutoCorrect=false,SmartPass={Enabled=false},AntiOOB={Enabled=false}}
    own.q=q;own.leads={};own.Storage=engine.Persist==false and 'DISABLED' or 'MEMORY_ONLY'
    local env=type(getgenv)=='function' and getgenv() or _G
    local read,write=env.readfile or readfile,env.writefile or writefile
    local codec=game:GetService('HttpService');local filename='pelican_ff3_engine_v1.json'
    local function lead(value)
        return type(value)=='table' and finite(value.X) and math.abs(value.X)<=30 and finite(value.Y) and math.abs(value.Y)<=30
    end
    for mode,value in pairs(defaults) do own.leads[mode]=Vector2.new(value.X,value.Y) end
    if engine.Persist~=false and type(read)=='function' then
        local ok,text=pcall(read,filename)
        if ok and type(text)=='string' and #text<=16384 then
            local decoded,s=pcall(function() return codec:JSONDecode(text) end)
            if decoded and type(s)=='table' and s.Schema==1 and s.Provider==A.Version then
                if finite(s.Power) and s.Power>=1 and s.Power<=95 then q.Power=s.Power end
                if finite(s.Angle) and s.Angle>0 and s.Angle<89 then q.Angle=s.Angle end
                if s.ManualType=='Power' or s.ManualType=='Angle' then q.ManualType=s.ManualType end
                if s.PracticeMode=='Auto' or defaults[s.PracticeMode] then q.PracticeMode=s.PracticeMode end
                if s.PracticeArc=='Low Arc' or s.PracticeArc=='High Arc' then q.PracticeArc=s.PracticeArc end
                if s.Formula=='Legacy' or s.Formula=='Coupled' then q.Formula=s.Formula end
                if type(s.Leads)=='table' then for mode,value in pairs(s.Leads) do if defaults[mode] and lead(value) then own.leads[mode]=Vector2.new(value.X,value.Y) end end end
            else own.Storage='INVALID_CONFIG_IGNORED' end
        end
    end
    q.Power=engine.Power or q.Power;q.Angle=engine.Angle or q.Angle;q.ManualType=engine.ManualType or q.ManualType
    q.Formula=engine.Formula or q.Formula
    for mode,value in pairs(options.Leads or {}) do assert(defaults[mode] and lead(value),'Invalid lead settings');own.leads[mode]=Vector2.new(value.X,value.Y) end
    function own.Save()
        if engine.Persist==false then own.Storage='DISABLED';return true end
        if type(read)~='function' or type(write)~='function' then own.Storage='MEMORY_ONLY';return true end
        local data={Schema=1,Provider=A.Version,Power=q.Power,Angle=q.Angle,ManualType=q.ManualType,Formula=q.Formula,PracticeMode=q.PracticeMode,PracticeArc=q.PracticeArc,Leads={}}
        for mode,value in pairs(own.leads) do data.Leads[mode]={X=value.X,Y=value.Y} end
        local ok=pcall(function() local text=codec:JSONEncode(data);assert(#text<=16384);write(filename,text);assert(read(filename)==text,'Readback failed') end)
        own.Storage=ok and 'SAVED' or 'WRITE_FAILED_MEMORY_RETAINED';return ok
    end
    function own.Set(field,value)
        if stopped then return false end
        if field=='Power' then if not finite(value) or value<1 or value>95 then return false end
        elseif field=='Angle' then if not finite(value) or value<=0 or value>=89 then return false end
        elseif field=='ManualType' then if value~='Angle' and value~='Power' then return false end
        elseif field=='PracticeMode' then if value~='Auto' and not defaults[value] then return false end
        elseif field=='PracticeArc' then if value~='Low Arc' and value~='High Arc' then return false end
        elseif field=='Formula' then if value~='Legacy' and value~='Coupled' then return false end
        else return false end
        q[field]=value;own.Save();return true
    end
    function own.SetLead(mode,x,y)
        if stopped or not defaults[mode] or not lead({X=x,Y=y}) then return false end
        own.leads[mode]=Vector2.new(x,y);own.Save();return true
    end
    function own.IsAlive() return not stopped end
    function own.StateCurrent()
        local s=own.state
        return not stopped and s and is(s.Status,'StringValue') and is(s.Throwable,'BoolValue')
            and s.Status.Parent==s.Root and s.Throwable.Parent==s.Root
            and (s.Root==replicated or s.Root:IsDescendantOf(replicated) or s.Root==workspace or s.Root:IsDescendantOf(workspace))
    end
    function own.RefreshState()
        if stopped then return false end
        local roots={replicated,workspace}
        if statePath then
            local object=statePath[1]=='Workspace' and workspace or replicated
            for i=2,#statePath do object=object and object:FindFirstChild(statePath[i]) end
            if not object then own.state=nil;own.StateStatus='STATE_PATH_MISSING';return false end
            roots={object}
        end
        local queue={};for _,object in ipairs(roots) do queue[#queue+1]={object=object,depth=0} end
        local at,found=1,nil
        own.StateVisited=0
        while at<=#queue and at<=2048 do
            local entry=queue[at];at=at+1;own.StateVisited=own.StateVisited+1
            local object=entry.object
            local status,throwable=object:FindFirstChild('Status'),object:FindFirstChild('Throwable')
            if is(status,'StringValue') and is(throwable,'BoolValue') then
                if found then own.state=nil;own.StateStatus='AMBIGUOUS_GAME_STATE';return false end
                found={Root=object,Status=status,Throwable=throwable}
            end
            if not statePath and entry.depth<6 then for _,child in ipairs(object:GetChildren()) do
                if child:IsA('Folder') or child:IsA('Model') or child:IsA('Configuration') then
                    if #queue>=2048 then own.state=nil;own.StateStatus='STATE_SCAN_LIMIT';return false end
                    queue[#queue+1]={object=child,depth=entry.depth+1}
                end
            end end
        end
        own.state=found;own.StateStatus=found and 'OBSERVED_STATUS_THROWABLE' or 'WAIT_REPLICATED_GAME_STATE'
        return found~=nil
    end
    function own.selector() return q.Locked and q.LockedOnto or nil end
    -- Shared numerical request construction; no state mutation, input or transport.
    function own.Preview(model,mode,overrides)
        if stopped then return nil,'STOPPED' end
        local mine=player.Character
        local head=mine and mine:FindFirstChild('Head')
        local th=model and model:FindFirstChild('Head');local root=model and model:FindFirstChild('HumanoidRootPart')
        if not head or not th or not root or not defaults[mode] then return nil,'POSE_UNAVAILABLE' end
        overrides=overrides or {};local l=own.leads[mode]
        local solve=q.Formula=='Legacy' and physics.LegacyValidated or physics.Solve
        assert(type(solve)=='function','Configured formula unavailable')
        local mineRoot=mine:FindFirstChild('HumanoidRootPart')
        local shot,reason=solve({Head=head.Position,Root=mineRoot and mineRoot.Position,Target=th.Position,TargetRoot=root.Position,Mode=mode,LaunchModel='Native',
            Velocity=root.AssemblyLinearVelocity,Ping=player:GetNetworkPing(),AutoCorrect=q.AutoCorrect,PreferHighArc=q.PreferHighArc,
            Input=q.ManualType=='Angle' and (overrides.Angle or q.Angle) or q.Power,
            LeadX=l.X,LeadY=l.Y,Gravity=28,ManualType=overrides.ManualType or (q.Formula=='Coupled' and (mode=='Bullet' or mode=='Fit') and 'Power' or q.ManualType),
            Power=overrides.Power or ((mode=='Bullet' or mode=='Fit') and 95 or q.Power),Angle=overrides.Angle or q.Angle})
        if shot then
            shot.launchHead=head.Position;shot.Mode=mode
            if shot.LegacyCorrection then own.Corrections=own.Corrections+1 end
            own.LastRawResidual=shot.LegacyRawResidual or 0
        end
        return shot,reason
    end
    function own.solve(input,mode)
        if stopped then return nil end
        local model=player.Character;local target=q.LockedOnto
        local head=model and model:FindFirstChild('Head');local th=target and target:FindFirstChild('Head');local root=target and target:FindFirstChild('HumanoidRootPart')
        if not head or not th or not root or not defaults[mode] then own.LastError='POSE_UNAVAILABLE';return nil end
        local shot,reason=own.Preview(target,mode,{Angle=q.ManualType=='Angle' and input or q.Angle})
        own.LastError=reason or 'NONE';own.LastShot=shot
        if not shot then return nil end
        return Vector3.new(shot.Velocity.X,0,shot.Velocity.Z).Unit,shot.Origin,shot.Arrival,shot.Power,shot.Time,
            shot.Velocity,shot.Aimpoint,shot.Pitch,mode
    end
    function own.GetReport()
        return A.Version..'|PROVIDER=PELICAN_INDEPENDENT|STATE='..own.StateStatus..'|STATE_VISITED='..own.StateVisited
            ..'|STORAGE='..own.Storage..'|FORMULA='..q.Formula..'|LAUNCH_MODEL=NATIVE_HEAD_PLUS_5_DIRECTION|LEGACY_CORRECTIONS='..own.Corrections
            ..'|RAW_RESIDUAL='..own.LastRawResidual..'|SOLVER_ERROR='..own.LastError..'|YUNA_READS=0|YUNA_WRITES=0'
    end
    function own.ReadBall()
        if stopped then return nil,'STOPPED' end
        local model=player.Character
        if not model or not model:IsDescendantOf(workspace) then return nil,'WAIT_CHARACTER' end
        local head,root,hum=model:FindFirstChild('Head'),model:FindFirstChild('HumanoidRootPart'),model:FindFirstChildOfClass('Humanoid')
        if not head or not root or not hum or hum.Health<=0 then return nil,'WAIT_ALIVE_CHARACTER' end
        local found
        for _,child in ipairs(model:GetChildren()) do if child:IsA('Tool') then
            local handle=child:FindFirstChild('Handle');local remote=handle and handle:FindFirstChild('RemoteEvent')
            if is(remote,'RemoteEvent') then if found then return nil,'AMBIGUOUS_EQUIPPED_BALL' end;found={tool=child,remote=remote,model=model,head=head,root=root,hum=hum} end
        end end
        if found then return found end
        return nil,'WAIT_EQUIPPED_BALL'
    end
    local attempts=setmetatable({},{__mode='k'})
    function own.Send(ball,shot,epoch,practice)
        if stopped then return false,'STOPPED' end
        if not practice and (not own.StateCurrent() or own.state.Status.Value~='InPlay' or own.state.Throwable.Value~=true) then return false,'WAIT_THROWABLE_PLAY' end
        local current=own.ReadBall()
        if not current or current.tool~=ball.tool or current.remote~=ball.remote or current.model~=ball.model then return false,'POSSESSION_CHANGED' end
        if attempts[ball.tool]==epoch then return false,'REQUEST_ALREADY_ATTEMPTED' end
        local packet,why=A.Packet(shot,practice)
        if not packet then return false,why end
        if not shot.launchHead or (current.head.Position-shot.launchHead).Magnitude>.5 then return false,'LAUNCH_POSE_CHANGED' end
        attempts[ball.tool]=epoch
        local ok=pcall(function() ball.remote:FireServer(table.unpack(packet,1,packet.n)) end)
        return ok,ok and 'API_ACCEPTED_UNCONFIRMED' or 'AMBIGUOUS_NO_RETRY'
    end
    function own.Stop() stopped=true;q.Locked=false;q.LockedOnto=nil;q.LockedOntoName=nil;own.state=nil;return true end
    return own
end
function A.NewReceipt(ball,now)
    return {Tool=ball.tool,Model=ball.model,Handle=ball.tool:FindFirstChild('Handle'),At=now,State='API_ACCEPTED_UNCONFIRMED'}
end
function A.ObserveReceipt(r,now)
    if r.State~='API_ACCEPTED_UNCONFIRMED' then return r.State end
    if r.ManualInput then r.State='MANUAL_INPUT_AFTER_REQUEST; AUTO_LAUNCH_UNCONFIRMED';return r.State end
    local handle=r.Handle
    local carrier=handle and handle.Parent
    local carried=false
    for _=1,16 do
        if not carrier or carrier==workspace then break end
        if carrier:IsA('Model') and carrier:FindFirstChildOfClass('Humanoid') then carried=true;break end
        carrier=carrier.Parent
    end
    if not carried and handle and handle:IsDescendantOf(workspace) and not handle:IsDescendantOf(r.Model)
        and handle.AssemblyLinearVelocity.Magnitude>=5 and now-r.At<=1.5 then
        r.State='AUTO_LAUNCH_OBSERVED'
    elseif now-r.At>=1.5 then
        r.State=r.Tool:IsDescendantOf(r.Model) and 'AUTO_REQUEST_NOT_LAUNCHED; BALL_STILL_HELD' or 'BALL_LEFT_HAND; AUTO_LAUNCH_UNCONFIRMED'
    end
    return r.State
end
function A.Packet(shot,_practice)
    if type(shot)~='table' then return nil,'INVALID_SHOT' end
    local head=shot.launchHead
    if head==nil then return nil,'LAUNCH_HEAD_REQUIRED' end
    local origin,velocity,power=shot.origin or shot.Origin,shot.velocity or shot.Velocity,shot.power or shot.Power
    local function v(x) return typeof(x)=='Vector3' and finite(x.X) and finite(x.Y) and finite(x.Z) end
    if typeof(head)~='Vector3' or not v(head) then return nil,'INVALID_LAUNCH_HEAD' end
    if not v(origin) or not v(velocity) or not finite(power) or power<1 or power>95 or math.abs(velocity.Magnitude-power)>.01 then return nil,'INVALID_TRAJECTORY' end
    -- Native football request: identical geometry and arity in both contexts.
    -- Place-specific readiness belongs to Send, never an origin offset or flag.
    return table.pack('Clicked',head,head+velocity.Unit*10000,power)
end
return A
end)()
-- END GENERATED FF3 ENGINE
-- PELICAN_FF3_V27: standalone receiver planner, owned physics and settings.
-- Native mode overrides exist only inside protected synchronous solves. Normal
-- All solve transactions touch private Pelican settings only; Yuna is optional.
-- Ballistics and replicated-state access are generated from audited local modules.
-- No closure discovery, getter replacement or third-party state writes.
-- Catch windows and current server acceptance remain unverified in Roblox.
local context = ... or {}
local VERSION, KEY = 'PELICAN_FF3_V30', 'PELICAN_FF3_AUTO_QB'
local CFG = {Interval=.12, DiscoveryInterval=2, MaxRoster=64,
    Gravity=28,
    ThrowMargin=6, ThrowLane=4, Settle=0, MinPlayAge=0, MinDownfieldYards=6,
    MinMoveSpeed=2, MinMotionAge=.65, MotionWindow=.8, MinMotionTravel=2.4, FieldDiscoverySeconds=20, PlanCalls=6, PlanSeconds=.008, CacheAge=.36, SafeGap=.4, ReceiverSwitchYards=5}
local Players, Run, Input = game:GetService('Players'), game:GetService('RunService'), game:GetService('UserInputService')
local me = Players.LocalPlayer
if not me or game.PlaceId ~= 82866880824588 then error('PELICAN V30 requires the observed FF3 live place') end
local env = type(getgenv)=='function' and getgenv() or _G
local prior = env[KEY]
if prior and (type(prior.Stop)~='function' or prior.Stop('REPLACED')~=true) then error('PELICAN: previous Auto QB cleanup failed') end
for _,key in ipairs({'PELICAN_YUNA_GUI_RECORDER','PELICAN_FF3_STATS_RECORDER'}) do
    local old=env[key]
    if old and (type(old.Stop)~='function' or old.Stop('REMOVED_WORKFLOW')~=true) then error('PELICAN: previous recorder cleanup unconfirmed') end
end
local pg = me:FindFirstChild('PlayerGui')
if not pg then error('PELICAN: PlayerGui not ready') end
local coreOK,core=pcall(function() return game:GetService('CoreGui') end)
if not coreOK then core=nil end
-- A standalone V13/probe may have a getter replacement. Require its acknowledgement.
for _, name in ipairs({'PELICAN_FF3_LIVE','PELICAN_YUNA_RETURN_TRACE','PELICAN_YUNA_CONTROL_TEST'}) do
    local old = pg:FindFirstChild(name)
    if old then
        local stop = old:FindFirstChild('Stop')
        if stop and stop:IsA('BindableEvent') then stop:Fire() end
        if old:GetAttribute('WrapperAbsent')~=true then error('PELICAN: legacy getter cleanup unconfirmed: '..name) end
        old:Destroy()
    end
end
local controller = {Version=VERSION, IsStopped=false}
local connections, events, counts, samples = {}, {}, {}, {}
local profile, lease, choice, pending, gui, status, autoButton, throwButton, copyButton
local lastAutoAttempt
controller.Feedback={Rating='NONE',Status='NO_THROW_TO_RATE'}
local receiverButton, receiverMenu, renderReceivers, awayButton, riskButton
local blacklist=env.PELICAN_FF3_WR_BLACKLIST
if type(blacklist)~='table' or getmetatable(blacklist)~=nil then blacklist={}; env.PELICAN_FF3_WR_BLACKLIST=blacklist end
local stopped, cleanupComplete, inTick, auto, throwing, expanded = false, false, false, true, true, false
local lastTick, nextDiscovery, nextSave = -math.huge, 0, 0
local gate, copyResult, fileResult = 'WAIT_GAME_STATE', 'NOT_REQUESTED', 'NOT_REQUESTED'
local fatalError, stopReason = 'NONE', 'NONE'
local attempts, sent, ambiguous, relinquishments, nativeCalls = 0, 0, 0, 0, 0
local receiverRejects,receiverRejectAt={},0
local arrivalRejects,arrivalResiduals={},{}
local blockedDecisions={}
local lastBlockedAt,lastBlockedKey=-math.huge,''
local opportunities, shotCache, modeChecks = {}, {}, {}
local planRound, planDeferred, maxPlanCalls = 0, 0, 0
local modeTransaction
local manualTool,manualConnection
local decisionHistory, candidateEvidence = {}, {}
local sequence, ownedAnimation, observedThrow
local cancelSequence, disposeAnimation
local clearGuide, cancelJump, forecastGuide, drawGuide, updateJump, requestJump
local assistance={jumpCount=0,guideChecks=0,maxGuideSeconds=0,
    jumpStatus='NOT_REQUESTED',jumpMethod='NONE'}
controller.groundGuide={status='WAIT_WINDOW',draws=0}
local animationStatus, animationSource = 'NOT_REQUESTED', 'NONE'
local lastSequenceOutcome='NONE'
local frameCalls,maxFrameCalls,maxHeartbeat = 0,0,0
local motionFrame=0
local maxTick=0
local fieldWaitSince, fieldWaitSeconds, initialFieldDiscovered, failureNotified = nil, 0, false, false
local function resetFieldWait() fieldWaitSince=nil; fieldWaitSeconds=0 end
local usedTools = setmetatable({}, {__mode='k'})
local possession = {tool=nil, model=nil, wasReady=false, epoch=0, since=0}
local lines={status='SEARCHING',ground=nil,los=nil,forward=nil,at=0,since=0,generation=0,
    parts=setmetatable({}, {__mode='k'}),markerCount=0,labels={},
    scan={q=core and {pg,core,workspace} or {pg,workspace},tail=core and 3 or 2,i=1,stack={},
        queued=setmetatable({}, {__mode='k'}),seen=setmetatable({}, {__mode='k'}),visited=0},
    goalToGo=false,readySource='NONE',fastStatus='NOT_CHECKED',rootChecked=-math.huge,rootDirty=true,rootNames={},
    complete=false,capped=false,negativeText=setmetatable({}, {__mode='k'})}
local V = Vector3.new
local function clean(x) return tostring(x):gsub('[\r\n|]', ' '):sub(1,180) end
local function log(kind, value)
    if #events>=32 then table.remove(events,1) end
    events[#events+1]=kind..'|'..clean(value)
end
local function setGate(value)
    if stopped then return end
    counts[value]=(counts[value] or 0)+1
    if gate~=value then gate=value; log('GATE',value) end
    if status then status.Text=(choice and choice.player.Name..' ' or '')..value:gsub('_',' '):sub(1,24) end
end
local function rememberBlocked(player,shot,reason,evidence)
    if not shot and not evidence then return end
    shot=shot or {mode=evidence.mode,variant=evidence.variant}
    local now=os.clock()
    local key=tostring(possession.epoch)..':'..player.Name..':'..tostring(shot.mode)..':'..tostring(reason)
    if key==lastBlockedKey and now-lastBlockedAt<1 then return end
    lastBlockedKey,lastBlockedAt=key,now
    local rows={string.format('at=%.3f epoch=%d target=%s mode=%s reason=%s margin=%s lane=%s marginDB=%s laneDB=%s safety=%s',
        now,possession.epoch,clean(player.Name),clean(shot.mode),clean(reason),tostring(shot.margin),tostring(shot.lane),clean(shot.marginDB or 'NONE'),clean(shot.laneDB or 'NONE'),clean(shot.safetyName or 'NONE'))}
    if shot.origin and shot.velocity and shot.arrival then
        rows[#rows+1]=string.format('TRAJECTORY t=%.6f origin=%.3f,%.3f,%.3f velocity=%.3f,%.3f,%.3f arrival=%.3f,%.3f,%.3f',
            shot.time,shot.origin.X,shot.origin.Y,shot.origin.Z,shot.velocity.X,shot.velocity.Y,shot.velocity.Z,shot.arrival.X,shot.arrival.Y,shot.arrival.Z)
    end
    for _,line in ipairs(candidateEvidence) do rows[#rows+1]='COMPARISON '..line end
    local function actor(label,s)
        if s then rows[#rows+1]=string.format('%s p=%.3f,%.3f,%.3f v=%.3f,%.3f,%.3f',label,s.p.X,s.p.Y,s.p.Z,s.v.X,s.v.Y,s.v.Z) end
    end
    actor('MARGIN_DB',shot.marginActor);actor('LANE_DB',shot.laneActor)
    local sample=samples[player];actor('WR',sample)
    if evidence then rows[#rows+1]='EVIDENCE_STAGE '..evidence.stage end
    if controller.history then controller.history.Block(player,shot,reason,sample,evidence) end
    blockedDecisions[#blockedDecisions+1]=table.concat(rows,' | ')
    if #blockedDecisions>8 then table.remove(blockedDecisions,1) end
end
local function finite(x) return type(x)=='number' and x==x and math.abs(x)<1e8 end
local ff3Options=context.FF3Options or {}
controller.Engine=PelicanFF3.New(context,me,PelicanBallistics)
controller.manualInput={untilAt=0}
if type(ff3Options)~='table' then error('PELICAN: FF3 options must be a table') end
controller.league={mode='CASUAL',requested=ff3Options.Profile or 'AUTO',source='DEFAULT',vipSeen=false,nextCheck=0,screenDepth=ff3Options.ScreenDepthYards or 3}
assert(({AUTO=true,CASUAL=true,LEAGUE=true})[controller.league.requested],'FF3.Profile must be AUTO, CASUAL or LEAGUE')
assert(finite(controller.league.screenDepth) and controller.league.screenDepth>0 and controller.league.screenDepth<=6,'FF3.ScreenDepthYards must be >0 and <=6')
assert(ff3Options.CoverageWindows==nil or type(ff3Options.CoverageWindows)=='boolean','FF3.CoverageWindows must be boolean')
controller.coverageWindows={enabled=ff3Options.CoverageWindows~=false}
assert(ff3Options.SafetyReads==nil or type(ff3Options.SafetyReads)=='boolean','FF3.SafetyReads must be boolean')
controller.safety={enabled=ff3Options.SafetyReads~=false}
controller.coverageMath={grades=0,verticalBands=0}
controller.reactivity={nextAt=0,checks=0,wakes=0,cachedPasses=0,motionHints=0,status='WAIT_SCENE'}
assert(ff3Options.ReactiveWindows==nil or type(ff3Options.ReactiveWindows)=='boolean','FF3.ReactiveWindows must be boolean')
controller.reactivity.enabled=ff3Options.ReactiveWindows~=false
controller.jumpTiming={delay=ff3Options.JumpDelaySeconds==nil and .075 or ff3Options.JumpDelaySeconds,status='NO_JUMP',observations=0,cancelled=0}
assert(finite(controller.jumpTiming.delay) and (controller.jumpTiming.delay==0 or controller.jumpTiming.delay>=.05 and controller.jumpTiming.delay<=.1),'FF3.JumpDelaySeconds must be 0 or 0.05 through 0.10')
assert(ff3Options.NativeJump==nil or type(ff3Options.NativeJump)=='boolean','FF3.NativeJump must be boolean')
controller.nativeJump={supported=ff3Options.NativeJump~=false,enabled=ff3Options.NativeJump~=false and (ff3Options.NativeJump==true or env.PELICAN_FF3_ENGINE_JUMP~=false),status='WAIT_CHEST_THREAT'}
env.PELICAN_FF3_ENGINE_JUMP=controller.nativeJump.enabled
assert(ff3Options.ComebackChat==nil or type(ff3Options.ComebackChat)=='boolean','FF3.ComebackChat must be boolean')
controller.comeback={enabled=ff3Options.ComebackChat~=false and env.PELICAN_FF3_COMEBACK_CHAT~=false,
    observations={},status='IDLE',attempts=0,outcome='NOT_REQUESTED',nextProbe=0}
if ff3Options.ComebackChat~=nil then controller.comeback.enabled=ff3Options.ComebackChat end
env.PELICAN_FF3_COMEBACK_CHAT=controller.comeback.enabled
assert(ff3Options.JumpBullet==nil or type(ff3Options.JumpBullet)=='boolean','FF3.JumpBullet must be boolean')
controller.jumpBullet={enabled=not controller.nativeJump.supported and (ff3Options.JumpBullet==true or ff3Options.JumpBullet==nil and env.PELICAN_FF3_JUMP_BULLET==true)}
env.PELICAN_FF3_JUMP_BULLET=controller.jumpBullet.enabled
-- Target-depth preference is independent of SAFE/MOD/TRUST and native input mode.
assert(ff3Options.OpenComfort==nil or type(ff3Options.OpenComfort)=='boolean','FF3.OpenComfort must be boolean')
controller.passPlan={deepYards=ff3Options.DeepYards or 20,openComfort=ff3Options.OpenComfort~=false}
controller.passPlan.preferJump=ff3Options.WideOpenJump~=false and not controller.passPlan.openComfort
function controller.passPlan.normalize(value)
    if type(value)=='string' then value=value:upper();if value=='NORMAL' or value=='DEEP' or value=='SHORT' then return value end end
end
controller.passPlan.mode=controller.passPlan.normalize(ff3Options.PassPlan or env.PELICAN_FF3_PASS_PLAN or 'NORMAL')
assert(controller.passPlan.mode,'FF3.PassPlan must be NORMAL, DEEP or SHORT')
assert(finite(controller.passPlan.deepYards) and controller.passPlan.deepYards>=6 and controller.passPlan.deepYards<=100,'FF3.DeepYards must be 6..100 yards')
assert(ff3Options.WideOpenJump==nil or type(ff3Options.WideOpenJump)=='boolean','FF3.WideOpenJump must be boolean')
env.PELICAN_FF3_PASS_PLAN=controller.passPlan.mode
-- Read-only friend checks run in one cancellable deferred worker, never in a solve.
controller.receiverFilter=(function()
    local f={cache=setmetatable({}, {__mode='k'}),pending=setmetatable({}, {__mode='k'}),queue={},status='ANY',checks=0}
    function f.normalize(value)
        if type(value)=='string' then value=value:upper();if value=='ANY' or value=='FRIENDS' then return value end end
    end
    f.mode=f.normalize(ff3Options.ReceiverFilter or env.PELICAN_FF3_RECEIVER_FILTER or 'ANY')
    assert(f.mode,'FF3.ReceiverFilter must be ANY or FRIENDS')
    env.PELICAN_FF3_RECEIVER_FILTER=f.mode;f.status=f.mode=='ANY' and 'ANY' or 'WAIT_FRIEND_CHECKS'
    local function uid(player)
        local id=player.UserId
        return type(id)=='number' and id==id and id>0 and id<1e15 and id%1==0 and id or nil
    end
    function f.friend(player,request)
        local id=uid(player);if not id then return false,'FRIENDSHIP_UNVERIFIED' end
        local saved=f.cache[player]
        if saved and saved.uid==id and os.clock()<saved.untilAt then
            if saved.friend then return true end
            return false,saved.reason
        end
        if request~=false and not f.pending[player] and #f.queue<CFG.MaxRoster then f.pending[player]=true;f.queue[#f.queue+1]=player end
        return false,'FRIENDSHIP_CHECK_PENDING'
    end
    function f.allowed(player)
        if f.mode=='ANY' then return true end
        return f.friend(player)
    end
    function f.cancel()
        local work=f.worker
        if work then
            work.active=false
            if work.thread and coroutine.status(work.thread)~='dead' then
                if coroutine.running()==work.thread or not task or type(task.cancel)~='function' or not pcall(task.cancel,work.thread) then
                    f.status='CLEANUP_UNCONFIRMED';return false
                end
            end
            f.worker=nil
        end
        f.queue={};f.pending=setmetatable({}, {__mode='k'})
        return true
    end
    function f.update(now)
        if stopped then return end
        if f.mode=='ANY' and (not (controller.comeback.enabled or controller.mag.enabled) or not auto or not throwing) then f.cancel();return end
        if f.worker then
            if now-f.worker.at>15 then
                local player=f.worker.player
                if not f.cancel() then return end
                f.cache[player]={uid=uid(player),friend=false,untilAt=now+30,reason='FRIENDSHIP_TIMEOUT'}
                f.status='LOOKUP_TIMEOUT'
            end
            return
        end
        if #f.queue==0 then return end
        if not task or type(task.defer)~='function' or type(task.cancel)~='function' then f.status='ASYNC_UNAVAILABLE';return end
        if not f.method then
            for _,name in ipairs({'IsFriendsWithAsync','IsFriendsWith'}) do
                local ok,fn=pcall(function() return me[name] end)
                if ok and type(fn)=='function' then f.method=name;f.lookup=fn;break end
            end
            if not f.method then f.method='UNAVAILABLE';f.status='FRIEND_API_UNAVAILABLE';return end
        end
        if not f.lookup then return end
        local player=table.remove(f.queue,1);local id=uid(player)
        if not id or player==me or player.Neutral or player.Team~=me.Team then f.pending[player]=nil;return end
        local work={active=true,at=now,player=player};f.worker=work;f.status='CHECKING'
        work.thread=task.defer(function()
            if stopped or not work.active or f.worker~=work then return end
            f.checks=f.checks+1
            local ok,result=pcall(f.lookup,me,id)
            if f.worker==work then
                f.worker=nil;f.pending[player]=nil
                if not stopped and work.active and uid(player)==id then
                    local friend=ok and result==true
                    local reason=not ok and 'FRIENDSHIP_LOOKUP_FAILED' or type(result)~='boolean' and 'FRIENDSHIP_UNVERIFIED' or 'FRIENDS_ONLY'
                    f.cache[player]={uid=id,friend=friend,untilAt=os.clock()+30,reason=reason}
                    f.status=friend and 'VERIFIED_FRIEND' or ok and type(result)=='boolean' and 'VERIFIED_NOT_FRIEND' or 'LOOKUP_FAILED'
                end
            end
        end)
    end
    function f.stop() return f.cancel() end
    return f
end)()
-- Added height is an explicit opt-in calibration trial, not a measured mag zone.
controller.mag=(function()
    local options=ff3Options.MagTrial or {}
    assert(type(options)=='table','FF3.MagTrial must be a table')
    assert(options.Enabled==nil or type(options.Enabled)=='boolean','MagTrial.Enabled must be boolean')
    local trusted=env.PELICAN_FF3_WR_TRUSTED
    if type(trusted)~='table' or getmetatable(trusted)~=nil then trusted={};env.PELICAN_FF3_WR_TRUSTED=trusted end
    local m={manual=trusted,extraY=options.ExtraY or .25}
    m.enabled=options.Enabled==true or options.Enabled==nil and env.PELICAN_FF3_MAG_TRIAL==true
    assert(finite(m.extraY) and m.extraY>0 and m.extraY<=.5,'MagTrial.ExtraY must be >0 and <=0.5 native lead units')
    env.PELICAN_FF3_MAG_TRIAL=m.enabled
    m.status=m.enabled and 'WAIT_TRUSTED_TRAJECTORY' or 'OFF'
    function m.Reject(reason) m.status=reason;return nil,reason end
    return m
end)()
assert(ff3Options.AdaptiveAngle==nil or type(ff3Options.AdaptiveAngle)=='boolean','FF3.AdaptiveAngle must be boolean')
controller.angle={enabled=ff3Options.AdaptiveAngle~=false and env.PELICAN_FF3_ADAPTIVE_ANGLE~=false,
    origins=setmetatable({}, {__mode='k'}),cache=setmetatable({}, {__mode='k'}),status='WAIT_SCENE',requests=0}
if ff3Options.AdaptiveAngle~=nil then controller.angle.enabled=ff3Options.AdaptiveAngle end
env.PELICAN_FF3_ADAPTIVE_ANGLE=controller.angle.enabled
-- Explicit application risk policies, not calibrated game catch windows.
local riskPolicy={profiles={MOD={margin=2,lane=CFG.ThrowLane,race=.08,lateral=3,turn=.25,arrivalSlack=.05},
    TRUST={margin=-2,lane=-4,race=-.02,lateral=6,turn=.5,arrivalSlack=.1}}}
-- Deliberate contest policy, not a measured FF3 catch radius/probability.
riskPolicy.burn={gap=4,contestFraction=.25,contestSeconds=.25}
function riskPolicy.normalize(value)
    if type(value)~='string' then return end
    value=value:upper();if value=='MODERATE' or value=='SAFE' then value='MOD' end
    return riskPolicy.profiles[value] and value or nil
end
riskPolicy.mode=riskPolicy.normalize(ff3Options.RiskMode or (riskPolicy.normalize(env.PELICAN_FF3_RISK_MODE) or 'MOD'))
assert(riskPolicy.mode,'FF3.RiskMode must be MOD or TRUST')
env.PELICAN_FF3_RISK_MODE=riskPolicy.mode
local closeBullet=ff3Options.CloseBullet
if closeBullet==nil then closeBullet={} end
if closeBullet==false then closeBullet={Enabled=false} end
assert(type(closeBullet)=='table','FF3.CloseBullet must be a table or false')
assert(closeBullet.Enabled==nil or type(closeBullet.Enabled)=='boolean','CloseBullet.Enabled must be boolean')
local touch={enabled=closeBullet.Enabled~=false,min=closeBullet.MinPower or 20,full=closeBullet.FullPowerYards,
    comfort=closeBullet.ComfortSeconds or .9,quick=closeBullet.WindowSeconds or .65,method='POWER',methodReason='NOT_PROBED',traces={},origins=setmetatable({}, {__mode='k'})}
assert(finite(touch.min) and touch.min>=1 and touch.min<95 and (touch.full==nil or finite(touch.full) and touch.full>0 and touch.full<=100)
    and finite(touch.comfort) and touch.comfort>=.3 and touch.comfort<=1.5 and finite(touch.quick) and touch.quick>=.2 and touch.quick<touch.comfort,'Invalid CloseBullet comfort/power policy')
-- BEGIN RETAINED HISTORY
-- Isolated scope keeps this optional recorder outside the native solve/release path.
controller.history=(function()
    local h={storage='NOT_STARTED',sync='OFF',dirty=false,lastDisk=-math.huge,lastSync=-math.huge,aliases={},aliasCount=0,blocked={}}
    local options=ff3Options.History
    if options==nil then options={} end
    if options==false then options={Enabled=false} end
    assert(type(options)=='table','FF3.History must be a table or false')
    h.enabled=options.Enabled~=false
    local cacheKey='PELICAN_FF3_HISTORY_V1'
    local schema='PELICAN_FF3_HISTORY_V1'
    local paths={'PELICAN_FF3_HISTORY_A.json','PELICAN_FF3_HISTORY_B.json'}
    local maxRecords,maxBytes=100,80000
    local codec,cache,data,runId,sessionId,started,ended
    local cfg=env.PELICAN_FF3_JSONBIN
    local accessKey,binId,requestFn
    local keyHeader='X-Access-Key'
    local async=type(task)=='table' and type(task.defer)=='function' and type(task.cancel)=='function'
    local interval=120
    local function number(n) return type(n)=='number' and n==n and math.abs(n)<1e12 end
    local function integer(n) return number(n) and n>=0 and n%1==0 end
    local function safe(value,depth,budget)
        if budget.n>=3000 then return nil end
        budget.n=budget.n+1
        if type(value)=='boolean' then return value end
        if number(value) then return value end
        if type(value)=='string' then return value:sub(1,100) end
        if type(value)~='table' or getmetatable(value)~=nil or depth>=6 then return nil end
        local out={};local n=0
        for k,v in pairs(value) do
            n=n+1;if n>128 then break end
            if type(k)=='string' and #k<=40 or integer(k) and k>=1 and k<=128 then out[k]=safe(v,depth+1,budget) end
        end
        return out
    end
    local kinds={run_start=true,throw=true,blocked=true,run_end=true,possession_end=true}
    local function valid(d)
        if type(d)~='table' or d.Schema~=schema or type(d.Writer)~='string' or #d.Writer<1 or #d.Writer>100
            or not integer(d.Revision) or type(d.Records)~='table' or #d.Records>maxRecords or type(d.Totals)~='table' then return false end
        local n=0
        for k,r in pairs(d.Records) do
            n=n+1
            if not integer(k) or k<1 or k>#d.Records or type(r)~='table' or type(r.Id)~='string' or #r.Id>150
                or type(r.Run)~='string' or #r.Run>100 or not integer(r.Seq) or r.Seq>d.Revision
                or not kinds[r.Kind] or type(r.Payload)~='table' or r.Id~=d.Writer..':'..r.Seq then return false end
        end
        if n~=#d.Records then return false end
        local previous=0;for _,r in ipairs(d.Records) do if r.Seq<=previous then return false end;previous=r.Seq end
        for k,v in pairs(d.Totals) do
            if not ({Runs=true,Requests=true,Accepted=true,Ambiguous=true,Blocked=true,Errors=true,Evicted=true})[k] or not integer(v) then return false end
        end
        return true
    end
    local function decode(text)
        if not codec or type(text)~='string' or #text>maxBytes+8192 then return end
        local ok,value=pcall(function() return codec:JSONDecode(text) end)
        if ok and valid(value) then return value end
        return nil,ok and type(value)=='table' and value.Schema~=schema and 'FOREIGN_SCHEMA' or 'INVALID'
    end
    local function guid()
        if codec then
            local ok,value=pcall(function() return codec:GenerateGUID(false) end)
            if ok and type(value)=='string' and #value>0 and #value<=90 then return value end
        end
        cache.serial=(cache.serial or 0)+1
        return tostring(os.time())..'-'..tostring(math.floor(os.clock()*1000000))..'-'..cache.serial
    end
    local function total(key) data.Totals[key]=(data.Totals[key] or 0)+1 end
    local function trim()
        while #data.Records>maxRecords do table.remove(data.Records,1);total('Evicted') end
    end
    local function encode()
        if h.RefreshCurrentSettings then h.RefreshCurrentSettings() end
        if controller.receiverEvidence and controller.receiverEvidence.SnapshotActive then controller.receiverEvidence.SnapshotActive() end
        if not codec then return end
        trim()
        while true do
            local ok,text=pcall(function() return codec:JSONEncode(data) end)
            if not ok or type(text)~='string' then h.storage='ENCODE_FAILED';return end
            if #text<=maxBytes then return text end
            if #data.Records==0 then h.storage='SIZE_INVALID';return end
            table.remove(data.Records,1);total('Evicted')
        end
    end
    function h.Append(kind,payload)
        if not h.enabled or not started or ended or not kinds[kind] then return end
        data.Revision=data.Revision+1
        local record={Id=data.Writer..':'..data.Revision,Seq=data.Revision,Run=runId,Session=sessionId,Kind=kind,
            Release='ff3-v29-launch-validation',Place=game.PlaceId,At=os.time(),Clock=os.clock(),Payload=safe(payload or {},0,{n=0}) or {}}
        data.Records[#data.Records+1]=record;trim();h.dirty=true
        if kind=='run_start' then total('Runs') elseif kind=='throw' then
            total('Requests');total(record.Payload.Api=='API_ACCEPTED_UNCONFIRMED' and 'Accepted' or 'Ambiguous')
        elseif kind=='blocked' then total('Blocked') elseif kind=='run_end' and record.Payload.Error then total('Errors') end
        return record.Id
    end
    function h.RefreshCurrentSettings()
        local e=controller.receiverEvidence
        if not started or ended or not data or not e then return end
        local settings=e.ReadSettings()
        if not next(settings) then return end -- preserve last verified snapshot; never substitute defaults
        local context=e.NativeContext()
        local control=touch.lastControl or {}
        local values={tostring(controller.safety.enabled),tostring(controller.reactivity.enabled),riskPolicy.mode,tostring(controller.coverageWindows.enabled),tostring(controller.jumpTiming.delay),controller.league.mode,tostring(controller.nativeJump.enabled),tostring(controller.passPlan.openComfort),controller.receiverFilter.mode,tostring(controller.angle.enabled),tostring(controller.mag.enabled),tostring(controller.mag.extraY),controller.passPlan.mode,tostring(controller.passPlan.deepYards),tostring(controller.passPlan.preferJump),table.concat(context.SignatureParts or {context.Signature or ''}),touch.method,touch.methodReason,tostring(control.Variant),tostring(control.Requested),tostring(control.Returned),tostring(control.Reason)}
        for _,mode in ipairs({'Bullet','Fit','Jump','Dive','Dime'}) do
            local value=settings[mode];values[#values+1]=value and string.format('%.17g,%.17g',value.X,value.Y) or 'UNAVAILABLE'
        end
        local signature=table.concat(values,':')
        if h.settingsSignature==signature then return end
        h.settingsSignature=signature
        data.CurrentSettings=safe({Session=sessionId,Run=runId,ObservedAt=os.time(),Leads=settings,NativeContext=context,
            Source='PELICAN_OWNED_SETTINGS',SafetyReads=controller.safety.enabled,ReactiveWindows=controller.reactivity.enabled,RiskMode=riskPolicy.mode,JumpDelaySeconds=controller.jumpTiming.delay,CoverageWindows=controller.coverageWindows.enabled,Profile=controller.league.mode,NativeJump=controller.nativeJump.enabled,OpenComfort=controller.passPlan.openComfort,ReceiverFilter=controller.receiverFilter.mode,AdaptiveAngle=controller.angle.enabled,MagTrial={Enabled=controller.mag.enabled,ExtraY=controller.mag.extraY,Calibration='MISSING'},PassPlan=controller.passPlan.mode,DeepYards=controller.passPlan.deepYards,WideOpenJump=controller.passPlan.preferJump,BulletControl=touch.lastControl,BulletMethod=touch.method,BulletMethodReason=touch.methodReason,CloseBullet={Enabled=touch.enabled,MinPower=touch.min,ComfortSeconds=touch.comfort,WindowSeconds=touch.quick}},0,{n=0})
        data.Revision=data.Revision+1;h.dirty=true
    end
    function h.Records() return data and data.Records or {} end
    function h.SessionKey() return sessionId end
    function h.AttachObservation(id,value)
        if not started or ended then return false end
        for _,record in ipairs(data.Records) do if record.Id==id and record.Kind=='throw' then
            record.Payload.Observation=safe(value,0,{n=0});data.Revision=data.Revision+1;h.dirty=true;return true
        end end
        return false
    end
    function h.AttachFeedback(id,value)
        if not started or ended then return false end
        for _,record in ipairs(data.Records) do if record.Id==id and record.Kind=='throw' then
            record.Payload.UserFeedback=safe(value,0,{n=0});data.Revision=data.Revision+1;h.dirty=true;return true
        end end
        return false
    end
    function h.Actor(name,s)
        if not s then return end
        if not h.aliases[name] then
            if h.aliasCount>=64 then return {Id='OTHER'} end
            h.aliasCount=h.aliasCount+1;h.aliases[name]='P'..h.aliasCount
        end
        return {Id=h.aliases[name],Position=h.Vector(s.p),Velocity=h.Vector(s.v),ObservedSpeed=s.observedSpeed,WalkSpeed=s.hum and s.hum.WalkSpeed}
    end
    function h.Vector(v)
        if not v then return end
        return {v.X,v.Y,v.Z}
    end
    function h.Shot(shot,player,s,api,source,defenders)
        if not h.enabled or not shot then return end
        local actors={}
        for i,d in ipairs(defenders or {}) do if i>12 then break end;actors[#actors+1]=h.Actor(d.name,d) end
        local comparisons={}
        local cached=player and shotCache[player]
        for _,mode in ipairs({'SoftBullet','QuickBullet','Bullet','Fit','Dime','Jump','JumpBullet','CoverageJump','MagDime'}) do
            local other=cached and cached.shots and cached.shots[mode]
            if other then comparisons[#comparisons+1]={Mode=mode,Power=other.power,Time=other.time,Arrival=h.Vector(other.arrival),
                Margin=other.margin,Lane=other.lane,DefenderETA=other.defenderETA,Age=os.clock()-other.at} end
        end
        return h.Append('throw',{Epoch=possession.epoch,Source=source or 'AUTO_QB',Api=api,Catch='UNKNOWN',
            Mode=shot.mode,Variant=shot.variant or shot.mode,NativeMode=shot.nativeMode,Risk=riskPolicy and riskPolicy.mode,
            JumpDelayTarget=controller.jumpTiming.delay,JumpObservedDelay=source~='MANUAL_AWAY' and sequence and sequence.jumpObservedDelay or nil,JumpTimingSource=source~='MANUAL_AWAY' and sequence and sequence.jumpTimingSource or nil,SafetyRead=shot.safetyRead,ContestedChestThreat=shot.contestedChestThreat,CoverageLayers=shot.coverageLayers,FitReason=shot.fitReason,FitComparison=shot.fitAlternativeVariant,FitSecondComparison=shot.fitSecondVariant,Profile=controller.league.mode,ProfileSource=controller.league.source,Screen=shot.screen,NativeCoverageJump=shot.nativeCoverageJump,OpenComfort=controller.passPlan.openComfort,JumpBulletReason=shot.jumpBulletReason,JumpBulletChest=shot.jumpBulletChest,ReceiverFilter=controller.receiverFilter.mode,PassPlan=controller.passPlan.mode,CatchDepthYards=shot.catchDepthYards,DeepComeback=shot.deepComeback,WideOpen=shot.wideOpen,WideMargin=shot.wideMargin,WideLane=shot.wideLane,JumpPreferred=shot.jumpPreferred,
            Power=shot.power,RequestedPower=shot.requestedPower,PowerMethod=shot.powerMethod,Time=shot.time,
            Origin=h.Vector(shot.origin),Velocity=h.Vector(shot.velocity),Arrival=h.Vector(shot.arrival),Gravity=CFG.Gravity,
            MinimumFlight=shot.minimumFlight,PowerPolicyReason=shot.powerReason,CloseBulletEnabled=touch.enabled,
            Receiver=h.Actor(player and player.Name or 'AWAY',s),Comparisons=comparisons,Defenders=actors,DefenderCount=#(defenders or {}),
            Margin=shot.margin,Lane=shot.lane,DefenderETA=shot.defenderETA,ReceiverResidual=shot.receiverResidual,TrustBurn=shot.trustBurn,
            LeadSettings=controller.receiverEvidence and controller.receiverEvidence.ReadSettings(),
            EffectiveYLead=shot.effectiveYLead,VerticalLeadControlActive=shot.verticalLeadControlActive,
            LeadControls=controller.receiverEvidence and controller.receiverEvidence.Bindings(shot),
            NativeContext=controller.receiverEvidence and controller.receiverEvidence.NativeContext(),
            Lead=shot.appliedLead and {shot.appliedLead.X,shot.appliedLead.Y},ManualInput=shot.nativeInput,
            MagTrial=shot.magTrial,MagExtraY=shot.magExtraY,MagTrustSource=shot.magTrustSource,
            MagBaseLead=shot.magBaseLead and {shot.magBaseLead.X,shot.magBaseLead.Y},MagCatchCalibration=shot.magTrial and 'MISSING; ANGLE_REQUIRED_UNVERIFIED' or nil,
            ActualAngleDegrees=shot.actualAngle,AdaptiveAngle=shot.angleControl~=nil,AngleRequest=shot.angleControl,NativeAngleAdjustment=shot.nativeAngleAdjustment,EndzoneTarget=shot.endzoneTarget,
            InputKind=shot.nativeInputKind,Ping=shot.networkPing,DistanceYards=shot.passYards,
            FitReason=shot.fitReason,ComparedMode=shot.fitAlternativeVariant,ComparedTime=shot.fitAlternativeTime,
            ComparedDBETA=shot.fitAlternativeDB,OverTop=shot.safetyOverTop,ClearBurn=shot.clearBurn,
            LOS=lines.status,LOSDirection=h.Vector(lines.forward),LOSPosition=h.Vector(lines.los),
            Jump=assistance.jumpStatus,Animation=animationStatus})
    end
    function h.Block(player,shot,reason,s,evidence)
        if not h.enabled or not started then return end
        local stage=evidence and evidence.stage or 'PLANNER_CANDIDATE'
        local key=tostring(shot.variant or shot.mode)..':'..tostring(reason)..':'..stage
        if h.blocked[key] and os.clock()-h.blocked[key]<10 then return end
        -- Fixed-size throttle map, independent of roster/usernames.
        local n=0;for _ in pairs(h.blocked) do n=n+1 end;if n>=64 and not h.blocked[key] then h.blocked={} end
        h.blocked[key]=os.clock()
        local trials={};local cache=shotCache[player]
        if cache and (cache.model~=player.Character or cache.epoch~=possession.epoch or cache.generation~=lines.generation) then cache=nil end
        for _,variant in ipairs({'SoftBullet','QuickBullet','Bullet','Fit','Dime','Jump','JumpBullet','CoverageJump','MagDime'}) do
            local previous=cache and cache.shots[variant]
            local rejected=receiverRejects[player.Name..'/'..variant]
            if previous or rejected then
                trials[#trials+1]={Variant=variant,LastPlanningFailure=rejected,
                    FailureAge=rejected and math.max(0,os.clock()-receiverRejectAt),
                    ReturnedAtAge=previous and math.max(0,os.clock()-previous.at),
                    Time=previous and previous.time,Power=previous and previous.power}
            end
        end
        h.Append('blocked',{Epoch=possession.epoch,Reason=reason,Mode=shot.mode,Variant=shot.variant,
            EvidenceStage=stage,TrajectoryAge=shot.at and math.max(0,os.clock()-shot.at),
            SolverFailure=evidence and evidence.failure,ModeTrials=trials,
            ModeTrialsScope='LAST_ENGINE_RETURNS_AND_LAST_PLANNING_FAILURES; NOT_CURRENT_COVERAGE',
            BulletControlScope='LAST_GLOBAL_CONTROL_TRACE; NOT_RECEIVER_PROOF',
            Power=shot.power,RequestedPower=shot.requestedPower,PowerMethod=shot.powerMethod,Time=shot.time,
            MinimumFlight=shot.minimumFlight,PowerPolicyReason=shot.powerReason,BulletControl=touch.lastControl,
            Origin=h.Vector(shot.origin),Velocity=h.Vector(shot.velocity),Arrival=h.Vector(shot.arrival),
            Margin=shot.margin,Lane=shot.lane,Receiver=h.Actor(player.Name,s),
            Risk=riskPolicy.mode,Ping=shot.networkPing,DirectLane=shot.directLane,
            DefenderETA=shot.defenderETA,ReceiverETA=shot.receiverETA,RaceAdvantage=shot.raceAdvantage,
            RouteLateral=shot.routeLateral,ReceiverTurn=shot.receiverTurn,OverTop=shot.safetyOverTop,BurnCandidate=shot.burnCandidate,TrustBurn=shot.trustBurn,
            FitReason=shot.fitReason,FitComparison=shot.fitAlternativeVariant,FitSecondComparison=shot.fitSecondVariant,
            PlanReason=shot.planReason,ReleaseBlocked=shot.releaseBlocked,SafetyRead=shot.safetyRead,ContestedChestThreat=shot.contestedChestThreat,
            MarginDefender=h.Actor(shot.marginDB or 'NONE',shot.marginActor),LaneDefender=h.Actor(shot.laneDB or 'NONE',shot.laneActor)})
    end
    function h.Flush()
        if not h.enabled or not started or not h.dirty or h.flushing then return end
        if cache.diskUnsafe then return end
        if not codec then h.storage='NO_JSON_MEMORY_ONLY';return end
        if not h.canWrite then return end
        local text=encode();if not text then return end
        local revision=data.Revision
        local slot=cache.nextSlot or 1
        h.diskIO=true;h.flushing=true
        local ok=pcall(writefile,paths[slot],text)
        if not ok then h.diskIO=false;h.flushing=false;cache.diskUnsafe=true;h.storage='WRITE_FAILED_MEMORY_ONLY';return end
        if type(readfile)=='function' then
            local readOK,saved=pcall(readfile,paths[slot])
            if not readOK or saved~=text then h.diskIO=false;h.flushing=false;cache.diskUnsafe=true;h.storage='READBACK_FAILED_MEMORY_ONLY';return end
            h.storage='READBACK_VERIFIED'
        else h.storage='WRITE_ACCEPTED_NO_READBACK' end
        if cache.diskUnsafe then h.storage='IO_UNCERTAIN_MEMORY_ONLY' end
        h.savedRevision=revision
        h.diskIO=false;h.flushing=false;cache.nextSlot=slot==1 and 2 or 1
        if data.Revision==revision then h.dirty=false end
        h.lastDisk=os.clock()
    end
    local function response(method,body)
        local options={Url='https://api.jsonbin.io/v3/b/'..binId..(method=='GET' and '/latest' or ''),
            Method=method,Headers={[keyHeader]=accessKey,['X-Bin-Meta']='true',['User-Agent']='PelicanFF3History/26.21'},Timeout=15}
        if body then options.Headers['Content-Type']='application/json';options.Headers['X-Bin-Versioning']='false';options.Body=body end
        h.netIO=method
        local ok,result=pcall(requestFn,options)
        h.netIO=nil
        if not ok or type(result)~='table' then return nil,'NETWORK_FAILED' end
        if result.StatusCode~=200 then return nil,'HTTP_'..tostring(tonumber(result.StatusCode) or 0) end
        if type(result.Body)~='string' or #result.Body>maxBytes+8192 then return nil,'RESPONSE_SIZE' end
        local parsedOK,parsed=pcall(function() return codec:JSONDecode(result.Body) end)
        if not parsedOK or type(parsed)~='table' or type(parsed.metadata)~='table' or parsed.metadata.private~=true
            or type(parsed.record)~='table' then return nil,'PRIVATE_RESPONSE_NOT_VERIFIED' end
        return parsed.record
    end
    local function equal(a,b,depth)
        if type(a)~=type(b) then return false end
        if type(a)~='table' then return a==b end
        if depth>10 then return false end
        for k,v in pairs(a) do if not equal(v,b[k],depth+1) then return false end end
        for k in pairs(b) do if a[k]==nil then return false end end
        return true
    end
    function h.Snapshot(currentSession)
        local text=encode();if not text then return end
        local snapshot=decode(text);if not snapshot then return end
        if currentSession then
            local records={}
            for _,record in ipairs(snapshot.Records) do if record.Session==sessionId then records[#records+1]=record end end
            snapshot.Records=records;snapshot.Scope='CURRENT_SESSION';snapshot.Session=sessionId
            if snapshot.CurrentSettings and snapshot.CurrentSettings.Session~=sessionId then snapshot.CurrentSettings=nil end
            snapshot.TotalsScope='RETAINED_SESSION_RECORDS';snapshot.RetainedOnly=true
            while true do
                local totals={}
                local function count(key) totals[key]=(totals[key] or 0)+1 end
                for _,record in ipairs(records) do
                    if record.Kind=='run_start' then count('Runs')
                    elseif record.Kind=='throw' then count('Requests');count(record.Payload.Api=='API_ACCEPTED_UNCONFIRMED' and 'Accepted' or 'Ambiguous')
                    elseif record.Kind=='blocked' then count('Blocked')
                    elseif record.Kind=='run_end' and record.Payload.Error then count('Errors') end
                end
                snapshot.Totals=totals
                local ok,encoded=pcall(function() return codec:JSONEncode(snapshot) end)
                if not ok or type(encoded)~='string' then return end
                if #encoded<=maxBytes then text=encoded;break end
                if #records==0 then return end
                table.remove(records,1)
            end
        end
        return text,snapshot
    end
    function h.Sync(currentSession)
        local body,snapshot=h.Snapshot(currentSession)
        if not body then h.sync='SNAPSHOT_INVALID';return end
        local remote,why=response('GET')
        if not remote then h.sync=why;return end
        local empty=next(remote)==nil
        if remote.Schema=='PELICAN_FF3_HISTORY_EMPTY_V1' then
            empty=true;for k in pairs(remote) do if k~='Schema' then empty=false end end
        end
        if empty and cfg.Initialize==true then -- explicitly marked/empty dedicated bin only
        elseif not valid(remote) then h.sync='FOREIGN_SCHEMA_PRESERVED';return
        elseif remote.Writer~=snapshot.Writer then h.sync='OTHER_WRITER_PRESERVED';return
        elseif remote.Revision>snapshot.Revision then h.sync='REMOTE_AHEAD_PRESERVED';return
        elseif remote.Scope~=nil and remote.Scope~='CURRENT_SESSION' then h.sync='FOREIGN_SCOPE_PRESERVED';return end
        if valid(remote) and remote.Revision==snapshot.Revision then
            if equal(remote,snapshot,0) then h.syncedRevision=snapshot.Revision;h.sync='READBACK_VERIFIED';return end
            -- The explicit companion switches the same writer between full and
            -- current-session views. Other same-revision conflicts stay refused.
            if remote.Scope==snapshot.Scope then h.sync='REVISION_CONFLICT_PRESERVED';return end
        end
        local saved,err=response('PUT',body)
        if not saved or not equal(snapshot,saved,0) then cache.remoteUnsafe=true;h.sync=err or 'PUT_ECHO_MISMATCH_NO_RETRY';return end
        local confirmed,readError=response('GET')
        if not confirmed or not equal(snapshot,confirmed,0) then cache.remoteUnsafe=true;h.sync=readError or 'READBACK_MISMATCH_NO_RETRY';return end
        h.syncedRevision=snapshot.Revision;h.sync='READBACK_VERIFIED'
    end
    local function schedule(field,fn,job)
        local token={at=os.clock(),job=job};h[field]=token
        token.thread=task.defer(function()
            if ended or h[field]~=token then return end
            local ok=pcall(fn)
            if not ok then
                if field=='netWorker' then h.sync='WORKER_FAILED_NO_RETRY';cache.remoteUnsafe=true
                else h.storage='WORKER_FAILED_MEMORY_ONLY';cache.diskUnsafe=true end
            end
            if h[field]==token then h[field]=nil end
        end)
        return token
    end
    function h.RequestUpload()
        if ended or not started or not h.enabled then return nil,'HISTORY_NOT_RUNNING' end
        if not h.remoteReady then return nil,h.sync end
        if cache.remoteUnsafe then return nil,'IO_UNCERTAIN_NO_RETRY' end
        if h.netWorker then return nil,'UPLOAD_BUSY' end
        h.uploadSerial=(h.uploadSerial or 0)+1
        local job={Id=h.uploadSerial,State='UPLOADING',Scope=cfg.CurrentSessionOnly and 'CURRENT_SESSION' or 'FULL_HISTORY'}
        h.upload=job;h.lastSync=os.clock();h.sync='SYNCING'
        schedule('netWorker',function()
            local ok=pcall(h.Sync,cfg.CurrentSessionOnly==true)
            if not ok then h.sync='WORKER_FAILED_NO_RETRY';cache.remoteUnsafe=true end
            job.State=h.sync;job.Revision=h.sync=='READBACK_VERIFIED' and h.syncedRevision or nil
        end,job)
        return job
    end
    function h.CancelUpload(job)
        if not job or h.upload~=job then return true end
        if not h.netWorker or h.netWorker.job~=job then
            if job.State=='UPLOADING' then job.State='CANCELLED' end
            return true
        end
        if h.netWorker and h.netWorker.job==job then
            local token=h.netWorker
            if h.netIO then cache.remoteUnsafe=true end
            if not pcall(task.cancel,token.thread) then return false end
            h.netWorker=nil
        end
        job.State='CANCELLED';h.sync=cache.remoteUnsafe and 'STOPPED_IO_UNCERTAIN_NO_RETRY' or 'READY'
        return true
    end
    function h.ConfigureJSONBin(value)
        if ended or not started then return false,'HISTORY_NOT_RUNNING' end
        if h.netWorker then return false,'UPLOAD_BUSY' end
        h.remoteReady=false
        if type(value)~='table' or type(value.BinId)~='string' or #value.BinId~=24 or not value.BinId:match('^%x+$')
            or value.AccessKey~=nil and value.MasterKey~=nil then h.sync='CONFIG_INVALID';return false,h.sync end
        local key=value.MasterKey or value.AccessKey
        if type(key)~='string' or #key<1 then h.sync='CONFIG_INVALID';return false,h.sync end
        for _,name in ipairs({'Initialize','ManualOnly','CurrentSessionOnly'}) do
            if value[name]~=nil and type(value[name])~='boolean' then h.sync='CONFIG_INVALID';return false,h.sync end
        end
        local seconds=value.IntervalSeconds or 120
        if not number(seconds) or seconds<60 or seconds>3600 then h.sync='INTERVAL_INVALID';return false,h.sync end
        if not codec then h.sync='JSON_UNAVAILABLE';return false,h.sync end
        if not async then h.sync='ASYNC_UNAVAILABLE';return false,h.sync end
        requestFn=request or http_request or (type(syn)=='table' and syn.request) or (type(http)=='table' and http.request)
        if type(requestFn)~='function' then h.sync='HTTP_UNAVAILABLE';return false,h.sync end
        cfg={BinId=value.BinId,Initialize=value.Initialize==true,ManualOnly=value.ManualOnly==true,CurrentSessionOnly=value.CurrentSessionOnly==true}
        binId=value.BinId;accessKey=key;keyHeader=value.MasterKey~=nil and 'X-Master-Key' or 'X-Access-Key';interval=seconds
        h.remoteReady=true;h.sync=cache.remoteUnsafe and 'PREVIOUS_IO_UNCERTAIN_NO_RETRY' or 'READY'
        h.lastSync=os.clock()-interval+10
        return true,h.sync
    end
    function h.Update(now)
        if not h.enabled or not started or ended then return end
        if now>=(h.nextSettingsAt or 0) then h.nextSettingsAt=now+1;h.RefreshCurrentSettings() end
        if h.diskWorker and now-h.diskWorker.at>20 then
            local token=h.diskWorker
            if pcall(task.cancel,token.thread) then h.diskWorker=nil end
            cache.diskUnsafe=true;h.storage='TIMEOUT_MEMORY_ONLY'
        end
        if h.netWorker and now-h.netWorker.at>20 then
            local token=h.netWorker
            if pcall(task.cancel,token.thread) then h.netWorker=nil end
            cache.remoteUnsafe=true;h.sync='TIMEOUT_NO_RETRY'
            if h.upload and h.upload.State=='UPLOADING' then h.upload.State=h.sync end
        end
        if h.dirty and now-h.lastDisk>=10 and not h.diskWorker and h.canWrite and not cache.diskUnsafe then
            h.lastDisk=now
            if async then schedule('diskWorker',h.Flush) end -- synchronous fallback is confined to preserve/stop
        end
        if h.remoteReady and not cfg.ManualOnly and not cache.remoteUnsafe and not h.netWorker and now-h.lastSync>=interval
            and h.syncedRevision~=data.Revision and (h.sync=='READY' or h.sync=='READBACK_VERIFIED') then
            h.lastSync=now;h.sync='SYNCING';schedule('netWorker',function() h.Sync(cfg.CurrentSessionOnly) end)
        end
    end
    function h.Start()
        if ended or started or not h.enabled then h.storage='OFF';return end
        local ok,value=pcall(function() return game:GetService('HttpService') end)
        if ok and value and type(value.JSONEncode)=='function' and type(value.JSONDecode)=='function' then codec=value end
        cache=env[cacheKey]
        if type(cache)~='table' or getmetatable(cache)~=nil then cache={};env[cacheKey]=cache end
        if valid(cache.data) then data=cache.data end
        h.canWrite=type(writefile)=='function' and type(readfile)=='function'
        local sawInvalid,unreadable,foreign=false,false,false
        local bestSlot
        if codec and type(readfile)=='function' then
            for i,path in ipairs(paths) do
                local exists=true
                if type(isfile)=='function' then local checkOK,result=pcall(isfile,path);if checkOK and type(result)=='boolean' then exists=result else unreadable=true;exists=false end end
                if exists then
                    local readOK,text=pcall(readfile,path)
                    if readOK then
                        local candidate,reason=decode(text)
                        if reason=='FOREIGN_SCHEMA' then foreign=true end
                        if candidate and (not data or candidate.Revision>data.Revision) then data=candidate;bestSlot=i
                        elseif not candidate then sawInvalid=true end
                    else
                        local message=tostring(text):lower()
                        local missing=message:find('not found',1,true) or message:find('does not exist',1,true) or message:find('no such file',1,true)
                        if type(isfile)=='function' or not missing then unreadable=true end
                    end
                end
            end
        end
        if ended then return end
        if bestSlot then cache.nextSlot=bestSlot==1 and 2 or 1 end
        if foreign or unreadable or sawInvalid and not data then cache.diskUnsafe=true end
        if not data then data={Schema=schema,Writer=guid(),Revision=0,Records={},Totals={}} end
        cache.data=data;runId=guid()
        if type(cache.sessionId)~='string' or #cache.sessionId<1 or #cache.sessionId>100 or cache.sessionJobId~=game.JobId then
            cache.sessionId=guid();cache.sessionJobId=game.JobId -- server ID stays in memory, never in history
        end
        sessionId=cache.sessionId;started=true
        h.storage=not codec and 'NO_JSON_MEMORY_ONLY' or cache.diskUnsafe and 'UNREADABLE_PRESERVED_MEMORY_ONLY'
            or type(readfile)~='function' and 'NO_READFILE_MEMORY_ONLY' or not h.canWrite and 'NO_FILES_MEMORY_ONLY' or 'READY'
        h.Append('run_start',{Runtime=VERSION,PreviousRecords=#data.Records,DiskRecovered=bestSlot~=nil})
        if cfg~=nil then h.ConfigureJSONBin(cfg) end
    end
    function h.Export()
        if not started then return nil,'OFF' end
        local text=encode()
        if not text then return nil,'JSON_UNAVAILABLE' end
        if type(setclipboard)~='function' then return nil,'CLIPBOARD_UNAVAILABLE' end
        local ok=pcall(setclipboard,text)
        return ok,ok and 'API_ACCEPTED' or 'COPY_FAILED'
    end
    function h.Report()
        return 'HISTORY_STORAGE|'..h.storage..'\nHISTORY_RECORDS|'..tostring(data and #data.Records or 0)
            ..'\nHISTORY_JSONBIN|'..h.sync..'\nHISTORY_SYNCED_REVISION|'..tostring(h.syncedRevision or 'NONE')
            ..'\nHISTORY_UPLOAD_MODE|'..(type(cfg)=='table' and cfg.ManualOnly and 'MANUAL_ONLY' or 'AUTOMATIC')
            ..'\nHISTORY_UPLOAD_RESULT|'..(h.upload and h.upload.State or 'NONE')
            ..'\nHISTORY_REVISION|'..tostring(data and data.Revision or 0)..'\nHISTORY_SAVED_REVISION|'..tostring(h.savedRevision or 'NONE')..'\nHISTORY_LIMIT|100_RECORDS_AND_80000_BYTES; OUTCOMES_UNKNOWN; NO_AUTO_TUNING'
    end
    function h.Stop(reason,hasError)
        if ended then return true end
        if not started then ended=true;return true end
        if not h.ending then h.Append('run_end',{Reason=reason,Error=hasError==true});h.ending=true end
        for _,field in ipairs({'netWorker','diskWorker'}) do
            local token=h[field]
            if token then
                h[field]=nil
                if field=='netWorker' and h.netIO then cache.remoteUnsafe=true;h.sync='STOPPED_IO_UNCERTAIN_NO_RETRY'
                elseif field=='diskWorker' and h.diskIO then cache.diskUnsafe=true;h.storage='IO_UNCERTAIN_MEMORY_ONLY' end
                local ok=pcall(task.cancel,token.thread)
                if not ok then h[field]=token;return false end
                if field=='diskWorker' then h.diskIO=false;h.flushing=false end
            end
        end
        -- A synchronous COPY/file API may be yielding on another callback.
        -- Do not confirm cleanup until it returns; replacement stays blocked.
        if h.flushing then cache.diskUnsafe=true;h.storage='IO_UNCERTAIN_MEMORY_ONLY';return false end
        if h.upload and h.upload.State=='UPLOADING' then h.upload.State='CANCELLED' end
        h.Flush();ended=true;accessKey=nil
        return h.netWorker==nil and h.diskWorker==nil
    end
    return h
end)()
-- END RETAINED HISTORY
function controller.MarkThrow(rating)
    if stopped or (rating~='MISS' and rating~='BAD_THROW') then return false end
    if not lastAutoAttempt then
        local records=controller.history.Records()
        for i=#records,1,-1 do
            local record=records[i]
            if record.Kind=='throw' and record.Session==controller.history.SessionKey() and record.Payload.Source=='AUTO_QB' then
                lastAutoAttempt={throwId=record.Id,target=record.Payload.Receiver and record.Payload.Receiver.Id or 'RECORDED_AUTO'}
                break
            end
        end
    end
    if not lastAutoAttempt then controller.Feedback.Status='NO_THROW_TO_RATE';return false end
    local value={Rating=rating,At=os.time(),Source='USER_REPORTED',Target=lastAutoAttempt.target,
        LaunchStatus=lastAutoAttempt.receipt and lastAutoAttempt.receipt.State or 'UNOBSERVED'}
    lastAutoAttempt.feedback=value
    local saved=lastAutoAttempt.throwId and controller.history.AttachFeedback(lastAutoAttempt.throwId,value)
    controller.Feedback={Rating=rating,Status=saved and 'SAVED_TO_HISTORY' or 'SESSION_ONLY',Target=value.Target,ThrowId=lastAutoAttempt.throwId}
    log('USER_FEEDBACK',rating..' '..value.Target)
    return true
end

local function closePower(player,quick)
    if not touch.enabled then return end
    local model=player.Character
    local target=model and model:FindFirstChild('Head')
    local root=model and model:FindFirstChild('HumanoidRootPart')
    local head=me.Character and me.Character:FindFirstChild('Head')
    if not target or not root or not head or not profile then return end
    local v=root.AssemblyLinearVelocity;local speed=math.sqrt(v.X*v.X+v.Z*v.Z)
    local origin=head.Position
    local known=touch.origins[player]
    if known and known.profile==profile and known.epoch==possession.epoch and os.clock()-known.at<=CFG.CacheAge then
        origin=known.origin+(head.Position-known.head)
    end
    local lead=profile.leads.Bullet;local ping=me:GetNetworkPing()
    if not finite(ping) or ping<0 then return end
    local function estimate(time)
        local x=target.Position.X+v.X*(time+ping)+(speed>0 and v.X/speed*lead.X or 0)-origin.X
        local z=target.Position.Z+v.Z*(time+ping)+(speed>0 and v.Z/speed*lead.X or 0)-origin.Z
        local y=target.Position.Y+lead.Y-origin.Y
        -- Estimate a power request only. Native output supplies the actual
        -- flight, lead, origin and low-arc trajectory, then coverage grades it.
        return math.floor(math.max(touch.min,math.min(94,math.sqrt((x*x+z*z)/(time*time)+(y/time+CFG.Gravity*time/2)^2))))
    end
    local gentle=estimate(touch.comfort)
    if quick then local power=estimate(touch.quick);if power<=gentle then return end;return power,touch.quick end
    return gentle,touch.comfort
end
for _,key in ipairs({'MovementGuide','PredictiveJump'}) do
    if ff3Options[key]~=nil and type(ff3Options[key])~='boolean' then error('PELICAN: '..key..' must be boolean') end
end
for _,key in ipairs({'ReceiverSwitchYards'}) do
    local value=ff3Options[key]
    if value~=nil then
        if not finite(value) or value<1 or value>100 then error('PELICAN: '..key..' must be 1 to 100 yards') end
        CFG[key]=value
    end
end
local function nativeVector(x)
    if x==nil then return end
    local kind=typeof(x)
    if kind=='vector' then
        if finite(x.x) and finite(x.y) and finite(x.z) then return V(x.x,x.y,x.z) end
    elseif kind=='Vector3' or type(x)=='table' then
        if finite(x.X) and finite(x.Y) and finite(x.Z) then return x end
    end
end
local function vector(x) return nativeVector(x)~=nil end
local function flat(v) return V(v.X,0,v.Z) end
local function clamp(x,a,b) return math.max(a,math.min(b,x)) end
local function instance(v,k)
    return typeof(v)=='Instance' and v:IsA(k)
end
local function body(player)
    local model=player and player.Character
    if not model or not model:IsDescendantOf(workspace) then return end
    local hum,root,head=model:FindFirstChildOfClass('Humanoid'),model:FindFirstChild('HumanoidRootPart'),model:FindFirstChild('Head')
    if not hum or hum.Health<=0 or not root or not head or not vector(root.Position) or not vector(head.Position) then return end
    return model,root,head,hum
end
local function receiverKey(player)
    if type(player.UserId)=='number' and player.UserId>0 and player.UserId<1e15 and player.UserId==math.floor(player.UserId) then
        return 'UID:'..tostring(player.UserId)
    end
    return 'NAME:'..player.Name
end
function controller.IsBlacklisted(player) return blacklist[receiverKey(player)]==true end
local function teammate(player)
    if player==me or not me.Team or me.Neutral or player.Neutral or player.Team~=me.Team then return false end
    if controller.IsBlacklisted(player) then return false end
    return body(player)~=nil and Players:GetPlayerFromCharacter(player.Character)==player
end
local function ownsLock()
    if not lease then return false end
    local q=lease.q
    return rawget(q,'Locked')==true and rawget(q,'LockedOnto')==lease.model and rawget(q,'LockedOntoName')==lease.name
end
local function restoreLock()
    if not lease then return end
    if ownsLock() then
        rawset(lease.q,'Locked',lease.before[1]); rawset(lease.q,'LockedOnto',lease.before[2]); rawset(lease.q,'LockedOntoName',lease.before[3])
    else relinquishments=relinquishments+1; log('LOCK','External edit preserved') end
    lease=nil
end
local function lock(player)
    if stopped or not profile or not teammate(player) or not controller.receiverFilter.allowed(player) then return false end
    local q=profile.q
    if lease and (lease.q~=q or not ownsLock()) then restoreLock(); return false end
    if not lease then
        -- Deliberate native/manual locks belong to the user. AUTO must not steal them.
        if q.Locked then return false end
        lease={q=q,before={rawget(q,'Locked'),rawget(q,'LockedOnto'),rawget(q,'LockedOntoName')}}
    end
    lease.model,lease.name=player.Character,player.Name
    rawset(q,'LockedOnto',lease.model); rawset(q,'LockedOntoName',lease.name); rawset(q,'Locked',true)
    return true
end
local function clearWindows()
    candidateEvidence={}
    for k in pairs(opportunities) do opportunities[k]=nil end
    for k in pairs(shotCache) do shotCache[k]=nil end
end
local function restoreModeTransaction()
    local m=modeTransaction
    if not m then return true end
    modeTransaction=nil
    local q=m.q
    local owned=q.AutoThrowType==m.auto and rawget(m.auto,'Enabled')==false and rawget(q,'SelectedType')==m.mode
    if rawget(m.auto,'Enabled')==false then rawset(m.auto,'Enabled',m.enabled) end
    if rawget(q,'SelectedType')==m.mode then rawset(q,'SelectedType',m.selected) end
    for _,field in ipairs(m.fields or {}) do
        if rawget(field.object,field.key)==field.written then rawset(field.object,field.key,field.before)
        else owned=false end
    end
    if m.worker and coroutine.status(m.worker)=='suspended' and type(coroutine.close)=='function' then pcall(coroutine.close,m.worker) end
    if not owned then log('MODE','External edit preserved during solve') end
    return owned
end
local function releaseChoice(keepWindows)
    if clearGuide then clearGuide() end
    if cancelJump then cancelJump('SELECTION_RELEASED') end
    if cancelSequence then cancelSequence('SELECTION_RELEASED') end
    choice=nil; restoreModeTransaction(); restoreLock(); if not keepWindows then clearWindows() end
end
function controller.SetBlacklisted(player,value)
    if stopped or not instance(player,'Player') or player==me then return false end
    local key=receiverKey(player)
    blacklist[key]=value==true and true or nil
    if value then controller.mag.manual[key]=nil end
    if value and controller.league.screen and controller.league.screen.player==player then controller.league.ClearScreen('BLACKLISTED') end
    log('BLACKLIST',player.Name..' '..tostring(value==true))
    opportunities[player]=nil; shotCache[player]=nil
    if value and choice and choice.player==player then releaseChoice() end
    if renderReceivers then renderReceivers() end
    return true
end
function controller.GetReceiverState(player)
    if controller.IsBlacklisted(player) then return 'BLOCKED' end
    return controller.mag.manual[receiverKey(player)]==true and 'TRUSTED' or 'NORMAL'
end
function controller.SetReceiverState(player,value)
    if stopped or not instance(player,'Player') or player==me or not ({NORMAL=true,BLOCKED=true,TRUSTED=true})[value] then return false end
    local key=receiverKey(player)
    if value=='TRUSTED' and key:sub(1,4)~='UID:' then return false end
    releaseChoice()
    blacklist[key]=value=='BLOCKED' and true or nil
    controller.mag.manual[key]=value=='TRUSTED' and true or nil
    log('RECEIVER_STATE',value)
    if renderReceivers then renderReceivers() end
    return true
end
function controller.mag.Source(player,request)
    if not teammate(player) then return end
    if controller.mag.manual[receiverKey(player)]==true then return 'MANUAL' end
    if controller.receiverFilter.friend(player,request) then return 'FRIEND' end
end
function controller.mag.Allowed(player)
    if not controller.mag.enabled then return false end
    return controller.mag.Source(player)~=nil
end
controller.field={}
function controller.field.QBLimit(root,direction)
    if not lines.goalToGo then return .5 end
    direction=direction or lines.forward
    local size,cf=root and root.Size,root and root.CFrame
    if not direction or not vector(size) or not cf or not vector(cf.RightVector) or not vector(cf.LookVector) then return .5 end
    -- Goal-line straddling uses the measured root footprint, not the receiver's
    -- downfield distance or an end-zone exemption for an already-crossed QB.
    return math.max(.5,math.abs(cf.RightVector:Dot(direction))*size.X/2+math.abs(cf.LookVector:Dot(direction))*size.Z/2)
end
function controller.field.QBPast(root)
    local depth=lines.los and lines.forward and flat(root.Position-lines.los):Dot(lines.forward) or math.huge
    local limit=controller.field.QBLimit(root)
    controller.field.lastDepth,controller.field.lastLimit=depth,limit
    return depth>limit
end

-- LOS geometry is preserved from the earlier FF3 reports: the observed ground
-- and full-width blue/yellow strips (or straight Beams). Direction is never
-- inferred from camera facing, receiver movement, team names, or the QB spawn.
local function groundIssue(o)
    if not o then return 'MISSING' end
    if not instance(o,'BasePart') then return 'NOT_BASEPART' end
    if not o.Parent or not o:IsDescendantOf(workspace) then return 'DETACHED' end
    if not o.Anchored then return 'NOT_ANCHORED' end
    local s=o.Size
    if math.abs(s.X-225)>=.6 or math.abs(s.Y-1)>=.3 or math.abs(s.Z-420)>=.6 then return 'SIZE_MISMATCH' end
    local c=o.CFrame
    if (o.Position-V(0,2.5,0)).Magnitude>=1.5 then return 'WORLD_POSITION_MISMATCH' end
    if c.UpVector.Y<=.999 or math.abs(c.RightVector.X)<=.999 or math.abs(c.LookVector.Z)<=.999 then return 'ORIENTATION_MISMATCH' end
    return 'ACCEPTED'
end
local function groundShape(o) return groundIssue(o)=='ACCEPTED' end
local function observedGround()
    -- Exact path confirmed by the earlier live G166 report; a name never
    -- substitutes for the same current geometry/ancestry validation.
    local models=workspace:FindFirstChild('Models')
    if not models then return nil,'MISSING_MODELS' end
    local field=models:FindFirstChild('Field')
    if not field then return nil,'MISSING_FIELD' end
    local ground=field:FindFirstChild('Ground')
    return ground,groundIssue(ground)
end
local function retainObservedGround()
    local observed,why=observedGround()
    lines.knownGroundIssue=why
    if why=='ACCEPTED' and (not lines.ground or not groundShape(lines.ground)) then
        lines.ground=observed; lines.groundSource='OBSERVED_PATH'
    end
end
local function groundReason()
    if lines.groundAmbiguous then return 'AMBIGUOUS_GROUND_REFERENCES' end
    if not lines.ground then return 'NOT_DISCOVERED' end
    return groundIssue(lines.ground)
end
local function describeGround(o)
    if not o then return 'NONE' end
    if not instance(o,'BasePart') then return 'class='..clean(o.ClassName) end
    return string.format('class=%s size=%.3f,%.3f,%.3f position=%.3f,%.3f,%.3f anchored=%s',
        o.ClassName,o.Size.X,o.Size.Y,o.Size.Z,o.Position.X,o.Position.Y,o.Position.Z,tostring(o.Anchored))
        ..string.format(' upY=%.4f rightX=%.4f lookZ=%.4f',o.CFrame.UpVector.Y,o.CFrame.RightVector.X,o.CFrame.LookVector.Z)
end
local observedLineNames={'LineDown','LineTogo'}
local function observedLine(o)
    -- V2 live evidence identifies these root-level Parts. Names retain candidates
    -- before replication finishes; current geometry still decides acceptance.
    return instance(o,'BasePart') and o.Parent==workspace and (o.Name=='LineDown' or o.Name=='LineTogo')
end
local function retainObservedLines()
    -- Two direct lookups recover late configuration/replacement without a new
    -- global sweep, per-Part listeners, or depending on the scan's seen set.
    for _,name in ipairs(observedLineNames) do
        local o=workspace:FindFirstChild(name)
        if observedLine(o) then lines.parts[o]=true end
    end
end
local function partCandidate(o)
    if not instance(o,'BasePart') or not o.Anchored then return false end
    local s=o.Size; local width=math.max(s.X,s.Z)
    return s.Y<=3 and math.min(s.X,s.Z)<=5 and width>=30 and width<=175 and math.abs(o.Position.X)<=85
        and math.abs(o.Position.Z)<=153 and math.abs(o.Position.Y-3)<4 and o.CFrame.UpVector.Y>=.98
end
local function colorRole(c)
    if c.B>.65 and c.B>c.R+.3 and c.R<.4 and c.G<.85 then return 'BLUE' end
    if c.R>.75 and c.G>.45 and c.B<.4 then return 'YELLOW' end
end
local function markerCandidate(o)
    -- Retain plausible strip geometry even while hidden or using another color;
    -- marker() rechecks current color/visibility every read, without extra listeners.
    if partCandidate(o) then return true end
    if not instance(o,'Beam') or not o.Attachment0 or not o.Attachment1
        or math.abs(o.CurveSize0)>.1 or math.abs(o.CurveSize1)>.1 then return false end
    local a,b=o.Attachment0.WorldPosition,o.Attachment1.WorldPosition
    local d,p=b-a,(a+b)*.5
    return math.abs(d.X)>=30 and math.abs(d.X)<=175 and math.abs(d.Z)<=5 and math.abs(d.Y)<=3
        and math.abs(p.X)<=85 and math.abs(p.Z)<=153 and math.abs(p.Y-3)<4
end
local function enqueueLine(o)
    local scan=lines.scan
    if scan.seen[o] or scan.queued[o] then return end
    scan.tail=scan.tail+1; scan.q[scan.tail]=o; scan.queued[o]=true; lines.complete=false
end
local function downValue(raw)
    local text=raw:gsub('<[^>]*>',''):gsub('^%s+',''):gsub('%s+$','')
    local lower=text:lower()
    if lower:match('^%d+%a*%s*&%s*goal$') or lower:match('^%d+%a*%s+and%s+goal$') then return 'GOAL' end
    local yards=tonumber(text:match('^[1-4]%a%a%s*&%s*(%d+)$'))
    if yards and yards>=1 and yards<=30 then return yards end
end
local function scanLines()
    local scan=lines.scan; local work=0; local deadline=os.clock()+.0015
    while work<96 and os.clock()<deadline do
        local frame=scan.stack[#scan.stack]; local o
        if frame then
            if frame.i<=frame.n then
                o=frame.children[frame.i]; frame.children[frame.i]=nil; frame.i=frame.i+1
            else scan.stack[#scan.stack]=nil end
        else
            o=scan.q[scan.i]
            if not o then lines.complete=true; lines.initialComplete=true; scan.q={}; scan.i=1; scan.tail=0; break end
            scan.q[scan.i]=nil; scan.i=scan.i+1; scan.queued[o]=nil
        end
        work=work+1
        if o and not scan.seen[o] then
            scan.seen[o]=true; scan.visited=scan.visited+1
            if o==workspace or o.Parent then
                if groundShape(o) then
                    if lines.ground and groundShape(lines.ground) and lines.ground~=o then lines.groundAmbiguous=true; lines.ambiguousGround=describeGround(o)
                    else lines.ground=o; lines.groundSource='SCAN' end
                elseif observedLine(o) or markerCandidate(o) then
                    lines.parts[o]=true
                elseif instance(o,'TextLabel') or instance(o,'TextButton') then
                    if not (gui and o:IsDescendantOf(gui)) then
                        if #lines.labels<256 then lines.labels[#lines.labels+1]=o
                        elseif downValue(o.Text) or controller.league.VipText(o.Text) then
                            for i,old in ipairs(lines.labels) do
                                if not old.Parent or lines.negativeText[old] and not controller.league.VipText(old.Text) then lines.labels[i]=o; break end
                            end
                        end
                    end
                end
                if not instance(o,'Humanoid') and not (instance(o,'Model') and o:FindFirstChildOfClass('Humanoid')) then
                    local children=o:GetChildren()
                    if #children>0 then scan.stack[#scan.stack+1]={children=children,n=#children,i=1} end
                end
            end
        end
    end
end
local function marker(o,ground)
    if not o.Parent or not o:IsDescendantOf(workspace) then return end
    local cf=ground.CFrame; local center,dx,dz,height,role
    if instance(o,'BasePart') then
        role=colorRole(o.Color)
        local white=o.Color.R>.7 and o.Color.G>.7 and o.Color.B>.7
        if not role and not white or not o.Anchored or o.Transparency>.65 or o.CFrame.UpVector.Y<.98 then return end
        local sz,c=o.Size,o.CFrame
        dx=math.abs(c.RightVector:Dot(cf.RightVector))*sz.X+math.abs(c.LookVector:Dot(cf.RightVector))*sz.Z
        dz=math.abs(c.RightVector:Dot(cf.LookVector))*sz.X+math.abs(c.LookVector:Dot(cf.LookVector))*sz.Z
        center,height=o.Position,sz.Y
    else
        if not o.Enabled or not o.Attachment0 or not o.Attachment1 or math.abs(o.CurveSize0)>.1 or math.abs(o.CurveSize1)>.1 then return end
        for _,endpoint in ipairs({o.Attachment0,o.Attachment1}) do
            local at=endpoint.Parent
            for _=1,6 do
                if not at or at==workspace then break end
                if instance(at,'BasePart') and not at.Anchored or instance(at,'Model') and at:FindFirstChildOfClass('Humanoid') then return end
                at=at.Parent
            end
        end
        for _,k in ipairs(o.Color.Keypoints) do local r=colorRole(k.Value); if not r or role and r~=role then return end; role=r end
        for _,k in ipairs(o.Transparency.Keypoints) do if k.Value>.65 then return end end
        local a,b=o.Attachment0.WorldPosition,o.Attachment1.WorldPosition
        local d=cf:VectorToObjectSpace(b-a); center=(a+b)*.5; dx,dz,height=math.abs(d.X),math.abs(d.Z),math.abs(d.Y)
    end
    local p=cf:PointToObjectSpace(center)
    if dx<30 or dx>175 or dz>5 or height>3 or math.abs(p.X)>85 or math.abs(p.Y-.5)>4 or math.abs(p.Z)>153 then return end
    if not role then
        if math.abs(math.abs(p.Z)-150)<.6 and math.abs(dx-160)<1 and math.abs(dz-.25)<.1 then role='GOAL' else return end
    end
    return role,p.Z,p.X-dx/2,p.X+dx/2
end
local function namedFieldReady(now,ground,goalOnly)
    local known,why=observedGround()
    if why~='ACCEPTED' or known~=ground then lines.fastStatus='KNOWN_GROUND_UNVERIFIED'; return false end
    local blue=workspace:FindFirstChild('LineDown')
    local yellow=workspace:FindFirstChild('LineTogo')
    if lines.rootNames.blue~=blue or lines.rootNames.yellow~=yellow then lines.rootDirty=true end
    if lines.rootDirty or now-lines.rootChecked>=.5 then
        local children=workspace:GetChildren()
        if #children>4096 then lines.fastStatus='ROOT_CHECK_LIMIT'; return false end
        local blueCount,yellowCount=0,0
        for _,child in ipairs(children) do
            if child.Name=='LineDown' then blueCount=blueCount+1 end
            if child.Name=='LineTogo' then yellowCount=yellowCount+1 end
            if markerCandidate(child) then lines.parts[child]=true end
            if child~=ground and groundShape(child) then
                lines.groundAmbiguous=true; lines.ambiguousGround=describeGround(child)
            end
        end
        lines.rootNames={blue=blue,yellow=yellow,blueCount=blueCount,yellowCount=yellowCount}
        lines.rootDirty=false; lines.rootChecked=now
    end
    if lines.groundAmbiguous then lines.fastStatus='GROUND_AMBIGUOUS'; return false end
    if lines.rootNames.blueCount~=1 or not goalOnly and lines.rootNames.yellowCount~=1 then lines.fastStatus='NAMED_ROOTS_MISSING_OR_DUPLICATE'; return false end
    local entries={{blue,'BLUE'}}
    if not goalOnly then entries[#entries+1]={yellow,'YELLOW'} end
    for _,entry in ipairs(entries) do
        local object,expected=entry[1],entry[2]
        if not observedLine(object) then lines.fastStatus='NAMED_ROOT_CLASS_OR_ANCESTRY'; return false end
        local role,_,lo,hi=marker(object,ground)
        if role~=expected or hi-lo<130 or hi-lo>175 or math.abs((lo+hi)/2)>=5 then
            lines.fastStatus='NAMED_ROOT_GEOMETRY_COLOR_OR_VISIBILITY'; return false
        end
    end
    lines.fastStatus=goalOnly and 'VALIDATED_NAMED_BLUE_ONLY' or 'VALIDATED_NAMED_ROOT_PAIR'
    return true
end
local function downReading()
    local result,conflict,goalToGo
    for _,o in ipairs(lines.labels) do
        if o.Parent and lines.negativeText[o]~=o.Text then
            local raw=o.Text
            local yards=downValue(raw)
            if yards then
                local shown=o:IsDescendantOf(pg) or core and o:IsDescendantOf(core); local at=o
                for _=1,16 do
                    if not at then break end
                    if instance(at,'GuiObject') and not at.Visible or instance(at,'LayerCollector') and not at.Enabled then shown=false; break end
                    at=at.Parent
                end
                local cam=workspace.CurrentCamera
                if shown and (not cam or o.AbsolutePosition.Y<cam.ViewportSize.Y*.4) then
                    if yards=='GOAL' then goalToGo=true end
                    if result and result~=yards then conflict='CONFLICTING_DOWN_HUD' end
                    result=yards
                end
            else lines.negativeText[o]=raw end
        end
    end
    if conflict then return nil,conflict,goalToGo==true end
    return result,nil,goalToGo==true
end
local function readLines(now)
    retainObservedGround()
    retainObservedLines()
    local ground=lines.ground
    local function missing(reason)
        lines.status=reason; lines.los=nil; lines.forward=nil; lines.since=0; lines.readySource='NONE'; return false
    end
    local yards,conflict,goalToGo=downReading()
    if lines.goalToGo~=goalToGo then lines.generation=lines.generation+1 end
    lines.goalToGo=goalToGo
    if conflict then return missing(conflict) end
    -- The bound applies to actual marker geometry, never the number of visited
    -- map objects or unrelated Beams. It recovers as markers disappear/hide.
    lines.capped=false; lines.markerCount=0
    if not ground or not groundShape(ground) or lines.groundAmbiguous then return missing('LOS_GROUND_UNKNOWN') end
    local namedReady=namedFieldReady(now,ground,goalToGo)
    if not lines.initialComplete and not namedReady then return missing('LOS_SEARCHING') end
    if lines.groundAmbiguous then return missing('LOS_GROUND_UNKNOWN') end
    local clusters={BLUE={},YELLOW={},GOAL={}}; local inspected=0
    for o in pairs(lines.parts) do
        inspected=inspected+1
        if inspected>512 then lines.capped=true; return missing('LOS_CANDIDATE_LIMIT') end
        local role,z,lo,hi
        if not o.Parent or not o:IsDescendantOf(workspace) then lines.parts[o]=nil
        else role,z,lo,hi=marker(o,ground) end
        if role then
            lines.markerCount=lines.markerCount+1
            if lines.markerCount>128 then lines.capped=true; return missing('LOS_MARKER_LIMIT') end
            local groups=clusters[role]; local group
            for _,g in ipairs(groups) do if math.abs(g.z-z)<.3 then group=g; break end end
            if not group then group={z=z,segments={}}; groups[#groups+1]=group end
            group.segments[#group.segments+1]={lo=lo,hi=hi}
        end
    end
    local valid={BLUE={},YELLOW={},GOAL={}}
    for role,groups in pairs(clusters) do
        for _,g in ipairs(groups) do
            table.sort(g.segments,function(a,b) return a.lo<b.lo end)
            local lo,hi=g.segments[1].lo,g.segments[1].hi; local continuous=true
            for i=2,#g.segments do local s=g.segments[i]; if s.lo>hi+2 then continuous=false end; hi=math.max(hi,s.hi) end
            if continuous and hi-lo>=130 and hi-lo<=175 and math.abs((hi+lo)/2)<5 then valid[role][#valid[role]+1]=g end
        end
    end
    if #valid.BLUE~=1 then return missing('LOS_BLUE_MISSING_OR_AMBIGUOUS') end
    local blue,yellow=valid.BLUE[1],valid.YELLOW[1]
    local cf=ground.CFrame
    local los=ground.Position+cf.UpVector*.5-cf.LookVector*blue.z
    local delta,targetZ
    if goalToGo then
        -- LineDown is retained/validated as BLUE; a yellow first-down marker
        -- beyond the goal line is not required. Prefer a verified pair at this
        -- same LOS, otherwise require nearest-end-zone and QB-side agreement.
        if lines.confirmedGround==ground and lines.confirmedTeam==me.Team and lines.confirmedEpoch==possession.epoch
            and lines.confirmedLos and flat(lines.confirmedLos-los).Magnitude<.05 then
            local dir=lines.confirmedForward
            if dir then targetZ=dir:Dot(cf.LookVector)<0 and 150 or -150 end
        end
        if not targetZ then
            if math.abs(blue.z)<.05 then return missing('GOAL_DIRECTION_UNVERIFIED') end
            targetZ=blue.z>0 and 150 or -150
        end
        delta=targetZ-blue.z
        -- LOS can coincide with the goal stripe; receivers still have usable
        -- end-zone space beyond it. Never flip direction toward midfield there.
        if math.abs(delta)<.05 then delta=targetZ>0 and 1 or -1
        elseif (targetZ>0 and delta<0 or targetZ<0 and delta>0) then return missing('GOAL_LOS_BEYOND_TARGET_ENDZONE') end
        local _,root=body(me)
        local direction=cf.LookVector*(delta>0 and -1 or 1)
        if not root then return missing('GOAL_DIRECTION_WAIT_QB') end
        if not lines.confirmedLos or lines.confirmedGround~=ground or lines.confirmedTeam~=me.Team
            or lines.confirmedEpoch~=possession.epoch or flat(lines.confirmedLos-los).Magnitude>=.05 then
            if flat(root.Position-los):Dot(direction)>controller.field.QBLimit(root,direction) then return missing('GOAL_DIRECTION_QB_SIDE_CONFLICT') end
        end
    else
        if #valid.YELLOW~=1 then return missing('LOS_YELLOW_MISSING_OR_AMBIGUOUS') end
        delta=yellow.z-blue.z;targetZ=yellow.z
        if math.abs(delta)<2 or math.abs(delta)>90 then return missing('LOS_LINE_DISTANCE_INVALID') end
        if type(yards)=='number' and math.abs(math.abs(delta)/3-yards)>.8 then return missing('LOS_DOWN_HUD_MISMATCH') end
    end
    local forward=cf.LookVector*(delta>0 and -1 or 1)
    local same=lines.los and flat(lines.los-los).Magnitude<.05 and lines.forward:Dot(forward)>.99
    local sameMeaning=lines.confirmedLos and flat(lines.confirmedLos-los).Magnitude<.05
        and lines.confirmedForward:Dot(forward)>.99 and math.abs(lines.confirmedTargetZ-targetZ)<.05
        and lines.confirmedGround==ground
    if not sameMeaning then
        lines.generation=lines.generation+1
        log('LOS',string.format('z=%.2f forwardZ=%.0f',los.Z,forward.Z))
    end
    if not same or not sameMeaning then lines.since=now end
    lines.confirmedLos,lines.confirmedForward,lines.confirmedTargetZ,lines.confirmedGround=los,forward,targetZ,ground
    lines.confirmedTeam,lines.confirmedEpoch=me.Team,possession.epoch
    lines.los,lines.forward,lines.at=los,forward,now
    lines.readySource=goalToGo and 'GOAL_VALIDATED_BLUE_LINE' or namedReady and 'VALIDATED_NAMED_ROOT_PAIR' or 'COMPLETE_BACKGROUND_SCAN'
    lines.status=now-lines.since>=.25 and 'OBSERVED_LINES_STABLE' or 'LOS_SETTLING'
    return lines.status=='OBSERVED_LINES_STABLE'
end
local function downfield(point)
    return lines.los and lines.forward and flat(point-lines.los):Dot(lines.forward) or -math.huge
end
function controller.passPlan.observe(s,player)
    if not lines.los or not lines.forward or lines.status~='OBSERVED_LINES_STABLE' or not possession.wasReady then return end
    local depth=downfield(s.p)/3
    if s.depthEpoch~=possession.epoch or s.depthGeneration~=lines.generation or s.depthTeam~=player.Team then
        s.depthPeakYards=depth;s.depthEpoch=possession.epoch;s.depthGeneration=lines.generation;s.depthTeam=player.Team
    else s.depthPeakYards=math.max(s.depthPeakYards or depth,depth) end
end
function controller.passPlan.assess(shot,receiver)
    local p=controller.passPlan
    local verified=lines.los~=nil and lines.forward~=nil and lines.status=='OBSERVED_LINES_STABLE'
    shot.catchDepthYards=verified and downfield(shot.arrival)/3 or nil
    shot.deepTarget=shot.catchDepthYards~=nil and shot.catchDepthYards>=p.deepYards
    shot.endzoneTarget=verified and controller.field.InEndzone(shot.arrival) or false
    local current=verified and downfield(receiver.p)/3 or nil
    shot.deepComeback=verified and receiver.depthEpoch==possession.epoch and receiver.depthGeneration==lines.generation
        and finite(receiver.depthPeakYards) and receiver.depthPeakYards>=p.deepYards
        and current<=receiver.depthPeakYards-CFG.MinMotionTravel/3
        and flat(receiver.v):Dot(lines.forward)<=-CFG.MinMoveSpeed or false
    -- A wide-open policy uses the existing safety-surplus scales; these are
    -- application preferences, not calibrated FF3 catch/interception radii.
    local ping=shot.networkPing
    shot.wideOpen=finite(ping) and ping>=0 and (shot.wideMargin or shot.margin)>=CFG.ThrowMargin*2 and (shot.wideLane or shot.lane)>=CFG.ThrowLane*2
        and not shot.safetyOverTop and shot.defenderETA>shot.time+ping or false
    shot.planAllowed=p.mode=='NORMAL' or verified and (p.mode=='DEEP' and (shot.deepTarget or shot.deepComeback or shot.endzoneTarget)
        or p.mode=='SHORT' and (not shot.deepTarget or shot.wideOpen)) or false
    shot.planReason=shot.planAllowed and 'PASS_PLAN_ALLOWED' or (p.mode=='DEEP' and 'DEEP_OR_COMEBACK_ONLY' or 'SHORT_DEEP_NOT_WIDE_OPEN')
    shot.jumpPreferred=p.preferJump and shot.mode=='Jump' and shot.wideOpen or false
    if p.openComfort and shot.mode=='Jump' and not shot.nativeCoverageJump then shot.planAllowed=false;shot.planReason='ENGINE_JUMP_DISABLED_FOR_OPEN_COMFORT' end
    if p.preferJump and shot.mode=='Jump' and not shot.nativeCoverageJump and not shot.wideOpen then shot.planAllowed=false;shot.planReason='JUMP_NOT_WIDE_OPEN_BEFORE_DEFENSE' end
    if shot.screen then
        shot.planAllowed=verified and controller.league.mode=='LEAGUE' and shot.mode=='Bullet' and shot.catchDepthYards<=0
        shot.planReason=shot.planAllowed and 'EXPLICIT_CURRENT_POSSESSION_SCREEN' or 'SCREEN_ARRIVAL_NOT_BEHIND_LOS'
    end
    return shot.planAllowed
end
local function onField(point)
    if not lines.ground then return false end
    local p=lines.ground.CFrame:PointToObjectSpace(point)
    return math.abs(p.X)<=80 and math.abs(p.Z)<=180
end
function controller.field.InEndzone(point)
    if not lines.ground or not lines.forward or lines.status~='OBSERVED_LINES_STABLE' then return false end
    -- Reuse the existing validated field frame, +/-150 goal stripes and +/-180
    -- end bounds already used by LOS/AntiOOB; never infer direction from camera.
    local cf=lines.ground.CFrame;local p=cf:PointToObjectSpace(point)
    local direction=lines.forward:Dot(cf.LookVector)<0 and 1 or -1
    return math.abs(p.X)<=80 and p.Z*direction>=150 and p.Z*direction<=180
end
function controller.field.BeyondMinimum(point)
    local depth=downfield(point)
    return depth>=0 and (lines.goalToGo or controller.field.InEndzone(point) or depth>=CFG.MinDownfieldYards*3)
end
function touch.fullAllowed(shot)
    if shot.screen and controller.league.mode=='LEAGUE' then shot.powerReason='EXPLICIT_ARMED_SCREEN_RECEIVER_PREPARED';return true end
    if not touch.enabled then return true end
    local power=shot.power or shot.velocity and shot.velocity.Magnitude
    local minimum=power and power>=94.5 and touch.comfort or shot.variant=='SoftBullet' and touch.comfort*.95 or touch.quick
    shot.minimumFlight=minimum
    if not finite(shot.time) or shot.time<minimum then shot.powerReason='ENGINE_FLIGHT_TOO_FAST';return false end
    if power and power<94.5 then shot.powerReason='ENGINE_FLIGHT_COMFORT_CHECKED';return true end
    -- Distance/actual flight policy; a changed mode label cannot bypass it.
    local yards=shot.passYards or shot.arrival and shot.origin and flat(shot.arrival-shot.origin).Magnitude/3
    local allowed=not touch.full or yards~=nil and yards>=touch.full
    shot.powerReason=allowed and 'FULL_POWER_DISTANCE_AND_FLIGHT_CHECKED' or 'FULL_POWER_TOO_CLOSE'
    return allowed
end
function touch.record(player,variant,requested,returned,reason)
    touch.lastControl={Variant=variant,Method=touch.method,Requested= requested,Returned=returned,Reason=reason}
    local rows=touch.traces
    rows[#rows+1]=string.format('%s %s method=%s requested=%s returned=%s %s',player.Name,variant,touch.method,tostring(requested),tostring(returned),reason)
    if #rows>8 then table.remove(rows,1) end
end
function touch.angle(player,power)
    local _,root,head=body(player);local _,_,qbHead=body(me)
    if not head or not qbHead then return end
    local origin=qbHead.Position
    local cache=shotCache[player];local base=cache and cache.shots.Bullet
    if base and base.qbModel==me.Character and os.clock()-base.at<=CFG.CacheAge then origin=base.origin end
    local v=flat(root.AssemblyLinearVelocity);local lead=profile.leads.Bullet;local ping=me:GetNetworkPing()
    if not finite(ping) or ping<0 then return end
    local time=flat(head.Position-origin).Magnitude/power;local angle
    for _=1,3 do
        local target=head.Position+v*(time+ping)+(v.Magnitude>0 and v.Unit*lead.X or V())+V(0,lead.Y,0)
        local r=flat(target-origin).Magnitude;local h=target.Y-origin.Y
        local disc=power^4-CFG.Gravity*(CFG.Gravity*r*r+2*h*power*power)
        if r<=0 or disc<0 then return end
        angle=math.atan((power*power-math.sqrt(disc))/(CFG.Gravity*r))
        time=r/(power*math.cos(angle))
    end
    -- This angle is only an input to the audited native Angle/power solver.
    -- Its final output, not this estimate, supplies the released trajectory.
    return math.deg(angle) -- native Angle/UI input is degrees (live setting 45)
end
local function onLineAdded(o)
    if controller.receiverEvidence then controller.receiverEvidence.OnAdded(o) end
    if stopped then return end
    if o.Parent==workspace then lines.rootDirty=true end
    if observedLine(o) then lines.parts[o]=true end
    if groundShape(o) or partCandidate(o) then enqueueLine(o)
    elseif instance(o,'Beam') then
        -- Ignore Yuna's constantly recreated trajectory visuals. Only observed
        -- field-spanning marker geometry joins the long-lived discovery queue.
        if lines.ground and marker(o,lines.ground) then enqueueLine(o) end
    elseif instance(o,'TextLabel') or instance(o,'TextButton') then
        -- Read after the bounded scan resumes, so Parent-before-Text creation
        -- still discovers a newly recreated scoreboard. No per-label listeners.
        if not (gui and o:IsDescendantOf(gui)) then enqueueLine(o) end
    elseif instance(o,'Folder') or instance(o,'Model') then
        if not (gui and o:IsDescendantOf(gui)) then enqueueLine(o) end
    end
end
function controller.GetReport()
    local selectedRisk=riskPolicy.profiles[riskPolicy.mode]
    local rows={VERSION,'PLACE|'..tostring(game.PlaceId),'STATE|'..(stopped and 'STOPPED' or 'RUNNING'),
        'GATE|'..gate,'AUTO|'..tostring(auto),'THROW|'..tostring(throwing),'RISK_MODE|'..riskPolicy.mode,'PASS_PLAN|'..controller.passPlan.mode,
        'USER_FEEDBACK|'..controller.Feedback.Rating,'USER_FEEDBACK_STATUS|'..controller.Feedback.Status,
        'RECEIVER_FILTER|'..controller.receiverFilter.mode,'FRIEND_LOOKUP_STATUS|'..controller.receiverFilter.status,'FRIEND_LOOKUP_METHOD|'..(controller.receiverFilter.method or 'NOT_USED'),'FRIEND_LOOKUP_CALLS|'..controller.receiverFilter.checks,
        'PLAY_PROFILE|'..controller.league.mode,'PLAY_PROFILE_REQUEST|'..controller.league.requested,'PLAY_PROFILE_SOURCE|'..controller.league.source,
        'VIP_HINT_SEEN|'..tostring(controller.league.vipSeen),'VIP_POLICY|VISIBLE_EXACT_TOP_HUD_HINT; PRIVATE_SERVER_NOT_PROOF_OF_LEAGUE; EXPLICIT_PROFILE_OVERRIDES',
        'SCREEN_STATUS|'..tostring(controller.league.screenStatus or 'OFF'),'SCREEN_TARGET|'..(controller.league.screen and controller.league.screen.player.Name or 'NONE'),
        'SCREEN_POLICY|EXPLICIT_CURRENT_POSSESSION; STATIONARY_SELECTED_TEAMMATE_ONLY; BULLET_ONLY; ARRIVAL_BEHIND_VERIFIED_LOS; STRICT_COVERAGE',
        'SCREEN_MAX_BEHIND_LOS_YARDS|'..controller.league.screenDepth,
        'ENGINE_COVERAGE_JUMP|'..tostring(controller.nativeJump.enabled),'ENGINE_JUMP_POLICY|OWN_JUMP_LEAD_AND_ENGINE_CONTROLS; FRESH_CHEST_THREAT_REQUIRED; SAFE_ORDINARY_BULLET_VETO; CATCH_WINDOW_UNCALIBRATED',
        'LEAGUE_COVERAGE_POLICY|WHOLE_ENGINE_PATH_AND_ARRIVAL; DEFENDER_PING_BUDGET; GEOMETRIC_LAYERS_NOT_ASSIGNED_ROLES; FIT_WINDOW_REQUIRES_FRESH_BULLET_AND_DIME',
        'SHARED_COVERAGE_WINDOWS|'..tostring(controller.coverageWindows.enabled),'SHARED_COVERAGE_SCOPE|CASUAL_AND_LEAGUE; ORIGINAL_CASUAL_UI_AND_RECEIVER_FILTERS_RETAINED',
        'OPEN_COMFORT|'..tostring(controller.passPlan.openComfort),'OPEN_COMFORT_POLICY|SAFE_ORDINARY_BULLET_FIRST; ENGINE_JUMP_NOT_PLANNED; CUSTOM_JB_REQUIRES_FRESH_CHEST_THREAT',
        'PASS_PLAN_DEEP_YARDS|'..controller.passPlan.deepYards,'WIDE_OPEN_JUMP|'..tostring(controller.passPlan.preferJump),'CLEANUP_CONFIRMED|'..tostring(cleanupComplete),
        'STOP_REASON|'..stopReason,'FATAL_ERROR|'..fatalError,'ERROR_POLICY|STOP_AND_PRESERVE_NO_RETRY',
        'PROVIDER|PELICAN_INDEPENDENT','YUNA_DEPENDENCY|NONE',controller.Engine.GetReport(),
        'PROFILE|'..(profile and 'PELICAN_OWN_SOLVER_REPLICATED_STATE' or 'NONE'),
        'LOCK_ONLY|'..tostring(choice~=nil and choice.manualOnly==true),
        'TARGET|'..(choice and choice.player.Name or 'NONE'),'MODE|'..(choice and choice.shot.mode or 'NONE'),
        'TARGET_DISPLAY_NAME|'..(choice and clean(choice.player.DisplayName) or 'NONE'),
        'TARGET_USER_ID|'..(choice and tostring(choice.player.UserId) or 'NONE'),
        'TARGET_IDENTITY_POLICY|TARGET_IS_USERNAME; DISPLAY_NAME_MAY_DIFFER; ENGINE_PREVIEW_IS_NOT_A_RELEASE_RECEIPT',
        'ATTEMPTS|'..attempts,'REQUEST_SENT|'..sent,'AMBIGUOUS_REQUESTS|'..ambiguous,
        'ENGINE_SOLVER_CALLS|'..nativeCalls,'EXTERNAL_LOCK_EDITS|'..relinquishments,'MAX_TICK_SECONDS|'..string.format('%.6f',maxTick),
        'COPY_RESULT|'..copyResult,'FILE_RESULT|'..fileResult,
        'COMEBACK_CHAT|'..tostring(controller.comeback.enabled),'COMEBACK_STATUS|'..controller.comeback.status,
        'COMEBACK_ATTEMPTS|'..controller.comeback.attempts,'COMEBACK_OUTCOME|'..controller.comeback.outcome,
        'ROUTE_CALL_LAST|'..(controller.comeback.instruction or 'NONE'),
        'COMEBACK_POLICY|FRIEND_STREAK_PREVENT: slant_right/slant_left/cut_back; WR_FACING_DOWNFIELD; STABLE_DIRECTION_0.65_SECONDS; LEGACY_COVERED_cut_back_2_SECONDS; VERIFIED_TEAM_CHANNEL_ONLY; ONCE_PER_POSSESSION; 30_SECOND_SESSION_COOLDOWN; ADVISORY_UNCALIBRATED',
        'LOS_STATUS|'..lines.status,'LOS_WORLD_Z|'..(lines.los and string.format('%.2f',lines.los.Z) or 'NONE'),
        'ATTACK_FORWARD_Z|'..(lines.forward and string.format('%.0f',lines.forward.Z) or 'NONE'),
        'LOS_SCAN_COMPLETE|'..tostring(lines.complete),'LOS_SCAN_CAPPED|'..tostring(lines.capped),
        'LOS_MARKER_CANDIDATES|'..lines.markerCount,'LOS_SCAN_VISITED|'..lines.scan.visited,
        'LOS_SCAN_PENDING_ROOTS|'..math.max(0,lines.scan.tail-lines.scan.i+1),
        'LOS_DISCOVERY_PROFILE|V20_VALIDATED_NAMED_FIELD_AND_BACKGROUND_SCAN',
        'GOAL_TO_GO_LOS_BYPASSED|false','GOAL_TO_GO|'..tostring(lines.goalToGo),'GOAL_TO_GO_POLICY|VALIDATED_BLUE_LOS; NO_YELLOW_REQUIRED; QB_SIDE_DIRECTION_CHECK; RECEIVERS_BEYOND_LOS',
        'ENDZONE_RECEIVER_POLICY|ATTACKING_ENDZONE_EXEMPT_FROM_SIX_YARDS_AND_DEEP_ONLY_DEPTH; MOVEMENT_TEAM_AND_COVERAGE_STILL_REQUIRED',
        'QB_LOS_CENTER_DEPTH|'..tostring(controller.field.lastDepth),'QB_LOS_ALLOWED_OVERLAP|'..tostring(controller.field.lastLimit),
        'LOS_READY_SOURCE|'..lines.readySource,'LOS_FAST_PATH_STATUS|'..lines.fastStatus,
        'GROUND_REASON|'..groundReason(),'GROUND_SOURCE|'..(lines.groundSource or 'NONE'),
        'GROUND_CACHED|'..describeGround(lines.ground),
        'GROUND_AMBIGUITY_OTHER|'..(lines.ambiguousGround or 'NONE'),
        'GROUND_KNOWN_PATH|workspace.Models.Field.Ground',
        'GROUND_KNOWN_REASON|'..select(2,observedGround()),
        'GROUND_KNOWN|'..describeGround((observedGround())),
        'INITIAL_FIELD_DISCOVERED|'..tostring(initialFieldDiscovered),
        'FIELD_DISCOVERY_DEADLINE_SECONDS|'..CFG.FieldDiscoverySeconds,
        'FIELD_WAIT_POLICY|READY_QB_POSSESSION_ONLY; NO_PREGAME_STARTUP_COUNTDOWN',
        'FIELD_WAIT_ARMED|'..tostring(fieldWaitSince~=nil),
        'FIELD_WAIT_ACTIVE_SECONDS|'..string.format('%.2f',fieldWaitSeconds),
        'ENGINE_MODE_OWNERSHIP|PROTECTED_SOLVE_ONLY; PELICAN_SETTINGS_RESTORED_BETWEEN_CALLS',
        'RELEASE_VERSION|ff3-v30-native-transport','TRANSPORT_PROTOCOL|NATIVE_FOUR_ARGUMENTS','MODE_SCOPE_ACTIVE|'..tostring(modeTransaction~=nil),
        'MAG_TRIAL|'..tostring(controller.mag.enabled),'MAG_EXTRA_Y|'..tostring(controller.mag.extraY),
        'MAG_STATUS|'..controller.mag.status,
        'ADAPTIVE_ANGLE|'..tostring(controller.angle.enabled),'ADAPTIVE_ANGLE_STATUS|'..controller.angle.status,
        'ADAPTIVE_ANGLE_ESTIMATES|'..controller.angle.requests,
        'ANGLE_POLICY|COVERAGE_DERIVED_ENGINE_DIME_JUMP; FOUR_BOUNDED_ESTIMATES; NO_EXTRA_ENGINE_SOLVES; FIT_BULLET_LOW_BRANCH_UNCHANGED; ENGINE_OUTPUT_AND_SAFETY_RECHECK_REQUIRED',
        'MAG_POLICY|OPT_IN_RAISED_DIME; VERIFIED_FRIEND_OR_MANUAL_TRUST; BLOCK_OVERRIDES_TRUST; STRICT_COVERAGE; ORDINARY_SAFE_THROWS_PREFERRED; ANGLE_REQUIRED_HEIGHT_UNCALIBRATED',
        'JUMP_BULLET|'..tostring(controller.jumpBullet.enabled),'JUMP_BULLET_POLICY|OPT_IN_TRIAL; ENGINE_LOW_ARC_95; BULLET_X_FIT_Y; UNCONDITIONAL_JUMP_BRANCH_LIFT; CATCH_WINDOW_UNCALIBRATED',
        'BULLET_RISK_POLICY|MOD_STRICT; TRUST_ORDINARY_TRAILING_CORNER_BURN_EXCEPTION; CUSTOM_JUMP_STRICT',
        'TRUST_BURN_POLICY|ORDINARY_BULLET_DIME; CURRENT_AND_PROJECTED_GAP_4; NO_OVER_TOP; EARLY_PATH_CLEAR; FINAL_CONTEST_ALLOWED',
        'TRUST_BURN_CONTEST_FRACTION|'..riskPolicy.burn.contestFraction,'TRUST_BURN_MAX_CONTEST_SECONDS|'..riskPolicy.burn.contestSeconds,
        'SAFETY_READS|'..tostring(controller.safety.enabled),'SAFETY_POLICY|HIGH_HOLDING_BULLET_ONLY; FLOATING_AUTO_ARC; DROPPING_SLANT_CHEST_THREAT_CONDITIONAL_JUMP; FASTEST_ALLOWED_FLIGHT; OVERLAP_MODEL_UNCALIBRATED',
        'OPPORTUNITY_POLICY|MOD_TRUST_ROUTE_INDEPENDENT; FRESH_CACHED_RECEIVERS_REGRADED; SHORTER_READY_COMPLETIONS_PREFERRED; CANCEL_PENDING_NOT_RECEIVER',
        'REACTIVE_WINDOWS|'..tostring(controller.reactivity.enabled),'REACTIVE_CACHED_PASSES|'..controller.reactivity.cachedPasses,
        'MOTION_WATCH_CHECKS|'..controller.reactivity.checks,'MOTION_WATCH_WAKES|'..controller.reactivity.wakes,'MOVEMENT_HINTS|'..controller.reactivity.motionHints,
        'MOTION_HINT_POLICY|OPTIONAL_MOVE_DIRECTION_REGRADES_ONLY; REMOTE_INPUT_NOT_VERIFIED; ENGINE_VELOCITY_PREDICTION',
        'COVERAGE_GRADES|'..controller.coverageMath.grades,'DEFENDER_VERTICAL_BANDS|'..controller.coverageMath.verticalBands,
        'SHARED_OPTIMIZATIONS|CASUAL_AND_LEAGUE; ONE_VERTICAL_BAND_PER_DB_GRADE; REUSE_SAFETY_RESULT; CACHE_ONLY_REACTIVE_PLANNING',
        'CANCELLATION_SCOPE|PENDING_PREDICTION_ONLY; FRESH_REPLAN_SAME_RECEIVER_ALLOWED',
        'FIT_POLICY|TIMING_RESCUE_OR_ENABLED_POLICY_GRADED_LAYER_WINDOW; NO_SAFE_NON_FIT; ARRIVES_BEFORE_MODELED_DB; FRESH_COUNTERFACTUALS_AT_RELEASE',
        'MOTION_POLICY|ONE_HISTORY_SAMPLE_PER_HEARTBEAT; LIVE_POSE_AND_VELOCITY_RECHECKED_AT_RELEASE',
        'ENGINE_ENDPOINT_POLICY|HORIZONTAL_NUMERIC_TOLERANCE_MAX(0.05,RANGE*0.0001); ACTUAL_ARRIVAL_STILL_GRADED',
        'DEFENDER_MODEL|SPEED_BOUNDED_PURSUIT; INHERITED_UNCALIBRATED_REACH',
        'SAFE_OPEN_SECONDS|'..CFG.Settle,'MODEL_MAX_FLIGHT_SECONDS|ENGINE_TRAJECTORY_ABOVE_FIELD','MODEL_MAX_RANGE_STUDS|ENGINE_SOLVER_AND_FIELD_BOUNDS',
        'RISK_POLICY|MOD=COMFORTABLE_NON_BULLET_BURN_RACE; TRUST=TIGHTER_RACE_OR_TRAILING_CORNER_BURN; EARLY_DIRECT_PATH_AND_PREVENT_BLOCKED',
        'RISK_LIMITS|margin='..selectedRisk.margin..' lane='..selectedRisk.lane..' race='..tostring(selectedRisk.race)..' lateral='..tostring(selectedRisk.lateral)..' turn='..tostring(selectedRisk.turn),
        'MAX_HEARTBEAT_SECONDS|'..string.format('%.6f',maxHeartbeat),'MAX_ENGINE_CALLS_FRAME|'..maxFrameCalls,
        'CLOSE_BULLET_POLICY|ADAPTIVE_GENTLE_AND_WINDOW_ENGINE_LOW_ARC; LOWEST_STRICT_SAFE_POWER; NO_YELLOW_DEPENDENCY',
        'BULLET_POWER_METHOD|'..touch.method,'BULLET_POWER_METHOD_REASON|'..touch.methodReason,'BULLET_POWER_CONTROL_FAILURE|'..(touch.methodReceipt or 'NONE'),
        'BULLET_REQUEST_MIN|'..touch.min,'BULLET_COMFORT_SECONDS|'..touch.comfort,'BULLET_WINDOW_SECONDS|'..touch.quick,
        'FULL_POWER_MIN_YARDS|'..(touch.full or 'ACTUAL_FLIGHT_ONLY'),'FULL_POWER_MIN_FLIGHT_SECONDS|'..touch.comfort,
        'DEEP_THROW_YARDS|REMOVED','RECEIVER_POLICY|AUTOMATIC_SAFE_FIRST; BEST_COVERED_MANUAL_LOCK_OTHERWISE',
        'RECEIVER_SWITCH_YARDS|'..CFG.ReceiverSwitchYards,'AUTO_JUMP_REQUESTS|'..assistance.jumpCount,
        'AUTO_JUMP_POLICY|'..(controller.jumpTiming.delay>0 and 'OBSERVED_TAKEOFF_THEN_SHORT_OFFSET; NO_PEAK_WAIT' or 'NORMAL_REQUEST_THEN_IMMEDIATE_RELEASE; NO_ASCENT_OR_PEAK_WAIT'),
        'JUMP_DELAY_TARGET_SECONDS|'..controller.jumpTiming.delay,'JUMP_TIMING_STATUS|'..controller.jumpTiming.status,
        'JUMP_OBSERVATIONS|'..controller.jumpTiming.observations,'JUMP_TIMING_CANCELLED|'..controller.jumpTiming.cancelled,
        'LAST_JUMP_RELEASE_DELAY_SECONDS|'..tostring(controller.jumpTiming.lastReleaseDelay),
        'DEEP_POLICY|FLIGHT_EXCEEDS_CURRENT_NORMAL_JUMP_AIRTIME; NO_YARD_CUTOFF',
        'BURN_CUT_CANCEL_DEGREES|45',
        'GUIDE_MODEL|ADVISORY_ENGINE_CONTINUATION; MAX_SIX_ESTIMATES_ONE_MS_BUDGET; PARALLEL_LEFT_RIGHT_BACK; NO_AUTO_MOVEMENT; NEVER_RELEASE_AUTHORITY',
        'GUIDE_RENDER|PLAYERGUI_SEGMENTS_PROJECTED_TO_VERIFIED_GROUND; NO_WORKSPACE_OBJECTS; MAX_30_HZ; NO_DEPTH_OCCLUSION',
        'GUIDE_STATUS|'..controller.groundGuide.status,'GUIDE_DRAWS|'..controller.groundGuide.draws,
        'AUTO_JUMP_STATUS|'..assistance.jumpStatus,'AUTO_JUMP_METHOD|'..assistance.jumpMethod,
        'GUIDE_VISIBLE|'..tostring(assistance.guideUI~=nil and assistance.guideUI.Visible),
        'GUIDE_TARGET|'..(assistance.guide and assistance.guide.player.Name or 'NONE'),
        'GUIDE_OPEN_IN_SECONDS|'..(assistance.guide and string.format('%.2f',assistance.guide.lead) or 'NONE'),
        'GUIDE_FORECAST_CHECKS|'..assistance.guideChecks,'GUIDE_MAX_SECONDS|'..string.format('%.6f',assistance.maxGuideSeconds),
        'RELEASE_TIMING|'..(controller.jumpTiming.delay>0 and 'GROUND_IMMEDIATE; OBSERVED_JUMP_SHORT_OFFSET; FRESH_ENGINE_FINAL_CHECKS' or 'SHORT_IMMEDIATE; DEEP_JUMP_THEN_IMMEDIATE')..'; VISUAL_ANIMATION_AFTER_REQUEST; GUIDE_NEVER_GATES_RELEASE',
        'RELEASE_PREPARED|'..tostring(sequence~=nil),'RELEASE_PREPARE_OUTCOME|'..lastSequenceOutcome,'THROW_ANIMATION_STATUS|'..animationStatus,'THROW_ANIMATION_SOURCE|'..animationSource,
        'THROW_ANIMATION_PLAYING|'..tostring(ownedAnimation~=nil and ownedAnimation.track.IsPlaying==true),
        'THROW_ANIMATION_ASSET|'..(ownedAnimation and clean(ownedAnimation.asset) or 'NONE'),
        'WINDOW|'..(choice and choice.shot.window or 'NONE'),'PLANNER_MAX_CALLS|'..maxPlanCalls,'PLANNER_DEFERRED|'..planDeferred,
        'PLANNER_RECEIVER_POLICY|INCUMBENT_PLUS_LEAST_RECENTLY_PLANNED_CHALLENGER; EXISTING_CALL_AND_TIME_BOUNDS',
        'MIN_PLAY_SECONDS|'..CFG.MinPlayAge,'MIN_DOWNFIELD_YARDS|'..CFG.MinDownfieldYards,
        'POSSESSION_AGE_SECONDS|'..(possession.epoch>0 and string.format('%.2f',math.max(0,os.clock()-possession.since)) or 'NONE'),
        'TARGET_DEPTH_YARDS|'..(choice and lines.los and string.format('%.2f',downfield(choice.sample.p)/3) or 'NONE'),
        'OPEN_HOLD_SECONDS|'..(choice and choice.openSince and string.format('%.2f',os.clock()-choice.openSince) or 'NONE'),
        'RECEIVER_READINESS|'..'CURRENT_POSITION_BEYOND_LOS'..'; OBSERVED_RECENT_CONTINUOUS_MOVEMENT',
        'RUNTIME_VALIDATION|UNVERIFIED_IN_ROBLOX','JUMP_CATCH_CALIBRATION|MISSING; OPT_IN_ENGINE_FIT_HEIGHT_TRIAL_ONLY',
        'THROW_AWAY|MANUAL_ONLY; SOURCE_MODEL_95_GRAVITY_28; GROUNDING_RULE_UNVERIFIED',
        'RELEASE|SOURCE_ENGINE_SOLVER_OUTPUT; ONE_REQUEST_PER_POSSESSION; NO_AUTOMATIC_RETRY'}
    rows[#rows+1]=controller.history.Report()
    if controller.receiverEvidence then rows[#rows+1]=controller.receiverEvidence.Report() end
    for _,name in ipairs(observedLineNames) do
        local o=workspace:FindFirstChild(name)
        rows[#rows+1]='LOS_NAMED_LINE|'..name..' class='..(o and o.ClassName or 'MISSING')
            ..' retained='..tostring(o~=nil and lines.parts[o]==true)
    end
    if profile then
        rows[#rows+1]='ENGINE_CURRENT_SETTINGS|autoType='..tostring(profile.q.AutoThrowType.Enabled)
            ..' selectedType='..clean(profile.q.SelectedType)..' angle='..clean(profile.q.Angle)
            ..' manual='..clean(profile.q.ManualType)..' power='..clean(profile.q.Power)
            ..' locked='..tostring(profile.q.Locked)..' lockedName='..clean(profile.q.LockedOntoName)
    end
    for _,mode in ipairs({'SoftBullet','QuickBullet','Bullet','Fit','Dime','Jump','JumpBullet','CoverageJump','MagDime'}) do rows[#rows+1]='MODE_EVALUATIONS|'..mode..' '..(modeChecks[mode] or 0) end
    for _,row in ipairs(touch.traces) do rows[#rows+1]='BULLET_POWER_TRACE|'..row end
    for i,decision in ipairs(decisionHistory) do
        rows[#rows+1]='THROW_EVIDENCE|'..i..' '..decision.summary
        rows[#rows+1]='THROW_TRAJECTORY|'..i..' '..decision.trajectory
        rows[#rows+1]='THROW_RELEASE|'..i..' '..decision.release
        if decision.inputs then rows[#rows+1]='THROW_INPUTS|'..i..' '..decision.inputs end
        for _,candidate in ipairs(decision.candidates) do rows[#rows+1]='THROW_COMPARISON|'..i..' '..candidate end
        for _,actor in ipairs(decision.actors) do rows[#rows+1]='THROW_ACTOR|'..i..' '..actor end
    end
    for mode,receipt in pairs(arrivalRejects) do
        rows[#rows+1]=string.format('ENGINE_ARRIVAL_REJECT|%s %s t=%.3f arrival=%.3f,%.3f,%.3f aim=%.3f,%.3f,%.3f',mode,receipt.target,receipt.time,receipt.arrival.X,receipt.arrival.Y,receipt.arrival.Z,receipt.aim.X,receipt.aim.Y,receipt.aim.Z)
        rows[#rows+1]=string.format('ENGINE_ARRIVAL_REJECT_DETAIL|%s error=%.6f tolerance=%.6f epoch=%d; LAST_REJECTION_NOT_CURRENT_VERDICT',mode,receipt.error,receipt.tolerance,receipt.epoch)
    end
    for mode,receipt in pairs(arrivalResiduals) do
        rows[#rows+1]=string.format('ENGINE_SMALL_RESIDUAL_ACCEPTED|%s error=%.6f tolerance=%.6f epoch=%d; ARITHMETIC_ONLY_NOT_CATCH_PROOF',mode,receipt.error,receipt.tolerance,receipt.epoch)
    end
    for i,receipt in ipairs(blockedDecisions) do rows[#rows+1]='BLOCKED_DECISION|'..i..' '..receipt end
    for _,candidate in ipairs(candidateEvidence) do rows[#rows+1]='CURRENT_COMPARISON|'..candidate end
    if pending then
        rows[#rows+1]='LAST_REQUEST|'..pending.target..' '..pending.mode..' '..pending.outcome
        rows[#rows+1]='REQUEST_LAUNCH_STATUS|'..(pending.receipt and pending.receipt.State or 'UNOBSERVED')
        rows[#rows+1]='REQUEST_END_REASON|'..(pending.endReason or 'NONE')
        rows[#rows+1]='LAST_ACTION_SOURCE|'..(pending.source or 'UNKNOWN')
    end
    local blocked={}; for k,v in pairs(blacklist) do if v then blocked[#blocked+1]=k end end; table.sort(blocked)
    rows[#rows+1]='BLACKLIST|'..table.concat(blocked,',')
    for name,reason in pairs(receiverRejects) do rows[#rows+1]='RECEIVER_REJECT|'..clean(name)..' '..reason end
    local keys={}; for k in pairs(counts) do keys[#keys+1]=k end; table.sort(keys)
    for _,k in ipairs(keys) do rows[#rows+1]='GATE_COUNT|'..k..' '..counts[k] end
    for _,line in ipairs(events) do rows[#rows+1]=line end
    return table.concat(rows,'\n')
end
local function preserve(copy)
    if copy or not (type(task.defer)=='function' and type(task.cancel)=='function') then controller.history.Flush() end
    if copy then
        copyResult='UNAVAILABLE'
        if type(setclipboard)=='function' then local ok=pcall(setclipboard,controller.GetReport()); copyResult=ok and 'API_ACCEPTED' or 'FAILED' end
    end
    fileResult='UNAVAILABLE'
    if type(writefile)=='function' then
        fileResult='API_ACCEPTED'
        local ok=pcall(writefile,'PELICAN_FF3_AUTO_QB_REPORT.txt',controller.GetReport())
        if not ok then fileResult='FAILED' end
    end
    env.PELICAN_FF3_LAST_REPORT=controller.GetReport()
end
function controller.Stop(reason)
    controller.reactivity.watch=nil
    if controller.league.ClearScreen then controller.league.ClearScreen('STOPPED') end
    if controller.jumpTiming.Reset then controller.jumpTiming.Reset() end
    if cleanupComplete then return true end
    if not stopped then stopReason=clean(reason or 'USER_END') end
    stopped=true; controller.IsStopped=true; fieldWaitSince=nil
    controller.angle.scene=nil;controller.angle.cache={};controller.angle.origins={}
    if controller.comeback.cancel then controller.comeback.cancel() end
    releaseChoice()
    if disposeAnimation then disposeAnimation() end
    local remaining={}
    for _,connection in ipairs(connections) do
        local ok=pcall(function() connection:Disconnect() end)
        if not ok then remaining[#remaining+1]=connection end
    end
    connections=remaining; log('STOP',reason or 'USER_END'); gate='STOPPED'
    if gui then local ok=pcall(function() gui:Destroy() end); if ok then gui=nil;assistance.guideUI=nil;assistance.guideSegments=nil end end
    if controller.receiverEvidence then controller.receiverEvidence.Stop(stopReason) end
    if manualConnection then
        local ok=pcall(function() manualConnection:Disconnect() end)
        if ok then manualConnection,manualTool=nil,nil end
    end
    local friendsClean=controller.receiverFilter.stop()
    local historyClean=controller.history.Stop(stopReason,fatalError~='NONE')
    local engineClean=controller.Engine.Stop()
    cleanupComplete=manualConnection==nil and engineClean and historyClean and friendsClean and #remaining==0 and gui==nil and lease==nil and modeTransaction==nil and sequence==nil and ownedAnimation==nil and assistance.jumpPlan==nil and controller.jumpTiming.track==nil and controller.jumpTiming.last==nil and controller.reactivity.watch==nil and assistance.guide==nil and controller.comeback.worker==nil
    preserve(true)
    if cleanupComplete and env[KEY]==controller then env[KEY]=nil end
    -- The loader's init pcall cannot see a later heartbeat failure. Notify it
    -- after cleanup so its retained error/report view stays visible. Reentry
    -- during loader rollback is idempotent and never resubmits this notice.
    if fatalError~='NONE' and not failureNotified then
        failureNotified=true
        local message=stopReason..': '..fatalError
        if type(context.ReportRuntimeError)=='function' then pcall(context.ReportRuntimeError,message)
        elseif type(warn)=='function' then pcall(warn,'PELICAN stopped: '..message..'; report saved') end
    end
    return cleanupComplete
end
function controller.SetAuto(value)
    auto=value==true
    if not auto then
        if controller.league.ClearScreen then controller.league.ClearScreen('AUTO_OFF') end
        resetFieldWait(); releaseChoice();if controller.comeback.cancel then controller.comeback.cancel() end
        for _,s in pairs(samples) do s.depthPeakYards=nil;s.depthEpoch=nil end
    end
    if autoButton then autoButton.Text=auto and 'AUTO ON' or 'AUTO OFF' end
    log('AUTO',auto)
end
function controller.SetThrow(value)
    throwing=value==true
    if not throwing then
        if controller.league.ClearScreen then controller.league.ClearScreen('THROW_OFF') end
        if controller.comeback.cancel then controller.comeback.cancel() end
        if cancelSequence then cancelSequence('THROW_OFF') end
        if cancelJump then cancelJump('THROW_OFF') end
    end
    if throwButton then throwButton.Text=throwing and 'THR ON' or 'THR OFF' end
    log('THROW',throwing)
end
function controller.SetRiskMode(value)
    if stopped then return false end
    local name=riskPolicy.normalize(value)
    if not name then return false end
    if name~=riskPolicy.mode then
        releaseChoice();riskPolicy.mode=name;env.PELICAN_FF3_RISK_MODE=name
        log('RISK_MODE',name);setGate('RISK_MODE_'..name)
    end
    if riskButton then riskButton.Text=riskPolicy.mode end
    return true
end
function controller.SetReceiverFilter(value)
    if stopped then return false end
    local f=controller.receiverFilter;local name=f.normalize(value)
    if controller.league.mode=='LEAGUE' and name~='ANY' then return false end
    if not name then return false end
    if name~=f.mode then
        releaseChoice()
        if controller.comeback.cancel and not controller.comeback.cancel() then return false end
        if not f.cancel() then return false end
        if f.method=='UNAVAILABLE' then f.method=nil end
        f.mode=name;f.status=name=='ANY' and 'ANY' or 'WAIT_FRIEND_CHECKS';env.PELICAN_FF3_RECEIVER_FILTER=name
        log('RECEIVER_FILTER',name);setGate('RECEIVER_FILTER_'..name)
    end
    if f.button then f.button.Text=f.mode end
    return true
end
function controller.SetPassPlan(value)
    if stopped then return false end
    local p=controller.passPlan;local name=p.normalize(value)
    if not name then return false end
    if name~=p.mode then
        releaseChoice();p.mode=name;env.PELICAN_FF3_PASS_PLAN=name
        log('PASS_PLAN',name);setGate('PASS_PLAN_'..name)
    end
    if p.button then p.button.Text=p.mode end
    return true
end
function controller.SetJumpBullet(value)
    if controller.nativeJump.supported then return false end
    if stopped or type(value)~='boolean' then return false end
    releaseChoice();controller.jumpBullet.enabled=value;env.PELICAN_FF3_JUMP_BULLET=value
    if controller.mag.RefreshModes then controller.mag.RefreshModes() end
    if controller.jumpBullet.button then controller.jumpBullet.button.Text=value and 'JB ON' or 'JB OFF' end
    log('JUMP_BULLET',value and 'OPT_IN_UNCALIBRATED_FIT_HEIGHT_TRIAL' or 'OFF')
    return true
end
function controller.SetMagTrial(value)
    if controller.league.mode=='LEAGUE' and value then return false end
    if stopped or type(value)~='boolean' then return false end
    releaseChoice();controller.mag.enabled=value;env.PELICAN_FF3_MAG_TRIAL=value
    controller.mag.status=value and 'WAIT_TRUSTED_TRAJECTORY' or 'OFF'
    if controller.mag.RefreshModes then controller.mag.RefreshModes() end
    if controller.mag.button then controller.mag.button.Text=value and 'MAG TEST' or 'MAG OFF' end
    log('MAG_TRIAL',value and 'OPT_IN_UNCALIBRATED_RAISED_DIME' or 'OFF')
    return true
end
function controller.SetAdaptiveAngle(value)
    if stopped or type(value)~='boolean' then return false end
    releaseChoice();controller.angle.enabled=value;env.PELICAN_FF3_ADAPTIVE_ANGLE=value
    controller.angle.status=value and 'WAIT_SCENE' or 'OFF'
    if controller.angle.button then controller.angle.button.Text=value and 'ARC AUTO' or 'ARC OLD' end
    return true
end
function controller.SetNativeJump(value)
    if stopped or type(value)~='boolean' or not controller.nativeJump.supported then return false end
    releaseChoice();controller.nativeJump.enabled=value;env.PELICAN_FF3_ENGINE_JUMP=value
    if controller.mag.RefreshModes then controller.mag.RefreshModes() end
    if controller.nativeJump.button then controller.nativeJump.button.Text=value and 'JUMP ON' or 'JUMP OFF' end
    return true
end
if context.RegisterCleanup then context.RegisterCleanup(function() return controller.Stop('LOADER_CLEANUP') end) end
if context.IsCancelled and context.IsCancelled() then controller.Stop('CANCELLED'); return controller end
env[KEY]=controller
controller.history.Start()
if stopped or context.IsCancelled and context.IsCancelled() then controller.Stop('CANCELLED');return controller end

-- Standalone provider: only Pelican-owned settings and replicated game values.
local modes={Bullet=true,Fit=true,Jump=true,Dive=true,Dime=true}
local function leadTable(t)
    if type(t)~='table' then return false end
    for mode in pairs(modes) do local v=t[mode];if not v or not finite(v.X) or not finite(v.Y) then return false end end
    return true
end
local function discover()
    local engine=controller.Engine
    if not engine.IsAlive() then return nil,'ENGINE_STOPPED' end
    if not engine.RefreshState() then return nil,engine.StateStatus end
    return engine
end
local function equipped(model)
    local found
    for _,child in ipairs(model:GetChildren()) do
        if child:IsA('Tool') then
            local handle=child:FindFirstChild('Handle'); local remote=handle and handle:FindFirstChild('RemoteEvent')
            if remote and remote:IsA('RemoteEvent') then if found then return end; found={tool=child,remote=remote} end
        end
    end
    return found
end
-- Resolve an existing game Throw asset, never an invented animation ID and
-- never Tool:Activate() (which could also submit an uncontrolled native throw).
local function throwAsset(value,role)
    if instance(value,'AnimationTrack') then
        local asset=value.Animation
        if instance(asset,'Animation') and (role or value.Name=='Throw' or asset.Name=='Throw') then
            return asset,value.Priority
        end
    elseif instance(value,'Animation') and (role or value.Name=='Throw') then return value end
end
local function findThrowAsset(ball)
    local found,priority,source,ambiguous
    local function add(value,role,why)
        local asset,p=throwAsset(value,role)
        if not asset then return end
        local id=asset.AnimationId
        if type(id)~='string' or not id:match('^rbxassetid://%d+$') and not id:match('^https?://[^%s]+[?&]id=%d+') then return end
        if found and found.AnimationId~=id then ambiguous=true; return end
        found,priority,source=asset,p or priority,why
    end
    -- A native Throw track observed on this very character is strongest evidence.
    if observedThrow and observedThrow.model==ball.model then
        add(observedThrow.track,true,'OBSERVED_CURRENT_CHARACTER_THROW')
        if found then return found,priority,source end
    end
    -- Bounded local asset search. No world scan and no remote/function invocation.
    local rootsToScan={ball.model}
    local replicated=game:GetService('ReplicatedStorage')
    for _,child in ipairs(replicated:GetChildren()) do
        if child.Name:lower():find('anim',1,true) then rootsToScan[#rootsToScan+1]=child end
    end
    local stack={}; for _,root in ipairs(rootsToScan) do stack[#stack+1]=root end
    local visited=0
    while #stack>0 and visited<256 do
        local object=table.remove(stack); visited=visited+1
        add(object,object.Parent and object.Parent.Name=='Throw','LOCAL_OR_REPLICATED_ANIMATION_ASSET')
        local children=object:GetChildren()
        if #children+#stack>256 then return nil,nil,'LOCAL_ANIMATION_SEARCH_LIMIT' end
        for _,child in ipairs(children) do stack[#stack+1]=child end
    end
    if #stack>0 then return nil,nil,'LOCAL_ANIMATION_SEARCH_LIMIT' end
    if ambiguous then return nil,nil,'AMBIGUOUS_LOCAL_THROW_ASSETS' end
    return found,priority,source or 'ENGINE_THROW_ASSET_NOT_FOUND'
end
disposeAnimation=function()
    if not ownedAnimation then return true end
    local track=ownedAnimation.track
    local ok=pcall(function() if track.IsPlaying then track:Stop() end; track:Destroy() end)
    if ok then ownedAnimation=nil end
    return ok
end
cancelSequence=function(reason)
    local old=sequence; sequence=nil
    if not old then return end
    lastSequenceOutcome=reason or 'CANCELLED'
    if old.animation and old.animation.track.IsPlaying then
        local ok,err=pcall(function() old.animation.track:Stop() end)
        if not ok then animationStatus='OWNED_ANIMATION_CLEANUP_FAILED'; log('ANIMATION_CLEANUP_ERROR',err) end
    end
    log('RELEASE_CANCEL',reason or 'CANCELLED')
end
local visual={}
function visual.prepare(ball,now)
    if ownedAnimation and (ownedAnimation.model~=ball.model or ownedAnimation.hum~=ball.hum) then
        if not disposeAnimation() then error('Owned throw animation cleanup failed') end
    end
    if not ownedAnimation then
        local asset,priority,why=findThrowAsset(ball)
        animationSource=why or 'NONE'
        if not asset then
            -- Preserve the user-confirmed V17 release when no actual asset is
            -- exposed. Report the limitation explicitly instead of guessing one.
            animationStatus=why or 'ENGINE_THROW_ASSET_NOT_FOUND'
            log('ANIMATION_UNAVAILABLE',animationStatus); return nil
        end
        local animator=ball.hum:FindFirstChildOfClass('Animator')
        if not animator then animationStatus='CURRENT_ANIMATOR_MISSING'; log('ANIMATION_UNAVAILABLE',animationStatus); return nil end
        local track=animator:LoadAnimation(asset)
        if not instance(track,'AnimationTrack') then error('Native Throw asset did not return an AnimationTrack') end
        if stopped then track:Destroy();return nil end
        ownedAnimation={track=track,model=ball.model,hum=ball.hum,source=animationSource,asset=asset.AnimationId}
        track.Name='PELICAN_AUTO_THROW'; track.Looped=false
        track.Priority=priority or Enum.AnimationPriority.Action
    end
    local track=ownedAnimation.track
    if track.IsPlaying then track:Stop() end
    animationStatus='OWN_ENGINE_THROW_PREPARED';animationSource=ownedAnimation.source
    return {track=track,at=now}
end
function visual.play(prepared)
    if not prepared or not ownedAnimation or prepared.track~=ownedAnimation.track then return end
    local track=prepared.track
    track:Play()
    animationStatus='OWN_ENGINE_THROW_STARTED'; animationSource=ownedAnimation.source
end
function visual.start(ball,now)
    local prepared=visual.prepare(ball,now);visual.play(prepared);return prepared
end

-- Manual UI actions can arrive between decision ticks. Share possession
-- observation so they cannot reserve epoch zero or reuse an old play epoch.
local function observePossession(now)
    local nativeReady=profile and profile.state.Status.Value=='InPlay' and profile.state.Throwable.Value==true
    local model=body(me)
    local ball=model and equipped(model)
    local tool=ball and ball.tool
    if manualTool~=tool then
        if manualConnection then manualConnection:Disconnect();manualConnection=nil end
        manualTool=tool
        if tool then manualConnection=tool.Activated:Connect(function()
            if stopped then return end
            if pending and pending.receipt and pending.tool==tool then pending.receipt.ManualInput=true end
            controller.manualInput.untilAt=os.clock()+.35
            if possession.wasReady and possession.tool==tool then usedTools[tool]=possession.epoch end
            releaseChoice()
        end) end
    end
    if nativeReady and tool then
        if not possession.wasReady or possession.tool~=tool or possession.model~=model then
            if controller.league.ClearScreen then controller.league.ClearScreen('POSSESSION_CHANGED') end
            possession.epoch=possession.epoch+1
            possession.tool,possession.model=tool,model
            possession.since=now
            resetFieldWait(); releaseChoice()
            log('POSSESSION',possession.epoch)
        end
        possession.wasReady=true
    else
        if pending and possession.wasReady then
            controller.history.Append('possession_end',{Epoch=possession.epoch,Source=pending.source,Catch='UNKNOWN'})
            pending.endReason='POSSESSION_ENDED'
            if not pending.receipt then pending.outcome='POSSESSION_ENDED; THROW_NOT_VERIFIED' end
        end
        possession.wasReady=false
        if controller.league.ClearScreen then controller.league.ClearScreen('POSSESSION_ENDED') end
    end
end
local function ready(manual)
    if stopped or (context.IsCancelled and context.IsCancelled()) then return nil,'STOPPED' end
    if not manual and not auto then return nil,'AUTO_OFF' end
    if not profile then return nil,'WAIT_REPLICATED_GAME_STATE' end
    if (not profile.IsAlive() or not profile.StateCurrent()) then return nil,'WAIT_REPLICATED_GAME_STATE' end
    local q=profile.q
    if os.clock()<controller.manualInput.untilAt then return nil,'MANUAL_INPUT_PRIORITY' end
    if not manual and q.AutoThrowType.Enabled~=true then return nil,'ENGINE_MODE_TRANSACTION_ACTIVE' end
    if profile.state.Status.Value~='InPlay' or profile.state.Throwable.Value~=true then return nil,'WAIT_THROWABLE_PLAY' end
    if not me.Team or me.Neutral then return nil,'WAIT_TEAM' end
    local model,root,head,hum=body(me)
    if not model then return nil,'WAIT_QB_ALIVE' end
    local ball=equipped(model)
    if not ball then return nil,'WAIT_EQUIPPED_BALL' end
    -- Same native animation observation as readable fn26. Manual Yuna input
    -- owns a throw already in progress; AUTO must not submit a competing one.
    local observed,tracks=pcall(function() return hum:GetPlayingAnimationTracks() end)
    if not observed or type(tracks)~='table' then return nil,'ENGINE_ANIMATION_OBSERVATION_FAILED' end
    for _,track in ipairs(tracks) do
        if track.Name=='Throw' and track.IsPlaying and (not ownedAnimation or track~=ownedAnimation.track) then
            ball.nativeThrow=true; observedThrow={model=model,track=track}; break
        end
    end
    ball.model,ball.root,ball.head,ball.hum=model,root,head,hum
    return ball
end
-- Deliberate manual throw-away. Uses the existing observed request shape,
-- never the teammate selector and never an automatic covered-pass fallback.
function controller.ThrowAway()
    if stopped then return false end
    local success,result=pcall(function()
        observePossession(os.clock())
        local ball,why=ready(true)
        if not ball then setGate(why);return false end
        if ball.nativeThrow or usedTools[ball.tool]==possession.epoch then setGate('THROW_ALREADY_OWNED');return false end
        if groundReason()~='ACCEPTED' or not onField(ball.root.Position) then setGate('THROW_AWAY_FIELD_UNVERIFIED');return false end
        local ground=lines.ground
        local groundFrame,generation=ground.CFrame,lines.generation
        local origin=ball.head.Position
        local p=groundFrame:PointToObjectSpace(origin)
        local power=95 -- preserved native Fit/Bullet nominal power, not a setting change
        local range=power*power/CFG.Gravity
        local best
        for _,side in ipairs({-1,1}) do
            local z=p.Z
            if lines.los and lines.forward then
                local los=groundFrame:PointToObjectSpace(lines.los)
                local forward=-lines.forward:Dot(groundFrame.LookVector)
                -- Keep the modeled exit downfield of the verified blue line.
                z=clamp(los.Z+forward*CFG.MinDownfieldYards*3,-170,170)
            end
            local target=groundFrame:PointToWorldSpace(V(side*85,p.Y,z))
            local delta=flat(target-origin);local distance=delta.Magnitude
            if distance>.05 and distance<range*.95 then
                local modeledRange=math.min(distance*2,range*.95)
                local angle=math.min(math.rad(80),(math.pi-math.asin(CFG.Gravity*modeledRange/(power*power)))/2)
                local velocity=delta.Unit*(power*math.cos(angle))+V(0,power*math.sin(angle),0)
                local edgeFraction=(side*80-p.X)/(side*85-p.X)
                local time=distance*edgeFraction/(power*math.cos(angle))
                local crossing=origin+velocity*time-V(0,.5*CFG.Gravity*time*time,0)
                local downfieldExit=not lines.los or not lines.forward or downfield(crossing)>0
                if time>0 and crossing.Y>origin.Y and downfieldExit and (not best or crossing.Y>best.height) then
                    best={velocity=velocity,height=crossing.Y,time=time,angle=angle,point=crossing}
                end
            end
        end
        if not best then setGate('THROW_AWAY_NO_HIGH_EXIT');return false end
        -- A second readiness observation precedes reservation; ordinary native
        -- manual input/other attempts always prevent a competing request.
        local current=ready(true)
        if not current or current.tool~=ball.tool or current.nativeThrow or usedTools[ball.tool]==possession.epoch then return false end
        releaseChoice();if receiverMenu then receiverMenu.Visible=false end
        usedTools[ball.tool]=possession.epoch
        local epoch=possession.epoch
        pending={tool=ball.tool,model=ball.model,target='OUT_OF_BOUNDS',mode='MANUAL_HIGH_AWAY',at=os.clock(),outcome='PREPARING',source='MANUAL_AWAY'}
        visual.start(ball,os.clock())
        if stopped then return false end
        local final=ready(true)
        if not final or final.tool~=ball.tool or final.remote~=ball.remote or final.model~=ball.model or final.nativeThrow
            or possession.epoch~=epoch or not possession.wasReady then
            if pending then pending.outcome='CANCELLED_BEFORE_REQUEST' end
            disposeAnimation();setGate('THROW_AWAY_CONTEXT_CHANGED');return false
        end
        -- Animation loading can yield; do not send a direction solved from a
        -- stale launch point or field reference after it returns.
        if lines.ground~=ground or ground.CFrame~=groundFrame or lines.generation~=generation or groundReason()~='ACCEPTED'
            or (final.head.Position-origin).Magnitude>.5 then
            pending.outcome='CANCELLED_BEFORE_REQUEST';disposeAnimation();setGate('THROW_AWAY_CONTEXT_CHANGED');return false
        end
        local unit=best.velocity.Unit
        local packet,packetReason=PelicanFF3.Packet({origin=origin,velocity=best.velocity,power=power,launchHead=origin},false)
        if not packet then pending.outcome='CANCELLED_BEFORE_REQUEST';setGate(packetReason);return false end
        attempts=attempts+1;pending.outcome='REQUESTING'
        log('THROW_AWAY',string.format('manual power=95 angle=%.2f modeledExitY=%.2f exitT=%.3f grounding=UNVERIFIED',math.deg(best.angle),best.height,best.time))
        local ok,err=pcall(function() ball.remote:FireServer(table.unpack(packet,1,packet.n)) end)
        controller.history.Shot({mode='MANUAL_HIGH_AWAY',power=power,origin=origin,velocity=best.velocity,time=best.time,arrival=best.point},nil,nil,ok and 'API_ACCEPTED_UNCONFIRMED' or 'AMBIGUOUS_NO_RETRY','MANUAL_AWAY')
        if ok then sent=sent+1;pending.outcome='API_ACCEPTED_UNCONFIRMED';setGate('THROW_AWAY_SENT_UNCONFIRMED')
        else ambiguous=ambiguous+1;pending.outcome='AMBIGUOUS_NO_RETRY';fatalError=clean(err);controller.Stop('REQUEST_AMBIGUOUS_NO_RETRY');return false end
        preserve(false);return true
    end)
    if not success then fatalError=clean(result);log('THROW_AWAY_ERROR',result);controller.Stop('THROW_AWAY_RUNTIME_ERROR');return false end
    return result
end

local function sample(player,now)
    local model,root,head,hum=body(player)
    if not model then samples[player]=nil; return end
    local velocity=root.AssemblyLinearVelocity
    if not vector(velocity) or flat(velocity).Magnitude>55 then return end
    local s=samples[player]
    if not s or s.model~=model or now-(s.motionAt or s.at)>.35 then
        s={model=model,p=root.Position,v=velocity,at=now,n=1,turn=0,routeTurn=0,path={},motionSince=nil,observedSpeed=0,
            motionAt=now,motionP=root.Position,motionV=velocity,motionFrame=motionFrame}; samples[player]=s
        s.path[1]={at=now,p=root.Position}
    elseif s.motionFrame~=motionFrame then
        local dt=now-s.motionAt
        if dt>0 then
            local observed=(root.Position-s.motionP)/dt
            -- A teleport makes interception estimates stale, rather than a route ban.
            if observed.Magnitude>100 then s.n=0; s.path={}; s.motionSince=nil end
            s.observedSpeed=flat(observed).Magnitude
            if s.observedSpeed>=CFG.MinMoveSpeed and flat(velocity).Magnitude>=CFG.MinMoveSpeed and observed.Magnitude<=100 then
                s.motionSince=s.motionSince or s.motionAt
            else s.motionSince=nil end
            s.turn=clamp((velocity-s.motionV).Magnitude/30,0,1)
            s.routeTurn=clamp(flat(velocity-s.motionV).Magnitude/30,0,1)
            s.n=s.n+1
            s.motionP,s.motionV,s.motionAt=root.Position,velocity,now
            s.path[#s.path+1]={at=now,p=root.Position}
        end
        s.motionFrame=motionFrame
    end
    local readElapsed=now-s.motionAt
    if readElapsed>0 and (root.Position-s.motionP).Magnitude/readElapsed>100 then
        s.n=0;s.path={};s.motionSince=nil
    end
    -- Re-reading an unchanged pose during a native solve/animation is not a
    -- second physics observation. Keep AFK history intact, but inspect actual
    -- current position/velocity so a stop, cut or teleport cannot slip through.
    s.turn=math.max(s.turn,clamp((velocity-s.v).Magnitude/30,0,1))
    s.routeTurn=math.max(s.routeTurn,clamp(flat(velocity-s.v).Magnitude/30,0,1))
    s.p,s.v,s.at=root.Position,velocity,now
    while #s.path>1 and now-s.path[1].at>CFG.MotionWindow do table.remove(s.path,1) end
    s.hum,s.head,s.root,s.name=hum,head,root,player.Name
    controller.passPlan.observe(s,player)
    return s
end
local function receiverReady(player,s,now,point)
    if controller.IsBlacklisted(player) then return false,'BLACKLISTED' end
    if not teammate(player) then return false,'NOT_CURRENT_TEAMMATE' end
    if (not lines.los or lines.status~='OBSERVED_LINES_STABLE' or now-lines.at>.3) then return false,'LOS_UNVERIFIED' end
    if not s or s.n<2 or now-s.at>.3 then return false,'MOVEMENT_UNVERIFIED' end
    local model,root=body(player)
    if not model or model~=s.model then return false,'MOVEMENT_UNVERIFIED' end
    if not onField(root.Position) then return false,'OFF_FIELD' end
    if controller.league.ScreenEligible and controller.league.ScreenEligible(player,s,now) then
        if point and (downfield(point)>0 or not onField(point)) then return false,'SCREEN_ARRIVAL_NOT_BEHIND_LOS' end
        return true
    end
    if not controller.field.BeyondMinimum(root.Position) then return false,'INSIDE_OR_TOO_CLOSE_TO_LOS' end
    if not vector(root.AssemblyLinearVelocity) or flat(root.AssemblyLinearVelocity).Magnitude<CFG.MinMoveSpeed then return false,'IDLE_OR_ROUTE_NOT_READY' end
    if not s.motionSince or now-s.motionSince<CFG.MinMotionAge or s.observedSpeed<CFG.MinMoveSpeed then return false,'IDLE_OR_ROUTE_NOT_READY' end
    local travel=0
    for i=2,#s.path do travel=travel+flat(s.path[i].p-s.path[i-1].p).Magnitude end
    if travel<CFG.MinMotionTravel then return false,'INSUFFICIENT_RECENT_MOVEMENT' end
    if point and (not controller.field.BeyondMinimum(point) or not onField(point)) then return false,'ARRIVAL_INSIDE_LOS_OR_OFF_FIELD' end
    return controller.receiverFilter.allowed(player)
end
-- League profile reuses the existing bounded HUD scan and native controller.
do
    local l=controller.league
    function l.VipText(raw)
        return type(raw)=='string' and raw:gsub('<[^>]*>',''):gsub('^%s+',''):gsub('%s+$',''):upper()=='VIP SERVER'
    end
    function l.UI(action,...)
        local ok,result=pcall(action,...)
        if not ok then fatalError=clean(result);log('LEAGUE_UI_ERROR',result);controller.Stop('LEAGUE_UI_ERROR');return false end
        return result
    end
    function l.ClearScreen(reason)
        local old=l.screen;l.screen=nil;l.screenStatus=reason or 'OFF'
        if l.screenButton then l.screenButton.Text='SCREEN' end
        if old then
            opportunities[old.player]=nil;shotCache[old.player]=nil
            if choice and choice.player==old.player then releaseChoice() end
            log('SCREEN_STOP',l.screenStatus)
        end
    end
    function l.ValidScreen(now)
        local a=l.screen
        if not a or stopped or l.mode~='LEAGUE' or not auto or not throwing or not possession.wasReady
            or a.epoch~=possession.epoch or a.generation~=lines.generation or a.team~=me.Team
            or a.qbModel~=me.Character or a.tool~=possession.tool or usedTools[a.tool]==a.epoch or not teammate(a.player) or a.model~=a.player.Character then return false end
        local _,root=body(a.player)
        return root~=nil and onField(root.Position) and downfield(root.Position)<=0 and downfield(root.Position)>=-l.screenDepth*3
    end
    function l.ScreenEligible(player,s,now)
        local a=l.screen
        if not a or a.player~=player or not l.ValidScreen(now) or not s or s.n<2 or now-s.at>.3 then return false end
        local _,root=body(player)
        return root~=nil and vector(root.AssemblyLinearVelocity) and flat(root.AssemblyLinearVelocity).Magnitude<CFG.MinMoveSpeed
            and (s.observedSpeed or math.huge)<CFG.MinMoveSpeed
    end
    function controller.SelectScreen(player)
        if stopped or l.mode~='LEAGUE' or not auto or not throwing or not instance(player,'Player') or player==me or not teammate(player) then return false end
        observePossession(os.clock())
        local ball,why=ready()
        if not ball or not readLines(os.clock()) or controller.field.QBPast(ball.root) then setGate(why or 'SCREEN_REQUIRES_VALID_QB_LOS');return false end
        if usedTools[ball.tool]==possession.epoch then setGate('SCREEN_POSSESSION_ALREADY_ATTEMPTED');return false end
        local model,root=body(player)
        if not model or not onField(root.Position) or downfield(root.Position)>0 or downfield(root.Position)<-l.screenDepth*3 then
            setGate('SCREEN_PLAYER_MUST_BE_JUST_BEHIND_LOS');return false
        end
        releaseChoice();l.ClearScreen('RESELECTED')
        l.screen={player=player,model=model,epoch=possession.epoch,generation=lines.generation,team=me.Team,qbModel=me.Character,tool=ball.tool}
        l.screenStatus='ARMED_THIS_POSSESSION';if l.screenButton then l.screenButton.Text='SCR ON' end
        if receiverMenu then receiverMenu.Visible=false end
        setGate('SCREEN_ARMED_THIS_POSSESSION');log('SCREEN_ARM','Explicit stationary receiver exception; same possession only')
        return true
    end
    function controller.SetProfile(value,source)
        if stopped or not ({AUTO=true,CASUAL=true,LEAGUE=true})[value] then return false end
        l.requested=value
        if source=='USER' then ff3Options.Profile=value end -- loader X retains deliberate profile selection
        local mode=(value=='LEAGUE' or value=='AUTO' and l.vipSeen) and 'LEAGUE' or 'CASUAL'
        if l.mode~=mode then
            releaseChoice();l.ClearScreen('PROFILE_CHANGED')
            if not controller.comeback.cancel() or not controller.receiverFilter.cancel() then
                fatalError='Profile worker cleanup failed';controller.Stop('PROFILE_CLEANUP_FAILED');return false
            end
            if mode=='LEAGUE' then
                l.saved={filter=controller.receiverFilter.mode,mag=controller.mag.enabled,chat=controller.comeback.enabled,plan=controller.passPlan.mode}
                controller.receiverFilter.mode='ANY';controller.receiverFilter.status='LEAGUE_ANY'
                controller.mag.enabled=false;controller.mag.status='LEAGUE_OFF';controller.comeback.enabled=false;controller.comeback.status='LEAGUE_OFF'
                controller.passPlan.mode='NORMAL'
            elseif l.saved then
                controller.receiverFilter.mode=l.saved.filter;controller.receiverFilter.status=l.saved.filter=='ANY' and 'ANY' or 'WAIT_FRIEND_CHECKS'
                controller.mag.enabled=l.saved.mag;controller.comeback.enabled=l.saved.chat;controller.passPlan.mode=l.saved.plan;l.saved=nil
            end
            l.mode=mode;controller.mag.RefreshModes()
            if receiverMenu then receiverMenu.Visible=false end
            expanded=false;log('PROFILE_MODE',mode)
        end
        l.source=source or (value=='AUTO' and l.vipSeen and 'VISIBLE_VIP_HINT_UNVERIFIED_LEAGUE' or 'EXPLICIT_PROFILE')
        if l.Paint then l.Paint() end
        return true
    end
    function l.Update(now)
        if l.screen and not l.ValidScreen(now) then l.ClearScreen('SCREEN_CONTEXT_CHANGED') end
        if now<l.nextCheck then return end
        l.nextCheck=now+.5
        if l.requested=='AUTO' and not l.vipSeen then
            for _,o in ipairs(lines.labels) do
                if o.Parent and o:IsDescendantOf(pg) and l.VipText(o.Text) then
                    local shown=true;local at=o
                    for _=1,16 do
                        if not at then break end
                        if instance(at,'GuiObject') and not at.Visible or instance(at,'LayerCollector') and not at.Enabled then shown=false;break end
                        at=at.Parent
                    end
                    local camera=workspace.CurrentCamera
                    if shown and (not finite(o.TextTransparency) or o.TextTransparency<1) and camera and o.AbsolutePosition.X+o.AbsoluteSize.X>0 and o.AbsolutePosition.X<camera.ViewportSize.X and o.AbsolutePosition.Y>=0 and o.AbsolutePosition.Y<camera.ViewportSize.Y*.4
                        and o.AbsoluteSize.X>0 and o.AbsoluteSize.Y>0 then
                        l.vipSeen=true;controller.SetProfile('AUTO','VISIBLE_VIP_HINT_UNVERIFIED_LEAGUE');break
                    end
                end
            end
        end
    end
end

-- Optional team-only route call. Reuses the decision snapshot; no native solves,
-- world scan, chat UI manipulation, public-channel or guessed remote fallback.
function controller.comeback.cancel()
    local c=controller.comeback
    c.observations={};c.snapshot=nil
    local work=c.worker
    if work then
        work.active=false
        if work.invoked then c.outcome='CANCELLED_IN_FLIGHT_DELIVERY_UNKNOWN' end
        if work.thread and coroutine.status(work.thread)~='dead' and coroutine.running()~=work.thread then
            local ok=pcall(task.cancel,work.thread)
            if not ok then return false end
        end
        c.worker=nil
    end
    return true
end
function controller.SetComebackChat(value)
    if controller.league.mode=='LEAGUE' and value then return false end
    if stopped or type(value)~='boolean' then return false end
    if not controller.comeback.cancel() then return false end
    local c=controller.comeback
    c.enabled=value;env.PELICAN_FF3_COMEBACK_CHAT=value;c.status=value and 'IDLE' or 'OFF'
    if c.button then c.button.Text=value and 'CB ON' or 'CB OFF' end
    return true
end
function controller.comeback.near(s,d)
    if not lines.forward or not onField(d.p) then return false end
    local gap=flat(s.p-d.p);local distance=gap.Magnitude
    -- This is a route-call policy, not a measured interception/catch radius.
    -- A WR already coming back or separating does not need this instruction.
    return distance<=15 and (d.p-s.p):Dot(lines.forward)>=-3
        and flat(s.v):Dot(lines.forward)>=-2
        and (distance<.1 or flat(s.v-d.v):Dot(gap/distance)<=2)
end
-- Route advice only: these explicit space/observation policies are not catch
-- radii or a new throw solver. Right is the WR's right while facing downfield.
function controller.comeback.prevent(s,defenders)
    if not lines.forward then return end
    local forward=lines.forward;local velocity=flat(s.v);local speed=velocity.Magnitude
    if speed<8 or velocity:Dot(forward)<speed*.85 then return end
    local right=V(-forward.Z,0,forward.X);local prevent,nearest=nil,math.huge
    for _,d in ipairs(defenders) do
        local gap=flat(d.p-s.p);local ahead=gap:Dot(forward)
        if onField(d.p) and ahead>=0 and ahead<=speed*1.4+12 and math.abs(gap:Dot(right))<=12 then
            local future=flat(d.p+d.v*.9-s.p-velocity*.9).Magnitude
            if future<16 and future<nearest then prevent,nearest=d,future end
        end
    end
    return prevent
end
function controller.comeback.route(s,defenders,prevent)
    prevent=prevent or controller.comeback.prevent(s,defenders)
    if not prevent then return end
    local forward=lines.forward;local right=V(-forward.Z,0,forward.X);local speed=flat(s.v).Magnitude
    local function space(direction)
        local minimum,finish=math.huge,math.huge
        for i=1,3 do
            local time=i*.3;local point=s.p+direction*speed*time
            if not onField(point) or downfield(point)<0 then return end
            local clearance=math.huge
            for _,d in ipairs(defenders) do
                -- Extrapolate observed motion and reserve growing uncertainty
                -- for a defender changing direction. Advisory, never pass safety.
                local gap=flat(point-d.p-d.v*time).Magnitude-(3+time*3)
                clearance=math.min(clearance,gap)
            end
            minimum=math.min(minimum,clearance);finish=clearance
        end
        return {minimum=minimum,finish=finish}
    end
    local straight=space(flat(s.v)/speed)
    if not straight then return nil,prevent end
    local best
    for _,option in ipairs({{'slant right',(forward+right)/math.sqrt(2)}, {'slant left',(forward-right)/math.sqrt(2)}, {'cut back',-forward}}) do
        local room=space(option[2])
        if room and room.minimum>=2 and room.finish>=6 and room.finish>=straight.finish+4
            and room.minimum>=straight.minimum+1 then
            -- Retain useful downfield progress when a diagonal has room; come
            -- back only when neither slant qualifies. Opponents break side ties.
            if not best or option[1]~='cut back' and room.finish+room.minimum>best.score then
                best={text=option[1],score=room.finish+room.minimum}
            end
        end
    end
    return best and best.text or nil,prevent
end
function controller.comeback.valid(data,player,defender,instruction)
    if stopped or not controller.comeback.enabled or not auto or not throwing or pending or sequence
        or receiverMenu and receiverMenu.Visible or not choice or not choice.manualOnly then return false end
    if os.clock()-data.at>.3 or data.epoch~=possession.epoch or data.generation~=lines.generation
        or data.team~=me.Team or lines.status~='OBSERVED_LINES_STABLE' then return false end
    local ball=ready()
    if not ball or ball.nativeThrow or ball.tool~=data.tool or ball.model~=data.model or controller.field.QBPast(ball.root) then return false end
    local s=sample(player,os.clock())
    if not receiverReady(player,s,os.clock()) or s.model~=data.models[player] then return false end
    local db=Players:GetPlayerFromCharacter(defender)
    if not db or db.Neutral or not db.Team or db.Team==me.Team then return false end
    local model,root=body(db)
    if model~=defender or not vector(root.AssemblyLinearVelocity) or flat(root.AssemblyLinearVelocity).Magnitude>55 then return false end
    if instruction then
        if not controller.receiverFilter.friend(player) then return false end
        -- Re-read the complete bounded opponent roster before sending, including
        -- players who entered/respawned since the decision snapshot.
        local roster=Players:GetPlayers();if #roster>CFG.MaxRoster then return false end
        local defenders={}
        for _,p in ipairs(roster) do
            if p~=me and not p.Neutral and p.Team and p.Team~=me.Team then
                local m,r=body(p)
                if not m or not vector(r.AssemblyLinearVelocity) or flat(r.AssemblyLinearVelocity).Magnitude>55 then return false end
                defenders[#defenders+1]={model=m,p=r.Position,v=r.AssemblyLinearVelocity}
            end
        end
        local text,prevent=controller.comeback.route(s,defenders)
        return text==instruction and prevent and prevent.model==defender
    end
    return controller.comeback.near(s,{p=root.Position,v=root.AssemblyLinearVelocity})
end
function controller.comeback.channel()
    local service=game:GetService('TextChatService')
    if not service or service.CreateDefaultTextChannels~=true or not me.Team or me.Neutral then return end
    local color=me.Team.TeamColor
    if not color or not color.Name or me.TeamColor~=color then return end
    local folder=service:FindFirstChild('TextChannels')
    if not folder or not folder:IsA('Folder') then return end
    local channels=folder:GetChildren()
    if #channels>64 then return end
    local channel
    for _,o in ipairs(channels) do
        if o.Name=='RBXTeam'..color.Name then
            if channel or not o:IsA('TextChannel') then return end
            channel=o
        end
    end
    if not channel then return end
    local roster=Players:GetPlayers();if #roster>CFG.MaxRoster then return end
    local members={}
    for _,p in ipairs(roster) do
        -- Default team channels group by color; reject shared opponent colors.
        if not p.Neutral and p.Team and p.Team.TeamColor==color and p.Team~=me.Team then return end
        if not p.Neutral and p.Team==me.Team then members[p.UserId]=true end
    end
    local sources=channel:GetChildren();if #sources>CFG.MaxRoster then return end
    local own
    for _,o in ipairs(sources) do
        if not o:IsA('TextSource') or not members[o.UserId] then return end
        if o.UserId==me.UserId then if own then return end;own=o end
    end
    if own and own.CanSend==true then return channel end
end
function controller.comeback.update(now)
    local c=controller.comeback
    if c.worker then
        if now-c.worker.at>5 then
            if not c.cancel() then error('Comeback chat worker cleanup failed') end
            c.enabled=false;env.PELICAN_FF3_COMEBACK_CHAT=false
            c.status='SEND_TIMEOUT_DISABLED_NO_RETRY';if c.button then c.button.Text='CB OFF' end
        end
        return
    end
    local data=c.snapshot;c.snapshot=nil
    if data==nil then return end -- no decision tick on this physics frame
    if not data or not c.enabled or stopped or pending or sequence or not choice or not choice.manualOnly then
        c.observations={};return
    end
    local last=env.PELICAN_FF3_COMEBACK_LAST_ATTEMPT
    if c.calledEpoch==data.epoch or finite(last) and now>=last and now-last<30 then c.observations={};c.status='COOLDOWN';return end
    local seen={};local candidate;local routeBudget=2
    for _,r in ipairs(data.receivers) do
        local s=r.sample;local nearest,dist=nil,math.huge
        local instruction;local prevent=c.prevent(s,data.defenders)
        if prevent then
            -- Never turn an unknown/nonfriend streak into a generic call.
            -- ANY targeting remains ANY; only this advisory needs friendship.
            if controller.receiverFilter.friend(r.player) and routeBudget>0 then
                routeBudget=routeBudget-1;instruction=c.route(s,data.defenders,prevent)
                if instruction then nearest=prevent end
            end
        else
            for _,d in ipairs(data.defenders) do
                if c.near(s,d) then
                    local gap=flat(s.p-d.p).Magnitude
                    if gap<dist then nearest,dist=d,gap end
                end
            end
        end
        if nearest then
            seen[r.player]=true
            local old=c.observations[r.player]
            if not old or old.model~=s.model or old.defender~=nearest.model or old.epoch~=data.epoch
                or old.instruction~=instruction or old.team~=data.team or old.generation~=data.generation or now-old.at>.3 then
                old={model=s.model,defender=nearest.model,instruction=instruction,epoch=data.epoch,team=data.team,generation=data.generation,since=now}
                c.observations[r.player]=old
            end
            old.at=now
            if now-old.since>=(instruction and .65 or 2) and (not candidate or old.since<candidate.since) then candidate=old;candidate.player=r.player end
        end
    end
    for p in pairs(c.observations) do if not seen[p] then c.observations[p]=nil end end
    if not candidate then c.status='OBSERVING';return end
    if now<c.nextProbe then return end
    c.status='COVERAGE_PERSISTED'
    c.nextProbe=now+2
    if not task or type(task.defer)~='function' or type(task.cancel)~='function' then c.status='SCHEDULER_UNAVAILABLE';return end
    local channel=c.channel()
    if not channel then c.status='TEAM_CHANNEL_UNAVAILABLE';return end
    local work={active=true,at=now};c.worker=work;c.status='QUEUED'
    work.thread=task.defer(function()
        local ok,err=pcall(function()
            if not work.active or not c.valid(data,candidate.player,candidate.defender,candidate.instruction) or c.channel()~=channel then c.status='CANCELLED_BEFORE_SEND';return end
            c.calledEpoch=data.epoch;c.attempts=c.attempts+1;env.PELICAN_FF3_COMEBACK_LAST_ATTEMPT=os.clock()
            work.invoked=true;c.status='SENDING';c.outcome='AWAITING_RESULT'
            -- Exactly the requested text. No /team prefix, name, suffix or UI
            -- target switch. SendAsync may be denied by platform chat policy.
            c.instruction=candidate.instruction or 'cut back'
            local result=channel:SendAsync(c.instruction)
            if not work.active or stopped then return end
            c.outcome=result and tostring(result.Status) or 'NO_RESULT_DELIVERY_UNKNOWN'
            c.status='RESULT_RECORDED_NO_RETRY'
            if not result or result.Status~=Enum.TextChatMessageStatus.Success then
                c.enabled=false;env.PELICAN_FF3_COMEBACK_CHAT=false;c.status='SEND_NOT_SUCCESS_DISABLED_NO_RETRY'
                if c.button then c.button.Text='CB OFF' end
            end
            log('COMEBACK_CHAT',c.outcome)
        end)
        if c.worker==work then c.worker=nil end
        if not ok and not stopped then fatalError=clean(err);log('COMEBACK_ERROR',err);controller.Stop('COMEBACK_RUNTIME_ERROR_NO_RETRY') end
    end)
end
local function predict(s,t) return s.p+s.v*t end
-- Inherited vertical/horizontal reach estimates remain uncalibrated. Search
-- actual vertical flight intervals against a speed-bounded defender pursuit disk.
-- Instant direction changes favor the defender; this is not a catch guarantee.
local function linearMinimum(rx,rz,vx,vz,lo,hi,k)
    local vv=vx*vx+vz*vz; local at=hi
    if vv>k*k+1e-9 then
        local dot=rx*vx+rz*vz; local tc=-dot/vv
        local perp=math.max(0,rx*rx+rz*rz-dot*dot/vv)
        at=clamp(tc+k*math.sqrt(perp/(vv*(vv-k*k))),lo,hi)
    end
    local x,z=rx+vx*at,rz+vz*at
    return math.sqrt(x*x+z*z)-k*at
end
local function runSpeed(s)
    local speed=math.max(flat(s.v).Magnitude,s.observedSpeed or 0)
    if s.hum and finite(s.hum.WalkSpeed) then speed=math.max(speed,s.hum.WalkSpeed) end
    return speed
end
local function lane(shot,d,direct,both,earlyUntil)
    controller.coverageMath.verticalBands=controller.coverageMath.verticalBands+1
    local o,v,t=shot.origin,shot.velocity,shot.time
    local reach=12.2
    if d.hum and finite(d.hum.JumpPower) then reach=clamp(d.hum.JumpPower^2/(2*workspace.Gravity)+5,12.2,24) end
    local bottom,top=d.p.Y-2,d.p.Y+reach
    local disc=v.Y*v.Y-2*CFG.Gravity*(bottom-o.Y)
    if disc<0 then return 45,both and 45 or nil,earlyUntil and 45 or nil end
    local r=math.sqrt(disc); local lo,hi=math.max(0,(v.Y-r)/CFG.Gravity),math.min(t,(v.Y+r)/CFG.Gravity)
    if hi<lo then return 45,both and 45 or nil,earlyUntil and 45 or nil end
    local bodyRadius=4.5+d.turn*3
    local function interval(a,b)
        if b<a then return 45,both and 45 or nil,earlyUntil and 45 or nil end
        local vx,vz=v.X,v.Z
        if direct then vx,vz=vx-d.v.X,vz-d.v.Z end
        local first=linearMinimum(o.X-d.p.X,o.Z-d.p.Z,vx,vz,a,b,direct and 0 or runSpeed(d))-bodyRadius
        if both then
            local early=earlyUntil and (a<=earlyUntil and linearMinimum(o.X-d.p.X,o.Z-d.p.Z,v.X-d.v.X,v.Z-d.v.Z,a,math.min(b,earlyUntil),0)-bodyRadius or 45)
            return first,linearMinimum(o.X-d.p.X,o.Z-d.p.Z,v.X-d.v.X,v.Z-d.v.Z,a,b,0)-bodyRadius,early
        end
        return first
    end
    local high=v.Y*v.Y-2*CFG.Gravity*(top-o.Y)
    if high<=0 then return interval(lo,hi) end
    r=math.sqrt(high)
    local enter,leave=(v.Y-r)/CFG.Gravity,(v.Y+r)/CFG.Gravity
    local early,earlyDirect,earlyContest=interval(lo,math.min(hi,enter))
    local late,lateDirect,lateContest=interval(math.max(lo,leave),hi)
    return math.min(early,late),both and math.min(earlyDirect,lateDirect) or nil,
        earlyUntil and math.min(earlyContest,lateContest) or nil
end
function riskPolicy.BurnStart(shot,receiver)
    shot.trustBurn=nil
    if riskPolicy.mode~='TRUST' or (shot.mode~='Bullet' and shot.mode~='Dime')
        or shot.jumpBullet or shot.nativeCoverageJump or shot.magTrial or shot.screen then return end
    local motion=flat(receiver.v)
    if not lines.forward or motion.Magnitude<CFG.MinMoveSpeed or motion.Unit:Dot(lines.forward)<.5
        or flat(shot.arrival-receiver.p):Dot(motion)<=0 then return end
    shot.trustBurn={Allowed=false,Reason='NO_TRAILING_THREAT',Threats=0,Route=motion.Unit,
        Horizon=shot.time+math.max(0,shot.networkPing or 0),
        EarlyUntil=shot.time-math.min(shot.time*riskPolicy.burn.contestFraction,riskPolicy.burn.contestSeconds)}
end
function riskPolicy.BurnEarlyUntil(shot,receiver,d)
    local b=shot.trustBurn
    if not b then return end
    local gap=math.min(flat(receiver.p-d.p):Dot(b.Route),
        flat(predict(receiver,b.Horizon)-predict(d,b.Horizon)):Dot(b.Route))
    local closing=math.max(1,flat(shot.velocity-d.v):Dot(b.Route))
    -- More separation makes the ball pass the trailing corner earlier. Move
    -- the same contest boundary back so a bigger burn cannot grade worse.
    return math.max(0,b.EarlyUntil-math.max(0,gap-riskPolicy.burn.gap)/closing)
end
function riskPolicy.BurnGrade(shot,receiver,d,clearance,path,earlyDirect)
    local b=shot.trustBurn
    if not b or clearance>=CFG.ThrowMargin and path>=CFG.ThrowLane then return end
    b.Threats=b.Threats+1
    local relative=flat(receiver.p-d.p)
    local future=flat(predict(receiver,b.Horizon)-predict(d,b.Horizon))
    local gap,futureGap=relative:Dot(b.Route),future:Dot(b.Route)
    local side=(relative-b.Route*gap).Magnitude
    b.Gap=math.min(b.Gap or math.huge,gap)
    b.ProjectedGap=math.min(b.ProjectedGap or math.huge,futureGap)
    b.EarlyLane=math.min(b.EarlyLane or math.huge,earlyDirect or -math.huge)
    -- Only trailing corners get the contest allowance. Other lane/endpoint
    -- threats still veto it. Permit the final catch contest, not an earlier
    -- direct interception. Reuse lane()'s actual reachable-height intervals.
    if gap<riskPolicy.burn.gap-1e-6 or relative:Dot(lines.forward)<=0
        or side>riskPolicy.profiles.TRUST.lateral then b.Blocked='DEFENDER_NOT_TRAILING'
    elseif futureGap<riskPolicy.burn.gap-1e-6 then b.Blocked='BURN_CLOSING'
    elseif not earlyDirect or earlyDirect<=0 then b.Blocked='EARLY_INTERCEPTION_PATH' end
end
function riskPolicy.BurnFinish(shot)
    local b=shot.trustBurn
    if not b then return end
    local p=riskPolicy.profiles.TRUST
    b.Reason=b.Blocked or (shot.safetyOverTop or shot.safetyRead and shot.safetyRead.High) and 'SAFETY_OVER_TOP'
        or (shot.routeLateral or math.huge)>p.lateral and 'ROUTE_CORRECTION'
        or (shot.receiverTurn or 1)>p.turn and 'ROUTE_UNSTABLE'
        or (shot.receiverETA or math.huge)>shot.time+p.arrivalSlack and 'RECEIVER_LATE'
        or b.Threats==0 and 'NO_TRAILING_THREAT' or 'TRAILING_CORNER_ADVANTAGE'
    b.Allowed=b.Reason=='TRAILING_CORNER_ADVANTAGE'
    b.Route=nil -- retain scalar diagnostics only
end
local function risk(shot,receiver,defenders)
    controller.coverageMath.grades=controller.coverageMath.grades+1
    local margin,laneMargin,wideMargin,wideLane=45,45,45,45; local t=shot.time
    local pingBudget=finite(shot.networkPing) and math.max(0,shot.networkPing) or 0
    local firstDB,directLane=math.huge,45
    local enhanced=controller.coverageWindows.enabled or controller.league.mode=='LEAGUE'
    local layers=enhanced and {Underneath=0,Deeper=0,LaneThreats=0,CatchThreats=0} or nil
    local flight=flat(shot.arrival-shot.origin)
    -- The scene read uses a common ordinary-Bullet horizon, not the elevated
    -- candidate's different lead point. It is policy geometry, not role proof
    -- or a calibrated percentage of the game's catch hitbox.
    local read
    if controller.safety.enabled and lines.forward then
        local reference=shot.variant=='Bullet' and shot or receiver.chestReference
        if reference and reference.at and os.clock()-reference.at>CFG.CacheAge then reference=nil end
        local horizon=reference and reference.time or math.max(.05,flat(receiver.p-shot.origin).Magnitude/95)
        local motion=flat(receiver.v);local along=motion:Dot(lines.forward)
        read={State='NO_HIGH_SAFETY',High=false,Dropping=false,Contested=false,
            Slant=along>=CFG.MinMoveSpeed and (motion-lines.forward*along).Magnitude>=CFG.MinMoveSpeed,Horizon=horizon}
        receiver.dropHistory=receiver.dropHistory or setmetatable({}, {__mode='k'})
    end
    shot.safetyRead=read;shot.contestedChestThreat=false
    local route=flat(receiver.v)
    route=route.Magnitude>0 and lines.forward and route:Dot(lines.forward)>0 and route.Unit or nil
    shot.safetyOverTop,shot.safetyName=false,nil
    shot.marginDB,shot.laneDB,shot.marginActor,shot.laneActor=nil,nil,nil,nil
    riskPolicy.BurnStart(shot,receiver)
    for _,d in ipairs(defenders) do
        -- Instant turning at observed/normal run speed is optimistic for the DB.
        -- A trailing defender must cover the actual distance before arrival;
        -- a stationary prevent defender can move instead of staying frozen.
        local distance=flat(shot.arrival-d.p).Magnitude
        local speed=runSpeed(d)
        local baseClearance=distance-speed*t-(4.5+d.turn*3)
        local clearance=baseClearance-(enhanced and speed*pingBudget or 0)
        local eta=speed>0 and math.max(0,distance-(4.5+d.turn*3))/speed or (distance<=4.5+d.turn*3 and 0 or math.huge)
        firstDB=math.min(firstDB,eta)
        local basePath,directPath,earlyDirect=lane(shot,d,false,true,riskPolicy.BurnEarlyUntil(shot,receiver,d))
        if directPath then directLane=math.min(directLane,directPath-(enhanced and speed*pingBudget or 0)) end
        if clearance<margin then margin=clearance;shot.marginDB=d.name;shot.marginActor=d end
        local pathClearance=basePath-(enhanced and speed*pingBudget or 0)
        riskPolicy.BurnGrade(shot,receiver,d,clearance,pathClearance,earlyDirect)
        if read then
            local relative=flat(d.p-receiver.p);local depth=relative:Dot(lines.forward)
            local later=relative+flat(d.v-receiver.v)*(read.Horizon+pingBudget)
            local laterDepth=later:Dot(lines.forward)
            local radius=4.5+d.turn*3 -- inherited model envelope; not a verified catch radius
            local side=(relative-lines.forward*depth).Magnitude
            local laterSide=(later-lines.forward*laterDepth).Magnitude
            local relevant=side<=speed*(read.Horizon+pingBudget)+radius or laterSide<=radius
            local key=d.model or d
            local dropping=relevant and depth>0 and flat(d.v):Dot(lines.forward)<=-CFG.MinMoveSpeed
                and flat(d.v):Dot(-relative)>0
            if dropping then receiver.dropHistory[key]=os.clock();read.Dropping=true end
            local recent=receiver.dropHistory[key] and os.clock()-receiver.dropHistory[key]<=CFG.MotionWindow
            local catchClearance=flat(receiver.p+flat(receiver.v)*(read.Horizon+pingBudget)-d.p).Magnitude
                -speed*(read.Horizon+pingBudget)-radius
            if recent and relevant and catchClearance<CFG.ThrowMargin then receiver.dropHistory[key]=os.clock() end
            if relevant and depth>radius and laterDepth>radius and not dropping and not (recent and catchClearance<CFG.ThrowMargin) then read.High=true end
            if relevant and read.Slant and (dropping or recent) and catchClearance<CFG.ThrowMargin then
                read.Contested=true
                if shot.variant=='Bullet' and clearance<CFG.ThrowMargin then shot.contestedChestThreat=true end
            end
        end
        -- Reuse this exact grade for the over-top check instead of rebuilding
        -- the same defender vertical intervals in coverage().
        if route and not shot.safetyOverTop then
            local relative=flat(d.p-receiver.p);local along=relative:Dot(route)
            if along>=0 and relative:Dot(lines.forward)>0 and (relative-route*along).Magnitude<=speed*t+(4.5+d.turn*3)
                and (baseClearance<CFG.ThrowMargin or basePath<CFG.ThrowLane) then shot.safetyOverTop=true;shot.safetyName=d.name end
        end
        if layers then
            local fraction=flight.Magnitude>0 and flat(d.p-shot.origin):Dot(flight)/(flight.Magnitude*flight.Magnitude) or 0
            if lines.forward and flat(d.p-receiver.p):Dot(lines.forward)>0 then layers.Deeper=layers.Deeper+1
            elseif fraction>0 and fraction<1 then layers.Underneath=layers.Underneath+1 end
            if pathClearance<CFG.ThrowLane then layers.LaneThreats=layers.LaneThreats+1 end
            if clearance<CFG.ThrowMargin then layers.CatchThreats=layers.CatchThreats+1 end
        end
        wideMargin=math.min(wideMargin,clearance-(enhanced and 0 or speed*pingBudget))
        wideLane=math.min(wideLane,pathClearance-(enhanced and 0 or speed*pingBudget))
        if pathClearance<laneMargin then laneMargin=pathClearance;shot.laneDB=d.name;shot.laneActor=d end
    end
    if read then
        read.State=read.High and 'SAFETY_HIGH_BULLET_ONLY' or read.Contested and 'DROPPING_SLANT_CONTEST'
            or read.Dropping and 'SAFETY_FLOATING_AUTO_ARC' or 'NO_HIGH_SAFETY'
    end
    shot.coverageLayers=layers
    shot.margin,shot.lane,shot.defenderETA=margin,laneMargin,firstDB
    shot.wideMargin,shot.wideLane=wideMargin,wideLane
    shot.powerAllowed=touch.fullAllowed(shot)
    if shot.mode=='Fit' then shot.fitAllowed=false end
    do
        local speed=runSpeed(receiver)
        shot.receiverETA=speed>0 and math.max(0,flat(shot.arrival-receiver.p).Magnitude-4.5)/speed or math.huge
        shot.raceAdvantage=firstDB-shot.receiverETA;shot.directLane=directLane
        local movement=flat(receiver.v)
        local residual=flat(shot.arrival-predict(receiver,t))
        shot.routeLateral=movement.Magnitude>0 and (residual-movement.Unit*residual:Dot(movement.Unit)).Magnitude or math.huge
        shot.receiverTurn=receiver.routeTurn or receiver.turn
    end
    riskPolicy.BurnFinish(shot)
    -- Once both clearances have a useful safety surplus, extra empty space
    -- must not make a slow floating arc beat an already-safe direct throw.
    shot.score=math.min(margin,CFG.ThrowMargin*2)*1.8+math.min(laneMargin,CFG.ThrowLane*2)*1.5-t*3-receiver.turn*12-(shot.receiverResidual or 0)*.25
    return shot
end
local lastNativeInputs
local function refreshNativeInputs()
    local q=profile.q
    local data={profile.Version}
    local fields={q.Angle,q.Power,q.ManualType,tostring(q.PreferHighArc),tostring(q.AutoCorrect)}
    for _,v in ipairs(fields) do data[#data+1]=v end
    for _,mode in ipairs({'Bullet','Fit','Dime','Jump'}) do
        local lead=profile.leads[mode]
        if typeof(lead)~='Vector2' then return false end
        data[#data+1]=lead.X; data[#data+1]=lead.Y
    end
    local smart=q.SmartPass
    data[#data+1]='smart:'..type(smart)..':'..tostring(smart)
    if type(smart)=='table' then
        data[#data+1]=tostring(smart.Enabled); data[#data+1]=tostring(smart.FitOnly); data[#data+1]=tostring(smart.MaxRange)
    end
    local oob=q.AntiOOB
    data[#data+1]='oob:'..type(oob)..':'..tostring(oob)
    if type(oob)=='table' then
        data[#data+1]=tostring(oob.Enabled); data[#data+1]=tostring(oob.XTolerance); data[#data+1]=tostring(oob.ZTolerance)
    end
    local signature=table.concat(data,':')
    if lastNativeInputs and lastNativeInputs~=signature then clearWindows(); if choice then choice.openSince=nil end end
    lastNativeInputs=signature
    return true
end
local function receivePossible(shot,s)
    local lead=profile.leads[shot.mode]
    if typeof(lead)~='Vector2' or not finite(lead.X) or not finite(lead.Y) then return false,'ENGINE_LEAD_CHANGED' end
    local ping=me:GetNetworkPing()
    if not finite(ping) or ping<0 then return false,'NETWORK_PREDICTION_UNVERIFIED' end
    local speed=math.max(flat(s.v).Magnitude,s.observedSpeed or 0)
    if s.hum and finite(s.hum.WalkSpeed) then speed=math.max(speed,s.hum.WalkSpeed) end
    local distance=flat(shot.arrival-s.p).Magnitude
    -- Necessary optimistic travel bound only. Native source uses time+ping and
    -- its configurable horizontal lead. No invented catch radius or jump zone.
    local budget=speed*(shot.time+ping)+math.abs(lead.X)
    shot.networkPing=ping
    shot.receiverResidual=flat(shot.arrival-predict(s,shot.time+ping)).Magnitude
    if distance>budget+math.max(.01,budget*.0001) then return false,'RECEIVER_CANNOT_REACH_ENGINE_ARRIVAL' end
    return true
end
local function safetyAhead(s,defenders,time,shot)
    local v=flat(s.v)
    if v.Magnitude<=0 or not lines.forward or v:Dot(lines.forward)<=0 then return false end
    local route=v.Unit
    for _,d in ipairs(defenders) do
        local relative=flat(d.p-s.p)
        local along=relative:Dot(route)
        if along>=0 and relative:Dot(lines.forward)>0 then
            local lateral=(relative-route*along).Magnitude
            if lateral<=runSpeed(d)*time+(4.5+d.turn*3) then
                local arrival=shot and shot.arrival or predict(s,time)
                local clearance=flat(arrival-d.p).Magnitude-runSpeed(d)*time-(4.5+d.turn*3)
                if clearance<CFG.ThrowMargin or shot and lane(shot,d)<CFG.ThrowLane then return true,d.name end
            end
        end
    end
    return false
end
local function coverage(shot,s,defenders)
    local forward=lines.forward and flat(s.v):Dot(lines.forward)>0
    local ahead=flat(shot.arrival-s.p):Dot(flat(s.v))>0
    shot.burnCandidate=forward and ahead and not shot.safetyOverTop or false
    shot.clearBurn=forward and ahead and not shot.safetyOverTop
        and shot.margin>=CFG.ThrowMargin and shot.lane>=CFG.ThrowLane or false
    controller.passPlan.assess(shot,s)
end
local function throwable(shot)
    if shot.planAllowed==false then return false end
    if shot.releaseBlocked then return false end
    if shot.powerAllowed==false then return false end
    if shot.safetyRead and shot.safetyRead.High and (shot.mode~='Bullet' or shot.jumpBullet or shot.nativeCoverageJump) then return false end
    if controller.safety.enabled and shot.mode=='Jump' and not shot.nativeCoverageJump then return false end
    if controller.safety.enabled and (shot.jumpBullet or shot.nativeCoverageJump) and (not shot.safetyRead or shot.safetyRead.State~='DROPPING_SLANT_CONTEST') then return false end
    if shot.mode=='Fit' and not shot.fitAllowed then return false end
    if controller.passPlan.openComfort and (shot.jumpBullet or shot.nativeCoverageJump) and not shot.jumpBulletAllowed then return false end
    local strict=shot.margin>=CFG.ThrowMargin and shot.lane>=CFG.ThrowLane
        and (not shot.safetyOverTop or shot.mode=='Bullet')
    if shot.nativeCoverageJump then return strict end
    if shot.magTrial then return strict and controller.mag.Allowed(shot.magPlayer) end
    if strict then return true end
    if riskPolicy.mode=='TRUST' and shot.trustBurn and shot.trustBurn.Allowed then return true end
    local p=riskPolicy.profiles[riskPolicy.mode]
    -- Risk modes govern a qualified catch window, including a crosser or a
    -- comeback. Forward-route classification must not veto an otherwise valid
    -- window. Bullet/covered Jump/Mag retain the strict branches above.
    return shot.mode~='Bullet' and not shot.softBullet and not shot.safetyOverTop
        and shot.margin>=p.margin and shot.lane>=p.lane and (shot.directLane or -math.huge)>0
        and (shot.raceAdvantage or -math.huge)>=p.race and (shot.receiverETA or math.huge)<=shot.time+p.arrivalSlack
        and (shot.routeLateral or math.huge)<=p.lateral and (shot.receiverTurn or 1)<=p.turn
end
controller.fit={}
function controller.jumpBullet.assess(shot,alternatives)
    shot.jumpBulletAllowed=true;shot.jumpBulletReason=nil;shot.jumpBulletChest=nil
    if not controller.passPlan.openComfort and not controller.safety.enabled then return true end
    if controller.safety.enabled and (not shot.safetyRead or shot.safetyRead.State~='DROPPING_SLANT_CONTEST') then
        shot.jumpBulletAllowed=false;shot.jumpBulletReason=shot.safetyRead and shot.safetyRead.State or 'SAFETY_READ_UNVERIFIED';return false
    end
    for _,other in ipairs(alternatives) do
        if other~=shot and not other.jumpBullet and not other.nativeCoverageJump and not other.magTrial and throwable(other)
            and (not controller.safety.enabled or other.mode=='Bullet') then
            shot.jumpBulletAllowed=false;shot.jumpBulletReason=other.mode=='Bullet' and 'ORDINARY_SAFE_BULLET_AVAILABLE' or 'ORDINARY_SAFE_PASS_AVAILABLE';return false
        end
    end
    for _,other in ipairs(alternatives) do
        if other.variant=='Bullet' and (other.margin<CFG.ThrowMargin or other.lane<CFG.ThrowLane)
            and (not controller.safety.enabled or other.contestedChestThreat==true) then
            if throwable(shot) then
                shot.jumpBulletReason='FRESH_CHEST_PATH_THREAT'
                shot.jumpBulletChest={Time=other.time,Margin=other.margin,Lane=other.lane,Variant=other.variant}
                return true
            end
        end
    end
    shot.jumpBulletAllowed=false;shot.jumpBulletReason='NO_SAFE_JUMP_OR_FRESH_CHEST_PATH_THREAT';return false
end
function controller.fit.assess(shot,alternatives,requiredVariant)
    shot.fitAllowed=true;shot.fitAlternativeVariant=nil;shot.fitSecondVariant=nil
    if not throwable(shot) or not (shot.defenderETA>shot.time) then
        shot.fitAllowed=false;shot.fitReason='FIT_NOT_SAFE_BEFORE_DB';return false
    end
    local late
    for _,other in ipairs(alternatives) do
        if other.mode~='Fit' and not other.jumpBullet and not other.nativeCoverageJump and not other.magTrial then
            if throwable(other) then shot.fitAllowed=false;shot.fitReason='SAFE_NON_FIT_AVAILABLE';return false end
            if (not requiredVariant or other.variant==requiredVariant) and other.defenderETA<=other.time
                and shot.time<other.time and (not late or other.time<late.time) then late=other end
        end
    end
    if not late and (controller.coverageWindows.enabled or controller.league.mode=='LEAGUE') and not shot.safetyOverTop then
        local chest,loft
        for _,other in ipairs(alternatives) do
            if other.margin<CFG.ThrowMargin or other.lane<CFG.ThrowLane or other.safetyOverTop then
                if other.variant=='Bullet' then chest=other elseif other.variant=='Dime' then loft=other end
            end
        end
        if chest and loft and (not requiredVariant or requiredVariant=='Bullet') then
            shot.fitAlternativeVariant='Bullet';shot.fitSecondVariant='Dime';shot.fitReason='COVERAGE_WINDOW_BETWEEN_LAYERS'
            shot.fitAlternativeTime=chest.time;shot.fitAlternativeDB=chest.defenderETA;return true
        end
    end
    if not late then shot.fitAllowed=false;shot.fitReason='NO_LATE_ALTERENGINE_PROVEN';return false end
    shot.fitAlternativeVariant=late.variant or late.mode;shot.fitAlternativeTime=late.time
    shot.fitAlternativeDB=late.defenderETA;shot.fitReason='TIMING_RESCUE'
    return true
end
local function better(a,b)
    if not b then return true end
    -- A selectable but unreleasable endpoint cannot monopolize the decision.
    local ar,br=throwable(a),throwable(b)
    if ar~=br then return ar end
    if ar and controller.passPlan.mode=='SHORT' and a.deepTarget~=b.deepTarget then return not a.deepTarget end
    if ar and controller.safety.enabled then
        local aj=(a.nativeCoverageJump or a.jumpBullet) and a.safetyRead and a.safetyRead.State=='DROPPING_SLANT_CONTEST'
        local bj=(b.nativeCoverageJump or b.jumpBullet) and b.safetyRead and b.safetyRead.State=='DROPPING_SLANT_CONTEST'
        if aj~=bj then return aj==true end
    end
    if ar and controller.safety.enabled and not a.magTrial and not b.magTrial and a.time~=b.time then return a.time<b.time end
    if ar and controller.passPlan.openComfort then
        local ac,bc=a.mode=='Bullet' and not a.jumpBullet,b.mode=='Bullet' and not b.jumpBullet
        if ac~=bc then return ac end
    end
    if ar and a.magTrial~=b.magTrial then return not a.magTrial end
    if ar and a.jumpPreferred~=b.jumpPreferred then return a.jumpPreferred==true end
    if ar and a.mode=='Bullet' and b.mode=='Bullet' and a.jumpBullet~=b.jumpBullet then return not a.jumpBullet end
    if ar and a.softBullet~=b.softBullet then return a.softBullet==true end
    if ar and a.softBullet and b.softBullet and a.power~=b.power then return a.power<b.power end
    if a.clearBurn~=b.clearBurn then return a.clearBurn==true end
    if a.score~=b.score then return a.score>b.score end
    return downfield(a.arrival)>downfield(b.arrival)
end
local function receiverBetter(a,b)
    if not b then return true end
    local ar,br=throwable(a.shot),throwable(b.shot)
    if ar~=br then return ar end
    if ar and controller.passPlan.mode=='SHORT' and a.shot.deepTarget~=b.shot.deepTarget then return not a.shot.deepTarget end
    if ar and controller.passPlan.openComfort then
        local ac,bc=a.shot.mode=='Bullet' and not a.shot.jumpBullet,b.shot.mode=='Bullet' and not b.shot.jumpBullet
        if ac~=bc then return ac end
    end
    if ar and a.shot.magTrial~=b.shot.magTrial then return not a.shot.magTrial end
    if not ar and a.shot.clearBurn~=b.shot.clearBurn then return a.shot.clearBurn==true end
    if ar and a.shot.passYards~=b.shot.passYards then return a.shot.passYards<b.shot.passYards end
    return better(a.shot,b.shot)
end
local function classify(shot,s,defenders)
    local speed=flat(s.v).Magnitude
    if speed<=0 then shot.window='OPEN'; return end
    local route=flat(s.v).Unit
    local nearest,nearDist
    for _,d in ipairs(defenders) do
        local db=predict(d,shot.time)
        local dist=flat(db-shot.arrival).Magnitude
        if not nearDist or dist<nearDist then nearest,nearDist=db,dist end
    end
    if not nearest then shot.window='OPEN'
    elseif not lines.forward then shot.window='COVERAGE_WINDOW'
    elseif flat(shot.arrival-nearest):Dot(route)>0 and route:Dot(lines.forward)>0 then shot.window='BURN_WINDOW'
    elseif flat(nearest-shot.arrival):Dot(lines.forward)>0 then shot.window='UNDERNEATH_WINDOW'
    else shot.window='LATERAL_WINDOW' end
end
function controller.angle.Request(player,mode,lead)
    local a=controller.angle;local scene=a.scene
    if stopped then return nil,'STOPPED' end
    if not a.enabled then return nil,'OFF' end
    if not scene or os.clock()-scene.at>.3 or scene.epoch~=possession.epoch or scene.generation~=lines.generation or scene.team~=me.Team then return nil,'ANGLE_SCENE_UNVERIFIED' end
    local _,_,head=body(me);local _,root,targetHead=body(player)
    if not head or not root or not targetHead or not vector(root.AssemblyLinearVelocity) then return nil,'ANGLE_POSE_UNVERIFIED' end
    local speed=profile and profile.q.Power;local ping=me:GetNetworkPing()
    if not finite(speed) or speed<=0 or speed>95 or not finite(ping) or ping<0 then return nil,'ANGLE_POWER_OR_PING_UNVERIFIED' end
    local cache=a.cache[player];local saved=cache and cache[mode]
    if saved and saved.frame==motionFrame and saved.epoch==scene.epoch and saved.generation==scene.generation
        and saved.x==lead.X and saved.y==lead.Y and saved.speed==speed and saved.ping==ping
        and saved.head==head.Position and saved.target==root.Position and saved.velocity==root.AssemblyLinearVelocity then return saved.control end
    local origin=head.Position;local known=a.origins[player]
    if known and known.epoch==scene.epoch and known.profile==profile and os.clock()-known.at<=CFG.CacheAge then origin=known.origin+(head.Position-known.head) end
    local velocity=flat(root.AssemblyLinearVelocity);local direction=velocity.Magnitude>0 and velocity.Unit or V()
    local time=math.max(.05,flat(targetHead.Position-origin).Magnitude/speed);local angle,blockers,needed=0,0,0
    -- Four bounded fixed-point estimates, never extra native solves. The native
    -- result and full pursuit/lane check remain the only release trajectory.
    for _=1,4 do
        local target=targetHead.Position+velocity*(time+ping)+direction*lead.X+V(0,lead.Y,0)
        local oob=profile.q.AntiOOB
        if type(oob)=='table' and oob.Enabled and finite(oob.XTolerance) and finite(oob.ZTolerance) then
            target=V(clamp(target.X,-75+oob.XTolerance,75+oob.XTolerance),target.Y,clamp(target.Z,-175+oob.ZTolerance,175+oob.ZTolerance))
        end
        local delta=flat(target-origin);local range=delta.Magnitude;local height=target.Y-origin.Y
        if range<.01 then return nil,'ANGLE_RANGE_UNVERIFIED' end
        local disc=speed^4-CFG.Gravity*(CFG.Gravity*range*range+2*height*speed*speed)
        if disc<0 then return nil,'ANGLE_ESTIMATE_UNREACHABLE' end
        local low=math.atan((speed*speed-math.sqrt(disc))/(CFG.Gravity*range))
        local flight=math.max(range/(speed*math.cos(low)),touch.enabled and touch.comfort or .05)
        local route=delta/range;local probeFlight=flight;blockers=0
        for _,d in ipairs(scene.defenders) do
            local p,v=d.p,d.v
            if d.root and d.root.Parent and vector(d.root.Position) and vector(d.root.AssemblyLinearVelocity) then p,v=d.root.Position,d.root.AssemblyLinearVelocity end
            local f=flat(p-origin):Dot(route)/range
            if f>0 and f<1 then
                local predicted=p+flat(v)*(probeFlight*f)
                f=flat(predicted-origin):Dot(route)/range
                if f>0 and f<1 and flat(predicted-origin-delta*f).Magnitude<=4.5+(d.turn or 0)*3 then
                    -- Same inherited, uncalibrated jump reach as the defender
                    -- lane model. Added clearance is an application risk policy.
                    local reach=12.2
                    if d.hum and finite(d.hum.JumpPower) then reach=clamp(d.hum.JumpPower^2/(2*workspace.Gravity)+5,12.2,24) end
                    local base=origin.Y+height*f
                    local clearance=p.Y+reach+CFG.ThrowLane-base
                    if clearance>0 then
                        flight=math.max(flight,math.sqrt(2*clearance/(CFG.Gravity*f*(1-f))))
                        blockers=blockers+1
                    end
                end
            end
        end
        time=flight;needed=math.sqrt((range/time)^2+(height/time+CFG.Gravity*time/2)^2)
        angle=math.deg(math.atan((height+CFG.Gravity*time*time/2)/range))
        if not finite(angle) or angle<=0 or angle>=89 or needed>speed+1 then return nil,'ANGLE_ESTIMATE_UNREACHABLE' end
    end
    local control={requested=angle,flight=time,powerCap=speed,blockers=blockers,reason=blockers>0 and 'LOFT_OVER_PROJECTED_LANE_BLOCKER' or 'LOW_CLEAR_LANE'}
    a.requests=a.requests+1;a.status=control.reason
    cache=cache or {};a.cache[player]=cache
    cache[mode]={frame=motionFrame,epoch=scene.epoch,generation=scene.generation,x=lead.X,y=lead.Y,speed=speed,ping=ping,
        head=head.Position,target=root.Position,velocity=root.AssemblyLinearVelocity,control=control}
    return control
end
local function solve(player,mode)
    if mode=='Jump' and (controller.passPlan.openComfort or controller.safety.enabled) then return nil,'ENGINE_JUMP_DISABLED_FOR_OPEN_COMFORT' end
    local nativeJump=mode=='CoverageJump'
    local fastJump=nativeJump and controller.safety.enabled
    if nativeJump and not controller.nativeJump.enabled then return nil,'ENGINE_JUMP_OFF' end
    local screen=controller.league.ScreenEligible and controller.league.ScreenEligible(player,samples[player],os.clock()) or false
    if screen and mode~='SoftBullet' and mode~='QuickBullet' and mode~='Bullet' then return nil,'SCREEN_BULLET_ONLY' end
    local soft=mode=='SoftBullet' or mode=='QuickBullet'
    local jump=mode=='JumpBullet'
    local mag=mode=='MagDime'
    if mag and not controller.mag.Allowed(player) then return controller.mag.Reject('MAG_TRUST_OR_TRIAL_UNAVAILABLE') end
    if jump and not controller.jumpBullet.enabled then return nil,'JUMP_BULLET_OFF' end
    if soft and touch.profile~=profile then touch.profile=profile;touch.method='POWER';touch.methodReason='NOT_PROBED';touch.methodReceipt=nil end
    local requestedPower=soft and closePower(player,mode=='QuickBullet') or nil
    if fastJump then requestedPower=profile and profile.q.Power end
    if soft and not requestedPower then return nil,'CLOSE_BULLET_NOT_NEEDED' end
    local appliedLead
    if jump then
        if not profile or not leadTable(profile.leads) or profile.leads.Fit.Y<=0 then return nil,'JUMP_BULLET_FIT_HEIGHT_UNAVAILABLE' end
        appliedLead=Vector2.new(profile.leads.Bullet.X,profile.leads.Fit.Y);requestedPower=95
    end
    if mag then
        if not profile or not leadTable(profile.leads) then return controller.mag.Reject('MAG_LEAD_UNAVAILABLE') end
        appliedLead=Vector2.new(profile.leads.Dime.X,profile.leads.Dime.Y+controller.mag.extraY)
    end
    local nativeMode=(jump or nativeJump) and 'Jump' or (soft or mag) and 'Dime' or mode
    -- The source's selected manual value is power in Power mode and degrees
    -- in Angle mode. Do not keep passing the old Angle after selecting Power.
    local nativeInput=(soft or jump or fastJump) and requestedPower or profile and (profile.q.ManualType=='Power' and profile.q.Power or profile.q.Angle)
    local angleControl
    if controller.angle.enabled and not soft and not jump and not fastJump and (nativeMode=='Dime' or nativeMode=='Jump') then
        local reason;angleControl,reason=controller.angle.Request(player,mode,appliedLead or profile.leads[nativeMode])
        if not angleControl then controller.angle.status=reason;return nil,reason end
        nativeInput=angleControl.requested
    end
    if soft and touch.method=='ANGLE' then
        nativeInput=touch.angle(player,requestedPower)
        if not nativeInput then touch.record(player,mode,requestedPower,nil,'ANGLE_ESTIMATE_UNREACHABLE');return nil,'CLOSE_BULLET_ANGLE_ESTIMATE_UNREACHABLE' end
    end
    if frameCalls>=8 then return nil,'ENGINE_FRAME_BUDGET' end
    if not lock(player) then return nil,'ENGINE_LOCK_BUSY' end
    if not teammate(player) or profile.selector()~=player.Character then return nil,'ENGINE_TARGET_MISMATCH' end
    local q=profile.q
    local qbModel,_,qbHead=body(me)
    local _,targetRoot=body(player)
    if not qbHead or not targetRoot then return nil,'POSE_UNAVAILABLE' end
    local launchHead,targetPosition,targetVelocity=qbHead.Position,targetRoot.Position,targetRoot.AssemblyLinearVelocity
    -- fn37's tuple is not the displayed HUD angle. In particular tuple #8 is an
    -- initial angle; #6 is the final velocity after native lead/solver iterations.
    local inputs=lastNativeInputs
    if getmetatable(q.AutoThrowType)~=nil or modeTransaction or q.AutoThrowType.Enabled~=true then return nil,'ENGINE_MODE_SCOPE_BUSY' end
    -- fn34 independently reads SelectedType when automatic mode is disabled.
    -- Never leave Auto Throw Type OFF between solves or during pregame/setup.
    modeTransaction={q=q,auto=q.AutoThrowType,enabled=rawget(q.AutoThrowType,'Enabled'),
        selected=rawget(q,'SelectedType'),mode=nativeMode,fields={}}
    if fastJump then
        for _,field in ipairs({{q,'ManualType','Power'},{q,'Power',requestedPower},{q,'PreferHighArc',false}}) do
            modeTransaction.fields[#modeTransaction.fields+1]={object=field[1],key=field[2],before=rawget(field[1],field[2]),written=field[3]}
            rawset(field[1],field[2],field[3])
        end
    end
    if soft or jump then
        -- Bullet/Fit force 95 in the inspected source. Use the native generic
        -- low-arc Power path with the player's current Bullet lead instead.
        -- Every temporary setting is owned/restored within this synchronous solve.
        -- Jump's native branch always applies its vertical lead, including
        -- lateral routes. Reuse configured Fit height, not a new catch offset.
        for _,field in ipairs({{q,'ManualType',soft and touch.method=='ANGLE' and 'Angle' or 'Power'},{q,'Power',requestedPower},{q,'PreferHighArc',false},{profile.leads,nativeMode,appliedLead or profile.leads.Bullet}}) do
            local object,key,written=field[1],field[2],field[3]
            modeTransaction.fields[#modeTransaction.fields+1]={object=object,key=key,before=rawget(object,key),written=written}
            rawset(object,key,written)
        end
        if soft and touch.method=='ANGLE' then
            modeTransaction.fields[#modeTransaction.fields+1]={object=q,key='Angle',before=rawget(q,'Angle'),written=nativeInput}
            rawset(q,'Angle',nativeInput)
        end
    end
    if mag then
        modeTransaction.fields[#modeTransaction.fields+1]={object=profile.leads,key='Dime',before=rawget(profile.leads,'Dime'),written=appliedLead}
        rawset(profile.leads,'Dime',appliedLead)
    end
    if angleControl then
        for _,field in ipairs({{q,'ManualType','Angle'},{q,'Angle',nativeInput}}) do
            modeTransaction.fields[#modeTransaction.fields+1]={object=field[1],key=field[2],before=rawget(field[1],field[2]),written=field[3]}
            rawset(field[1],field[2],field[3])
        end
    end
    rawset(q.AutoThrowType,'Enabled',false); rawset(q,'SelectedType',nativeMode)
    nativeCalls=nativeCalls+1; frameCalls=frameCalls+1; maxFrameCalls=math.max(maxFrameCalls,frameCalls); modeChecks[mode]=(modeChecks[mode] or 0)+1
    local worker=coroutine.create(profile.solve); modeTransaction.worker=worker
    local ok,dir,origin,endpoint,power,time,velocity,aimpoint,initialAngle,returnedMode=coroutine.resume(worker,nativeInput,nativeMode)
    local yielded=coroutine.status(worker)=='suspended'
    local modeOwned=restoreModeTransaction()
    if yielded and not stopped then
        fatalError='Native calculator yielded; automatic settings restored and calculation cancelled'
        controller.Stop('ENGINE_SOLVER_YIELDED'); return nil,'ENGINE_SOLVER_YIELDED'
    end
    if stopped then return nil,'STOPPED' end
    if ok and dir==nil then return nil,profile.LastError end
    if not ok then
        fatalError=clean(dir); log('SOLVER_ERROR',dir)
        controller.Stop('ENGINE_SOLVER_ERROR'); return nil,'ENGINE_SOLVER_ERROR'
    end
    if not modeOwned or q.AutoThrowType.Enabled~=true or returnedMode~=nil and returnedMode~=nativeMode then
        fatalError='Native mode changed during protected solve'
        controller.Stop('ENGINE_MODE_SCOPE_CONFLICT'); return nil,'ENGINE_MODE_SCOPE_CONFLICT'
    end
    if not ownsLock() or not teammate(player) or profile.selector()~=player.Character then return nil,'ENGINE_TARGET_MISMATCH' end
    if not refreshNativeInputs() or lastNativeInputs~=inputs then return nil,'ENGINE_SETTINGS_CHANGED_DURING_SOLVE' end
    origin,velocity=nativeVector(origin),nativeVector(velocity)
    if not vector(origin) or not vector(velocity) or not finite(time) or time<.05
        or not finite(power) or power<=0 or power>100 or velocity.Magnitude<1 or not modes[returnedMode] then return nil,'ENGINE_SOLVER_INVALID' end
    local arrival=origin+velocity*time-V(0,.5*CFG.Gravity*time*time,0)
    local ground=lines.ground
    if ground and arrival.Y<ground.Position.Y+ground.Size.Y*.5-.01 then return nil,'ENGINE_ARRIVAL_BELOW_FIELD' end
    aimpoint=nativeVector(aimpoint)
    if not vector(aimpoint) then return nil,'ENGINE_AIMPOINT_INVALID' end
    -- #7 precedes native vertical lead and AntiOOB. Only compare X/Z and
    -- reproduce the observed native clamp; this is arithmetic consistency,
    -- not an invented catch-height or catch-radius calibration.
    local target=aimpoint
    local oob=q.AntiOOB
    if type(oob)=='table' and oob.Enabled then
        if not finite(oob.XTolerance) or not finite(oob.ZTolerance) then return nil,'ENGINE_ANTIOOB_CONFIG_UNVERIFIED' end
        target=V(clamp(target.X,-75+oob.XTolerance,75+oob.XTolerance),target.Y,
            clamp(target.Z,-175+oob.ZTolerance,175+oob.ZTolerance))
    end
    local endpointError=flat(arrival-target).Magnitude
    -- The V24 live report contains native residuals of about .032-.034 studs.
    -- This narrowly bounded arithmetic allowance is not a catch radius. Use
    -- the actual ballistic arrival for every later reach/coverage check.
    local endpointTolerance=math.max(.05,flat(target-origin).Magnitude*.0001)
    if endpointError>endpointTolerance then
        arrivalRejects[mode]={target=player.Name,origin=origin,velocity=velocity,time=time,arrival=arrival,aim=target,
            error=endpointError,tolerance=endpointTolerance,epoch=possession.epoch}
        return nil,'ENGINE_ARRIVAL_AIMPOINT_MISMATCH',{Error=endpointError,Tolerance=endpointTolerance,Time=time,Power=power,
            Arrival={arrival.X,arrival.Y,arrival.Z},Aim={target.X,target.Y,target.Z}}
    end
    if endpointError>.01 then arrivalResiduals[mode]={error=endpointError,tolerance=endpointTolerance,epoch=possession.epoch} end
    local actualAngle=math.deg(math.atan(velocity.Y/math.max(.0001,flat(velocity).Magnitude)))
    if angleControl then
        -- Recorded live Dimes used input 45 but returned ~40-41 degrees.
        -- Native AutoCorrect/placement may change pitch; validate its returned
        -- path, not an invented equality between input and release elevation.
        if power>angleControl.powerCap+1 then
            controller.angle.status='ENGINE_ADAPTIVE_POWER_CAP_EXCEEDED';return nil,'ENGINE_ADAPTIVE_POWER_CAP_EXCEEDED'
        end
        controller.angle.origins[player]={origin=origin,head=launchHead,at=os.clock(),epoch=possession.epoch,profile=profile}
    end
    if mag then
        if not controller.mag.Allowed(player) then return controller.mag.Reject('MAG_TRUST_REVOKED') end
        if math.abs(arrival.Y-aimpoint.Y-appliedLead.Y)>endpointTolerance then return controller.mag.Reject('MAG_VERTICAL_LEAD_NOT_HONORED') end
        controller.mag.status='ENGINE_OUTPUT_VERIFIED_CATCH_UNCALIBRATED'
    end
    if soft or jump then
        local prefix=jump and 'JUMP_BULLET_' or 'CLOSE_BULLET_'
        local function reject(reason,switchMethod)
            if soft then
                touch.record(player,mode,requestedPower,power,reason)
                if switchMethod then touch.methodReceipt=touch.traces[#touch.traces];touch.method='ANGLE';touch.methodReason=reason end
            end
            return nil,prefix..reason
        end
        if (not soft or touch.method=='POWER') and math.abs(power-requestedPower)>1 then return reject('POWER_NOT_HONORED',soft) end
        if soft and power>=94.5 then return reject('LOW_POWER_UNAVAILABLE',touch.method=='POWER') end
        if soft and math.abs(velocity.Magnitude-power)>1 then return reject('SPEED_POWER_MISMATCH',touch.method=='POWER') end
        if jump and math.abs(velocity.Magnitude-requestedPower)>1 then return nil,'JUMP_BULLET_SPEED_NOT_HONORED' end
        local expectedY=aimpoint.Y+(appliedLead or profile.leads.Bullet).Y
        if math.abs(arrival.Y-expectedY)>endpointTolerance then return reject('LEAD_NOT_HONORED') end
        local distance=flat(arrival-origin).Magnitude
        local rise=math.atan2 and math.atan2(arrival.Y-origin.Y,distance) or math.atan((arrival.Y-origin.Y)/math.max(.001,distance))
        if math.atan(velocity.Y/math.max(.001,flat(velocity).Magnitude))>(math.pi/2+rise)/2+.0001 then return reject('HIGH_ARC_REJECTED',soft and touch.method=='POWER') end
        if soft then
            touch.origins[player]={origin=origin,head=launchHead,at=os.clock(),epoch=possession.epoch,profile=profile}
            touch.record(player,mode,requestedPower,power,'ENGINE_OUTPUT_ACCEPTED t='..string.format('%.3f',time))
            if touch.method=='POWER' then touch.methodReason='DIRECT_POWER_CONFIRMED' end
        end
    end
    appliedLead=appliedLead or profile.leads[soft and 'Bullet' or nativeMode]
    if fastJump and (not finite(requestedPower) or math.abs(power-requestedPower)>1 or math.abs(velocity.Magnitude-power)>1
        or math.abs(arrival.Y-aimpoint.Y-appliedLead.Y)>endpointTolerance) then return nil,'ENGINE_JUMP_POWER_OR_LEAD_UNVERIFIED' end
    if fastJump then
        local rise=math.atan((arrival.Y-origin.Y)/math.max(.001,flat(arrival-origin).Magnitude))
        if math.atan(velocity.Y/math.max(.001,flat(velocity).Magnitude))>(math.pi/2+rise)/2+.0001 then return nil,'ENGINE_JUMP_HIGH_ARC_REJECTED' end
    end
    return {origin=origin,velocity=velocity,power=power,time=time,mode=mag and 'Dime' or (soft or jump) and 'Bullet' or nativeJump and 'Jump' or mode,arrival=arrival,
        variant=mode,softBullet=soft,jumpBullet=jump,nativeCoverageJump=nativeJump,screen=screen,nativeMode=nativeMode,appliedLead=appliedLead,
        magTrial=mag,magPlayer=mag and player or nil,magTrustSource=mag and controller.mag.Source(player,false) or nil,
        magExtraY=mag and controller.mag.extraY or nil,magBaseLead=mag and profile.leads.Dime or nil,
        angleControl=angleControl,actualAngle=actualAngle,nativeAngleAdjustment=angleControl and actualAngle-angleControl.requested or nil,
        powerMethod=fastJump and 'ENGINE_JUMP_POWER_LOW' or soft and touch.method or 'NATIVE',requestedPower=requestedPower,
        effectiveYLead=arrival.Y-aimpoint.Y,verticalLeadControlActive=math.abs((arrival.Y-aimpoint.Y)-appliedLead.Y)<=endpointTolerance,
        nativeInput=nativeInput,nativeInputKind=fastJump and 'POWER' or angleControl and 'ANGLE_DEGREES' or ((soft or jump) and (not soft or touch.method=='POWER') or not soft and not jump and q.ManualType=='Power') and 'POWER' or 'ANGLE_DEGREES',
        launchHead=launchHead,qbModel=qbModel,targetPosition=targetPosition,targetVelocity=targetVelocity,
        passYards=flat(arrival-origin).Magnitude/3,at=os.clock()}
end
-- Read-only preview API for the owned engine; never sends or activates a tool.
function controller.PreviewReceiver(player,variant)
    if stopped or inTick or sequence or choice then return nil,'PLANNER_BUSY_OR_STOPPED' end
    if variant~='Bullet' and variant~='Fit' and variant~='Dime' and variant~='CoverageJump' and variant~='SoftBullet' and variant~='QuickBullet' then return nil,'UNKNOWN_VARIANT' end
    if not profile or not profile.StateCurrent() then local why;profile,why=discover();if not profile then return nil,why end end
    if not refreshNativeInputs() then return nil,'ENGINE_SETTINGS_INVALID' end
    frameCalls=0
    local shot,why,evidence=solve(player,variant)
    restoreLock()
    return shot,why,evidence
end
local plannerModes=controller.passPlan.openComfort and {'SoftBullet','QuickBullet','Bullet','Fit','Dime'}
    or controller.passPlan.preferJump and {'Jump','SoftBullet','QuickBullet','Bullet','Fit','Dime'} or {'SoftBullet','QuickBullet','Bullet','Fit','Dime','Jump'}
controller.jumpBullet.baseModes=#plannerModes
controller.jumpBullet.plannerModes=plannerModes
function controller.mag.RefreshModes()
    for i=#plannerModes,controller.jumpBullet.baseModes+1,-1 do plannerModes[i]=nil end
    if controller.nativeJump.supported then
        if controller.nativeJump.enabled and (controller.passPlan.openComfort or controller.safety.enabled) then plannerModes[#plannerModes+1]='CoverageJump' end
    elseif controller.jumpBullet.enabled then plannerModes[#plannerModes+1]='JumpBullet' end
    if controller.mag.enabled then plannerModes[#plannerModes+1]='MagDime' end
end
controller.mag.RefreshModes()
function controller.fit.alternatives(player,s,defenders,now,fresh,fresh2,includeFit)
    local result={};local cache=shotCache[player]
    if not cache or cache.model~=s.model or cache.epoch~=possession.epoch or cache.generation~=lines.generation then return result end
    for _,variant in ipairs(plannerModes) do
        local other=fresh and fresh.variant==variant and fresh or fresh2 and fresh2.variant==variant and fresh2 or cache.shots[variant]
        if other and (includeFit or other.mode~='Fit') and now-other.at<=CFG.CacheAge
            and receiverReady(player,s,now,other.arrival) and receivePossible(other,s) then
            risk(other,s,defenders);coverage(other,s,defenders);result[#result+1]=other
        end
    end
    if includeFit then for _,other in ipairs(result) do if other.mode=='Fit' then controller.fit.assess(other,result) end end end
    return result
end
local function evaluate(receivers,indices,defenders,now)
    controller.angle.scene={at=now,epoch=possession.epoch,generation=lines.generation,team=me.Team,defenders=defenders}
    local groups={}
    for _,index in ipairs(indices) do
        local r=receivers[index]
        local cache=shotCache[r.player]
        if not cache or cache.model~=r.sample.model or cache.epoch~=possession.epoch or cache.generation~=lines.generation then
            cache={model=r.sample.model,epoch=possession.epoch,generation=lines.generation,shots={},rotation=0}
            shotCache[r.player]=cache
        end
        groups[#groups+1]={r=r,cache=cache,tried={}}
    end
    local calls,started,limited=0,os.clock(),false
    local callLimit=(controller.coverageWindows.enabled or controller.league.mode=='LEAGUE') and math.min(5,CFG.PlanCalls) or CFG.PlanCalls
    -- Interleave receivers before trying a second/third mode. A slow native
    -- solve cannot consume every frame's allowance on the same receiver.
    for pass=1,3 do
        for offset=1,#groups do
            local index=(offset+planRound-1)%#groups+1
            local g=groups[index]
            if calls>=callLimit or os.clock()-started>=CFG.PlanSeconds then limited=true; break end
            -- Advance only after an actual solve. Even if a single native
            -- call consumes the whole time allowance, every mode gets a turn.
            local mode
            for _=1,#plannerModes do
                g.cache.rotation=g.cache.rotation%#plannerModes+1
                local nextMode=plannerModes[g.cache.rotation]
                if not g.tried[nextMode] then mode=nextMode; break end
            end
            g.tried[mode]=true
            local shot,why=solve(g.r.player,mode); calls=calls+1
            g.cache.plannedAt=now
            if stopped then return end
            if shot then g.cache.shots[mode]=shot
            else
                g.cache.shots[mode]=nil
                receiverRejects[g.r.player.Name..'/'..mode]=why
                if why=='ENGINE_SETTINGS_CHANGED_DURING_SOLVE' then return end
            end
        end
        if calls>=callLimit or os.clock()-started>=CFG.PlanSeconds then
            if pass<3 then limited=true end
            break
        end
    end
    if limited then planDeferred=planDeferred+1 end
    maxPlanCalls=math.max(maxPlanCalls,calls)
    -- Native work stays limited to the scheduled pair. Regrade other current
    -- receivers' still-fresh tuples too: rotating out of the solve pair must
    -- not hide a window that just opened. Cache age/identity checks bound the
    -- live tuples; every winning candidate is solved again before release.
    local scheduled={}
    for _,g in ipairs(groups) do scheduled[g.r.player]=true end
    for _,r in ipairs(receivers) do
        local cache=shotCache[r.player]
        if not scheduled[r.player] and cache and cache.model==r.sample.model
            and cache.epoch==possession.epoch and cache.generation==lines.generation then
            local fresh=false
            for _,mode in ipairs(plannerModes) do
                local shot=cache.shots[mode]
                if shot and now-shot.at<=CFG.CacheAge then fresh=true;break end
            end
            if fresh then groups[#groups+1]={r=r,cache=cache} end
        end
    end
    local best,incumbent
    candidateEvidence={}
    for _,g in ipairs(groups) do
        local r,bestShot=g.r,nil
        local chest=g.cache.shots.Bullet
        r.sample.chestReference=chest and now-chest.at<=CFG.CacheAge and chest or nil
        local valid={}
        for _,mode in ipairs(plannerModes) do
            local shot=g.cache.shots[mode]
            if shot and now-shot.at<=CFG.CacheAge then
                shot.releaseBlocked=false
                local eligible,rejection=receiverReady(r.player,r.sample,now,shot.arrival)
                if eligible then eligible,rejection=receivePossible(shot,r.sample) end
                if eligible then
                    risk(shot,r.sample,defenders); coverage(shot,r.sample,defenders)
                    valid[#valid+1]=shot
                else receiverRejects[r.player.Name..'/'..mode]=rejection end
            end
        end
        for _,shot in ipairs(valid) do if shot.jumpBullet or shot.nativeCoverageJump then shot.jumpBulletAllowed=false end end
        for _,shot in ipairs(valid) do if shot.mode=='Fit' then controller.fit.assess(shot,valid) end end
        for _,shot in ipairs(valid) do if shot.jumpBullet or shot.nativeCoverageJump then controller.jumpBullet.assess(shot,valid) end end
        for _,shot in ipairs(valid) do
            local mode=shot.variant or shot.mode
            candidateEvidence[#candidateEvidence+1]=string.format('%s %s t=%.3f p=%.2f margin=%.2f lane=%.2f release=%s clearBurn=%s safetyOverTop=%s',r.player.Name,mode,shot.time,shot.power,shot.margin,shot.lane,tostring(throwable(shot)),tostring(shot.clearBurn),tostring(shot.safetyOverTop))..string.format(' directLane=%s race=%s wrETA=%s lateral=%s',tostring(shot.directLane),tostring(shot.raceAdvantage),tostring(shot.receiverETA),tostring(shot.routeLateral))
                ..' safetyRead='..tostring(shot.safetyRead and shot.safetyRead.State)..' fitReason='..tostring(shot.fitReason)..' fitSecond='..tostring(shot.fitSecondVariant)..' jumpReason='..tostring(shot.jumpBulletReason)..' dbETA='..tostring(shot.defenderETA)..' powerAllowed='..tostring(shot.powerAllowed)..' powerMethod='..tostring(shot.powerMethod)..' powerReason='..tostring(shot.powerReason)..' minFlight='..tostring(shot.minimumFlight)..' plan='..tostring(shot.planReason)..' depthYards='..tostring(shot.catchDepthYards)..' comeback='..tostring(shot.deepComeback)..' wide='..tostring(shot.wideOpen)
            if better(shot,bestShot) then bestShot=shot end
        end
        if bestShot then
            r.shot=bestShot; g.cache.preferred=bestShot.mode
            local old=opportunities[r.player]
            if throwable(bestShot) then
                local continuous=old and old.model==r.sample.model and old.epoch==possession.epoch
                    and old.generation==lines.generation and now-old.checked<=CFG.SafeGap
                r.openSince=continuous and old.since or now
                opportunities[r.player]={since=r.openSince,checked=now,model=r.sample.model,
                    epoch=possession.epoch,generation=lines.generation}
            else opportunities[r.player]=nil end
            if choice and r.player==choice.player and r.sample.model==choice.model then incumbent=r end
            if not best or receiverBetter(r,best) then best=r end
        else opportunities[r.player]=nil end
    end
    if best and incumbent and best.player~=incumbent.player then
        local bReady,iReady=throwable(best.shot),throwable(incumbent.shot)
        local shortUpgrade=controller.passPlan.mode=='SHORT' and bReady and not best.shot.deepTarget and incumbent.shot.deepTarget
        local ordinaryUpgrade=bReady and incumbent.shot.magTrial and not best.shot.magTrial
        local comfortUpgrade=bReady and controller.passPlan.openComfort and best.shot.mode=='Bullet' and not best.shot.jumpBullet
            and (incumbent.shot.mode~='Bullet' or incumbent.shot.jumpBullet)
        if iReady and not shortUpgrade and not ordinaryUpgrade and not comfortUpgrade and not (best.shot.clearBurn and not incumbent.shot.clearBurn)
            and (not bReady or incumbent.shot.passYards-best.shot.passYards<CFG.ReceiverSwitchYards) then
            best=incumbent
        elseif not bReady and not iReady
            and best.shot.margin-incumbent.shot.margin<CFG.ThrowMargin
            and best.shot.lane-incumbent.shot.lane<CFG.ThrowLane then best=incumbent end
    end
    return best
end
-- Advisory only: forecasts run after release work, reuse the native tuple,
-- and never authorize/delay a throw or move the player's character.
clearGuide=function()
    assistance.guide=nil; assistance.guidePending=nil
    if assistance.guideUI then assistance.guideUI.Visible=false end
end
cancelJump=function(reason)
    local plan=assistance.jumpPlan
    if plan and plan.owned and plan.hum.Jump==true then
        local restored=pcall(function() plan.hum.Jump=plan.before end)
        if not restored then assistance.jumpStatus='JUMP_RESTORE_FAILED';return false end
    end
    assistance.jumpPlan=nil
    if plan then assistance.jumpStatus=reason or 'CANCELLED' end
    return true
end
local function ascentTime(hum)
    local gravity=workspace.Gravity
    if not finite(gravity) or gravity<=0 then return end
    if hum.UseJumpPower==true and finite(hum.JumpPower) and hum.JumpPower>0 then return hum.JumpPower/gravity end
    if hum.UseJumpPower==false and finite(hum.JumpHeight) and hum.JumpHeight>0 then return math.sqrt(2*hum.JumpHeight/gravity) end
end
forecastGuide=function(data,now)
    clearGuide()
    if ff3Options.MovementGuide==false and ff3Options.PredictiveJump==false or not data or stopped or not auto or pending or usedTools[data.ball.tool]==possession.epoch
        or receiverMenu and receiverMenu.Visible then return end
    local r,ball=data.r,data.ball
    local shot,s=r.shot,r.sample
    if not shot or not shot.time or throwable(shot) or not receiverReady(r.player,s,now) then return end
    local velocity=flat(s.v)
    if velocity.Magnitude<CFG.MinMoveSpeed or not finite(ball.hum.WalkSpeed) or ball.hum.WalkSpeed<=0 then return end
    if shot.jumpBullet or shot.nativeCoverageJump or shot.magTrial or shot.mode=='Fit' then return end -- no unproven counterfactual for an elevated trial/timing rescue
    local right=V(-lines.forward.Z,0,lines.forward.X)
    local directions={velocity.Unit,right,-right,-lines.forward}
    local started=os.clock()
    local checks,best=0,nil
    -- Planning horizons are advisory policy, not game catch-window calibration.
    for _,lead in ipairs({.25,.5,.75}) do
      for _,direction in ipairs(lead==.5 and directions or {directions[1]}) do
        if checks>=6 or os.clock()-started>.001 then break end
        checks=checks+1
        local run=direction*ball.hum.WalkSpeed
        local futureQB=ball.root.Position+run*lead
        local arrival=shot.arrival+velocity*lead
        if onField(futureQB) and onField(arrival) and (downfield(futureQB)<=controller.field.QBLimit(ball.root))
            and (controller.field.BeyondMinimum(arrival)) then
            local future={origin=shot.origin+run*lead,arrival=arrival,time=shot.time,mode=shot.mode,variant=shot.variant,softBullet=shot.softBullet,networkPing=shot.networkPing,
                velocity=shot.velocity+(velocity-run)*(lead/shot.time)}
            -- This is an estimated continuation, not an extra native solve.
            -- Reject estimates exceeding the source's maximum release power.
            if future.velocity.Magnitude<=100 then
                local defenders={}
                local room,oldRoom=math.huge,math.huge
                for i,d in ipairs(data.defenders) do
                    local p=predict(d,lead)
                    defenders[i]={p=p,v=d.v,turn=d.turn,observedSpeed=d.observedSpeed,hum=d.hum,name=d.name}
                    room=math.min(room,flat(futureQB-p).Magnitude-runSpeed(d)*lead-(4.5+d.turn*3))
                    oldRoom=math.min(oldRoom,flat(ball.root.Position-p).Magnitude-runSpeed(d)*lead-(4.5+d.turn*3))
                end
                local receiver={p=predict(s,lead),v=s.v,turn=s.turn,routeTurn=s.routeTurn,depthEpoch=s.depthEpoch,depthGeneration=s.depthGeneration,depthPeakYards=s.depthPeakYards}
                risk(future,receiver,defenders);coverage(future,receiver,defenders);assistance.guideChecks=assistance.guideChecks+1
                if throwable(future) and room>0 then
                    local roomGain=finite(room) and finite(oldRoom) and clamp(room-oldRoom,-6,6) or 0
                    local score=future.score+roomGain-lead*6
                    if not best or score>best.score then
                        best={player=r.player,model=s.model,qbModel=ball.model,epoch=possession.epoch,
                            generation=lines.generation,direction=direction,at=now,lead=lead,mode=shot.mode,score=score,roomGain=roomGain}
                    end
                end
            end
        end
      end
      if checks>=6 or os.clock()-started>.001 then break end
    end
    assistance.guide=best
    controller.groundGuide.status=best and 'PREDICTED_PASSING_ROOM' or 'NO_PREDICTED_SAFE_ROOM'
    assistance.maxGuideSeconds=math.max(assistance.maxGuideSeconds,os.clock()-started)
end
do
    local timing=controller.jumpTiming
    function timing.Reset()
        timing.track=nil;timing.last=nil
    end
    function timing.Observe(now)
        if timing.delay==0 or stopped or not auto or not possession.wasReady or usedTools[possession.tool]==possession.epoch then timing.Reset();return end
        local p=timing.track
        if not p or p.model~=me.Character or not p.root.Parent or p.hum.Parent~=p.model then
            local model,root,_,hum=body(me)
            if not model then timing.Reset();return end
            p={model=model,root=root,hum=hum,air=false,takeoffSeen=false};timing.track=p;timing.last=nil
        end
        if p.hum.Health<=0 then timing.Reset();return end
        local state=p.hum:GetState()
        local air=p.hum.FloorMaterial==Enum.Material.Air or state==Enum.HumanoidStateType.Jumping or state==Enum.HumanoidStateType.Freefall
        if air and not p.takeoffSeen and vector(p.root.AssemblyLinearVelocity) and p.root.AssemblyLinearVelocity.Y>0 then
            timing.last={at=now,model=p.model,hum=p.hum};p.takeoffSeen=true;timing.observations=timing.observations+1
            if assistance.jumpEpoch==possession.epoch and now>=assistance.jumpRequestedAt then assistance.jumpRequestObserved=true end
            timing.status='LOCAL_TAKEOFF_OBSERVED'
        elseif not air then timing.last=nil;p.takeoffSeen=false end
        p.air=air
    end
    function timing.Wait(seq,ball,now)
        if timing.delay==0 then return true end
        local jump=timing.last
        if jump and jump.model==ball.model and jump.hum==ball.hum then
            seq.jumpObservedAt=jump.at;seq.jumpTimingSource='OBSERVED_LOCAL_TAKEOFF'
            if now-jump.at<timing.delay then timing.status='WAIT_JUMP_RELEASE_OFFSET';setGate(timing.status);return false end
            timing.status='POST_JUMP_READY';return true
        end
        if seq.jumpObservedAt then
            timing.status='JUMP_ENDED_BEFORE_RELEASE';timing.cancelled=timing.cancelled+1
            cancelSequence(timing.status);cancelJump(timing.status);setGate(timing.status);return false
        end
        if not seq.jumpAwaitAt then
            if ball.hum.Jump==true then seq.jumpAwaitAt=now
            elseif seq.deep and assistance.jumpEpoch==possession.epoch and now-assistance.jumpRequestedAt<=.25 then seq.jumpAwaitAt=assistance.jumpRequestedAt end
        end
        if seq.jumpAwaitAt then
            if now-seq.jumpAwaitAt>=.25 then
                timing.status='JUMP_TAKEOFF_NOT_OBSERVED';timing.cancelled=timing.cancelled+1
                assistance.jumpFailedEpoch=possession.epoch
                cancelSequence(timing.status);cancelJump(timing.status);setGate(timing.status);return false
            end
            timing.status='WAIT_LOCAL_TAKEOFF';setGate(timing.status);return false
        end
        timing.status='NO_NEW_JUMP_IMMEDIATE';return true
    end
end
local function deepThrow(shot,hum)
    if shot.softBullet or shot.screen then return false end -- softened close pass or deliberate stationary screen
    local ascent=ascentTime(hum)
    -- A timing policy relative to this character's normal jump, not an
    -- invented official FF3 yardage/catch threshold. Missing jump parameters
    -- still classify elevated native modes for a normal jump. The short takeoff
    -- offset is handled separately; no yard cutoff or peak gate is introduced.
    return ascent and shot.time>ascent*2 or not ascent and shot.mode~='Bullet'
end
-- Request the ordinary jump only. The optional short offset starts at observed
-- local takeoff, never at the apex or animation windup.
requestJump=function(ball,now)
    if assistance.jumpFailedEpoch==possession.epoch then return end
    if assistance.jumpEpoch==possession.epoch and (not assistance.jumpRequestObserved or now-assistance.jumpRequestedAt<.25) then return end
    local hum=ball.hum
    if hum.Jump==true or hum.FloorMaterial==Enum.Material.Air then
        assistance.jumpStatus=controller.jumpTiming.delay>0 and 'USER_JUMP_OR_AIRBORNE; OFFSET_IF_RECENT_TAKEOFF' or 'USER_JUMP_OR_AIRBORNE; RELEASE_IMMEDIATE';return
    end
    if hum.Sit or hum.PlatformStand or not hum:GetStateEnabled(Enum.HumanoidStateType.Jumping) then
        assistance.jumpStatus='NORMAL_JUMP_UNAVAILABLE; RELEASE_IMMEDIATE';return
    end
    assistance.jumpEpoch=possession.epoch;assistance.jumpRequestedAt=now;assistance.jumpRequestObserved=false;assistance.jumpCount=assistance.jumpCount+1
    assistance.jumpPlan={hum=hum,model=ball.model,epoch=possession.epoch,before=hum.Jump,owned=true,requested=now}
    hum.Jump=true;assistance.jumpMethod='HUMANOID_JUMP'
    if type(hum.ChangeState)=='function' then
        hum:ChangeState(Enum.HumanoidStateType.Jumping)
        assistance.jumpMethod='HUMANOID_JUMP_AND_CHANGE_STATE'
    end
    assistance.jumpStatus=controller.jumpTiming.delay>0 and 'REQUESTED_WAIT_LOCAL_TAKEOFF_OFFSET' or 'REQUESTED_RELEASE_IMMEDIATE'
    log('AUTO_JUMP','method='..assistance.jumpMethod..(controller.jumpTiming.delay>0 and '; short observed-takeoff offset; no peak wait' or '; no ascent or peak wait'))
end
updateJump=function(now)
    local plan=assistance.jumpPlan
    if not plan then return end
    -- Leave the normal Jump flag available for one physics turn. This cleanup
    -- never authorizes, delays or retries a throw, even if no ascent occurs.
    if plan.hum.Jump~=true then plan.owned=false;assistance.jumpPlan=nil
    elseif now>plan.requested or me.Character~=plan.model or stopped then cancelJump('JUMP_REQUEST_FINISHED') end
end

drawGuide=function(now)
    if not assistance.guideUI then return end
    if ff3Options.MovementGuide==false then assistance.guideUI.Visible=false;return end
    local g=assistance.guide
    if not g or stopped or not auto or pending or now-g.at>.35 or g.epoch~=possession.epoch
        or g.generation~=lines.generation or g.qbModel~=me.Character or g.model~=g.player.Character
        or not teammate(g.player) or not choice or choice.player~=g.player or receiverMenu and receiverMenu.Visible then
        assistance.guideUI.Visible=false;return
    end
    if now<(assistance.nextGuideDraw or 0) then return end
    assistance.nextGuideDraw=now+1/30
    local _,root,_,hum=body(me)
    if not root or not hum or not finite(hum.WalkSpeed) then assistance.guideUI.Visible=false;return end
    local ok=controller.groundGuide.Project(root.Position,g.direction,clamp(hum.WalkSpeed*g.lead,3,9))
    assistance.guideUI.Visible=ok
end
function controller.groundGuide.Project(position,direction,length)
    if stopped or not gui or not assistance.guideSegments or not vector(position) or not vector(direction) or not finite(length) or length<=0 then return false end
    direction=flat(direction)
    if direction.Magnitude<.001 then controller.groundGuide.status='INVALID_DIRECTION';return false end
    direction=direction.Unit
    local camera=workspace.CurrentCamera;local ground=lines.ground
    if not camera or type(camera.WorldToScreenPoint)~='function' or not ground or groundReason()~='ACCEPTED' then
        controller.groundGuide.status='GROUND_OR_CAMERA_UNVERIFIED';return false
    end
    local cf=ground.CFrame;local localPoint=cf:PointToObjectSpace(position)
    local _,qbRoot=body(me);if not qbRoot then return false end
    local qbLimit=controller.field.QBLimit(qbRoot)
    local base=cf:PointToWorldSpace(V(localPoint.X,ground.Size.Y/2+.04,localPoint.Z))
    local right=V(-direction.Z,0,direction.X)
    local start=base+direction*.75;local tip=base+direction*length
    local left=tip-direction*2+right*1.25;local wing=tip-direction*2-right*1.25
    local points={start,tip,left,wing};local projected={}
    for i,point in ipairs(points) do
        if not onField(point) or downfield(point)>qbLimit then
            controller.groundGuide.status='ARROW_OUTSIDE_VERIFIED_ROOM';return false
        end
        local p,onScreen=camera:WorldToScreenPoint(point)
        if not vector(p) or not onScreen or p.Z<=0 then controller.groundGuide.status='ARROW_OFFSCREEN';return false end
        projected[i]=p
    end
    for i,pair in ipairs({{1,2},{2,3},{2,4}}) do
        local a,b=projected[pair[1]],projected[pair[2]]
        local dx,dy=b.X-a.X,b.Y-a.Y;local span=math.sqrt(dx*dx+dy*dy)
        if span<1 then controller.groundGuide.status='ARROW_TOO_SMALL';return false end
        local segment=assistance.guideSegments[i]
        segment.Position=UDim2.fromOffset((a.X+b.X)/2,(a.Y+b.Y)/2)
        segment.Size=UDim2.fromOffset(span,3)
        segment.Rotation=math.deg(math.atan2 and math.atan2(dy,dx) or math.atan(dy,dx))
    end
    controller.groundGuide.draws=controller.groundGuide.draws+1;controller.groundGuide.status='UI_PROJECTED_GROUND_ARROW'
    return true
end
controller.groundGuide.Forecast=forecastGuide
controller.groundGuide.Draw=drawGuide

local function holdManual(r,reason,evidence)
    if r then
        local recorded=r.shot
        if evidence then recorded=evidence.shot end
        rememberBlocked(r.player,recorded,reason or 'MANUAL_LOCK_COVERED',evidence)
    end
    if sequence and sequence.deep and r and sequence.player==r.player and reason=='MANUAL_LOCK_COVERED' then
        log('BURN_CANCEL',r.player.Name..' BURN_COVERAGE_CLOSED; REPLAN_ALLOWED')
        cancelSequence('BURN_COVERAGE_CLOSED')
    elseif cancelSequence then cancelSequence('MANUAL_LOCK_ONLY') end
    if stopped then return end
    if not r or not teammate(r.player) then releaseChoice(); setGate('NO_ACTIVE_DOWNFIELD_RECEIVER'); return end
    local eligible,rejection=receiverReady(r.player,r.sample,os.clock())
    if not eligible then releaseChoice(); setGate(rejection); return end
    if not lock(r.player) then releaseChoice(); setGate('ENGINE_LOCK_BUSY'); return end
    local stable=choice and choice.player==r.player and choice.model==r.player.Character
    r.model=r.player.Character; r.manualOnly=true; r.openSince=nil
    r.shot=r.shot or {mode='NATIVE',window='MANUAL_ONLY'}
    choice=r
    if not stable then log('MANUAL_SELECT',r.player.Name) end
    setGate(reason or 'MANUAL_LOCK_COVERED')
end
local function fallbackReceiver(receivers)
    local best,incumbent
    for _,r in ipairs(receivers) do
        if not best or r.rank>best.rank then best=r end
        if choice and choice.player==r.player and choice.model==r.player.Character then incumbent=r end
    end
    if best and incumbent and best.rank-incumbent.rank<CFG.ReceiverSwitchYards*3 then return incumbent end
    return best
end
local function currentDefenders(player,now)
    local defenders={}
    local roster=Players:GetPlayers()
    if #roster>CFG.MaxRoster then return nil,nil,'ROSTER_LIMIT' end
    for _,p in ipairs(roster) do
        if p~=me and not p.Neutral and p.Team and body(p) and (p==player or p.Team~=me.Team) then
            local s=sample(p,now)
            if not s or s.n<2 then return nil,nil,'SAMPLING_PLAYERS' end
            local model,root,head,hum=body(p)
            if not model or model~=s.model or not vector(root.AssemblyLinearVelocity) then return nil,nil,'PLAYER_OBSERVATION_CHANGED' end
            -- sample() can be called twice with the same tick timestamp. Refresh
            -- actual pose/velocity even then; the final safety check is not a cache.
            s.turn=math.max(s.turn,clamp((root.AssemblyLinearVelocity-s.v).Magnitude/30,0,1))
            s.p,s.v,s.head,s.hum=root.Position,root.AssemblyLinearVelocity,head,hum
            if p.Team~=me.Team then defenders[#defenders+1]=s end
        end
    end
    return samples[player],defenders
end

-- BEGIN RECEIVER EVIDENCE
-- Passive observations and empirical comparisons; no catch-window or input-intent claim.
controller.receiverEvidence=(function()
    local e={candidateSet=setmetatable({}, {__mode='k'}),status='NO_THROW_OBSERVED',nextAt=0,last={},candidates={},settings={},advice={},rejected={},observations=0,maxSeconds=0}
    local active
    local evidenceOptions=ff3Options.ReceiverEvidence
    if evidenceOptions==nil then evidenceOptions={} elseif evidenceOptions==false then evidenceOptions={Enabled=false} end
    assert(type(evidenceOptions)=='table','FF3.ReceiverEvidence must be a table or false')
    assert(evidenceOptions.Enabled==nil or type(evidenceOptions.Enabled)=='boolean','ReceiverEvidence.Enabled must be boolean')
    e.enabled=evidenceOptions.Enabled~=false
    if not e.enabled then e.status='CAPTURE_DISABLED' end
    local function assetId(value)
        if type(value)=='number' and value%1==0 and value>0 then return 'rbxassetid://'..string.format('%.0f',value) end
        if type(value)=='string' then
            local id=value:match('^rbxassetid://(%d+)$') or value:match('^%d+$') or value:match('^https?://www%.roblox%.com/asset/%?id=(%d+)$')
            if id then return 'rbxassetid://'..id end
        end
    end
    local poseCalibration=evidenceOptions.VerifiedDivePose
    if poseCalibration~=nil then
        assert(type(poseCalibration)=='table' and type(poseCalibration.Reference)=='string' and #poseCalibration.Reference>0 and #poseCalibration.Reference<=100,'VerifiedDivePose requires a controlled-evidence reference')
        assert(finite(poseCalibration.MaxTorsoUpAbs) and poseCalibration.MaxTorsoUpAbs>=0 and poseCalibration.MaxTorsoUpAbs<1
            and finite(poseCalibration.UprightMinUpAbs) and poseCalibration.UprightMinUpAbs>poseCalibration.MaxTorsoUpAbs and poseCalibration.UprightMinUpAbs<=1
            and finite(poseCalibration.MinHandForward) and math.abs(poseCalibration.MinHandForward)<20,'Invalid verified pose bounds')
    end
    local mappingVerified=poseCalibration~=nil
    local function vec(v) return v and {v.X,v.Y,v.Z} end
    local function round(n) return math.floor(n*1000+.5)/1000 end
    local function pose(player)
        local model,root,head,hum=body(player)
        if not model or not vector(root.AssemblyLinearVelocity) then return end
        local stateOK,state=pcall(function() return hum:GetState() end)
        local name=stateOK and tostring(state):match('([^%.]+)$') or 'UNKNOWN'
        local floor=hum.FloorMaterial
        local grounded=name=='Running' or name=='RunningNoPhysics' or name=='Landed'
        if name~='Jumping' and name~='Freefall' and not grounded and floor and Enum.Material then grounded=floor~=Enum.Material.Air end
        return {model=model,root=root,head=head,hum=hum,p=root.Position,v=root.AssemblyLinearVelocity,
            grounded=grounded,state=name,up=root.CFrame and root.CFrame.UpVector and root.CFrame.UpVector.Y}
    end
    function e.ReadSettings()
        local out={}
        if profile and profile.leads and profile.IsAlive() and profile.StateCurrent() then
            for _,mode in ipairs({'Bullet','Fit','Jump','Dive','Dime'}) do
                local lead=profile.leads[mode]
                if lead and finite(lead.X) and finite(lead.Y) then out[mode]={X=lead.X,Y=lead.Y} end
            end
        end
        return out
    end
    function e.NativeContext()
        local q=profile and profile.q;if not q then return {} end
        local parts={profile.Version,tostring(q.ManualType),tostring(q.Angle),tostring(q.Power),tostring(q.PreferHighArc),tostring(q.AutoCorrect),tostring(workspace.Gravity)}
        local function add(v) parts[#parts+1]=(type(v)=='number' or type(v)=='boolean' or type(v)=='string') and tostring(v) or 'UNAVAILABLE' end
        for _,setting in ipairs({'SmartPass','AntiOOB'}) do
            local value=q[setting]
            if type(value)=='table' then for _,field in ipairs({'Enabled','FitOnly','MaxRange','XTolerance','ZTolerance'}) do add(value[field]) end else add(value) end
        end
        for i,value in ipairs(parts) do parts[i]=tostring(value) end
        local signature=table.concat(parts,':');local chunks={}
        for i=1,#signature,90 do chunks[#chunks+1]=signature:sub(i,i+89) end
        return {Signature=signature,SignatureParts=chunks,Complete=#chunks<=8,Source='PELICAN_OWNED_SETTINGS'}
    end
    function e.Bindings(shot)
        local x=shot.mode;local y=shot.mode
        if shot.softBullet then x='Bullet';y='Bullet' end
        if shot.jumpBullet then x='Bullet';y='Fit' end
        return {X=x..'.X',Y=y..'.Y',YOffset=shot.magTrial and 'MagTrial.ExtraY' or nil}
    end
    local function owner(part)
        local function ancestor(o)
            for _=1,5 do
                if not o then return end
                if o:IsA('Model') then
                    local p=Players:GetPlayerFromCharacter(o)
                    if p then return p end
                end
                o=o.Parent
            end
        end
        local found=ancestor(part)
        if found then return found end
        local ok,parts=pcall(function() return part:GetConnectedParts(false) end)
        if ok and type(parts)=='table' then
            if #parts>16 then return nil,'ASSEMBLY_CAP' end
            for _,p in ipairs(parts) do
                local pOwner=ancestor(p)
                if pOwner then if found and found~=pOwner then return nil,'AMBIGUOUS_OWNER' end;found=pOwner end
            end
        end
        return found
    end
    local function ballLike(part)
        if not instance(part,'BasePart') then return false end
        local at=part
        for _=1,4 do if not at then break end;if at.Name=='Football' then return true end;at=at.Parent end
        return false
    end
    function e.OnAdded(part)
        if not e.enabled or e.disabled or not active or os.clock()-active.at>1 or #e.candidates>=16 then return end
        if ballLike(part) and part~=active.handle and part:IsDescendantOf(workspace) then
            local root=part.AssemblyRootPart
            if instance(root,'BasePart') then part=root end
            if not e.candidateSet[part] then e.candidateSet[part]=true;e.candidates[#e.candidates+1]=part end
        end
    end
    -- A stiff airborne torso with hands extended is pose evidence, independent of animation names.
    local function observePose(f,p)
        local model=p.model
        local torso=model:FindFirstChild('UpperTorso') or model:FindFirstChild('Torso')
        local function hand(side)
            local part=model:FindFirstChild(side..'Hand')
            if part and vector(part.Position) then return part.Position,'HAND_PART' end
            part=model:FindFirstChild(side..' Arm')
            if part and part.CFrame and vector(part.Position) then
                return part.Position-part.CFrame.UpVector*(part.Size.Y*.5),'R6_ARM_ENDPOINT_ESTIMATE'
            end
        end
        local left,leftSource=hand('Left');local right,rightSource=hand('Right')
        local travel=flat(p.v);if travel.Magnitude<1 then travel=f.route end
        local torsoUp=torso and torso.CFrame and torso.CFrame.UpVector.Y
        local forward=travel.Magnitude>0 and travel.Unit or nil
        local leftForward=left and torso and forward and (left-torso.Position):Dot(forward)
        local rightForward=right and torso and forward and (right-torso.Position):Dot(forward)
        local rigid=p.hum.PlatformStand==true or p.state=='Physics' or p.state=='Ragdoll' or p.state=='FallingDown'
        local metrics={TorsoUpY=torsoUp,RootUpY=p.up,HeadHeightFromRoot=p.head.Position.Y-p.p.Y,
            LeftHandForward=leftForward,RightHandForward=rightForward,LeftSource=leftSource,RightSource=rightSource,
            PlatformStand=p.hum.PlatformStand==true,RigidPhysicsState=rigid,AirborneState=not p.grounded}
        local known=finite(torsoUp) and finite(leftForward) and finite(rightForward)
        local maxUp=poseCalibration and poseCalibration.MaxTorsoUpAbs or .55
        local minHands=poseCalibration and poseCalibration.MinHandForward or 0
        local upright=poseCalibration and poseCalibration.UprightMinUpAbs or .8
        local diveLike=known and (not p.grounded or rigid) and math.abs(torsoUp)<=maxUp and leftForward>=minHands and rightForward>=minHands
        local classified=known and (diveLike or math.abs(torsoUp)>=upright)
        if not classified then f.poseUnknown=true end
        if diveLike and mappingVerified then f.diveVerified=true end
        metrics.Classification=diveLike and 'DIVE_LIKE_POSE' or classified and 'UPRIGHT_POSE' or 'UNCLASSIFIED_POSE'
        f.lastPose=metrics
        if diveLike and not f.firstDivePose then f.firstDivePose={At=os.clock()-f.at,Metrics=metrics} end
        return diveLike,metrics
    end
    -- Optional animation inventory is ancillary. No name/ID defines dive state.
    local function animations(f,p)
        local ok,tracks=pcall(function() return p.hum:GetPlayingAnimationTracks() end)
        if not ok or type(tracks)~='table' then return end
        for i=1,math.min(#tracks,8) do
            local track=tracks[i];local asset=track.Animation;local id=asset and assetId(asset.AnimationId)
            if id and not f.animationAssets[id] then
                local n=0;for _ in pairs(f.animationAssets) do n=n+1 end
                if n<8 then f.animationAssets[id]={At=os.clock()-f.at,AncillaryOnly=true} end
            end
        end
    end
    local function fitPath(rows)
        if #rows<6 then return nil,'TOO_FEW_FREE_FLIGHT_SAMPLES' end
        local first,last=rows[1],rows[#rows]
        local span=last[1]-first[1]
        if span<.25 then return nil,'FLIGHT_SPAN_TOO_SHORT' end
        local matrix={{0,0,0},{0,0,0},{0,0,0}}
        local rhs={{0,0,0},{0,0,0},{0,0,0}}
        for _,row in ipairs(rows) do
            local t=row[1]-first[1];local basis={1,t,t*t}
            for i=1,3 do
                for j=1,3 do matrix[i][j]=matrix[i][j]+basis[i]*basis[j] end
                for axis=1,3 do rhs[i][axis]=rhs[i][axis]+basis[i]*row[axis+1] end
            end
        end
        for col=1,3 do
            local pivot=col;for row=col+1,3 do if math.abs(matrix[row][col])>math.abs(matrix[pivot][col]) then pivot=row end end
            matrix[col],matrix[pivot]=matrix[pivot],matrix[col];rhs[col],rhs[pivot]=rhs[pivot],rhs[col]
            local scale=matrix[col][col];if math.abs(scale)<1e-9 then return nil,'FIT_SINGULAR' end
            for j=col,3 do matrix[col][j]=matrix[col][j]/scale end
            for axis=1,3 do rhs[col][axis]=rhs[col][axis]/scale end
            for row=1,3 do if row~=col then
                local a=matrix[row][col]
                for j=col,3 do matrix[row][j]=matrix[row][j]-a*matrix[col][j] end
                for axis=1,3 do rhs[row][axis]=rhs[row][axis]-a*rhs[col][axis] end
            end end
        end
        local error=0
        for _,row in ipairs(rows) do
            local t=row[1]-first[1]
            for axis=1,3 do local d=row[axis+1]-(rhs[1][axis]+rhs[2][axis]*t+rhs[3][axis]*t*t);error=error+d*d end
        end
        return {Samples=#rows,Span=span,RMS=math.sqrt(error/#rows),Gravity=-2*rhs[3][2],
            Velocity={rhs[2][1],rhs[2][2],rhs[2][3]},HorizontalAcceleration=2*math.sqrt(rhs[3][1]^2+rhs[3][3]^2)}
    end
    local function wilson(success,total)
        local z=1.96;local p=success/total;local q=1+z*z/total
        local middle=(p+z*z/(2*total))/q
        local radius=z*math.sqrt(p*(1-p)/total+z*z/(4*total*total))/q
        return middle-radius,middle+radius
    end
    function e.Evaluate(records,current,session)
        local function contextKey(context)
            if type(context)~='table' or context.Complete==false then return end
            if context.SignatureParts~=nil then
                if type(context.SignatureParts)~='table' or #context.SignatureParts<1 or #context.SignatureParts>8 then return end
                for _,part in ipairs(context.SignatureParts) do if type(part)~='string' or #part>90 then return end end
                return table.concat(context.SignatureParts)
            end
            if type(context.Signature)=='string' then return context.Signature end
        end
        local groups={};local rejected={};local badSettings={}
        local function settingKey(session,x,y,context) return table.concat({session or '',x,y,context or ''},':') end
        for _,record in ipairs(records or {}) do
            local p=type(record)=='table' and record.Kind=='throw' and record.Payload
            local o=type(p)=='table' and p.Observation
            if type(p)=='table' and p.Source=='AUTO_QB' and p.Mode=='Fit' and type(o)=='table'
                and o.Association=='EXACT_HELD_PART' and o.ObservedOutcome=='OPPONENT_POSSESSION_OBSERVED'
                and type(p.Lead)=='table' and finite(p.Lead[1]) and finite(p.Lead[2]) and type(p.NativeContext)=='table' then
                badSettings[settingKey(record.Session,p.Lead[1],p.Lead[2],contextKey(p.NativeContext))]=true
            end
        end
        local function reject(reason) rejected[reason]=(rejected[reason] or 0)+1 end
        for _,record in ipairs(records or {}) do
            local p=type(record)=='table' and record.Kind=='throw' and type(record.Payload)=='table' and record.Payload
            if p and p.Source=='AUTO_QB' and p.Mode=='Fit' and (not session or record.Session==session) then
                local o=p.Observation
                if type(o)~='table' then reject('NO_OBSERVATION')
                elseif o.Association~='EXACT_HELD_PART' then reject('BALL_IDENTITY_UNVERIFIED')
                elseif type(o.Quality)~='table' or o.Quality.PoseClassificationCalibrated~=true then reject('DIVE_POSE_UNCALIBRATED')
                elseif o.Quality.PhysicalPossessionWitness~=true then reject('POSSESSION_WELD_NOT_OBSERVED')
                elseif o.Quality.CleanComparison~=true then reject(o.Quality and o.Quality.Reason or 'QUALITY_UNKNOWN')
                elseif o.ObservedOutcome~='RECEIVER_POSSESSION_OBSERVED' then reject('OUTCOME_NOT_INTENDED_POSSESSION')
                elseif type(record.Session)~='string' or type(o.ReceiverToken)~='string' then reject('RECEIVER_CONTEXT_MISSING')
                elseif type(p.Lead)~='table' or not finite(p.Lead[1]) or not finite(p.Lead[2])
                    or type(p.LeadSettings)~='table' or type(p.LeadSettings.Fit)~='table'
                    or not contextKey(p.NativeContext)
                    or not finite(p.Power) or not finite(p.Time) or not finite(p.DistanceYards)
                    or type(o.Movement)~='table' then reject('SETTINGS_OR_MOVEMENT_CONTEXT_MISSING')
                else
                    -- These are matching/QC policies, never FF3 catch acceptance radii.
                    local matchKey=table.concat({record.Session,o.ReceiverToken,record.Release or '',p.Variant or p.Mode,p.PowerMethod or '',
                        string.format('%.3f',p.Power),math.floor(p.DistanceYards/10),math.floor(p.Time/.25),tostring(p.Jump),tostring(p.VerticalLeadControlActive),contextKey(p.NativeContext)},':')
                    local key=table.concat({matchKey,p.Lead[1],p.Lead[2]},':')
                    local g=groups[key]
                    if not g then g={matchKey=matchKey,X=p.Lead[1],Y=p.Lead[2],mode=p.Mode,variant=p.Variant,power=p.Power,distance=p.DistanceYards,
                        yActive=p.VerticalLeadControlActive,context=contextKey(p.NativeContext),session=record.Session,receiver=o.ReceiverToken,release=record.Release,n=0,desired=0,ids={}};groups[key]=g end
                    g.n=g.n+1
                    if o.Movement.JumpAtPossession==true and o.Movement.DiveSignalObserved==false and o.Movement.ContinuedRoute==true
                        and not o.Movement.ExcessHeightSignal then g.desired=g.desired+1 end
                    g.ids[#g.ids+1]=record.Id
                end
            end
        end
        local recommendations={}
        local fit=current and current.Fit
        if fit then
            for _,base in pairs(groups) do
                if base.X==fit.X and base.Y==fit.Y and base.n>=5 then
                    local _,baseHigh=wilson(base.desired,base.n)
                    for _,alt in pairs(groups) do
                        local dx,dy=alt.X-base.X,alt.Y-base.Y
                        if alt.n>=5 and alt.matchKey==base.matchKey and alt.context==base.context and alt.variant==base.variant and alt.session==base.session and alt.receiver==base.receiver and alt.release==base.release
                            and alt.power==base.power and alt.distance and base.distance and math.abs(alt.distance-base.distance)<=5
                            and ((dx==0 and base.yActive==true and alt.yActive==true and math.abs(dy)>0 and math.abs(dy)<=.5) or (dy==0 and math.abs(dx)>0 and math.abs(dx)<=.5)) then
                            local altLow=wilson(alt.desired,alt.n)
                            if altLow>baseHigh and badSettings[settingKey(alt.session,alt.X,alt.Y,alt.context)] then reject('ALTERENGINE_HAS_OPPONENT_POSSESSION')
                            elseif altLow>baseHigh then
                                recommendations[#recommendations+1]={Mode='Fit',Axis=dx~=0 and 'X' or 'Y',From=dx~=0 and base.X or base.Y,
                                    To=dx~=0 and alt.X or alt.Y,CurrentDesired=base.desired,CurrentN=base.n,ComparedDesired=alt.desired,ComparedN=alt.n,
                                    CurrentIds=base.ids,ComparedIds=alt.ids,IntervalSeparation=altLow-baseHigh,
                                    Kind='OBSERVED_STYLE_ALTERENGINE_NOT_CAUSAL_FAULT',RequiredMovement='UNKNOWN',CompletionEffect='UNPROVEN'}
                            end
                        end
                    end
                end
            end
        end
        local signs={}
        for _,a in ipairs(recommendations) do local sign=a.To>a.From and 1 or -1;if signs[a.Axis] and signs[a.Axis]~=sign then rejected.CONFLICTING_COMPARABLE_COHORTS=1;return {},rejected end;signs[a.Axis]=sign end
        table.sort(recommendations,function(a,b) if a.IntervalSeparation~=b.IntervalSeparation then return a.IntervalSeparation>b.IntervalSeparation end;return a.To<b.To end)
        return recommendations,rejected
    end
    function e.RefreshAdvice(force)
        if not force and os.clock()<(e.nextAdviceAt or 0) then return end;e.nextAdviceAt=os.clock()+1
        e.settings=e.ReadSettings()
        e.advice,e.rejected=e.Evaluate(controller.history.Records(),e.settings,controller.history.SessionKey())
    end
    local function compact(rows,limit)
        local out={};local step=math.max(1,math.ceil(#rows/limit))
        for i=1,#rows,step do out[#out+1]=rows[i] end
        if out[#out]~=rows[#rows] then out[#out+1]=rows[#rows] end
        return out
    end
    function e.SnapshotActive()
        local f=active
        if not f or #f.rows==0 or f.publishedSamples==#f.rows then return end
        f.publishedSamples=#f.rows
        controller.history.AttachObservation(f.throwId,{EndReason='IN_PROGRESS',Association=f.association or 'RELEASE_NOT_OBSERVED',
            ObservedOutcome='UNKNOWN',Fault='UNRESOLVED',RequiredMovement='UNKNOWN',ReceiverToken=f.receiverToken,
            Movement={JumpObserved=f.jumped,DiveSignalObserved=f.dive,RequiredMovement='UNKNOWN'},
            Quality={CleanComparison=false,PoseClassificationCalibrated=mappingVerified,Reason='FLIGHT_IN_PROGRESS'},
            Samples=compact(f.rows,24),PhysicsSamples=compact(f.path,24),
            SampleColumns={'t','bx','by','bz','rx','ry','rz','rvx','rvy','rvz','headY','grounded','state','diveLikePose','upY','torsoUpY','leftHandForward','rightHandForward','platformStand'},
            AnimationAssets=f.animationAssets,LastPose=f.lastPose,FirstDivePose=f.firstDivePose,ClosestApproach=f.closest})
    end
    local function finish(reason)
        local f=active;if not f then return end;active=nil
        local physicsRows=compact(f.path,24)
        local physics,fitReason=fitPath(physicsRows)
        local fittedSpeed=physics and math.sqrt(physics.Velocity[1]^2+physics.Velocity[3]^2)
        local speedError=fittedSpeed and math.abs(fittedSpeed-flat(f.shot.velocity).Magnitude)
        local speed=f.initialSpeed
        local movement={JumpObserved=f.jumped,JumpAtPossession=f.jumpAtPossession==true,JumpCount=f.jumpCount,JumpAt=f.jumpAt,DiveAt=f.diveAt,DiveSignalObserved=f.dive,AirborneBeforeThrow=f.airborneBefore,
            ContinuedRoute=f.maxTurn<=15 and f.minSpeedRatio>=.7 and f.observedTurn<=15 and f.observedRatio>=.7,InitialSpeed=f.initialSpeed,ObservedTurn=f.observedTurn,ObservedSpeedRatio=f.observedRatio,MaxRouteTurnDegrees=f.maxTurn,MinSpeedRatio=f.minSpeedRatio,
            MaxRise=f.maxRise,MinimumReceiverSpeed=f.minSpeed,ExcessHeightSignal=f.excessHeight,
            ObservedSequence=f.jumped and (f.dive and 'JUMP_AND_DIVE_LIKE_POSE' or 'JUMP_SIGNAL') or (f.dive and 'DIVE_LIKE_POSE_ONLY' or 'NO_JUMP_OR_DIVE_SIGNAL'),
            DiveEvidence=mappingVerified and 'CONTROLLED_POSE_CALIBRATION' or 'AIRBORNE_BODY_HAND_POSE_UNCALIBRATED',RequiredMovement='UNKNOWN',CatchInput='UNOBSERVABLE',AnglingTechnique='UNVERIFIED; NOMINAL_HEIGHT_COMPARISON_ONLY'}
        local clean=f.association=='EXACT_HELD_PART' and physics~=nil and physics.RMS<=.35
            and math.abs(physics.Gravity-CFG.Gravity)<=3 and physics.HorizontalAcceleration<=3 and speedError<=3
            and not f.changed and (not f.poseUnknown or f.diveVerified) and f.physicalPossession and not f.airborneBefore and not f.diveBefore and f.jumpCount<=1 and f.maxGap<=.25
            and f.maxTurn<=15 and f.minSpeedRatio>=.7 and f.observedTurn<=15 and f.observedRatio>=.7 and not f.excessHeight and f.nearestDB>15
        local qcReason=clean and 'OBSERVATIONAL_QC_PASSED' or f.changed and 'RECEIVER_OR_CONTEXT_CHANGED'
            or f.association~='EXACT_HELD_PART' and 'BALL_IDENTITY_UNVERIFIED'
            or f.airborneBefore and 'AIRBORNE_BEFORE_THROW' or f.diveBefore and 'DIVE_ACTIVE_BEFORE_THROW' or f.jumpCount>1 and 'REPEATED_JUMP_SIGNALS' or f.maxGap>.25 and 'SAMPLE_GAP'
            or (f.maxTurn>15 or f.observedTurn>15) and 'ROUTE_CHANGED' or (f.minSpeedRatio<.7 or f.observedRatio<.7) and 'RECEIVER_SLOWED'
            or (f.poseUnknown and not f.diveVerified) and 'POSE_CHANNEL_UNCLASSIFIED' or not f.physicalPossession and 'POSSESSION_WELD_NOT_OBSERVED'
            or f.nearestDB<=15 and 'DEFENDER_NEARBY_QC' or fitReason or 'PHYSICS_OR_EXTRA_HEIGHT_UNRESOLVED'
        local observation={EndReason=reason,Association=f.association or 'RELEASE_NOT_OBSERVED',ObservedOutcome=f.outcome or 'UNKNOWN',
            Fault='UNRESOLVED',RequiredMovement='UNKNOWN',Movement=movement,ReceiverToken=f.receiverToken,Quality={CleanComparison=clean==true,PoseClassificationCalibrated=mappingVerified,PhysicalPossessionWitness=f.physicalPossession==true,Reason=qcReason},
            SampleColumns={'t','bx','by','bz','rx','ry','rz','rvx','rvy','rvz','headY','grounded','state','diveLikePose','upY','torsoUpY','leftHandForward','rightHandForward','platformStand'},Samples=compact(f.rows,24),PhysicsSamples=physicsRows,CriticalFrames={MaxTurn=f.maxTurnAt,MinSpeed=f.minSpeedAt,Apex=f.apexAt,JumpEvents=f.jumpEvents},
            FreeFlightSamples=#f.path,Physics=physics,SpeedModelDifference=speedError,PhysicsReason=fitReason,ClosestApproach=f.closest,MaxSampleGap=f.maxGap,
            NearestDefenderToReceiver=f.nearestDB<1e6 and f.nearestDB or nil,AnimationAssets=f.animationAssets,LastPose=f.lastPose,FirstDivePose=f.firstDivePose,PoseCalibrationReference=poseCalibration and poseCalibration.Reference,Attribution='MOVEMENT_AND_GEOMETRY_ONLY; INTENT_AND_CATCH_WINDOW_UNKNOWN'}
        controller.history.AttachObservation(f.throwId,observation)
        e.last=observation;e.status=reason;e.observations=e.observations+1;e.candidates={};e.RefreshAdvice(true)
        observation.Advisor={Alternatives=e.advice,Rejected=e.rejected,Scope='CURRENT_SESSION_FIT_STYLE_ONLY; OBSERVATIONAL_NOT_CAUSAL'}
        controller.history.AttachObservation(f.throwId,observation)
    end
    function e.Begin(ball,player,shot,throwId)
        if not e.enabled or e.disabled then return end
        if active then finish('NEW_REQUEST') end
        if not throwId or not player or not shot.appliedLead then return end
        local p=pose(player);if not p then return end
        local aliases=env.PELICAN_FF3_RECEIVER_ALIASES
        if type(aliases)~='table' or aliases.job~=game.JobId then aliases={job=game.JobId,players=setmetatable({}, {__mode='k'}),n=0};env.PELICAN_FF3_RECEIVER_ALIASES=aliases end
        if not aliases.players[player] then aliases.n=aliases.n+1;aliases.players[player]='R'..aliases.n end
        local handle=ball.tool:FindFirstChild('Handle')
        local speed=flat(p.v).Magnitude
        local jump=p.hum.UseJumpPower~=false and finite(p.hum.JumpPower) and p.hum.JumpPower^2/(2*workspace.Gravity)
            or finite(p.hum.JumpHeight) and p.hum.JumpHeight or nil
        active={at=os.clock(),throwId=throwId,receiverToken=aliases.players[player],player=player,model=p.model,team=player.Team,qbModel=ball.model,handle=handle,
            shot=shot,rows={},path={},initial=p,initialSpeed=speed,route=speed>0 and flat(p.v).Unit or V(),
            minSpeedRatio=1,minSpeed=speed,maxTurn=0,maxRise=0,maxGap=0,jumpCount=0,jumpEvents={},motion={},observedTurn=0,observedRatio=1,lastAt=os.clock(),jumped=false,dive=false,
            airborneBefore=not p.grounded,wasGrounded=p.grounded,normalJump=jump,excessHeight=false,
            animationAssets={},nearestDB=1e6,ground=lines.ground,generation=lines.generation}
        animations(active,p);active.diveBefore=observePose(active,p);active.dive=active.diveBefore
        e.candidates={};e.candidateSet=setmetatable({}, {__mode='k'});e.status='OBSERVING_RECEIVER';e.nextAt=0
    end
    function e.Update(now)
        if e.disabled then return end
        if now<e.nextAt then return end;e.nextAt=now+.08
        if not active then
            if e.panel and e.panel.Visible then e.RefreshAdvice();e.Paint() end
            return
        end
        local begun=os.clock();local f=active;local p=pose(f.player)
        if not p or p.model~=f.model or f.player.Team~=f.team or f.qbModel~=me.Character or lines.ground~=f.ground then
            f.changed=true;finish('ACTOR_OR_FIELD_CHANGED');return
        end
        local elapsed=now-f.at
        f.maxGap=math.max(f.maxGap,now-f.lastAt);f.lastAt=now
        f.motion[#f.motion+1]={at=now,p=p.p};if #f.motion>4 then table.remove(f.motion,1) end
        local first=f.motion[1];local span=now-first.at
        if span>=.2 and f.initialSpeed>0 then
            local observed=flat(p.p-first.p)/span;f.observedRatio=math.min(f.observedRatio,observed.Magnitude/f.initialSpeed)
            if observed.Magnitude>0 then f.observedTurn=math.max(f.observedTurn,math.deg(math.acos(clamp(observed.Unit:Dot(f.route),-1,1)))) end
        end
        local horizontal=flat(p.v);local speed=horizontal.Magnitude
        if speed<f.minSpeed then f.minSpeed=speed;f.minSpeedAt={At=elapsed,Velocity=vec(p.v)} end
        if f.initialSpeed>0 then f.minSpeedRatio=math.min(f.minSpeedRatio,speed/f.initialSpeed) end
        if speed>0 and f.initialSpeed>0 then
            local turn=math.deg(math.acos(clamp(horizontal.Unit:Dot(f.route),-1,1)))
            if turn>f.maxTurn then f.maxTurn=turn;f.maxTurnAt={At=elapsed,Velocity=vec(p.v)} end
        end
        local rise=p.p.Y-f.initial.p.Y
        if rise>f.maxRise then f.maxRise=rise;f.apexAt={At=elapsed,Position=vec(p.p),VerticalVelocity=p.v.Y} end
        -- Tiny positive replicated velocity is not an ascent. PlatformStanding
        -- with ~0 vertical motion previously produced a false jump signal.
        if f.wasGrounded and not p.grounded then f.pendingAscent=elapsed end
        if p.grounded then f.pendingAscent=nil end
        local newJump=p.v.Y>1 and (p.state=='Jumping' and f.lastState~='Jumping'
            or f.pendingAscent and elapsed-f.pendingAscent<=.3)
        if newJump then
            f.pendingAscent=nil
            f.jumped=true;f.jumpCount=f.jumpCount+1;f.jumpAt=elapsed
            if #f.jumpEvents<4 then f.jumpEvents[#f.jumpEvents+1]={At=elapsed,State=p.state,VerticalVelocity=p.v.Y} end
        end
        f.lastState=p.state
        f.wasGrounded=p.grounded
        if f.normalJump and rise>f.normalJump+1 then f.excessHeight=true end
        animations(f,p);local dive,bodyPose=observePose(f,p);if dive and not f.dive then f.diveAt=elapsed end;f.dive=f.dive or dive
        local roster=Players:GetPlayers();if #roster>CFG.MaxRoster then f.changed=true;finish('ROSTER_CAP');return end
        for _,other in ipairs(roster) do
            if other.Team and not other.Neutral and other.Team~=f.team then
                local _,root=body(other);if root then f.nearestDB=math.min(f.nearestDB,(root.Position-p.p).Magnitude) end
            end
        end
        local part=f.part
        if not part then
            local same=f.handle
            if instance(same,'BasePart') and same.Parent then
                local carrier,why=owner(same)
                if not carrier and not why and not same:IsDescendantOf(f.qbModel) and same.AssemblyLinearVelocity.Magnitude>1 then
                    part=same;f.part=part;f.association='EXACT_HELD_PART'
                end
            end
            if not part and elapsed<=1 then
                local candidates={}
                for _,candidate in ipairs(e.candidates) do
                    if candidate.Parent and candidate.AssemblyLinearVelocity.Magnitude>1 and (candidate.Position-f.shot.origin).Magnitude<100 then
                        local carrier,why=owner(candidate)
                        if not carrier and not why then candidates[#candidates+1]=candidate end
                    end
                end
                if #candidates==1 then f.part=candidates[1];part=f.part;f.association='CLONE_CANDIDATE_UNVERIFIED'
                elseif #candidates>1 then f.ambiguous=true end
            end
        end
        local point=part and part.Parent and part.Position
        if point and not vector(point) then f.changed=true;finish('INVALID_BALL_POSITION');return end
        if #f.rows<80 then f.rows[#f.rows+1]={round(elapsed),point and round(point.X) or false,point and round(point.Y) or false,point and round(point.Z) or false,
            round(p.p.X),round(p.p.Y),round(p.p.Z),round(p.v.X),round(p.v.Y),round(p.v.Z),round(p.head.Position.Y),p.grounded,p.state,dive,p.up or false,bodyPose.TorsoUpY or false,bodyPose.LeftHandForward or false,bodyPose.RightHandForward or false,bodyPose.PlatformStand} end
        if point then
            local carrier,why=owner(part)
            if why then f.changed=true;finish(why);return end
            if carrier then
                if carrier==f.player and f.departed then
                    f.ownerSamples=(f.ownerSamples or 0)+1
                    if f.ownerSamples>=2 then
                        local airtime=f.normalJump and 2*math.sqrt(2*f.normalJump/workspace.Gravity) or 0
                        f.jumpAtPossession=f.jumped and not p.grounded and f.jumpAt and elapsed-f.jumpAt<=airtime+.16
                        local connectedOK,parts=pcall(function() return part:GetConnectedParts(false) end)
                        if connectedOK and type(parts)=='table' then
                            for i=1,math.min(#parts,64) do
                                local other=parts[i]
                                if other~=part and other.Parent==f.model and instance(other,'BasePart') then f.physicalPossession=true;break end
                            end
                        end
                        f.outcome='RECEIVER_POSSESSION_OBSERVED';finish('OBSERVED_CARRIER');return end
                elseif carrier~=me and f.departed then
                    f.outcome=carrier.Team==f.team and 'OTHER_TEAMMATE_POSSESSION_OBSERVED' or 'OPPONENT_POSSESSION_OBSERVED';finish('OTHER_CARRIER');return
                end
            else
                f.ownerSamples=0;f.departed=true
                if #f.path<80 then f.path[#f.path+1]={elapsed,point.X,point.Y,point.Z} end
                local relative=point-p.head.Position;local distance=relative.Magnitude
                if not f.closest or distance<f.closest.Distance then f.closest={At=elapsed,Distance=distance,AlongRoute=flat(relative):Dot(f.route),
                    VerticalToHead=relative.Y,ReceiverGrounded=p.grounded,ReceiverVerticalVelocity=p.v.Y} end
                local ground=f.ground
                if ground and point.Y<ground.Position.Y+ground.Size.Y*.5 then f.outcome='BELOW_GROUND_GEOMETRY_OBSERVED';finish('GROUND_GEOMETRY');return end
            end
        elseif f.part then finish('BALL_REMOVED');return end
        if f.ambiguous then f.association='AMBIGUOUS_CLONES' end
        if elapsed>math.min(7,math.max(2,f.shot.time+1.5)) or #f.rows>=80 then finish('OBSERVATION_LIMIT') end
        e.maxSeconds=math.max(e.maxSeconds,os.clock()-begun)
        if e.panel and e.panel.Visible then e.Paint() end
    end
    function e.Stop(reason)
        local ok=pcall(function() if active then finish(reason or 'STOPPED') end end)
        active=nil;e.candidates={}
        if not ok then e.disabled=true;e.status='CAPTURE_FINALIZE_ERROR_DISABLED' end
        return true
    end
    function e.Disable(reason) e.disabled=true;e.Stop(reason);e.status=reason or 'CAPTURE_ERROR_DISABLED' end
    function e.Paint()
        if not e.panel or os.clock()<(e.nextPaintAt or 0) then return end;e.nextPaintAt=os.clock()+.25
        e.settings=e.ReadSettings()
        local rows={'LEADS (read only)'}
        for _,mode in ipairs({'Bullet','Fit','Jump','Dive','Dime'}) do
            local v=e.settings[mode]
            rows[#rows+1]=mode..(v and string.format('  X %.9g  Y %.9g',v.X,v.Y) or '  not verified')
        end
        local advice=e.advice[1]
        rows[#rows+1]=advice and string.format('Observed Fit %s: %.9g -> %.9g',advice.Axis,advice.From,advice.To) or (mappingVerified and 'Advice: insufficient matched evidence' or 'Advice held: dive pose uncalibrated')
        if advice then rows[#rows+1]='Style only; catch benefit unproven' end
        rows[#rows+1]=e.last.Movement and e.last.Movement.ObservedSequence or e.status
        if e.last.ClosestApproach then
            local gap=e.last.ClosestApproach
            rows[#rows+1]=string.format('Ball %.2f along run; %.2f vs head',gap.AlongRoute,gap.VerticalToHead)
        end
        rows[#rows+1]='Required action / fault: unknown'
        e.panel.Text=table.concat(rows,'\n')
    end
    function e.Report()
        local rows={'RECEIVER_EVIDENCE|'..e.status,'RECEIVER_OBSERVATIONS|'..e.observations,
            'RECEIVER_OBSERVER_MAX_SECONDS|'..string.format('%.6f',e.maxSeconds),'RECEIVER_REQUIRED_ACTION|UNKNOWN; OBSERVED_ACTION_IS_NOT_NECESSITY',
            'RECEIVER_FAULT|UNRESOLVED; REMOTE_INPUT_INTENT_UNAVAILABLE','DIVE_CLASSIFICATION|'..(mappingVerified and 'CONTROLLED_POSE_CALIBRATION' or 'UNCALIBRATED; BODY_AND_HAND_POSE_ONLY'),'LEAD_ADVICE_POLICY|READ_ONLY; PREVIOUSLY_OBSERVED_SINGLE_AXIS_FIT_ALTERNATIVES_ONLY; CONDITIONAL_ON_CATCHES; NOT_CAUSAL'}
        if e.last.Movement then
            rows[#rows+1]='LAST_RECEIVER_ACTION|'..e.last.Movement.ObservedSequence
            rows[#rows+1]='LAST_OBSERVED_OUTCOME|'..e.last.ObservedOutcome
            rows[#rows+1]='LAST_CAPTURE_QC|'..e.last.Quality.Reason
        end
        for mode,lead in pairs(e.ReadSettings()) do rows[#rows+1]=string.format('CURRENT_LEAD|%s X=%.9g Y=%.9g',mode,lead.X,lead.Y) end
        for reason,n in pairs(e.rejected) do rows[#rows+1]='LEAD_EVIDENCE_REJECT|'..reason..' '..n end
        for i,a in ipairs(e.advice) do if i>3 then break end
            rows[#rows+1]=string.format('LEAD_STYLE_ALTERNATIVE|%s.%s %.9g -> %.9g observed=%d/%d compared=%d/%d; REQUIRED_MOVEMENT_UNKNOWN; COMPLETION_EFFECT_UNPROVEN',a.Mode,a.Axis,a.From,a.To,a.CurrentDesired,a.CurrentN,a.ComparedDesired,a.ComparedN)
            rows[#rows+1]='LEAD_SUPPORT_CURRENT|'..table.concat(a.CurrentIds,',')
            rows[#rows+1]='LEAD_SUPPORT_COMPARED|'..table.concat(a.ComparedIds,',')
        end
        return table.concat(rows,'\n')
    end
    e.FitPath=fitPath
    return e
end)()
-- END RECEIVER EVIDENCE

local function releaseNow(ball,selected,defenders,now)
    if not sequence or sequence.player~=selected.player or sequence.epoch~=possession.epoch then return end
    local receipt={stage='FINAL_CONTEXT_CHECK',mode=selected.shot.mode,variant=selected.shot.variant}
    sequence.blockEvidence=receipt
    if usedTools[ball.tool]==possession.epoch then setGate('REQUEST_ALREADY_ATTEMPTED'); return end
    if receiverMenu and receiverMenu.Visible then setGate('RECEIVER_MENU_OPEN'); return end
    local current,reason=ready()
    if not current or current.tool~=ball.tool then setGate(reason or 'POSSESSION_CHANGED'); return end
    if current.nativeThrow then setGate('ENGINE_MANUAL_THROW_IN_PROGRESS'); return end
    if not readLines(now) then releaseChoice(); setGate(lines.status); return end
    if controller.field.QBPast(current.root) then setGate('QB_PAST_LOS'); return end
    local eligible,rejection=receiverReady(selected.player,selected.sample,now)
    if not eligible then releaseChoice(); setGate(rejection); return end
    local activeSequence=sequence
    local fitVariant=selected.shot.fitAlternativeVariant
    local fitComparison,fitSecond,why
    if selected.shot.mode=='Fit' or (selected.shot.jumpBullet or selected.shot.nativeCoverageJump) and (controller.passPlan.openComfort or controller.safety.enabled) then
        if selected.shot.jumpBullet or selected.shot.nativeCoverageJump then fitVariant='Bullet' end
        if not fitVariant then setGate('FIT_TIMING_COMPARISON_MISSING');return end
        fitComparison,why=solve(selected.player,fitVariant)
        if stopped or sequence~=activeSequence then return end
        if not fitComparison then setGate(why or 'FIT_TIMING_COMPARISON_FAILED');return end
    end
    if selected.shot.mode=='Fit' and selected.shot.fitSecondVariant then
        fitSecond,why=solve(selected.player,selected.shot.fitSecondVariant)
        if stopped or sequence~=activeSequence then return end
        if not fitSecond then setGate(why or 'FIT_SECOND_COMPARISON_FAILED');return end
    end
    -- Solve the actual throw last so the native preview/captures and pose
    -- reference describe the released candidate, not its counterfactual.
    receipt.stage='FINAL_ENGINE_SOLVE'
    local shot;shot,why,receipt.failure=solve(selected.player,selected.shot.variant or selected.shot.mode)
    if shot then receipt.shot=shot;receipt.stage='FINAL_TUPLE_NOT_GRADED' end
    if stopped or sequence~=activeSequence then return end
    if not shot then setGate(why); return end
    if os.clock()-now>.28 then setGate('DECISION_STALE_AFTER_ENGINE_SOLVER'); return end
    if not readLines(os.clock()) then releaseChoice(); setGate(lines.status); return end
    local receiver,freshDefenders,changed=currentDefenders(selected.player,os.clock())
    if not receiver or not freshDefenders then setGate(changed or 'PLAYER_OBSERVATIONS_CHANGED');return end
    selected.sample,defenders=receiver,freshDefenders
    if fitComparison and fitComparison.variant=='Bullet' then receiver.chestReference=fitComparison end
    eligible,rejection=receiverReady(selected.player,selected.sample,os.clock(),shot.arrival)
    if not eligible then releaseChoice(); setGate(rejection); return end
    eligible,rejection=receivePossible(shot,selected.sample)
    if not eligible then releaseChoice(); setGate(rejection); return end
    risk(shot,selected.sample,defenders); coverage(shot,selected.sample,defenders)
    receipt.stage='FINAL_CURRENT_COVERAGE'
    if shot.mode=='Fit' then
        if not receiverReady(selected.player,receiver,os.clock(),fitComparison.arrival) or not receivePossible(fitComparison,receiver)
            or (current.head.Position-fitComparison.launchHead).Magnitude>.5 then setGate('FIT_COMPARISON_CHANGED');return end
        risk(fitComparison,receiver,defenders);coverage(fitComparison,receiver,defenders)
        if fitSecond then
            if not receiverReady(selected.player,receiver,os.clock(),fitSecond.arrival) or not receivePossible(fitSecond,receiver)
                or (current.head.Position-fitSecond.launchHead).Magnitude>.5 then setGate('FIT_SECOND_COMPARISON_CHANGED');return end
            risk(fitSecond,receiver,defenders);coverage(fitSecond,receiver,defenders)
        end
        controller.fit.assess(shot,controller.fit.alternatives(selected.player,receiver,defenders,os.clock(),fitComparison,fitSecond),fitComparison.variant)
        if not shot.fitAllowed or shot.fitAlternativeVariant~=fitComparison.variant then setGate('FIT_TIMING_RESCUE_NO_LONGER_VALID');return end
    end
    if (shot.jumpBullet or shot.nativeCoverageJump) and (controller.passPlan.openComfort or controller.safety.enabled) then
        if not receiverReady(selected.player,receiver,os.clock(),fitComparison.arrival) or not receivePossible(fitComparison,receiver)
            or (current.head.Position-fitComparison.launchHead).Magnitude>.5 then setGate('JUMP_BULLET_COMPARISON_CHANGED');return end
        risk(fitComparison,receiver,defenders);coverage(fitComparison,receiver,defenders)
        if not controller.jumpBullet.assess(shot,controller.fit.alternatives(selected.player,receiver,defenders,os.clock(),fitComparison,nil,true)) then
            setGate(shot.jumpBulletReason);return
        end
    end
    if shot.safetyOverTop and shot.mode~='Bullet' then setGate('SAFETY_OVER_TOP'); return end
    if not throwable(shot) then setGate(shot.safetyRead and shot.safetyRead.High and shot.mode~='Bullet' and 'SAFETY_HIGH_BULLET_ONLY' or shot.planAllowed==false and shot.planReason or shot.powerAllowed==false and (shot.powerReason or 'BULLET_COMFORT_UNAVAILABLE') or 'DEFENDER_INTERCEPTION_RISK'); return end
    local _,receiverRoot=body(selected.player)
    if sequence.deep then
        local movement=receiverRoot and flat(receiverRoot.AssemblyLinearVelocity)
        if not movement or movement.Magnitude<CFG.MinMoveSpeed or movement.Unit:Dot(sequence.route)<=math.cos(math.pi/4) then
            setGate('RECEIVER_BROKE_BURN');return
        end
    end
    if not throwing or not auto or not ownsLock() or not teammate(selected.player) or not controller.receiverFilter.allowed(selected.player) or receiverMenu and receiverMenu.Visible then return end
    if shot.magTrial and not controller.mag.Allowed(selected.player) then setGate('MAG_TRUST_REVOKED');return end
    current,reason=ready()
    if not current or current.tool~=ball.tool or current.remote~=ball.remote then setGate(reason or 'POSSESSION_CHANGED'); return end
    if current.nativeThrow then setGate('ENGINE_MANUAL_THROW_IN_PROGRESS'); return end
    if controller.field.QBPast(current.root) then releaseChoice(); setGate('QB_PAST_LOS'); return end
    if current.model~=shot.qbModel or (current.head.Position-shot.launchHead).Magnitude>.5 then
        setGate('QB_LAUNCH_POSE_CHANGED_REPLAN');return
    end
    local unit=shot.velocity.Unit
    -- Use the same observed native four-argument packet as practice.
    -- No retry: FireServer acceptance does not confirm a throw or server state.
    local packet,packetReason=PelicanFF3.Packet(shot,false)
    if not packet then setGate(packetReason);return end
    usedTools[ball.tool]=possession.epoch; attempts=attempts+1
    pending={tool=ball.tool,model=ball.model,target=selected.player.Name,mode=shot.mode,at=now,outcome='REQUESTING',source='AUTO_QB',receipt=PelicanFF3.NewReceipt(ball,now)}
    lastAutoAttempt=pending
    classify(shot,selected.sample,defenders)
    local evidence=string.format('%s %s %s t=%.3f power=%.2f arrival=%.2f,%.2f,%.2f margin=%.2f lane=%.2f residual=%.2f',
        selected.player.Name,(shot.variant or shot.mode),shot.window,shot.time,shot.power,shot.arrival.X,shot.arrival.Y,shot.arrival.Z,
        shot.margin,shot.lane,shot.receiverResidual)
    local lastDecision={summary=evidence,actors={},release=string.format('risk=%s distanceYards=%.2f clearBurn=%s safetyOverTop=%s qbY=%.3f qbVy=%.3f jump=%s animation=%s; VISUAL_AFTER_REQUEST',riskPolicy.mode,shot.passYards,tostring(shot.clearBurn),tostring(shot.safetyOverTop),current.root.Position.Y,current.root.AssemblyLinearVelocity.Y,assistance.jumpStatus,animationStatus)}
    local function actor(name,s)
        return string.format('%s p=%.2f,%.2f,%.2f v=%.2f,%.2f,%.2f runSpeed=%.2f',
            name,s.p.X,s.p.Y,s.p.Z,s.v.X,s.v.Y,s.v.Z,runSpeed(s))
    end
    lastDecision.actors[1]=actor('WR',selected.sample)
    lastDecision.trajectory=string.format('origin=%.3f,%.3f,%.3f velocity=%.3f,%.3f,%.3f gravity=%.2f',shot.origin.X,shot.origin.Y,shot.origin.Z,shot.velocity.X,shot.velocity.Y,shot.velocity.Z,CFG.Gravity)
    lastDecision.inputs=string.format('referenceHead=%.3f,%.3f,%.3f sendHead=%.3f,%.3f,%.3f lead=%.3f,%.3f ping=%s nativeSolveAge=%.6f',
        shot.launchHead.X,shot.launchHead.Y,shot.launchHead.Z,current.head.Position.X,current.head.Position.Y,current.head.Position.Z,
        shot.appliedLead.X,shot.appliedLead.Y,tostring(shot.networkPing),os.clock()-shot.at)
    lastDecision.inputs=lastDecision.inputs..' nativeMode='..shot.nativeMode..' fitReason='..tostring(shot.fitReason)
        ..' fitCompared='..tostring(shot.fitAlternativeVariant)..' comparedTime='..tostring(shot.fitAlternativeTime)..' comparedDBETA='..tostring(shot.fitAlternativeDB)..' dbETA='..tostring(shot.defenderETA)
        ..' powerMethod='..shot.powerMethod..' requestedPower='..tostring(shot.requestedPower)..' powerAllowed='..tostring(shot.powerAllowed)
        ..' manualInput='..tostring(shot.nativeInput)..' inputKind='..shot.nativeInputKind
        ..' magTrial='..tostring(shot.magTrial)..' magExtraY='..tostring(shot.magExtraY)..' magTrustSource='..tostring(shot.magTrustSource)
        ..' actualAngle='..tostring(shot.actualAngle)..' angleReason='..tostring(shot.angleControl and shot.angleControl.reason)
    lastDecision.candidates={}
    for _,candidate in ipairs(candidateEvidence) do lastDecision.candidates[#lastDecision.candidates+1]=candidate end
    for i,d in ipairs(defenders) do lastDecision.actors[#lastDecision.actors+1]=actor('DB'..i..':'..clean(d.name),d) end
    decisionHistory[#decisionHistory+1]=lastDecision
    if #decisionHistory>6 then table.remove(decisionHistory,1) end
    if sequence and sequence.jumpObservedAt then
        sequence.jumpObservedDelay=os.clock()-sequence.jumpObservedAt;controller.jumpTiming.lastReleaseDelay=sequence.jumpObservedDelay
    end
    log('REQUEST',evidence)
    local ok,err=pcall(function()
        ball.remote:FireServer(table.unpack(packet,1,packet.n))
    end)
    local throwId=controller.history.Shot(shot,selected.player,selected.sample,ok and 'API_ACCEPTED_UNCONFIRMED' or 'AMBIGUOUS_NO_RETRY','AUTO_QB',defenders)
    pending.throwId=throwId
    if ok then
        local observed,why=pcall(controller.receiverEvidence.Begin,ball,selected.player,shot,throwId)
        if not observed then controller.receiverEvidence.Disable('CAPTURE_START_ERROR_DISABLED');log('RECEIVER_OBSERVER_ERROR',why) end
    end
    if ok then sent=sent+1; pending.outcome='API_ACCEPTED_UNCONFIRMED'; setGate('REQUEST_SENT_UNCONFIRMED')
    else
        ambiguous=ambiguous+1; pending.outcome='AMBIGUOUS_NO_RETRY'; fatalError=clean(err)
        log('REQUEST_ERROR',err); controller.Stop('REQUEST_AMBIGUOUS_NO_RETRY'); return
    end
    -- Visual playback starts after the packet. It never feeds back into native
    -- aim/lead/origin or introduces an animation/peak wait before release.
    local animationOK,animationError=pcall(visual.play,sequence and sequence.animation)
    if not animationOK then
        fatalError=clean(animationError);log('POST_REQUEST_ANIMATION_ERROR',animationError)
        controller.Stop('POST_REQUEST_ANIMATION_ERROR');return
    end
    preserve(false)
end
local function abortPreparedBurn(seq,reason)
    log('BURN_CANCEL',seq.player.Name..' '..reason..'; REPLAN_ALLOWED')
    cancelSequence(reason);releaseChoice();setGate(reason)
end
local function driveSequence(now)
    local seq=sequence
    if not seq then return end
    local ball,why=ready()
    if not profile or not profile.IsAlive() or not profile.StateCurrent() then
        cancelSequence('WAIT_REPLICATED_GAME_STATE');releaseChoice();setGate('WAIT_REPLICATED_GAME_STATE');return
    end
    if not ball or ball.nativeThrow or not throwing or not choice or choice.player~=seq.player
        or seq.model~=seq.player.Character or seq.qbModel~=ball.model or seq.hum~=ball.hum
        or seq.epoch~=possession.epoch or seq.tool~=ball.tool
        or not teammate(seq.player) or receiverMenu and receiverMenu.Visible then
        cancelSequence(why or 'RELEASE_CONTEXT_CHANGED'); return
    end
    if seq.deep then
        local _,root=body(seq.player)
        local velocity=root and flat(root.AssemblyLinearVelocity)
        if not velocity or velocity.Magnitude<CFG.MinMoveSpeed or velocity.Unit:Dot(seq.route)<=math.cos(math.pi/4) then
            abortPreparedBurn(seq,'RECEIVER_BROKE_BURN');return
        end
        requestJump(ball,now)
        if stopped or sequence~=seq then return end
    end
    if not controller.jumpTiming.Wait(seq,ball,now) then return end
    if not seq.animationStarted then seq.animation=visual.prepare(ball,now);seq.animationStarted=true end
    if stopped or sequence~=seq then return end
    local receiver,defenders,rejection=currentDefenders(seq.player,now)
    if not receiver or not defenders then cancelSequence(rejection or 'RECEIVER_OBSERVATION_LOST');setGate(rejection or 'RECEIVER_OBSERVATION_LOST');return end
    seq.selected.sample=receiver
    releaseNow(ball,seq.selected,defenders,now)
    if stopped or sequence~=seq then return end
    if usedTools[ball.tool]==possession.epoch then sequence=nil;lastSequenceOutcome='API_ACCEPTED_UNCONFIRMED'
    else
        local evidence=seq.blockEvidence
        rememberBlocked(seq.player,evidence and evidence.shot,gate,evidence)
        cancelSequence('FINAL_RELEASE_CHECK_BLOCKED');cancelJump('RELEASE_CANCELLED')
        opportunities[seq.player]=nil;shotCache[seq.player]=nil
    end
end
local function submit(ball,selected,defenders,now)
    local fastBurn=selected.shot.clearBurn==true
    local deep=deepThrow(selected.shot,ball.hum)
    if sequence and (sequence.player~=selected.player or sequence.model~=selected.player.Character
        or sequence.epoch~=possession.epoch or sequence.deep~=deep) then cancelSequence('TARGET_OR_TRAJECTORY_CHANGED') end
    if not sequence then
        local velocity=flat(selected.sample.v)
        sequence={player=selected.player,model=selected.player.Character,qbModel=ball.model,hum=ball.hum,tool=ball.tool,epoch=possession.epoch,
            selected=selected,fastBurn=fastBurn,deep=deep,route=velocity.Magnitude>0 and velocity.Unit or V(),checked=now,started=now}
        lastSequenceOutcome='PREPARING'
        log('PREPARE',selected.player.Name..' '..(deep and (controller.jumpTiming.delay>0 and 'DEEP_JUMP_SHORT_OFFSET' or 'DEEP_JUMP_IMMEDIATE') or 'SHORT_IMMEDIATE'))
    else sequence.selected=selected end
    driveSequence(now)
end

do
    local r=controller.reactivity
    local function hint(hum)
        local v=hum.MoveDirection
        if vector(v) and v.Magnitude>.1 and v.Magnitude<=1.1 then return flat(v) end
    end
    function r.Capture(receivers,defenders,now)
        if not r.enabled then return end
        local watch={at=now,epoch=possession.epoch,generation=lines.generation,team=me.Team}
        local seen={}
        local function add(s,defender)
            if s and s.root and s.hum and not seen[s.model] then
                seen[s.model]=true;watch[#watch+1]={player=Players:GetPlayerFromCharacter(s.model),model=s.model,root=s.root,hum=s.hum,p=s.p,v=s.v,hint=hint(s.hum),defender=defender}
            end
        end
        for _,candidate in ipairs(receivers) do if choice and candidate.player==choice.player then add(candidate.sample,false);break end end
        for _,candidate in ipairs(receivers) do if #watch>=2 then break end;add(candidate.sample,false) end
        local receiverCount=#watch
        for _,d in ipairs(defenders) do
            if choice and choice.shot and (d==choice.shot.marginActor or d==choice.shot.laneActor) then add(d,true) end
        end
        for _,d in ipairs(defenders) do if #watch-receiverCount>=6 then break end;add(d,true) end
        r.watch=watch;r.status='BOUNDED_MOTION_WATCH'
    end
    function r.Wake(now)
        local w=r.watch
        if not r.enabled or now<r.nextAt or stopped or not auto or not throwing or sequence or pending
            or not w or now-w.at>CFG.CacheAge or w.epoch~=possession.epoch or w.generation~=lines.generation or w.team~=me.Team then return false end
        r.nextAt=now+.05;r.checks=r.checks+1
        for _,s in ipairs(w) do
            if not s.player or s.player.Character~=s.model or s.player.Neutral or not s.player.Team
                or (s.player.Team~=w.team)~=s.defender or not s.root.Parent or s.root.Parent~=s.model or s.hum.Parent~=s.model then r.watch=nil;return false end
            local p,v=s.root.Position,s.root.AssemblyLinearVelocity
            local move=hint(s.hum)
            local hintChange=move and (not s.hint or (move-s.hint).Magnitude>.25)
            -- MoveDirection is an optional observed hint, not verified remote
            -- input. It can request a regrade, never change native aim/safety.
            if hintChange then r.motionHints=r.motionHints+1 end
            if vector(p) and vector(v) and (hintChange or flat(v-s.v).Magnitude>=CFG.MinMoveSpeed
                or s.defender and flat(p-s.p).Magnitude>=.5) then
                r.wakes=r.wakes+1;return true
            end
        end
        return false
    end
end
local function tick(now,cachedOnly)
    if stopped or inTick then return end
    if now-lastTick>=CFG.Interval then cachedOnly=false;lastTick=now
    elseif not cachedOnly then return end
    inTick=true
    if cachedOnly then controller.reactivity.cachedPasses=controller.reactivity.cachedPasses+1 end
    local begun=os.clock()
    local ok,err=pcall(function()
        if not cachedOnly then controller.comeback.snapshot=false end
        if context.IsCancelled and context.IsCancelled() then controller.Stop('CANCELLED'); return end
        scanLines()
        -- Field context exists for every role. Discover/refresh it before any
        -- Yuna, active-play, equipped-ball, or already-attempted return below.
        if not cachedOnly then assistance.guidePending=nil;assistance.guideDirty=true end
        local lineReady=readLines(now)
        if not initialFieldDiscovered and (lineReady or lines.initialComplete and groundReason()=='ACCEPTED') then
            initialFieldDiscovered=true
        end
        if renderReceivers and receiverMenu and receiverMenu.Visible then renderReceivers(now) end
        if profile and (not profile.IsAlive() or not profile.StateCurrent()) then
            releaseChoice(); profile=nil; nextDiscovery=0; log('PROFILE','Disconnected; rediscovering')
        end
        if not profile and now>=nextDiscovery then
            nextDiscovery=now+CFG.DiscoveryInterval
            local why; profile,why=discover()
            if not profile then resetFieldWait(); setGate(why); return end
            log('PROFILE','Pelican-owned solver and observed replicated state ready')
        end
        -- A continuous equipped/throwable possession permits exactly one request.
        -- A later authoritative play transition or actual change of equipped
        -- ball/character permits a new attempt, including reuse of the same Tool.
        observePossession(now)
        local ball,why=ready()
        if not ball then resetFieldWait(); releaseChoice(); setGate(why); return end
        if not refreshNativeInputs() then resetFieldWait(); releaseChoice(); setGate('ENGINE_LEAD_CHANGED'); return end
        if ball.nativeThrow and usedTools[ball.tool]~=possession.epoch then
            usedTools[ball.tool]=possession.epoch
            pending={tool=ball.tool,model=ball.model,target=choice and choice.player.Name or 'NATIVE',
                mode=choice and choice.shot.mode or 'NATIVE',at=now,outcome='ENGINE_MANUAL_THROW_UNCONFIRMED',source='ENGINE_ANIMATION_OBSERVED; REQUEST_NOT_PROVEN'}
            log('MANUAL','Native Throw animation owns this possession; no competing AUTO request')
        end
        if pending and usedTools[ball.tool]==possession.epoch then
            resetFieldWait()
            setGate(pending.outcome=='ENGINE_MANUAL_THROW_UNCONFIRMED' and pending.outcome
                or pending.outcome=='AMBIGUOUS_NO_RETRY' and 'REQUEST_AMBIGUOUS_NO_RETRY'
                or pending.receipt and pending.receipt.State or 'REQUEST_SENT_UNCONFIRMED')
            -- Do not keep a lock invisibly after a rejected/unknown request.
            if now-pending.at>1 then releaseChoice() end
            return
        end
        if lease and not ownsLock() then resetFieldWait(); releaseChoice(); setGate('EXTERNAL_ENGINE_LOCK_EDIT'); return end
        if profile.q.Locked and not lease then resetFieldWait(); setGate('USER_ENGINE_LOCK_ACTIVE'); return end
        if not lineReady and receiverMenu and receiverMenu.Visible then
            resetFieldWait(); releaseChoice(); setGate('RECEIVER_MENU_OPEN'); return
        end
        if not lineReady then
            -- Readiness above requires Yuna enabled, a live throwable play,
            -- local equipped ball, and no native/manual request owning the play.
            -- Pregame, missing Yuna/ball, dead plays and AUTO OFF never consume
            -- this timer. Each new possession starts with the full allowance.
            fieldWaitSince=fieldWaitSince or now
            fieldWaitSeconds=math.max(0,now-fieldWaitSince)
            if fieldWaitSeconds>=CFG.FieldDiscoverySeconds then
                fatalError=clean('Field readiness timeout during throwable QB possession; status='..lines.status
                    ..'; ground='..groundReason()..'; scanComplete='..tostring(lines.initialComplete==true))
                log('FIELD_DISCOVERY_ERROR',fatalError); controller.Stop('FIELD_DISCOVERY_TIMEOUT'); return
            end
            releaseChoice(); setGate(lines.status); return
        end
        resetFieldWait()
        if possession.lineGeneration~=lines.generation then
            possession.lineGeneration=lines.generation; possession.since=now; releaseChoice()
        end
        if controller.field.QBPast(ball.root) then releaseChoice(); setGate('QB_PAST_LOS'); return end
        local roster=Players:GetPlayers()
        if #roster>CFG.MaxRoster then releaseChoice(); setGate('ROSTER_LIMIT'); return end
        local receivers,defenders,seenRoster={},{},{}
        receiverRejects={};receiverRejectAt=now
        local observationMissing=false
        for _,player in ipairs(roster) do
            seenRoster[player]=true
            if player~=me and not player.Neutral and player.Team and body(player) then
                local s=sample(player,now)
                if not s or s.n<2 then
                    if player.Team~=me.Team then observationMissing=true end
                    receiverRejects[player.Name]='MOVEMENT_UNVERIFIED'; opportunities[player]=nil; shotCache[player]=nil
                elseif player.Team==me.Team then
                    local eligible,rejection=receiverReady(player,s,now)
                    -- The qualified native lock accepts a teammate independently
                    -- of cursor/camera position. Read the field, not just the view.
                    if eligible then
                        local estimate=math.max(.05,flat(s.p-ball.head.Position).Magnitude/95)
                        receivers[#receivers+1]={player=player,sample=s,estimate=estimate,rank=0}
                    else receiverRejects[player.Name]=rejection; opportunities[player]=nil; shotCache[player]=nil end
                elseif player.Team~=me.Team then defenders[#defenders+1]=s end
            end
        end
        for player in pairs(samples) do if not seenRoster[player] then samples[player]=nil; opportunities[player]=nil; shotCache[player]=nil end end
        if not cachedOnly then controller.reactivity.Capture(receivers,defenders,now) end
        if receiverMenu and receiverMenu.Visible then releaseChoice(); setGate('RECEIVER_MENU_OPEN'); return end
        if observationMissing then holdManual(fallbackReceiver(receivers),'MANUAL_LOCK_WAIT_DEFENDER_OBSERVATIONS'); return end
        if controller.comeback.enabled and auto and throwing then
            local models={};for _,r in ipairs(receivers) do models[r.player]=r.sample.model end
            controller.comeback.snapshot={at=now,receivers=receivers,defenders=defenders,models=models,
                epoch=possession.epoch,team=me.Team,generation=lines.generation,tool=ball.tool,model=ball.model}
        end
        for _,r in ipairs(receivers) do
            local separation=45
            for _,d in ipairs(defenders) do separation=math.min(separation,flat(predict(r.sample,r.estimate)-predict(d,r.estimate)).Magnitude) end
            r.rank=separation-r.estimate*3
            r.burnLook=lines.forward~=nil and flat(r.sample.v):Dot(lines.forward)>0 and not safetyAhead(r.sample,defenders,r.estimate)
        end
        table.sort(receivers,function(a,b) if a.burnLook~=b.burnLook then return a.burnLook end; if a.estimate~=b.estimate then return a.estimate<b.estimate end; if a.rank==b.rank then return a.player.Name<b.player.Name end; return a.rank>b.rank end)
        if #receivers==0 then releaseChoice();setGate(controller.receiverFilter.mode=='FRIENDS' and 'WAIT_ELIGIBLE_FRIEND_RECEIVER' or 'NO_ACTIVE_DOWNFIELD_RECEIVER');return end
        local indices={}
        if not cachedOnly then
            planRound=planRound+1
            local incumbent
            if choice then for i,r in ipairs(receivers) do if r.player==choice.player then incumbent=i; break end end end
            indices={incumbent or 1}
            if #receivers>1 then
                -- Keep refreshing the lock, but do not spend every other
                -- challenger slot on the rank leader. Revisit the least
                -- recently planned eligible character; native mode rotation
                -- still advances only when evaluate actually attempts it.
                local oldest=-1
                for i,r in ipairs(receivers) do
                    if i~=indices[1] then
                        local cache=shotCache[r.player]
                        local at=cache and cache.model==r.sample.model and cache.epoch==possession.epoch
                            and cache.generation==lines.generation and cache.plannedAt or -math.huge
                        if not indices[2] or at<oldest then indices[2]=i;oldest=at end
                    end
                end
            end
        end
        local best=evaluate(receivers,indices,defenders,now)
        if stopped then return end
        if cachedOnly and (not best or not throwable(best.shot)) then return end
        if not best then holdManual(fallbackReceiver(receivers),'MANUAL_LOCK_NO_VALID_AUTO_TRAJECTORY'); return end
        local previous=choice
        local stable=previous and previous.player==best.player and previous.model==best.player.Character
        best.since=stable and choice.since or now; best.model=best.player.Character
        choice=best
        -- The last candidate may differ from the winner; settle the actual shared
        -- native lock and final preview on the winner before any release.
        local final,failed,failure
        if best.shot.mode=='Fit' or (best.shot.jumpBullet or best.shot.nativeCoverageJump) and (controller.passPlan.openComfort or controller.safety.enabled) then
            -- Reserve final calls for the candidate and fresh counterfactuals
            -- (three for a league layer-window Fit). Avoid a redundant preview.
            if lock(best.player) then final=best.shot else failed='ENGINE_LOCK_BUSY' end
        else final,failed,failure=solve(best.player,best.shot.variant or best.shot.mode) end
        if not final then
            if shotCache[best.player] then shotCache[best.player].shots[best.shot.variant or best.shot.mode]=nil end
            receiverRejects[best.player.Name..'/'..(best.shot.variant or best.shot.mode)]=failed
            opportunities[best.player]=nil; holdManual(best,'MANUAL_LOCK_'..failed,
                {stage='WINNER_SOLVE_FAILED',mode=best.shot.mode,variant=best.shot.variant,failure=failure}); return end
        best.shot=final;final.releaseBlocked=false
        if shotCache[best.player] then shotCache[best.player].shots[final.variant or final.mode]=best.shot end
        local eligible,rejection=receiverReady(best.player,best.sample,now,final.arrival)
        if not eligible then holdManual(best,'MANUAL_LOCK_'..rejection); return end
        eligible,rejection=receivePossible(best.shot,best.sample)
        if not eligible then shotCache[best.player]=nil; opportunities[best.player]=nil; holdManual(best,'MANUAL_LOCK_'..rejection); return end
        risk(best.shot,best.sample,defenders); coverage(best.shot,best.sample,defenders)
        if best.shot.mode=='Fit' then controller.fit.assess(best.shot,controller.fit.alternatives(best.player,best.sample,defenders,now)) end
        if best.shot.jumpBullet or best.shot.nativeCoverageJump then controller.jumpBullet.assess(best.shot,controller.fit.alternatives(best.player,best.sample,defenders,now,nil,nil,true)) end
        if not throwable(best.shot) then
            opportunities[best.player]=nil; holdManual(best,best.shot.safetyRead and best.shot.safetyRead.High and best.shot.mode~='Bullet' and 'SAFETY_HIGH_BULLET_ONLY' or best.shot.planAllowed==false and best.shot.planReason or best.shot.powerAllowed==false and (best.shot.powerReason or 'BULLET_COMFORT_UNAVAILABLE') or 'MANUAL_LOCK_COVERED')
            assistance.guidePending={r=best,ball=ball,defenders=defenders};return
        end
        best.manualOnly=false
        classify(best.shot,best.sample,defenders)
        if not stable then log('SELECT',best.player.Name..' '..best.shot.mode) end
        if not throwing then setGate('SELECT_ONLY'); return end
        if receiverMenu and receiverMenu.Visible then setGate('RECEIVER_MENU_OPEN'); return end
        if controller.jumpTiming.delay>0 and assistance.jumpFailedEpoch==possession.epoch and deepThrow(best.shot,ball.hum) and not controller.jumpTiming.last then
            holdManual(best,'JUMP_TAKEOFF_NOT_OBSERVED');return
        end
        submit(ball,best,defenders,now)
    end)
    inTick=false
    maxTick=math.max(maxTick,os.clock()-begun)
    if not ok then
        fatalError=clean(err); log('TICK_ERROR',err); controller.Stop('RUNTIME_ERROR'); return
    end
    if not stopped and now>=nextSave then nextSave=now+10; preserve(false) end
end
local function connect(signal,fn)
    local connection=signal:Connect(fn); connections[#connections+1]=connection; return connection
end
local function button(text,x,width,y)
    local b=Instance.new('TextButton'); b.Size=UDim2.fromOffset(width,22)
    b.Position=UDim2.new(1,x,0,y or 62); b.Text=text; b.TextSize=10; b.Font=Enum.Font.GothamMedium
    b.BackgroundColor3=Color3.fromRGB(28,37,34); b.BackgroundTransparency=.2; b.TextColor3=Color3.new(1,1,1)
    b.ClipsDescendants=true
    if Enum.TextTruncate then b.TextTruncate=Enum.TextTruncate.AtEnd end
    b.Parent=gui; return b
end
local nativeUI
local built,buildError=pcall(function()
    gui=Instance.new('ScreenGui'); gui.Name=VERSION; gui.ResetOnSpawn=false; gui.DisplayOrder=1000; gui.Parent=pg
    status=button('PELICAN READY',-166,138)
    assistance.guideUI=Instance.new('Frame');assistance.guideUI.Name='RunGuide';assistance.guideUI.Size=UDim2.new(1,0,1,0)
    assistance.guideUI.Position=UDim2.fromOffset(0,0);assistance.guideUI.BackgroundTransparency=1;assistance.guideUI.Visible=false
    assistance.guideUI.Active=false;assistance.guideUI.Parent=gui
    assistance.guideSegments={}
    for _,name in ipairs({'Shaft','LeftWing','RightWing'}) do
        local segment=Instance.new('Frame');segment.Name=name;segment.AnchorPoint=Vector2.new(.5,.5)
        segment.BorderSizePixel=0;segment.BackgroundColor3=Color3.fromRGB(125,230,190);segment.BackgroundTransparency=.15
        segment.Active=false;segment.Parent=assistance.guideUI;assistance.guideSegments[#assistance.guideSegments+1]=segment
    end
    local kill=button('X',-26,22); kill.BackgroundColor3=Color3.fromRGB(195,40,40)
    local stopButton=button('STOP',-406,54,62);stopButton.Name='StopSession';stopButton.BackgroundColor3=Color3.fromRGB(155,45,50)
    connect(stopButton.Activated,function()
        if type(context.RequestStop)=='function' then context.RequestStop('USER_END') else controller.Stop('USER_END') end
    end)
    autoButton=button('AUTO ON',-166,58,87); throwButton=button('THR ON',-105,51,87); copyButton=button('COPY',-51,47,87)
    receiverButton=button('WR LIST',-166,106,112); receiverButton.Name='Receivers'
    riskButton=button(riskPolicy.mode,-58,54,112);riskButton.Name='RiskMode'
    local missButton=button('MISS',-166,90,137);missButton.Name='MissFeedback'
    local badButton=button('BAD THROW',-70,90,137);badButton.Name='BadThrowFeedback'
    connect(missButton.Activated,function() missButton.Text=controller.MarkThrow('MISS') and 'MISS SAVED' or 'NO AUTO THROW' end)
    connect(badButton.Activated,function() badButton.Text=controller.MarkThrow('BAD_THROW') and 'BAD THROW SAVED' or 'NO AUTO THROW' end)
    controller.comeback.button=button(controller.comeback.enabled and 'CB ON' or 'CB OFF',-226,54,87)
    controller.comeback.button.Name='ComebackChat';controller.comeback.button.Visible=false
    connect(controller.comeback.button.Activated,function() controller.SetComebackChat(not controller.comeback.enabled) end)
    controller.receiverFilter.button=button(controller.receiverFilter.mode,-286,54,87);controller.receiverFilter.button.Name='ReceiverFilter';controller.receiverFilter.button.Visible=false
    connect(controller.receiverFilter.button.Activated,function()
        controller.SetReceiverFilter(controller.receiverFilter.mode=='ANY' and 'FRIENDS' or 'ANY')
    end)
    controller.passPlan.button=button(controller.passPlan.mode,-286,54,112);controller.passPlan.button.Name='PassPlan';controller.passPlan.button.Visible=false
    controller.mag.button=button(controller.mag.enabled and 'MAG TEST' or 'MAG OFF',-166,72,137);controller.mag.button.Name='MagTrial';controller.mag.button.Visible=false
    connect(controller.mag.button.Activated,function() controller.SetMagTrial(not controller.mag.enabled) end)
    controller.angle.button=button(controller.angle.enabled and 'ARC AUTO' or 'ARC OLD',-92,88,137);controller.angle.button.Name='AdaptiveAngle';controller.angle.button.Visible=false
    connect(controller.angle.button.Activated,function() controller.SetAdaptiveAngle(not controller.angle.enabled) end)
    connect(controller.passPlan.button.Activated,function()
        local mode=controller.passPlan.mode
        controller.SetPassPlan(mode=='NORMAL' and 'DEEP' or mode=='DEEP' and 'SHORT' or 'NORMAL')
    end)
    controller.jumpBullet.button=button(controller.jumpBullet.enabled and 'JB ON' or 'JB OFF',-226,54,112)
    controller.history.button=button('DATA',-226,54,137);controller.history.button.Name='History';controller.history.button.Visible=false
    controller.receiverEvidence.button=button('LEADS',-286,54,137);controller.receiverEvidence.button.Visible=false
    controller.receiverEvidence.panel=Instance.new('TextLabel');controller.receiverEvidence.panel.Name='LeadEvidence'
    controller.receiverEvidence.panel.Size=UDim2.fromOffset(282,139);controller.receiverEvidence.panel.Position=UDim2.new(1,-286,0,162)
    controller.receiverEvidence.panel.BackgroundColor3=Color3.fromRGB(24,30,28);controller.receiverEvidence.panel.TextColor3=Color3.new(1,1,1)
    controller.receiverEvidence.panel.Font=Enum.Font.Code;controller.receiverEvidence.panel.TextSize=10;controller.receiverEvidence.panel.TextXAlignment=Enum.TextXAlignment.Left
    controller.receiverEvidence.panel.Parent=gui;controller.receiverEvidence.panel.Visible=false
    connect(controller.receiverEvidence.button.Activated,function()
        controller.receiverEvidence.panel.Visible=not controller.receiverEvidence.panel.Visible
        if controller.receiverEvidence.panel.Visible and receiverMenu then receiverMenu.Visible=false end
        controller.receiverEvidence.RefreshAdvice(true);controller.receiverEvidence.nextPaintAt=0;controller.receiverEvidence.Paint()
    end)
    connect(controller.history.button.Activated,function()
        local ok,result=controller.history.Export();controller.history.button.Text=ok and 'COPIED' or 'FAIL';log('HISTORY_COPY',result)
    end)
    controller.jumpBullet.button.Name='JumpBullet';controller.jumpBullet.button.Visible=false
    if controller.nativeJump.supported then
        controller.nativeJump.button=controller.jumpBullet.button;controller.nativeJump.button.Name='NativeJump'
        controller.nativeJump.button.Text=controller.nativeJump.enabled and 'JUMP ON' or 'JUMP OFF'
    end
    connect(controller.jumpBullet.button.Activated,function()
        if controller.nativeJump.supported then controller.SetNativeJump(not controller.nativeJump.enabled)
        else controller.SetJumpBullet(not controller.jumpBullet.enabled) end
    end)
    connect(riskButton.Activated,function()
        controller.SetRiskMode(riskPolicy.mode=='MOD' and 'TRUST' or 'MOD')
    end)
    awayButton=button('AWAY',-226,54,62);awayButton.Name='ThrowAway'
    connect(awayButton.Activated,controller.ThrowAway)
    controller.league.screenButton=button('SCREEN',-226,54,62);controller.league.screenButton.Name='Screen';controller.league.screenButton.Visible=false
    controller.league.profileButton=button(controller.league.requested,-346,54,87);controller.league.profileButton.Name='PlayProfile';controller.league.profileButton.Visible=false
    connect(controller.league.profileButton.Activated,function()
        controller.league.UI(controller.SetProfile,controller.league.mode=='LEAGUE' and 'CASUAL' or 'LEAGUE','USER')
    end)
    receiverMenu=Instance.new('Frame'); receiverMenu.Name='ReceiverList'; receiverMenu.Size=UDim2.fromOffset(162,134)
    receiverMenu.Position=UDim2.new(1,-166,0,137); receiverMenu.BackgroundColor3=Color3.fromRGB(24,30,28); receiverMenu.Parent=gui
    local title=Instance.new('TextLabel'); title.Name='Title'; title.Size=UDim2.fromOffset(158,22); title.Position=UDim2.fromOffset(2,0)
    controller.league.menuTitle=title
    title.Text='Tap: normal > block > trust'; title.TextSize=10; title.TextColor3=Color3.new(1,1,1); title.BackgroundTransparency=1; title.Parent=receiverMenu
    local rows,rowPlayers={},{}; local page=1; local lastRender=-math.huge
    for i=1,3 do
        local index=i; local row=button('',0,158,0); row.Name='Receiver'..i; row.Parent=receiverMenu
        row.Position=UDim2.fromOffset(2,22+(i-1)*28); row.Size=UDim2.fromOffset(158,28); rows[i]=row
        connect(row.Activated,function()
            local p=rowPlayers[index]
            if p then
                if controller.league.menuScreen then
                    if controller.league.screen and controller.league.screen.player==p then controller.league.ClearScreen('USER_CANCEL');receiverMenu.Visible=false
                    else controller.league.UI(controller.SelectScreen,p) end
                else
                    local state=controller.GetReceiverState(p)
                    controller.SetReceiverState(p,state=='NORMAL' and 'BLOCKED' or state=='BLOCKED' and 'TRUSTED' or 'NORMAL')
                end
            end
        end)
    end
    local prev,nextPage=button('<',0,28,0),button('>',0,28,0)
    prev.Name='Previous'; nextPage.Name='Next'; prev.Parent=receiverMenu; nextPage.Parent=receiverMenu
    prev.Position=UDim2.fromOffset(2,108); nextPage.Position=UDim2.fromOffset(132,108)
    local pageLabel=Instance.new('TextLabel'); pageLabel.Name='Page'; pageLabel.Size=UDim2.fromOffset(100,22)
    pageLabel.Position=UDim2.fromOffset(31,108); pageLabel.TextSize=10; pageLabel.TextColor3=Color3.new(1,1,1); pageLabel.BackgroundTransparency=1; pageLabel.Parent=receiverMenu
    renderReceivers=function(now)
        if stopped or now and now-lastRender<.5 then return end
        lastRender=now or os.clock()
        local list={}
        for _,p in ipairs(Players:GetPlayers()) do
            if p~=me and me.Team and not p.Neutral and p.Team==me.Team then list[#list+1]=p end
        end
        table.sort(list,function(a,b) return a.Name<b.Name end)
        local pages=math.max(1,math.ceil(#list/3)); page=clamp(page,1,pages)
        for i,row in ipairs(rows) do
            local p=list[(page-1)*3+i]; rowPlayers[i]=p; row.Visible=p~=nil
            if p then
                local state=controller.GetReceiverState(p)
                local mark
                if controller.league.menuScreen then mark=controller.league.screen and controller.league.screen.player==p and '[S]' or state=='BLOCKED' and '[X]' or '[ ]'
                else mark=state=='BLOCKED' and '[X]' or state=='TRUSTED' and '[T]' or controller.mag.Source(p,false)=='FRIEND' and '[F]' or '[ ]' end
                row.Text=mark..' @'..p.Name
            end
        end
        pageLabel.Text=#list==0 and 'No teammates' or tostring(page)..' / '..pages
        prev.Visible=pages>1; nextPage.Visible=pages>1
    end
    connect(prev.Activated,function() page=math.max(1,page-1); renderReceivers() end)
    connect(nextPage.Activated,function() page=page+1; renderReceivers() end)
    connect(receiverButton.Activated,function()
        controller.league.menuScreen=false;title.Text='Tap: normal > block > trust'
        receiverMenu.Visible=not receiverMenu.Visible;if receiverMenu.Visible then controller.receiverEvidence.panel.Visible=false end; if cancelSequence then cancelSequence('RECEIVER_MENU') end;clearGuide();cancelJump('RECEIVER_MENU'); clearWindows(); if choice then choice.openSince=nil end
        if receiverMenu.Visible then renderReceivers() end
    end)
    autoButton.Visible=false; throwButton.Visible=false; copyButton.Visible=false; receiverButton.Visible=false;riskButton.Visible=false; receiverMenu.Visible=false
    controller.league.Paint=function()
        local league=controller.league.mode=='LEAGUE'
        autoButton.Visible=expanded;throwButton.Visible=expanded;copyButton.Visible=expanded;riskButton.Visible=expanded
        receiverButton.Visible=expanded and not league;awayButton.Visible=not league
        controller.league.screenButton.Visible=league;controller.league.profileButton.Visible=expanded
        controller.league.profileButton.Text=controller.league.requested=='AUTO' and 'AUTO' or controller.league.mode
        controller.league.profileButton.Position=league and UDim2.new(1,-166,0,112) or UDim2.new(1,-346,0,87)
        controller.league.profileButton.Size=UDim2.fromOffset(league and 106 or 54,22)
        for _,b in ipairs({controller.comeback.button,controller.jumpBullet.button,controller.mag.button,controller.angle.button,
            controller.history.button,controller.receiverEvidence.button,controller.passPlan.button,controller.receiverFilter.button}) do b.Visible=expanded and not league end
        controller.receiverFilter.button.Text=controller.receiverFilter.mode;controller.passPlan.button.Text=controller.passPlan.mode
        controller.comeback.button.Text=controller.comeback.enabled and 'CB ON' or 'CB OFF';controller.mag.button.Text=controller.mag.enabled and 'MAG TEST' or 'MAG OFF'
        if not expanded or league then controller.receiverEvidence.panel.Visible=false end
        if not expanded then if receiverMenu.Visible and choice then choice.openSince=nil end;receiverMenu.Visible=false end
    end
    connect(status.Activated,function() expanded=not expanded;controller.league.Paint() end)
    connect(controller.league.screenButton.Activated,function()
        if controller.league.mode~='LEAGUE' then return end
        releaseChoice();controller.league.menuScreen=true;title.Text='Screen: this possession only'
        receiverMenu.Visible=not receiverMenu.Visible;controller.receiverEvidence.panel.Visible=false
        if receiverMenu.Visible then renderReceivers() end
    end)
    controller.EngineControls={}
    local function settingBox(name,text,callback)
        local box=Instance.new('TextBox');box.Name=name;box.Text=text;box.PlaceholderText=name;box.ClearTextOnFocus=false
        box.Size=UDim2.fromOffset(150,30);box.TextSize=13;box.TextColor3=Color3.new(1,1,1);box.BackgroundColor3=Color3.fromRGB(28,37,34)
        box.Visible=expanded;box.Parent=gui;controller.EngineControls[#controller.EngineControls+1]=box
        connect(box.FocusLost,function() callback(box);clearWindows();releaseChoice() end)
        return box
    end
    local engine=controller.Engine
    local calculation=button('CALC '..engine.q.ManualType,-400,150,162);calculation.Name='EngineCalculation';calculation.Visible=expanded
    controller.EngineControls[#controller.EngineControls+1]=calculation
    connect(calculation.Activated,function()
        engine.Set('ManualType',engine.q.ManualType=='Power' and 'Angle' or 'Power');calculation.Text='CALC '..engine.q.ManualType
        releaseChoice();clearWindows()
    end)
    settingBox('Power',tostring(engine.q.Power),function(box) engine.Set('Power',tonumber(box.Text));box.Text=tostring(engine.q.Power) end)
    settingBox('Angle',tostring(engine.q.Angle),function(box) engine.Set('Angle',tonumber(box.Text));box.Text=tostring(engine.q.Angle) end)
    local leadModes={'Bullet','Fit','Dime','Jump','Dive'};local leadIndex=1
    local leadButton=button('LEAD Bullet',-400,150,192);leadButton.Name='LeadMode';leadButton.Visible=expanded
    controller.EngineControls[#controller.EngineControls+1]=leadButton
    local xBox,yBox
    local function saveLead()
        local mode=leadModes[leadIndex];engine.SetLead(mode,tonumber(xBox.Text),tonumber(yBox.Text))
        xBox.Text=tostring(engine.leads[mode].X);yBox.Text=tostring(engine.leads[mode].Y)
    end
    xBox=settingBox('Lead X',tostring(engine.leads.Bullet.X),saveLead)
    yBox=settingBox('Lead Y',tostring(engine.leads.Bullet.Y),saveLead)
    connect(leadButton.Activated,function()
        leadIndex=leadIndex%#leadModes+1;local mode=leadModes[leadIndex];leadButton.Text='LEAD '..mode
        xBox.Text=tostring(engine.leads[mode].X);yBox.Text=tostring(engine.leads[mode].Y)
    end)
    local paint = controller.league.Paint
    controller.league.Paint = function() paint();for _,control in ipairs(controller.EngineControls) do control.Visible=expanded end;if nativeUI then nativeUI.Refresh() end end
    expanded = PelicanUI.Detect(Input, context.UI and context.UI.Platform).Mode == 'Desktop'
    controller.SetProfile(controller.league.requested,'INITIAL_PROFILE')
    connect(autoButton.Activated,function() controller.SetAuto(not auto) end)
    connect(throwButton.Activated,function() controller.SetThrow(not throwing) end)
    connect(copyButton.Activated,function() preserve(true); copyButton.Text=copyResult=='API_ACCEPTED' and 'SENT' or 'FAIL' end)
    kill.Name='Reload'; kill.Text='RELOAD'
    connect(kill.Activated,function()
        if type(context.RequestReload)=='function' then context.RequestReload()
        else log('RELOAD_UNAVAILABLE','Start through the repository loader');setGate('RELOAD_REQUIRES_LOADER');preserve(true) end
    end)
    local stop=Instance.new('BindableEvent'); stop.Name='Stop'; stop.Parent=gui; connect(stop.Event,function() controller.Stop('EXTERNAL_STOP') end)
    if me.OnTeleport then connect(me.OnTeleport,function(state)
        local value=tostring(state)
        if value:find('Started',1,true) or value:find('InProgress',1,true) then controller.Stop('TELEPORT')
        else preserve(true) end
    end) end
    nativeUI = PelicanUI.Attach(controller, gui, {Context = context, Title = 'FF3 Auto QB', Keys = {F8 = function() preserve(true) end, F6 = function() if context.RequestReload then context.RequestReload() end end}, Hint = 'PgUp: hide/show  |  F8: copy  |  F6: reload'})
    controller.UI = nativeUI
    connect(Input.InputBegan,function(input,processed)
        if processed or Input:GetFocusedTextBox() then return end
        if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch or input.KeyCode==Enum.KeyCode.ButtonR2 then
            if pending and pending.receipt then pending.receipt.ManualInput=true end
            controller.manualInput.untilAt=os.clock()+.35
            releaseChoice()
        end
    end)
    connect(workspace.DescendantAdded,onLineAdded)
    connect(pg.DescendantAdded,onLineAdded)
    if core and core.DescendantAdded then connect(core.DescendantAdded,onLineAdded) end
    connect(Run.Heartbeat,function()
        if stopped then return end
        local now=os.clock(); frameCalls=0;motionFrame=motionFrame+1
        local ok,err=pcall(function()
            -- Flight observation must survive replaced/missing play state.
            if pending and pending.receipt then pending.outcome=PelicanFF3.ObserveReceipt(pending.receipt,now) end
            controller.league.Update(now);controller.jumpTiming.Observe(now);updateJump(now);driveSequence(now)
        end)
        if not ok then fatalError=clean(err); log('RELEASE_ERROR',err); controller.Stop('RELEASE_SEQUENCE_ERROR'); return end
        local wakeOK,wake=pcall(controller.reactivity.Wake,now)
        if not wakeOK then fatalError=clean(wake);log('MOTION_WATCH_ERROR',wake);controller.Stop('MOTION_WATCH_ERROR');return end
        tick(now,wake)
        if stopped then return end
        -- Release work above always gets priority over advisory forecasting.
        local guideOK,guideError=pcall(function()
            if assistance.guideDirty then
                assistance.guideDirty=false;local data=assistance.guidePending;forecastGuide(data,os.clock())
            end
            updateJump(os.clock());drawGuide(os.clock())
        end)
        if not guideOK then fatalError=clean(guideError);log('GUIDE_ERROR',guideError);controller.Stop('GUIDE_RUNTIME_ERROR');return end
        local friendOK,friendError=pcall(controller.receiverFilter.update,os.clock())
        if not friendOK then fatalError=clean(friendError);log('FRIEND_FILTER_ERROR',friendError);controller.Stop('FRIEND_FILTER_RUNTIME_ERROR');return end
        local chatOK,chatError=pcall(controller.comeback.update,os.clock())
        if not chatOK then fatalError=clean(chatError);log('COMEBACK_ERROR',chatError);controller.Stop('COMEBACK_RUNTIME_ERROR_NO_RETRY');return end
        local captureAt=os.clock()
        local observed,observeError=pcall(controller.receiverEvidence.Update,captureAt)
        controller.receiverEvidence.maxSeconds=math.max(controller.receiverEvidence.maxSeconds,os.clock()-captureAt)
        if not observed then controller.receiverEvidence.Disable('CAPTURE_ERROR_DISABLED');log('RECEIVER_OBSERVER_ERROR',observeError) end
        controller.history.Update(os.clock())
        maxHeartbeat=math.max(maxHeartbeat,os.clock()-now)
    end)
end)
if not built then controller.Stop('STARTUP_ERROR'); error(buildError) end
log('START','MOD/TRUST; '..(controller.jumpTiming.delay>0 and 'short observed-takeoff offset' or 'jump and immediate release')..'; animation after request; optional team comeback; Goal blue LOS')
return controller
