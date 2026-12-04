"""Viewpoint 0.1.7-rc4 display texts added since rc2 (source text with %s for a concatenated part -> Chinese)."""

JAVA = {
    '%s items': '%s 件物品',
    '1 item': '1 件物品',
    '%sClick its button, then press a button of the pad you play with, with any others it needs held (LB + Y). The game still sees the buttons.\n%s (viewpoint-live.properties)':
        '%s点击对应按钮，再按下你正在使用的手柄上的按钮；若为组合键，也要同时按住所需的其他按钮（LB + Y）。游戏仍会响应这些按键。\n%s (viewpoint-live.properties)',
    # the tooltip around it is drawn as three lines (description, this sentence, key + viewpoint-live.properties) and translated line by line
    'Click its button, then press a button of the pad you play with, with any others it needs held (LB + Y). The game still sees the buttons.':
        '点击对应按钮，再按下你正在使用的手柄上的按钮；若为组合键，也要同时按住所需的其他按钮（LB + Y）。游戏仍会响应这些按键。',
    'Black': '黑色',
    'Junk': '垃圾',
    'Equip': '装备',
    'From a mod not loaded now: ': '来自当前未加载模组的物品：',
    'No item loaded now is named: ': '当前已加载的物品中没有这些名称：',
    # inventory screen
    'Border items by condition': '按状况给物品加边框',
    "Colours the border of an item's tile by its condition, here and in the loot menu: green while whole, turning yellow, orange and then red as it wears down to ruined. Weapons and clothing always show it, anything else once it is damaged. Off: every border alike.":
        '按状况给物品格的边框着色（背包屏幕和拾取菜单里都一样）：完好时为绿色，随着磨损依次变黄、变橙、变红，直到报废。武器和衣物始终显示，其他物品受损后才显示。关闭后所有边框一致。',
    "Colours each item's tile by what kind of thing it is (weapons, ammunition, equipment, medical, food and drink, tools, materials, books and maps), as Tarkov colours its grid, each in the colour chosen below, and your junk in its own whatever its kind. Other things stay plain. Its condition shows on the border.":
        '按物品种类给每个物品格着色（武器、弹药、装备、医疗、食物与饮品、工具、材料、书籍与地图），就像 Tarkov 给格子着色那样，各用下方选定的颜色；垃圾无论属于哪一类，都用自己的颜色。其他物品保持原色。状况显示在边框上。',
    "The colour your junk's tiles take (Junk items, below), whatever kind of thing each is. None leaves them plain.":
        '垃圾物品格使用的颜色（见下方“垃圾物品”），无论它们属于哪一类。选“无”则保持原色。',
    'Junk items': '垃圾物品',
    "The items you count as junk, by name, with a comma between two (Receipt, Sheet of Paper; any case): every item of that name, worn, bloody, empty or renamed alike, whatever mod it comes from; berries and mushrooms by the name you know them by. An item's right-click menu on the screen adds it or takes it off. A name no item has stays, named under the box. A column's Filter lists them under Junk, and only there. Apart from the game's own Set Unwanted.":
        '你视为垃圾的物品名称，用逗号隔开（Receipt, Sheet of Paper；不区分大小写）：凡是该名称的物品，无论磨损、染血、已清空还是被改名，也无论来自哪个模组，都算在内；浆果和蘑菇按你所知的名称填写。在屏幕上右键点击物品，可把它加入或移出。没有任何物品使用的名称会保留，并显示在输入框下方。某一栏的“筛选”会把它们列在“垃圾”下，且仅限于此。与游戏自带的“设为不需要”互不相干。',
    'Close while using an item': '使用物品时关闭',
    'While you eat, drink, take a pill, bandage or treat a wound, read or put on make-up, the screen closes so you watch it, and comes back as it was when you are done. Opened again meanwhile, it stays. Off: the screen stays.':
        '吃、喝、服药、包扎或处理伤口、阅读或化妆时，屏幕会先关闭，让你看清动作，完成后恢复原样。其间再次打开则保持打开。关闭后，屏幕一直保持打开。',
    'Reopen after a cancelled use': '使用被取消后重新打开',
    'The screen comes back even when the use stops before it is done: you ran, were hit or cancelled it. Off: it comes back only after a use you finished, so the view stays yours when you have to move.':
        '即使使用中途被打断（你跑动了、被攻击或自己取消），屏幕也会回来。关闭后，只有完成使用后才会回来，这样需要移动时视野仍由你掌控。',
    'Inventory as a list': '背包以列表显示',
    "Lists your inventory as rows, with each item's name, category and weight. Off: a grid of tiles. The two buttons beside its search switch it too.":
        '把你的背包按行列出，显示每件物品的名称、类别和重量。关闭后为格子图块。其搜索框旁的两个按钮也能切换。',
    'Vicinity as a list': '周边以列表显示',
    "Lists what is around you as rows, with each item's name, category and weight, as the game's own inventory list does. Off: a grid of tiles. The two buttons beside its search switch it too.":
        '把你周围的东西按行列出，显示每件物品的名称、类别和重量，与游戏自带的背包列表一致。关闭后为格子图块。其搜索框旁的两个按钮也能切换。',
    'Vicinity on the right': '周边显示在右侧',
    'Puts Vicinity, what is around you, on the right of the screen and your equipment and inventory on the left. Off: Vicinity on the left, as DayZ has it.':
        '把“周边”（你周围的东西）放在屏幕右侧，把你的装备和背包放在左侧。关闭后“周边”在左侧，与 DayZ 一致。',
    'Show the chosen container alone': '只显示所选容器',
    "Your column lists only the container chosen with the icons at its top right (your inventory, a bag, a key ring), as the game's inventory window shows the one chosen. Off: it lists every container you carry, the chosen one framed.":
        '你的那一栏只列出右上角图标所选的容器（背包、袋子、钥匙环），就像游戏的背包窗口只显示所选的那一个。关闭后，会列出你携带的每个容器，所选容器带框。',
    'Show the mouse controls': '显示鼠标操作提示',
    "Writes the mouse's controls at the screen's bottom left (drag, Shift+drag, Ctrl+click and the rest). Off: that corner is left empty. A controller's button prompts show either way.":
        '在屏幕左下角写出鼠标操作（拖动、Shift+拖动、Ctrl+点击等）。关闭后该角落留空。手柄的按键提示无论如何都会显示。',
    "How large the item tiles in Vicinity and your inventory are, against the size the game's font gives them. The columns, the equipment and the hands keep their size.":
        '“周边”和背包中物品格的大小，相对于游戏字体给出的尺寸。各栏、装备和双手的大小保持不变。',
    # loot menu
    'Loot menu: use or equip': '拾取菜单：使用或装备',
    "Uses the item selected as the game's inventory does: eats or drinks it, applies a bandage, wears it or takes it in hand. The menu's line says which, and the key shows only where it does something.":
        '像游戏自带背包那样使用所选物品：吃或喝、涂抹绷带、穿上或拿在手里。菜单中的那一行会说明具体动作，而按键只在能起作用的地方生效。',
    "While the loot menu shows an item: uses or equips it, as a double-click in the game's inventory does. None by default: every button is the game's otherwise. The game does not see the press then.":
        '拾取菜单显示某件物品时：使用或装备它，与在游戏背包中双击的效果相同。默认未设置：否则每个按钮都保持游戏原有功能。此时游戏不会收到该次按键。',
    'Info box beside the actions': '动作旁的信息框',
    "Beside the interaction menu, what the game's own menu shows on hovering the action chosen: the tools, skill and materials it needs, why it is refused, or the game's hints (a door's Tap E). Off: the menu alone.":
        '在交互菜单旁显示游戏自带菜单在悬停所选动作时给出的内容：所需工具、技能和材料，被拒绝的原因，或游戏的提示（如门的“点按 E”）。关闭后只显示菜单本身。',
    'Info box in furniture mode': '家具模式下的信息框',
    "In furniture mode, what the furniture tool needs to pick up, scrap or repair what you aim at: its tools, skill and parts, and what stops it. Off: the menu alone. The game's own furniture window, while its tool is out, stays as it is.":
        '在家具模式下，显示家具工具搬起、拆解或修理你所瞄准家具所需的内容：工具、技能和零件，以及阻碍它的原因。关闭后只显示菜单本身。工具拿在手上时，游戏自带的家具窗口保持不变。',
    'Outline what you aim at': '给瞄准的对象描边',
    "Outlines whatever the loot menu aims at: objects, the ground's items, bodies, vehicles, animals and players. Off: no outline; the menu still lists them. Ground mode has a switch of its own.":
        '为拾取菜单所瞄准的任何对象描边：物体、地上的物品、尸体、载具、动物和玩家。关闭后不描边，菜单仍会列出它们。地面模式有自己的开关。',
    'Outline in ground mode': '地面模式下的轮廓',
    "While ground mode is on, outlines what you aim at, whatever the switch above says. Its squares' marks show either way.":
        '地面模式开启时，无论上方开关如何，都会给你瞄准的对象描边。其方格的标记无论如何都会显示。',
    # world
    'Overlays stand up': '贴地覆盖物立起',
    "The flowers, weeds and leaves the game lays flat on the ground, and the vines on its walls, cast and take these shadows as if they stood up from it (Tuning's relief heights); off, they lie flat in it.":
        '游戏平铺在地面上的花、杂草和落叶，以及墙上的藤蔓，会像从地面立起来一样投射并接受这些阴影（见 Tuning 中的起伏高度）；关闭后它们平贴在地面上。',
    'Grass casts and takes them': '草投射并接受阴影',
    "The 3D grass's blades cast these shadows on one another and the ground, and take them from everything else; off, the grass neither casts nor takes them, and the ambient occlusion and the sun's shadow maps shade it.":
        '3D 草叶会在彼此和地面上投射这些阴影，并接受其他一切物体投射的阴影；关闭后，草既不投射也不接受它们，而由环境光遮蔽和阳光阴影贴图为其着色。',
    "How far the grass reaches against the quality's, at most 120 squares: past the world the game keeps loaded round you (about 50 squares) it grows from the map's files. Farther off the grass is the ground's colour, painted as the blades make it.":
        '草的范围相对于画质档位的距离，最多 120 格：超出游戏在你周围保持加载的世界范围（约 50 格）后，草由地图文件生成。更远处的草呈地面的颜色，按草叶会形成的效果绘制。',
    "Realistic: blades that bend, fall over at their tops and catch the light as real grass. Painted: tufts of the game's own grass art, which sway the same way and soften into the distance where a blade thinner than a pixel flickers.":
        '写实：草叶会弯曲、顶端倒伏，并像真草一样反光。手绘：使用游戏自带草地美术的草簇，摆动方式相同，在远处会柔化，避免比一个像素还细的草叶闪烁。',
}

# keybinds listed in Options > Keybinds: (id, source)
KEYBINDS = [('keys.lootPlaceItem', 'Loot menu: place'), ('keys.lootUse', 'Loot menu: use or equip')]

# Lua-drawn texts of the inventory screen (Viewpoint_InvGrid, Viewpoint_InvFilter, Viewpoint_InvInput)
LUA = {
    '1 item': '1 件物品',
    'Equipped': '已装备',
    'Filter': '筛选',
    'Add to junk': '加入垃圾',
    'Remove from junk': '移出垃圾',
}
# (prefix, Lua pattern, Chinese with one %s per capture)
LUA_PATTERNS = [
    ('', '^(%d+) items$', '%s 件物品'),
    ('Filter (', '^Filter %((%d+)%)$', '筛选（%s）'),
    ('', '^(%d+) selected, (.+) weight$', '已选 %s 件，重量 %s'),
]
