local P=LaoYuPzoptLocalization
local original=LayoutFixture.clip
local count=LaoYuPzoptHookLayout(LayoutFixture,P.layoutFactory)
assert(count>=2,"upstream local layout helpers not found")
assert(LayoutFixture.clip==original,"root function identity changed")
getTextManager=function()return {MeasureStringX=function(_,_,s)return measure(s)end}end
local function check(value)
    assert(not value:find("[A-Za-z]"),"English fragment: "..value)
    assert(measure(value)<=48,"line exceeds requested width")
end
P.depth=1
local source="Stutter while driving"
local full=P.translate(source)
check(LayoutFixture.clip("small",source,48))
local lines=LayoutFixture.wrap(source,"small",48)
assert(#lines>=2,"Chinese did not wrap")
assert(table.concat(lines,"")==full,"wrap lost translated characters")
for _,line in ipairs(lines)do check(line)end
local measurements=MEASURE_CALLS
for i=1,600 do
    LayoutFixture.clip("small",source,48)
    LayoutFixture.wrap(source,"small",48)
end
assert(MEASURE_CALLS==measurements,"unchanged layout recomputed widths")
local changed=LayoutFixture.clip("small",source,24)
assert(measure(changed)<=24,"resized layout stale")
P.depth=0
assert(LayoutFixture.clip("small",source,500)==source,"unscoped text changed")
LANG="EN";P.depth=1
assert(LayoutFixture.clip("small",source,500)==source,"English changed")
local plain=LayoutFixture.wrap(source,"small",500)
assert(#plain==1 and plain[1]==source,"English wrapped differently")
LANG="CN";P.depth=0
assert(LaoYuPzoptHookLayout(LayoutFixture,P.layoutFactory)==0,"helpers patched twice")
print("PASS_REAL_PZOPT_LAYOUT_HELPERS_CN_WIDTH_LANGUAGE_IDENTITY_AND_600_CACHED_FRAMES")
