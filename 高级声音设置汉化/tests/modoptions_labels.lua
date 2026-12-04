local callbacks = {}
local function event()
    return { Add = function(f) table.insert(callbacks, f) end }
end
Events = { OnGameBoot = event(), OnMainMenuEnter = event(), OnGameStart = event() }
local lang = 'CN'
getTextOrNull = function(key)
    if lang == 'EN' then return 'Horn Volume' end
    return 'translated'
end
local called = 0
local callback = function() called = called + 1 end
local horn = { name='Horn Volume', value=65, onChange=callback }
local reversing = { name='already translated by another mod', value=30, onChange=callback }
local ladder = { name='Ladder Climb Volume', value=20, onChange=callback }
local roof = { name='Roof Landing Volume', value=75, onChange=callback }
local dict = {horn=horn, reversing=reversing, ladder=ladder, roofLanding=roof}
local group = {data={{type='title',name='Sound Volumes'}},getOption=function(self,id) return dict[id] end}
PZAPI = {ModOptions={getOptions=function(self,id) assert(id=='RollingRefugeSoundVolumes'); return group end}}
dofile('Contents/mods/高级声音设置汉化/42/media/lua/client/AdvancedSoundCN_ModOptionsLabels.lua')
assert(#callbacks==3)
lang='EN'; callbacks[1](); assert(horn.name=='Horn Volume')
lang='CN'; callbacks[1]()
assert(horn.name=='UI_AdvancedSoundCN_RollingRefuge_Horn')
assert(ladder.name=='UI_AdvancedSoundCN_RollingRefuge_Ladder')
assert(roof.name=='UI_AdvancedSoundCN_RollingRefuge_RoofLanding')
assert(group.data[1].name=='UI_AdvancedSoundCN_RollingRefuge_Volumes')
assert(reversing.name=='already translated by another mod')
assert(horn.value==65 and reversing.value==30 and ladder.value==20 and roof.value==75)
assert(horn.onChange==callback and reversing.onChange==callback and called==0)
callbacks[2](); callbacks[3]()
PZAPI=nil; callbacks[1]()
print('PASS ModOptions: labels only; values and callbacks preserved; missing mod, other language, other translation and repeated events safe')
