# 平板清障车 / Flatbed Recovery Truck

平板清障车 1.0.0

适用于 Build 42.20 单人游戏。

我做这个模组，是想把开车上板、固定运输和卸车的过程放进游戏里。能开的车可以自己开上平板，无法驾驶的车可以用绞盘拉上去。

使用方法：在清障车旁按 V 打开控制面板。放下平板后装车，停稳并固定车辆，再收起平板运输。卸车时放下平板并解锁，然后倒车下来，或用绞盘放绳卸车。

控制面板需要清障车的对应钥匙；钥匙留在点火孔内，或车辆已经短接，也可以操作。

清障车会在普通停车区、中等品质车辆区、废车场和交通堵塞区自然出现，刷新权重参照 KI5 的 93 Ford F350。不需要安装 KI5 模组。旧存档请到尚未生成车辆的区域寻找。

宽车可能挡住平板上的通道。如果走不到小车驾驶位，可以站在平板下方、驾驶位旁边按 E 上车，或用绞盘放绳将小车卸下。

装卸时轮胎暂时不会转动。这段移动由脚本控制，原版车轮物理不会跟着更新转角，而当前 Lua 接口又不能直接设置车轮转角。我暂时保留纯 Lua 的做法，不增加 Java 前置。

操作提示会以文字显示在人物头顶，跟随游戏语言显示中文或英文，不会发出声音或吸引僵尸。

支持保存后继续运输和卸车。

## English

Flatbed Recovery Truck 1.0.0

For Build 42.20 single-player.

I made this mod to bring vehicle loading, transport and unloading into the game. Drive a working vehicle onto the bed, or use the winch to load one that cannot be driven.

Press V beside the truck to open the controls. Deploy the bed, load and secure the vehicle, then stow the bed for transport. To unload, deploy the bed and release the lock, then reverse off or pay out the winch cable.

You need the truck's matching key, a key left in its ignition, or a hotwired truck to operate the controls.

Natural spawns follow the civilian KI5 93 Ford F350: parking areas, medium-quality vehicle zones, junkyards and traffic jams. KI5 is not required. In an existing save, look in areas where vehicles have not yet been generated.

Wide cargo can block the walkway. Stand on the ground below the bed beside the cargo vehicle's driver seat and press E to board, or use the winch to unload it.

Wheels do not rotate during loading or unloading. The scripted movement does not update the vanilla wheel rotation, and the current Lua API has no direct wheel-angle setter. I am keeping the mod Lua-only, without a Java dependency.

Operation hints appear as silent text above the character, in Chinese or English according to the game language. They do not make sounds or attract zombies.

Vehicle transport and unloading can be continued after saving and reloading.

Mod ID: `Flatbed Recovery Truck`
