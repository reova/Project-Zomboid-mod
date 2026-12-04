"""Viewpoint 0.1.7 built-in shader pack texts (pack.properties of default, library, somber and vivid) not covered before."""

PACKS = {
    'Modern, realistic.': '现代、写实。',
    'Bold, warm and nostalgic.': '浓烈、温暖、怀旧。',
    'Somber': '阴郁',
    'The dead are walking. Will you live to tell the tale?': '死者在行走。你能活下来讲述这段故事吗？',
    "The small shadows the sun's shadow maps are too coarse for, traced over the screen towards the sun: under a chair, a can on a table, a car's tyres on the road. What is off the screen casts none.":
        '太阳阴影贴图过于粗糙而无法呈现的小阴影，在屏幕上朝太阳方向追踪得出：椅子下面、桌上的罐头、路面上汽车的轮胎。屏幕外的物体不会投射。',
    'The shade in corners, in creases and under things, where less of the light from all round reaches.':
        '角落、褶皱和物体下方的阴影，这些地方从四周照来的光较少。',
    "Ground truth: XeGTAO's, the more exact, with the way the sky is seen most; smooth only under the TAA. Fast: Intel's ASSAO, cheaper and steady on its own, for playing without the TAA.":
        '真实基准：使用 XeGTAO，更精确，最能体现天空的可见程度；只有开启 TAA 时才平滑。快速：使用 Intel 的 ASSAO，开销更小，单独使用也很稳定，适合不开 TAA 时使用。',
    'Ground truth': '真实基准',
    'Fast': '快速',
    "Fast: Medium and High read a pixel in four at half the size each way, with 3 and 5 pairs of samples; Ultra every pixel with 5, Extreme every pixel with 12. Ground truth: directions and steps round each pixel, as XeGTAO's presets a step down: Medium (1 x 2) about half Ultra's time (3 x 3), High (2 x 2) two thirds, Extreme (9 x 3) the least noise for about twice Ultra's.":
        '快速：中和高在长宽各一半的尺寸下每四个像素读取一个，分别使用 3 对和 5 对采样；极高逐像素使用 5 对，极致逐像素使用 12 对。真实基准：每个像素周围的方向数与步数，比 XeGTAO 的预设低一档：中（1 x 2）约为极高（3 x 3）耗时的一半，高（2 x 2）约为三分之二，极致（9 x 3）噪点最少，耗时约为极高的两倍。',
    'Light beams in rooms': '室内光束',
    "How strongly the sun's and the moon's light shows in a room's dusty air, from each window or open door it comes in by, as a shaft from the opening to where it lands. 1 is a shaft that reads against the wall behind it.":
        '日光和月光从每扇窗户或敞开的门照进来时，在室内含尘空气中显现的强度，表现为从开口到落点的一道光束。1 表示光束在其后方的墙面上清晰可见。',
    "How strongly the sun's and the moon's light shows in a room's dusty air, from each window or   open door it comes in by.":
        '日光和月光从每扇窗户或敞开的门照进来时，在室内含尘空气中显现的强度。',
    "The snow that lies on the ground and on roofs. It becomes deeper while it snows. Off: the game's own snow tiles. Low: plain snow. Medium: snow with rough edges, a rough surface and crystals that sparkle in the sun. High: sharper tracks that stay when you walk away. Ultra: the finest snow surface.":
        '地面和屋顶上的积雪，下雪时会逐渐变厚。关闭：使用游戏自带的积雪图块。低：普通积雪。中：边缘和表面粗糙，雪晶在阳光下闪烁。高：足迹更清晰，离开后仍会保留。极高：最精细的雪面。',
    "The snow that lies on the ground and on roofs, a layer with its own depth that you and cars leave tracks in. It becomes deeper while it snows. Off: the game's own snow tiles. Each level above Low gives sharper tracks and a finer surface.":
        '地面和屋顶上的积雪，是一层有自身厚度的雪，你和车辆都会在上面留下痕迹。下雪时会逐渐变厚。关闭：使用游戏自带的积雪图块。高于“低”的每一档，痕迹都更清晰、雪面更精细。',
    'Smooths jagged edges. TAA+: each frame blended with the ones before, the steadiest and smoothest. TAA: the same over fewer frames. TAA + FXAA: TAA over frames FXAA has smoothed. SMAA T2x: SMAA over two frames drawn a quarter of a pixel apart, sharp and steadier than SMAA for little more. SMAA, FXAA: each frame on its own, sharp, edges can still shimmer. Off: none. Off while resolution scaling is on: its upscaler smooths the edges.':
        '平滑锯齿边缘。TAA+：将每帧与之前的多帧混合，效果最稳定、最平滑。TAA：原理相同，但混合的帧数更少。TAA + FXAA：对经过 FXAA 平滑的帧进行 TAA。SMAA T2x：在相隔四分之一像素绘制的两帧上进行 SMAA，清晰，比 SMAA 更稳定，开销只多一点。SMAA、FXAA：单独处理每一帧，清晰，但边缘仍可能闪烁。关闭：不进行抗锯齿。开启分辨率缩放时为关闭：由其放大算法平滑边缘。',
    'Smooths jagged edges. SMAA T2x: SMAA over two frames drawn a quarter of a pixel apart, sharp and steady. TAA+: each frame blended with the ones before, the steadiest and the softest. TAA: the same over fewer frames. TAA + FXAA: TAA over frames FXAA has smoothed. SMAA, FXAA: each frame on its own, edges can still shimmer. Off: none. Off while resolution scaling is on: its upscaler smooths the edges.':
        '平滑锯齿边缘。SMAA T2x：在相隔四分之一像素绘制的两帧上进行 SMAA，清晰而稳定。TAA+：将每帧与之前的多帧混合，最稳定，也最柔和。TAA：原理相同，但混合的帧数更少。TAA + FXAA：对经过 FXAA 平滑的帧进行 TAA。SMAA、FXAA：单独处理每一帧，边缘仍可能闪烁。关闭：不进行抗锯齿。开启分辨率缩放时为关闭：由其放大算法平滑边缘。',
    'SMAA T2x': 'SMAA T2x（双帧）',
    'Day/night cycle follows iso time': '昼夜循环跟随等距视角时间',
    "Day and night follow the game's own clock and light, as in the isometric view: when it gets dark, how dark it gets, where the sun and the moon stand, and the moon's phase. Off: the sun, the moon and the light follow the real sky over Kentucky.":
        '昼夜跟随游戏自身的时钟和光照，与等距视角一致：何时天黑、天有多黑、日月的位置以及月相。关闭：太阳、月亮和光照按肯塔基州上空的真实天空变化。',
    'Volumetric clouds in the sky, lit by the sun or the moon, shading the ground as they pass over it.':
        '天空中的体积云，由太阳或月亮照亮，飘过时会在地面投下阴影。',
    "Samples along each ray of the light in the air: more steps, smoother shafts and haze, for the graphics card's time.":
        '沿空气中每条光线的采样数：步数越多，光柱和雾霭越平滑，但会占用更多显卡时间。',
    'Flashlight bounce light': '手电筒反射光',
    "How much of the flashlight's light the walls, floors and things it lands on bounce back into the room round about. 0: none.":
        '手电筒照到的墙壁、地板和物体把多少光反射回周围的房间。0：不反射。',
    'Sight in the dark': '暗处视觉',
    "How well your eyes see in the dark once they are used to it: the dark lifted towards a dim grey, without its colour, sharpness or detail, which no setting brings back. Your eyes take time to get used to the dark, and a bright light undoes it. Cat's Eyes doubles it. 0: the night as black as its light.":
        '眼睛适应黑暗后在暗处能看清的程度：暗部被提亮为昏暗的灰色，但没有颜色、锐度和细节，这些任何设置都无法找回。眼睛需要时间适应黑暗，强光会让适应失效。“猫眼”特性使其翻倍。0：夜晚有多少光就有多黑。',
    'Colour in the dark': '暗处色彩',
    "How much colour your eyes keep in the dark once they are used to it: the eye's night cells see no colour. 0: the dark all grey; 1: its colour kept.":
        '眼睛适应黑暗后在暗处保留多少颜色：眼睛的夜视细胞看不到颜色。0：暗处全为灰色；1：保留其颜色。',
    'Ink lines': '墨线',
    "Lines drawn round shapes and along their creases, as a comic's inker draws them, fading into the haze   with distance.":
        '像漫画描线师那样沿物体轮廓和褶皱描出线条，并随距离逐渐消融在雾霭中。',
    'Ink colour': '墨线颜色',
    'Ink: a deep blue-black that keeps a little of the colour under it. Black: pure black lines.':
        '墨色：深蓝黑色，保留少许底下的颜色。黑色：纯黑线条。',
    'Ink': '墨色',
    'Ink in the fog': '雾中墨线',
    'On: the lines fade into the fog and haze with the land. Off: they keep their strength through it.':
        '开启：线条与地面一同消融在雾和雾霭中。关闭：线条穿过雾仍保持原有强度。',
    'Ink strength': '墨线强度',
    'How dark the lines are, from a faint pencil to near black.': '线条的深浅，从淡淡的铅笔线到接近纯黑。',
    'Ink width': '墨线宽度',
    'How wide the lines are. They thin out with distance at any width.': '线条的宽度。无论宽度如何，线条都会随距离变细。',
    'Cel shading': '卡通着色',
    'How much the light falls in steps, shade, half light and full light, as an illustrator lays it, and   how much the edges of people and cars catch the light behind them. 0: the light as it falls.':
        '光照像插画师铺色那样分成阴影、半亮和全亮几级的程度，以及人物和车辆边缘受背后光照勾亮的程度。0：光照保持原样。',
    'Spot blacks': '大块墨色',
    "How much the deepest shade is filled with flat ink, as a comic's inker fills it.": '像漫画描线师那样，用平涂墨色填充最深阴影的程度。',
    'Value bands': '明度分层',
    'How much the light falls into a few flat bands of brightness, as a colourist lays it. 0: smooth.':
        '光照像上色师铺色那样分成几层平涂亮度的程度。0：平滑过渡。',
    "How bright the image is before the tone curve. The eye's own correction works on top of it.":
        '调整应用色调映射曲线前的画面亮度。眼睛自身的适应校正会在此之上生效。',
    "How the scene's light becomes the screen's. ACES: the film industry's curve, contrast through the middle tones and a long roll into white, Somber's own. Filmic: vivid's, with more contrast. Neutral: Khronos PBR Neutral, colours as the art has them. Tony: Tony McMapface, soft and natural, the brightest going white as the eye sees them. Uncharted 2: John Hable's film curve, a long soft roll into white, bright colours paler. GT: Gran Turismo's curve, a straight middle between a toe and a shoulder, which keeps the shadows richer than the film curves do.":
        '场景光照如何转换为屏幕显示。ACES：电影行业使用的曲线，中间调对比强烈，向白色的过渡很长，是“阴郁”自带的曲线。Filmic：“鲜明”所用的曲线，对比更强。Neutral：Khronos PBR Neutral，颜色与美术原样一致。Tony：Tony McMapface，柔和自然，最亮处会像人眼所见那样变白。Uncharted 2：John Hable 的电影曲线，向白色的过渡长而柔和，明亮色彩偏淡。GT：Gran Turismo 的曲线，在暗部起点与高光肩部之间是一段直线，暗部比电影曲线更丰富。',
    'Brightness': '亮度',
    'How light the image is after the tone curve, for a screen darker or lighter than the one the look was set on. The exposure above works before the curve and changes how the highlights roll off; this does not.':
        '调整应用色调映射曲线后的画面亮度，适用于比调校画面时所用屏幕更暗或更亮的屏幕。上方的曝光作用于曲线之前，会改变高光的过渡方式；本项不会。',
    'Warmth': '色温',
    "The whole image towards orange or towards blue, as a camera's white balance does it.": '像相机白平衡那样，让整个画面偏橙或偏蓝。',
    'Tint': '色调',
    "The whole image towards green or towards magenta, the other half of a camera's white balance.": '让整个画面偏绿或偏品红，即相机白平衡的另一半。',
    'Black level': '黑位',
    'The darkest tones raised, which washes the image as old film stock does. 0 keeps the blacks black.':
        '提亮最暗的色调，让画面像老式胶片那样发灰。0 保持黑色为黑。',
    'Vignette': '暗角',
    'How dark the corners of the image go, as a lens darkens them.': '像镜头那样让画面四角变暗的程度。',
    'Vignette shape': '暗角形状',
    "0 darkens the corners of the screen's rectangle; 1 darkens a circle round the middle.": '0 让屏幕矩形的四角变暗；1 让画面中心以外的一圈变暗。',
    'Film grain': '胶片颗粒',
    'A fine moving grain over the image, stronger in the dark tones, as film has it.': '像胶片那样在画面上覆盖细微的动态颗粒，暗部更明显。',
    'Chromatic aberration': '色差',
    'The red and the blue of the image pulled apart towards the edges of the screen, as a lens that does not focus every colour at one place.':
        '像无法把所有颜色聚焦在同一点的镜头那样，让画面的红色和蓝色向屏幕边缘分离。',
    'Soft ghosts, a faint halo and a glow where the sun or the moon shines into the view, as a coated film lens makes them.':
        '像镀膜胶片镜头那样，在太阳或月亮照入画面时产生柔和的鬼影、淡淡的光环和辉光。',
    "Intel's ASSAO: Medium and High read a pixel in four at half the size each way, with 3 and 5 pairs of samples; Ultra every pixel with 5, Extreme every pixel with 12.":
        'Intel 的 ASSAO：中和高在长宽各一半的尺寸下每四个像素读取一个，分别使用 3 对和 5 对采样；极高逐像素使用 5 对，极致逐像素使用 12 对。',
    "Water, puddles, car paint and polished floors show what is around them, traced over the screen. Off: they show only the sky. Low traces a quarter of the screen each way, Medium half; either costs the graphics card's time every frame, reflective or not.":
        '水面、水坑、车漆和光亮地板会映出周围的景物，在屏幕上追踪得出。关闭：只映出天空。低在长宽各四分之一的尺寸下追踪，中为一半；无论画面中是否有反光物体，两者每帧都会占用显卡时间。',
}
