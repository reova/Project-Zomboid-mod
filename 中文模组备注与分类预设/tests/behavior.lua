local E = require "CNModPresets/Engine"
local D = require "CNModPresets/Data"
local checks = 0
local function same(a, b, label)
    checks = checks + 1
    assert(a == b, label .. ": " .. tostring(a) .. " ~= " .. tostring(b))
end
local function truth(value, label) same(not not value, true, label) end
local function fails(fn, label)
    local ok = pcall(fn)
    same(ok, false, label)
end
local function store(initial)
    local s = { files = initial or {}, writes = 0, log = {} }
    function s.read(path) return s.files[path] end
    function s.write(path, value)
        if s.beforeWrite then s.beforeWrite(path, value) end
        s.writes = s.writes + 1
        s.log[#s.log + 1] = path
        s.files[path] = value
    end
    return s
end
local function record(id, group, note)
    return { id = E.encode(id), group = group, note = note and E.encode(note) }
end
local function catalog(mods)
    return { format = 1, groups = {
        {key="one", name=E.encode("One")}, {key="two", name=E.encode("Two")}
    }, mods = mods }
end
local function tag(id) return "ModTag/" .. id .. ".txt" end

-- Independently loaded Java UTF-8 strings, not Lua Unicode source literals.
same(#D.mods, #EXPECTED, "catalog membership count")
same(#D.groups, 8, "catalog folder count")
local noteCount = 0
for i, r in ipairs(D.mods) do
    same(E.decode(r.id), EXPECTED[i].id, "catalog id " .. i)
    same(r.group, EXPECTED[i].group, "catalog group " .. i)
    same(r.note and E.decode(r.note) or "", EXPECTED[i].note, "catalog note " .. i)
    truth(E.safeId(E.decode(r.id)), "safe catalog id " .. i)
    if r.note then noteCount = noteCount + 1 end
end
same(noteCount, #EXPECTED, "catalog note count")
same(E.decode(E.encode(CN_NAME)), CN_NAME, "Chinese folder round trip")
same(E.decode(E.encode(CN_ID)), CN_ID, "Chinese id round trip")

local data = catalog({record("A", "one", "Default A"), record("B", "two", "Default B")})
local s = store()
local result = E.run(data, {A=true}, s)
same(result.processed, 1, "only installed mods processed")
same(result.tags, 1, "fresh note")
same(result.folders, 1, "no empty unused folders")
same(s.files[tag("A")], "Default A\n", "note first line")
same(s.files[tag("B")], nil, "uninstalled note absent")
local cfg = E.readFolders(s.files[E.FOLDERS])
same(cfg.members.A, 1, "fresh assignment")
same(cfg.nextId, 2, "next folder id")
local writes = s.writes
E.run(data, {A=true}, s)
same(s.writes, writes, "repeat boot no writes")
E.run(data, {A=true, B=true}, s)
same(s.files[tag("B")], "Default B\n", "new installation imported")
truth(s.files["CNModPresets/backups/2/ModFolders-before.cfg"], "prior folders backed up")
truth(s.files["CNModPresets/backups/2/state-before.cfg"], "prior state backed up")

-- Native user changes must win, including a blank note and no membership.
cfg = E.readFolders(s.files[E.FOLDERS])
cfg.folders[1].name = CN_NAME
cfg.folders[1].expanded = "1"
cfg.members.A = nil
cfg.members.B = cfg.folders[1].id
cfg.folders[1], cfg.folders[2] = cfg.folders[2], cfg.folders[1]
s.files[E.FOLDERS] = E.writeFolders(cfg)
s.files[tag("A")] = CN_NOTE .. "\n"
s.files[tag("B")] = ""
local userFolders = s.files[E.FOLDERS]
writes = s.writes
E.run(data, {A=true,B=true}, s)
same(s.writes, writes, "manual edits not rewritten")
same(s.files[E.FOLDERS], userFolders, "order expansion rename move preserved")
same(s.files[tag("A")], CN_NOTE .. "\n", "manual note preserved")
same(s.files[tag("B")], "", "blank note preserved")
local update = catalog({record("A","two","Updated A"),record("B","one","Updated B"),record("C","one","C")})
E.run(update,{A=true,B=true,C=true},s)
cfg=E.readFolders(s.files[E.FOLDERS])
same(cfg.members.C,1,"new mod follows renamed folder id")
same(cfg.members.A,nil,"moved-out mod stays unclassified after update")
same(cfg.members.B,1,"manually moved mod stays moved")
same(s.files[tag("A")],CN_NOTE.."\n","updated preset does not replace note")
same(cfg.folders[1].id,2,"user folder order survives new import")
same(cfg.byId[1].expanded,"1","expansion survives new import")

-- Deleting a folder removes its memberships in ModFolders. Do not resurrect.
cfg.folders={cfg.byId[2]};cfg.byId[1]=nil;cfg.members.B=nil;cfg.members.C=nil
s.files[E.FOLDERS]=E.writeFolders(cfg)
s.files[tag("A")]=nil
local deletedFolders=s.files[E.FOLDERS]
E.run(update,{A=true,B=true,C=true},s)
same(s.files[E.FOLDERS],deletedFolders,"deleted folder not recreated")
same(s.files[tag("A")],nil,"deleted note not recreated")
same(E.readState(s.files[E.STATE]).groups.one,0,"folder deletion tombstone")
update.mods[#update.mods+1]=record("D","one","D")
result=E.run(update,{A=true,B=true,C=true,D=true},s)
same(result.suppressed,1,"new mod cannot recreate deleted folder")
same(s.files[E.FOLDERS],deletedFolders,"suppressed category untouched")
same(s.files[tag("D")],"D\n","note independent from suppressed category")
E.run(update,{D=true},s)
same(E.readState(s.files[E.STATE]).groups.one,0,"tombstone persists")

-- First-use existing config, custom IDs, custom placement, and unrelated data.
local pre=E.readFolders(nil)
pre.folders={{id=20,name="One",expanded="1"},{id=32,name=CN_NAME,expanded="0"}}
pre.byId={[20]=pre.folders[1],[32]=pre.folders[2]};pre.nextId=100
pre.members={A=32,Outside=20}
local existing=E.writeFolders(pre)
local t=store({[E.FOLDERS]=existing,[tag("A")]=CN_NOTE.."\n"})
E.run(data,{A=true},t)
same(t.files[E.FOLDERS],existing,"already-classified config byte-equivalent")
same(t.files[tag("A")],CN_NOTE.."\n","adopt existing note")
same(E.readState(t.files[E.STATE]).groups.one,20,"adopt named group regardless of custom member")
E.run(data,{A=true,B=true},t)
cfg=E.readFolders(t.files[E.FOLDERS])
same(cfg.members.A,32,"existing custom placement retained")
same(cfg.members.Outside,20,"unknown mod retained")
same(cfg.members.B,100,"allocate from user's next counter")
same(cfg.byId[32].name,CN_NAME,"unrelated folder preserved")

-- Missing whole folder config after initialization remains missing.
t.files[E.FOLDERS]=nil
E.run(data,{A=true,B=true},t)
same(t.files[E.FOLDERS],nil,"deleted config not restored")
same(E.readState(t.files[E.STATE]).groups.one,0,"whole-config deletion marked")

-- Invalid state/config and unsupported formats fail closed.
local bad=store({[E.STATE]="garbage\n",[E.FOLDERS]=existing})
fails(function() E.run(data,{A=true},bad) end,"corrupt state rejected")
same(bad.writes,0,"corrupt state zero writes")
bad=store({[E.GUARD]="CNModPresets-state-v1\n"})
fails(function() E.run(data,{A=true},bad) end,"missing state guard")
same(bad.writes,0,"missing state zero writes")
for _,raw in ipairs({"version=1\nnext=1\n","version=3\nnext=1\n","version=2\n", "version=2\nnext=1\nunknown=x\n"}) do
    bad=store({[E.FOLDERS]=raw})
    fails(function() E.run(data,{A=true},bad) end,"unsupported folders rejected")
    same(bad.files[E.FOLDERS],raw,"unsupported folders untouched")
    same(bad.writes,0,"unsupported folders no state writes")
end
local c=E.readState(s.files[E.STATE])
same(E.writeState(E.readState(E.writeState(c))),E.writeState(c),"state deterministic roundtrip")
bad=store({[E.STATE]=s.files[E.STATE]:gsub("checksum=","checksum=0")})
fails(function() E.run(data,{A=true},bad) end,"checksum corruption rejected")

-- Failure before state commit never starts writing defaults.
bad=store()
bad.beforeWrite=function(path) if path==E.STATE then error("state write denied") end end
fails(function() E.run(data,{A=true},bad) end,"state write fault")
same(bad.files[tag("A")],nil,"no note after state failure")
same(bad.files[E.FOLDERS],nil,"no folders after state failure")
bad.beforeWrite=nil
fails(function() E.run(data,{A=true},bad) end,"interrupted first commit is not replayed")

-- Failure after consuming an entry cannot later overwrite user choices.
bad=store()
bad.beforeWrite=function(path) if path==E.FOLDERS then error("folder write denied") end end
fails(function() E.run(data,{A=true},bad) end,"folder write fault")
truth(E.readState(bad.files[E.STATE]).seen.A,"consumed before writing folders")
bad.beforeWrite=nil
bad.files[tag("A")]=CN_NOTE.."\n"
E.run(data,{A=true},bad)
same(bad.files[E.FOLDERS],nil,"failed folder write not replayed")
same(bad.files[tag("A")],CN_NOTE.."\n","post-failure edit preserved")

-- Concurrent modifications between snapshot and commit are never overwritten.
bad=store()
bad.beforeWrite=function(path)
    if path==E.STATE then bad.files[E.FOLDERS]=existing end
end
fails(function() E.run(data,{A=true},bad) end,"concurrent folder mutation detected")
same(bad.files[E.FOLDERS],existing,"concurrent config preserved")
bad=store()
bad.beforeWrite=function(path)
    if path==E.STATE then bad.files[tag("A")]=CN_NOTE.."\n" end
end
E.run(data,{A=true},bad)
same(bad.files[tag("A")],CN_NOTE.."\n","concurrent tag edit preserved")

-- Respect the dependency's hard limit and never invent a folder reference.
local full=E.readFolders(nil)
for i=1,99 do
    local f={id=i,name="Custom"..i,expanded="0"}
    full.folders[#full.folders+1]=f;full.byId[i]=f
end
full.nextId=100
bad=store({[E.FOLDERS]=E.writeFolders(full)})
result=E.run(data,{A=true},bad)
same(result.suppressed,1,"99-folder limit respected")
same(#E.readFolders(bad.files[E.FOLDERS]).folders,99,"no 100th folder")
same(E.readFolders(bad.files[E.FOLDERS]).members.A,nil,"no dangling new membership")

-- Full curated dataset and special IDs, including Unicode and nested IDs.
local all={}
for _,r in ipairs(D.mods) do all[E.decode(r.id)]=true end
bad=store()
result=E.run(D,all,bad)
same(result.processed,#EXPECTED,"all curated memberships")
same(result.tags,#EXPECTED,"all curated notes")
same(result.folders,8,"eight populated broad categories")
cfg=E.readFolders(bad.files[E.FOLDERS])
for _,r in ipairs(EXPECTED) do
    truth(cfg.members[r.id],"curated assigned "..r.id)
    if r.note~="" then same(bad.files[tag(r.id)],r.note.."\n","curated note "..r.id) end
end
writes=bad.writes
E.run(D,all,bad)
same(bad.writes,writes,"full second boot idempotent")
local special=catalog({record(CN_ID,"one",CN_NOTE),record("123/Some mod's & ID","two","Special")})
bad=store()
E.run(special,{[CN_ID]=true,["123/Some mod's & ID"]=true},bad)
same(bad.files[tag(CN_ID)],CN_NOTE.."\n","Unicode id note path")
truth(E.readFolders(bad.files[E.FOLDERS]).members[CN_ID],"Unicode membership")
for _,id in ipairs({"../bad","bad/../bad","/absolute","C:/bad","bad|id","NUL","path/CON.txt"}) do
    same(E.safeId(id),false,"unsafe id rejected")
    bad=store()
    fails(function() E.run(catalog({record(id,"one","Bad")}),{[id]=true},bad) end,"unsafe import blocked")
    same(bad.writes,0,"unsafe import zero writes")
end
bad=store()
E.run(data,{},bad)
same(bad.writes,0,"no supported installed mods no writes")

-- Bootstrap guards, using dependency-compatible file API doubles.
local function bootstrapEnv(flags)
    CNModPresets=nil
    local disk=store()
    function isServer() return flags.server end
    function getActivatedMods() return {contains=function(_,id) return not flags.missing end} end
    function getLoadedLuaCount() return flags.late and 1 or 0 end
    function getLoadedLua() return "media/lua/client/ModFolders.lua" end
    function getModDirectoryTable() return {"A"} end
    function getModInfo() return {getId=function() return "modtag" end} end
    function cacheFileExists(path) return disk.files[path]~=nil end
    function getFileReader(path)
        local value=disk.files[path]
        if value==nil then return nil end
        local lines={};for line in (value):gmatch("([^\n]*)\n") do lines[#lines+1]=line end
        local i=0
        return {readLine=function() i=i+1;return lines[i] end,close=function() end}
    end
    function getFileWriter(path)
        local buffer=""
        return {write=function(_,value) buffer=buffer..value end,close=function() disk.write(path,buffer) end}
    end
    return disk
end
local boot=bootstrapEnv({server=true})
runBootstrap()
same(boot.writes,0,"server does not change personal preferences")
same(CNModPresets,nil,"server does not install bootstrap")
boot=bootstrapEnv({missing=true})
runBootstrap();same(boot.writes,0,"missing dependencies no writes")
boot=bootstrapEnv({late=true})
runBootstrap();same(boot.writes,0,"late bootstrap defers cached dependencies")
boot=bootstrapEnv({})
runBootstrap()
same(CNModPresets.error,nil,"bootstrap succeeds")
truth(boot.files[tag("modtag")],"bootstrap imports installed supported mod")
writes=boot.writes
runBootstrap();same(boot.writes,writes,"bootstrap once per Lua session")

print("PASS behavior and Unicode checks="..checks)
