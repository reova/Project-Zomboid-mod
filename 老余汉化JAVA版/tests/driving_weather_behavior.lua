local P=LaoYuWeatherLocalization
EVENT_CALL("OnGameBoot")
LaoYuJavaModOptionsPatchV1.refresh();P.install()
local function cjk(text)return type(text)=="string" and text:find("[^\1-\127]")~=nil end
local function check(id,options,rows)
    local page=PZAPI.ModOptions:getOptions(id)
    assert(page,id)
    assert(page.name=="UI_LaoYu_ModOptionsTitle_"..id and cjk(getText(page.name)),id.." title "..tostring(page.name))
    local named,tipped,titled,described=0,0,0,0
    for _,row in ipairs(page.data) do
        if row.id then
            named=named+1
            assert(cjk(row.name) and row.name==getText("UI_LaoYu_ModOptionsText_"..id.."_"..row.id.."_Name"),id.."/"..row.id.." name: "..tostring(row.name))
            if row.tooltip then
                tipped=tipped+1
                assert(cjk(row.tooltip) and row.tooltip==getText("UI_LaoYu_ModOptionsText_"..id.."_"..row.id.."_Tooltip"),id.."/"..row.id.." tooltip")
            end
            if row.type=="combobox" then
                assert(#row.values>0,id.."/"..tostring(row.id).." has no values")
                for _,value in ipairs(row.values) do assert(cjk(value),id.."/"..row.id.." value "..tostring(value)) end
            end
        elseif row.type=="title" then titled=titled+1;assert(cjk(row.name),id.." group "..tostring(row.name))
        elseif row.type=="description" then described=described+1;assert(cjk(row.text),id.." description")
        end
    end
    assert(named==options and tipped==options-(id=="ViewpointTrueWeathers" and 1 or 0),id.." options "..named.."/"..tipped)
    assert(titled==rows.title and described==rows.description,id.." rows "..titled.."/"..described)
    return page
end
local drive=check("ImmersiveDrivingCamera",27,{title=11,description=0})
local weather=check("ViewpointTrueWeathers",54,{title=9,description=1})
local light=check("ViewpointTrueLighting",12,{title=4,description=1})
-- the options still work: ids, values and bounds are untouched by the display layer
assert(weather:getOption("quality"):getValue()==3 and weather:getOption("quality").values[3]==getText("UI_LaoYu_Weather_Combo_quality_3"))
assert(light:getOption("flashMotion").values[3]==getText("UI_LaoYu_Lighting_Combo_flashMotion_3"))
assert(weather:getOption("precipitation").values[1]==getText("UI_LaoYu_Weather_Combo_precipitation_1"))
assert(drive:getOption("follow"):getValue()==true and drive:getOption("accelerationStrength"):getValue()==100)
assert(weather:getOption("lightningBrightness").tooltip==nil and weather:getOption("lightningBrightness").max==1.5)
drive.apply()
-- wiper mode said over the player's head
HALO_TEXT=nil
local a,b,c=HaloTextHelper.addText(nil,"Wipers: slow")
assert(HALO_TEXT==getText("UI_LaoYu_Weather_Wipers_Slow") and cjk(HALO_TEXT) and a==5 and b==false and c=="tail")
for _,mode in ipairs({"automatic","off","fast"}) do HaloTextHelper.addText(nil,"Wipers: "..mode);assert(cjk(HALO_TEXT)) end
HaloTextHelper.addText(nil,"Unrelated notice");assert(HALO_TEXT=="Unrelated notice")
-- English: every displayed text is back to the upstream wording
TEST_LANGUAGE("EN");LaoYuJavaModOptionsPatchV1.refresh()
for _,id in ipairs({"ImmersiveDrivingCamera","ViewpointTrueWeathers","ViewpointTrueLighting"}) do
    local page=PZAPI.ModOptions:getOptions(id)
    assert(not cjk(getText(page.name)),id)
    for _,row in ipairs(page.data) do
        assert(not cjk(row.name) and not cjk(row.tooltip) and not cjk(row.text),id.."/"..tostring(row.id))
        for _,value in ipairs(row.values or {}) do assert(not cjk(value),id.."/"..tostring(row.id)) end
    end
end
assert(PZAPI.ModOptions:getOptions("ViewpointTrueWeathers").name=="True Weathers & Lighting: weather")
assert(PZAPI.ModOptions:getOptions("ViewpointTrueWeathers"):getOption("haze").values[3]=="Realistic")
HaloTextHelper.addText(nil,"Wipers: slow");assert(HALO_TEXT=="Wipers: slow")
TEST_LANGUAGE("CN");LaoYuJavaModOptionsPatchV1.refresh()
assert(cjk(getText(PZAPI.ModOptions:getOptions("ViewpointTrueWeathers").name)))
print("PASS_REAL_DRIVING_OPTIONS=27 WEATHER_OPTIONS=54 LIGHTING_OPTIONS=12 NAMES_TOOLTIPS_GROUPS_DESCRIPTIONS_COMBOS")
print("PASS_WIPER_HALO_TEXT_AND_ENGLISH_RESTORE")
