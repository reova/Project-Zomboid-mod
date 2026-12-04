local count=0
local function check(value,label)count=count+1;assert(value,label)end
local clock=100
getTimestampMs=function()return clock end
local p={lines={}}
function p:isDead()return self.dead==true end
function p:addLineChatElement(text)self.lines[#self.lines+1]=text end
function p:Say()error('audible speech')end
function p:SayWhisper()error('whisper noise')end
function p:SayShout()error('shout noise')end
getSoundManager=function()error('sound manager accessed')end
getWorldSoundManager=function()error('world sound accessed')end
local base='Contents/mods/Flatbed Recovery Truck/42/media/'
dofile(base..'lua/client/VCD/Notice.lua')
check(not VCDNotice.show(nil,'test'),'no player is safe')
check(VCDNotice.show(p,'Lock the vehicle before exiting.'),'English overhead text')
check(p.lines[1]=='Lock the vehicle before exiting.','literal localized text retained')
check(not VCDNotice.show(p,'Lock the vehicle before exiting.') and #p.lines==1,'rapid repeats do not stack')
clock=1599
check(not VCDNotice.show(p,'Lock the vehicle before exiting.'),'repeat interval not elapsed')
clock=1600
check(VCDNotice.show(p,'Lock the vehicle before exiting.') and #p.lines==2,'hint can be repeated after interval')
check(VCDNotice.show(p,'Deploy the bed first.'),'different prompt shows immediately')
check(VCDNotice.show(p,'请先锁定车辆再下车。') and p.lines[#p.lines]=='请先锁定车辆再下车。','Chinese localized text retained')
p.dead=true
check(not VCDNotice.show(p,'test'),'dead player does not receive notices')
check(not VCDNotice.show(p,''),'empty text ignored')
print('PASS silent notice assertions',count)
