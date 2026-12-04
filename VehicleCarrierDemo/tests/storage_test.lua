dofile('Contents/mods/Flatbed Recovery Truck/42/media/lua/shared/VCD/Storage.lua')
local S=VCDStorage
local count=0
local function check(b,m) count=count+1; assert(b,m) end
local function vehicle(id,role)
    local v={id=id,md={VCDRole=role}}
    function v:getSqlId() return self.id end
    function v:setPreviouslyMoved(b) self.moved=b end
    function v:getModData() return self.md end
    return v
end
local function set(list)
    return {iterator=function() local i=0; return {hasNext=function() return i<#list end,next=function() i=i+1; return list[i] end} end}
end
local a,b=vehicle(21,'carrier'),vehicle(22,'car')
local _,_,mode=S.select(set({a,b})); check(mode=='empty','unbound tagged car is not auto-paired')
check(S.write(a,b,'locked',-1.2,.14),'write locked')
check(S.matches(a,b),'reciprocal identity')
check(S.read(a,b).phase=='locked','read locked')
local gen=a.md.VCDLink.generation
S.write(a,b,'locked',-1.2,.14)
check(a.md.VCDLink.generation==gen,'stable-phase saves do not invent new epochs')
S.write(a,b,'ramp',-2,.14)
check(a.md.VCDLink.generation>gen,'transition advances epoch')
local old=a.md.VCDLink
S.write(a,b,'ramp',-2.01,.14)
a.md.VCDLink=old
check(S.read(a,b).z==-2.01,'independently saved near-identical ramp position')
b.md.VCDLink.z=-3
check(S.read(a,b)==nil,'large checkpoint difference rejected')
check(S.write(a,b,'idle',-3,.14),'explicit recovery repairs checkpoint disagreement')
check(b.md.VCDHeld==nil,'unloaded flag cleared')
b.md.VCDLink.generation=b.md.VCDLink.generation+1
check(S.read(a,b)==nil,'incomplete phase transition rejected')
S.write(a,b,'locked',-1.2,.14)
local wrong=vehicle(23,'car')
check(not S.write(a,wrong,'locked',-1.2,.14),'never overwrite pairing with different car')
local x,y,k=S.select(set({a})); check(x==a and y==nil and k=='partial','partial load retained')
x,y,k=S.select(set({b,a,wrong})); check(x==a and y==b and k=='paired','identity wins over unrelated vehicle order')
local c,d=vehicle(31,'carrier'),vehicle(32,'car')
S.write(c,d,'idle',-1.2,.14)
x,y,k=S.select(set({a,b,c,d})); check(k=='ambiguous' and not x,'multiple pairs never guessed')
local bad={version=1,pair='a',selfId=1,partnerId=2,role='car',phase='locked',z=-1.2,ground=0,generation=1}
check(S.valid(bad),'minimal schema')
bad.ground=0/0; check(not S.valid(bad),'NaN rejected')
bad.ground=2; check(not S.valid(bad),'invalid clearance rejected')
bad.ground=0; bad.selfId=1.5; check(not S.valid(bad),'fractional identities rejected')
check(not S.write(vehicle(-1,'carrier'),vehicle(1,'car'),'idle',-1.2,0),'wait for database IDs')
local loneA,loneB=vehicle(81,'carrier'),vehicle(82,'car')
S.write(loneA,loneB,'locked',-1.2,.14); loneB.md.VCDLink=nil
x,y,k=S.select(set({loneA,loneB}))
check(x==loneA and y==loneB and k=='incomplete','one-sided record keeps proven counterpart for manual recovery')
check(S.write(loneA,loneB,'idle',-1.2,.14) and S.read(loneA,loneB).phase=='idle','explicit recovery completes one-sided checkpoint')
local fresh=vehicle(91,nil)
check(not S.bind(a,b,fresh,.4),'cannot replace secured cargo')
S.write(a,b,'idle',-1.2,.14)
check(not S.bind(a,b,d,.4),'cannot take another carrier cargo')
fresh.md.userInventory={keep=7}
check(S.bind(a,b,fresh,.4),'empty carrier can bind an arbitrary new vehicle')
check(S.matches(a,fresh) and b.md.VCDRole==nil and b.md.VCDLink==nil,'old link is cleared only after valid new link')
local sa,sb,status=S.select(set({a,b,fresh}))
check(sa==a and sb==fresh and status=='paired','reload selects newly bound vehicle')
check(not S.bind(a,fresh,vehicle(92,nil),-1) and S.matches(a,fresh),'invalid new clearance rolls back binding')
check(fresh.md.userInventory.keep==7,'binding preserves unrelated vehicle metadata')
local ordinaryTruck=vehicle(100,nil)
function ordinaryTruck:getScriptName()return 'Base.VCD_Carrier'end
local lonely,ignored,empty=S.select(set({ordinaryTruck,vehicle(101,'car')}))
check(lonely==ordinaryTruck and ignored==nil and empty=='empty','real carrier found without a test car or role tag')
local oldTagged=vehicle(110,'car')
check(S.bind(a,fresh,oldTagged,.4),'unbound old test tag does not prevent ordinary loading')
local chosen,cargo=S.select(set({a,fresh,c,d}),c)
check(chosen==c and cargo==d,'explicit truck selection preserves its own cargo with multiple trucks')
print('PASS storage assertions',count)
