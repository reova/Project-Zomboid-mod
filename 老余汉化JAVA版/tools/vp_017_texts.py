"""Viewpoint 0.1.7 (official) display texts added or reworded since rc4: Java settings text and the 54 native IG_UI keys."""

JAVA = {
    "Hide a door's menu when it only opens or closes": '门只能开关时隐藏其菜单',
    'A door you can only open or close shows no menu, its outline only: the Interact key opens and closes it. A door with more to do (lock it, barricade it) still shows its menu.':
        '只能打开或关闭的门不显示菜单，只显示轮廓：用交互键即可开关。还有其他操作（上锁、设置路障）的门仍会显示菜单。',
    'Inventory keys open vanilla UI': '物品栏按键打开原版界面',
    "With Viewpoint UI off, in first and third person: the inventory key and Tab open the game's own inventory and loot windows and free the cursor for them. Off: Viewpoint leaves the inventory key to the game and to other mods, for a mod with an inventory of its own, and Tab opens nothing. The Cursor free or locked key then frees the cursor for what opens.":
        '关闭 Viewpoint 界面时，在第一人称和第三人称下：物品栏键和 Tab 会打开游戏自带的物品栏与拾取窗口，并为它们释放光标。关闭此项：Viewpoint 把物品栏键交还给游戏和其他模组（适用于自带物品栏的模组），Tab 不再打开任何东西。此时“释放或锁定光标”键会为打开的窗口释放光标。',
    'Loot menu size': '拾取菜单大小',
    "The size of the loot menu, its words and its spaces, against the game's small font. Above 1, the size goes in the steps of the game's larger fonts, so that the words stay sharp.":
        '拾取菜单、其文字和间距的大小，以游戏的小字体为基准。大于 1 时，大小按游戏较大字体的档位递增，以保持文字清晰。',
    'Horizontal offset': '水平偏移',
    "Moves the loot menu right (more) or left (less) from its place beside the crosshair, as a share of the screen's width. It stays on the screen.":
        '把拾取菜单从准星旁的位置向右（调大）或向左（调小）移动，以屏幕宽度的比例计。菜单始终留在屏幕内。',
    'Vertical offset': '垂直偏移',
    "Moves the loot menu down (more) or up (less) from its place beside the crosshair, as a share of the screen's height. It stays on the screen.":
        '把拾取菜单从准星旁的位置向下（调大）或向上（调小）移动，以屏幕高度的比例计。菜单始终留在屏幕内。',
    "Shows the mouse's controls as keys at the screen's bottom left, the most used first (drag, Ctrl+click, double-click and the rest), and every one of them on hovering its ?. Off: that corner is left empty. A controller's button prompts show either way.":
        '在屏幕左下角以按键形式显示鼠标操作，最常用的排在前面（拖动、Ctrl+点击、双击等），把鼠标移到其“?”上可看到全部。关闭：该角落留空。手柄的按键提示无论如何都会显示。',
    'The colour of what is chosen and marked: the selection, the Take All buttons, the container items go across to, the split\'s slider.':
        '所选与标记内容的颜色：选中项、“全部拿取”按钮、物品转入的容器、拆分滑块。',
    "The colour of what is chosen and marked: the selection, the Take All buttons, the container items go across to, the split's slider.":
        '所选与标记内容的颜色：选中项、“全部拿取”按钮、物品转入的容器、拆分滑块。',
    "How dark the screen's columns and panels are. Lower shows more of the world through them; under 0.6 the words cast a shadow to stay readable.":
        '屏幕各栏和面板的深浅。调低后能透出更多世界画面；低于 0.6 时文字会带阴影以保持可读。',
    'Brown': '棕色',
    "The items you count as junk, by name, with a comma between two (Receipt, Sheet of Paper; any case): every item of that name, worn, bloody, empty or renamed alike, whatever mod it comes from; berries and mushrooms by the name you know them by. An item's right-click menu on the screen adds it or takes it off. A name no item has stays, named under the box. A column's Filter lists them under Junk, and only there. It starts with what the game files under its own Junk category (cigarettes, receipts, tin cans and the like): take off what you use. Apart from the game's own Set Unwanted.":
        '你视为垃圾的物品名称，用逗号隔开（Receipt, Sheet of Paper；不区分大小写）：凡是该名称的物品，无论磨损、染血、已清空还是被改名，也无论来自哪个模组，都算在内；浆果和蘑菇按你所知的名称填写。在屏幕上右键点击物品，可把它加入或移出。没有任何物品使用的名称会保留，并显示在输入框下方。某一栏的“筛选”会把它们列在“垃圾”下，且仅限于此。初始内容是游戏自己归入“垃圾”类的物品（香烟、收据、铁罐等）：请删去你要用的。与游戏自带的“设为不需要”互不相干。',
    "The game's UI between its steps (D69)": '游戏界面分步之间更新 (D69)',
    "At the fixed tick, the game's windows and HUD updated and drawn for the frames between the game's steps, where the main thread has the time: hover, drags and scrolling at the screen's rate. Off, they answer at the tick's rate.":
        '在固定步长之外，游戏的窗口和 HUD 会在游戏两步之间的画面帧里更新并绘制（主线程此时有空闲时间）：悬停、拖动和滚动按屏幕帧率响应。关闭后，它们按步长的频率响应。',
    'Every frame': '每帧',
    'While the cursor is free, or with a pad': '光标空闲或使用手柄时',
    ', UI frames between steps %.1f a second (ms each %.2f)': '，步间界面帧每秒 %.1f 次（每次 %.2f 毫秒）',
    "Beside the interaction menu, what the game's own menu shows on hovering the action chosen, where it tells what the menu does not: why an action is refused, or the tools, skill and materials it needs. Off: the menu alone.":
        '在交互菜单旁显示游戏自带菜单在悬停所选动作时给出的内容，补充菜单没有说明的部分：动作被拒绝的原因，或所需的工具、技能和材料。关闭后只显示菜单本身。',
}

IG_UI = {
    'IGUI_Viewpoint_AddJunk': '加入垃圾',
    'IGUI_Viewpoint_CancelAction': '取消动作',
    'IGUI_Viewpoint_Choose': '选择',
    'IGUI_Viewpoint_Click': '点击',
    'IGUI_Viewpoint_CloseDetails': '关闭详情',
    'IGUI_Viewpoint_CtlAcross': '转移过去',
    'IGUI_Viewpoint_CtlActions': '动作',
    'IGUI_Viewpoint_CtlAdd': '加入选择',
    'IGUI_Viewpoint_CtlEquip': '装备',
    'IGUI_Viewpoint_CtlMove': '移动',
    'IGUI_Viewpoint_CtlSplit': '拆分',
    'IGUI_Viewpoint_CtlTitle': '鼠标操作',
    'IGUI_Viewpoint_CtlUse': '使用',
    'IGUI_Viewpoint_CtlWorn': '槽位中的下一件穿戴物',
    'IGUI_Viewpoint_DoubleClick': '双击',
    'IGUI_Viewpoint_Drag': '拖动',
    'IGUI_Viewpoint_Equipment': '装备',
    'IGUI_Viewpoint_Equipped': '已装备',
    'IGUI_Viewpoint_Filter': '筛选',
    'IGUI_Viewpoint_FilterCount': '筛选（%1）',
    'IGUI_Viewpoint_Fold': '折叠',
    'IGUI_Viewpoint_Hands': '双手',
    'IGUI_Viewpoint_Items': '%1 件物品',
    'IGUI_Viewpoint_Junk': '垃圾',
    'IGUI_Viewpoint_KeyAlt': 'Alt',
    'IGUI_Viewpoint_KeyCtrl': 'Ctrl',
    'IGUI_Viewpoint_KeyShift': 'Shift',
    'IGUI_Viewpoint_Locked': '已锁定',
    'IGUI_Viewpoint_MoveFree': '剩余 %1',
    'IGUI_Viewpoint_OneItem': '1 件物品',
    'IGUI_Viewpoint_Other': '其他',
    'IGUI_Viewpoint_PadAcross': '转移',
    'IGUI_Viewpoint_PadActions': '动作',
    'IGUI_Viewpoint_PadCancel': '取消',
    'IGUI_Viewpoint_PadClose': '关闭',
    'IGUI_Viewpoint_PadOk': '确定',
    'IGUI_Viewpoint_PadReverse': '反向',
    'IGUI_Viewpoint_PadSelect': '选中',
    'IGUI_Viewpoint_PadShow': '显示',
    'IGUI_Viewpoint_PadTabs': '标签页',
    'IGUI_Viewpoint_PadTakeOff': '脱下',
    'IGUI_Viewpoint_PadTick': '勾选',
    'IGUI_Viewpoint_RemoveJunk': '移出垃圾',
    'IGUI_Viewpoint_RightClick': '右键点击',
    'IGUI_Viewpoint_Selected': '已选 %1 件，重量 %2',
    'IGUI_Viewpoint_ShowEach': '逐件显示（%1）',
    'IGUI_Viewpoint_SlotOther': '其他',
    'IGUI_Viewpoint_SlotPads': '护垫',
    'IGUI_Viewpoint_SplitAcross': '拆分后转移',
    'IGUI_Viewpoint_StackAgain': '重新堆叠',
    'IGUI_Viewpoint_Unchoose': '取消选择',
    'IGUI_Viewpoint_Unfold': '展开',
    'IGUI_Viewpoint_Vicinity': '周边',
    'IGUI_Viewpoint_Wheel': '鼠标滚轮',
}
