local P=LaoYuPzoptLocalization
local fixture=PZOPT_UPDATE_FIXTURE
local memory=fixture.memory
assert(#memory.entries==9)
assert(P.translate(string.upper(memory.title))==getText(LaoYuPzoptData[memory.title].key))
local expected={
    gcHeap={"auto","game","4096","6144","8192","12288","16384","24576","32768","40960","49152","57344","65536"},
    gcMode={"g1","auto","stock"},
    gcPauseMs={"0","5","10","25","50","100"},
    gcSlackQueue={"slack","off","swap","hold"},
    mirrorsCutawayHoldMs={"0","750","1500"},
    entityShadowFormPct={"0","25","50","75","100"},
    entityShadowAoPct={"0","30","60","100"},
    mirrorsPropGlassPct={"15","25","40","60"},
    ripplesStrengthPct={"50","100","150","200"},
    ripplesPerSec={"80","160","320","640"},
    ripplesMode={"alu","tiled","world","sim","field","loop"},
}
local testedChoices=0
local testedRows=0
local entries={memory.entries[1],memory.entries[2],memory.entries[3],memory.entries[4],memory.entries[5],memory.entries[6],memory.entries[7],memory.entries[8],memory.entries[9],fixture.floor,fixture.mirror}
assert(#fixture.added==17)
for _,entry in ipairs(fixture.added)do entries[#entries+1]=entry end
for _,entry in ipairs(entries) do
    local label,tip,key=entry.label,entry.tip,entry.key
    local control=TEST_ELEMENT({options=entry.choices or {},selected=1})
    MainOptions.instance.pzoptPanel:addChild(control)
    local option=GameOption:new("pzopt."..key,control)
    assert(option.name=="pzopt."..key and option.control==control)
    control:drawText(label,0,0,1,1,1,1,UIFont.CodeSmall)
    assert(control.shown==getText(LaoYuPzoptData[label].key) and control.shownFont==UIFont.Small)
    control:drawText(tip,0,0,1,1,1,1,UIFont.CodeSmall)
    assert(control.shown==getText(LaoYuPzoptData[tip].key))
    if entry.choices then
        assert(#entry.choices==#expected[key])
        for i,value in ipairs(entry.choices) do
            assert(value==expected[key][i])
            control.selected=i
            local caption=entry.note and entry.note[value] or value
            control:drawText(caption,0,0,1,1,1,1,UIFont.CodeSmall)
            assert(control.shown==P.translate(caption,control))
            assert(control.options[control.selected]==value)
            testedChoices=testedChoices+1
        end
    end
    assert(entry.label==label and entry.tip==tip and entry.key==key)
    LANG="EN"
    control:drawText(label,0,0,1,1,1,1,UIFont.CodeSmall)
    assert(control.shown==label and control.shownFont==UIFont.CodeSmall)
    LANG="CN"
    testedRows=testedRows+1
end
assert(testedRows==28 and testedChoices==56)
assert(#keyBinding==4 and keyBinding[3].value=="Toggle performance overlay" and keyBinding[3].key==67)
assert(keyBinding[1].key==17 and keyBinding[2].key==66 and keyBinding[4].key==44)
assert(DEFAULT_TEXTS["UI_optionscreen_binding_Toggle performance overlay"]=="Toggle Performance Overlay")
assert(getText("UI_optionscreen_binding_"..keyBinding[3].value)==P.translate("Toggle Performance Overlay"))
for _,value in ipairs({"gcHeap","luaGcNoop","gcHeapFixed","gcPreTouch","gcMode","g1","gcPauseMs","gcG1Tuned","gcSlack","gcSlackQueue","floorDecalsPerFrame","mirrorsCutawayHoldMs","UI_optionscreen_binding_","collect","4 GB","64 GB"}) do
    assert(P.translate(value)==value,"changed technical value: "..value)
end
print("PASS_REAL_PZOPT_FD0_SETTINGS=28 CHOICES=56 RAW_VALUES_KEYS_LANGUAGE_AND_F9")
