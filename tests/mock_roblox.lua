-- Deterministic Roblox service doubles. No Roblox client, network or game input.
local Mock = {}
local live = 0
function Mock.signal()
    local s = {listeners = {}}
    function s:Connect(fn)
        local c = {Connected = true, Function = fn}
        function c:Disconnect() if self.Connected then self.Connected = false; live = live - 1 end end
        s.listeners[#s.listeners + 1] = c; live = live + 1
        return c
    end
    function s:Fire(...)
        local copy = table.clone(self.listeners)
        for _, c in ipairs(copy) do if c.Connected then c.Function(...) end end
    end
    return s
end
function Mock.connections() return live end
local vector = {}
vector.__index = function(v, k) if k == 'Magnitude' then return math.sqrt(v.X*v.X + v.Y*v.Y) end end
vector.__sub = function(a,b) return setmetatable({X=a.X-b.X,Y=a.Y-b.Y},vector) end
vector.__add = function(a,b) return setmetatable({X=a.X+b.X,Y=a.Y+b.Y},vector) end
Mock.Vector2 = {new = function(x,y) return setmetatable({X=x,Y=y},vector) end}
local vector3={}
Mock.Vector3 = {new = function(x,y,z) return setmetatable({X=x or 0,Y=y or 0,Z=z or 0},vector3) end}
vector3.__index=function(v,k)
    if k=='Magnitude' then return math.sqrt(v.X*v.X+v.Y*v.Y+v.Z*v.Z) end
    if k=='Unit' then local m=v.Magnitude;return Mock.Vector3.new(v.X/m,v.Y/m,v.Z/m) end
    if k=='Dot' then return function(a,b) return a.X*b.X+a.Y*b.Y+a.Z*b.Z end end
    if k=='Cross' then return function(a,b) return Mock.Vector3.new(a.Y*b.Z-a.Z*b.Y,a.Z*b.X-a.X*b.Z,a.X*b.Y-a.Y*b.X) end end
    if k=='Lerp' then return function(a,b,t) return a+(b-a)*t end end
end
vector3.__add=function(a,b) return Mock.Vector3.new(a.X+b.X,a.Y+b.Y,a.Z+b.Z) end
vector3.__sub=function(a,b) return Mock.Vector3.new(a.X-b.X,a.Y-b.Y,a.Z-b.Z) end
vector3.__unm=function(a) return Mock.Vector3.new(-a.X,-a.Y,-a.Z) end
vector3.__mul=function(a,b)
    if type(a)=='number' then a,b=b,a end
    if type(b)=='number' then return Mock.Vector3.new(a.X*b,a.Y*b,a.Z*b) end
    return Mock.Vector3.new(a.X*b.X,a.Y*b.Y,a.Z*b.Z)
end
vector3.__div=function(a,b) return Mock.Vector3.new(a.X/b,a.Y/b,a.Z/b) end
Mock.Vector3.zero=Mock.Vector3.new()
local originalTypeof=typeof
function Mock.typeof(v)
    if type(v)=='table' then
        if rawget(v,'_props') then return 'Instance' end
        if getmetatable(v)==vector3 then return 'Vector3' end
        if getmetatable(v)==vector then return 'Vector2' end
    end
    return originalTypeof(v)
end
Mock.UDim2 = {new = function(xs,xo,ys,yo) return {X={Scale=xs,Offset=xo},Y={Scale=ys,Offset=yo}} end}
function Mock.UDim2.fromOffset(x,y) return Mock.UDim2.new(0,x,0,y) end
function Mock.UDim2.fromScale(x,y) return Mock.UDim2.new(x,0,y,0) end
Mock.UDim = {new = function(s,o) return {Scale=s,Offset=o} end}
Mock.Color3 = {fromRGB = function(r,g,b) return {R=r/255,G=g/255,B=b/255} end, new = function(r,g,b) return {R=r,G=g,B=b} end}
Mock.Enum = setmetatable({}, {__index = function(t,k)
    local e = setmetatable({}, {__index = function(et,ek) local item = setmetatable({Name=ek}, {__tostring=function() return 'Enum.'..k..'.'..ek end}); rawset(et,ek,item);return item end})
    rawset(t,k,e);return e
end})
local methods = {}
local function isa(class,target)
    if class == target or target == 'Instance' then return true end
    if target == 'BasePart' then return class == 'Part' or class == 'MeshPart' end
    if target == 'GuiButton' then return class == 'TextButton' or class == 'ImageButton' end
    if target == 'GuiObject' then return class == 'Frame' or class == 'ScrollingFrame' or class == 'TextButton' or class == 'TextLabel' or class == 'TextBox' or class == 'ImageButton' end
    return false
end
local meta = {}
meta.__index = function(o,k) return methods[k] or o._props[k] end
meta.__newindex = function(o,k,v)
    if k == 'Parent' then
        local previous = o._props.Parent
        if previous == v then return end
        if previous then local at=table.find(previous._children,o);if at then table.remove(previous._children,at) end end
        o._props.Parent = v
        if v then v._children[#v._children+1]=o;v.ChildAdded:Fire(o);v.DescendantAdded:Fire(o) end
        o.AncestryChanged:Fire(o,v)
    else
        local old = o._props[k];o._props[k]=v
        if old ~= v and o._signals[k] then o._signals[k]:Fire() end
    end
end
Mock.Instance = {new = function(class)
    local o = setmetatable({_props={ClassName=class,Name=class,Visible=true,Enabled=true,Size=Mock.UDim2.fromOffset(100,22),Position=Mock.UDim2.fromOffset(0,0),AnchorPoint=Mock.Vector2.new(0,0),AbsoluteSize=Mock.Vector2.new(1280,720),BackgroundTransparency=0,TextSize=10,Text='',DisplayOrder=0},_children={},_signals={},_attrs={}},meta)
    for _,key in ipairs({'ChildAdded','DescendantAdded','AncestryChanged','Destroying','Activated','MouseEnter','MouseLeave','InputBegan','InputEnded','Event','OnTeleport','CharacterAdded','FocusLost'}) do o._props[key]=Mock.signal() end
    return o
end}
function methods:IsA(c) return isa(self.ClassName,c) end
function methods:GetChildren() return table.clone(self._children) end
function methods:GetFullName() return self.Parent and self.Parent:GetFullName()..'.'..self.Name or self.Name end
function methods:GetDescendants() local out={};local function add(o) for _,c in ipairs(o:GetChildren()) do out[#out+1]=c;add(c) end end;add(self);return out end
function methods:GetPropertyChangedSignal(k) if not self._signals[k] then self._signals[k]=Mock.signal() end;return self._signals[k] end
function methods:FindFirstChild(n) for _,c in ipairs(self._children) do if c.Name==n then return c end end end
function methods:FindFirstChildOfClass(n) for _,c in ipairs(self._children) do if c:IsA(n) then return c end end end
function methods:WaitForChild(n) return assert(self:FindFirstChild(n),n) end
function methods:IsDescendantOf(p) local o=self.Parent;while o do if o==p then return true end;o=o.Parent end;return false end
function methods:SetAttribute(k,v) self._attrs[k]=v end
function methods:GetAttribute(k) return self._attrs[k] end
function methods:GetNetworkPing() return self.Ping or 0 end
function methods:GetPlayingAnimationTracks() return self.Tracks or {} end
function methods:GetState() return Mock.Enum.HumanoidStateType.Running end
function methods:GetAttributeChangedSignal(k) return self:GetPropertyChangedSignal('attribute:'..k) end
function methods:Fire(...) self.Event:Fire(...) end
function methods:Destroy()
    if self._props.Destroyed then return end
    self.Destroying:Fire();self._props.Destroyed=true
    for _,c in ipairs(self:GetChildren()) do c:Destroy() end
    self.Parent=nil
    for _,v in pairs(self._props) do if type(v)=='table' and v.listeners then for _,c in ipairs(v.listeners) do c:Disconnect() end end end
    for _,s in pairs(self._signals) do for _,c in ipairs(s.listeners) do c:Disconnect() end end
end
function Mock.new(mode)
    local env,files,encoded,tasks={},{},{},{}
    local input={TouchEnabled=mode=='Mobile',KeyboardEnabled=mode~='Mobile',MouseEnabled=mode~='Mobile',PreferredInput=mode=='Mobile' and Mock.Enum.PreferredInput.Touch or Mock.Enum.PreferredInput.KeyboardAndMouse,signals={}}
    function input:GetPlatform() return mode=='Mobile' and Mock.Enum.Platform.IOS or Mock.Enum.Platform.Windows end
    function input:GetFocusedTextBox() return self.Focused end
    function input:GetPropertyChangedSignal(k) if not self.signals[k] then self.signals[k]=Mock.signal() end;return self.signals[k] end
    for _,k in ipairs({'InputBegan','InputChanged','InputEnded','WindowFocusReleased','WindowFocused'}) do input[k]=Mock.signal() end
    local codec={}
    function codec:JSONEncode(value) local key='json:'..tostring(#encoded+1);encoded[#encoded+1]=value;encoded[key]=value;return key end
    function codec:JSONDecode(text) return assert(encoded[text], 'invalid JSON') end
    function env.writefile(path,value) files[path]=value end
    function env.readfile(path) return assert(files[path],'missing file') end
    local player=Mock.Instance.new('Player');player.Name='TestOperator';player.UserId=1;player.DisplayName='Test Operator'
    local pg=Mock.Instance.new('PlayerGui');pg.Parent=player
    local players={LocalPlayer=player,Roster={player}}
    function players:GetPlayers() return self.Roster end
    function players:GetPlayerFromCharacter(model) for _,p in ipairs(self.Roster) do if p.Character==model then return p end end end
    local workspace=Mock.Instance.new('Workspace');workspace.CurrentCamera={ViewportSize=Mock.Vector2.new(1280,720)}
    local replicated=Mock.Instance.new('ReplicatedStorage');local remote=Mock.Instance.new('RemoteFunction');remote.Name='PerkRequest';remote.Parent=replicated
    local lighting=Mock.Instance.new('Lighting');lighting.Brightness=2;lighting.ClockTime=12
    local services={Workspace=workspace,Lighting=lighting,CollectionService={GetAllTags=function() return {} end,GetTagged=function() return {} end},PathfindingService={},Players=players,ReplicatedStorage=replicated,CoreGui=Mock.Instance.new('CoreGui'),UserInputService=input,HttpService=codec,RunService={Heartbeat=Mock.signal()},GuiService={GetGuiInset=function() return Mock.Vector2.new(0,36),Mock.Vector2.new(0,0) end}}
    services.TeleportService={TeleportInitFailed=Mock.signal()}
    local game={PlaceId=82866880824588,GameId=9908641400,PlaceVersion=1,JobId='controlled',PrivateServerId='',Fetches={}}
    function game:GetService(k) return assert(services[k],'Service missing: '..k) end
    function game:IsLoaded() return true end
    function game:HttpGet(url) self.Fetches[#self.Fetches+1]=url;error('Network forbidden in controlled tests: '..url) end
    local task={}
    function task.defer(fn) local thread={fn=fn};tasks[#tasks+1]=thread;return thread end
    task.spawn=task.defer
    function task.cancel(thread) thread.cancelled=true end
    function task.wait() error('Unexpected wait in deterministic test') end
    return {env=env,files=files,codec=codec,input=input,game=game,workspace=workspace,services=services,pg=pg,tasks=tasks,task=task,
        flush=function() while #tasks>0 do local t=table.remove(tasks,1);if not t.cancelled then t.fn() end end end}
end
return Mock
