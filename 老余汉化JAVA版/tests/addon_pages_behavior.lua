EVENT_CALL("OnGameBoot");EVENT_CALL("OnMainMenuEnter");LaoYuJavaModOptionsPatchV1.refresh()
local function cjk(text)return type(text)=="string" and text:find("[^\1-\127]")~=nil end
local function page(id)local p=PZAPI.ModOptions:getOptions(id);assert(p,id);return p end
local function rows(p)
    local named,titled,described=0,0,0
    for _,row in ipairs(p.data)do
        if row.id then
            named=named+1;assert(cjk(row.name),p.modOptionsID.."/"..row.id.." name: "..tostring(row.name))
            if row.tooltip then assert(cjk(getText(row.tooltip)),p.modOptionsID.."/"..row.id.." tooltip: "..tostring(row.tooltip))end
            if row.type=="combobox" and p.modOptionsID~="isometricnomore" then for _,value in ipairs(row.values)do assert(cjk(value) and not value:find("%a"),p.modOptionsID.."/"..row.id.." "..value)end end
        elseif row.type=="title" then titled=titled+1;assert(cjk(row.name),"group "..tostring(row.name))
        elseif row.type=="description" then described=described+1;assert(cjk(getText(row.text)),"description")end
    end
    return named,titled,described
end
local fishing=page("FishingView")
assert(cjk(getText(fishing.name)) and not getText(fishing.name):find("%a"))
local n,t,d=rows(fishing);assert(n==3 and t==0 and d==0,"fishing "..n)
assert(fishing:getOption("biteSpeed").values[2]==getText("UI_LaoYu_Fishing_Combo_biteSpeed_2"))
local hills=page("ViewpointRollingHills")
assert(cjk(getText(hills.name)))
n,t,d=rows(hills);assert(n==3 and t==1 and d==6,"hills "..n.."/"..t.."/"..d)
assert(hills:getOption("terrainSource").values[3]==getText("UI_LaoYu_RollingHills_Combo_terrainSource_3") and #hills:getOption("height").values==3)
local rc=page("ViewpointRightClick")
n,t,d=rows(rc);assert(n==2 and cjk(getText(rc.name)),"rightclick "..n)
local inm=page("isometricnomore")
n,t,d=rows(inm);assert(n==39 and t==6 and d==2 and cjk(getText(inm.name)),"inm "..n.."/"..t.."/"..d)
local inmDescriptions=0
for _,row in ipairs(inm.data)do if row.type=="button" then assert(cjk(row.name) or row.id=="padReset",tostring(row.id))end end
-- English: the hard-coded pages return to the upstream wording
TEST_LANGUAGE("EN");LaoYuJavaModOptionsPatchV1.refresh()
for _,id in ipairs({"FishingView","ViewpointRollingHills","isometricnomore"})do
    local p=page(id);assert(not cjk(getText(p.name)),id)
    if id~="isometricnomore" then
        for _,row in ipairs(p.data)do
            assert(not cjk(row.name) and not cjk(row.tooltip) and not cjk(row.text),id.."/"..tostring(row.id))
            for _,value in ipairs(row.values or {})do assert(not cjk(value),id)end
        end
    end
end
assert(page("FishingView").name=="Viewpoint Fishing" and page("ViewpointRollingHills"):getOption("terrainSource").values[1]=="Rolling Hills")
TEST_LANGUAGE("CN");LaoYuJavaModOptionsPatchV1.refresh()
assert(cjk(getText(page("ViewpointRollingHills").name)))
print("PASS_REAL_ADDON_PAGES FISHING=3 ROLLING_HILLS=3 RIGHT_CLICK=2 ISOMETRIC_NO_MORE NAMES_TOOLTIPS_GROUPS_COMBOS_AND_ENGLISH_RESTORE")
