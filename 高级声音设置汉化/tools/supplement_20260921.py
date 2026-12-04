"""Reviewed sound terminology for the September local mod additions."""
import re

CATEGORIES = {'Atlanta:effects':'亚特兰大环境音效', 'Ambient':'环境音效', 'SnakeMods':'Snake 系列音效', 'TowTruckMod':'拖车音效'}
SETTINGS = {
    'UI_P4PumpPury_Options_SoundVolume_ListItem1':'关闭',
    'Sandbox_ZombieVirusVaccineBETA_AutopsySoundVolume':'解剖音效音量',
    'Sandbox_ZombieVirusVaccineBETA_AutopsySoundVolume_tooltip':'相对于游戏音量调整解剖音效的音量。',
}

EXACT = dict(line.split('=',1) for line in '''ThePartingGlass=亚特兰大音乐：The Parting Glass
Bicycle_Riding=自行车：骑行
Bicycle_Stop=自行车：停车
Bicycle_Bell=自行车：车铃
Bicycle_FlatTire=自行车：轮胎漏气
P4PumpPury_Open=净水水泵：运转
P4PumpPury_Upgrade=净水水泵：升级
BowRelease=弓：松弦射击
BowDryFire=弓：空放弓弦
FNP90Shoot=FN P90：射击
WPARSilencedShot=步枪：消音射击
TommyGunShoot=汤普森冲锋枪：射击
SwitchFireMode=切换射击模式
RepairSilencer=修理消音器
AMSPAS12FoldUnfold=SPAS-12：折叠或展开枪托
AMSPAS12Rack=SPAS-12：上膛
AMSPAS12Shoot=SPAS-12：射击
AMSilencedShotgun=霰弹枪：消音射击
AM_M60Shoot=M60：射击
AM_BoneBroken=骨头断裂
SilencedShootPistol=手枪：消音射击
SilencedDE=沙漠之鹰：消音射击
AM_BarrelOpenClose=火药桶：开启或关闭
AM_BarrelDrop=火药桶：放下
AM_BarrelGunPowder=火药桶：倒入火药
AM_Refill=弹药制作：填充
AM_RefillFinish=弹药制作：填充完成
AM_Blowtorch=喷灯作业
AM_bulletInRifle=步枪：装入子弹
AM_firemode=枪械：切换射击模式
AM_M16SupressedA=M16：消音射击 A
AM_M16SupressedB=M16：消音射击 B
AM_TLonoff=战术灯：开关
AMAK47=AK-47：射击
AMAK47S=AK-47：消音射击
AMAR15=AR-15：射击
AMbulletOutVarmint=猎狐步枪：退出子弹
AMHandleWeapons=枪械操作
AMM249=M249：射击
BoxPutIn=将物品放入箱子
BriefcaseClose=关闭公文包
BriefcaseOpen=打开公文包
crack1=破裂声
JarOpen=打开罐子
LeadMaker=制作铅料
Makebullets=制作子弹
ToolBoxClose=关闭工具箱
ToolBoxOpen=打开工具箱
ToolBoxPutIn=将物品放入工具箱
AMRTL=枪械配件：开关战术灯或激光瞄准器
DismantleFirearm=拆解枪械
ShootM14Sniper=M14 狙击步枪：射击
AM_C4Explosion=C4 炸药爆炸
AM_Stun=震撼弹：强烈震晕音效
AM_StunLight=震撼弹：轻度震晕音效
AM_GrenadeExplode=手榴弹：爆炸
AM_GrenadeExplodeIndoor=手榴弹：室内爆炸
MBatHit=金属球棒：击中
Catacombs=地下墓穴环境音效
CMBEasterEgg=地图桥接模组：彩蛋音效
DoorLvl1OpenEN=一级门：开启英语提示
DoorLabOpen=实验室门：打开
DoorLabClose=实验室门：关闭
DoorLabLock=实验室门：上锁
DoorLabUnlock=实验室门：解锁
MatrixDisconnect=矩阵设备：断开连接
MatrixConnect=矩阵设备：连接
DropKey=放下钥匙
InsertCoin=投币
PolyArcade=街机音效
LGUVultureDead=秃鹫：死亡
LGURaccoonDead=浣熊：死亡
RabbitDead=兔子：死亡
ZombieHuntHit=僵尸狩猎：击中
detectorbeeping=探测器提示音
DropShoppingCart=放下购物车
SnapRope=绳索断裂
PullInRope=收回绳索
magnetsingle=磁铁：单次吸附
magnetmulti=磁铁：连续吸附
EasterEgg=彩蛋音效
shakebowl=摇晃碗
shaker=摇晃调酒器
sharpstone=磨石打磨
sharpstone2=磨石打磨 2
hitslingshot=弹弓：击中
shootslingshot=弹弓：发射
waffles=制作华夫饼
openfishingbox=打开钓具箱
closefishingbox=关闭钓具箱
putinfishingbox=将物品放入钓具箱
openwine=开启葡萄酒
emincer=电动绞肉机
mmincer=手动绞肉机
browselurebox=翻找鱼饵盒
openlurebox=打开鱼饵盒
openhiddenbox=打开隐藏箱
woodgrip=木柄操作音效
ShootBow=弓：射击
StretchBow=弓：拉弦
ArrowTake=取出箭矢
ArrowPut=放入箭矢
ImpactArrow=箭矢命中
ShootArrow=发射箭矢
BowCrack=弓断裂
CrossbowReload=弩：装填
CrossbowShoot=弩：射击
CrossbowLoadBolt=弩：装入弩箭
BrokenBottle=瓶子破碎
TrapBearDie=陷阱中的熊：死亡
TrapBoarDie=陷阱中的野猪：死亡
TrapCowDie=陷阱中的牛：死亡
FishingSnapping=钓鱼：断线
FishingReel=钓鱼：收线
VincentLaugh=文森特笑声
SlapMeat=拍打肉块
GrindCoffee=研磨咖啡
AcidCl=酸液腐蚀
FillAcidC=灌装酸液
SpottedDeer=发现鹿的提示音
DeerCall1=诱鹿哨声 1
DeerCall2=诱鹿哨声 2
DeerCall3=诱鹿哨声 3
Mining=采矿
MateClean=清洗马黛茶杯
FillYMate=添加马黛茶叶
PrepMate=准备马黛茶
FillMate=向马黛茶杯注水
DrinkMate=饮用马黛茶
BeerPacking=啤酒装箱
spflute=长笛演奏
VuvuzelaArg=阿根廷呜呜祖拉喇叭
PixelPan=金色平底锅音效
RefillOxygenTank=氧气瓶：充气
RefillOxygenTankFinish=氧气瓶：充气完成
RefillPropaneTank=丙烷罐：充气
RefillPropaneTankFinish=丙烷罐：充气完成
DaggerVoice=匕首：献祭语音
SnakeMansionPoolDrain=Snake 豪宅：泳池排水
DeflateTire=轮胎放气
VulcanizingMachine=轮胎硫化机运转
PaintSpray=喷漆
FillPaintM=加注油漆
HornBeer=啤酒货车：喇叭
VehicleHHoneyLoveVan=Honey Love 厢式车：喇叭
VehicleHIceCream=冰淇淋车：喇叭
VehicleHNumarkS=Numark 厢式车：喇叭
VehicleHSnakenetaVan=Snakeneta 厢式车：喇叭
VehicleHKelo=Kelo 皮卡：喇叭
VehicleHNubAsianVan=NubAsian 厢式车：喇叭
VehicleHCmnetaVan=Cmneta 厢式车：喇叭
RespirationMask=呼吸面罩：呼吸声
OpenVault=打开保险库
ClosedVault=关闭保险库
SpawnBell=召唤铃声
SpawnCultist=邪教徒出现音效
SpawnCultistB=邪教徒出现音效 B
PinHit=保龄球瓶：击中
ChipoteHit=Chipote 锤：击中
SawMachine=锯床运转
SawMachineShort=锯床短时运转
PaintLong=持续涂漆
WoodenClubHit=木棍：击中
SawChange=更换锯片
WPWaterPumpLoop=水泵：持续运转
WPWaterPumpStart=水泵：启动
WPWaterPumpStop=水泵：停止
WPSprinklerHiss=洒水器：喷气声
WPSprinklerRain=洒水器：喷水声
chickenHit=尖叫鸡：挤压
basinHit=盆：敲击
pigHit=玩具猪：挤压
briefHit=碳水刺客：刹那音效
pneumatic_hammerHit=气锤：敲击'''.splitlines())

EXACT.update({
    'PZTheMutants_Puker_Windup': '变异感染者：呕吐者蓄力',
    'PZTheMutants_Puker_Release': '变异感染者：呕吐者喷吐',
    'PZTheMutants_Weeper_Cry_Outdoor_A': '变异感染者：哭泣者室外哭声 A',
    'PZTheMutants_Weeper_Cry_Outdoor_B': '变异感染者：哭泣者室外哭声 B',
    'PZTheMutants_Weeper_Cry_Outdoor_C': '变异感染者：哭泣者室外哭声 C',
    'PZTheMutants_Weeper_Cry_Indoor_A': '变异感染者：哭泣者室内哭声 A',
    'PZTheMutants_Weeper_Cry_Indoor_B': '变异感染者：哭泣者室内哭声 B',
    'PZTheMutants_Weeper_Cry_Indoor_C': '变异感染者：哭泣者室内哭声 C',
    'PZTheMutants_Wrecker_ChargeWarn': '变异感染者：破坏者冲锋预警',
    'nv-turnon': '夜视仪：开启',
    'nv-turnoff': '夜视仪：关闭',
    'nv-base': '夜视仪：运转底噪',
    'WaterJet': '喷水声',
    'setTowChain': '拖车：安装拖链',
    'towingRaise': '拖车：升起牵引装置',
    'towingLower': '拖车：降下牵引装置',
    'W900_Engine': 'W900 卡车：发动机运转',
    'W900_Exhaust': 'W900 卡车：排气声',
    'RCP_Silence': '半挂卡车：静音占位音效',
    'W900_EngineStart': 'W900 卡车：发动机启动',
    'W900_EngineCrank': 'W900 卡车：发动机起动转动声',
    'W900_EngineTurnOff': 'W900 卡车：发动机熄火',
    'VehicleHornSemiTruck': '半挂卡车：喇叭',
    'VehicleAirBrake': '车辆气刹',
    'VehicleTrunkCloseSemiTruck': '半挂卡车：关闭行李舱',
    'VehicleTrunkOpenSemiTruck': '半挂卡车：打开行李舱',
})

def translate(name):
    if name in EXACT: return EXACT[name]
    m=re.fullmatch(r'(Bullet|Shells|40mm)_(Concrete|Dirt|Grass|Puddles|Snow|Wood)_([1-6])',name)
    if m:
        casing={'Bullet':'枪弹弹壳','Shells':'霰弹弹壳','40mm':'40毫米榴弹弹壳'}[m[1]]
        surface={'Concrete':'水泥地','Dirt':'泥地','Grass':'草地','Puddles':'水洼','Snow':'雪地','Wood':'木地板'}[m[2]]
        return f'{casing}落地：{surface} {m[3]}'
    power={
        'TikitownPowerStartFeedwater':'提基镇电厂：启动给水泵',
        'TikitownPowerStartVacuum':'提基镇电厂：建立冷凝器真空',
        'TikitownPowerStartLightOff':'提基镇电厂：炉膛点火',
        'TikitownPowerStartRoll':'提基镇电厂：汽轮机冲转',
        'TikitownPowerStartSync':'提基镇电厂：同步并网',
        'TikitownPowerTrip':'提基镇电厂：机组跳闸',
        'DisassembleAmmoBulk':'批量拆解弹药',
    }
    if name in power: return power[name]
    m=re.fullmatch(r'(ECTO1|CH76|Dorothy|B700|SUB93|VehicleHPizza|VehicleHIcecream|VehicleHNumarkA|VehicleHSnakeneta)(Alarm|Yelp|Wall|Horn)',name)
    if m:
        car={'ECTO1':'ECTO-1','CH76':'1976 雪佛兰','Dorothy':'Dorothy 皮卡','B700':'福特 B700','SUB93':'1993 雪佛兰 Suburban','VehicleHPizza':'披萨车','VehicleHIcecream':'冰淇淋车','VehicleHNumarkA':'Numark 厢式车','VehicleHSnakeneta':'Snakeneta 厢式车'}[m[1]]
        action={'Alarm':'警报声','Yelp':'急促警笛','Wall':'长鸣警笛','Horn':'喇叭'}[m[2]]
        return car+'：'+action
    m=re.fullmatch(r'(AM_M82|MP5|AMAK|AMAR|AMLMG|AMRifle|AMSVD)(In|Out|Rack|Shoot|Silenced|Empty|ClipIn|ClipOut)',name)
    if m:
        model={'AM_M82':'M82','MP5':'MP5','AMAK':'AK 步枪','AMAR':'AR 步枪','AMLMG':'轻机枪','AMRifle':'步枪','AMSVD':'SVD'}[m[1]]
        action={'In':'装入弹匣','Out':'取出弹匣','Rack':'上膛','Shoot':'射击','Silenced':'消音射击','Empty':'空枪击发','ClipIn':'装入弹匣','ClipOut':'取出弹匣'}[m[2]]
        return model+'：'+action
    m=re.fullmatch(r'MichonnesKatana(Hit|Break|Swing|Drop)',name)
    if m: return '米琼恩的武士刀：'+{'Hit':'击中','Break':'损坏','Swing':'挥动','Drop':'掉落'}[m[1]]
    m=re.fullmatch(r'waterwalk(low|medium|high)(A|B)',name)
    if m: return '涉水脚步：'+{'low':'浅水','medium':'中等水深','high':'深水'}[m[1]]+' '+m[2]
    m=re.fullmatch(r'dead(alligator|bear|bee|sheep|bird2?|bison|boar|chicken|cow|crow|deer|moose|mouse|opossum|owl|rat|squirrel)',name)
    if m:
        return {'alligator':'短吻鳄','bear':'熊','bee':'蜜蜂','sheep':'绵羊','bird':'鸟','bird2':'鸟（变体2）','bison':'野牛','boar':'野猪','chicken':'鸡','cow':'牛','crow':'乌鸦','deer':'鹿','moose':'驼鹿','mouse':'小鼠','opossum':'负鼠','owl':'猫头鹰','rat':'大鼠','squirrel':'松鼠'}[m[1]]+'：死亡'
    return None
