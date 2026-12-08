local total = 0
local active
local function setup(mode)
    if active then active.pg:Destroy() end
    active = Mock.new(mode)
    game, workspace, task = active.game, active.workspace, active.task
    Instance, Vector2, Vector3, UDim2, UDim, Color3, Enum = Mock.Instance, Mock.Vector2, Mock.Vector3, Mock.UDim2, Mock.UDim, Mock.Color3, Mock.Enum
    getfenv().typeof = Mock.typeof -- invalidate Luau's builtin fastcall cache for service doubles
    getgenv = function() return active.env end
    return active
end
local function test(label, fn)
    local ok, problem = xpcall(fn, debug.traceback)
    if not ok then error('FAIL '..label..': '..tostring(problem),0) end
    total = total + 1; print('PASS '..label)
end
local function contains(text, part) assert(text:find(part,1,true),part..' missing in '..text) end
local function makeGui()
    local gui=Instance.new('ScreenGui');gui.Name='ControlledUI';gui.Parent=active.pg
    for i=1,8 do local button=Instance.new('TextButton');button.Name='Control'..i;button.Text='Control '..i;button.Parent=gui end
    return gui
end
local function event(kind,x,y,key) return {UserInputType=Enum.UserInputType[kind],Position=Vector2.new(x or 0,y or 0),KeyCode=key and Enum.KeyCode[key] or Enum.KeyCode.Unknown} end
local function loader(options) return assert(loadstring(Sources['loader.lua'],'@loader'))(options) end
local goodModule = [[local ctx=...;local c={Version=ctx.ModuleVersion};function c.Stop() c.stopped=true;return true end;function c.GetReport() return 'CONTROLLED_MODULE' end;return c]]
local function options()
    return {UI={Persist=false},Sources={['games/ff3/auto_qb.lua']=goodModule,['games/ff3/practice.lua']=goodModule,['games/threshold/init.lua']=goodModule}}
end

test('detect mouse/keyboard PC',function() local s=setup('Desktop');assert(UI.Detect(s.input).Mode=='Desktop') end)
test('detect touch-only mobile',function() local s=setup('Mobile');assert(UI.Detect(s.input).Mode=='Mobile') end)
test('touch laptop stays desktop',function() local s=setup('Desktop');s.input.TouchEnabled=true;s.input.PreferredInput=Enum.PreferredInput.Touch;assert(UI.Detect(s.input).Mode=='Desktop') end)
test('restricted GetPlatform fallback desktop',function() local s=setup('Desktop');s.input.GetPlatform=function() error('restricted') end;assert(UI.Detect(s.input).Mode=='Desktop') end)
test('restricted platform with old input API',function() local s=setup('Desktop');s.input.GetPlatform=function() error('restricted') end;s.input.PreferredInput=nil;assert(UI.Detect(s.input).Mode=='Desktop') end)
test('physical phone keeps mobile with keyboard attached',function() local s=setup('Mobile');s.input.KeyboardEnabled=true;s.input.PreferredInput=Enum.PreferredInput.KeyboardAndMouse;assert(UI.Detect(s.input).Mode=='Mobile') end)
test('restricted PC platform with active controller keeps desktop layout',function() local s=setup('Desktop');s.input.GetPlatform=function() error('restricted') end;s.input.PreferredInput=Enum.PreferredInput.Gamepad;assert(UI.Detect(s.input).Mode=='Desktop') end)
test('explicit platform override',function() local s=setup('Desktop');assert(UI.Detect(s.input,'Mobile').Mode=='Mobile') end)
test('reject invalid UI options',function()
    for _,v in ipairs({false,1,'desktop',{Platform='pc'},{Scale=0},{Scale=0/0},{Scale=math.huge},{Persist='yes'}}) do assert(not pcall(UI.Validate,v)) end
end)
for _,mode in ipairs({'Desktop','Mobile'}) do
    for _,view in ipairs({{1920,1080},{1280,720},{800,600},{390,844},{844,390},{320,568},{240,180}}) do
        test(mode..' bounds '..view[1]..'x'..view[2],function()
            for _,scale in ipairs({.75,1,1.5}) do
                local g=UI.Geometry({X=view[1],Y=view[2]},mode,{X=5000,Y=-200,Width=900,Height=900},scale)
                assert(g.X>=0 and g.Y>=0 and g.X+g.Width*g.Scale<=view[1]+.001 and g.Y+g.Height*g.Scale<=view[2]+.001)
            end
        end)
    end
    test(mode..' creates scroll layout and restores all listeners',function()
        setup(mode);local before=Mock.connections();local gui=makeGui();local c=UI.Mount(gui,{Context={UI={Persist=false}}})
        assert(c.Platform.Mode==mode);assert(c.Body.CanvasSize.Y.Offset>0);assert(c.Window.Size.X.Offset>=260)
        local object=c.Body:GetChildren()[1]:GetChildren()[1];assert(object.Size.Y.Offset>=(mode=='Mobile' and 44 or 36))
        gui:Destroy();assert(Mock.connections()==before);assert(c.Stop())
    end)
end
test('processed and text-focused keys ignored',function()
    local s=setup('Desktop');local gui=makeGui();local c=UI.Mount(gui,{})
    local key=event('Keyboard',0,0,'RightShift');local h=c.Window.Size.Y.Offset
    s.input.InputBegan:Fire(key,true);assert(c.Window.Size.Y.Offset==h)
    s.input.Focused={};s.input.InputBegan:Fire(key,false);assert(c.Window.Size.Y.Offset==h)
    s.input.Focused=nil;s.input.InputBegan:Fire(key,false);assert(c.Window.Size.Y.Offset==42)
    s.input.InputBegan:Fire(key,false);assert(c.Window.Size.Y.Offset==h)
end)
test('Insert hides and restores the entire GUI even when the game consumes the key',function()
    local s=setup('Desktop');local gui=makeGui();local c=UI.Mount(gui,{})
    local key=event('Keyboard',0,0,'Insert')
    s.input.InputBegan:Fire(key,true);assert(not gui.Enabled)
    s.input.InputBegan:Fire(key,true);assert(gui.Enabled)
    s.input.Focused=Instance.new('TextBox');s.input.InputBegan:Fire(key,false);assert(gui.Enabled)
    s.input.Focused=nil;gui.Enabled=false;s.input.InputBegan:Fire(key,false);assert(not gui.Enabled)
    assert(c.Stop())
end)
test('hidden loader ignores shortcuts',function()
    local s=setup('Desktop');local gui=makeGui();local c=UI.Mount(gui,{})
    gui.Enabled=false;local h=c.Window.Size.Y.Offset;s.input.InputBegan:Fire(event('Keyboard',0,0,'RightShift'),false);assert(c.Window.Size.Y.Offset==h)
end)
test('mouse drag clamped after viewport resize',function()
    local s=setup('Desktop');local gui=makeGui();local c=UI.Mount(gui,{})
    local header=c.Window:FindFirstChild('WindowTitle');header.InputBegan:Fire(event('MouseButton1',0,0))
    s.input.InputChanged:Fire(event('MouseMovement',9000,9000));s.input.InputEnded:Fire(event('MouseButton1'))
    header.Activated:Fire();assert(c.Window.Size.Y.Offset~=42)
    gui.AbsoluteSize=Vector2.new(390,300);assert(c.Window.Position.X.Offset+c.Window.Size.X.Offset<=390)
    assert(c.Window.Position.Y.Offset+c.Window.Size.Y.Offset<=300)
end)
test('mouse resize persists independent desktop dimensions',function()
    local s=setup('Desktop');local gui=makeGui();local c=UI.Mount(gui,{})
    c.Window:FindFirstChild('Resize').InputBegan:Fire(event('MouseButton1',0,0))
    s.input.InputChanged:Fire(event('MouseMovement',100,50));s.input.InputEnded:Fire(event('MouseButton1'))
    assert(c.Window.Size.X.Offset==520);assert(s.files['pelican_ui_v1.json']);gui:Destroy()
    local second=UI.Mount(makeGui(),{});assert(second.Window.Size.X.Offset==520)
end)
test('touch drag ignores second finger and mouse motion',function()
    local s=setup('Mobile');local c=UI.Mount(makeGui(),{});local header=c.Window:FindFirstChild('WindowTitle')
    local first=event('Touch',20,20);header.InputBegan:Fire(first);header.InputBegan:Fire(event('Touch',50,50))
    local x=c.Window.Position.X.Offset;s.input.InputChanged:Fire(event('MouseMovement',900,900));assert(c.Window.Position.X.Offset==x)
    s.input.InputEnded:Fire(event('Touch',50,50));first.Position=Vector2.new(80,80);s.input.InputChanged:Fire(first)
    assert(c.Window.Position.X.Offset>x);s.input.InputEnded:Fire(first)
end)
test('focus loss ends drag',function()
    local s=setup('Desktop');local c=UI.Mount(makeGui(),{});c.Window:FindFirstChild('WindowTitle').InputBegan:Fire(event('MouseButton1'))
    s.input.WindowFocusReleased:Fire();local x=c.Window.Position.X.Offset;s.input.InputChanged:Fire(event('MouseMovement',500,500));assert(c.Window.Position.X.Offset==x)
end)
test('mobile and desktop preferences isolated',function()
    local s=setup('Desktop');local gui=makeGui();local c=UI.Mount(gui,{})
    s.input.InputBegan:Fire(event('Keyboard',0,0,'RightShift'),false);assert(c.Window.Size.Y.Offset==42)
    s.input.GetPlatform=function() return Enum.Platform.IOS end;s.input:GetPropertyChangedSignal('PreferredInput'):Fire()
    assert(c.Platform.Mode=='Mobile' and c.Window.Size.Y.Offset~=42)
    s.input.GetPlatform=function() return Enum.Platform.Windows end;s.input:GetPropertyChangedSignal('PreferredInput'):Fire();assert(c.Window.Size.Y.Offset==42)
end)
test('malformed persisted config ignored',function()
    local s=setup('Desktop');s.files['pelican_ui_v1.json']='bad data';local c=UI.Mount(makeGui(),{});contains(c.Report(),'INVALID_CONFIG_IGNORED')
end)
test('missing filesystem uses memory',function()
    local s=setup('Desktop');s.env.writefile=nil;s.env.readfile=nil;local c=UI.Mount(makeGui(),{});contains(c.Report(),'MEMORY_ONLY')
end)
test('write errors retain usable interface',function()
    local s=setup('Desktop');s.env.writefile=function() error('denied') end;local c=UI.Mount(makeGui(),{})
    s.input.InputBegan:Fire(event('Keyboard',0,0,'RightShift'),false);contains(c.Report(),'WRITE_FAILED_MEMORY_RETAINED');assert(c.Window.Size.Y.Offset==42)
end)
test('silent no-op writes cannot claim saved preferences',function()
    local s=setup('Desktop');s.env.writefile=function() end;local c=UI.Mount(makeGui(),{})
    s.input.InputBegan:Fire(event('Keyboard',0,0,'RightShift'),false);contains(c.Report(),'WRITE_FAILED_MEMORY_RETAINED')
end)
test('world overlays excluded from UI scaling',function()
    setup('Desktop');local gui=makeGui();local guide=Instance.new('Frame');guide.Name='RunGuide';guide.Parent=gui
    local marker=Instance.new('Frame');marker.Name='MonsterIndicator1';marker.Parent=gui;UI.Mount(gui,{})
    assert(guide.Parent==gui and marker.Parent==gui)
end)
test('safe inset does not move world projection roots',function()
    setup('Desktop');local gui=makeGui();gui.IgnoreGuiInset=true;local c=UI.Mount(gui,{})
    assert(c.Window.Position.Y.Offset>=36);assert(gui.IgnoreGuiInset==true)
end)
test('dynamic report panels join scroll container',function()
    setup('Desktop');local gui=makeGui();local c=UI.Mount(gui,{})
    local report=Instance.new('Frame');report.Name='FinalReport';report.Size=UDim2.fromOffset(318,220);report.Parent=gui
    assert(report.Parent.Parent==c.Body)
end)
test('multiline report keeps readable height in grid',function()
    setup('Desktop');local gui=Instance.new('ScreenGui');gui.Parent=active.pg
    local frame=Instance.new('Frame');frame.Parent=gui;local text=Instance.new('TextBox');text.MultiLine=true;text.Size=UDim2.fromOffset(270,164);text.Parent=frame
    UI.Mount(gui,{Grids={[frame]={text}}});assert(text.Size.Y.Offset>=164)
end)
test('multiple windows cascade, focus, and unregister on cleanup',function()
    local s=setup('Desktop');local firstGui,secondGui=makeGui(),makeGui();secondGui.Name='SecondUI'
    local first,second=UI.Mount(firstGui,{}),UI.Mount(secondGui,{})
    assert(first.Window.Position.Y.Offset~=second.Window.Position.Y.Offset)
    first.Window:FindFirstChild('WindowTitle').InputBegan:Fire(event('MouseButton1'));assert(firstGui.DisplayOrder>secondGui.DisplayOrder)
    firstGui:Destroy();secondGui:Destroy();assert(next(s.env.__PELICAN_UI_WINDOWS_V1)==nil and Mock.connections()==0)
end)
test('semantic keyboard actions obey text focus and processed guard',function()
    local s=setup('Desktop');local count=0;UI.Mount(makeGui(),{Keys={F8=function() count=count+1 end}})
    local key=event('Keyboard',0,0,'F8');s.input.InputBegan:Fire(key,true);assert(count==0)
    s.input.Focused={};s.input.InputBegan:Fire(key,false);assert(count==0)
    s.input.Focused=nil;s.input.InputBegan:Fire(key,false);assert(count==1)
end)
test('UI callback errors are reported through owner',function()
    local s=setup('Desktop');local received
    local c=UI.Mount(makeGui(),{Context={ReportRuntimeError=function(e) received=e end},Keys={F8=function() error('controlled action error') end}})
    s.input.InputBegan:Fire(event('Keyboard',0,0,'F8'),false);assert(received);contains(c.Report(),'controlled action error')
end)
test('UI cleanup failures block success until retry confirms disconnect',function()
    local s=setup('Desktop');local gui=makeGui();local c={GetReport=function() return 'TEST' end,Stop=function() gui:Destroy();return true end}
    UI.Attach(c,gui,{})
    local connection=s.input.InputChanged.listeners[1];local disconnect=connection.Disconnect;connection.Disconnect=function() error('controlled disconnect failure') end
    assert(c.Stop()==false);connection.Disconnect=disconnect;assert(c.Stop()==true and Mock.connections()==0)
end)
test('queued continuation carries selected loader and validated UI options',function()
    local s=setup('Mobile');game.PlaceId=78453398695059;local queued
    s.env.queue_on_teleport=function(source) queued=source end
    local c=assert(loadstring(Sources['games/threshold/resume.lua']))({LoaderRef='native-pc-mobile',UI={Platform='Mobile',Scale=1.25,Persist=false},RegisterCleanup=function() end})
    assert(c.Enabled() and queued);local bootstrap=assert(loadstring(queued,'@controlled-teleport'))
    function game:HttpGet(url,noCache) assert(noCache==true);assert(url=='https://raw.githubusercontent.com/ScriptGoer/pelican-loader/native-pc-mobile/loader.lua');return 'getgenv().ReceivedOptions=...;return {}' end
    bootstrap();local received=s.env.ReceivedOptions;assert(received and received.LoaderRef=='native-pc-mobile' and received.UI.Scale==1.25 and received.UI.Persist==false and received.UI.Platform=='Mobile')
    assert(c.Stop('TEST'));s.env.ReceivedOptions=nil;bootstrap();assert(s.env.ReceivedOptions==nil)
end)
test('resume rejects malformed UI options before queueing',function()
    local s=setup('Desktop');game.PlaceId=78453398695059;local queued=false;s.env.queue_on_teleport=function() queued=true end
    assert(not pcall(assert(loadstring(Sources['games/threshold/resume.lua'])),{UI={Scale=0/0}}));assert(not queued and next(s.files)==nil)
end)
test('HTTP reload bypasses a cached mutable loader and retains the selected source',function()
    local s=setup('Desktop');local reloads=0
    function game:HttpGet(url,noCache)
        if url:find('/loader.lua',1,true) then
            assert(noCache==true,'Mutable loader cache was not bypassed')
            assert(url=='https://raw.githubusercontent.com/ScriptGoer/pelican-loader/main/loader.lua')
            reloads=reloads+1;return Sources['loader.lua']
        end
        return goodModule
    end
    local c=loader({UI={Persist=false}});assert(c.State=='RUNNING' and c.Reload())
    s.flush();assert(reloads==1 and c.Replacement and c.Replacement.State=='RUNNING')
    assert(c.Replacement.Stop('TEST') and Mock.connections()==0)
end)
for _,mode in ipairs({'Desktop','Mobile'}) do
    test(mode..' actual navigator initialization restores lighting and listeners',function()
        local s=setup(mode);game.PlaceId=129085487311457
        local c=assert(loadstring(Sources['games/threshold/navigator.lua']))({UI={Persist=false},RegisterCleanup=function() end})
        assert(c.UI.Platform.Mode==mode);assert(c.Stop('TEST'));s.flush();assert(s.services.Lighting.Brightness==2 and Mock.connections()==0)
    end)
    test(mode..' actual farm adapter initializes and cancels before movement',function()
        local s=setup(mode);game.PlaceId=78453398695059
        local resume={Enabled=function() return true end,GetSelection=function() return {farm=true} end,GetFarmState=function() end,SaveFarmState=function() return true end,DisarmFarm=function() return true end}
        local c=assert(loadstring(Sources['games/threshold/farm.lua']))({UI={Persist=false},Resume=resume,IsCancelled=function() return false end,RegisterCleanup=function() end})
        assert(c.UI.Platform.Mode==mode);assert(c.Stop('TEST'));s.flush();assert(Mock.connections()==0 and #game.Fetches==0)
    end)
    test(mode..' actual Auto QB idle initialization and cleanup',function()
        local s=setup(mode)
        local c=assert(loadstring(Sources['games/ff3/auto_qb.lua']))({UI={Persist=false},FF3Options={History={Enabled=false}},RegisterCleanup=function() end})
        assert(c.UI.Platform.Mode==mode);assert(#game.Fetches==0);assert(c.Stop('TEST'));assert(Mock.connections()==0)
    end)
    test(mode..' actual practice startup and rollback',function()
        local s=setup(mode);game.PlaceId=81310542478972
        local c=assert(loadstring(Sources['games/ff3/practice.lua']))({UI={Persist=false},RegisterCleanup=function() end})
        assert(c.UI.Platform.Mode==mode);assert(c.Stop('TEST'));s.flush();assert(Mock.connections()==0)
    end)
    test(mode..' actual Auto QB STOP control tears down the interface',function()
        local s=setup(mode);local c=assert(loadstring(Sources['games/ff3/auto_qb.lua']))({UI={Persist=false},FF3Options={History={Enabled=false}},RegisterCleanup=function() end})
        local stop
        for _,object in ipairs(c.UI.Window:GetDescendants()) do if object.Name=='StopSession' then stop=object end end
        assert(stop);stop.Activated:Fire();assert(c.IsStopped and c.Stop('TEST') and Mock.connections()==0)
    end)
    for _,module in ipairs({'roller_fast','roller_ui'}) do
        test(mode..' '..module..' creates UI without starting spending',function()
            local s=setup(mode);game.PlaceId=78453398695059
            local c=assert(loadstring(Sources['games/threshold/'..module..'.lua']))({UI={Persist=false},RegisterCleanup=function() end})
            assert(c.UI.Platform.Mode==mode and #s.tasks==0 and #game.Fetches==0);assert(c.Stop('TEST'));assert(Mock.connections()==0)
        end)
    end
    for _,place in ipairs({82866880824588,81310542478972,78453398695059,129085487311457}) do
        test(mode..' loader exact route '..place,function()
            local s=setup(mode);game.PlaceId=place;local c=loader(options());assert(c.State=='RUNNING',c.GetReport());assert(#game.Fetches==0)
            assert(c.Context.Platform.Mode==mode);assert(c.Stop('TEST'));assert(c.IsClean);assert(Mock.connections()==0)
        end)
    end
    test(mode..' actual Threshold menu initialization is opt-in',function()
        local s=setup(mode);game.PlaceId=78453398695059;local rollback={}
        local context={UI={Persist=false},SourceMode='BUNDLED',Sources={['games/threshold/resume.lua']=[[local c={};function c.GetSelection() return {} end;function c.GetReport() return 'MOCK_RESUME' end;function c.Stop() return true end;function c.Enabled() return false end;return c]]},ThresholdOptions={},IsCancelled=function() return false end,RegisterCleanup=function(fn) rollback[#rollback+1]=fn;return true end}
        local c=assert(loadstring(Sources['games/threshold/init.lua']))(context)
        assert(c.UI.Platform.Mode==mode);assert(#game.Fetches==0 and #s.tasks==0);assert(c.Stop('TEST'));assert(Mock.connections()==0)
    end)
end
test('unsupported place fetches no modules',function() setup('Desktop');game.PlaceId=1;local c=loader(options());assert(c.State=='UNSUPPORTED' and #game.Fetches==0);assert(c.Stop()) end)
test('loader invalid config fails cleanly',function() setup('Desktop');local o=options();o.UI={Scale=math.huge};local c=loader(o);assert(c.State=='ERROR' and c.IsClean) end)
test('loader initialization failure rolls back',function()
    setup('Desktop');local o=options();o.Sources['games/ff3/auto_qb.lua']=[[local ctx=...;ctx.RegisterCleanup(function() getgenv().rolled=true;return true end);error('controlled startup error')]]
    local c=loader(o);assert(c.State=='ERROR' and c.IsClean and active.env.rolled);assert(c.Stop('TEST'))
end)
test('loader failed cleanup blocks replacement and retains previous UI',function()
    setup('Desktop');local previousGui=makeGui();active.env.PELICAN_LOADER_SESSION={Stop=function() return false end};local c=loader(options())
    assert(c.State=='ERROR' and not previousGui.Destroyed);contains(c.GetReport(),'Previous cleanup not confirmed')
end)
test('loader reexecution leaves one owner and no stacked UI',function()
    setup('Desktop');local first=loader(options());local second=loader(options());assert(first.IsClean and first.IsStopped and second.State=='RUNNING')
    assert(active.env.PELICAN_LOADER_SESSION==second);assert(#active.pg:GetChildren()==1);assert(second.Stop());assert(Mock.connections()==0)
end)
test('loader deferred reload uses same platform and cancels safely',function()
    local s=setup('Mobile');local c=loader(options());assert(c.Reload());s.flush();assert(c.Replacement and c.Replacement.State=='RUNNING');assert(c.Replacement.Context.Platform.Mode=='Mobile');assert(c.Replacement.Stop());assert(Mock.connections()==0)
end)
test('loader stop cancels pending reload',function()
    local s=setup('Desktop');local c=loader(options());assert(c.Reload());assert(c.Stop());s.flush();assert(c.Replacement==nil and Mock.connections()==0)
end)
test('loader retains failed UI cleanup for a confirmed retry',function()
    local s=setup('Desktop');local c=loader(options());local connection=s.input.InputChanged.listeners[1]
    local disconnect=connection.Disconnect;connection.Disconnect=function() error('controlled disconnect failure') end
    assert(c.Stop('TEST')==false and c.IsClean==false);connection.Disconnect=disconnect;assert(c.Stop('RETRY')==true and c.IsClean and Mock.connections()==0)
end)
test('runtime failure reports and cleans current controller',function()
    setup('Desktop');local c=loader(options());c.Context.ReportRuntimeError('controlled failure');assert(c.State=='ERROR' and c.IsClean);contains(c.GetReport(),'controlled failure');assert(c.Stop())
end)
test('desktop touch helper cleanly skips before PlayerGui wait',function()
    local s=setup('Desktop');s.pg:Destroy();local c=assert(loadstring(Sources['games/ff3/mobile_jump.lua']))();assert(c.IsStopped and c.Stop());contains(c.GetReport(),'NOT_APPLICABLE_DESKTOP');assert(Mock.connections()==0)
end)
test('mobile jump helper preserves native geometry and restores it',function()
    setup('Mobile');local touch=Instance.new('Frame');touch.Name='TouchGui';touch.Parent=active.pg
    local controls=Instance.new('Frame');controls.Name='TouchControlFrame';controls.Parent=touch
    local jump=Instance.new('TextButton');jump.Name='JumpButton';jump.Size=UDim2.fromOffset(60,60);jump.Position=UDim2.fromOffset(200,300);jump.Parent=controls
    local originalSize,originalPosition=jump.Size,jump.Position
    local c=assert(loadstring(Sources['games/ff3/mobile_jump.lua']))();assert(jump.Size.X.Offset==120 and jump.Size.Y.Offset==60 and jump.Position.X.Offset==140)
    assert(c.Stop('TEST'));assert(jump.Size==originalSize and jump.Position==originalPosition and Mock.connections()==0)
end)
if active then active.pg:Destroy() end
assert(Mock.connections()==0,'Leaked test/runtime listeners')
print('RESULT '..total..' tests passed; zero network requests, zero live client input')
