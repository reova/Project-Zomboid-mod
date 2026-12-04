"""Reviewed texts for True Weathers & Lighting 3.21.4 (2026-11-03): 18 new weather options, two lamp sliders and the revised snow-cover tooltip."""

FRESH = {
    'The sky': '天空',
    'Shadows': '阴影',
    'Shader pack keeps your render scale': '光影包沿用你的渲染比例',
    'Viewpoint keeps the quality preset, the render scale, the upscaler (FSR, XeSS, DLSS) and the anti-aliasing separately for every shader pack, and sets them to suit your graphics card only for its own packs. On: the True Weathers pack takes those from the pack you came from (the Default pack the first time), so it runs as fast as that pack. Change them for the True Weathers pack in Viewpoint\'s settings and they stay yours.':
        'Viewpoint 会为每个光影包分别保存画质预设、渲染比例、超分辨率（FSR、XeSS、DLSS）和抗锯齿，并且只会为它自带的光影包按你的显卡自动设定。开启：True Weathers 光影包会沿用你切换前所用光影包的这些设置（第一次是 Default 包），因此运行速度和那个包一样快。你在 Viewpoint 设置里为 True Weathers 包改过的值会一直保留。',
    'Snow settles on open ground and roofs out to the horizon while it snows: a light flurry leaves a dusting, a long storm buries the ground deep. It melts in warm air, sunshine and rain, slowly at first while the ground is still cold.':
        '下雪时，空地和屋顶一直到地平线都会积雪：小雪只留薄薄一层，持续的暴雪会把地面埋得很深。在暖空气、阳光和雨中积雪会融化，地面仍冷时融化得较慢。',
    'Snow drifts and doorways': '雪堆与门口积雪',
    'Snow banks up against walls and fences, more on the side away from the wind, and blows a little way in through open doors and under porches. It stops at the edge of buildings.':
        '雪会堆积在墙壁和围栏边，背风一侧更多，还会从敞开的门和门廊下吹进一小段。积雪止于建筑边缘。',
    'Tyre tracks and body imprints': '轮胎痕与人形压痕',
    'Cars leave tyre tracks in the snow and bodies leave an imprint where they fall. Fresh snow slowly fills them in. In the wet, fresh tracks squeeze the water out and dark wet prints follow people onto drying ground; where a car stood or a body lay stays dry until the rain wets it over.':
        '车辆会在雪地上留下轮胎痕，尸体倒下的地方会留下压痕，新雪会慢慢把它们填平。在潮湿的地面上，新留下的痕迹会挤出积水，人走上渐干的地面时会留下深色湿脚印；车辆停过或尸体躺过的地方会一直保持干燥，直到被雨重新打湿。',
    'Standing water': '积水',
    'Rain beyond what the ground soaks up stands in puddles that grow and join in a long downpour (a drizzle only wets the ground), pools along the foot of walls and kerbs and blows in a little way at open doors. It soaks away and dries with sun, warmth and wind, slowly in damp air, so puddles last for hours after heavy rain. A thaw adds its melt water.':
        '超出地面吸收能力的雨水会形成水洼，长时间的大雨中水洼会扩大并连成一片（毛毛雨只会打湿地面），水还会积在墙脚和路缘旁，并从敞开的门口渗进一小段。积水会在阳光、暖意和风中渗走或蒸干，潮湿空气中干得很慢，所以大雨之后水洼会留存数小时。解冻时还会添上融雪水。',
    'Weather on the ground where it fell': '天气痕迹留在落下之处',
    'Snow, puddles and wet ground build up and melt where the weather actually fell, kilometres around you: with regional weather a storm that passed to the north leaves the north white and the south bare, and you see the edge from afar. On a server everyone sees the same ground. Untick to draw everything you see with the state where you stand.':
        '积雪、水洼和湿地会按天气实际降下的位置形成和消退，范围达你周围数公里：开启区域天气时，从北边经过的风暴会让北边一片雪白、南边依旧光秃，你在远处就能看到交界。在服务器上，所有人看到的地面相同。取消勾选则按你所在位置的状态绘制你看到的一切。',
    'Wet cars': '湿透的车辆',
    'Cars standing in the rain darken and gather rain beads, which dry off in the sun and wind and with a warm engine.':
        '停在雨中的车辆会变暗并挂上水珠，水珠会在阳光、风和发动机余温下慢慢干掉。',
    'Wet players': '湿透的玩家',
    'Out in the rain your clothes and gear (and other players\') darken as they soak through and drip once soaked; indoors and in the warm they slowly dry. Never on zombies.':
        '在雨中，你（以及其他玩家）的衣服和装备会随着湿透而变暗，湿透后还会滴水；进入室内或处于温暖环境后会慢慢变干。不会出现在僵尸身上。',
    'Steam after rain': '雨后蒸汽',
    'When the sun comes out on warm wet ground after rain, thin steam rises off it.':
        '雨后太阳出来、地面又暖又湿时，地面会升起一缕缕薄薄的蒸汽。',
    'Snow on cars': '车上积雪',
    'Cars standing in the open slowly gather their own layer of snow. Driving blows it off and a running engine or warm air melts it.':
        '停在露天的车辆会慢慢积起一层雪。行驶时会把雪吹掉，发动机运转或暖空气会让它融化。',
    'Snow on players': '玩家身上积雪',
    'Standing out in falling snow, your clothes and gear (and other players\') slowly turn white. Going indoors, warming up or rain melts it off. It never lands on zombies.':
        '站在飘雪中，你（以及其他玩家）的衣服和装备会慢慢变白。进入室内、取暖或下雨都会让雪融掉。不会落在僵尸身上。',
    'Night sky': '夜空',
    'While the power is on, the towns and Louisville glow orange on the horizon and wash out the faint stars. After the power fails the glow dies away over a few nights and the Milky Way comes out sharply, with airglow and the zodiacal light. The planets stand where they really were in 1993, the real lunar eclipses of 1993 and 1994 turn the moon copper red, and on rare nights an aurora lights the northern horizon.':
        '通电期间，城镇和路易斯维尔会在地平线上泛起橙色光晕，冲淡暗弱的星星。停电后，光晕会在几个夜晚内逐渐消失，银河变得清晰，还能看到气辉和黄道光。行星位于它们 1993 年真实所在的位置，1993 年和 1994 年真实发生的月食会把月亮染成铜红色，偶尔的夜晚北方地平线上还会出现极光。',
    'Shooting stars and fireballs': '流星与火球',
    'Shooting stars on any dark night and many more during the real meteor showers (Perseids in August, Geminids in December and the rest), long slow earthgrazers, and rare fireballs that light up the ground, break apart and leave a glowing smoke trail; the biggest are followed minutes later by a sonic boom.':
        '任何黑夜都会有流星，真实流星雨期间（八月的英仙座、十二月的双子座等）会多得多，还有拖得很长的缓慢掠地流星，以及罕见的火球：它们会照亮地面、碎裂并留下发光的烟迹；最大的火球在几分钟后还会传来音爆。',
    'Satellites and aircraft': '卫星与飞机',
    'Satellites cross the sky after dusk and before dawn and fade as they enter the earth\'s shadow; Mir and now and then the Space Shuttle. Contrails by day and blinking aircraft lights by night, thinning out over the first weeks until they stop. Later on, dead satellites come down as slow trains of glowing pieces.':
        '卫星会在黄昏后和黎明前划过天空，进入地球阴影时逐渐变暗；还有和平号空间站，偶尔还有航天飞机。白天有飞机拉出的尾迹，夜晚有闪烁的航灯，最初几周里会逐渐变少直至消失。再往后，失效的卫星会化作一串串缓慢坠落的发光碎片。',
    'Halos, light pillars and moonbows': '日晕、光柱与月虹',
    'A ring round the sun or moon and sun dogs either side of a low sun in the thin high cloud that comes before rain. Light pillars over lamps on freezing, still nights. Moonbows by moonlight after a shower and white fogbows in thin fog.':
        '下雨前出现的薄高云里，太阳或月亮周围会有一圈日晕／月晕，低垂的太阳两侧会有幻日。严寒无风的夜晚，灯上方会升起光柱。阵雨后的月光下会有月虹，薄雾中会有白色的雾虹。',
    'Sprites, heat lightning and St. Elmo\'s fire': '红色精灵、热闪电与圣艾尔摩之火',
    'Red sprites flash high over distant storms at night, distant storms flicker silently on warm evenings, and St. Elmo\'s fire glows blue on your head, a raised barrel and the fence posts around you when lightning is about to strike close.':
        '夜里远处的风暴上方高空会闪现红色精灵，温暖的傍晚远处的风暴会无声地闪烁；闪电即将在附近劈落时，你的头顶、竖起的桶和周围的篱笆桩上会泛起蓝色的圣艾尔摩之火。',
    'Shadows that follow the weather': '随天气变化的阴影',
    'Sun and moon shadows are sharp where they touch and softer further from what casts them. A clear day stays crisp, golden hour is softer, and haze, rain and an overcast sky spread the edges wide. Heavy cloud washes shadows out, moon shadows weaken as the moon wanes, and in fog and heavy rain distant shadows fade into the air.':
        '日影和月影在接触处清晰，离投影物越远越柔和。晴天依然清晰，黄金时段更柔和，薄雾、下雨和阴天会让边缘大幅扩散。厚云会冲淡阴影，月亮渐亏时月影随之减弱，雾和大雨中远处的阴影会融进空气里。',
    'Contact shadows': '接触阴影',
    'A short ray towards the sun from every lit point grounds feet, tyres and small objects so nothing floats above its shadow, and gives characters shadow detail further away than the shadow maps reach. Costs a little frame rate.':
        '从每个受光点向太阳发出一道短射线，让脚、轮胎和小物件稳稳贴地、不再悬在阴影上方，并让阴影贴图覆盖不到的远处角色也有阴影细节。会略微降低帧率。',
    'Dappled tree shadows': '斑驳的树影',
    'Tree shadows let the sun through gaps in the leaves, swaying with the wind, with more light coming through as the leaves thin out in autumn and winter.':
        '树影会让阳光从叶隙间漏下，并随风摇曳；秋冬叶子变稀后，漏下的光更多。',
    'Car headlights': '车辆前灯',
    'Headlight brightness': '前灯亮度',
    'How bright car head lamps are on the road, times Viewpoint\'s own (a sealed halogen low beam). 4 lights the road well ahead; raise it if the road still looks dark at night.':
        '车辆前灯照亮道路的亮度，是 Viewpoint 自带亮度（密封卤素近光灯）的倍数。4 能把前方道路照得很远；如果夜里路面仍然很暗，可以调高。',
    'Headlight reach': '前灯照射距离',
    "How far the beams reach, times Viewpoint's own (36 squares for a new lamp).":
        '光束照得多远，是 Viewpoint 自带距离（新灯为 36 格）的倍数。',
}
