-- Compatibility entry: maintained live.lua uses the independent V29 engine.
-- Historical Yuna-wrapper source remains in immutable pre-V27 releases.
local context=... or {}
assert(type(context)=='table','FF3 context must be a table')
assert(game.PlaceId==82866880824588,'Observed FF3 live place required')
local source
if context.SourceMode=='BUNDLED' or context.Sources~=nil then
    source=context.Sources and context.Sources['games/ff3/auto_qb.lua']
else
    local base=context.BaseUrl or 'https://raw.githubusercontent.com/ScriptGoer/pelican-loader'
    local ref=context.Ref or '9379ad2e89c11d7caa648aa8a51c545c749b817f'
    assert(type(base)=='string' and base:match('^https://[^/%s]+/.+') and not base:find('[?#\\%s@]'),'Invalid repository URL')
    assert(type(ref)=='string' and ref:match('^[%w_%.%-]+$') and ref~='.' and ref~='..','Invalid release ref')
    source=game:HttpGet(base..'/'..ref..'/games/ff3/auto_qb.lua')
end
assert(type(source)=='string' and source~='','Independent FF3 source missing')
if context.IsCancelled and context.IsCancelled() then error('FF3 initialization cancelled') end
local chunk,why=loadstring(source,'@pelican-independent-live')
assert(chunk,why)
return chunk(context)
