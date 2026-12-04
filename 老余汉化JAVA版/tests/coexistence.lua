-- Exercise both package load orders and both wrapper execution orders.
require=function() end
local language="CN"
Translator={getLanguage=function()return {name=function()return language end}end}
getText=function(key)return "ZH:"..key end
local events={}
local function event()return {Add=function(f)events[#events+1]=f end}end
Events={OnGameBoot=event(),OnMainMenuEnter=event(),OnGameStart=event()}
MainOptions={addModOptionsPanel=function()return true end}

local function exercise(first,second)
    _G.LaoYuModOptionsPatchV3=nil;_G.LaoYuJavaModOptionsPatchV1=nil
    language="CN";events={}
    PZAPI={ModOptions={Data={}}}
    function PZAPI.ModOptions:create(id,name)
        local options={modOptionsID=id,name=name,data={}}
        self.Data[#self.Data+1]=options
        return options
    end
    MainOptions.addModOptionsPanel=function()return true end
    dofile(first);dofile(second)
    local viewpoint=PZAPI.ModOptions:create("Viewpoint","Viewpoint")
    local standard=PZAPI.ModOptions:create("CleanUI","Clean UI")
    local unrelated=PZAPI.ModOptions:create("Other","Untouched")
    viewpoint.data={{id="lootMenu",name="Show the loot menu",tooltip="In first and third person, what you aim at within reach is outlined and its items listed beside the crosshair. Off: the game's own loot window only."}}
    for _,order in ipairs({{"LaoYuModOptionsPatchV3","LaoYuJavaModOptionsPatchV1"},{"LaoYuJavaModOptionsPatchV1","LaoYuModOptionsPatchV3"}}) do
        for _,lang in ipairs({"CN","EN","CN","EN"}) do
            language=lang
            for _,key in ipairs(order) do _G[key].refresh() end
            MainOptions:addModOptionsPanel()
            if lang=="CN" then
                assert(viewpoint.name=="UI_LaoYu_ModOptionsTitle_Viewpoint","Viewpoint title: "..viewpoint.name)
                assert(string.find(viewpoint.data[1].name,"ZH:UI_LaoYu_ModOptionsText_Viewpoint",1,true)==1,"Viewpoint field: "..viewpoint.data[1].name)
                assert(standard.name=="UI_LaoYu_ModOptionsTitle_CleanUI","Clean UI title: "..standard.name)
            else
                assert(viewpoint.name=="Viewpoint","EN Viewpoint title: "..viewpoint.name)
                assert(viewpoint.data[1].name=="Show the loot menu","EN Viewpoint field: "..viewpoint.data[1].name)
                assert(standard.name=="Clean UI","EN Clean UI title: "..standard.name)
            end
            assert(unrelated.name=="Untouched")
        end
    end
end
exercise("build/tests/ordinary.lua","build/tests/java.lua")
exercise("build/tests/java.lua","build/tests/ordinary.lua")
print("PASS_BOTH_PACKAGES_LOAD_ORDERS_AND_LANGUAGE_SWITCHES")
