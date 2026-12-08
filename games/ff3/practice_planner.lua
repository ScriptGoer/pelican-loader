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
