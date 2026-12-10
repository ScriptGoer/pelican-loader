-- Native launch geometry regression. Raw historical fixtures remain in engine_spec.
local function nativeRequest(changes)
    local head=Vector3.new(13,9,-20)
    local r={Head=head,Target=head+Vector3.new(0,0,120),Velocity=Vector3.zero,
        Power=95,Angle=45,ManualType='Power',Gravity=28,LaunchModel='Native'}
    for key,value in pairs(changes or {}) do r[key]=value end
    return r
end
local function checkNativeGeometry(r)
    local shot,why=Ballistics.Solve(r)
    assert(shot,why)
    assert(shot.LaunchModel=='Native','Native request returned another launch model')
    assert((shot.Origin-r.Head-shot.Velocity.Unit*5).Magnitude<.000001,'Native launch offset mismatch')
    assert(math.abs((shot.Origin-r.Head).Magnitude-5)<.000001,'Native origin is not exactly five studs from head')
    local velocity=Vector3.new(r.Velocity.X,0,r.Velocity.Z)
    local lead=velocity.Magnitude>0 and velocity.Unit*(r.LeadX or 0) or Vector3.zero
    local target=r.Target+velocity*(shot.Time+(r.Ping or 0))+lead+Vector3.new(0,r.LeadY or 0,0)
    local arrival=shot.Origin+shot.Velocity*shot.Time-Vector3.new(0,.5*(r.Gravity or 28)*shot.Time^2,0)
    assert((arrival-target).Magnitude<.001,'Native projectile misses the independently predicted target')
    assert((shot.Arrival-arrival).Magnitude<.000001 and shot.Residual<.001)
    assert(shot.Power>=1 and shot.Power<=95 and math.abs(shot.Velocity.Magnitude-shot.Power)<.001)
    assert(shot.Time>=.05 and shot.Time<=(r.MaxFlight or 8) and shot.Evaluations<400)
    return shot
end

test('native stationary interception starts at head plus five velocity-direction studs',function()
    setup('Desktop');checkNativeGeometry(nativeRequest())
end)
test('native moving interception preserves explicit ping and route/vertical leads',function()
    setup('Desktop')
    for _,velocity in ipairs({Vector3.new(22,0,0),Vector3.new(-12,8,18),Vector3.new(0,0,-22),Vector3.new(0,0,22)}) do
        checkNativeGeometry(nativeRequest({Velocity=velocity,Ping=.12,LeadX=6,LeadY=8}))
    end
end)
test('native Power geometry works across short, lateral, retreating and long routes',function()
    setup('Desktop')
    local cases={{20,40,Vector3.zero},{50,65,Vector3.new(-12,0,0)},
        {120,95,Vector3.new(22,0,0)},{160,95,Vector3.new(0,0,22)},{220,95,Vector3.new(0,0,-22)}}
    for _,case in ipairs(cases) do
        local r=nativeRequest({Power=case[2],Velocity=case[3],Ping=.08,LeadX=3,LeadY=4})
        r.Target=r.Head+Vector3.new(case[1]*.2,0,case[1])
        local shot=checkNativeGeometry(r)
        assert(math.abs(shot.Power-case[2])<.000001,'Native Power input was changed')
    end
end)
test('native Angle geometry returns bounded integer power with consistent endpoints',function()
    setup('Desktop')
    local cases={{35,45,Vector3.zero},{100,35,Vector3.new(-10,0,10)},
        {180,45,Vector3.new(15,0,0)},{200,50,Vector3.zero},{100,20,Vector3.zero}}
    for _,case in ipairs(cases) do
        local r=nativeRequest({ManualType='Angle',Angle=case[2],Velocity=case[3],Ping=.08,LeadX=3,LeadY=5})
        r.Target=r.Head+Vector3.new(0,0,case[1])
        assert(checkNativeGeometry(r).Power%1==0,'Native Angle power is not integral')
    end
end)
test('native sampler reproduces an independently constructed ballistic trajectory',function()
    setup('Desktop')
    local head=Vector3.new(3.4882800579071045,7.489992618560791,179.56251525878906)
    local launch=Vector3.new(65.31986236572266,19.72315216064453,66.10077667236328)
    local time=1.4
    local origin=head+launch.Unit*5
    local target=origin+launch*time-Vector3.new(0,14*time*time,0)
    local shot=checkNativeGeometry(nativeRequest({Head=head,Target=target,Power=launch.Magnitude}))
    assert(math.abs(shot.Time-time)<.00001 and (shot.Velocity-launch).Magnitude<.001)
end)
test('native malformed, infeasible and sub-offset geometry return controlled reasons',function()
    setup('Desktop')
    local changes={{LaunchModel='Unknown'},{Head=false},{Velocity=3},{Power=0},{Power=0/0},
        {ManualType='Unknown'},{Angle=90},{Gravity=0},{Ping=2},{MaxFlight=.01},
        {Velocity=Vector3.new(81,0,0)},{Target=Vector3.new(10000,9,10000)}}
    for _,change in ipairs(changes) do
        local shot,why=Ballistics.Solve(nativeRequest(change))
        assert(shot==nil and type(why)=='string','Invalid native case did not return a reason')
    end
    for _,distance in ipairs({0,1,4}) do
        local r=nativeRequest();r.Target=r.Head+Vector3.new(0,0,distance)
        local shot,why=Ballistics.Solve(r)
        assert(shot==nil and type(why)=='string','Degenerate native geometry was accepted')
    end
end)
test('native opt-in does not rewrite the historical default launch model',function()
    setup('Desktop')
    local r=nativeRequest();r.LaunchModel=nil
    local historical,why=Ballistics.Solve(r);assert(historical,why)
    local native=checkNativeGeometry(nativeRequest())
    assert((historical.Origin-native.Origin).Magnitude>1,'Historical/default geometry was silently replaced')
end)
for _,formula in ipairs({'Legacy','Coupled'}) do
    test('active '..formula..' adapter previews and reports the native launch model',function()
        local s,me,wr=scene()
        local adapter=Adapter.New({FF3Options={Engine={Persist=false,Formula=formula}}},me,Ballistics)
        for _,mode in ipairs({'Bullet','Fit','Dime','Jump','Dive'}) do
            local shot,why=adapter.Preview(wr.Character,mode);assert(shot,mode..': '..tostring(why))
            assert(shot.LaunchModel=='Native')
            assert((shot.launchHead-me.Character:FindFirstChild('Head').Position).Magnitude<.000001)
            assert((shot.Origin-shot.launchHead-shot.Velocity.Unit*5).Magnitude<.000001)
        end
        contains(adapter.GetReport(),'LAUNCH_MODEL=NATIVE_HEAD_PLUS_5_DIRECTION')
        assert(adapter.Stop() and Mock.connections()==0)
    end)
end
