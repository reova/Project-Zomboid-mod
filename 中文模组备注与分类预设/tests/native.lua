local E = require "CNModPresets/Engine"
local count=0
local function same(a,b,label)
    count=count+1;assert(a==b,label..": "..tostring(a).." ~= "..tostring(b))
end
same(NATIVE_IDS.modtag,true,"native discovery of ModTag")
same(NATIVE_IDS.ModFolders,true,"native discovery of ModFolders")
same(NATIVE_IDS[SELF_ID],true,"native discovery of candidate")
same(NATIVE_IDS.KI5campers,true,"delayed installation is available for scenario")
excludeMod("KI5campers",true)
runBootstrap()
same(CNModPresets.error,nil,"native bootstrap completed")
local F=loadUpstream("ModFolders")
F.load()
local T=loadUpstream("ModTag")
local expectedNotes,expectedMods=0,0
for _,row in ipairs(EXPECTED) do
    if NATIVE_IDS[row.id] and row.id~="KI5campers" then
        expectedMods=expectedMods+1
        same(type(F.state.membership[row.id]),"number","upstream membership "..row.id)
        if row.note~="" then
            expectedNotes=expectedNotes+1
            same(T:get(row.id),row.note,"native UTF8 original ModTag "..row.id)
        end
    end
end
same(CNModPresets.result.processed,expectedMods,"native installed-only scope")
same(CNModPresets.result.tags,expectedNotes,"native notes count")
same(#F.state.folders,8,"native eight folders")
local first=F.state.membership.modtag
local vehicles=F.state.membership.ATA_Jeep
same(first==vehicles,false,"distinct test categories")
T:set("modtag",CN_NOTE)
F.rename(first,CN_NAME)
F.remove("modtag")
F.assign(SELF_ID,first)
F.delete(vehicles)
local before=rawRead("ModFolders.cfg")
local beforeNote=rawRead("ModTag/modtag.txt")
excludeMod("KI5campers",false)
CNModPresets=nil
runBootstrap()
same(CNModPresets.error,nil,"native second bootstrap")
same(rawRead("ModFolders.cfg"),before,"upstream user folder changes byte-preserved")
same(rawRead("ModTag/modtag.txt"),beforeNote,"upstream user note byte-preserved")
same(CNModPresets.result.suppressed,1,"new supported mod respects deleted category")
F=loadUpstream("ModFolders");F.load()
T=loadUpstream("ModTag")
same(F.state.membership.modtag,nil,"upstream removed membership stays absent")
same(F.state.membership.KI5campers,nil,"no resurrected vehicle folder")
same(F.state.folderById[first].name,CN_NAME,"upstream renamed folder survives")
same(T:get("modtag"),CN_NOTE,"new original ModTag cache reads custom Chinese")
same(type(T:get("KI5campers")),"string","new note independent of category deletion")

-- Import against a copy of the real user profile, never the live profile.
useExistingProfile()
local priorNotes={}
local previousFolders=E.readFolders(rawRead("ModFolders.cfg"))
for _,row in ipairs(EXPECTED) do priorNotes[row.id]=rawRead("ModTag/"..row.id..".txt") end
CNModPresets=nil;runBootstrap()
same(CNModPresets.error,nil,"existing profile import")
F=loadUpstream("ModFolders");F.load()
for id,folder in pairs(previousFolders.members) do
    same(F.state.membership[id],folder,"real existing membership preserved "..id)
end
for index,folder in ipairs(previousFolders.folders) do
    same(F.state.folders[index].name,folder.name,"real existing folder name")
    same(F.state.folders[index].expanded,folder.expanded=="1","real existing expansion")
end
for id,value in pairs(priorNotes) do
    same(rawRead("ModTag/"..id..".txt"),value,"real note remains byte-identical "..id)
end
local second=rawRead("ModFolders.cfg")
CNModPresets=nil;runBootstrap()
same(CNModPresets.error,nil,"existing profile restart")
same(rawRead("ModFolders.cfg"),second,"existing profile no repeated writes")
same(CNModPresets.result.processed,0,"existing profile consumed once")
print("PASS native file APIs + unchanged upstream storage checks="..count)
