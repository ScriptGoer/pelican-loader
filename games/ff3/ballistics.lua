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
return B
