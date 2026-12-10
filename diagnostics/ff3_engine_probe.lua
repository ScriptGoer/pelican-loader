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
-- Passive FF3 compatibility probe: no GUI, input, remotes, hooks or setting writes.
local supplied=... or {}
assert(type(supplied)=='table','Probe options must be a table')
local duration=supplied.Duration or 3
assert(type(duration)=='number' and duration==duration and duration>=0 and duration<=30,'Duration must be 0..30 seconds')
assert(game.PlaceId==82866880824588 or game.PlaceId==81310542478972,'Observed FF3 place required')
local env=type(getgenv)=='function' and getgenv() or _G
local key='PELICAN_FF3_ENGINE_PROBE'
local old=env[key]
if old then assert(type(old.Stop)=='function' and old.Stop('REPLACED')==true,'Prior probe cleanup not confirmed') end
local me=assert(game:GetService('Players').LocalPlayer,'Player required')
local engine=PelicanFF3.New({FF3Options={Engine={Persist=false,StatePath=supplied.StatePath}}},me,PelicanBallistics)
local c={Version='PELICAN_FF3_ENGINE_PROBE_V1',IsStopped=false}
local rows,connection={},nil
local started,nextAt=os.clock(),0
function c.GetReport()
    return table.concat({c.Version,'PLACE|'..game.PlaceId,'ACTIVE_ACTIONS|0','YUNA_DEPENDENCY|NONE',engine.GetReport(),table.concat(rows,'\n')},'\n')
end
function c.Stop()
    c.IsStopped=true
    if connection then local ok=pcall(function() connection:Disconnect() end);if not ok then return false end;connection=nil end
    engine.Stop();env.PELICAN_FF3_ENGINE_PROBE_REPORT=c.GetReport()
    if env[key]==c then env[key]=nil end
    return true
end
local function sample()
    if c.IsStopped then return end
    local current=engine.RefreshState()
    local ball,why=engine.ReadBall()
    if #rows<32 then
        rows[#rows+1]='SAMPLE|'..string.format('%.2f',os.clock()-started)..' state='..tostring(current)
            ..' path='..(current and engine.state.Root:GetFullName() or 'NONE')
            ..' status='..(current and tostring(engine.state.Status.Value) or engine.StateStatus)
            ..' throwable='..(current and tostring(engine.state.Throwable.Value) or 'UNKNOWN')
            ..' ball='..(ball and ball.tool:GetFullName() or tostring(why))
    end
end
env[key]=c
local ok,why=pcall(function()
    sample()
    if duration==0 then c.Stop();return end
    connection=game:GetService('RunService').Heartbeat:Connect(function()
        if c.IsStopped then return end
        if os.clock()-started>=duration then c.Stop();return end
        if os.clock()<nextAt then return end;nextAt=os.clock()+.25
        local good,problem=pcall(sample)
        if not good then rows[#rows+1]='ERROR|'..tostring(problem);c.Stop() end
    end)
end)
if not ok then c.Stop();error(why) end
return c
