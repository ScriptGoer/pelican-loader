-- Independent physics, adapter and real planner/practice integration tests.
setup('Desktop')
local Ballistics=assert(loadstring(Sources['games/ff3/ballistics.lua']))()
local Adapter=assert(loadstring(Sources['games/ff3/adapter.lua']))()
local function request(changes)
    local r={Head=Vector3.new(0,6,0),Target=Vector3.new(0,6,120),Velocity=Vector3.zero,Power=95,ManualType='Power'}
    for k,v in pairs(changes or {}) do r[k]=v end
    return r
end
local function trajectory(r)
    local s,why=Ballistics.Solve(r);assert(s,why)
    local arrival=s.Origin+s.Velocity*s.Time-Vector3.new(0,.5*(r.Gravity or 28)*s.Time*s.Time,0)
    local flat=Vector3.new(r.Velocity.X,0,r.Velocity.Z)
    local lead=flat.Magnitude>0 and flat.Unit*(r.LeadX or 0) or Vector3.zero
    local target=r.Target+flat*(s.Time+(r.Ping or 0))+lead+Vector3.new(0,r.LeadY or 0,0)
    assert((arrival-target).Magnitude<.001,'Missed interception')
    assert(math.abs(s.Velocity.Magnitude-s.Power)<.001 and s.Power<=95 and s.Time>=.05 and s.Time<=8)
    assert(s.Evaluations<400,'Unbounded solve work')
    return s
end
test('independent stationary interception obeys projectile equation',function() setup('Desktop');trajectory(request()) end)
test('independent lateral, trailing and crossing routes with explicit leads/ping',function()
    setup('Desktop')
    for _,velocity in ipairs({Vector3.new(22,0,0),Vector3.new(0,0,22),Vector3.new(0,0,-22),Vector3.new(-12,8,18)}) do
        trajectory(request({Velocity=velocity,Ping=.12,LeadX=6,LeadY=8}))
    end
end)
local PracticePlanner=assert(loadstring(Sources['games/ff3/practice_planner.lua']))()
test('historical automatic types retain strict direction thresholds and arc mapping',function()
    setup('Desktop');local origin,target=Vector3.zero,Vector3.new(0,0,100)
    local function moving(dot) return Vector3.new(math.sqrt(1-dot*dot),0,dot)*22 end
    for _,arc in ipairs({'Low Arc','High Arc'}) do
        assert(PracticePlanner.TypeFor(origin,target,Vector3.zero,arc)=='Bullet')
        assert(PracticePlanner.TypeFor(origin,target,moving(.7999),arc)=='Bullet')
        assert(PracticePlanner.TypeFor(origin,target,moving(.8001),arc)==(arc=='High Arc' and 'Dime' or 'Jump'))
        assert(PracticePlanner.TypeFor(origin,target,moving(.9699),arc)==(arc=='High Arc' and 'Dime' or 'Jump'))
        assert(PracticePlanner.TypeFor(origin,target,moving(.9701),arc)==(arc=='High Arc' and 'Dive' or 'Fit'))
    end
end)
test('legacy formula keeps conditional Fit/Dime height and unconditional Jump height',function()
    setup('Desktop')
    for _,mode in ipairs({'Fit','Dime','Dive','Jump'}) do
        for _,velocity in ipairs({Vector3.new(22,0,0),Vector3.new(0,0,22)}) do
            local s,why=Ballistics.LegacySolve(request({Mode=mode,Velocity=velocity,ManualType='Angle',Angle=45,LeadY=8}))
            assert(s,why);local expected=(mode=='Jump' or velocity.Z>0) and 8 or 0
            assert(math.abs(s.Target.Y-s.Aimpoint.Y-expected)<.000001)
        end
    end
end)
test('legacy reference fixtures match historical numerical output',function()
    setup('Desktop')
    for _,r in ipairs(LegacyCases) do
        local s,why=Ballistics.LegacySolve({Head=Vector3.new(0,6,0),Target=Vector3.new(0,6,r.Distance),Velocity=Vector3.new(r.VX,0,r.VZ),
            Power=85,Angle=45,Ping=.08,Mode=r.Mode,ManualType=r.ManualType,AutoCorrect=r.AutoCorrect,LeadX=r.LeadX,LeadY=r.LeadY})
        assert(s,r.Mode..': '..tostring(why));local e=r.Expected
        local actual={s.Origin.X,s.Origin.Y,s.Origin.Z,s.Velocity.X,s.Velocity.Y,s.Velocity.Z,s.Power,s.Time,s.Aimpoint.X,s.Aimpoint.Y,s.Aimpoint.Z}
        for i,n in ipairs(actual) do assert(math.abs(n-e[i])<.000001,r.Mode..' legacy field '..i) end
    end
    assert(#LegacyCases>=100);print('LEGACY_GOLDEN '..#LegacyCases..' original-output cases within 0.000001')
end)
test('angle mode produces bounded integer power and a consistent landing',function()
    setup('Desktop');local s=trajectory(request({ManualType='Angle',Angle=45,LeadY=7.1,Velocity=Vector3.new(10,0,5)}));assert(s.Power%1==0)
end)
test('lower-power short pass stays on the early trajectory branch',function()
    setup('Desktop');local s=trajectory(request({Target=Vector3.new(0,6,35),Power=65}));assert(s.Time<1)
end)
test('unreachable and malformed physics requests return reasons',function()
    setup('Desktop')
    for _,changes in ipairs({{Target=Vector3.new(0,6,10000)},{Head=false},{Velocity=3},{ManualType='bad'},{Power=0},{Power=0/0},{Ping=2},{Gravity=-1},{Angle=90},{Target=Vector3.new(0,6,0)},{Velocity=Vector3.new(200,0,0)}}) do
        local s,why=Ballistics.Solve(request(changes));assert(s==nil and type(why)=='string')
    end
end)
test('dense independent trajectory sweep has no false successful endpoints',function()
    setup('Desktop');local solved,rejected=0,0
    for _,distance in ipairs({20,50,100,200,300}) do for _,lateral in ipairs({-22,0,22}) do
        for _,forward in ipairs({-22,0,22}) do for _,height in ipairs({0,8}) do
            local r=request({Target=Vector3.new(distance*.3,6,distance),Velocity=Vector3.new(lateral,0,forward),LeadY=height,Ping=.08})
            if Ballistics.Solve(r) then trajectory(r);solved=solved+1 else rejected=rejected+1 end
        end end
    end end
    assert(solved>70 and solved+rejected==90,'Unexpected loss of reachable cases: '..solved);print('PHYSICS_SWEEP '..solved..' successful endpoints; '..rejected..' controlled rejections')
end)
local function pair(parent)
    local root=Instance.new('Folder');root.Name='ObservedState';root.Parent=parent
    local status=Instance.new('StringValue');status.Name='Status';status.Value='InPlay';status.Parent=root
    local throwable=Instance.new('BoolValue');throwable.Name='Throwable';throwable.Value=true;throwable.Parent=root
    return root,status,throwable
end
local function character(player,position,velocity)
    local model=Instance.new('Model');model.Name=player.Name;model.Parent=workspace;player.Character=model
    for _,name in ipairs({'Head','HumanoidRootPart'}) do local p=Instance.new('Part');p.Name=name;p.Position=position;p.AssemblyLinearVelocity=velocity or Vector3.zero;p.Parent=model end
    local h=Instance.new('Humanoid');h.Health=100;h.WalkSpeed=22;h.JumpPower=50;h.Parent=model
    return model
end
local function scene()
    local s=setup('Desktop');local me=s.services.Players.LocalPlayer;me.Team='Home';me.Neutral=false
    local model=character(me,Vector3.new(0,6,0));local wr=Instance.new('Player');wr.Name='Receiver';wr.UserId=2;wr.Team='Home';wr.Neutral=false
    character(wr,Vector3.new(0,6,120),Vector3.new(12,0,10));s.services.Players.Roster[#s.services.Players.Roster+1]=wr
    local tool=Instance.new('Tool');tool.Name='Football';tool.Parent=model
    local handle=Instance.new('Part');handle.Name='Handle';handle.Parent=tool
    local remote=Instance.new('RemoteEvent');remote.Name='RemoteEvent';remote.Parent=handle
    local packets={};function remote:FireServer(...) packets[#packets+1]=table.pack(...) end
    local root,status,throwable=pair(s.services.ReplicatedStorage)
    return s,me,wr,tool,remote,packets,root,status,throwable
end
test('owned state discovery rejects missing and ambiguous value pairs',function()
    local s=setup('Desktop');local a=Adapter.New({FF3Options={Engine={Persist=false}}},s.services.Players.LocalPlayer,Ballistics)
    assert(not a.RefreshState(),'empty state accepted');local root=pair(s.services.ReplicatedStorage)
    assert(a.RefreshState(),'state discovery: '..a.StateStatus..' type='..typeof(root:FindFirstChild('Status')))
    assert(a.StateCurrent(),'state ownership invalid')
    pair(s.services.ReplicatedStorage);assert(not a.RefreshState() and a.StateStatus=='AMBIGUOUS_GAME_STATE','ambiguous state accepted');assert(a.Stop())
end)
test('recreated replicated values invalidate the previous state snapshot',function()
    local s=setup('Desktop');local root,status=pair(s.services.ReplicatedStorage);local a=Adapter.New({},s.services.Players.LocalPlayer,Ballistics)
    assert(a.RefreshState());status:Destroy();assert(not a.StateCurrent());a.Stop()
end)
test('workspace state is supported and an explicit state path resolves ambiguity',function()
    local s=setup('Desktop');pair(workspace);local a=Adapter.New({},s.services.Players.LocalPlayer,Ballistics);assert(a.RefreshState());a.Stop()
    pair(s.services.ReplicatedStorage)
    local b=Adapter.New({FF3Options={Engine={StatePath={'Workspace','ObservedState'}}}},s.services.Players.LocalPlayer,Ballistics)
    assert(b.RefreshState() and b.state.Root.Parent==workspace);b.Stop()
end)
test('independent state scan is bounded and never accepts incomplete evidence',function()
    local s=setup('Desktop');for i=1,2050 do local f=Instance.new('Folder');f.Name='Container'..i;f.Parent=s.services.ReplicatedStorage end
    local a=Adapter.New({},s.services.Players.LocalPlayer,Ballistics);assert(not a.RefreshState() and a.StateStatus=='STATE_SCAN_LIMIT');a.Stop()
end)
test('owned settings persist, honor explicit overrides and do not store arming',function()
    local s=setup('Desktop');local a=Adapter.New({},s.services.Players.LocalPlayer,Ballistics)
    assert(a.Set('Power',80));assert(a.SetLead('Fit',5,6));a.Stop()
    local b=Adapter.New({FF3Options={Engine={Power=90}}},s.services.Players.LocalPlayer,Ballistics)
    assert(b.q.Power==90 and b.leads.Fit.X==5 and b.leads.Fit.Y==6);assert(not b.SetLead('Fit',0/0,6));b.Stop()
end)
test('native packet rejects plain trajectory tables without throwing before dispatch',function()
    setup('Desktop');local r=request();local shot=trajectory(r);shot.launchHead=r.Head
    for _,field in ipairs({'Origin','Velocity'}) do
        local bad=table.clone(shot);bad[field]={X=1,Y=2,Z=3}
        local ok,packet,reason=pcall(Adapter.Packet,bad,false)
        assert(ok and packet==nil and reason=='INVALID_TRAJECTORY')
    end
end)
test('live and practice serialize the same native four-argument request',function()
    setup('Desktop');local r=request();local shot=trajectory(r);shot.launchHead=r.Head
    local live=assert(Adapter.Packet(shot,false));local practice=assert(Adapter.Packet(shot,true))
    assert(live.n==4 and practice.n==4 and live[1]=='Clicked' and practice[1]=='Clicked' and live[5]==nil and practice[5]==nil)
    assert((live[2]-r.Head).Magnitude<.0001 and (practice[2]-live[2]).Magnitude<.0001)
    assert((live[3]-r.Head-shot.Velocity.Unit*10000).Magnitude<.0001 and (practice[3]-live[3]).Magnitude<.0001)
    assert(live[4]==shot.Power and practice[4]==live[4])
end)
for _,practice in ipairs({false,true}) do
    test((practice and 'practice' or 'live')..' Send satisfies an independent native-contract acceptor',function()
        local s,me,wr,tool,remote=scene();local a=Adapter.New({FF3Options={Engine={Persist=false}}},me,Ballistics)
        assert(a.RefreshState());local ball=assert(a.ReadBall())
        local shot=trajectory(request());shot.launchHead=ball.head.Position
        local accepted,received=0,nil
        function remote:FireServer(...)
            local args=table.pack(...)
            assert(args.n==4,'Native request requires exactly four arguments')
            assert(args[1]=='Clicked' and typeof(args[2])=='Vector3' and typeof(args[3])=='Vector3')
            assert((args[2]-ball.head.Position).Magnitude<.0001,'Request must originate at the sampled head')
            local direction=args[3]-args[2]
            assert(direction.Magnitude>9999 and direction.Magnitude<10001,'Expected distant aim point')
            assert(direction.Unit:Dot(shot.Velocity.Unit)>.99999,'Aim direction changed during serialization')
            assert(args[4]==shot.Power and args[4]>=1 and args[4]<=95)
            received=args;accepted=accepted+1
        end
        assert(a.Send(ball,shot,1,practice));assert(accepted==1 and received.n==4)
        assert(not a.Send(ball,shot,1,practice) and accepted==1,'A possession must not dispatch twice')
        assert(a.Stop())
    end)
    test((practice and 'practice' or 'live')..' Send rejects missing invalid or stale launch heads before dispatch',function()
        local s,me,wr,tool,remote,packets=scene();local a=Adapter.New({FF3Options={Engine={Persist=false}}},me,Ballistics)
        assert(a.RefreshState());local ball=assert(a.ReadBall());local shot=trajectory(request())
        local ok,why=a.Send(ball,shot,1,practice)
        assert(not ok and why=='LAUNCH_HEAD_REQUIRED' and #packets==0)
        for _,head in ipairs({false,'head',{X=0,Y=6,Z=0},Vector3.new(0/0,6,0),Vector3.new(math.huge,6,0)}) do
            shot.launchHead=head;ok,why=a.Send(ball,shot,1,practice)
            assert(not ok and why=='INVALID_LAUNCH_HEAD' and #packets==0)
        end
        shot.launchHead=ball.head.Position
        ball.head.Position=ball.head.Position+Vector3.new(1,0,0)
        ok,why=a.Send(ball,shot,1,practice)
        assert(not ok and why=='LAUNCH_POSE_CHANGED' and #packets==0)
        -- Rejected preflight validation must not consume the dispatch epoch.
        shot=trajectory(request({Head=ball.head.Position}));shot.launchHead=ball.head.Position
        assert(a.Send(ball,shot,1,practice) and #packets==1 and packets[1].n==4)
        assert(a.Stop())
    end)
end
test('transport rejects duplicate possession, stale launch pose and stopped owner',function()
    local s,me,wr,tool,remote,packets=scene();local a=Adapter.New({},me,Ballistics);assert(a.RefreshState())
    local shot=trajectory(request());shot.launchHead=me.Character:FindFirstChild('Head').Position
    local ball=assert(a.ReadBall());assert(a.Send(ball,shot,1,false));assert(not a.Send(ball,shot,1,false));assert(#packets==1)
    me.Character:FindFirstChild('Head').Position=Vector3.new(5,6,0);assert(not a.Send(ball,shot,2,false));assert(#packets==1)
    a.Stop();assert(not a.Send(ball,shot,3,false))
end)
test('ambiguous transport failure is attempted only once',function()
    local s,me,wr,tool,remote=scene();local n=0;function remote:FireServer() n=n+1;error('controlled transport failure') end
    local a=Adapter.New({},me,Ballistics);a.RefreshState();local ball=a.ReadBall();local shot=trajectory(request());shot.launchHead=ball.head.Position
    local ok,why=a.Send(ball,shot,1,false);assert(not ok and why=='AMBIGUOUS_NO_RETRY');assert(not a.Send(ball,shot,1,false) and n==1);a.Stop()
end)
for _,mode in ipairs({'Desktop','Mobile'}) do
    test(mode..' actual live planner solves without reflection or a Yuna instance',function()
        local s,me,wr,tool,remote,packets=scene()
        if mode=='Mobile' then s.input.GetPlatform=function() return Enum.Platform.IOS end;s.input.TouchEnabled=true end
        local sentinel={Enabled=true,LockedOnto='Yuna-owned',Angle=32};s.env.Yuna=sentinel
        getconnections=function() error('Reflection forbidden') end
        local c=assert(loadstring(Sources['games/ff3/auto_qb.lua']))({UI={Persist=false},FF3Options={AdaptiveAngle=false,History={Enabled=false},Engine={Persist=false,Formula='Coupled'}},RegisterCleanup=function() end})
        for _,variant in ipairs({'Bullet','Fit','Dime','CoverageJump'}) do
            local shot,why=c.PreviewReceiver(wr,variant);assert(shot,variant..': '..tostring(why));assert(shot.arrival and shot.velocity and shot.time>0)
            assert(c.Engine.q.AutoThrowType.Enabled==true and c.Engine.q.SelectedType=='Bullet','Private transaction not restored')
        end
        assert(c.Engine.q.Locked==nil or c.Engine.q.Locked==false);assert(sentinel.Angle==32 and sentinel.LockedOnto=='Yuna-owned')
        assert(#packets==0);assert(c.Stop('TEST'));getconnections=nil;assert(Mock.connections()==0)
    end)
    test(mode..' actual independent practice previews and sends one explicit attempt',function()
        local s,me,wr,tool,remote,packets=scene();game.PlaceId=81310542478972
        if mode=='Mobile' then s.input.GetPlatform=function() return Enum.Platform.IOS end;s.input.TouchEnabled=true end
        local c=assert(loadstring(Sources['games/ff3/practice.lua']))({UI={Persist=false},FF3Options={Engine={Persist=false}},RegisterCleanup=function() end})
        assert(c.Select(wr.Character));assert(c.Preview());assert(#packets==0)
        assert(c.Throw());assert(packets[1].n==4 and #packets==1);assert(not c.Throw());assert(#packets==1)
        assert(c.Stop('TEST'));assert(Mock.connections()==0)
    end)
end
test('actual planner observes manual tool activation and disconnects its scoped listener',function()
    local s,me,wr,tool,remote,packets,root,status,throwable=scene();status.Value='Pregame'
    local c=assert(loadstring(Sources['games/ff3/auto_qb.lua']))({UI={Persist=false},FF3Options={History={Enabled=false},Engine={Persist=false}},RegisterCleanup=function() end})
    s.services.RunService.Heartbeat:Fire()
    assert(c.Engine.StateCurrent(),c.GetReport())
    tool.Activated:Fire();assert(c.manualInput.untilAt>os.clock())
    assert(#packets==0);assert(c.Stop('TEST'));assert(Mock.connections()==0)
end)
test('passive compatibility probe observes state without input, GUI or transport',function()
    local s,me,wr,tool,remote,packets=scene()
    local before=Mock.connections();local c=assert(loadstring(Sources['diagnostics/ff3_engine_probe.lua']))({Duration=0})
    contains(c.GetReport(),'ACTIVE_ACTIONS|0');contains(c.GetReport(),'ObservedState');assert(c.IsStopped and #packets==0)
    assert(Mock.connections()==before and #s.pg:GetChildren()==0)
end)
test('manual practice tool activation reserves the possession before animation',function()
    local s,me,wr,tool,remote,packets=scene();game.PlaceId=81310542478972
    local c=assert(loadstring(Sources['games/ff3/practice.lua']))({UI={Persist=false},FF3Options={Engine={Persist=false}}})
    assert(c.Select(wr.Character));assert(c.Preview());tool.Activated:Fire()
    assert(not c.Throw() and #packets==0);contains(c.GetReport(),'MANUAL_THROW_OWNS_POSSESSION');assert(c.Stop('TEST'));assert(Mock.connections()==0)
end)
for _,place in ipairs({82866880824588,81310542478972}) do
    test('actual loader initializes the independent controller at '..place,function()
        local s,me,wr,tool,remote,packets=scene();game.PlaceId=place
        local c=loader({Sources=Sources,UI={Persist=false},FF3={History={Enabled=false},Engine={Persist=false}}})
        assert(c.State=='RUNNING',c.GetReport());contains(c.GetReport(),'YUNA_DEPENDENCY|NONE');assert(#packets==0)
        assert(c.Stop('TEST') and c.IsClean and Mock.connections()==0)
    end)
end
test('maintained legacy live entry delegates to the independent controller',function()
    local s,me,wr,tool,remote,packets=scene()
    local c=assert(loadstring(Sources['games/ff3/live.lua']))({SourceMode='BUNDLED',Sources=Sources,UI={Persist=false},FF3Options={History={Enabled=false},Engine={Persist=false}}})
    assert(c.Version=='PELICAN_FF3_V30');contains(c.GetReport(),'YUNA_DEPENDENCY|NONE')
    assert(#game.Fetches==0 and #packets==0 and c.Stop('TEST') and Mock.connections()==0)
end)
local function advance(s,seconds)
    for _=1,math.ceil(seconds/.2) do s.services.RunService.Heartbeat:Fire(.2) end
end
local function practice(s,mode,extra)
    game.PlaceId=81310542478972
    if mode=='Mobile' then s.input.GetPlatform=function() return Enum.Platform.IOS end;s.input.TouchEnabled=true end
    return assert(loadstring(Sources['games/ff3/practice.lua']))({UI={Persist=false},FF3Options={Engine={Persist=false},Practice=extra or {}}})
end
for _,mode in ipairs({'Desktop','Mobile'}) do
    test(mode..' built-in AUTO starts off, chooses a type, deduplicates, and rearms on reequip',function()
        local s,me,wr,tool,remote,packets=scene();local c=practice(s,mode)
        advance(s,2);assert(#packets==0 and not c.Automation.Enabled)
        assert(c.SetAuto(true));advance(s,2);assert(#packets==1 and packets[1].n==4,c.GetReport())
        assert(c.Automation.LastMode=='Bullet' and c.Automation.LastReason=='LEGACY_DIRECTION_RULE')
        advance(s,3);assert(#packets==1)
        tool.Parent=nil;advance(s,.2);tool.Parent=me.Character;advance(s,2);assert(#packets==2,c.GetReport())
        assert(c.SetAuto(false));tool.Parent=nil;advance(s,.2);tool.Parent=me.Character;advance(s,2);assert(#packets==2)
        assert(c.Stop('TEST') and Mock.connections()==0)
    end)
    test(mode..' practice AUTO respects typing, focus loss and manual tool ownership',function()
        local s,me,wr,tool,remote,packets=scene();local c=practice(s,mode,{AutoStart=true})
        s.input.Focused=Instance.new('TextBox');advance(s,2);assert(#packets==0)
        s.input.Focused=nil;s.input.WindowFocusReleased:Fire();advance(s,2);assert(#packets==0)
        s.input.WindowFocused:Fire();tool.Activated:Fire();advance(s,2);assert(#packets==0)
        contains(c.GetReport(),'MANUAL_THROW_OWNS_POSSESSION')
        assert(c.Stop('TEST') and Mock.connections()==0)
    end)
    test(mode..' practice AUTO waits on coverage then releases after separation opens',function()
        local s,me,wr,tool,remote,packets=scene()
        local db=Instance.new('Player');db.Name='Defender';db.UserId=3
        character(db,wr.Character:FindFirstChild('HumanoidRootPart').Position+Vector3.new(3,0,0))
        s.services.Players.Roster[#s.services.Players.Roster+1]=db
        local c=practice(s,mode,{AutoStart=true});advance(s,2)
        assert(#packets==0 and c.Automation.Covered==2,c.GetReport())
        for _,name in ipairs({'Head','HumanoidRootPart'}) do db.Character:FindFirstChild(name).Position=Vector3.new(400,6,400) end
        advance(s,.4);assert(#packets==1,c.GetReport());assert(c.Stop('TEST') and Mock.connections()==0)
    end)
    test(mode..' practice AUTO ambiguous transport stops and releases all listeners',function()
        local s,me,wr,tool,remote=scene();local n=0;function remote:FireServer() n=n+1;error('controlled AUTO failure') end
        local c=practice(s,mode,{AutoStart=true});advance(s,3)
        assert(n==1 and c.IsStopped() and not c.Automation.Enabled,c.GetReport());assert(Mock.connections()==0)
    end)
    test(mode..' built-in AUTO changes all five types using the historical arc/direction rule',function()
        local s,me,wr,tool,remote,packets=scene();local c=practice(s,mode,{AutoStart=true})
        local diagonal=Vector3.new(math.sqrt(1-.9^2)*22,0,.9*22)
        local cases={{'Low Arc',Vector3.new(0,0,22),'Fit'},{'High Arc',Vector3.new(0,0,22),'Dive'},
            {'Low Arc',diagonal,'Jump'},{'High Arc',diagonal,'Dime'},{'Low Arc',Vector3.new(22,0,0),'Bullet'}}
        for i,row in ipairs(cases) do
            if i>1 then tool.Parent=nil;advance(s,.2);tool.Parent=me.Character end
            for _,name in ipairs({'Head','HumanoidRootPart'}) do wr.Character:FindFirstChild(name).AssemblyLinearVelocity=row[2] end
            c.SetArc(row[1]);advance(s,2)
            assert(#packets==i and c.Automation.LastMode==row[3],row[3]..': '..c.GetReport())
        end
        assert(c.Stop('TEST') and Mock.connections()==0)
    end)
end
test('practice mode/arc/formula persist while automatic release never persists',function()
    local s,me,wr=scene();game.PlaceId=81310542478972
    local boot=assert(loadstring(Sources['games/ff3/practice.lua']))
    local c=boot({UI={Persist=false}});assert(c.Engine.q.Formula=='Legacy')
    assert(c.SetMode('Auto') and c.SetArc('High Arc') and c.SetAuto(true));assert(c.Stop('TEST'))
    local next=boot({UI={Persist=false}});assert(not next.Automation.Enabled and next.Engine.q.PracticeArc=='High Arc')
    assert(next.Engine.q.Formula=='Legacy' and next.SetMode('Dive'));assert(next.Stop('TEST') and Mock.connections()==0)
end)
test('practice reexecution tears down an armed owner and cancels pending release',function()
    local s,me,wr,tool,remote,packets=scene();local c=practice(s,'Desktop',{AutoStart=true});advance(s,.2)
    local next=practice(s,'Desktop');assert(c.IsStopped() and not next.Automation.Enabled)
    advance(s,3);assert(#packets==0);assert(next.Stop('TEST') and Mock.connections()==0)
end)
test('legacy formula reaches the actual main planner without Yuna dependencies',function()
    local s,me,wr,tool,remote,packets=scene()
    local c=assert(loadstring(Sources['games/ff3/auto_qb.lua']))({UI={Persist=false},FF3Options={AdaptiveAngle=false,History={Enabled=false},Engine={Persist=false,ManualType='Angle',Formula='Legacy'}}})
    local shot,why=c.PreviewReceiver(wr,'Bullet');assert(shot,why)
    contains(c.GetReport(),'FORMULA=Legacy');assert(#packets==0 and c.Stop('TEST') and Mock.connections()==0)
end)
test('practice external GUI destruction cancels an armed pending pass',function()
    local s,me,wr,tool,remote,packets=scene();local c=practice(s,'Desktop',{AutoStart=true})
    c.UI.Window.Parent:Destroy();advance(s,2)
    assert(c.IsStopped() and #packets==0 and Mock.connections()==0)
end)
test('invalid automatic practice options fail before acquiring any listeners',function()
    for _,options in ipairs({{AutoStart='yes'},{IncludeBots=1},{CoverageRadius=0/0},{CoverageRadius=31},{ReadyDelay=0}}) do
        local s=scene();assert(not pcall(practice,s,'Desktop',options));assert(Mock.connections()==0)
    end
end)
test('equipped-ball success has no stale wait reason',function()
    local s,me=scene();local a=Adapter.New({FF3Options={Engine={Persist=false}}},me,Ballistics)
    local ball,why=a.ReadBall();assert(ball and why==nil);a.Stop()
end)
test('validated legacy output fixes recorded-style endpoint rejection without widening tolerance',function()
    setup('Desktop');local count=0
    for _,case in ipairs(LegacyCases) do
        local r=request({Target=Vector3.new(0,6,case.Distance),Velocity=Vector3.new(case.VX,0,case.VZ),Power=85,Angle=45,Ping=.08,
            Mode=case.Mode,ManualType=case.ManualType,LeadX=case.LeadX,LeadY=case.LeadY,AutoCorrect=case.AutoCorrect})
        local shot=Ballistics.LegacyValidated(r)
        if shot then
            local direction=r.Target-r.Head
            local away=r.Velocity.Magnitude>0 and r.Velocity.Unit:Dot(direction.Unit)>.7
            local y=(away or r.Mode=='Jump') and r.LeadY or 0
            local lead=r.Velocity.Magnitude>0 and r.Velocity.Unit*r.LeadX or Vector3.zero
            local wanted=r.Target+r.Velocity*(shot.Time+r.Ping)+lead+Vector3.new(0,y,0)
            assert((shot.Arrival-wanted).Magnitude<.001 and shot.Power<=95)
            count=count+1
        end
    end
    assert(count>=240,'Unexpected regression in reachable corrected cases: '..count)
    print('LEGACY_VALIDATED '..count..' corrected reference cases within 0.001 studs')
end)
for _,mode in ipairs({'Desktop','Mobile'}) do
    test(mode..' MOD/TRUST are the only risk choices and old SAFE preferences migrate',function()
        local s=scene();s.env.PELICAN_FF3_RISK_MODE='SAFE'
        if mode=='Mobile' then s.input.GetPlatform=function() return Enum.Platform.IOS end;s.input.TouchEnabled=true end
        local c=assert(loadstring(Sources['games/ff3/auto_qb.lua']))({UI={Persist=false},FF3Options={History=false,Engine={Persist=false}}})
        contains(c.GetReport(),'RISK_MODE|MOD');assert(c.SetRiskMode('SAFE'));contains(c.GetReport(),'RISK_MODE|MOD')
        local button
        for _,o in ipairs(c.UI.Window.Parent:GetDescendants()) do if o.Name=='RiskMode' then button=o end end
        assert(button);button.Activated:Fire();contains(c.GetReport(),'RISK_MODE|TRUST')
        button.Activated:Fire();contains(c.GetReport(),'RISK_MODE|MOD')
        assert(c.Stop('TEST') and Mock.connections()==0)
    end)
end
test('a locally accepted request is explicitly reported not launched when the ball stays held',function()
    local s,me,wr,tool=scene();local r=Adapter.NewReceipt({tool=tool,model=me.Character},10)
    assert(Adapter.ObserveReceipt(r,10.5)=='API_ACCEPTED_UNCONFIRMED')
    contains(Adapter.ObserveReceipt(r,11.6),'BALL_STILL_HELD')
    r.ManualInput=true;assert(Adapter.ObserveReceipt(r,12)==r.State)
end)
test('launch confirmation requires the exact held handle leaving the original character',function()
    local s,me,wr,tool=scene();local r=Adapter.NewReceipt({tool=tool,model=me.Character},10)
    tool.Parent=workspace;tool:FindFirstChild('Handle').AssemblyLinearVelocity=Vector3.new(0,0,80)
    assert(Adapter.ObserveReceipt(r,10.2)=='AUTO_LAUNCH_OBSERVED')
end)
test('a later manual throw cannot confirm an automatic launch',function()
    local s,me,wr,tool=scene();local r=Adapter.NewReceipt({tool=tool,model=me.Character},10)
    r.ManualInput=true;tool.Parent=workspace;tool:FindFirstChild('Handle').AssemblyLinearVelocity=Vector3.new(0,0,80)
    contains(Adapter.ObserveReceipt(r,10.2),'AUTO_LAUNCH_UNCONFIRMED')
end)
test('another player carrying the exact ball does not establish a free launch',function()
    local s,me,wr,tool=scene();local r=Adapter.NewReceipt({tool=tool,model=me.Character},10)
    tool.Parent=wr.Character;tool:FindFirstChild('Handle').AssemblyLinearVelocity=Vector3.new(0,0,20)
    assert(Adapter.ObserveReceipt(r,10.2)=='API_ACCEPTED_UNCONFIRMED')
    contains(Adapter.ObserveReceipt(r,11.6),'AUTO_LAUNCH_UNCONFIRMED')
end)
test('all actual Legacy main preview variants pass unchanged strict endpoint checks',function()
    local s,me,wr=scene()
    local c=assert(loadstring(Sources['games/ff3/auto_qb.lua']))({UI={Persist=false},FF3Options={AdaptiveAngle=false,History=false,Engine={Persist=false,Formula='Legacy'}}})
    for _,mode in ipairs({'Bullet','Fit','Dime','CoverageJump'}) do
        local shot,why=c.PreviewReceiver(wr,mode);assert(shot,mode..': '..tostring(why))
    end
    assert(c.Stop('TEST') and Mock.connections()==0)
end)
test('MISS and BAD THROW feedback controls are visible and reject an absent attempt',function()
    for _,mode in ipairs({'Desktop','Mobile'}) do
        local s=scene()
        if mode=='Mobile' then s.input.GetPlatform=function() return Enum.Platform.IOS end;s.input.TouchEnabled=true end
        local c=assert(loadstring(Sources['games/ff3/auto_qb.lua']))({UI={Persist=false},FF3Options={History=false,Engine={Persist=false}}})
        local buttons={}
        for _,o in ipairs(c.UI.Window.Parent:GetDescendants()) do
            if o.Name=='MissFeedback' or o.Name=='BadThrowFeedback' then assert(o.Visible);buttons[#buttons+1]=o end
        end
        assert(#buttons==2 and not c.MarkThrow('MISS'))
        buttons[1].Activated:Fire();contains(buttons[1].Text,'NO AUTO THROW')
        assert(c.Stop('TEST') and Mock.connections()==0)
    end
end)
test('user feedback persists separately from observations and catch outcomes',function()
    local s=scene()
    local c=assert(loadstring(Sources['games/ff3/auto_qb.lua']))({UI={Persist=false},FF3Options={Engine={Persist=false}}})
    local id=c.history.Append('throw',{Source='AUTO_QB',Catch='UNKNOWN',Api='API_ACCEPTED_UNCONFIRMED'})
    assert(id and c.history.AttachObservation(id,{ObservedOutcome='UNKNOWN'}))
    assert(c.history.AttachFeedback(id,{Rating='MISS',Source='USER_REPORTED'}))
    local found
    for _,r in ipairs(c.history.Records()) do if r.Id==id then found=r end end
    assert(found.Payload.UserFeedback.Rating=='MISS' and found.Payload.Catch=='UNKNOWN' and found.Payload.Observation.ObservedOutcome=='UNKNOWN')
    assert(c.history.AttachFeedback(id,{Rating='BAD_THROW',Source='USER_REPORTED'}))
    assert(found.Payload.UserFeedback.Rating=='BAD_THROW');assert(c.Stop('TEST') and Mock.connections()==0)
end)
test('feedback buttons annotate the latest recorded automatic attempt in the current session',function()
    local s=scene()
    local c=assert(loadstring(Sources['games/ff3/auto_qb.lua']))({UI={Persist=false},FF3Options={Engine={Persist=false}}})
    local id=c.history.Append('throw',{Source='AUTO_QB',Catch='UNKNOWN',Api='API_ACCEPTED_UNCONFIRMED'})
    local button
    for _,o in ipairs(c.UI.Window.Parent:GetDescendants()) do if o.Name=='BadThrowFeedback' then button=o end end
    button.Activated:Fire();contains(button.Text,'SAVED');contains(c.GetReport(),'USER_FEEDBACK|BAD_THROW')
    assert(c.Feedback.ThrowId==id and c.Feedback.Status=='SAVED_TO_HISTORY')
    assert(c.Stop('TEST') and Mock.connections()==0)
end)
