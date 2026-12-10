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
-- BEGIN GENERATED PRACTICE PLANNER
local PelicanPracticePlanner = (function()
-- Pure, bounded practice selection. No Roblox services, input, storage or transport.
-- Coverage numbers are geometric heuristics, not calibrated catch guarantees.
local P={Version='PELICAN_PRACTICE_PLANNER_V1',Modes={'Bullet','Fit','Dime','Jump','Dive'}}
local function flat(v) return Vector3.new(v.X,0,v.Z) end
local function finite(n) return type(n)=='number' and n==n and math.abs(n)<math.huge end
local function vector(v) return v and finite(v.X) and finite(v.Y) and finite(v.Z) end
-- Historical native automatic type rule (3D route-direction dot product).
function P.TypeFor(origin,target,velocity,arc)
    local delta=target-origin
    if delta.Magnitude<1e-8 or velocity.Magnitude<1e-8 then return 'Bullet' end
    local dot=velocity.Unit:Dot(delta.Unit)
    if dot>.97 then return arc=='High Arc' and 'Dive' or 'Fit' end
    if dot>.8 then return arc=='High Arc' and 'Dime' or 'Jump' end
    return 'Bullet'
end
local function clearance(shot,actor,actors,radius)
    if not shot or not vector(shot.Origin) or not vector(shot.Velocity) or not vector(shot.Arrival)
        or not finite(shot.Time) or shot.Time<=0 then return nil end
    local gap=math.huge
    for _,other in ipairs(actors) do if other~=actor then
        local velocity=flat(other.Velocity)
        if (other.Position+velocity*shot.Time-shot.Arrival).Magnitude<=radius then return nil end
        for step=1,8 do
            local t=shot.Time*step/8
            local ball=shot.Origin+shot.Velocity*t-Vector3.new(0,14*t*t,0)
            gap=math.min(gap,(ball-other.Position-velocity*t).Magnitude)
        end
    end end
    if gap<6 then return nil end
    return gap
end
function P.Select(input,solve)
    assert(type(input)=='table' and vector(input.Origin) and type(solve)=='function','Practice planner input required')
    local actors=input.Actors or {};assert(#actors<=64,'Practice roster limit exceeded')
    local radius=input.CoverageRadius or 12
    assert(finite(radius) and radius>=0 and radius<=30,'Invalid coverage radius')
    local fixed=input.Mode and input.Mode~='Auto' and input.Mode or nil
    assert(not fixed or table.find(P.Modes,fixed),'Invalid practice mode')
    local stats={Evaluations=0,Covered=0,Rejected=0};local candidates={}
    for _,actor in ipairs(actors) do
        assert(vector(actor.Position) and vector(actor.Velocity),'Invalid actor snapshot')
        local distance=(actor.Position-input.Origin).Magnitude;local covered=false
        for _,other in ipairs(actors) do if other~=actor and (other.Position-actor.Position).Magnitude<=radius then covered=true;break end end
        if covered then stats.Covered=stats.Covered+1 end
        if not covered and distance>=25 and distance<=260 and (not input.Target or actor.Model==input.Target) then
            candidates[#candidates+1]={Actor=actor,Distance=distance}
        end
    end
    table.sort(candidates,function(a,b)
        local x,y=math.abs(a.Distance-110),math.abs(b.Distance-110)
        if x==y then return tostring(a.Actor.Id)<tostring(b.Actor.Id) end
        return x<y
    end)
    local best
    for index,item in ipairs(candidates) do
        if index>6 then break end
        local actor=item.Actor
        local preferred=P.TypeFor(input.Origin,actor.Position,actor.Velocity,input.Arc)
        local reason=fixed and 'MANUAL_TYPE' or 'LEGACY_DIRECTION_RULE'
        local choices={};local bulletClear
        for _,mode in ipairs({fixed or preferred}) do
            stats.Evaluations=stats.Evaluations+1
            local shot=solve(actor,mode,not fixed)
            local gap=clearance(shot,actor,actors,radius)
            if mode=='Bullet' then bulletClear=gap end
            if gap then choices[#choices+1]={Actor=actor,Mode=mode,Shot=shot,Clearance=gap}
            else stats.Rejected=stats.Rejected+1 end
        end
        for _,choice in ipairs(choices) do
            choice.Reason=reason
            choice.Score=choice.Shot.Time*.4+math.abs(item.Distance-110)/150+12/math.max(1,choice.Clearance-5)
            if not best or choice.Score<best.Score then best=choice end
        end
    end
    return best,best and 'READY' or (#candidates==0 and 'WAIT_OPEN_RECEIVER' or 'WAIT_VALID_SHOT'),stats
end
return P
end)()
-- END GENERATED PRACTICE PLANNER
-- Independent, manual FF3 practice. No other script is required or modified.
local context=... or {}
assert(type(context)=='table','Practice context must be a table')
assert(game.PlaceId==81310542478972 and game.GameId==9908641400,'Exact FF3 practice place required')
local VERSION,KEY='PELICAN_FF3_PRACTICE_V30','PELICAN_FF3_PRACTICE'
local env=type(getgenv)=='function' and getgenv() or _G
local previous=env[KEY]
if previous then assert(type(previous.Stop)=='function' and previous.Stop('REEXECUTE')==true,'Previous practice cleanup unconfirmed') end
local Players=game:GetService('Players')
local me=assert(Players.LocalPlayer,'Player not ready')
local pg=assert(me:FindFirstChildOfClass('PlayerGui'),'PlayerGui not ready')
local old=pg:FindFirstChild('PELICAN_FF3_PRACTICE_V13')
if old then
    local stop=old:FindFirstChild('Stop');if stop and stop:IsA('BindableEvent') then stop:Fire() end
    assert(old:GetAttribute('WrapperAbsent')==true,'Legacy practice wrapper cleanup unconfirmed')
    old:Destroy()
end
local engine=PelicanFF3.New(context,me,PelicanBallistics)
local controller={Version=VERSION,Engine=engine}
local options=context.FF3Options and context.FF3Options.Practice or {}
assert(type(options)=='table','FF3.Practice must be a table')
assert(options.AutoStart==nil or type(options.AutoStart)=='boolean','Practice.AutoStart must be boolean')
assert(options.IncludeBots==nil or type(options.IncludeBots)=='boolean','Practice.IncludeBots must be boolean')
local radius,delay=options.CoverageRadius or 12,options.ReadyDelay or 1.2
assert(type(radius)=='number' and radius==radius and radius>=0 and radius<=30,'Practice.CoverageRadius must be 0..30')
assert(type(delay)=='number' and delay==delay and delay>=.2 and delay<=5,'Practice.ReadyDelay must be .2..5 seconds')
local automation={Enabled=options.AutoStart==true,CoverageRadius=radius,ReadyDelay=delay,IncludeBots=options.IncludeBots~=false,
    Checks=0,Attempts=0,Covered=0,LastMode='NONE',LastReason='NONE'}
controller.Automation=automation
local connections,gui={},nil
local stopped,clean=false,false
local status='SELECT_RECEIVER'
local mode=engine.q.PracticeMode
local modeNames={'Auto','Bullet','Dime','Fit','Jump','Dive'}
local target,list,index=nil,{},1
local lastTool,lastModel,epoch,lastPaint=nil,nil,0,-math.huge
local clock,seenAt,manualUntil=0,0,0
local focused=true
local attempts,sent=0,0
local manualConnection,manualEpoch,attemptedEpoch=nil,nil,nil
local render
local function pause() manualUntil=clock+.8 end
local function cancelled() return stopped or context.IsCancelled and context.IsCancelled() end
function controller.GetReport()
    return table.concat({VERSION,'PROVIDER|PELICAN_INDEPENDENT','YUNA_DEPENDENCY|NONE','STATE|'..status,
        'STOPPED|'..tostring(stopped),'CLEANUP_CONFIRMED|'..tostring(clean),'TARGET|'..(target and target.Name or 'NONE'),
        'MODE|'..mode,'ARC|'..engine.q.PracticeArc,'AUTO|'..tostring(automation.Enabled),
        'AUTO_MODE|'..automation.LastMode,'AUTO_REASON|'..automation.LastReason,'AUTO_ATTEMPTS|'..automation.Attempts,
        'AUTO_CHECKS|'..automation.Checks,'COVERED_RECEIVERS|'..automation.Covered,
        'ATTEMPTS|'..attempts,'SENT_UNCONFIRMED|'..sent,engine.GetReport()},'\n')
end
function controller.Stop(reason)
    stopped=true;automation.Enabled=false;status=reason or 'STOPPED'
    local pending={}
    for _,c in ipairs(connections) do if not pcall(function() c:Disconnect() end) then pending[#pending+1]=c end end
    connections=pending
    if manualConnection then local ok=pcall(function() manualConnection:Disconnect() end);if ok then manualConnection=nil end end
    if gui then local ok=pcall(function() gui:Destroy() end);if ok then gui=nil end end
    clean=engine.Stop() and manualConnection==nil and #connections==0 and gui==nil
    env.PELICAN_FF3_PRACTICE_REPORT=controller.GetReport()
    if clean and env[KEY]==controller then env[KEY]=nil end
    return clean
end
function controller.IsStopped() return stopped end
if context.RegisterCleanup then context.RegisterCleanup(controller.Stop) end
if cancelled() then controller.Stop('CANCELLED');return controller end
local function connect(signal,fn)
    connections[#connections+1]=signal:Connect(function(...)
        if cancelled() then return end
        local ok,why=pcall(fn,...)
        if not ok then controller.Stop('RUNTIME_ERROR');if context.ReportRuntimeError then context.ReportRuntimeError(why) end end
    end)
end
local function alive(model)
    if not model or not model:IsDescendantOf(workspace) then return false end
    local h=model:FindFirstChildOfClass('Humanoid')
    return h and h.Health>0 and model:FindFirstChild('Head') and model:FindFirstChild('HumanoidRootPart')
end
local function receivers()
    local values,seen={},{}
    local function add(model)
        if #values>=64 or model==me.Character or seen[model] or not alive(model) then return end
        seen[model]=true;values[#values+1]=model
    end
    for _,player in ipairs(Players:GetPlayers()) do add(player.Character) end
    local bots=workspace:FindFirstChild('npcwr')
    if bots then
        local queue={bots};local at=1
        while at<=#queue and at<=256 do local object=queue[at];at=at+1
            if object:IsA('Model') then add(object) end
            for _,child in ipairs(object:GetChildren()) do if #queue<256 then queue[#queue+1]=child end end
        end
    end
    table.sort(values,function(a,b) return a.Name<b.Name end)
    list=values
    if not table.find(list,target) then target=list[1] end
    index=table.find(list,target) or 1
end
local function observeBall()
    local ball,why=engine.ReadBall()
    if not ball then
        if manualConnection then manualConnection:Disconnect();manualConnection=nil end
        lastTool,lastModel=nil,nil;return nil,why
    end
    if ball.tool~=lastTool or ball.model~=lastModel then
        if manualConnection then manualConnection:Disconnect();manualConnection=nil end
        epoch=epoch+1;lastTool,lastModel=ball.tool,ball.model;manualEpoch=nil;seenAt=clock
        manualConnection=ball.tool.Activated:Connect(function() if not stopped then manualEpoch=epoch;pause() end end)
    end
    return ball
end
function controller.Select(model)
    if cancelled() or not alive(model) or model==me.Character then return false end
    receivers();if not table.find(list,model) then return false end
    target=model;index=table.find(list,model);pause();return true
end
function controller.SetMode(value)
    if cancelled() or not table.find(modeNames,value) then return false end
    mode=value;engine.Set('PracticeMode',value);pause();if render then render() end;return true
end
function controller.SetArc(value)
    if cancelled() or not engine.Set('PracticeArc',value) then return false end
    pause();if render then render() end;return true
end
function controller.SetAuto(value)
    if cancelled() or type(value)~='boolean' then return false end
    automation.Enabled=value;pause();status=value and 'READYING' or 'AUTO_PAUSED'
    if render then render() end;return true
end
function controller.Preview()
    if cancelled() then return nil,'STOPPED' end
    local ball,why=observeBall();if not ball then return nil,why end
    if not alive(target) then return nil,'SELECT_RECEIVER' end
    local root=target:FindFirstChild('HumanoidRootPart')
    local selected=mode=='Auto' and PelicanPracticePlanner.TypeFor(ball.root.Position,root.Position,root.AssemblyLinearVelocity,engine.q.PracticeArc) or mode
    local shot,reason=engine.Preview(target,selected)
    return shot,reason,ball
end
function controller.Throw()
    if cancelled() then return false end
    receivers()
    local shot,why,ball=controller.Preview()
    if not shot then status=why;return false end
    if attemptedEpoch==epoch then status='REQUEST_ALREADY_ATTEMPTED';return false end
    if manualEpoch==epoch then status='MANUAL_THROW_OWNS_POSSESSION';return false end
    for _,track in ipairs(ball.hum:GetPlayingAnimationTracks()) do if track.Name=='Throw' and track.IsPlaying then status='MANUAL_THROW_IN_PROGRESS';return false end end
    attempts=attempts+1;attemptedEpoch=epoch
    local ok,reason=engine.Send(ball,shot,epoch,true)
    status=reason;if ok then sent=sent+1 end
    if reason=='AMBIGUOUS_NO_RETRY' then
        controller.Stop(reason)
        if context.ReportRuntimeError then context.ReportRuntimeError(reason) end
    end
    return ok
end
local function tickAuto(ball)
    if not automation.Enabled then return end
    if not ball then status='WAIT_EQUIPPED_BALL';return end
    if attemptedEpoch==epoch then status='WAIT_NEXT_FOOTBALL';return end
    if manualEpoch==epoch then status='MANUAL_THROW_OWNS_POSSESSION';return end
    if not focused or game:GetService('UserInputService'):GetFocusedTextBox() or clock<manualUntil then status='INPUT_PAUSE';return end
    if clock-seenAt<automation.ReadyDelay then status='READYING';return end
    for _,track in ipairs(ball.hum:GetPlayingAnimationTracks()) do if track.Name=='Throw' and track.IsPlaying then manualEpoch=epoch;status='MANUAL_THROW_IN_PROGRESS';return end end
    local actors={};local humans={}
    for _,player in ipairs(Players:GetPlayers()) do if player.Character then humans[player.Character]=player.UserId end end
    for _,model in ipairs(list) do
        if humans[model] or automation.IncludeBots then
            local root=model:FindFirstChild('HumanoidRootPart')
            actors[#actors+1]={Model=model,Id=humans[model] or model:GetFullName(),Position=root.Position,Velocity=root.AssemblyLinearVelocity}
        end
    end
    local selected,why,stats=PelicanPracticePlanner.Select({Origin=ball.root.Position,Actors=actors,Mode=mode,
        Arc=engine.q.PracticeArc,CoverageRadius=automation.CoverageRadius},function(actor,kind) return engine.Preview(actor.Model,kind) end)
    automation.Checks=automation.Checks+1;automation.Covered=stats.Covered
    if not selected then status=why;return end
    target=selected.Actor.Model;index=table.find(list,target) or 1
    automation.LastMode=selected.Mode;automation.LastReason=selected.Reason;automation.Attempts=automation.Attempts+1
    controller.Throw()
end
local function copy()
    local clipboard=env.setclipboard or setclipboard
    if type(clipboard)=='function' then return pcall(clipboard,controller.GetReport()) end
    return false
end
local built,why=pcall(function()
    gui=Instance.new('ScreenGui');gui.Name=VERSION;gui.ResetOnSpawn=false;gui.DisplayOrder=1000;gui.Parent=pg
    local function control(class,name,text,height)
        local o=Instance.new(class);o.Name=name;o.Text=text;o.Size=UDim2.fromOffset(300,height or 36)
        o.Font=Enum.Font.Gotham;o.TextSize=14;o.TextColor3=Color3.new(1,1,1);o.BackgroundColor3=Color3.fromRGB(25,34,43)
        if class=='TextBox' then o.ClearTextOnFocus=false end
        o.Parent=gui;return o
    end
    local info=control('TextLabel','Status','Practice - independent',100)
    local previousButton=control('TextButton','Previous','Previous receiver')
    local nextButton=control('TextButton','Next','Next receiver')
    local autoButton=control('TextButton','Auto','AUTO OFF')
    local typeButton=control('TextButton','Mode',mode)
    local arcButton=control('TextButton','Arc',engine.q.PracticeArc)
    local manual=control('TextButton','Calculation',engine.q.ManualType)
    local power=control('TextBox','Power',tostring(engine.q.Power))
    local angle=control('TextBox','Angle',tostring(engine.q.Angle))
    local fire=control('TextButton','Throw','THROW (F5)')
    local export=control('TextButton','Copy','COPY REPORT')
    local stop=control('TextButton','Stop','STOP');stop.BackgroundColor3=Color3.fromRGB(155,35,40)
    render=function()
        autoButton.Text=automation.Enabled and 'AUTO ON' or 'AUTO OFF'
        autoButton.BackgroundColor3=automation.Enabled and Color3.fromRGB(25,105,72) or Color3.fromRGB(25,34,43)
        typeButton.Text='TYPE: '..mode;arcButton.Text=engine.q.PracticeArc
    end
    render()
    connect(previousButton.Activated,function() receivers();if #list>0 then index=(index-2)%#list+1;controller.Select(list[index]) end end)
    connect(nextButton.Activated,function() receivers();if #list>0 then index=index%#list+1;controller.Select(list[index]) end end)
    connect(autoButton.Activated,function() controller.SetAuto(not automation.Enabled) end)
    connect(typeButton.Activated,function() controller.SetMode(modeNames[(table.find(modeNames,mode) or 1)%#modeNames+1]) end)
    connect(arcButton.Activated,function() controller.SetArc(engine.q.PracticeArc=='Low Arc' and 'High Arc' or 'Low Arc') end)
    connect(manual.Activated,function() engine.Set('ManualType',engine.q.ManualType=='Power' and 'Angle' or 'Power');manual.Text=engine.q.ManualType end)
    connect(power.FocusLost,function() engine.Set('Power',tonumber(power.Text));power.Text=tostring(engine.q.Power) end)
    connect(angle.FocusLost,function() engine.Set('Angle',tonumber(angle.Text));angle.Text=tostring(engine.q.Angle) end)
    connect(fire.Activated,controller.Throw);connect(export.Activated,copy)
    connect(stop.Activated,function() if context.RequestStop then context.RequestStop('USER_END') else controller.Stop('USER_END') end end)
    local input=game:GetService('UserInputService')
    connect(input.InputBegan,function(event)
        if event.UserInputType==Enum.UserInputType.MouseButton1 or event.UserInputType==Enum.UserInputType.Touch
            or event.KeyCode==Enum.KeyCode.ButtonR2 or event.KeyCode==Enum.KeyCode.F5 then pause() end
    end)
    connect(input.WindowFocusReleased,function() focused=false end)
    connect(input.WindowFocused,function() focused=true;pause() end)
    connect(gui.Destroying,function() controller.Stop('GUI_DESTROYED') end)
    connect(game:GetService('RunService').Heartbeat,function(dt)
        if type(dt)=='number' and dt==dt and dt>=0 then clock=clock+math.min(dt,1) end
        if clock-lastPaint<.15 then return end;lastPaint=clock;receivers()
        local ball=observeBall();tickAuto(ball)
        if stopped then return end
        local shot,reason=controller.Preview()
        info.Text=(automation.Enabled and 'AUTO: ' or 'PRACTICE: ')..status..'\n'..(target and target.Name or 'Choose a receiver')..' | '..(shot and shot.Mode or mode)..'\n'
            ..(shot and string.format('%.2fs | power %.0f | %.1f degrees',shot.Time,shot.Power,math.deg(shot.Pitch)) or reason or status)
    end)
    if me.OnTeleport then connect(me.OnTeleport,function() controller.Stop('TELEPORT') end) end
    controller.UI=PelicanUI.Attach(controller,gui,{Context=context,Title='FF3 Practice',Keys={F5=controller.Throw,F8=copy},Hint='F5: throw | F8: report | PgUp: hide/show'})
end)
if not built then controller.Stop('STARTUP_ERROR');error(why) end
env[KEY]=controller
return controller
