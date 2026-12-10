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
