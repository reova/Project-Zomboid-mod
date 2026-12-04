local P=LaoYuPzoptLocalization
local savedGetter=getPerformance
local savedMods=getActivatedMods
local originalPcall=pcall
local caught,queried=0,0
pcall=function(...)
    local ok,result=originalPcall(...)
    if not ok then caught=caught+1 end
    return ok,result
end
local modActive=false
getActivatedMods=function()return {contains=function(_,id)return modActive and id=="PZ_Optimization"end}end
local function verify(getter,expected)
    getPerformance=getter
    P.install()
    assert(P.enabled==expected,"wrong optional API state")
    assert(caught==0,"optional probe raised a protected exception")
end
verify(nil,false)
verify(false,false)
verify(function()return nil end,false)
verify(function()return {}end,false)
verify(function()return {hasPzoptOptions=false}end,false)
verify(function()return {hasPzoptOptions="not callable"}end,false)
verify(function()return {hasPzoptOptions=function()queried=queried+1;return false end}end,false)
verify(function()return {hasPzoptOptions=function()queried=queried+1;return true end}end,true)
modActive=true
verify(nil,true)
verify(function()return {}end,true)
modActive=false
verify(nil,false)
verify(savedGetter,true)
assert(queried==2,"called an unavailable API")
pcall=originalPcall;getPerformance=savedGetter;getActivatedMods=savedMods
P.install()
print("PASS_PZOPT_OPTIONAL_API_PROBE_CASES=12 CAUGHT_EXCEPTIONS=0")
